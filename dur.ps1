# =====================================================================
# dur.ps1  —  Lab VM'lerini durdurur (deallocate). Compute ucreti durar.
# Projeyle ilgilenmedigin zaman calistir.
# =====================================================================
$ErrorActionPreference = "Stop"
Write-Host "VM'ler durduruluyor (deallocate)..."
$ids = az vm list -g hpot-rg --query "[].id" -o tsv
az vm deallocate --ids $ids
Write-Host ""
Write-Host "Tamam. VM'ler durduruldu, compute ucreti durdu."
Write-Host "Tekrar calismak icin: .\baslat.ps1"
