# Mockrack mini-lab

A free, self-marking practice lab for Linux system administration, written for people preparing for the RHCSA exam on the RHEL 10 version.

One command builds a practice server in a virtual machine on your own PC. You get seven tasks and 60 minutes. When you are done you reboot the server and run a checker, which gives you a score out of 100 and a hint for every point you missed.

```
$ sudo labcheck
Practice lab results  (lab1, up 2 minutes)

Task 3  Storage
  PASS  5  logical volume lv_data exists in volume group vg_lab
  PASS  4  lv_data is 400 MiB
  MISS  4  /data is mounted with an XFS filesystem
           hint: mkfs.xfs, then mount
  MISS  5  /data is in /etc/fstab so it survives a reboot
           hint: add a line to /etc/fstab, then test it with mount -a before rebooting
  ...
Score: 88 / 100 (88%)
At or above the 70% practice pass line.
```

This is a sample of a larger kit of full-length mock exams that we are considering building. If you would use it, sign up at **https://mockrack.com** and we will email you when it is ready.

## What it covers

Users and groups, password ageing, sudo, permissions and the setgid bit, LVM and XFS with a persistent mount, systemd services, SELinux port labelling, firewalld, cron, and fixing a broken service. All tasks are written from the publicly listed exam objectives. They are not real exam questions.

## What you need

- A PC with hardware virtualisation, about 3 GB of free memory and 5 GB of free disk.
- [VirtualBox](https://www.virtualbox.org/) 7.2 or newer.
- [Vagrant](https://developer.hashicorp.com/vagrant) 2.4.9 or newer.

The practice server runs AlmaLinux 10, a free rebuild of the same operating system family as the exam.

**Tested on:** Windows 11 with VirtualBox 7.2.22 and Vagrant 2.4.9. **Not yet tested on:** Linux and macOS hosts. Macs with Apple processors are untested and may not work. If you try another host, we would like to hear how it went: hello@mockrack.com.

## Run it

```
git clone https://github.com/mockrack/mini-lab.git
cd mini-lab
vagrant up
```

The first run downloads the operating system image, so allow a few minutes. Then:

1. Open [tasks.md](tasks.md) and start a 60-minute timer.
2. `vagrant ssh` to log in, then `sudo -i` for root.
3. Do the tasks.
4. Leave the server and reboot it: `exit`, `exit`, then `vagrant reload`.
5. `vagrant ssh`, then `sudo labcheck`.

Your work has to survive the reboot, as it does in a hands-on exam. The checker only reads the system; it never changes anything, so you can fix a miss and run it again.

When you have tried it, [solutions.md](solutions.md) explains one correct answer for each task and why each command is used.

To start again from a clean server: `vagrant destroy -f`, then `vagrant up`.

## Without VirtualBox

You can run the lab on any disposable AlmaLinux 10 or Rocky Linux 10 server, such as a short-lived cloud instance, as long as it has one unused 1 GiB disk attached:

```
sudo bash provision/setup.sh
```

Then do the tasks, reboot and run `sudo labcheck`. This route is less tested than the virtual machine. **Never run it on a machine you care about:** the tasks change users, storage, the firewall and SELinux settings.

## Problems

- **`vagrant up` times out waiting for the machine to boot.** The server is deliberately given one processor. On Windows hosts where Hyper-V or WSL2 is active, this image boots without a network if it is given two. If you changed that setting, change it back.
- **"Not allowed at this time" when logging in.** The operating system's SSH rate limiter has blocked you after several dropped connections. The set-up exempts your PC from it; if you see this on a server you prepared yourself, wait a few minutes.
- **`sudo: labcheck: command not found`.** The set-up did not finish. Run `vagrant provision` and read its output.

Anything else: hello@mockrack.com. Issues are switched off on this repository; email reaches us faster.

## Licence

MIT. See [LICENSE](LICENSE).

## Trademarks

Mockrack is an independent project. It is not affiliated with, endorsed by or sponsored by Red Hat, Inc. Red Hat, Red Hat Enterprise Linux and RHCSA are trademarks or registered trademarks of Red Hat, Inc. or its subsidiaries in the United States and other countries. AlmaLinux is a trademark of the AlmaLinux OS Foundation. Rocky Linux is a trademark of the Rocky Enterprise Software Foundation. Linux is the registered trademark of Linus Torvalds. VirtualBox is a trademark of Oracle. Vagrant is a trademark of HashiCorp.
