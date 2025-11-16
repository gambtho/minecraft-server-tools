# Backup Strategies

Choosing the right backup strategy is critical for protecting your Minecraft world. This guide compares the available backends and provides recommendations.

## Table of Contents

- [Backup Backend Comparison](#backup-backend-comparison)
- [TAR Backend](#tar-backend)
- [BUP Backend](#bup-backend)
- [BORG Backend](#borg-backend)
- [Recommendation Matrix](#recommendation-matrix)
- [Capacity Planning](#capacity-planning)
- [Remote Backup Best Practices](#remote-backup-best-practices)

---

## Backup Backend Comparison

| Feature | TAR | BUP | BORG |
|---------|-----|-----|------|
| **Ease of Use** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Speed** | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Compression** | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Deduplication** | ❌ | ✅ | ✅ |
| **Encryption** | ❌ | ❌ | ✅ |
| **Space Efficiency** | ⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Incremental** | Optional | Yes | Yes |
| **Dependencies** | None | bup | borgbackup |
| **Best For** | Simple setups | Large worlds | Production |

---

## TAR Backend

### Overview

The TAR backend creates compressed tarballs (.tar.gz) of your world. Simple, portable, and universally compatible.

### Pros

✅ **No dependencies** - Works everywhere
✅ **Simple** - Easy to understand and use
✅ **Portable** - Can extract backups anywhere
✅ **Reliable** - Battle-tested format
✅ **Manual inspection** - Can browse with tar -tzf

### Cons

❌ **No deduplication** - Each backup is full size
❌ **Storage intensive** - 10GB world = 10GB backup
❌ **No encryption** - Backups stored in plaintext
❌ **Slower** - Compresses everything each time

### Configuration

```bash
BACKUP_BACKEND="tar"
TAR_RETENTION_DAYS=7              # Delete backups older than 7 days
PURGEABLE_DIRS=("$PWD/.bak/$CUR_YEAR")

# Optional: Enable incremental backups
TAR_INCREMENTAL=false
TAR_SNAPSHOT_FILE="$PWD/.tar_snapshot"
```

### Incremental Mode

When enabled, TAR creates weekly full backups and daily incremental backups:

```bash
TAR_INCREMENTAL=true
```

- **Sunday**: Full backup (~10GB for 10GB world)
- **Monday-Saturday**: Incremental (~100MB-1GB per day)
- **Restore**: Requires full backup + all incremental backups

### Use Cases

- **Home servers** (1-10 players)
- **Testing/development environments**
- **Occasional backups**
- **When disk space is not a concern**
- **Need to access backups without special tools**

### Storage Requirements

| World Size | Daily Backups | 7-Day Storage | 30-Day Storage |
|------------|---------------|---------------|----------------|
| 1 GB | 1 GB | 7 GB | 30 GB |
| 5 GB | 5 GB | 35 GB | 150 GB |
| 10 GB | 10 GB | 70 GB | 300 GB |
| 50 GB | 50 GB | 350 GB | 1.5 TB |

With incremental mode, 30-day storage ≈ (4 full + 26 incremental) = ~6-8 full backups worth.

---

## BUP Backend

### Overview

BUP (Backup) is a deduplicating backup system based on git's packfile format. Excellent for large worlds with many backups.

### Pros

✅ **Deduplication** - Only stores changed blocks
✅ **Fast** - Incremental by nature
✅ **Space efficient** - 100 backups ≈ 2-3x world size
✅ **Snapshot-based** - Browse any point in time
✅ **Mature** - Well-tested, stable

### Cons

❌ **No built-in encryption** - Store on encrypted filesystem if needed
❌ **No automatic deletion** - Must manage old snapshots manually
❌ **Less portable** - Requires bup to restore
❌ **Learning curve** - More complex than TAR

### Configuration

```bash
BACKUP_BACKEND="bup"
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"           # Local repository
    "user@remote:/backups/$CUR_YEAR" # Remote repository
)
BUP_RETENTION_DAYS=30               # Informational only
```

### How Deduplication Works

1. **First backup**: Stores all 10GB
2. **Second backup** (1 hour later): Stores only changed blocks (~50MB)
3. **Third backup** (1 day later): Stores only changed blocks (~200MB)

After 100 backups of a 10GB world:
- Without deduplication: 1TB
- With BUP: ~20-30GB (depending on change rate)

### Use Cases

- **Medium-large servers** (10-50 players)
- **Frequent backups** (hourly)
- **Long retention periods** (30+ days)
- **Limited backup storage**
- **Multiple backup points per day**

### Storage Requirements

| World Size | Change Rate | 100 Snapshots | 1000 Snapshots |
|------------|-------------|---------------|----------------|
| 1 GB | Low | 2 GB | 5 GB |
| 5 GB | Medium | 12 GB | 30 GB |
| 10 GB | Medium | 25 GB | 60 GB |
| 50 GB | High | 150 GB | 400 GB |

**Change rate:**
- Low: Spawn area, minimal building (5% daily)
- Medium: Active building, exploration (10-15% daily)
- High: Heavy terraforming, WorldEdit use (20-30% daily)

---

## BORG Backend

### Overview

BorgBackup is a modern, secure backup solution with compression, deduplication, and encryption. The most feature-rich option.

### Pros

✅ **Encryption** - AES-256 encryption built-in
✅ **Compression** - LZ4, zlib, lzma support
✅ **Deduplication** - Block-level deduplication
✅ **Automatic pruning** - Built-in retention policies
✅ **Integrity checking** - Verifies backup integrity
✅ **Space efficient** - Best compression+dedup
✅ **Fast** - Optimized C implementation

### Cons

❌ **Dependencies** - Requires borgbackup package
❌ **Complexity** - More configuration options
❌ **Repository format** - Proprietary (but open source)

### Configuration

```bash
BACKUP_BACKEND="borg"
BACKUP_DIRS=(
    "$PWD/.bak/$CUR_YEAR"
    "user@remote:/encrypted-backups/$CUR_YEAR"
)

# Retention policy (automatic pruning)
BORG_KEEP_MINUTELY=2    # Last 2 minutely backups
BORG_KEEP_HOURLY=24     # Last 24 hourly backups
BORG_KEEP_DAILY=7       # Last 7 daily backups
BORG_KEEP_WEEKLY=4      # Last 4 weekly backups
BORG_KEEP_MONTHLY=6     # Last 6 monthly backups

# Optional: Password-protected repository
BACKUP_PASSCOMMAND="pass show minecraft/borg-password"
# Or: BACKUP_PASSCOMMAND="echo superstrongpassword"
```

### Encryption

BorgBackup supports encrypted repositories:

```bash
# During first backup, Borg creates encrypted repository
# Password via BACKUP_PASSCOMMAND

# Uses repokey-blake2 mode: key stored in repo + passphrase
```

**⚠️ IMPORTANT:** Losing the passphrase means losing all backups! Store it securely:
- Password manager (pass, 1Password, LastPass)
- Encrypted file on separate system
- Physical secure location

### Automatic Pruning

Borg automatically removes old backups based on policy:

```
Time    | Backups Kept
--------|-------------
30 mins | All (2 minutely)
24 hrs  | Hourly (24)
7 days  | Daily (7)
4 weeks | Weekly (4)
6 months| Monthly (6)
```

Example: After 1 year of hourly backups, you'll have:
- Last 2 hours: Every backup
- Last day: Hourly backups (24)
- Last week: Daily backups (7)
- Last month: Weekly backups (4)
- Last 6 months: Monthly backups (6)

Total: ~43 snapshots instead of 8,760!

### Use Cases

- **Production servers** (any size)
- **Security-conscious setups**
- **Remote backups**
- **Long-term archival** (1+ years)
- **Compliance requirements** (encrypted backups)
- **Limited bandwidth** (efficient incremental)

### Storage Requirements

Similar to BUP but with better compression:

| World Size | 100 Snapshots | 1 Year Retention |
|------------|---------------|------------------|
| 1 GB | 1.5 GB | 3 GB |
| 5 GB | 10 GB | 20 GB |
| 10 GB | 20 GB | 40 GB |
| 50 GB | 120 GB | 250 GB |

---

## Recommendation Matrix

### By Server Size

| Server Type | Players | Rec. Backend | Why |
|-------------|---------|--------------|-----|
| Personal | 1-5 | TAR | Simple, sufficient |
| Small | 5-10 | TAR or BUP | BUP if many backups |
| Medium | 10-20 | BUP or BORG | Space efficiency |
| Large | 20-50 | BORG | Best features |
| Enterprise | 50+ | BORG | Production-grade |

### By Primary Concern

| Priority | Recommended | Rationale |
|----------|-------------|-----------|
| **Simplicity** | TAR | No learning curve |
| **Security** | BORG | Built-in encryption |
| **Space** | BORG > BUP > TAR | Dedup + compression |
| **Speed** | BUP > BORG > TAR | Optimized incrementals |
| **Portability** | TAR | Universal format |
| **Features** | BORG | Most comprehensive |

### By Backup Frequency

| Frequency | Recommended | Storage (10GB world, 30 days) |
|-----------|-------------|------------------------------|
| Daily | TAR | 300 GB |
| Twice Daily | BUP/BORG | 40-50 GB |
| Every 6 hours | BUP/BORG | 50-70 GB |
| Every 2 hours | BORG | 60-80 GB |
| Hourly | BORG | 80-100 GB |

---

## Capacity Planning

### Calculating Storage Needs

**For TAR:**
```
Storage = World_Size × Backups_Per_Day × Retention_Days

Example: 10GB world, 2/day, 14 days = 280GB
```

**For BUP/BORG:**
```
Storage = World_Size × (1 + Change_Rate × Days)

Example: 10GB world, 10% daily change, 30 days = 10 × (1 + 0.1 × 30) = 40GB
```

### Monitoring Storage Usage

```bash
# Check backup directory size
du -sh .bak/

# For BORG, use built-in stats
borg info /path/to/repo

# For BUP
bup -d /path/to/repo fsck --quick
```

---

## Remote Backup Best Practices

### SSH Setup

```bash
# Generate SSH key (if needed)
ssh-keygen -t ed25519 -C "minecraft-backups"

# Copy to remote server
ssh-copy-id backup-user@remote-server

# Test connection
ssh backup-user@remote-server "df -h"
```

### Network Optimization

**For slow connections:**

```bash
# Use BORG with lower compression (faster)
# In backends/borg.sh, change:
--compression lz4  # Fast, moderate compression

# Or for better compression over slow links:
--compression zlib,6  # Slower, better compression
```

**Bandwidth limiting:**

```bash
# Use trickle or rsync with bwlimit
# Example custom hook:
BACKUP_HOOK="rsync --bwlimit=5000 .bak/ remote:backups/"
# Limits to 5 MB/s
```

### Security

1. **Use dedicated backup user** with minimal permissions
   ```bash
   # On remote server
   sudo useradd -m -s /bin/bash mc-backup
   sudo mkdir /backups/minecraft
   sudo chown mc-backup /backups/minecraft
   ```

2. **Restrict SSH access** (on remote server `/home/mc-backup/.ssh/authorized_keys`):
   ```
   command="cd /backups/minecraft && exec $SSH_ORIGINAL_COMMAND" ssh-ed25519 AAAA...
   ```

3. **Use encrypted backups** (BORG with passphrase)

4. **Test restores regularly**

---

## Testing Your Strategy

### Backup Test Checklist

- [ ] Create test world
- [ ] Perform backup
- [ ] Verify backup files exist
- [ ] Check backup size is reasonable
- [ ] Restore to temporary location
- [ ] Compare restored world to original
- [ ] Test remote backup (if configured)
- [ ] Verify automatic purging works
- [ ] Document restore procedure

### Restoration Drill

Perform quarterly:

```bash
# 1. Create restore point
./server.sh fbackup

# 2. Stop server
./server.sh stop

# 3. Backup current world
cp -r world world.before-test

# 4. Restore from 24 hours ago
./server.sh restore
# Select backup from yesterday

# 5. Start server and verify
./server.sh start
./server.sh attach
# Check world integrity

# 6. Stop and restore original
./server.sh stop
rm -r world
mv world.before-test world
./server.sh start
```

---

## Migration Between Backends

### TAR → BUP

```bash
# 1. Install bup
sudo apt-get install bup

# 2. Update config
BACKUP_BACKEND="bup"

# 3. Initialize
./server.sh fbackup  # Creates bup repo

# 4. Keep TAR backups for recovery until comfortable
```

### TAR/BUP → BORG

```bash
# 1. Install borg
sudo apt-get install borgbackup

# 2. Update config
BACKUP_BACKEND="borg"
BORG_KEEP_DAILY=14
BORG_KEEP_WEEKLY=8

# 3. Optional: Set password
BACKUP_PASSCOMMAND="pass show minecraft/borg"

# 4. Initialize (will prompt for password if set)
./server.sh fbackup

# 5. Keep old backups for 30 days before purging
```

---

## Summary

| Choose TAR if | Choose BUP if | Choose BORG if |
|---------------|---------------|----------------|
| New to Linux | Need space savings | Production environment |
| Small world | Many backups/day | Security required |
| Simple setup | Medium/large world | Best of everything |
| Infrequent backups | Trust in mature tools | Long retention needed |
| Want portability | Don't need encryption | Remote backups |

**Most common choice:** BORG for production, TAR for testing/development.

---

## Further Reading

- [Configuration Guide](configuration.md) - Detailed backend settings
- [Disaster Recovery](disaster-recovery.md) - Restore procedures
- [Operations Guide](operations.md) - Day-to-day management
