# =====================================================================
# ad-kurulum.ps1  —  DC01 (lab.local) AD icerigini olusturur.
# OU'lar + kullanicilar + juicy admin (helpdesk) + honeytoken (svc_backup).
# Idempotent: tekrar calistirilabilir.
#
# Parolalar parametre olarak gecilir; repoya gercek parola YAZILMAZ.
# Kullanim ornegi:
#   .\ad-kurulum.ps1 -UserPassword 'Zayif-Lab-Parolasi!' `
#                    -HelpdeskPassword 'Admin-Parolasi!' `
#                    -HoneytokenPassword 'Yem-Parolasi!'
# NOT: -HoneytokenPassword, fs01-honeypot.ps1'deki ayni parametreyle
#      AYNI olmali (tuzak dosyaya yazilan parola bu hesabi acmali).
# =====================================================================
param(
  [string]$UserPassword       = "CHANGE-ME-Lab-User-Password!",
  [string]$HelpdeskPassword   = "CHANGE-ME-Helpdesk-Password!",
  [string]$HoneytokenPassword = "CHANGE-ME-Honeytoken-Password!"
)
Import-Module ActiveDirectory
$base = "DC=lab,DC=local"

# --- OU'lar ---
foreach ($ou in @("IT","Finance","HR","Servers","ServiceAccounts")) {
  if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ou'" -ErrorAction SilentlyContinue)) {
    New-ADOrganizationalUnit -Name $ou -Path $base -ProtectedFromAccidentalDeletion $false
  }
}

# --- Normal kullanicilar ---
$pw = ConvertTo-SecureString $UserPassword -AsPlainText -Force
$users = @(
  @{N="Ahmet Yilmaz";    S="ayilmaz";  O="IT";      T="System Administrator"},
  @{N="Zeynep Kaya";     S="zkaya";    O="IT";      T="Network Engineer"},
  @{N="Mehmet Demir";    S="mdemir";   O="IT";      T="Helpdesk Technician"},
  @{N="Elif Sahin";      S="esahin";   O="Finance"; T="Accountant"},
  @{N="Can Ozturk";      S="cozturk";  O="Finance"; T="Finance Manager"},
  @{N="Deniz Arslan";    S="darslan";  O="Finance"; T="Payroll Specialist"},
  @{N="Burak Celik";     S="bcelik";   O="HR";      T="HR Specialist"},
  @{N="Aylin Dogan";     S="adogan";   O="HR";      T="HR Manager"},
  @{N="Emre Yildiz";     S="eyildiz";  O="IT";      T="DevOps Engineer"},
  @{N="Seda Aydin";      S="saydin";   O="Finance"; T="Auditor"},
  @{N="Okan Koc";        S="okoc";     O="HR";      T="Recruiter"},
  @{N="Gizem Polat";     S="gpolat";   O="IT";      T="Database Admin"},
  @{N="Tolga Eren";      S="teren";    O="Finance"; T="Controller"},
  @{N="Merve Acar";      S="macar";    O="HR";      T="Training Coord"},
  @{N="Serkan Bas";      S="sbas";     O="IT";      T="Security Analyst"}
)
foreach ($u in $users) {
  if (-not (Get-ADUser -Filter "SamAccountName -eq '$($u.S)'" -ErrorAction SilentlyContinue)) {
    New-ADUser -Name $u.N -SamAccountName $u.S -UserPrincipalName "$($u.S)@lab.local" `
      -Path "OU=$($u.O),$base" -Title $u.T -Department $u.O `
      -AccountPassword $pw -Enabled $true -ChangePasswordAtLogon $false
  }
}

# --- Juicy hedef: helpdesk, Domain Admins uyesi (saldirganin ulasmak istedigi) ---
if (-not (Get-ADUser -Filter "SamAccountName -eq 'helpdesk'" -ErrorAction SilentlyContinue)) {
  New-ADUser -Name "Helpdesk Admin" -SamAccountName "helpdesk" -UserPrincipalName "helpdesk@lab.local" `
    -Path "OU=IT,$base" -Title "IT Administrator" -Department "IT" `
    -AccountPassword (ConvertTo-SecureString $HelpdeskPassword -AsPlainText -Force) -Enabled $true
}
Add-ADGroupMember -Identity "Domain Admins" -Members "helpdesk" -ErrorAction SilentlyContinue

# --- HONEYTOKEN: svc_backup (ASLA kullanilmamali; her kullanim = alarm) ---
# Parolasi sonra FS01'deki tuzak dosyaya yazilacak.
if (-not (Get-ADUser -Filter "SamAccountName -eq 'svc_backup'" -ErrorAction SilentlyContinue)) {
  New-ADUser -Name "svc_backup" -SamAccountName "svc_backup" -UserPrincipalName "svc_backup@lab.local" `
    -Path "OU=ServiceAccounts,$base" -Description "Veeam backup service account - DO NOT DISABLE" `
    -AccountPassword (ConvertTo-SecureString $HoneytokenPassword -AsPlainText -Force) `
    -Enabled $true -PasswordNeverExpires $true
}

# --- Ozet ---
Write-Output "=== OU'lar ==="
Get-ADOrganizationalUnit -Filter * | Where-Object { $_.DistinguishedName -notlike "*Domain Controllers*" } | Select-Object -Expand Name
Write-Output "=== Kullanici sayisi ==="
(Get-ADUser -Filter *).Count
Write-Output "=== Domain Admins ==="
Get-ADGroupMember "Domain Admins" | Select-Object -Expand SamAccountName
Write-Output "=== Honeytoken ==="
Get-ADUser svc_backup | Select-Object SamAccountName, Enabled, Description
