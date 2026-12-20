# AIOS 2.1 GitHub 分卷拼接脚本（Windows PowerShell 5.1+）
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$prefix = 'AIOS-2.1-USB-Pack.zip.part'
$out = Join-Path $root 'AIOS-2.1-USB-Pack.zip'
$expected = '722ff22086103cee3f4b2a5ced62ddf8d8ed61eb4d6ad2df4d06fd9a71c762f9'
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
