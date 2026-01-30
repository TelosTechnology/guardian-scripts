$OutDir = "C:\IOC_Assessment_$(Get-Date -Format yyyyMMdd_HHmmss)"
New-Item -ItemType Directory -Path $OutDir | Out-Null

function Write-Section($name) {
    "`n==== $name ====`n" | Tee-Object -FilePath "$OutDir\summary.txt" -Append
}

Write-Section "System Info"
systeminfo | Tee-Object "$OutDir\systeminfo.txt"

Write-Section "Running Processes"
Get-Process | Select Name,Id,Path | Sort Name |
    Tee-Object "$OutDir\processes.txt"

Write-Section "Unsigned Executables"
Get-Process | Where-Object {$_.Path} | ForEach-Object {
    $sig = Get-AuthenticodeSignature $_.Path
    if ($sig.Status -ne "Valid") {
        "$($_.Name) - $($_.Path) - $($sig.Status)"
    }
} | Tee-Object "$OutDir\unsigned_processes.txt"

Write-Section "Network Connections"
Get-NetTCPConnection |
    Select LocalAddress,LocalPort,RemoteAddress,RemotePort,State,OwningProcess |
    Tee-Object "$OutDir\network_connections.txt"

Write-Section "Startup Persistence"
Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Run |
    Tee-Object "$OutDir\runkeys_hklm.txt"
Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run |
    Tee-Object "$OutDir\runkeys_hkcu.txt"

Write-Section "Scheduled Tasks"
Get-ScheduledTask | Select TaskName,TaskPath,State |
    Tee-Object "$OutDir\scheduled_tasks.txt"

Write-Section "Services (Non-System Paths)"
Get-WmiObject Win32_Service | Where-Object {
    $_.PathName -notmatch "Windows|System32"
} | Select Name,State,StartMode,PathName |
    Tee-Object "$OutDir\suspicious_services.txt"

Write-Section "Local Admins"
Get-LocalGroupMember Administrators |
    Tee-Object "$OutDir\local_admins.txt"

Write-Section "Recently Created Users"
Get-LocalUser | Where-Object {
    $_.Created -gt (Get-Date).AddDays(-30)
} | Tee-Object "$OutDir\recent_users.txt"

Write-Section "Defender Exclusions"
Get-MpPreference | Select -ExpandProperty ExclusionPath |
    Tee-Object "$OutDir\defender_exclusions.txt"

Write-Section "Firewall Rules (Allow)"
Get-NetFirewallRule | Where-Object {$_.Action -eq "Allow"} |
    Tee-Object "$OutDir\firewall_rules.txt"

Write-Section "WMI Persistence"
Get-WmiObject -Namespace root\subscription -Class __EventFilter |
    Tee-Object "$OutDir\wmi_eventfilters.txt"

Write-Section "Hosts File"
Get-Content C:\Windows\System32\drivers\etc\hosts |
    Tee-Object "$OutDir\hosts.txt"

Write-Section "PowerShell History"
Get-Content "$env:APPDATA\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt" -ErrorAction SilentlyContinue |
    Tee-Object "$OutDir\ps_history.txt"

Write-Section "Security Event Log (Recent 200)"
Get-WinEvent -LogName Security -MaxEvents 200 |
    Tee-Object "$OutDir\security_events.txt"

Write-Output "IOC assessment complete. Output: $OutDir"
