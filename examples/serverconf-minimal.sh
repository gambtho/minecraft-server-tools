# Minimal serverconf.sh example
# Copy this to your Minecraft server directory and customize

VERBOSE=0

# Java settings
JRE_JAVA="java"
JVM_ARGS="-Xms4G -Xmx4G -XX:+UseG1GC"
JAR="server.jar"
JAR_ARGS="-nogui"

# Tmux configuration
TMUX_WINDOW="minecraft"
TMUX_SOCKET_DIR="${TMUX_SOCKET_DIR:-$PWD/tmux}"
TMUX_SOCKET="$TMUX_SOCKET_DIR/mc_tmux_socket"

# World name (auto-detected from server.properties)
WORLD_NAME="world"
if [ -f "server.properties" ]; then
    WORLD_NAME=$(grep level-name server.properties | cut -d= -f2)
fi

BACKUP_NAME="${WORLD_NAME}_backup"
LOGFILE="logs/latest.log"
PIDFILE="server-screen.pid"

# Backup backend
BACKUP_BACKEND="tar"

# Backup directories (use absolute paths!)
CUR_YEAR=$(date +"%Y")
BACKUP_DIRS=("$PWD/.bak/$CUR_YEAR")
PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")

# Backup settings
BACKUP_CHECK_MODE=1  # 0=skip, 1=local only, 2=local+remote
TAR_RETENTION_DAYS=7
