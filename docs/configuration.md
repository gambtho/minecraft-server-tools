# Configuration Guide

Complete reference for all configuration options in `serverconf.sh`.

## Table of Contents

- [Server Settings](#server-settings)
- [Java & Performance](#java--performance)
- [tmux Configuration](#tmux-configuration)
- [Backup Settings](#backup-settings)
- [Notification Settings](#notification-settings)
- [Advanced Options](#advanced-options)

---

## Server Settings

### Basic Configuration

```bash
# Java executable path
JRE_JAVA="java"
# Can be absolute path: "/usr/lib/jvm/java-17-openjdk/bin/java"

# Server JAR file
JAR="paper.jar"
# Options: paper.jar, spigot.jar, server.jar (vanilla)

# JAR arguments
JAR_ARGS="-nogui"
# Add: --nogui for headless, --port 25566 for custom port

# World name (auto-detected from server.properties)
WORLD_NAME="world"

# Server log file
LOGFILE="logs/latest.log"

# PID file location
PIDFILE="server-screen.pid"
```

---

## Java & Performance

### Memory Allocation

```bash
# Aikar's optimized flags (recommended for Paper/Spigot)
JVM_ARGS="-Xms10G -Xmx10G -XX:+UseG1GC -XX:+ParallelRefProcEnabled ..."
```

**Memory Guidelines:**

| Server Size | Players | Recommended RAM | Example |
|-------------|---------|-----------------|---------|
| Small | 1-10 | 2-4 GB | `-Xms2G -Xmx4G` |
| Medium | 10-20 | 4-8 GB | `-Xms4G -Xmx8G` |
| Large | 20-50 | 8-16 GB | `-Xms10G -Xmx10G` |
| Very Large | 50+ | 16+ GB | `-Xms16G -Xmx16G` |

**Important:** Don't allocate all system RAM to Minecraft!
- Leave 1-2GB for OS
- Leave space for backup operations
- Monitor with `free -h` and `htop`

### JVM Flags Explained

```bash
# Heap size (must match!)
-Xms10G                         # Initial heap size
-Xmx10G                         # Maximum heap size

# Garbage collector
-XX:+UseG1GC                    # Use G1 garbage collector
-XX:MaxGCPauseMillis=200        # Target max pause time

# G1GC tuning
-XX:G1NewSizePercent=30         # Min young gen size
-XX:G1MaxNewSizePercent=40      # Max young gen size
-XX:G1HeapRegionSize=8M         # Heap region size
-XX:G1ReservePercent=20         # Reserve memory
```

For detailed explanation: https://mcflags.emc.gs

---

## tmux Configuration

```bash
# Session name
TMUX_WINDOW="minecraft"

# Socket directory (created automatically)
TMUX_SOCKET_DIR="${TMUX_SOCKET_DIR:-$PWD/tmux}"

# Socket file
TMUX_SOCKET="$TMUX_SOCKET_DIR/mc_tmux_socket"
```

**Multi-user Setup:**

```bash
# For shared access, use shared directory:
TMUX_SOCKET_DIR="/var/run/minecraft-tmux"

# Then set permissions:
sudo mkdir -p /var/run/minecraft-tmux
sudo chown minecraft:minecraft-admin /var/run/minecraft-tmux
sudo chmod 770 /var/run/minecraft-tmux

# Add users to minecraft-admin group:
sudo usermod -aG minecraft-admin username
```

---

## Backup Settings

### Backend Selection

```bash
# Choose backup backend
BACKUP_BACKEND="tar"    # Options: tar, bup, borg
```

See [Backup Strategies](backup-strategies.md) for choosing the right backend.

### Backup Directories

```bash
# Current year as subdirectory (recommended)
CUR_YEAR=$(date +"%Y")

# Local backup only
BACKUP_DIRS=("$PWD/.bak/$CUR_YEAR")

# Multiple locations (recommended)
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"
    "/mnt/backup/minecraft/$CUR_YEAR"
)

# Remote backup via SSH
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"
    "backup-user@backup-server:/backups/minecraft/$CUR_YEAR"
)
```

**Important:** Use absolute paths for local directories!

### Backup Timing

```bash
# Wait times for server operations (seconds)
SAVE_WAIT_INITIAL=1     # Initial wait before checking save
SAVE_WAIT_CHECK=1       # Wait between save status checks
SAVE_WAIT_POST=2        # Wait after save completes
PLAYER_LIST_WAIT=1      # Wait for player list response

# Timeouts
PLAYER_CHECK_TIMEOUT=30 # Player detection timeout
SAVE_TIMEOUT=60         # Save operation timeout
```

### Backup Retention

```bash
# TAR backend: Delete backups older than N days
TAR_RETENTION_DAYS=7

# BUP backend: Info only (bup doesn't auto-delete)
BUP_RETENTION_DAYS=30

# BORG backend: Automatic pruning policy
BORG_KEEP_MINUTELY=2    # Keep 2 minutely backups
BORG_KEEP_HOURLY=24     # Keep 24 hourly backups
BORG_KEEP_DAILY=7       # Keep 7 daily backups
BORG_KEEP_WEEKLY=4      # Keep 4 weekly backups
BORG_KEEP_MONTHLY=6     # Keep 6 monthly backups
```

### Backup Verification

```bash
# 0 = Don't check backups after creation
# 1 = Check only local backups
# 2 = Check local AND remote backups (slow)
BACKUP_CHECK_MODE=1
```

**Recommendation:** Use `1` for daily backups, `2` for critical/weekly checks.

### Incremental Backups (TAR only)

```bash
# Enable incremental backups
TAR_INCREMENTAL=false        # Set to true to enable
TAR_SNAPSHOT_FILE="$PWD/.tar_snapshot"
```

**Note:** Incremental backups reduce size but require all previous backups to restore.

### Backup Hooks

```bash
# Run before backup starts
BACKUP_PRE_HOOK=""
# Example: BACKUP_PRE_HOOK="./pre-backup-script.sh"

# Run after successful backup
BACKUP_HOOK=""
# Examples:
# BACKUP_HOOK="echo 'Backup completed' | mail -s 'Minecraft Backup' admin@example.com"
# BACKUP_HOOK="rclone sync .bak/ remote:minecraft-backups/"
# BACKUP_HOOK="curl -X POST https://healthcheck.io/YOUR-UUID"
```

### Purgeable Directories

```bash
# Directories where old backups should be deleted
PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")

# Don't purge remote backups (usually):
# PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")
# Leave remote dirs out to keep all remote backups
```

---

## Notification Settings

### Email Notifications

```bash
NOTIFY_EMAIL="admin@example.com"
```

Requires `mail` command (mailutils package).

### Discord Webhooks

```bash
NOTIFY_DISCORD_WEBHOOK="https://discord.com/api/webhooks/YOUR/WEBHOOK"
```

Create webhook in Discord: Server Settings → Integrations → Webhooks

### Slack Webhooks

```bash
NOTIFY_SLACK_WEBHOOK="https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
```

### Custom Notifications

```bash
# Run custom command with level and message
NOTIFY_CUSTOM_COMMAND='./notify.sh "$1" "$2"'
```

Example `notify.sh`:
```bash
#!/bin/bash
LEVEL="$1"
MESSAGE="$2"
echo "[$LEVEL] $MESSAGE" >> /var/log/minecraft-notifications.log
```

### Notification Levels

```bash
# Enable/disable specific notification types (1=on, 0=off)
NOTIFY_ON_BACKUP_SUCCESS=1    # Notify on successful backup
NOTIFY_ON_BACKUP_FAILURE=1    # Notify on backup failure
NOTIFY_ON_SERVER_START=0      # Notify when server starts
NOTIFY_ON_SERVER_STOP=0       # Notify when server stops
```

---

## Advanced Options

### Disk Space Management

```bash
# Force backup even if disk space appears insufficient
# NOT RECOMMENDED - use only if disk check is inaccurate
BACKUP_FORCE_INSUFFICIENT_SPACE=0
```

### Temporary Directory

```bash
# Directory for temporary files during backup
TEMP_DIR="${TMPDIR:-/tmp}"

# For faster backups with large worlds, use SSD:
# TEMP_DIR="/mnt/ssd/tmp"
```

### Logging

```bash
# Enable JSON-formatted logging
STRUCTURED_LOGGING=false

# Log to file (in addition to stdout/stderr)
LOG_FILE=""
# LOG_FILE="/var/log/minecraft-server.log"

# Verbose output (debug messages)
VERBOSE=0
# VERBOSE=1  # for troubleshooting
```

### State Management

```bash
# State file location (JSON format)
STATE_FILE="${STATE_FILE:-$PWD/server_state.json}"
```

View state: `./server.sh state`

### Status File

```bash
# Status file for monitoring
STATUS_FILE="${STATUS_FILE:-$PWD/server_status.json}"
```

View status: `./server.sh health`

---

## Example Configurations

### Small Home Server (2-5 players)

```bash
JVM_ARGS="-Xms2G -Xmx2G -XX:+UseG1GC ..."
JAR="paper.jar"
BACKUP_BACKEND="tar"
BACKUP_DIRS=("$PWD/.bak/$CUR_YEAR")
TAR_RETENTION_DAYS=14
BACKUP_CHECK_MODE=1
NOTIFY_EMAIL="admin@example.com"
```

### Medium Server (10-20 players) with Remote Backup

```bash
JVM_ARGS="-Xms6G -Xmx6G -XX:+UseG1GC ..."
JAR="paper.jar"
BACKUP_BACKEND="borg"
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"
    "backups@nas:/volume1/minecraft/$CUR_YEAR"
)
BORG_KEEP_DAILY=14
BORG_KEEP_WEEKLY=8
BACKUP_CHECK_MODE=1
NOTIFY_DISCORD_WEBHOOK="https://discord.com/..."
```

### Large Production Server (50+ players)

```bash
JVM_ARGS="-Xms16G -Xmx16G -XX:+UseG1GC ..."
JAR="paper.jar"
BACKUP_BACKEND="borg"
BACKUP_DIRS=(
    "/ssd/minecraft/.bak/$CUR_YEAR"
    "backups@backup-1:/data/minecraft/$CUR_YEAR"
    "backups@backup-2:/data/minecraft/$CUR_YEAR"
)
BORG_KEEP_HOURLY=48
BORG_KEEP_DAILY=30
BORG_KEEP_WEEKLY=12
BORG_KEEP_MONTHLY=12
BACKUP_CHECK_MODE=2
TEMP_DIR="/ssd/tmp"
STRUCTURED_LOGGING=true
LOG_FILE="/var/log/minecraft/server.log"
NOTIFY_EMAIL="ops@example.com"
NOTIFY_DISCORD_WEBHOOK="https://discord.com/..."
NOTIFY_SLACK_WEBHOOK="https://hooks.slack.com/..."
```

---

## Configuration Validation

Test your configuration:

```bash
# Check if dependencies are installed
./server.sh status

# Test backup (won't actually create backup in test mode)
# Just verifies paths and permissions
ls -la .bak/

# Monitor logs during operation
tail -f logs/latest.log
```

---

## See Also

- [Installation Guide](installation.md)
- [Backup Strategies](backup-strategies.md)
- [Operations Guide](operations.md)
- [Disaster Recovery](disaster-recovery.md)
