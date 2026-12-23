# =====================================================================
# vm-bul.ps1
# Acik bolgelerde hangi kucuk VM boyutlarinin kullanilabilir oldugunu bulur.
#   OK      = kullanilabilir
#   KISITLI = abonelige kapali / kapasite yok
#   YOK     = bu bolgede hic sunulmuyor
# =====================================================================
$ErrorActionPreference = "Continue"

$regions = @("swedencentral", "italynorth", "switzerlandnorth")
$sizes = @(
  "Standard_B2s",
  "Standard_B1ms",
  "Standard_B2s_v2",
  "Standard_B2ls_v2",
  "Standard_D2s_v3",
  "Standard_D2as_v5",
  "Standard_DS1_v2"
)

foreach ($r in $regions) {
  Write-Host ""
  Write-Host "=== $r ===" -ForegroundColor Cyan
  $all = az vm list-skus -l $r --resource-type virtualMachines --all -o json 2>$null | ConvertFrom-Json
  foreach ($s in $sizes) {
    $o = $all | Where-Object { $_.name -eq $s }
    if (-not $o) {
      Write-Host ("  YOK     {0}" -f $s) -ForegroundColor DarkGray
    }
    elseif (-not $o.restrictions -or $o.restrictions.Count -eq 0) {
      Write-Host ("  OK      {0}" -f $s) -ForegroundColor Green
    }
    else {
      Write-Host ("  KISITLI {0} ({1})" -f $s, $o.restrictions[0].reasonCode) -ForegroundColor Yellow
    }
  }
}
