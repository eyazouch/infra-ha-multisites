#!/bin/bash
# Copies the backups to the ansible VM (backup role). Started by pull-backups.service, user vagrant.
# The ansible VM PULLS the files: the mysql VM has no access here,
# so if it is compromised, it cannot delete these copies.
set -euo pipefail
source /etc/default/pull-backups

mkdir -p "$DEST"
# rsync: copies only new files. No --delete: a file deleted on mysql stays here.
rsync -a -e "ssh -i $KEY -o BatchMode=yes -o StrictHostKeyChecking=accept-new" \
  "vagrant@$SRC:$SRC_DIR/" "$DEST/"
# Keep DAYS days of copies
find "$DEST" -name '*.sql.gz*' -mtime +"$DAYS" -delete
# Check that each copy is identical to the original (sha256 checksums)
cd "$DEST" && sha256sum --quiet -c ./*.sha256
echo "Copie OK : $(ls -1 "$DEST"/*.sql.gz | wc -l) sauvegardes dans $DEST"
