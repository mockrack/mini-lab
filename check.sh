#!/usr/bin/env bash
# Marks the practice tasks. Read-only: it inspects the system and changes nothing.
# Usage: sudo labcheck [-q]   (-q hides hints)
set -u

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo labcheck" >&2
  exit 2
fi

QUIET=0
[[ "${1:-}" == "-q" ]] && QUIET=1

TOTAL=0
EARNED=0
TASK_TOTAL=0
TASK_EARNED=0

if [[ -t 1 ]]; then
  G=$'\e[32m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
else
  G=""; R=""; B=""; N=""
fi

task() {
  TASK_TOTAL=0
  TASK_EARNED=0
  printf '\n%s%s%s\n' "$B" "$1" "$N"
}

# check POINTS "description" "hint" command...
check() {
  local pts=$1 desc=$2 hint=$3
  shift 3
  TOTAL=$((TOTAL + pts))
  TASK_TOTAL=$((TASK_TOTAL + pts))
  if "$@" >/dev/null 2>&1; then
    EARNED=$((EARNED + pts))
    TASK_EARNED=$((TASK_EARNED + pts))
    printf '  %sPASS%s %2d  %s\n' "$G" "$N" "$pts" "$desc"
  else
    printf '  %sMISS%s %2d  %s\n' "$R" "$N" "$pts" "$desc"
    [[ $QUIET -eq 0 ]] && printf '           hint: %s\n' "$hint"
  fi
}

endtask() {
  printf '  -> %d / %d\n' "$TASK_EARNED" "$TASK_TOTAL"
}

# ---------- helpers ----------

group_gid_is()   { [[ "$(getent group "$1" | cut -d: -f3)" == "$2" ]]; }
user_uid_is()    { [[ "$(id -u "$1" 2>/dev/null)" == "$2" ]]; }
user_in_group()  { id -nG "$1" 2>/dev/null | tr ' ' '\n' | grep -qx "$2"; }
max_age_is()     { [[ "$(getent shadow "$1" | cut -d: -f5)" == "$2" ]]; }
stat_is()        { [[ "$(stat -c "$2" "$1" 2>/dev/null)" == "$3" ]]; }
ops_sudo_all() {
  # Two conditions: a member of ops really gets full sudo, and the rule that
  # grants it names the group. A rule for dana alone does not answer the task.
  sudo -l -U dana 2>/dev/null | grep -Eq '\(ALL( *: *ALL)?\) +(NOPASSWD: *)?ALL' &&
    grep -Ehsq '^[[:space:]]*%ops[[:space:]]+ALL[[:space:]]*=.*ALL[[:space:]]*$' /etc/sudoers /etc/sudoers.d/*
}

lv_size_ok() {
  # Size in MiB, allowing one 4 MiB extent either side of the target.
  local mib
  mib=$(lvs --noheadings --nosuffix --units m -o lv_size "$1" 2>/dev/null | tr -d ' ' | cut -d. -f1)
  [[ -n "$mib" ]] && (( mib >= $2 - 4 && mib <= $2 + 4 ))
}
mounted_fstype_is() { [[ "$(findmnt -no FSTYPE "$1" 2>/dev/null)" == "$2" ]]; }
mounted_from_lv() {
  local src
  src=$(findmnt -no SOURCE "$1" 2>/dev/null) || return 1
  [[ "$(lvs --noheadings -o vg_name,lv_name "$src" 2>/dev/null | xargs)" == "$2 $3" ]]
}
in_fstab()       { findmnt --fstab -n "$1"; }

# Guard conditions: they only earn points once the work they guard has been done,
# so an untouched server scores zero.
selinux_enforcing()      { [[ "$(getenforce)" == "Enforcing" ]] && web_answers 8282; }
selinux_enforcing_boot() { grep -Eq '^SELINUX=enforcing' /etc/selinux/config && web_answers 8282; }
port_labelled_http() {
  semanage port -l | awk '$1 == "http_port_t" && $2 == "tcp"' | tr ',' '\n' | grep -Eq "(^|[[:space:]])$1\$"
}
web_answers()    { curl -fs --max-time 5 "http://localhost:$1/" | grep -q 'practice-lab web page'; }
fw_runtime()     { firewall-cmd --list-ports | tr ' ' '\n' | grep -qx "$1"; }
fw_permanent()   { firewall-cmd --permanent --list-ports | tr ' ' '\n' | grep -qx "$1"; }

cron_entry() {
  crontab -l -u "$1" 2>/dev/null | grep -Ev '^[[:space:]]*#' \
    | grep -Eq '^[[:space:]]*30[[:space:]]+2[[:space:]]+\*[[:space:]]+\*[[:space:]]+\*[[:space:]]+/usr/local/bin/labreport([[:space:]]|$)'
}
program_untouched() { grep -q 'sleep 30' /usr/local/bin/labapp && systemctl is-active -q labapp.service; }
unit_runs_labapp()  { systemctl show -p ExecStart labapp.service | grep -q 'path=/usr/local/bin/labapp '; }

# ---------- tasks ----------

printf '%sPractice lab results%s  (%s, up %s)\n' "$B" "$N" "$(hostname)" "$(uptime -p | sed 's/^up //')"

task "Task 1  Users and groups"
check 3 "group ops exists with GID 3000" \
  "groupadd has an option to set the numeric ID" group_gid_is ops 3000
check 3 "user dana exists with UID 3001" \
  "useradd has an option to set the numeric ID" user_uid_is dana 3001
check 3 "dana is a member of ops" \
  "add a supplementary group without removing existing ones" user_in_group dana ops
check 3 "dana's password expires after 60 days" \
  "look at chage" max_age_is dana 60
endtask

task "Task 2  Shared directory"
check 5 "/srv/ops is group-owned by ops"   "chgrp, or chown with a colon" stat_is /srv/ops %G ops
check 6 "/srv/ops has mode 2770"   "the leading 2 is the setgid bit, which makes new files inherit the group" stat_is /srv/ops %a 2770
check 5 "members of ops may run any command with sudo"   "add a rule for %ops in a file under /etc/sudoers.d and validate it with visudo -cf <file>" ops_sudo_all
endtask

task "Task 3  Storage"
check 5 "logical volume lv_data exists in volume group vg_lab" \
  "pvcreate, vgcreate, lvcreate on the unused disk shown by lsblk" lvs vg_lab/lv_data
check 4 "lv_data is 400 MiB" \
  "lvcreate -L takes a size with a unit" lv_size_ok vg_lab/lv_data 400
check 4 "/data is mounted with an XFS filesystem" \
  "mkfs.xfs, then mount" mounted_fstype_is /data xfs
check 3 "/data is mounted from lv_data" \
  "check what findmnt /data reports as the source" mounted_from_lv /data vg_lab lv_data
check 5 "/data is in /etc/fstab so it survives a reboot" \
  "add a line to /etc/fstab, then test it with mount -a before rebooting" in_fstab /data
endtask

task "Task 4  Web server on a non-standard port, SELinux enforcing"
check 3 "the page is served with SELinux enforcing" \
  "setenforce 0 is not a fix; the port needs the right label" selinux_enforcing
check 2 "and SELinux is still set to enforcing at boot" \
  "see /etc/selinux/config" selinux_enforcing_boot
check 5 "port 8282 is labelled for the web server" \
  "semanage port -a with type http_port_t" port_labelled_http 8282
check 3 "httpd starts at boot" \
  "systemctl enable" systemctl is-enabled httpd
check 6 "the page is served on port 8282" \
  "change Listen in /etc/httpd/conf/httpd.conf and restart; read the journal if it fails" web_answers 8282
endtask

task "Task 5  Firewall"
check 4 "8282/tcp is open now" \
  "firewall-cmd --add-port, then reload or add to the running config too" fw_runtime 8282/tcp
check 5 "8282/tcp stays open after a reboot" \
  "the --permanent flag" fw_permanent 8282/tcp
endtask

task "Task 6  Scheduled job"
check 8 "dana's crontab runs /usr/local/bin/labreport at 02:30 every day" \
  "crontab -e -u dana; the five fields are minute hour day month weekday" cron_entry dana
endtask

task "Task 7  Troubleshooting a failed service"
check 6 "labapp.service is running" \
  "systemctl status and journalctl -u labapp show why it fails; daemon-reload after editing a unit" systemctl is-active labapp.service
check 4 "labapp.service starts at boot" \
  "systemctl enable" systemctl is-enabled labapp.service
check 3 "the service runs the original program" \
  "fix the unit file, not the program" unit_runs_labapp
check 2 "and the program itself is unchanged" \
  "/usr/local/bin/labapp should be left as it was" program_untouched
endtask

PCT=$(( EARNED * 100 / TOTAL ))
printf '\n%sScore: %d / %d (%d%%)%s\n' "$B" "$EARNED" "$TOTAL" "$PCT" "$N"
if (( PCT >= 70 )); then
  printf '%sAt or above the 70%% practice pass line.%s\n' "$G" "$N"
else
  printf '%sBelow the 70%% practice pass line.%s\n' "$R" "$N"
fi
echo "Persistence is only proven after a reboot. If you have not rebooted since finishing, reboot and run this again."
(( PCT >= 70 ))
