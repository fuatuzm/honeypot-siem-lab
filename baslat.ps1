# =====================================================================
# baslat.ps1  —  Lab VM'lerini yeniden baslatir.
# Calismaya devam edecegin zaman calistir.
# =====================================================================
$ErrorActionPreference = "Stop"
Write-Host "VM'ler baslatiliyor..."
$ids = az vm list -g hpot-rg --query "[].id" -o tsv
az vm start --ids $ids
Write-Host ""
Write-Host "Tamam. VM'ler calisiyor. Firewall acilinca WireGuard otomatik gelir."
Write-Host "Firewall public IP'sini ogrenmek icin: terraform output (infra klasorunde)."
$fwip = az vm list-ip-addresses -g hpot-rg -n hpot-fw --query "[].virtualMachine.network.publicIpAddresses[0].ipAddress" -o tsv 2>$null
if ($fwip) { Write-Host "Firewall public IP: $fwip" }
