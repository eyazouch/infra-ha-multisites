# -*- mode: ruby -*-
# Vagrantfile - Site A (yeya) - LAN 10.5.5.0/24 - OPNsense gateway 10.5.5.1
# Same model as Site C: Vagrant creates the VMs + the network,
# the services (MySQL, web, HAProxy, Keepalived) are installed by Ansible.
# Difference: no WSL. Ansible runs in a 5th VM "ansible" (10.5.5.20)
# which configures the 4 other VMs through the lan-siteA LAN.
# The old version (Ubuntu shell provisioning) is kept in Vagrantfile.ancien-ubuntu.

# The VMs: name => IP, RAM (MB), CPU   (the ansible VM is created last)
MACHINES = {
  "haproxy1" => { ip: "10.5.5.5",  ram: 512,  cpu: 1 },  # HAProxy + Keepalived (MASTER)
  "haproxy2" => { ip: "10.5.5.6",  ram: 512,  cpu: 1 },  # HAProxy + Keepalived (BACKUP)
  "web"      => { ip: "10.5.5.7",  ram: 768,  cpu: 1 },  # Nginx + PHP
  "mysql"    => { ip: "10.5.5.8",  ram: 1024, cpu: 1 },  # Database
  "k3s-master" => { ip: "10.5.5.10", ram: 2048, cpu: 2 }, # k3s: control plane (+ pods)
  "k3s-worker" => { ip: "10.5.5.11", ram: 2048, cpu: 2 }, # k3s: worker (pods)
  "ansible"  => { ip: "10.5.5.20", ram: 512,  cpu: 1 }   # Ansible control node
}

Vagrant.configure("2") do |config|                          # start of the configuration (version 2)
  config.vm.box = "debian/bookworm64"                       # Lightweight Debian 12, no graphical interface
  config.vm.box_check_update = false                        # do not check for image updates
  config.vm.boot_timeout = 1200                             # extra time in case the PC is slow
  config.vm.synced_folder ".", "/vagrant", disabled: true   # no shared folder (useless, source of errors)

  MACHINES.each do |name, m|                                # loop: creates one VM per entry
    config.vm.define name do |node|                         # declares the VM
      node.vm.hostname = name                               # VM hostname

      node.vm.provider "virtualbox" do |vb|                 # VirtualBox-specific settings
        vb.name   = "siteA-#{name}"                         # name shown in VirtualBox
        vb.memory = m[:ram]                                 # allocated RAM
        vb.cpus   = m[:cpu]                                 # number of CPUs
        # NIC 1 = temporary Vagrant NAT. By default it uses 10.0.2.0/24,
        # like the old Site A LAN: it is moved to avoid any conflict.
        vb.customize ["modifyvm", :id, "--natnet1", "192.168.250.0/24"]
        # NIC 2 = lan-siteA internal network (the same as the OPNsense LAN NIC)
        vb.customize ["modifyvm", :id, "--nic2", "intnet", "--intnet2", "lan-siteA"]
        # Promiscuous mode on the LAN NIC (required for VRRP / the Keepalived VIP)
        vb.customize ["modifyvm", :id, "--nicpromisc2", "allow-all"]
      end

      # Static network configuration of NIC 2 (no DHCP on lan-siteA)
      node.vm.provision "reseau", type: "shell", inline: <<-SHELL
        printf 'auto eth1\niface eth1 inet static\n  address #{m[:ip]}\n  netmask 255.255.255.0\n' > /etc/network/interfaces.d/eth1
        ifup eth1 || true
      SHELL

      # Lab public key: allows the ansible VM to connect over SSH
      node.vm.provision "cle-pub", type: "file", source: "keys/id_lab.pub", destination: "/tmp/id_lab.pub"
      node.vm.provision "autoriser", type: "shell", inline: <<-SHELL
        grep -qf /tmp/id_lab.pub /home/vagrant/.ssh/authorized_keys || cat /tmp/id_lab.pub >> /home/vagrant/.ssh/authorized_keys
      SHELL

      if name == "ansible"
        # Lab private key (to connect to the 4 other VMs)
        node.vm.provision "cle-priv", type: "file", source: "keys/id_lab", destination: "/home/vagrant/.ssh/id_lab"
        node.vm.provision "installer-ansible", type: "shell", inline: <<-SHELL
          chmod 600 /home/vagrant/.ssh/id_lab
          chown vagrant:vagrant /home/vagrant/.ssh/id_lab
          export DEBIAN_FRONTEND=noninteractive
          apt-get update -qq
          apt-get install -y -qq ansible
          ansible --version | head -1
        SHELL
      end
    end
  end
end
