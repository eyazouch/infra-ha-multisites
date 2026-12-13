#!/bin/bash
# Checks the default route through OPNsense (run in the ansible VM: bash verif-network.sh)
cd ~/ansible
echo "== Route par defaut (doit etre : default via 10.5.5.1 dev eth1) =="
ansible all -m shell -a "ip route | grep default"
echo "== Ping d'OPNsense depuis la VM web =="
ansible webservers -m shell -a "ping -c 2 -W 2 10.5.5.1"
echo "== Internet via OPNsense depuis la VM web (ping 8.8.8.8) =="
ansible webservers -m shell -a "ping -c 2 -W 2 8.8.8.8"
echo "== Chemin emprunte (le 1er saut doit etre 10.5.5.1) =="
ansible webservers -m apt -a "name=traceroute state=present" >/dev/null
ansible webservers -m shell -a "traceroute -n -m 3 8.8.8.8"
