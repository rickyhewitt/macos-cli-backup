#!/usr/bin/env zsh

#
# macos backup script
# 28-11-2026
#
# uses rsync to backup files to external drive on mount
# with GUI feedback (open terminal)
#
# mostly vibe coded with Gemini - Hydrogen
# intended for my personal use, but feel free to adapt for your own use.
#
# rickyhewitt.dev

set -u

# --- Configuration ---
DRIVE_NAME="WD_1TB"
DRIVE_PATH="/Volumes/${DRIVE_NAME}"
HOST_NAME="$(hostname -s)"
BACKUP_DIR="${DRIVE_PATH}/backup/${HOST_NAME}"
LOG_FILE="${HOME}/Library/Logs/macos_backup.log"
LOCK_DIR="/tmp/macos_backup.lock"

if [ -x "/opt/homebrew/bin/rsync" ]; then
  RSYNC_BIN="/opt/homebrew/bin/rsync"
elif [ -x "/usr/local/bin/rsync" ]; then
  RSYNC_BIN="/usr/local/bin/rsync"
else
  RSYNC_BIN="rsync"
fi

notify() {
  local message="$1"
  osascript -e "display notification \"${message}\" with title \"macOS Backup\"" >/dev/null 2>&1 || true
}

# 1. Verify the SSD is actually mounted
if ! mount | grep -q " on ${DRIVE_PATH} "; then
  echo "$(date '+%Y-%m-%d %H:%M:%S') - Drive '${DRIVE_NAME}' is not mounted. Skipping backup."
  exit 0
fi

# 2. If launched non-interactively (e.g., via launchd), pop open a GUI Terminal window
if [ ! -t 1 ] && [ "${BACKUP_NO_GUI:-0}" != "1" ]; then
  if [ -d "${LOCK_DIR}" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') - Backup already running. Exiting."
    exit 0
  fi
  open -a Terminal "$0"
  exit 0
fi

# 3. Prevent overlapping runs (e.g., if another volume mounts mid-backup)
if ! mkdir "${LOCK_DIR}" 2>/dev/null; then
  echo "$(date '+%Y-%m-%d %H:%M:%S') - Backup already running. Exiting."
  exit 0
fi

cleanup() {
  rmdir "${LOCK_DIR}" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

notify "Starting backup to ${DRIVE_NAME}..."

# 4. Ensure destination folders exist
mkdir -p "${BACKUP_DIR}/home" "${BACKUP_DIR}/Applications" "${HOME}/Library/Logs"

# Common rsync options (Homebrew GNU rsync):
# -a : archive mode (recursive, preserves symlinks, permissions, timestamps, etc.)
# -h : human-readable sizes
# -v : verbose
# --progress : show per-file transfer progress
# --delete : remove files from backup that were deleted from source
# (Add -n for a dry run without copying or deleting anything)
RSYNC_OPTS=(
  -ahv
  --progress
  --delete
  --exclude=".DS_Store"
  --exclude=".Trash"
  --exclude=".Trash/"
  --exclude="/Library/"
  --exclude=".cache/"
  --exclude="Caches/"
  --exclude="*.cache"
  --exclude=".tmp/"
  --exclude="*.tmp"
  --exclude=".ollama/"
  --exclude=".codex/"
  --exclude="/.config/"
)

echo "=== Backup started: $(date '+%Y-%m-%d %H:%M:%S') (using ${RSYNC_BIN}) ===" | tee -a "${LOG_FILE}"

# 5. Back up Home directory
echo "--- Backing up ${HOME} ---" | tee -a "${LOG_FILE}"
"${RSYNC_BIN}" "${RSYNC_OPTS[@]}" "${HOME}/" "${BACKUP_DIR}/home/" 2>&1 | tee -a "${LOG_FILE}"
HOME_STATUS=${pipestatus[1]}

# 6. Back up /Applications
echo "--- Backing up /Applications ---" | tee -a "${LOG_FILE}"
"${RSYNC_BIN}" "${RSYNC_OPTS[@]}" "/Applications/" "${BACKUP_DIR}/Applications/" 2>&1 | tee -a "${LOG_FILE}"
APPS_STATUS=${pipestatus[1]}

echo "=== Backup finished: $(date '+%Y-%m-%d %H:%M:%S') (home=${HOME_STATUS}, apps=${APPS_STATUS}) ===" | tee -a "${LOG_FILE}"

if [ "${HOME_STATUS}" -eq 0 ] && [ "${APPS_STATUS}" -eq 0 ]; then
  notify "Backup to ${DRIVE_NAME} complete!"
else
  notify "Backup finished with warnings (home=${HOME_STATUS}, apps=${APPS_STATUS}). Check log."
fi
