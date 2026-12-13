#!/bin/bash
# Failover test: haproxy1 fails, the VIP must move to haproxy2
# Run in the ansible VM: bash test-basculement.sh
cd ~/ansible
echo "== 1. Avant la panne : VIP sur haproxy1 =="
ansible haproxy -m shell -a "ip -br a show eth1"

echo "== 2. Panne simulee : on masque et arrete HAProxy sur haproxy1 =="
ansible haproxy1 -m shell -a "systemctl mask haproxy && systemctl stop haproxy && systemctl is-active haproxy || true"
sleep 6

echo "== 3. Apres la panne : la VIP doit etre sur haproxy2 =="
ansible haproxy -m shell -a "ip -br a show eth1"
echo "== 4. Le site repond toujours via la VIP (200) =="
ansible webservers -m shell -a "curl -sk -o /dev/null -w '%{http_code}' https://10.5.5.100/login.php"

echo "== 5. Reparation : on relance HAProxy sur haproxy1 =="
ansible haproxy1 -m shell -a "systemctl unmask haproxy && systemctl start haproxy"
sleep 6

echo "== 6. La VIP doit etre revenue sur haproxy1 (priorite 100 > 90) =="
ansible haproxy -m shell -a "ip -br a show eth1"
