# Advanced serverconf.sh example
# Includes remote backups, borg backend, and notifications

VERBOSE=1

# Java settings (Aikar's flags for 10GB)
JRE_JAVA="java"
JVM_ARGS="-Xms10G -Xmx10G -XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:G1HeapWastePercent=5 -XX:G1MixedGCCountTarget=4 -XX:InitiatingHeapOccupancyPercent=15 -XX:G1MixedGCLiveThresholdPercent=90 -XX:G1RSetUpdatingPauseTimePercent=5 -XX:SurvivorRatio=32 -XX:+PerfDisableSharedMem -XX:MaxTenuringThreshold=1"
JAR="paper.jar"
JAR_ARGS="-nogui"

# Tmux configuration
TMUX_WINDOW="minecraft"
TMUX_SOCKET_DIR="${TMUX_SOCKET_DIR:-$PWD/tmux}"
TMUX_SOCKET="$TMUX_SOCKET_DIR/mc_tmux_socket"

# World configuration
WORLD_NAME="world"
if [ -f "server.properties" ]; then
    WORLD_NAME=$(grep level-name server.properties | cut -d= -f2)
fi

BACKUP_NAME="${WORLD_NAME}_backup"
LOGFILE="logs/latest.log"
PIDFILE="server-screen.pid"

# Borg backend with encryption
BACKUP_BACKEND="borg"
BACKUP_PASSCOMMAND="pass minecraft/backup"  # or "echo yourpassword"

# Backup to both local and remote
CUR_YEAR=$(date +"%Y")
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"
    "backupuser@backup.example.com:/backups/minecraft/$CUR_YEAR"
)
PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")

# Backup verification
BACKUP_CHECK_MODE=2  # Check both local and remote

# Borg retention policy
BORG_KEEP_MINUTELY=2
BORG_KEEP_HOURLY=24
BORG_KEEP_DAILY=7
BORG_KEEP_WEEKLY=4
BORG_KEEP_MONTHLY=6

# Backup hooks
BACKUP_PRE_HOOK=""
BACKUP_HOOK="curl -X POST -H 'Content-Type: application/json' -d '{\"content\":\"Minecraft backup completed\"}' https://discord.com/api/webhooks/YOUR_WEBHOOK"

# Notifications
NOTIFY_EMAIL="admin@example.com"
NOTIFY_DISCORD_WEBHOOK="https://discord.com/api/webhooks/YOUR_WEBHOOK"
NOTIFY_ON_BACKUP_SUCCESS=1
NOTIFY_ON_BACKUP_FAILURE=1
NOTIFY_ON_SERVER_START=0
NOTIFY_ON_SERVER_STOP=0

# Timing configurations
SAVE_WAIT_INITIAL=1
SAVE_WAIT_CHECK=1
SAVE_WAIT_POST=2
PLAYER_LIST_WAIT=1
PLAYER_CHECK_TIMEOUT=30
SAVE_TIMEOUT=60

# State and logging
STATUS_FILE="$PWD/server_status.json"
STATE_FILE="$PWD/server_state.json"
STRUCTURED_LOGGING=false
LOG_FILE=""
