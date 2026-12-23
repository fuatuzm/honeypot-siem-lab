# =====================================================================
# fs01-join.ps1  —  FS01'i lab.local domain'ine katar ve yeniden baslatir.
# =====================================================================
$pw   = ConvertTo-SecureString "Hp#Lab2026!qR7vT" -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential("LAB\labadmin", $pw)

Add-Computer -DomainName "lab.local" -Credential $cred -Force
Write-Output "FS01 lab.local domain'ine katildi. Yeniden baslatiliyor..."
Restart-Computer -Force
