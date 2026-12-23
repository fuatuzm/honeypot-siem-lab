# =====================================================================
# fs01-honeypot.ps1  —  FS01 uzerinde SMB honeypot kurar.
# Paylasim + canary dosyalar + tuzak parola dosyasi + dosya denetimi.
# Idempotent.
#
# -HoneytokenPassword, tuzak dosyaya (IT\passwords.txt) yem olarak yazilir.
# ad-kurulum.ps1'deki -HoneytokenPassword ile AYNI olmali ki saldirgan
# dosyadan okudugu parolayla svc_backup hesabini acabilsin.
# Kullanim:  .\fs01-honeypot.ps1 -HoneytokenPassword 'Yem-Parolasi!'
# =====================================================================
param(
  [string]$HoneytokenPassword = "CHANGE-ME-Honeytoken-Password!"
)
$ErrorActionPreference = "Stop"
$root = "C:\Shares\Finance"

# 1. Klasor yapisi
New-Item -ItemType Directory -Path $root -Force | Out-Null
"Payroll","Reports","IT" | ForEach-Object { New-Item -ItemType Directory -Path "$root\$_" -Force | Out-Null }

# 2. Canary / decoy dosyalar (degerli gorunumlu, sahte icerik)
Set-Content "$root\Reports\Q4_2025_Financial_Summary.txt" "CONFIDENTIAL - Q4 2025 Financial Summary`r`nRevenue: 42.3M USD  EBITDA: 11.1M USD`r`nDo not distribute outside Finance."
Set-Content "$root\Reports\Board_Meeting_Notes.txt" "Board meeting 2026-01 - acquisition targets, layoffs plan. STRICTLY CONFIDENTIAL."
Set-Content "$root\Payroll\Employee_Salaries_2026.csv" "Name,Department,Salary,IBAN`r`nAhmet Yilmaz,IT,185000,TR11...`r`nCan Ozturk,Finance,240000,TR22...`r`nAylin Dogan,HR,160000,TR33..."
Set-Content "$root\IT\Network_Diagram.txt" "Internal subnets: 10.10.10.0/24 (DMZ), 10.10.20.0/24 (Internal). DC: DC01 (10.10.20.10)."

# 3. TUZAK DOSYA - svc_backup honeytoken parolasi (saldirgan bulsun diye)
$trap = @"
IT SERVICE ACCOUNTS - INTERNAL USE ONLY
(do not share outside IT department)

Backup service (Veeam):
  Servers:  FS01, DC01
  Username: lab\svc_backup
  Password: $HoneytokenPassword

Emergency domain admin:
  Username: lab\helpdesk
  Password: see IT password manager
"@
Set-Content "$root\IT\passwords.txt" $trap

# 4. SMB paylasimi (zayif: herkes okuyabilir)
if (Get-SmbShare -Name "Finance" -ErrorAction SilentlyContinue) { Remove-SmbShare -Name "Finance" -Force }
New-SmbShare -Name "Finance" -Path $root -ReadAccess "Everyone" | Out-Null

# 5. Denetim politikalari (erisim loglansin)
auditpol /set /subcategory:"File System" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Detailed File Share" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"File Share" /success:enable /failure:enable | Out-Null

# 6. SACL - klasordeki erisimleri denetle (Event 4663)
$acl  = Get-Acl $root
$rule = New-Object System.Security.AccessControl.FileSystemAuditRule("Everyone","ReadData,WriteData,Delete","ContainerInherit,ObjectInherit","None","Success,Failure")
$acl.AddAuditRule($rule)
Set-Acl $root $acl

# --- Ozet ---
Write-Output "=== Paylasim ==="
Get-SmbShare -Name Finance | Select-Object Name,Path | Format-Table -Auto | Out-String
Write-Output "=== Dosyalar ==="
Get-ChildItem $root -Recurse -File | Select-Object -Expand FullName
Write-Output "=== Denetim durumu ==="
auditpol /get /subcategory:"File System"
