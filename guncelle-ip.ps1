# =====================================================================
# guncelle-ip.ps1
# Yeni bir aga baglandiginda calistir: mevcut public IP'ni bulur ve
# WireGuard izin kuralini SADECE o IP'ye gore gunceller.
#   Kullanim:  .\guncelle-ip.ps1
# =====================================================================
$ErrorActionPreference = "Stop"

$ip = (Invoke-RestMethod "https://api.ipify.org").Trim()
Write-Host "Mevcut public IP: $ip"

az network nsg rule update `
  --resource-group hpot-rg `
  --nsg-name hpot-nsg-wan `
  --name allow-wireguard-in `
  --source-address-prefixes "$ip/32" `
  --output table

Write-Host ""
Write-Host "Tamam. WireGuard portuna artik yalnizca $ip adresinden erisilebilir."
