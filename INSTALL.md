## 1. Prerequisites
1. **Install GNU `rsync` via Homebrew:**
   ```zsh
   brew install rsync
   ```
2. **Make sure the backup script is executable:**
   ```zsh
   chmod +x ~/workspace/macos-cli-backup/backup.sh
   ```
---
## 2. Automate the LaunchAgent (`launchd`) (optional)
Run this single block in Terminal to create and load `~/Library/LaunchAgents/com.local.macosbackup.plist` using your current user paths automatically:
```zsh
mkdir -p ~/Library/LaunchAgents ~/Library/Logs
cat > ~/Library/LaunchAgents/com.local.macosbackup.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.local.macosbackup</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/zsh</string>
        <string>${HOME}/workspace/macos-cli-backup/backup.sh</string>
    </array>
    <key>StartOnMount</key>
    <true/>
    <key>ThrottleInterval</key>
    <integer>60</integer>
    <key>StandardOutPath</key>
    <string>${HOME}/Library/Logs/macos_backup.launchd.log</string>
    <key>StandardErrorPath</key>
    <string>${HOME}/Library/Logs/macos_backup.launchd.err</string>
</dict>
</plist>
EOF
launchctl bootout "gui/$(id -u)/com.local.macosbackup" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.local.macosbackup.plist
```
---
## 3. Grant Full Disk Access
When `WD_1TB` mounts, `launchd` triggers `backup.sh` via `/bin/zsh`, which opens a **Terminal** window to run the backup. macOS requires **Full Disk Access** for **Terminal** (and `/bin/zsh`) to back up protected folders inside `~/Library` (Mail, Messages, Safari, etc.):
1. Open **System Settings → Privacy & Security → Full Disk Access**.
2. Enable **Terminal** (in `/System/Applications/Utilities/Terminal.app`).
3. Also click **+**, press **Cmd + Shift + G**, type `/bin/zsh`, and click **Open**.
---
## 4. Verify & Test
* **Check LaunchAgent status:**
  ```zsh
  launchctl print "gui/$(id -u)/com.local.macosbackup"
  ```
* **Dry run first (recommended):** Temporarily add `-n` to `RSYNC_OPTS` in `~/workspace/macos-cli-backup/backup.sh` and run it manually to preview what will be copied/deleted.
* **Plug in `WD_1TB`:** A **Terminal** window will pop open automatically and show live backup progress.
---
## Uninstall / Disable
```zsh
launchctl bootout "gui/$(id -u)/com.local.macosbackup"
rm -f ~/Library/LaunchAgents/com.local.macosbackup.plist
```
