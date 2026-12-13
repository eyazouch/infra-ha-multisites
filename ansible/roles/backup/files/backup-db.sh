#!/bin/bash
# Database backup (backup role). Started by backup-db.service, as the Linux user "backup".
# Settings (folder, database, retention): /etc/default/backup-db, written by Ansible.
# set -e: stop at the first error; -u: unknown variable = error;
# pipefail: if mysqldump fails in "mysqldump | gzip", the whole line fails.
set -euo pipefail
source /etc/default/backup-db

cd "$BACKUP_DIR"
# File name: database-YYYYMMDD-HHMM.sql.gz (alphabetical order = chronological order)
F="$DB-$(date +%Y%m%d-%H%M).sql.gz"
# Created files readable only by the owner and its group (not by others)
umask 027

# 1) The dump. --single-transaction: consistent snapshot of the database without blocking writes
#    (InnoDB). Local socket connection: MariaDB recognizes the Linux user
#    "backup" (unix_socket), so no password. We first write to a .tmp file.
mysqldump --single-transaction --skip-lock-tables "$DB" | gzip -9 > "$F.tmp"

# 2) Check that the file can be read back, otherwise discard it (and the service fails)
gzip -t "$F.tmp"
mv "$F.tmp" "$F"
# 3) sha256 checksum: later proves the file was not damaged during the copy
sha256sum "$F" > "$F.sha256"

# 4) Rotation: keep the KEEP_HOURLY most recent, plus the most recent of each
#    of the last KEEP_DAILY days; delete the rest.
mapfile -t ALL < <(ls -1 "$DB"-*.sql.gz | sort -r)
# "=()": empty but defined arrays (otherwise "set -u" treats them as unknown)
declare -A KEEP=() DAYS=()
for i in "${!ALL[@]}"; do
  f=${ALL[$i]}
  day=$(echo "$f" | sed -E 's/.*-([0-9]{8})-[0-9]{4}\.sql\.gz$/\1/')
  if [ "$i" -lt "$KEEP_HOURLY" ]; then KEEP[$f]=1; fi
  if [ -z "${DAYS[$day]:-}" ] && [ "${#DAYS[@]}" -lt "$KEEP_DAILY" ]; then DAYS[$day]=1; KEEP[$f]=1; fi
done
for f in "${ALL[@]}"; do
  if [ -z "${KEEP[$f]:-}" ]; then rm -f "$f" "$f.sha256"; fi
done

echo "Sauvegarde OK : $BACKUP_DIR/$F ($(stat -c %s "$F") octets), ${#KEEP[@]} fichiers gardes"
