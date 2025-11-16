# Installation Guide

This guide will walk you through installing and configuring minecraft-server-tools for your Minecraft server.

## Prerequisites

### System Requirements

- Linux-based operating system (Ubuntu, Debian, CentOS, etc.)
- systemd (for automated startup and backups)
- Bash 4.0 or later
- Java Runtime Environment (matching your server version)

### Required Software

1. **tmux** - Terminal multiplexer for managing the server session
   ```bash
   # Ubuntu/Debian
   sudo apt-get install tmux

   # CentOS/RHEL
   sudo yum install tmux
   ```

2. **One of the following backup backends:**

   - **tar** (usually pre-installed)
     ```bash
     tar --version
     ```

   - **bup** (for deduplicating backups)
     ```bash
     sudo apt-get install bup  # Ubuntu/Debian
     ```

   - **borgbackup** (for advanced encrypted backups)
     ```bash
     sudo apt-get install borgbackup  # Ubuntu/Debian
     ```

3. **Optional: For remote backups**
   - SSH access to remote server
   - Sufficient storage space on remote server

---

## Step-by-Step Installation

### 1. Create Minecraft User

It's recommended to run the server as a dedicated user:

```bash
# Create minecraft user with home directory
sudo useradd -m -d /var/minecraft -s /bin/bash minecraft

# Switch to minecraft user
sudo su - minecraft
```

### 2. Download Server Software

```bash
cd /var/minecraft

# Download minecraft-server-tools
git clone https://github.com/YOUR-USERNAME/minecraft-server-tools.git .

# Or download as ZIP and extract
# wget https://github.com/YOUR-USERNAME/minecraft-server-tools/archive/master.zip
# unzip master.zip
# mv minecraft-server-tools-master/* .
```

### 3. Download Minecraft Server

```bash
# Download Paper (recommended) or vanilla Minecraft server
wget https://api.papermc.io/v2/projects/paper/versions/1.20.1/builds/196/downloads/paper-1.20.1-196.jar -O paper.jar

# Or vanilla Minecraft
# wget https://launcher.mojang.com/v1/objects/SERVER_JAR_URL/server.jar
```

### 4. Configure the Server

```bash
# Edit serverconf.sh
nano serverconf.sh
```

Key settings to configure:

```bash
# Server settings
JRE_JAVA="java"                    # Path to Java
JAR="paper.jar"                     # Server JAR file
WORLD_NAME="world"                  # Will be auto-detected from server.properties

# Memory allocation (adjust based on your RAM)
# For 4GB RAM server:
JVM_ARGS="-Xms2G -Xmx2G -XX:+UseG1GC ..."
# For 10GB RAM server:
JVM_ARGS="-Xms10G -Xmx10G -XX:+UseG1GC ..."

# Backup backend
BACKUP_BACKEND="tar"                # Options: tar, bup, borg

# Backup directory (use absolute path!)
BACKUP_DIRS=("$PWD/.bak/$(date +%Y)")

# For remote backups (optional)
# BACKUP_DIRS=("$PWD/.bak/$(date +%Y)" "user@backupserver:/path/to/backup/$(date +%Y)")
```

### 5. First Run

```bash
# Start the server for the first time
./server.sh start

# The script will:
# - Auto-accept EULA
# - Generate server files
# - Create world

# Check status
./server.sh status

# Attach to console (Ctrl+B then D to detach)
./server.sh attach
```

### 6. Configure server.properties

```bash
# Stop the server
./server.sh stop

# Edit server properties
nano server.properties

# Common settings:
# level-name=world
# max-players=20
# difficulty=normal
# online-mode=true
# server-port=25565
```

### 7. Test Backup

```bash
# Start server
./server.sh start

# Join the server to test

# Create a backup
./server.sh fbackup

# Verify backup was created
ls -lh .bak/2025/
```

---

## Systemd Integration (Recommended)

### Install Systemd Services

```bash
# Copy service files (as root or with sudo)
sudo cp minecraft.service /etc/systemd/system/
sudo cp mc-backup.service /etc/systemd/system/
sudo cp mc-backup.timer /etc/systemd/system/
sudo cp mc-fbackup.service /etc/systemd/system/
sudo cp daily-mc-backup.timer /etc/systemd/system/

# Reload systemd
sudo systemctl daemon-reload
```

### Enable Auto-Start

```bash
# Enable server to start on boot
sudo systemctl enable minecraft.service

# Enable automatic backups every 30 minutes
sudo systemctl enable mc-backup.timer
sudo systemctl start mc-backup.timer

# Enable daily forced backup
sudo systemctl enable daily-mc-backup.timer
sudo systemctl start daily-mc-backup.timer
```

### Manage Server via Systemd

```bash
# Start server
sudo systemctl start minecraft

# Stop server
sudo systemctl stop minecraft

# Check status
sudo systemctl status minecraft

# View logs
sudo journalctl -u minecraft -f
```

---

## Common Installation Issues

### Issue: "tmux: command not found"

**Solution:** Install tmux
```bash
sudo apt-get install tmux
```

### Issue: "Permission denied" errors

**Solution:** Ensure files are executable and owned by minecraft user
```bash
chmod +x server.sh
chown -R minecraft:minecraft /var/minecraft
```

### Issue: Backup fails with "No space left on device"

**Solution:**
- Check disk space: `df -h`
- Increase `BACKUP_FORCE_INSUFFICIENT_SPACE=1` (not recommended)
- Clean up old backups or increase disk space

### Issue: Server won't start - "Could not reserve enough space"

**Solution:** Reduce JVM memory allocation in `serverconf.sh`
```bash
# If you have 4GB RAM total, use maximum 2GB for Minecraft:
JVM_ARGS="-Xms2G -Xmx2G ..."
```

### Issue: Cannot attach to server

**Solution:** Check tmux socket permissions
```bash
# Ensure socket directory exists and has correct permissions
ls -la /var/minecraft/tmux/
chmod 750 /var/minecraft/tmux/
```

---

## Next Steps

- **[Configuration Guide](configuration.md)** - Detailed configuration options
- **[Backup Strategies](backup-strategies.md)** - Choose the right backup solution
- **[Operations Guide](operations.md)** - Day-to-day server management

---

## Quick Start Summary

```bash
# 1. Install prerequisites
sudo apt-get install tmux

# 2. Create user
sudo useradd -m -d /var/minecraft -s /bin/bash minecraft
sudo su - minecraft

# 3. Get software
cd /var/minecraft
git clone <repo> .
wget <paper-jar-url> -O paper.jar

# 4. Configure
nano serverconf.sh  # Set JAR, memory, backup settings

# 5. Start
./server.sh start

# 6. Setup systemd
exit  # back to root
sudo cp *.service *.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable minecraft mc-backup.timer daily-mc-backup.timer
sudo systemctl start minecraft mc-backup.timer daily-mc-backup.timer
```

---

**Installation complete!** Your Minecraft server is now running with automated backups.
