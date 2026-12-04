# Solutions and explanations

Try the tasks first. There is more than one correct way to do most of them; the checker marks the end state, not the commands used. Run everything as root (`sudo -i`).

## Task 1 — Users and groups

```bash
groupadd -g 3000 ops
useradd -u 3001 -G ops dana
chage -M 60 dana
```

- `-G` sets supplementary groups at creation. For an existing user use `usermod -aG ops dana`; without `-a` the user is removed from every other supplementary group.
- `chage -M` sets the maximum password age. Check with `chage -l dana`.

## Task 2 — Shared directory

```bash
mkdir /srv/ops
chgrp ops /srv/ops
chmod 2770 /srv/ops
echo '%ops ALL=(ALL) ALL' > /etc/sudoers.d/ops
chmod 440 /etc/sudoers.d/ops
visudo -cf /etc/sudoers.d/ops
```

- The leading `2` is the setgid bit. On a directory it makes new files inherit the directory's group instead of the creator's primary group, which is what makes a shared directory work.
- `770` gives the owner and group full access and others none.
- A drop-in file under `/etc/sudoers.d` is safer than editing `/etc/sudoers`. Always validate with `visudo -cf <file>`: a syntax error in sudoers can lock you out of sudo entirely.

## Task 3 — Storage

```bash
lsblk                       # find the unused 1 GiB disk, e.g. /dev/sdb
pvcreate /dev/sdb
vgcreate vg_lab /dev/sdb
lvcreate -n lv_data -L 400M vg_lab
mkfs.xfs /dev/vg_lab/lv_data
mkdir /data
echo '/dev/vg_lab/lv_data /data xfs defaults 0 0' >> /etc/fstab
systemctl daemon-reload
mount -a
findmnt /data
```

- Check which disk is unused before you touch it. The device name can differ between machines.
- `mount -a` tests the fstab line now. A bad line found at the next boot can drop the system into emergency mode, so never reboot on an untested fstab.
- For a plain partition, mount by `UUID=` (from `blkid`) because device names can change. LVM paths such as `/dev/vg_lab/lv_data` are already stable.

## Task 4 — Web server on a non-standard port

```bash
sed -i 's/^Listen 80$/Listen 8282/' /etc/httpd/conf/httpd.conf
semanage port -a -t http_port_t -p tcp 8282
systemctl enable --now httpd
curl http://localhost:8282/
```

- With SELinux enforcing, the web server may only bind to ports labelled `http_port_t`. Without the `semanage` line it fails to start with "Permission denied" on the socket; `journalctl -u httpd` and `ausearch -m avc -ts recent` show why.
- `semanage port -l | grep http_port_t` lists the allowed ports.
- Turning SELinux off or setting it permissive would make the page load, and would lose the marks.

## Task 5 — Firewall

```bash
firewall-cmd --permanent --add-port=8282/tcp
firewall-cmd --reload
firewall-cmd --list-ports
```

- `--permanent` writes the saved configuration only; `--reload` applies it to the running firewall. Without `--permanent` the rule disappears at the next reboot.

## Task 6 — Scheduled job

```bash
crontab -e -u dana
```

Add the line:

```
30 2 * * * /usr/local/bin/labreport
```

- The five fields are minute, hour, day of month, month, day of week.
- `crontab -l -u dana` shows the result.

## Task 7 — Troubleshooting

```bash
systemctl status labapp
journalctl -u labapp -n 20
systemctl cat labapp
ls -l /usr/local/bin/labapp*
```

The unit's `ExecStart` points to `/usr/local/bin/labapp-server`, which does not exist. The program is `/usr/local/bin/labapp`.

```bash
sed -i 's|/usr/local/bin/labapp-server|/usr/local/bin/labapp|' /etc/systemd/system/labapp.service
systemctl daemon-reload
systemctl enable --now labapp
systemctl is-active labapp
```

- systemd reads unit files into memory. After editing one, `daemon-reload` is required or the old version keeps being used.
- Read the status output and the journal before changing anything. The exit status `203/EXEC` means systemd could not execute the file named in `ExecStart`.

## Finally

```bash
reboot
```

Log back in and run `sudo labcheck`.
