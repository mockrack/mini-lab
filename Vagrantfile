# Builds the practice server as a local virtual machine.
# Needs VirtualBox 7.2 or newer and Vagrant 2.4.9 or newer.
#   vagrant up        build and prepare the server (first run downloads the image)
#   vagrant ssh       log in; use "sudo -i" for root
#   vagrant reload    reboot it
#   vagrant destroy   delete it and start again
Vagrant.configure("2") do |config|
  # AlmaLinux publishes its own image catalogue; the old shared registry closes on 31 Dec 2026.
  config.vm.box = "almalinux/10"
  config.vm.box_server_url = "https://vagrant.almalinux.org"

  config.vm.hostname = "lab1"

  # The image has no VirtualBox guest additions, so shared folders are off
  # and files are copied in instead.
  config.vm.synced_folder ".", "/vagrant", disabled: true

  # The unused disk for the storage task.
  config.vm.disk :disk, size: "1GB", name: "labdisk"

  config.vm.provider "virtualbox" do |vb|
    vb.name = "practice-lab1"
    vb.memory = 2048
    # One processor on purpose. With two, this image boots without a network on
    # Windows hosts where Hyper-V or WSL2 is active (tested 4 Dec 2026 with
    # VirtualBox 7.2.22), and the tasks do not need a second one.
    vb.cpus = 1
  end

  config.vm.provision "file", source: "provision/setup.sh", destination: "/tmp/lab/provision/setup.sh"
  config.vm.provision "file", source: "check.sh", destination: "/tmp/lab/check.sh"
  # Every login from the host arrives from one address (the VirtualBox NAT gateway).
  # The server's SSH rate limiter treats a few dropped connections from it as an
  # attack and then refuses all logins for minutes, so exempt that address.
  # This is done here, for the local virtual machine only, and not in setup.sh.
  config.vm.provision "shell", inline: <<-SHELL
    echo 'PerSourcePenaltyExemptList 10.0.2.2' > /etc/ssh/sshd_config.d/10-lab-host.conf
    sshd -t && systemctl reload sshd
    bash /tmp/lab/provision/setup.sh
  SHELL
end
