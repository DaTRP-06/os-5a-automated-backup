#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

PROJECT_BASE_DIR="${PROJECT_BASE_DIR:-${REPO_ROOT}}"
if [ -f "${REPO_ROOT}/config/backup.conf" ]; then
    source "${REPO_ROOT}/config/backup.conf"
fi

LOCK_FILE="${LOCK_FILE:-/tmp/backup_5a.lock}"
LOG_FILE="${LOG_FILE:-${REPO_ROOT}/logs/backup.log}"
REPORT_FILE="${REPORT_FILE:-${REPO_ROOT}/output/laporan.txt}"

mkdir -p "$(dirname "$LOCK_FILE")" "$(dirname "$LOG_FILE")" "$(dirname "$REPORT_FILE")"

# [MEMBER 5] Operational logging helper
log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# [MEMBER 1] Delegate CLI & source directory validation to scripts/validate.sh
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <source_dir> <dest_dir>" >&2
    exit "${EXIT_ERR_SOURCE:-2}"
fi

SRC_DIR="$1"
DEST_DIR="$2"

if ! bash "${SCRIPT_DIR}/validate.sh" -s "$SRC_DIR" -d "$DEST_DIR" -c "${REPO_ROOT}/config/backup.conf"; then
    log_msg "ERROR [VALIDATE]: Input validation failed for source='$SRC_DIR' dest='$DEST_DIR'."
    exit "${EXIT_ERR_SOURCE:-2}"
fi

# [MEMBER 5] Concurrency lock (Critical Section protection)
exec 200>"$LOCK_FILE"
if ! flock -n 200; then
    log_msg "ERROR [LOCK]: Lock active ($LOCK_FILE). Another backup process is already running."
    exit "${EXIT_ERR_LOCK:-6}"
fi

# [MEMBER 2] Check destination write permissions & create timestamped archive
if [ ! -d "$DEST_DIR" ] || [ ! -w "$DEST_DIR" ]; then
    log_msg "ERROR [ARCHIVE]: Destination directory '$DEST_DIR' is not writable."
    exit "${EXIT_ERR_ARCHIVE:-3}"
fi

chmod "${DIR_MODE:-750}" "$DEST_DIR" 2>/dev/null || true

TIMESTAMP=$(date "+${TIMESTAMP_FORMAT:-%Y%m%d_%H%M%S}")
ARCHIVE_NAME="${ARCHIVE_PREFIX:-backup}_${TIMESTAMP}${ARCHIVE_EXT:-.tar.gz}"
ARCHIVE_PATH="${DEST_DIR}/${ARCHIVE_NAME}"

# Optional delay via TEST_SLEEP env var to test concurrent lock collisions
sleep "${TEST_SLEEP:-0}"

if ! tar -czf "$ARCHIVE_PATH" -C "$(dirname "$SRC_DIR")" "$(basename "$SRC_DIR")" 2>/dev/null; then
    log_msg "ERROR [ARCHIVE]: Failed to create archive '$ARCHIVE_PATH'."
    exit "${EXIT_ERR_ARCHIVE:-3}"
fi

chown "${BACKUP_USER:-$(whoami)}:${BACKUP_GROUP:-$(id -gn)}" "$ARCHIVE_PATH" 2>/dev/null || true
chmod "${ARCHIVE_MODE:-640}" "$ARCHIVE_PATH"

# [MEMBER 3] Generate and verify SHA-256 checksum via scripts/verify.sh
source "${SCRIPT_DIR}/verify.sh"
if ! generate_checksum "$ARCHIVE_PATH" || ! verify_checksum "$ARCHIVE_PATH"; then
    log_msg "ERROR [VERIFY]: Checksum generation or verification failed for '$ARCHIVE_PATH'."
    exit "${EXIT_ERR_VERIFY:-4}"
fi

CHECKSUM=$(awk '{print $1}' "${ARCHIVE_PATH}.sha256")

# [MEMBER 5] Generate summary report for Docker read-only inspection
cat << REPORT > "$REPORT_FILE"
==================================================
LAPORAN OTOMASI BACKUP & PEMULIHAN DATA (TOPIK 5A)
==================================================
Waktu Eksekusi   : $(date '+%Y-%m-%d %H:%M:%S')
Direktori Sumber : $SRC_DIR
Direktori Tujuan : $DEST_DIR
Nama Arsip       : $ARCHIVE_NAME
SHA256 Checksum  : $CHECKSUM
Status Backup    : BERHASIL (EXIT 0)
==================================================
REPORT

log_msg "SUCCESS [BACKUP]: Archive '$ARCHIVE_NAME' created & verified (SHA256: $CHECKSUM)"
exit "${EXIT_OK:-0}"
