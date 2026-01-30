#!/bin/bash

OUTDIR="/tmp/macos_ioc_assessment_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTDIR"

section() {
    echo -e "\n==== $1 ====\n" | tee -a "$OUTDIR/summary.txt"
}

section "System Info"
sw_vers | tee "$OUTDIR/os_version.txt"
uname -a | tee "$OUTDIR/uname.txt"
system_profiler SPHardwareDataType | tee "$OUTDIR/hardware.txt"

section "Running Processes"
ps auxww | tee "$OUTDIR/processes.txt"

section "Unsigned Processes"
while read -r pid; do
    exe=$(lsof -p "$pid" 2>/dev/null | awk '/txt/ {print $9}' | head -n1)
    if [[ -n "$exe" ]]; then
        codesign -v "$exe" 2>/dev/null || echo "PID $pid - UNSIGNED - $exe"
    fi
done < <(ps -axo pid=) | tee "$OUTDIR/unsigned_processes.txt"

section "Deleted Running Binaries"
lsof | grep "(deleted)" | tee "$OUTDIR/deleted_bins.txt"

section "Network Connections"
lsof -i -n -P | tee "$OUTDIR/network_connections.txt"

section "Listening Ports"
lsof -iTCP -sTCP:LISTEN -n -P | tee "$OUTDIR/listening_ports.txt"

section "LaunchAgents (User)"
ls -la /Users/*/Library/LaunchAgents 2>/dev/null |
    tee "$OUTDIR/user_launchagents.txt"

section "LaunchDaemons (System)"
ls -la /Library/LaunchDaemons /Library/LaunchAgents 2>/dev/null |
    tee "$OUTDIR/system_launchagents.txt"

section "Loaded Launch Services"
launchctl list | tee "$OUTDIR/launchctl_list.txt"

section "Login Items"
osascript -e 'tell application "System Events" to get the name of every login item' \
    2>/dev/null | tee "$OUTDIR/login_items.txt"

section "Cron Jobs"
crontab -l 2>/dev/null | tee "$OUTDIR/root_cron.txt"
for u in /Users/*; do
    crontab -u "$(basename "$u")" -l 2>/dev/null
done | tee "$OUTDIR/user_crons.txt"

section "Users & Admins"
dscl . list /Users | tee "$OUTDIR/users.txt"
dscl . read /Groups/admin GroupMembership | tee "$OUTDIR/admins.txt"

section "Recently Created Users"
dscl . list /Users UniqueID | awk '$2 >= 500 {print}' |
    tee "$OUTDIR/uid_500_plus.txt"

section "SSH Keys"
find /Users -name authorized_keys -exec ls -l {} \; \
    tee "$OUTDIR/ssh_keys.txt"

section "Configuration Profiles (MDM Abuse)"
profiles list | tee "$OUTDIR/config_profiles.txt"

section "System Extensions"
systemextensionsctl list | tee "$OUTDIR/system_extensions.txt"

section "Kernel Extensions (Legacy)"
kextstat | tee "$OUTDIR/kexts.txt"

section "Gatekeeper & SIP"
spctl --status | tee "$OUTDIR/gatekeeper.txt"
csrutil status | tee "$OUTDIR/sip.txt"

section "XProtect / MRT"
ls -la /System/Library/CoreServices/XProtect.bundle \
    | tee "$OUTDIR/xprotect.txt"
ls -la /System/Library/CoreServices/MRT.app \
    | tee "$OUTDIR/mrt.txt"

section "TCC (Privacy Permissions)"
sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" \
    "SELECT client,service,auth_value FROM access;" 2>/dev/null |
    tee "$OUTDIR/tcc_permissions.txt"

section "Shell History"
cat /Users/*/.zsh_history 2>/dev/null | tee "$OUTDIR/zsh_history.txt"
cat /Users/*/.bash_history 2>/dev/null | tee "$OUTDIR/bash_history.txt"

section "Recently Modified Files (48h)"
find / -xdev -type f -mtime -2 2>/dev/null |
    tee "$OUTDIR/recent_files.txt"

section "Hidden Directories"
find / -xdev -type d -name ".*" 2>/dev/null |
    tee "$OUTDIR/hidden_dirs.txt"

section "DNS & Hosts"
scutil --dns | tee "$OUTDIR/dns.txt"
cat /etc/hosts | tee "$OUTDIR/hosts.txt"

section "Unified Logs (Security – Last 24h)"
log show --predicate 'eventMessage contains "deny" OR eventMessage contains "exec"' \
    --last 1d | tee "$OUTDIR/unified_logs.txt"

echo "macOS IOC assessment complete: $OUTDIR"
