#!/bin/sh
set -e

INTERVAL="${BACKUP_INTERVAL_SECONDS:-21600}"
RETENTION="${BACKUP_RETENTION_DAYS:-7}"

mkdir -p /backups
echo "[Node 3 Backup] Memulai layanan backup otomatis MySQL tiap ${INTERVAL} detik..."

while true; do
    TS=$(date +"%Y%m%d_%H%M%S")
    OUT="/backups/${DB_DATABASE}_${TS}.sql.gz"
    echo "[Node 3 Backup] Mengeksekusi mysqldump ke ${OUT} ..."
    if mysqldump -h "${DB_HOST}" -P "${DB_PORT:-3306}" -u "${DB_USERNAME}" -p"${DB_PASSWORD}" \
        --single-transaction --quick --no-tablespaces "${DB_DATABASE}" | gzip > "${OUT}"; then
        echo "[Node 3 Backup] Backup berhasil: ${OUT}"
        find /backups -name "*.sql.gz" -type f -mtime +"${RETENTION}" -delete
    else
        echo "[Node 3 Backup] Peringatan: mysqldump gagal pada percobaan ini."
        rm -f "${OUT}"
    fi
    sleep "${INTERVAL}"
done
