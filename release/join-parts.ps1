# AIOS 2.2 GitHub 分卷拼接脚本（Windows PowerShell 5.1+）
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$prefix = 'AIOS-2.2-USB-Pack.zip.part'
$out = Join-Path $root 'AIOS-2.2-USB-Pack.zip'
$expected = '75f9a91dbeae20302547517d49705e12994e208f2de7aa3acf6a29929c7eb218'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
$fs = [System.IO.File]::Open($out, [System.IO.FileMode]::CreateNew)
$buf = New-Object byte[] (8MB)
try {
  for ($i = 0; $i -le 5; $i++) {
    $p = Join-Path $root ("$prefix$i")
    if (-not (Test-Path -LiteralPath $p)) { throw "Missing part: $p" }
    $in = [System.IO.File]::OpenRead($p)
    try {
      while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $fs.Write($buf, 0, $n) }
    } finally { $in.Close() }
    Write-Host "Joined part$i"
  }
} finally { $fs.Close() }
$h = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash.ToLower()
Write-Host "SHA-256: $h"
if ($h -eq $expected) {
  Write-Host 'OK: checksum verified.' -ForegroundColor Green
} else {
  Write-Host 'ERROR: checksum mismatch. Re-download all 6 parts.' -ForegroundColor Red
  exit 1
}
