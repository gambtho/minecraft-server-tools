# minecraft-server-tools

Minecraft server management script with safe online backup capabilities.

Supports backing up using multiple backends (tar, bup, borg) to both local and remote directories with integrity verification.

## Features

- **Safe Online Backups** - Flush world to disk and disable autosave during backup
- **Multiple Backends** - tar, bup, or borgbackup support
- **Remote Backups** - SSH-based remote backup support
- **Integrity Verification** - Automatic backup validation
- **Flexible Scheduling** - systemd timers or cron support
- **Player Detection** - Only backup when players are online (configurable)
- **Notifications** - Email, Discord, Slack webhook support
- **State Management** - JSON-based state tracking for monitoring
- **Modular Architecture** - Clean, maintainable codebase

## Project Structure

```
minecraft-server-tools/
├── server.sh           # Main server management script
├── serverconf.sh       # Configuration file
├── tests.sh            # Test suite
├── lib/                # Core library modules
├── backends/           # Backup backend implementations
├── systemd/            # systemd service and timer files
├── examples/           # Configuration examples
├── docs/               # Additional documentation
└── tests/              # Test scripts
```

## Dependencies

### Required
- [tmux](https://github.com/tmux/tmux)

### Backup Backend (choose one)
- **tar** - Built-in, simple backups with configurable retention
- **[bup](https://github.com/bup/bup)** - Deduplicated backups
- **[borgbackup](https://github.com/borgbackup/borg)** - Encrypted, compressed, deduplicated backups

### Optional
- **jq** - For state management and structured logging
- **ssh/scp** - For remote backups

All dependencies are available in standard Linux repositories.

## Quick Start

1. **Configure the server:**
   ```bash
   cp examples/serverconf-minimal.sh serverconf.sh
   # Edit serverconf.sh to match your setup
   ```

2. **Start the server:**
   ```bash
   ./server.sh start
   ```

3. **Create a backup:**
   ```bash
   ./server.sh fbackup
   ```

## Configuration

Configuration variables are located in `serverconf.sh`. See the `examples/` directory for:

- `serverconf-minimal.sh` - Minimal configuration for basic setups
- `serverconf-advanced.sh` - Full-featured configuration with remote backups and notifications
- `crontab-example.txt` - Cron scheduling examples

### Key Configuration Options

```bash
# Server settings
JVM_ARGS="-Xms4G -Xmx4G -XX:+UseG1GC"
JAR="server.jar"

# Backup backend
BACKUP_BACKEND="tar"  # or "bup" or "borg"

# Backup directories (use absolute paths!)
BACKUP_DIRS=("$PWD/.bak/2025")
PURGEABLE_DIRS=("$PWD/.bak/2025")

# Backup settings
BACKUP_CHECK_MODE=1      # 0=skip, 1=local only, 2=local+remote
TAR_RETENTION_DAYS=7     # Days to keep tar backups

# Notifications (optional)
NOTIFY_EMAIL=""
NOTIFY_DISCORD_WEBHOOK=""
```

## Usage

```bash
./server.sh <command>
```

### Commands

#### start
Creates a tmux session and starts the Minecraft server within.

#### stop
Sends `stop` command to running server instance for safe shutdown.

#### attach
Attaches to tmux session with the server. Detach with `CTRL+A d`.

#### status
Shows if the server is running.

#### health
Outputs JSON health status (useful for monitoring).

#### state
Displays current state (server, backup status) in JSON format.

#### backup
Creates a backup of the current world:
- If server is running, flushes world to disk and disables autosave temporarily
- **Only backs up if players are online** (recommended for automated use)
- Verifies backup integrity (configurable)
- Runs post-backup hooks if configured

**Note:** If all players leave just before a backup, recent progress may not be saved.

#### fbackup
Same as `backup`, but **always backs up** regardless of player presence.

Recommended for:
- Manual backups
- Automated backups with deduplicating backends (bup, borg)

#### restore
Interactively restores a backup from selected directory.
- Old world is preserved with timestamp
- Failed restorations are rolled back

#### ls
Lists all backups in all configured directories.

## Automated Backups

### Using systemd (Recommended)

1. **Install service files:**
   ```bash
   sudo cp systemd/*.service /etc/systemd/system/
   sudo cp systemd/*.timer /etc/systemd/system/
   ```

2. **Update service files with your paths:**
   ```bash
   sudo nano /etc/systemd/system/minecraft.service
   # Update WorkingDirectory and ExecStart paths
   ```

3. **Enable and start:**
   ```bash
   # Start server automatically on boot
   sudo systemctl enable minecraft.service
   sudo systemctl start minecraft.service

   # Enable automated backups every 30 minutes
   sudo systemctl enable mc-backup.timer
   sudo systemctl start mc-backup.timer

   # Enable daily force backup (for deduplicating backends)
   sudo systemctl enable daily-mc-backup.timer
   sudo systemctl start daily-mc-backup.timer
   ```

4. **Monitor:**
   ```bash
   sudo systemctl status minecraft
   sudo journalctl -u mc-backup.service -f
   ```

### Using cron

See `examples/crontab-example.txt` for cron scheduling examples.

## Backup Backends

### tar
- **Pros:** No dependencies, simple, universal
- **Cons:** No deduplication, uses more space
- **Best for:** Simple setups, short retention periods

**Configuration:**
```bash
BACKUP_BACKEND="tar"
TAR_RETENTION_DAYS=7
```

### bup
- **Pros:** Deduplicated, efficient for frequent backups
- **Cons:** Cannot delete old backups (use `bup gc` manually)
- **Best for:** Frequent backups with long retention

**Configuration:**
```bash
BACKUP_BACKEND="bup"
BUP_RETENTION_DAYS=30  # Note: manual cleanup needed
```

### borg
- **Pros:** Encrypted, compressed, deduplicated, automatic pruning
- **Cons:** Requires borg installation
- **Best for:** Production setups, remote backups, security-conscious users

**Configuration:**
```bash
BACKUP_BACKEND="borg"
BACKUP_PASSCOMMAND="pass minecraft/backup"  # or "echo yourpassword"
BORG_KEEP_DAILY=7
BORG_KEEP_WEEKLY=4
BORG_KEEP_MONTHLY=6
```

## Remote Backups

To backup to a remote server via SSH:

```bash
BACKUP_DIRS=(
    "$PWD/.bak/2025"
    "user@backup.example.com:/backups/minecraft/2025"
)
```

**Requirements:**
- SSH key-based authentication configured
- Remote directory must be writable

## Monitoring and Notifications

### Health Checks

```bash
./server.sh health
```

Returns JSON status for monitoring:
```json
{
  "timestamp": "2025-11-16T22:30:00Z",
  "server": {
    "running": true,
    "pid": 12345,
    "world": "myworld"
  },
  "backup_backend": "borg",
  "health": "ok"
}
```

### State Management

```bash
./server.sh state
```

Returns current state:
```json
{
  "server": {
    "running": true,
    "pid": 12345,
    "started_at": "2025-11-16T20:00:00Z"
  },
  "backup": {
    "last_backup": "2025-11-16T22:00:00Z",
    "last_backup_status": "success",
    "backup_in_progress": false
  }
}
```

### Notifications

Configure in `serverconf.sh`:

```bash
# Email
NOTIFY_EMAIL="admin@example.com"

# Discord webhook
NOTIFY_DISCORD_WEBHOOK="https://discord.com/api/webhooks/YOUR_WEBHOOK"

# Slack webhook
NOTIFY_SLACK_WEBHOOK="https://hooks.slack.com/services/YOUR_WEBHOOK"

# Control which events trigger notifications
NOTIFY_ON_BACKUP_SUCCESS=1
NOTIFY_ON_BACKUP_FAILURE=1
NOTIFY_ON_SERVER_START=0
NOTIFY_ON_SERVER_STOP=0
```

## Advanced Features

### Backup Hooks

Run custom commands before/after backups:

```bash
# Before backup
BACKUP_PRE_HOOK="./my-pre-backup-script.sh"

# After successful backup
BACKUP_HOOK="curl -X POST https://example.com/backup-complete"
```

### Structured Logging

Enable JSON-formatted logs:

```bash
STRUCTURED_LOGGING=true
LOG_FILE="/var/log/minecraft-backup.log"
```

### Incremental Tar Backups

```bash
TAR_INCREMENTAL=true
TAR_SNAPSHOT_FILE="$PWD/.tar_snapshot"
```

Note: Weekly full backups are performed automatically on Sundays.

## Installation for Production

1. **Create dedicated user:**
   ```bash
   sudo useradd -r -m -d /var/minecraft minecraft
   sudo su - minecraft
   ```

2. **Install server:**
   ```bash
   cd /var/minecraft
   git clone https://github.com/yourrepo/minecraft-server-tools.git .
   ```

3. **Configure:**
   ```bash
   cp examples/serverconf-advanced.sh serverconf.sh
   # Edit serverconf.sh
   ```

4. **Install server jar:**
   ```bash
   wget https://papermc.io/api/v2/projects/paper/versions/1.20.4/builds/latest/downloads/paper-1.20.4.jar -O paper.jar
   ```

5. **Install systemd services** (see "Automated Backups" section above)

## Testing

Run the test suite:

```bash
./tests.sh
```

Tests all three backends with backup creation, restoration, and integrity verification.

## Documentation

- `docs/CLAUDE.md` - Instructions for Claude Code
- `docs/IMPLEMENTATION_PLAN.md` - Detailed implementation plan
- `docs/PHASE_5_COMPLETION.md` - Architecture refactoring notes

## Troubleshooting

### Backup fails with "command not found"
Install the required backup backend (bup or borg) or switch to tar.

### Server won't start
- Check if tmux is installed
- Verify Java is installed and in PATH
- Check server jar exists and is correct version

### Remote backup fails
- Verify SSH key authentication works: `ssh user@host`
- Check remote directory permissions
- Test with local backup first

### Players detected but not backing up
Increase `PLAYER_CHECK_TIMEOUT` if server is slow to respond.

## Contributing

Contributions are welcome! Please:
- Follow existing code style
- Test with all three backends
- Update documentation

## License

See LICENSE file.

## Disclaimer

The scripts are provided as-is with no warranty.
Always test backup and restore procedures before relying on them in production.
