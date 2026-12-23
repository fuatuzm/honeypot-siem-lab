# =====================================================================
# log-agent-kurulum.ps1
# Her VM'de (DC01, FS01): Sysmon + denetim politikasi + Splunk UF kurar.
# UF loglari 10.99.0.3:9997'ye yollar. DC01 ve FS01'de ayni script calisir.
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
Write-Output "Denetim politikasi ayarlandi."

Write-Output "=== 2. Sysmon kurulumu ==="
Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile "$tmp\Sysmon.zip" -UseBasicParsing
Expand-Archive "$tmp\Sysmon.zip" -DestinationPath "$tmp\Sysmon" -Force
Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile "$tmp\sysmonconfig.xml" -UseBasicParsing
& "$tmp\Sysmon\Sysmon64.exe" -accepteula -i "$tmp\sysmonconfig.xml"
Write-Output "Sysmon kuruldu."

Write-Output "=== 3. Universal Forwarder indiriliyor ==="
$ufPage = (Invoke-WebRequest "https://www.splunk.com/en_us/download/universal-forwarder.html" -UseBasicParsing).Content
$ufUrl = [regex]::Matches($ufPage, 'https://download\.splunk\.com/products/universalforwarder/releases/[^"]+\.msi') |
         ForEach-Object { $_.Value } |
         Where-Object { $_ -match '/windows/' -and $_ -match 'x64' -and $_ -notmatch 'x86' } |
         Select-Object -First 1
if (-not $ufUrl) { throw "UF indirme linki bulunamadi" }
Write-Output "UF URL: $ufUrl"
Invoke-WebRequest $ufUrl -OutFile "$tmp\splunkuf.msi" -UseBasicParsing

Write-Output "=== 4. UF kuruluyor ==="
$msiArgs = "/i `"$tmp\splunkuf.msi`" AGREETOLICENSE=Yes RECEIVING_INDEXER=`"10.99.0.3:9997`" " +
           "WINEVENTLOG_APP_ENABLE=0 WINEVENTLOG_SEC_ENABLE=0 WINEVENTLOG_SYS_ENABLE=0 " +
           "SPLUNKUSERNAME=admin SPLUNKPASSWORD=Hp#Lab2026!qR7vT SERVICESTARTTYPE=auto /quiet"
Start-Process msiexec.exe -ArgumentList $msiArgs -Wait
Write-Output "UF kuruldu."

Write-Output "=== 5. inputs.conf yaziliyor ==="
$ufDir = "C:\Program Files\SplunkUniversalForwarder"
$inputs = @"
[WinEventLog://Security]
disabled = 0
index = wineventlog

[WinEventLog://System]
disabled = 0
index = wineventlog

[WinEventLog://Microsoft-Windows-Sysmon/Operational]
disabled = 0
index = wineventlog
renderXml = false

[WinEventLog://Microsoft-Windows-PowerShell/Operational]
disabled = 0
index = wineventlog
"@
Set-Content "$ufDir\etc\system\local\inputs.conf" $inputs -Encoding ASCII

Write-Output "=== 6. UF yeniden baslatiliyor ==="
Restart-Service SplunkForwarder
Start-Sleep -Seconds 5
Get-Service SplunkForwarder | Select-Object Name,Status | Format-Table -Auto | Out-String
Write-Output "TAMAM. Sysmon + UF kuruldu, loglar 10.99.0.3:9997'ye gidiyor."
