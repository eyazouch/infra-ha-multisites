#!/bin/bash
# Publishes the state of the last backup for Prometheus (node-exporter "textfile" collector).
# Started by backup-db.service ONLY AFTER a successful backup (ExecStartPost), as root.
set -euo pipefail
source /etc/default/backup-db

LAST=$(ls -1 "$BACKUP_DIR/$DB"-*.sql.gz | sort -r | head -1)
OUT=/var/lib/prometheus/node-exporter/backup.prom
# Writes to a temporary file then renames it: node-exporter never reads a half-written file
cat > "$OUT.$$" <<EOF
# HELP backup_last_success_timestamp_seconds Heure (epoch) de la derniere sauvegarde reussie
# TYPE backup_last_success_timestamp_seconds gauge
backup_last_success_timestamp_seconds{db="$DB"} $(date +%s)
# HELP backup_last_size_bytes Taille de la derniere sauvegarde (octets, compressee)
# TYPE backup_last_size_bytes gauge
backup_last_size_bytes{db="$DB"} $(stat -c %s "$LAST")
# HELP backup_files Nombre de sauvegardes gardees sur la VM
# TYPE backup_files gauge
backup_files{db="$DB"} $(ls -1 "$BACKUP_DIR/$DB"-*.sql.gz | wc -l)
EOF
chmod 644 "$OUT.$$"
mv "$OUT.$$" "$OUT"
