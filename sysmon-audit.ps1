# =====================================================================
# sysmon-audit.ps1  —  Sadece Sysmon + denetim politikasi kurar.
# UF'si zaten kurulu makine icin (DC01). UF'ye dokunmaz.
# =====================================================================
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$tmp = "C:\Windows\Temp"

Write-Output "=== 1. Denetim politikasi ==="
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" /v ProcessCreationIncludeCmdLine_Enabled /t REG_DWORD /d 1 /f | Out-Null
auditpol /set /subcategory:"Process Creation" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Logon" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Logoff" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Special Logon" /success:enable /failure:enable | Out-Null
auditpol /set /category:"Account Management" /success:enable /failure:enable | Out-Null
auditpol /set /category:"DS Access" /success:enable /failure:enable | Out-Null
Write-Output "Denetim politikasi ayarlandi (process+cmdline, logon, account mgmt, DS access/4662)."

Write-Output "=== 2. Sysmon kurulumu ==="
Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile "$tmp\Sysmon.zip" -UseBasicParsing
Expand-Archive "$tmp\Sysmon.zip" -DestinationPath "$tmp\Sysmon" -Force
Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile "$tmp\sysmonconfig.xml" -UseBasicParsing
& "$tmp\Sysmon\Sysmon64.exe" -accepteula -i "$tmp\sysmonconfig.xml"
Write-Output "Sysmon kuruldu."
Get-Service Sysmon64 -ErrorAction SilentlyContinue | Select-Object Name,Status | Format-Table -Auto | Out-String
Write-Output "TAMAM. (DC01'de UF zaten calisiyor; Sysmon loglari da wineventlog'a akacak.)"
