#!/bin/bash
# Database restore (backup role). Run as root: sudo restore-db.sh [file]
# Without argument: the most recent backup.
# 1) checks the checksum; 2) restores into a TEMPORARY database and compares;
# 3) replaces the real database only if you type OUI. Galera copies the restore to all nodes.
set -euo pipefail
source /etc/default/backup-db

F=${1:-$(ls -1 "$BACKUP_DIR/$DB"-*.sql.gz | sort -r | head -1)}
TMP="${DB}_restore"
echo "Sauvegarde choisie : $F"

# 1) Integrity: is the file exactly the one written at backup time?
(cd "$(dirname "$F")" && sha256sum -c "$(basename "$F").sha256")

# 2) Dry-run restore into a temporary database (the real database is not touched)
mysql -e "DROP DATABASE IF EXISTS \`$TMP\`; CREATE DATABASE \`$TMP\`"
gunzip -c "$F" | mysql "$TMP"
echo "Etudiants dans la base actuelle  : $(mysql -N -e "SELECT COUNT(*) FROM \`$DB\`.etudiants")"
echo "Etudiants dans la sauvegarde     : $(mysql -N -e "SELECT COUNT(*) FROM \`$TMP\`.etudiants")"
echo "Presents dans la sauvegarde mais absents de la base actuelle :"
mysql -t -e "SELECT s.cin, s.nom, s.prenom FROM \`$TMP\`.etudiants s LEFT JOIN \`$DB\`.etudiants a ON a.cin = s.cin WHERE a.cin IS NULL"

# 3) Replacement of the real database, after confirmation
read -r -p "Remplacer la base $DB par cette sauvegarde ? Tape OUI pour confirmer : " R
if [ "$R" = "OUI" ]; then
  T0=$(date +%s%N)
  gunzip -c "$F" | mysql "$DB"
  T1=$(date +%s%N)
  echo "Base $DB restauree en $(( (T1 - T0) / 1000000 )) ms"
else
  echo "Rien n'a ete change."
fi
mysql -e "DROP DATABASE \`$TMP\`"
