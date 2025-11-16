# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**Note:** This file is located in the `docs/` directory as part of the project's organized structure.

## Project Overview

This is a Minecraft server management system with safe online backup capabilities. The system manages a Minecraft server running in a tmux session and provides automated backup functionality using multiple backend options (tar, bup, or borgbackup).

## Core Architecture

### Main Components

**server.sh** - Main orchestration script that handles:
- Server lifecycle (start/stop/attach/status)
- Backup orchestration and validation
- World restoration from backups
- Integration with backup backends
- Player detection logic for smart backups

**serverconf.sh** - Configuration file containing:
- JVM arguments (currently configured for 10GB heap using Aikar's flags)
- Server jar settings (Paper server by default)
- Backup backend selection (tar/bup/borg)
- Backup directory paths (local and remote via SSH)
- World name detection from server.properties
- Backup verification mode settings

**backends/** - Pluggable backup implementations:
- `tar.sh` - Simple tar-based backups with 7-day retention
- `bup.sh` - Deduplicated backups using bup
- `borg.sh` - Encrypted, compressed backups with sophisticated retention policies

### Key Design Patterns

**Backend Abstraction**: The `backup_backend_run()` function in server.sh dynamically dispatches to backend-specific functions (e.g., `tar_create_backup`, `bup_create_backup`, `borg_create_backup`). Each backend must implement: `init`, `create_backup`, `ls`, `restore`, and optionally `remove_old`.

**Safe Online Backups**: When the server is running and a backup is requested:
1. Check if players are online (via `list` command and log parsing)
2. Disable autosave with `save-off`
3. Flush world to disk with `save-all flush`
4. Wait for "Saved the game" confirmation in logs
5. Create backup
6. Re-enable autosave with `save-on`
7. Run integrity checks
8. Execute backup hook if configured

**Backup Integrity Verification**: After creating backups, the system can optionally restore each backup to a temporary directory and diff it against the current world. Controlled by `BACKUP_CHECK_MODE` (0=skip, 1=local only, 2=local+remote).

**Remote Backup Support**: Both local paths and SSH remote paths (format: `user@host:/path`) are supported in `BACKUP_DIRS`. The `scp` command handles both transparently.

## Common Commands

### Running the Server

```bash
# Start the server (creates tmux session)
./server.sh start

# Stop the server (sends stop command, waits for graceful shutdown)
./server.sh stop

# Attach to server console (detach with CTRL+A d)
./server.sh attach

# Check server status
./server.sh status
```

### Backup Operations

```bash
# Smart backup (only if players online, for automation)
./server.sh backup

# Force backup (regardless of player presence)
./server.sh fbackup

# List all backups across all backup directories
./server.sh ls

# Restore a backup (interactive prompts for selection)
./server.sh restore
```

### Testing

```bash
# Run comprehensive backup tests for all backends
./tests.sh
```

Tests create temporary worlds, back them up, corrupt the originals, restore from backups, and verify integrity using `same_world()` function.

## Configuration Guidelines

### Backup Backend Selection

Set `BACKUP_BACKEND` in serverconf.sh:
- `"tar"` - Simple, no dependencies, auto-purges backups >7 days old from `PURGEABLE_DIRS`
- `"bup"` - Deduplicated storage, efficient for frequent backups
- `"borg"` - Best for space efficiency, supports encryption via `BACKUP_PASSCOMMAND`

### Backup Directories

`BACKUP_DIRS` must use absolute paths for local directories. Remote format: `user@host:/absolute/path`

Example:
```bash
BACKUP_DIRS=("$PWD/.bak/$CUR_YEAR" "minecraft@backupserver:/mnt/backups/minecraft/$CUR_YEAR")
```

### JVM Configuration

Current JVM args use Aikar's flags optimized for 10GB heap. When modifying `JVM_ARGS`, maintain the `-Xms` and `-Xmx` values equal to avoid garbage collection pauses.

## Systemd Integration

The repository includes systemd service and timer units for automated operation:

- `minecraft.service` - Runs the server as a system service
- `mc-backup.service` + `mc-backup.timer` - Regular automated backups (checks for players)
- `mc-fbackup.service` - Force backup service (for deduplicating backends)
- `daily-mc-backup.timer` - Daily backup schedule

Standard deployment: Install to `/etc/systemd/system/` and enable with `systemctl enable <service>`.

## Important Implementation Details

### Log File Parsing

Functions like `players_online()` rely on parsing `logs/latest.log`. They use `tail -n 3` and grep to detect server responses. This is timing-sensitive - commands sleep and poll the log file waiting for specific strings.

### PID Management

Server PID is tracked in `server-screen.pid` file. The PID comes from the tmux pane, not the Java process directly: `tmux list-panes -t $TMUX_WINDOW -F "#{pane_pid}"`.

### World Preservation

The `server_restore()` function never overwrites a world without backing it up first. Current world is renamed to `${WORLD_NAME}.old.$(date +'%F_%H-%M-%S.%N')` before restoration. If restoration fails, the old world is moved back.

### Backup Hook

After successful backups, `$BACKUP_HOOK` is executed. This variable should contain a command/function name. Example in server.sh shows listing bup contents.

## Dependencies

- tmux (session management)
- One of: tar (built-in), bup, borgbackup
- scp/ssh (for remote backups)
- Standard Unix tools: grep, diff, find, date, shuf
