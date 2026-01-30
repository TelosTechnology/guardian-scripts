#!/bin/bash

OUTDIR="/tmp/ioc_assessment_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTDIR"

section() {
    echo -e "\n==== $1 ====\n" | tee -a "$OUTDIR/summary.txt"
}

section "System Info"
uname -a | tee "$OUTDIR/uname.txt"
lsb_release -a 2>/dev/null | tee "$OUTDIR/os.txt"

section "Running Processes"
ps auxww | tee "$OUTDIR/processes.txt"

section "Deleted Running Binaries"
ls -l /proc/*/exe 2>/dev/null | grep deleted | tee "$OUTDIR/deleted_bins.txt"

section "Network Connections"
ss -tulpn | tee "$OUTDIR/network.txt"

section "Listening Ports"
netstat -tulpn 2>/dev/null | tee "$OUTDIR/listening_ports.txt"

section "Crontabs"
for u in $(cut -f1 -d: /etc/passwd); do
    crontab -u "$u" -l 2>/dev/null
done | tee "$OUTDIR/crontabs.txt"

section "System Cron"
ls -la /etc/cron* | tee "$OUTDIR/system_cron.txt"

section "Systemd Services"
systemctl list-unit-files --type=service | tee "$OUTDIR/services.txt"

section "Suspicious Services"
systemctl list-units --state=running | grep -vE "systemd|dbus|cron|ssh" |
    tee "$OUTDIR/suspicious_services.txt"

section "Users Created Recently"
awk -F: '$3 >= 1000 {print}' /etc/passwd | tee "$OUTDIR/users.txt"

section "UID 0 Accounts"
awk -F: '$3 == 0 {print}' /etc/passwd | tee "$OUTDIR/uid0.txt"

section "SSH Keys"
find /home -name authorized_keys -exec ls -l {} \; |
    tee "$OUTDIR/ssh_keys.txt"

section "Sudoers"
cat /etc/sudoers | tee "$OUTDIR/sudoers.txt"
ls -la /etc/sudoers.d | tee "$OUTDIR/sudoers_d.txt"

section "Recently Modified Files (48h)"
find / -xdev -type f -mtime -2 2>/dev/null |
    tee "$OUTDIR/recent_files.txt"

section "Hidden Directories"
find / -xdev -type d -name ".*" 2>/dev/null |
    tee "$OUTDIR/hidden_dirs.txt"

section "DNS & Hosts"
cat /etc/resolv.conf | tee "$OUTDIR/dns.txt"
cat /etc/hosts | tee "$OUTDIR/hosts.txt"

section "Firewall"
iptables -L -n -v 2>/dev/null | tee "$OUTDIR/iptables.txt"

section "SELinux / AppArmor"
getenforce 2>/dev/null | tee "$OUTDIR/selinux.txt"
aa-status 2>/dev/null | tee "$OUTDIR/apparmor.txt"

echo "IOC assessment complete: $OUTDIR"
