#!/bin/bash
# Checks of the web role (run in the ansible VM: bash verif-web.sh)
cd ~/ansible
# curl is not installed by default on Debian: it is added on the web VM
ansible webservers -m apt -a "name=curl state=present update_cache=true" >/dev/null
echo "== Page de connexion (doit afficher 200) =="
ansible webservers -m shell -a "curl -s -o /dev/null -w '%{http_code}' http://10.5.5.7/login.php"
echo "== Page protegee sans connexion (doit afficher 302 = redirection) =="
ansible webservers -m shell -a "curl -s -o /dev/null -w '%{http_code}' http://10.5.5.7/index.php"
echo "== La page est joignable depuis haproxy1 =="
ansible haproxy1 -m uri -a "url=http://10.5.5.7/login.php" | grep -E '"status"|SUCCESS|FAILED'
echo "== Compte admin dans la base (doit afficher admin) =="
ansible db -m shell -a "mysql -e 'SELECT username FROM app_db.admins'"
