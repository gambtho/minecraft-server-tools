# serverconf.sh
# configuration file for server.sh minecraft server
# management script

VERBOSE=0

#CONFIG
JRE_JAVA="java"
JVM_ARGS="-Xms10G -Xmx10G -XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:G1HeapWastePercent=5 -XX:G1MixedGCCountTarget=4 -XX:InitiatingHeapOccupancyPercent=15 -XX:G1MixedGCLiveThresholdPercent=90 -XX:G1RSetUpdatingPauseTimePercent=5 -XX:SurvivorRatio=32 -XX:+PerfDisableSharedMem -XX:MaxTenuringThreshold=1 -Dusing.aikars.flags=https://mcflags.emc.gs -Daikars.new.flags=true"
JAR="paper.jar"
JAR_ARGS="-nogui"

TMUX_WINDOW="minecraft"
TMUX_SOCKET_DIR="${TMUX_SOCKET_DIR:-$PWD/tmux}"
TMUX_SOCKET="$TMUX_SOCKET_DIR/mc_tmux_socket"

WORLD_NAME="paoworld"
if [ -f "server.properties" ]; then
    WORLD_NAME=$(grep level-name server.properties | cut -d= -f2)
    echo "Getting world name from server.properties: $WORLD_NAME"
fi

BACKUP_NAME="${WORLD_NAME}_backup"
LOGFILE="logs/latest.log"
PIDFILE="server-screen.pid"
# if not bup or borg, uses tar by default
BACKUP_BACKEND="tar"
#BACKUP_BACKEND="bup"
#BACKUP_BACKEND="borg"

#Constants
CUR_YEAR=`date +"%Y"`

# IMPORTANT: local paths must be absolute!
# BACKUP_DIRS=( "$PWD/.bak/$CUR_YEAR" "user@backupserver:/path/to/backup/$CUR_YEAR" )
BACKUP_DIRS=("$PWD/.bak/$CUR_YEAR")
PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")

# borg repository could be pasword-protected
# to avoid having to manually type password, borg can run a command that should echo a password
#BACKUP_PASSCOMMAND="echo superstrongpassword"
#BACKUP_PASSCOMMAND="pass passwordname"

# 0 - don't check backups after creation
# 1 - check only local backups
# 2 - check local and remote backups (may take a while if world is large and connection is slow)
BACKUP_CHECK_MODE=1

# Pre-backup hook (runs before backup starts)
# Example: BACKUP_PRE_HOOK="echo 'Starting backup at $(date)'"
# Example: BACKUP_PRE_HOOK="./custom-pre-backup-script.sh"
BACKUP_PRE_HOOK=""

# Post-backup hook (runs after successful backup)
# Example: BACKUP_HOOK="echo 'Backup completed at $(date)' | mail -s 'MC Backup' admin@example.com"
# Example: BACKUP_HOOK="curl -X POST -H 'Content-Type: application/json' -d '{\"content\":\"Backup completed\"}' YOUR_DISCORD_WEBHOOK"
BACKUP_HOOK=""

# Number of days to retain tar backups (default: 7)
TAR_RETENTION_DAYS=7

# Use incremental tar backups (reduces backup size after first full backup)
# Note: Incremental backups require all previous backups to restore
TAR_INCREMENTAL=false
TAR_SNAPSHOT_FILE="$PWD/.tar_snapshot"

# Temporary directory for backup operations
# Must have enough space for full world backup
TEMP_DIR="${TMPDIR:-/tmp}"

# Timing configurations (in seconds)
SAVE_WAIT_INITIAL=1      # Initial wait for save command
SAVE_WAIT_CHECK=1        # Wait between save status checks
SAVE_WAIT_POST=2         # Wait after save confirmed
PLAYER_LIST_WAIT=1       # Wait for player list response

# Timeout for server response checks (in seconds)
PLAYER_CHECK_TIMEOUT=30
SAVE_TIMEOUT=60

# Borg backup retention policy
BORG_KEEP_MINUTELY=2
BORG_KEEP_HOURLY=24
BORG_KEEP_DAILY=7
BORG_KEEP_WEEKLY=4
BORG_KEEP_MONTHLY=6

# Bup backup retention (days) - note: bup doesn't support automatic deletion
BUP_RETENTION_DAYS=30

# Force backup even if disk space appears insufficient (not recommended)
BACKUP_FORCE_INSUFFICIENT_SPACE=0

# Notification settings (leave empty to disable)
NOTIFY_EMAIL=""                    # Email address for notifications
NOTIFY_DISCORD_WEBHOOK=""          # Discord webhook URL
NOTIFY_SLACK_WEBHOOK=""            # Slack webhook URL
NOTIFY_CUSTOM_COMMAND=""           # Custom notification command

# Notification levels (set to 0 to disable specific notifications)
NOTIFY_ON_BACKUP_SUCCESS=1
NOTIFY_ON_BACKUP_FAILURE=1
NOTIFY_ON_SERVER_START=0
NOTIFY_ON_SERVER_STOP=0

# Status file for external monitoring
STATUS_FILE="${STATUS_FILE:-$PWD/server_status.json}"

# Logging configuration
STRUCTURED_LOGGING=false  # Enable JSON-formatted logging
LOG_FILE=""               # Optional: path to log file (leave empty to disable file logging)

# State management
STATE_FILE="${STATE_FILE:-$PWD/server_state.json}"
