# =====================================================================
# bolge-bul.ps1
# Aboneligin hangi Azure bolgelerine kaynak kurmaya izin verdigini bulur.
# Her bolgede minik bir public IP olusturmayi dener, sonra siler.
# "OK" diyen bolgeler kullanilabilir; ilkini tfvars'a yazariz.
# =====================================================================
$ErrorActionPreference = "Continue"

$regions = @(
  "francecentral",
  "uksouth",
  "germanywestcentral",
  "swedencentral",
  "polandcentral",
  "italynorth",
  "switzerlandnorth",
  "westus3",
  "eastus2"
)

$rg = "hpot-rg"
$okList = @()

Write-Host "Bolgeler taraniyor (her biri ~15-30sn)..."
Write-Host ""

foreach ($r in $regions) {
  $name = "probe-$r"
  $null = az network public-ip create -g $rg -n $name -l $r --sku Standard --only-show-errors 2>&1
  if ($LASTEXITCODE -eq 0) {
    Write-Host ("OK       -> {0}" -f $r) -ForegroundColor Green
    $okList += $r
    $null = az network public-ip delete -g $rg -n $name --only-show-errors 2>&1
  } else {
    Write-Host ("KAPALI   -> {0}" -f $r) -ForegroundColor Yellow
  }
}

Write-Host ""
if ($okList.Count -gt 0) {
  Write-Host ("ACIK BOLGELER: {0}" -f ($okList -join ", ")) -ForegroundColor Cyan
} else {
  Write-Host "Hicbir bolge acik gorunmuyor. Listeyi genisletmemiz gerekebilir." -ForegroundColor Red
}
