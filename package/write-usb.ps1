# AIOS 2.1 USB 整盘写入脚本（Windows）
# 用法：右键“以管理员身份运行 PowerShell”，cd 到本目录后：
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\write-usb.ps1
# 脚本会列出所有物理磁盘，按提示输入 USB 磁盘编号并确认，然后整盘写入 AIOS-2.1-USB.img。
[CmdletBinding()]
param(
  [int]$DiskNumber = -1,
  [string]$ImagePath = (Join-Path $PSScriptRoot 'AIOS-2.1-USB.img'),
  [switch]$Force
)
$ErrorActionPreference = 'Stop'
$ExpectedSize = 14463008768

function Test-Admin {
  return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
if (-not (Test-Admin)) {
  Write-Host '需要管理员权限，正在弹出 UAC 提权窗口...' -ForegroundColor Yellow
  try {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoExit','-ExecutionPolicy','Bypass','-File',('"' + $PSCommandPath + '"'))
  } catch {
    Write-Host '提权失败：请手动右键 PowerShell -> 以管理员身份运行，再执行本脚本。' -ForegroundColor Red
  }
  exit
}

if (-not (Test-Path -LiteralPath $ImagePath)) { throw "找不到镜像文件：$ImagePath`n请先把压缩包完整解压到硬盘（不要在压缩包里直接运行）。" }
$img = Get-Item -LiteralPath $ImagePath
if ($img.Length -ne $ExpectedSize) { throw "镜像大小不对：$($img.Length) 字节，应为 $ExpectedSize 字节。压缩包可能没解压完整。" }

if ($DiskNumber -lt 0) {
  Write-Host ''
  Write-Host '===== 当前物理磁盘 =====' -ForegroundColor Cyan
  Get-Disk | Sort-Object Number | ForEach-Object {
    $tag = ''
    if ($_.BusType -eq 'USB') { $tag = '  <-- USB' }
    Write-Host ("  [{0}] {1}  {2:N1} GB  接口={3}  状态={4}{5}" -f $_.Number, $_.FriendlyName, ($_.Size/1GB), $_.BusType, $_.OperationalStatus, $tag)
  }
  Write-Host ''
  $in = Read-Host '请输入要整盘写入的 U 盘编号（只填数字，例如 2）'
  if (-not [int]::TryParse($in, [ref]$DiskNumber)) { throw '编号无效，已退出。' }
}

$disk = Get-Disk -Number $DiskNumber
if ($disk.BusType -ne 'USB') { throw "磁盘 $DiskNumber 不是 USB 磁盘（当前接口：$($disk.BusType)），为防止误擦硬盘已中止。" }
if ($disk.IsBoot -or $disk.IsSystem) { throw "磁盘 $DiskNumber 是系统启动盘，已中止。" }
if ($disk.Size -lt $img.Length) { throw "U 盘容量不足：$([math]::Round($disk.Size/1GB,2)) GB，镜像需要 $([math]::Round($img.Length/1GB,2)) GB。" }
if ($disk.Size -eq 0) { throw '这个 USB 设备显示 0 字节（无介质/主控故障），不能写入，请换一个 U 盘。' }

Write-Host ''
Write-Host ("目标 U 盘：编号 {0} / {1} / {2:N2} GB" -f $disk.Number, $disk.FriendlyName, ($disk.Size/1GB)) -ForegroundColor Yellow
Write-Host '警告：接下来会清空这块 U 盘的全部数据，并覆盖为 AIOS 2.1 系统盘！' -ForegroundColor Yellow
if (-not $Force) {
  $ans = Read-Host '确认继续请输入大写的 YES'
  if ($ans -ne 'YES') { Write-Host '已取消，没有写入任何数据。'; exit 1 }
}

Write-Host '正在清理旧分区表（diskpart clean）...'
$dp = "select disk $DiskNumber`r`nattributes disk clear readonly`r`nclean`r`n"
$dp | diskpart | Out-Null
Start-Sleep -Seconds 2

Write-Host '开始写入镜像（约 14.5 GB，请勿拔出 U 盘）...'
$src = [IO.File]::OpenRead($ImagePath)
$dst = New-Object IO.FileStream("\\.\PhysicalDrive$DiskNumber", [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::ReadWrite, 4194304)
try {
  $buf = New-Object byte[] 4194304
  [long]$total = 0
  [long]$nextReport = 536870912
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while (($n = $src.Read($buf, 0, $buf.Length)) -gt 0) {
    $dst.Write($buf, 0, $n)
    $total += $n
    if ($total -ge $nextReport) {
      $spd = ($total / 1MB) / [Math]::Max(0.001, $sw.Elapsed.TotalSeconds)
      Write-Host ("  已写入 {0:N1} / {1:N1} GB  ({2:N1} MB/s)" -f ($total/1GB), ($img.Length/1GB), $spd)
      $nextReport += 536870912
    }
  }
  $dst.Flush($true)
} finally {
  $dst.Dispose()
  $src.Dispose()
}
if ($total -ne $img.Length) { throw "写入字节数不符：$total / $($img.Length)" }

Write-Host '写入完成，回读校验关键扇区...'
$checkOffsets = @(0, 1048576, 68157440, 4262461440)
$src = [IO.File]::OpenRead($ImagePath)
$raw = New-Object IO.FileStream("\\.\PhysicalDrive$DiskNumber", [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite, 1048576)
try {
  foreach ($off in $checkOffsets) {
    $src.Position = $off
    $raw.Position = $off
    $a = New-Object byte[] 4096
    $b = New-Object byte[] 4096
    $ra = $src.Read($a, 0, 4096)
    $rb = $raw.Read($b, 0, 4096)
    $ha = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($a))
    $hb = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b))
    if ($ra -ne 4096 -or $rb -ne 4096 -or $ha -ne $hb) { throw "回读校验失败：偏移 $off" }
  }
} finally {
  $raw.Dispose()
  $src.Dispose()
}

Write-Host ''
Write-Host '==============================================' -ForegroundColor Green
Write-Host 'AIOS 2.1 U 盘写入完成并校验通过！' -ForegroundColor Green
Write-Host '现在可以安全弹出 U 盘，插到目标电脑从 USB 启动。' -ForegroundColor Green
Write-Host '如果 Windows 弹窗提示“需要格式化”，请点“取消”，不要格式化！' -ForegroundColor Yellow
Write-Host '==============================================' -ForegroundColor Green
