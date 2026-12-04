# Practice lab: seven tasks, 60 minutes

You have root access to one server. Complete the tasks, reboot, then run `sudo labcheck` to see your score. Everything must still be in place after the reboot.

Rules, as in a hands-on exam:

- Use only the documentation on the machine (`man`, `--help`, `/usr/share/doc`).
- SELinux must stay enforcing.
- Do not reinstall or replace anything that was provided.

Set a 60-minute timer before you start.

## Task 1 — Users and groups (12 points)

- Create a group `ops` with GID 3000.
- Create a user `dana` with UID 3001 who is also a member of `ops`.
- Set dana's password to expire after 60 days.

## Task 2 — Shared directory (16 points)

- Create `/srv/ops`, group-owned by `ops`.
- Members of `ops` have full access; others have none. Files created inside must automatically belong to the group `ops`.
- Allow members of `ops` to run any command with `sudo`.

## Task 3 — Storage (21 points)

The server has one unused 1 GiB disk.

- On it, create a volume group `vg_lab` and a 400 MiB logical volume `lv_data`.
- Format the volume as XFS and mount it at `/data`.
- The mount must come back after a reboot.

## Task 4 — Web server on a non-standard port (19 points)

The Apache web server is installed but stopped.

- Make it listen on TCP port 8282 instead of 80.
- It must start at boot and serve the existing page at `http://localhost:8282/`.
- SELinux must remain enforcing.

## Task 5 — Firewall (9 points)

- Allow inbound TCP 8282 through the firewall, now and after a reboot.

## Task 6 — Scheduled job (8 points)

- As the user `dana`, schedule `/usr/local/bin/labreport` to run every day at 02:30.

## Task 7 — Troubleshooting (15 points)

- The service `labapp.service` fails to start. Find out why, fix it so that it is running and starts at boot.
- Do not modify the program it runs.

---

Total 100 points. Practice pass line: 70.
