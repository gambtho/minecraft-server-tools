# Disaster Recovery

Complete guide for recovering your Minecraft server from various failure scenarios.

## Table of Contents

- [Recovery Scenarios](#recovery-scenarios)
- [Before Disaster Strikes](#before-disaster-strikes)
- [Recovery Procedures](#recovery-procedures)
- [Testing Your Recovery Plan](#testing-your-recovery-plan)

---

## Recovery Scenarios

### Scenario 1: Corrupted World

**Symptoms:**
- Server crashes on startup
- Chunks are missing or corrupted
- Players fall through world

**Recovery Time:** 10-30 minutes

**Procedure:**

```bash
# 1. Stop the server
./server.sh stop

# 2. Backup current (corrupted) world
mv world world.corrupted.$(date +%Y%m%d-%H%M%S)

# 3. Restore from latest backup
./server.sh restore
# Select latest backup from yesterday

# 4. Start server and verify
./server.sh start
./server.sh attach
# Check spawn area, verify chunks load

# 5. If successful, keep corrupted world for 30 days
# Then delete: rm -rf world.corrupted.*
```

---

### Scenario 2: Accidental Deletion or Griefing

**Symptoms:**
- Important builds destroyed
- Items stolen from chests
- Spawn area griefed

**Recovery Time:** 15-45 minutes

**Procedure:**

```bash
# 1. Find backup before incident
# Check backup timestamps
./server.sh ls

# 2. Stop server
./server.sh stop

# 3. Preserve current world
mv world world.after-incident

# 4. Restore from before incident
./server.sh restore
# Select backup from before griefing

# 5. Extract only affected regions (optional)
# If you want to keep recent changes from other areas:

# 5a. Copy affected region files from restored backup
cp world.after-incident/region/r.0.0.mca world/region/
# Repeat for all affected regions

# 6. Start and verify
./server.sh start
```

**Prevention:**
- Enable rollback plugins (CoreProtect, LogBlock)
- Regular backups (every 30 minutes)
- Trust-based permissions

---

### Scenario 3: Complete Server Hardware Failure

**Symptoms:**
- Server won't boot
- Hard drive failure
- Motherboard dead

**Recovery Time:** 1-4 hours

**Procedure:**

```bash
# ON NEW SERVER:

# 1. Install OS and prerequisites
sudo apt-get update
sudo apt-get install tmux openjdk-17-jre-headless

# 2. Create minecraft user
sudo useradd -m -d /var/minecraft -s /bin/bash minecraft
sudo su - minecraft

# 3. Install minecraft-server-tools
cd /var/minecraft
git clone <your-repo-url> .

# 4. Download server JAR
wget <paper-download-url> -O paper.jar

# 5. Configure serverconf.sh
nano serverconf.sh
# Set JAR, memory, backup settings

# 6. Restore from remote backup
# Update BACKUP_DIRS to point to remote server
BACKUP_DIRS=("user@backup-server:/backups/minecraft/2025")

# 7. Restore latest backup
./server.sh restore
# Select latest backup

# 8. Start server
./server.sh start

# 9. Verify
./server.sh attach
# Test spawning, check recent builds
```

**Time Savings:**
- With remote backups: 1-2 hours
- Without remote backups: 4+ hours (need to rebuild)
- With system image: 30 minutes

---

### Scenario 4: Rollback to Specific Point

**Symptoms:**
- Bad plugin update
- Server settings changed incorrectly
- Want to undo recent changes

**Recovery Time:** 10-20 minutes

**Procedure:**

```bash
# 1. List available backups
./server.sh ls

# Example output:
# Backups in /var/minecraft/.bak/2025:
# world_backup_2025-01-15_14-30-00.tar.gz  # 2 hours ago
# world_backup_2025-01-15_12-00-00.tar.gz  # 4.5 hours ago
# world_backup_2025-01-15_10-30-00.tar.gz  # 6 hours ago

# 2. Stop server
./server.sh stop

# 3. Restore from specific time
./server.sh restore
# Select backup from desired time

# 4. Server automatically preserves old world as:
# world.old.2025-01-15_16-45-23.123456789

# 5. Start and verify
./server.sh start
```

---

### Scenario 5: Restoring After Plugin Corruption

**Symptoms:**
- Server won't start after plugin update
- Errors about missing data
- Plugin data corrupted

**Recovery Time:** 15-30 minutes

**Procedure:**

```bash
# 1. Stop server
./server.sh stop

# 2. Restore only plugin data (not whole world)

# Method A: Restore specific plugin folder
./server.sh restore  # to temp location
mv /tmp/restore/world/plugins/PluginName/config.yml world/plugins/PluginName/

# Method B: Restore full backup and extract plugins
./server.sh restore
# Restore to temporary location: /tmp/backup-restore/

# Copy only plugin data
cp -r /tmp/backup-restore/world/plugins/* world/plugins/

# 3. Start server
./server.sh start
```

---

## Before Disaster Strikes

### Create a Recovery Plan

Document these details NOW:

```markdown
## Server Recovery Info

**Server Location:** /var/minecraft
**Backup Location:** /mnt/backups/minecraft
**Remote Backup:** backup@nas.local:/volume1/minecraft
**Backup Backend:** borg
**Backup Password:** [stored in password manager: path/to/entry]

**Critical Commands:**
- Restore: ./server.sh restore
- List backups: ./server.sh ls
- Emergency stop: sudo systemctl stop minecraft

**Emergency Contacts:**
- Server Admin: admin@example.com
- Hosting Support: support@host.com
- Backup Admin: backups@example.com

**Recovery SLA:**
- Target RTO (Recovery Time Objective): 2 hours
- Target RPO (Recovery Point Objective): 30 minutes
```

### Test Restores Quarterly

```bash
#!/bin/bash
# quarterly-restore-test.sh

# 1. Create test restore
RESTORE_DIR="/tmp/restore-test-$(date +%Y%m%d)"
mkdir -p "$RESTORE_DIR"

# 2. Restore latest backup
./server.sh restore "$BACKUP_DIRS" 0 "$RESTORE_DIR"

# 3. Verify world structure
if [ -d "$RESTORE_DIR/world" ]; then
    echo "✅ World directory exists"
else
    echo "❌ FAIL: No world directory!"
    exit 1
fi

# 4. Check critical files
for file in level.dat data/raids.dat; do
    if [ -f "$RESTORE_DIR/world/$file" ]; then
        echo "✅ $file exists"
    else
        echo "⚠️  Missing: $file"
    fi
done

# 5. Verify size is reasonable
SIZE=$(du -sm "$RESTORE_DIR/world" | cut -f1)
if [ $SIZE -gt 100 ]; then
    echo "✅ World size: ${SIZE}MB (reasonable)"
else
    echo "❌ World size too small: ${SIZE}MB"
    exit 1
fi

# 6. Cleanup
rm -rf "$RESTORE_DIR"

echo "✅ Restore test passed!"
```

### Backup Your Backups

**3-2-1 Rule:**
- **3** copies of data
- **2** different media types
- **1** offsite copy

Example setup:
1. Original world (on server SSD)
2. Local backups (on server HDD)
3. Remote backups (on NAS)
4. Cloud backups (via rclone to B2/S3)

---

## Recovery Procedures

### Full Server Restoration

**Complete checklist:**

```bash
# === PREPARATION ===
[ ] Document current state
[ ] Identify recovery point needed
[ ] Verify backup availability
[ ] Check disk space
[ ] Notify users of downtime

# === RESTORATION ===
[ ] Stop server: ./server.sh stop
[ ] Preserve current world
[ ] Restore from backup
[ ] Verify restored files
[ ] Check file permissions
[ ] Update configuration if needed

# === VALIDATION ===
[ ] Start server in test mode
[ ] Check console for errors
[ ] Verify world loads
[ ] Test spawn area
[ ] Check recent builds
[ ] Verify plugin functionality
[ ] Test player connectivity

# === FINALIZATION ===
[ ] Open to players
[ ] Monitor for issues
[ ] Document recovery
[ ] Update recovery procedures
[ ] Review what caused failure
```

### Partial Restoration (Specific Regions)

```bash
# Restore only specific region files (avoids losing recent changes)

# 1. Stop server
./server.sh stop

# 2. Restore to temporary location
./server.sh restore .bak/2025 0 /tmp/restore

# 3. Copy only affected regions
# Region files are named: r.X.Z.mca where X,Z are region coordinates
# Each region is 512x512 blocks
# Use https://dinnerbone.com/minecraft/tools/coordinates/ to find regions

# Example: Restore spawn area (region 0,0, 0,-1, -1,0, -1,-1)
cp /tmp/restore/world/region/r.0.0.mca world/region/
cp /tmp/restore/world/region/r.0.-1.mca world/region/
cp /tmp/restore/world/region/r.-1.0.mca world/region/
cp /tmp/restore/world/region/r.-1.-1.mca world/region/

# 4. Cleanup temp
rm -rf /tmp/restore

# 5. Start server
./server.sh start
```

### Recovery from Encrypted BORG Backup

```bash
# If you forgot the password or lost BACKUP_PASSCOMMAND

# 1. Find password in secure location
#    - Password manager
#    - Secure notes
#    - Encrypted file
#    - Physical backup

# 2. Set password
export BORG_PASSPHRASE="your-password-here"
# Or update serverconf.sh:
BACKUP_PASSCOMMAND="echo your-password-here"

# 3. Test access
borg list /path/to/repo

# 4. Restore normally
./server.sh restore
```

**IMPORTANT:** Store BORG password separately from backups!

---

## Testing Your Recovery Plan

### Monthly Quick Test (5 minutes)

```bash
# Verify backups exist and are recent
ls -lth .bak/$(date +%Y)/ | head -5

# Check backup sizes are reasonable
du -sh .bak/$(date +%Y)/

# For BORG, check repository info
borg info .bak/$(date +%Y)/
```

### Quarterly Full Test (30 minutes)

```bash
# Complete restoration to temp location
TESTDIR="/tmp/restore-test-$(date +%Y%m%d-%H%M%S)"
./server.sh restore .bak/2025 0 "$TESTDIR"

# Verify integrity
diff -r world "$TESTDIR/world"
# Should show recent changes only

# Start test server on different port
cd "$TESTDIR"
java -Xms2G -Xmx2G -jar paper.jar --port 25566 nogui &
TEST_PID=$!

# Wait for startup
sleep 30

# Connect and test
# Then cleanup
kill $TEST_PID
rm -rf "$TESTDIR"
```

### Annual Disaster Recovery Drill (2-4 hours)

Simulate complete server loss:

```bash
# 1. Setup new VM or spare hardware
# 2. Install OS from scratch
# 3. Configure networking, firewall
# 4. Install minecraft-server-tools
# 5. Restore from REMOTE backups only
# 6. Start server and verify
# 7. Have players test
# 8. Document time taken and issues
# 9. Update recovery procedures
```

---

## Recovery Time Objectives

| Scenario | Target RTO | Typical RPO |
|----------|-----------|-------------|
| Minor corruption | 15 min | 30 min |
| Major corruption | 30 min | 30 min |
| Griefing rollback | 30 min | Varies |
| Hardware failure (local backup) | 2 hours | 30 min |
| Hardware failure (remote only) | 4 hours | 30 min |
| Complete data loss | 8 hours | 30 min |

**RTO:** Recovery Time Objective (how long until service restored)
**RPO:** Recovery Point Objective (how much data can be lost)

---

## Common Recovery Issues

### Problem: "No backups found"

**Cause:** Incorrect backup directory or permissions

**Solution:**
```bash
# Check backup directory exists
ls -la .bak/

# Check permissions
ls -la .bak/$(date +%Y)/

# Verify BACKUP_DIRS in serverconf.sh matches actual location
grep BACKUP_DIRS serverconf.sh
```

### Problem: "Restored world won't start"

**Cause:** Incomplete restore, version mismatch, or corruption

**Solution:**
```bash
# 1. Check server logs
tail -100 logs/latest.log

# 2. Try older backup
./server.sh restore
# Select backup from 2-3 days ago

# 3. Check server JAR version matches world version
java -jar paper.jar --version
```

### Problem: "Missing player data after restore"

**Cause:** Player data not included in backup

**Solution:**
```bash
# Player data is in world/playerdata/*.dat
# Check if backup includes it:
tar -tzf backup.tar.gz | grep playerdata

# If missing, restore from a different backup
# Or manually copy from old server if available
```

---

## Post-Recovery Actions

### After Successful Recovery

1. **Document the incident:**
   - What happened
   - What was lost
   - How long recovery took
   - What worked, what didn't

2. **Review and improve:**
   - Update recovery procedures
   - Add missing backups if gaps found
   - Improve monitoring to catch issues earlier

3. **Thank your past self:**
   - Backups worked because you set them up!
   - Test them regularly to keep it that way

4. **Communicate with users:**
   - Explain what happened
   - What was lost (if anything)
   - What you're doing to prevent recurrence

---

## Emergency Contact Card

Keep this information accessible (printed or in password manager):

```
=== MINECRAFT SERVER EMERGENCY INFO ===

Server: mc.example.com
Location: /var/minecraft
Admin: admin@example.com

QUICK RECOVERY:
1. ssh admin@server
2. sudo su - minecraft
3. cd /var/minecraft
4. ./server.sh stop
5. ./server.sh restore
6. ./server.sh start

BACKUP LOCATIONS:
- Local: /var/minecraft/.bak/
- NAS: nas:/volume1/minecraft/
- Cloud: s3://minecraft-backups/

PASSWORDS:
- BORG: [password manager: servers/minecraft/borg]
- SSH: [key: ~/.ssh/minecraft_backup_key]

LAST TESTED: [date]
NEXT TEST DUE: [date + 3 months]
```

---

## See Also

- [Backup Strategies](backup-strategies.md) - Choose the right backup solution
- [Operations Guide](operations.md) - Prevent issues before they happen
- [Configuration Guide](configuration.md) - Optimize your setup
