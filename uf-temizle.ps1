# =====================================================================
# uf-temizle.ps1  —  Splunk Universal Forwarder'i temiz sekilde kaldirir.
# Servisi durdurur, MSI'yi kaldirir, kalinti klasoru siler.
# =====================================================================
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== UF servisi durduruluyor ==="
Stop-Service SplunkForwarder -Force
Start-Sleep -Seconds 3

Write-Output "=== UF kaldiriliyor (MSI) ==="
$apps = Get-ItemProperty `
  "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", `
  "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*" |
  Where-Object { $_.DisplayName -like "*UniversalForwarder*" }

foreach ($a in $apps) {
  if ($a.PSChildName -match '^\{.*\}$') {
    Write-Output "Kaldiriliyor: $($a.DisplayName)  $($a.PSChildName)"
    Start-Process msiexec.exe -ArgumentList "/x $($a.PSChildName) /quiet /norestart" -Wait
  }
}
Start-Sleep -Seconds 5

Write-Output "=== Kalinti klasor siliniyor ==="
Remove-Item "C:\Program Files\SplunkUniversalForwarder" -Recurse -Force

Write-Output "=== Sonuc ==="
$svc = Get-Service SplunkForwarder -ErrorAction SilentlyContinue
if ($svc) { Write-Output "UYARI: servis hala var -> $($svc.Status)" }
else      { Write-Output "Temiz: SplunkForwarder servisi yok." }
if (Test-Path "C:\Program Files\SplunkUniversalForwarder") { Write-Output "UYARI: klasor hala var." }
else { Write-Output "Temiz: kurulum klasoru silindi." }
