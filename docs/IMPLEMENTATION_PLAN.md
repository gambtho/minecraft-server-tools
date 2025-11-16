# Minecraft Server Tools - Implementation Plan

**Version:** 1.0
**Date:** 2025-11-15
**Status:** Draft

## Executive Summary

This document outlines a comprehensive implementation plan to address 39 identified improvements across security, functionality, code quality, and documentation for the minecraft-server-tools project. The plan is organized into 4 phases over an estimated 12-16 weeks of development time.

### Overview of Changes
- **Critical Issues:** 4 items (security vulnerabilities, missing functions)
- **High Priority:** 4 items (service configuration, error handling)
- **Medium Priority:** 6 items (validation, error messages, configuration)
- **Code Quality:** 6 items (consistency, shellcheck compliance)
- **Features:** 8 items (rotation, monitoring, notifications)
- **Documentation:** 4 items (guides, examples, runbooks)
- **Testing:** 3 items (coverage, CI/CD, fixtures)
- **Architecture:** 4 items (modularity, logging, state management)

---

## Phase 1: Critical Fixes & Stability (Week 1-2)

**Goal:** Fix security vulnerabilities, missing functionality, and critical bugs that could cause failures.

### Task 1.1: Fix Missing BACKUP_HOOK Variable
**File:** `serverconf.sh`
**Priority:** Critical
**Effort:** 15 minutes

**Implementation:**
1. Add default variable definition after line 46:
   ```bash
   # Hook command to run after successful backup (optional)
   # Example: BACKUP_HOOK="echo 'Backup completed at $(date)' | mail -s 'MC Backup' admin@example.com"
   BACKUP_HOOK=""
   ```
2. Update README.md to document the BACKUP_HOOK variable
3. Add example hooks for common use cases
sss
**Testing:**
- Verify server.sh backup completes without errors
- Test with custom hook command
- Verify hook only runs after successful backups

**Success Criteria:**
- No "command not found" errors
- Documentation updated
- Example hooks provided

---

### Task 1.2: Implement server_ls_backups Function
**File:** `server.sh`
**Priority:** Critical
**Effort:** 1 hour

**Implementation:**
1. Add function after line 296:
   ```bash
   function server_ls_backups() {
       if [ ${#BACKUP_DIRS[@]} -eq 0 ]; then
           log_error "No backup directories configured"
           return 1
       fi

       for backup_dir in ${BACKUP_DIRS[*]}
       do
           log_info "Backups in $backup_dir:"
           backup_backend_run "ls \"$backup_dir\""
           echo ""
       done
   }
   ```
2. Update line 430 usage message to include "ls" option
3. Test with all three backends

**Testing:**
- Test with tar backend
- Test with bup backend
- Test with borg backend
- Test with multiple backup directories
- Test with remote directories

**Success Criteria:**
- `./server.sh ls` lists all backups
- Works with all backends
- tests.sh passes

---

### Task 1.3: Fix Security - Quote All Variable Expansions
**Files:** `server.sh`, `backends/tar.sh`, `backends/bup.sh`, `backends/borg.sh`
**Priority:** Critical
**Effort:** 2 hours

**Implementation:**

**server.sh changes:**
1. Line 74: `ps -p "$(cat "$PIDFILE")"`
2. Line 92: `[ -f "$PIDFILE" ] && [ "$(cat "$PIDFILE")" != "" ]`
3. Line 113: `tail -n 3 "$LOGFILE"`
4. Line 118: `tail -n 3 "$LOGFILE"`
5. Line 143: `ssh "$remote" "mkdir -p \"$remote_dir\""`
6. Line 153: `diff -r "$1" "$2"`
7. Line 222: `tail -n 3 "$LOGFILE"`

**backends/tar.sh changes:**
1. Line 15: `find "$backup_dir" -name "*.tar.gz" -type f -mtime +7 -delete`
2. Line 37: `tar -czf "$archname" "./$WORLD_NAME" "./${WORLD_NAME}_nether" "./${WORLD_NAME}_the_end" "./minecraft-server-tools" "server.properties"`
3. Line 76: `ssh "$remote" "ls -1 \"$remote_dir\""`

**backends/bup.sh changes:**
1. Add quotes around all path variables in function calls

**backends/borg.sh changes:**
1. Add quotes around all path variables in function calls

**Testing:**
- Create test directories with spaces in names
- Verify all operations work correctly
- Run shellcheck on all modified files
- Run full test suite

**Success Criteria:**
- All shellcheck SC2086 warnings resolved
- Test suite passes
- Operations work with paths containing spaces

---

### Task 1.4: Fix PID File Race Condition
**File:** `server.sh`
**Priority:** Critical
**Effort:** 30 minutes

**Implementation:**
1. Improve server_running() function (line 91):
   ```bash
   function server_running() {
       if [ -f "$PIDFILE" ] && [ -s "$PIDFILE" ]; then
           local pid
           pid="$(cat "$PIDFILE")"
           if [ -n "$pid" ] && ps -p "$pid" > /dev/null 2>&1; then
               return 0
           fi
       fi
       return 1
   }
   ```
2. Update server_stop() to handle missing PID gracefully

**Testing:**
- Test with missing PID file
- Test with empty PID file
- Test with invalid PID
- Test with valid running process

**Success Criteria:**
- No errors with missing/empty PID files
- Correct detection of running server
- Clean error messages

---

### Task 1.5: Fix Borg Prune Prefix Bug
**File:** `backends/borg.sh`
**Priority:** Critical
**Effort:** 15 minutes

**Implementation:**
1. Line 42: Change from `--prefix '{hostname}-'` to `--prefix "${BACKUP_NAME}_"`
2. Verify prefix matches the format used in line 31

**Testing:**
- Create multiple borg backups
- Run prune operation
- Verify old backups are actually removed
- Check that correct backups are retained

**Success Criteria:**
- Prune actually removes old backups
- Retention policy is correctly applied
- No unintended backups are deleted

---

## Phase 2: High Priority & Service Improvements (Week 3-4)

**Goal:** Fix service configuration, improve error handling, and add essential validation.

### Task 2.1: Add WorkingDirectory to Systemd Services
**Files:** `minecraft.service`, `mc-backup.service`, `mc-fbackup.service`
**Priority:** High
**Effort:** 30 minutes

**Implementation:**
1. Add to each service file after the `Group=` line:
   ```ini
   WorkingDirectory=/var/minecraft
   StandardOutput=journal
   StandardError=journal
   ```
2. Update README.md installation instructions
3. Test service startup and backup operations

**Testing:**
- Install services on test system
- Verify server starts correctly
- Verify backups work via timer
- Check journalctl for proper logging

**Success Criteria:**
- Services start from correct directory
- All paths resolve correctly
- Logs appear in systemd journal

---

### Task 2.2: Add Error Checking to Backend Operations
**Files:** `backends/tar.sh`, `backends/bup.sh`, `backends/borg.sh`
**Priority:** High
**Effort:** 2 hours

**Implementation:**

**backends/tar.sh:**
1. Line 95-96: Add tar extraction error check:
   ```bash
   tar -xzf "/tmp/$snapshot" -C "$dest"
   local status=$?
   if [ $status -ne 0 ]; then
       log_error "tar: failed to extract archive"
       rm -f "/tmp/$snapshot"
       return 1
   fi
   rm -f "/tmp/$snapshot"
   return 0
   ```

**backends/bup.sh:**
1. Add error checking to bup_restore (line 66)
2. Verify index operations succeed

**backends/borg.sh:**
1. Line 81-83: Add cd error checking:
   ```bash
   cd "$dest" || {
       log_error "borg: failed to change to destination directory"
       return 1
   }
   borg extract "${remote}::${snapshot}"
   local status=$?
   cd - > /dev/null || true
   return $status
   ```

**Testing:**
- Test restore with corrupted archives
- Test with permission issues
- Test with full disk scenarios
- Verify error messages are clear

**Success Criteria:**
- All operations check return codes
- Clear error messages on failure
- Failed operations don't leave partial state

---

### Task 2.3: Improve SSH Error Handling
**File:** `server.sh`
**Priority:** High
**Effort:** 1 hour

**Implementation:**
1. Update init_backup() function (line 136):
   ```bash
   function init_backup() {
       local retcode=0
       for backup_dir in ${BACKUP_DIRS[*]}
       do
           if [[ $backup_dir == *:* ]]; then
               local remote
               local remote_dir
               remote="$(echo "$backup_dir" | cut -d: -f1)"
               remote_dir="$(echo "$backup_dir" | cut -d: -f2)"
               log_debug "Creating remote directory: $remote:$remote_dir"
               if ! ssh "$remote" "mkdir -p \"$remote_dir\""; then
                   log_error "Failed to create remote directory: $backup_dir"
                   retcode=1
               fi
           else
               log_debug "Creating local directory: $backup_dir"
               if ! mkdir -p "$backup_dir"; then
                   log_error "Failed to create local directory: $backup_dir"
                   retcode=1
               fi
           fi
       done

       if ! backup_backend_run "init"; then
           log_error "Failed to initialize backup backend"
           return 1
       fi

       return $retcode
   }
   ```

**Testing:**
- Test with unreachable remote host
- Test with SSH authentication failure
- Test with permission denied on remote
- Verify error messages are helpful

**Success Criteria:**
- SSH failures are caught and reported
- Operations continue with other backup dirs
- Clear indication of which operations failed

---

### Task 2.4: Fix Unsafe find Command
**File:** `backends/tar.sh`
**Priority:** High
**Effort:** 30 minutes

**Implementation:**
1. Line 15: Make deletion safer and configurable:
   ```bash
   function tar_remove_old() {
       log_debug "tar: removing older backups..."

       local status
       local retcode=1
       local retention_days="${TAR_RETENTION_DAYS:-7}"

       for backup_dir in ${PURGEABLE_DIRS[*]}
       do
           log_info "tar: cleaning up \"$backup_dir\" (keeping ${retention_days} days)"

           # First, show what will be deleted
           if [ $VERBOSE -ne 0 ]; then
               find "$backup_dir" -name "*.tar.gz" -type f -mtime +"$retention_days" -print
           fi

           # Then delete
           find "$backup_dir" -name "*.tar.gz" -type f -mtime +"$retention_days" -delete
           status=$?

           if [ $status -ne 0 ]; then
               log_error "tar: failed cleaning \"$backup_dir\", moving on"
           else
               retcode=0
           fi
       done

       log_debug "tar: backup purge finished"
       return $retcode
   }
   ```

2. Add to serverconf.sh:
   ```bash
   # Number of days to retain tar backups (default: 7)
   TAR_RETENTION_DAYS=7
   ```

**Testing:**
- Create test backups with different ages
- Verify correct backups are deleted
- Test with verbose mode
- Verify retention days configuration works

**Success Criteria:**
- Only old backups are removed
- Verbose mode shows what will be deleted
- Retention period is configurable

---

## Phase 3: Medium Priority & Code Quality (Week 5-8)

**Goal:** Improve validation, consistency, code quality, and add essential features.

### Task 3.1: Add Dependency Checking
**File:** `server.sh`
**Priority:** Medium
**Effort:** 1.5 hours

**Implementation:**
1. Add function near beginning of script (after line 21):
   ```bash
   function check_dependencies() {
       local missing=()
       local required=("tmux" "diff" "mktemp" "date")

       # Add backend-specific dependencies
       case $BACKUP_BACKEND in
           "bup")
               required+=("bup")
               ;;
           "borg")
               required+=("borg")
               ;;
           "tar")
               required+=("tar" "scp")
               ;;
       esac

       # Check for remote backups
       for backup_dir in ${BACKUP_DIRS[*]}
       do
           if [[ $backup_dir == *:* ]]; then
               required+=("ssh")
               break
           fi
       done

       for cmd in "${required[@]}"; do
           if ! command -v "$cmd" >/dev/null 2>&1; then
               missing+=("$cmd")
           fi
       done

       if [ ${#missing[@]} -gt 0 ]; then
           log_error "Missing required dependencies: ${missing[*]}"
           log_error "Please install missing dependencies and try again"
           return 1
       fi

       log_debug "All dependencies satisfied"
       return 0
   }
   ```

2. Call at start of main operations:
   ```bash
   # Before case statement, around line 405
   if ! check_dependencies; then
       exit 1
   fi
   ```

**Testing:**
- Test with missing tmux
- Test with missing backend tools
- Test with all dependencies present
- Verify clear error messages

**Success Criteria:**
- Missing dependencies are detected
- Clear error messages indicate what's missing
- No cryptic failures from missing commands

---

### Task 3.2: Improve Error Messages with Context
**Files:** All shell scripts
**Priority:** Medium
**Effort:** 2 hours

**Implementation:**
1. Update log functions to include script context:
   ```bash
   SCRIPT_NAME="$(basename "$0")"

   function log_debug() {
       if [ $VERBOSE -ne 0 ]; then
           printf "[DEBUG][$SCRIPT_NAME] $1\n" >&2
       fi
   }
   log_info() { printf "[INFO][$SCRIPT_NAME] $1\n" ; }
   log_error() { printf "[ERROR][$SCRIPT_NAME] $1\n" >&2 ; }
   ```

2. Add function name to log messages in critical functions
3. Include line numbers for critical errors (optional)

**Testing:**
- Trigger various error conditions
- Verify messages are clear and helpful
- Check log format is consistent

**Success Criteria:**
- All error messages include context
- Easy to identify source of errors
- Consistent formatting

---

### Task 3.3: Use Configurable Temporary Directory
**File:** `backends/tar.sh`
**Priority:** Medium
**Effort:** 30 minutes

**Implementation:**
1. Add to serverconf.sh:
   ```bash
   # Temporary directory for backup operations
   # Must have enough space for full world backup
   TEMP_DIR="${TMPDIR:-/tmp}"
   ```

2. Update tar.sh line 36:
   ```bash
   local archname="${TEMP_DIR}/${BACKUP_NAME}_$(date +%F_%H-%M-%S).tar.gz"
   ```

3. Update tar.sh line 88:
   ```bash
   scp "$remote/$snapshot" "${TEMP_DIR}/"
   ```

4. Update tar.sh line 95:
   ```bash
   tar -xzf "${TEMP_DIR}/$snapshot" -C "$dest"
   ```

**Testing:**
- Test with default /tmp
- Test with custom TEMP_DIR
- Verify cleanup happens
- Test with full /tmp

**Success Criteria:**
- Configurable temp directory
- Works with custom locations
- Cleanup always occurs

---

### Task 3.4: Remove or Document Backend-Specific Hook Example
**File:** `server.sh`
**Priority:** Medium
**Effort:** 15 minutes

**Implementation:**
1. Remove backup_hook_example function (lines 23-25)
2. Add comprehensive hook examples to README.md:
   ```markdown
   ### Backup Hook Examples

   #### Email Notification
   ```bash
   BACKUP_HOOK="echo 'Backup completed' | mail -s 'Minecraft Backup' admin@example.com"
   ```

   #### Discord Webhook
   ```bash
   BACKUP_HOOK="curl -X POST -H 'Content-Type: application/json' -d '{\"content\":\"Minecraft backup completed\"}' YOUR_WEBHOOK_URL"
   ```

   #### Copy to Additional Location
   ```bash
   BACKUP_HOOK="rsync -av .bak/ /mnt/external-backup/"
   ```
   ```

**Testing:**
- Verify removal doesn't break anything
- Test example hooks from documentation

**Success Criteria:**
- Unused function removed
- Multiple hook examples documented
- Examples work for all backends

---

### Task 3.5: Add Persistent Timer Setting
**File:** `mc-backup.timer`, `daily-mc-backup.timer`
**Priority:** Medium
**Effort:** 15 minutes

**Implementation:**
1. Add to both timer files in [Timer] section:
   ```ini
   [Timer]
   OnCalendar=*:0/30  # or daily
   Persistent=true
   AccuracySec=1min
   Unit=mc-backup.service  # or mc-fbackup.service
   ```

**Testing:**
- Stop system during scheduled backup time
- Start system and verify backup runs
- Check systemd journal for catch-up

**Success Criteria:**
- Missed backups run on system start
- Timer behavior is reliable
- Documented in README

---

### Task 3.6: Configure tmux Socket Permissions
**File:** `serverconf.sh`, `server.sh`
**Priority:** Medium
**Effort:** 45 minutes

**Implementation:**
1. Update serverconf.sh:
   ```bash
   TMUX_SOCKET_DIR="${TMUX_SOCKET_DIR:-/var/minecraft/tmux}"
   TMUX_SOCKET="$TMUX_SOCKET_DIR/mc_tmux_socket"
   ```

2. Create socket directory in server_start():
   ```bash
   function server_start() {
       assert_not_running

       # Ensure tmux socket directory exists with correct permissions
       if [ ! -d "$TMUX_SOCKET_DIR" ]; then
           mkdir -p "$TMUX_SOCKET_DIR"
           chmod 750 "$TMUX_SOCKET_DIR"
       fi

       # ... rest of function
   }
   ```

3. Update README with multi-user access instructions

**Testing:**
- Test with multiple users
- Verify permissions are correct
- Test socket access

**Success Criteria:**
- Socket directory has correct permissions
- Multiple authorized users can access
- Documented for multi-user setups

---

### Task 3.7: Standardize Function Syntax
**Files:** All shell scripts
**Priority:** Code Quality
**Effort:** 1 hour

**Implementation:**
1. Choose standard: `function_name()` (no function keyword)
2. Update all function declarations:
   - Remove `function` keyword from all declarations
   - Keep just `function_name() {`
3. Add to coding standards documentation

**Changes:**
- server.sh: ~30 functions to update
- backends: ~12 functions to update

**Testing:**
- Source all scripts to check syntax
- Run full test suite
- Verify shellcheck passes

**Success Criteria:**
- Consistent function syntax throughout
- No syntax errors
- Shellcheck clean

---

### Task 3.8: Make Magic Numbers Configurable
**Files:** `server.sh`, `backends/tar.sh`, `serverconf.sh`
**Priority:** Code Quality
**Effort:** 1 hour

**Implementation:**
1. Add to serverconf.sh:
   ```bash
   # Timing configurations (in seconds)
   SAVE_WAIT_INITIAL=1      # Initial wait for save command
   SAVE_WAIT_CHECK=1        # Wait between save status checks
   SAVE_WAIT_POST=2         # Wait after save confirmed
   PLAYER_LIST_WAIT=1       # Wait for player list response

   # Already added in Task 2.4:
   # TAR_RETENTION_DAYS=7
   ```

2. Replace hardcoded values in server.sh:
   ```bash
   # Line 221
   sleep $SAVE_WAIT_INITIAL

   # Line 223-224
   while [ $(tail -n 3 "$LOGFILE" | grep -c "Saved the game") -lt 1 ]
   do
       sleep $SAVE_WAIT_CHECK
   done

   # Line 226
   sleep $SAVE_WAIT_POST

   # Line 112
   sleep $PLAYER_LIST_WAIT
   ```

**Testing:**
- Test with default values
- Test with custom values
- Verify timing works correctly

**Success Criteria:**
- All magic numbers are configurable
- Defaults work for typical servers
- Documented in configuration file

---

### Task 3.9: Fix Deprecated Systemd Options
**File:** `mc-backup.service`
**Priority:** Code Quality
**Effort:** 15 minutes

**Implementation:**
1. Replace lines 11-12:
   ```ini
   # Old:
   # StartLimitInterval=10min
   # StartLimitBurst=3

   # New:
   StartLimitIntervalSec=600
   StartLimitBurst=3
   ```

2. Verify compatibility with systemd versions

**Testing:**
- Reload systemd daemon
- Test service restart limits
- Verify no deprecation warnings

**Success Criteria:**
- No systemd warnings
- Rate limiting still works
- Compatible with modern systemd

---

### Task 3.10: Add Timeout to Log Parsing
**File:** `server.sh`
**Priority:** Code Quality
**Effort:** 1 hour

**Implementation:**
1. Update players_online() function:
   ```bash
   function players_online() {
       local timeout="${PLAYER_CHECK_TIMEOUT:-30}"
       local elapsed=0

       send_cmd "list"
       sleep $PLAYER_LIST_WAIT

       while [ $(tail -n 3 "$LOGFILE" | grep -c "There are") -lt 1 ]
       do
           if [ $elapsed -ge $timeout ]; then
               log_error "Timeout waiting for player list response"
               return 1
           fi
           sleep $PLAYER_LIST_WAIT
           ((elapsed += PLAYER_LIST_WAIT))
       done

       [ $(tail -n 3 "$LOGFILE" | grep -c "There are 0") -lt 1 ]
   }
   ```

2. Update server_backup_safe() similar timeout logic:
   ```bash
   function server_backup_safe() {
       local force=$1
       local timeout="${SAVE_TIMEOUT:-60}"
       local elapsed=0

       log_info "Detected running server. Checking if players online..."
       if [ "$force" != "true" ] && ! players_online; then
           log_info "Players are not online. Not backing up."
           return
       fi

       log_info "Disabling autosave"
       send_cmd "save-off"
       send_cmd "save-all flush"
       log_info "Waiting for save... If froze, run /save-on to re-enable autosave!!"

       sleep $SAVE_WAIT_INITIAL
       while [ $(tail -n 3 "$LOGFILE" | grep -c "Saved the game") -lt 1 ]
       do
           if [ $elapsed -ge $timeout ]; then
               log_error "Timeout waiting for save to complete"
               send_cmd "save-on"
               return 1
           fi
           sleep $SAVE_WAIT_CHECK
           ((elapsed += SAVE_WAIT_CHECK))
       done

       sleep $SAVE_WAIT_POST
       log_info "Done! starting backup..."

       # ... rest of function
   }
   ```

3. Add to serverconf.sh:
   ```bash
   # Timeout for server response checks (in seconds)
   PLAYER_CHECK_TIMEOUT=30
   SAVE_TIMEOUT=60
   ```

**Testing:**
- Test with responsive server
- Test with unresponsive server
- Verify timeouts work correctly
- Check error messages are clear

**Success Criteria:**
- Operations don't hang indefinitely
- Clear timeout error messages
- Configurable timeout values

---

### Task 3.11: Run ShellCheck and Fix All Warnings
**Files:** All shell scripts
**Priority:** Code Quality
**Effort:** 3 hours

**Implementation:**
1. Install shellcheck
2. Run on all scripts:
   ```bash
   shellcheck server.sh
   shellcheck serverconf.sh
   shellcheck backends/*.sh
   shellcheck tests.sh
   ```

3. Fix all warnings by category:
   - SC2086: Quote variables (already addressed in Phase 1)
   - SC2046: Quote command substitutions
   - SC2034: Unused variables
   - SC2154: Referenced but not assigned variables
   - SC2155: Declare and assign separately
   - SC2164: Use cd ... || exit

4. Add shellcheck to test suite:
   ```bash
   # In tests.sh
   echo "Running shellcheck..."
   shellcheck server.sh backends/*.sh tests.sh
   ```

5. Add .shellcheckrc configuration:
   ```
   # Disable specific checks if needed
   # disable=SC1090  # Can't follow non-constant source
   ```

**Testing:**
- Run shellcheck on all files
- Verify no warnings remain
- Test scripts still work
- Add to CI pipeline

**Success Criteria:**
- Zero shellcheck warnings
- All scripts pass validation
- Shellcheck integrated into testing

---

## Phase 4: Features & Documentation (Week 9-12)

**Goal:** Add new features, comprehensive documentation, and improved testing.

### Task 4.1: Implement Backup Rotation for Bup/Borg
**Files:** `backends/bup.sh`, `backends/borg.sh`, `server.sh`
**Priority:** Feature
**Effort:** 2 hours

**Implementation:**

**For bup:**
1. Add function to bup.sh:
   ```bash
   function bup_remove_old() {
       log_debug "bup: removing old backups..."

       local retention_days="${BUP_RETENTION_DAYS:-30}"
       local cutoff_date=$(date -d "$retention_days days ago" +%Y-%m-%d)

       for backup_dir in ${PURGEABLE_DIRS[*]}
       do
           log_info "bup: cleaning up \"$backup_dir\" (keeping ${retention_days} days)"

           # List snapshots older than cutoff
           local old_snapshots=$(bup -d "$(bup_local)" ls -r "$backup_dir" "$BACKUP_NAME" | \
                                 grep -v "latest" | \
                                 awk -v cutoff="$cutoff_date" '$0 < cutoff')

           if [ -n "$old_snapshots" ]; then
               log_info "bup: Would remove: $old_snapshots"
               log_info "bup: Note - bup doesn't support snapshot deletion. Use 'bup gc' manually."
           else
               log_info "bup: No old snapshots to remove"
           fi
       done
   }
   ```

**For borg:**
Borg already has prune in create_backup, but we need to expose it:
1. Verify prune is working (after Task 1.5 fix)
2. Make retention policy configurable in serverconf.sh:
   ```bash
   # Borg backup retention policy
   BORG_KEEP_MINUTELY=2
   BORG_KEEP_HOURLY=24
   BORG_KEEP_DAILY=7
   BORG_KEEP_WEEKLY=4
   BORG_KEEP_MONTHLY=6
   ```

3. Update borg_create_backup to use variables:
   ```bash
   borg prune                          \
       --prefix "${BACKUP_NAME}_"      \
       --keep-minutely ${BORG_KEEP_MINUTELY:-2}   \
       --keep-hourly   ${BORG_KEEP_HOURLY:-24}    \
       --keep-daily    ${BORG_KEEP_DAILY:-7}      \
       --keep-weekly   ${BORG_KEEP_WEEKLY:-4}     \
       --keep-monthly  ${BORG_KEEP_MONTHLY:-6}    \
       "$backup_dir"
   ```

**Update server.sh:**
1. Update server_purge_backups() to call backend purge:
   ```bash
   function server_purge_backups() {
       for backup_dir in ${PURGEABLE_DIRS[*]}
       do
           log_info "Purging old backups in ${backup_dir}"
           backup_backend_run "remove_old"
       done
   }
   ```

**Testing:**
- Create many backups
- Verify purge works for each backend
- Check retention policies are respected
- Verify no data loss

**Success Criteria:**
- All backends support purge
- Retention configurable per backend
- Documented in README

---

### Task 4.2: Add Disk Space Check Before Backup
**File:** `server.sh`
**Priority:** Feature
**Effort:** 1.5 hours

**Implementation:**
1. Add function after line 150:
   ```bash
   function check_disk_space() {
       local path="$1"
       local required_mb="$2"

       # Extract directory from potential remote path
       if [[ $path == *:* ]]; then
           local remote="$(echo "$path" | cut -d: -f1)"
           local remote_dir="$(echo "$path" | cut -d: -f2)"
           local available=$(ssh "$remote" "df -BM '$remote_dir' | tail -1 | awk '{print \$4}'" | tr -d 'M')
       else
           local available=$(df -BM "$path" | tail -1 | awk '{print $4}' | tr -d 'M')
       fi

       if [ -z "$available" ]; then
           log_error "Could not determine available disk space for $path"
           return 1
       fi

       if [ "$available" -lt "$required_mb" ]; then
           log_error "Insufficient disk space at $path: ${available}MB available, ${required_mb}MB required"
           return 1
       fi

       log_debug "Disk space check OK for $path: ${available}MB available"
       return 0
   }

   function estimate_backup_size() {
       # Estimate size as current world size + 20% margin
       local world_size=$(du -sm "$WORLD_NAME" 2>/dev/null | cut -f1)
       if [ -z "$world_size" ]; then
           log_debug "Could not determine world size, using default estimate"
           echo "1000"
           return
       fi
       echo $((world_size + world_size / 5))
   }
   ```

2. Add check to create_backup():
   ```bash
   function create_backup() {
       init_backup

       # Check disk space before backup
       local required_size=$(estimate_backup_size)
       local all_ok=true

       for backup_dir in ${BACKUP_DIRS[*]}
       do
           if ! check_disk_space "$backup_dir" "$required_size"; then
               all_ok=false
           fi
       done

       if [ "$all_ok" = false ] && [ "${BACKUP_FORCE_INSUFFICIENT_SPACE:-0}" -eq 0 ]; then
           log_error "Aborting backup due to insufficient disk space"
           return 1
       fi

       backup_backend_run "create_backup"
       test_backup_integrity
   }
   ```

3. Add to serverconf.sh:
   ```bash
   # Force backup even if disk space appears insufficient (not recommended)
   BACKUP_FORCE_INSUFFICIENT_SPACE=0
   ```

**Testing:**
- Test with sufficient space
- Test with insufficient space
- Test with remote directories
- Test with force flag
- Verify error messages

**Success Criteria:**
- Backups fail early if no space
- Clear error messages
- Works for local and remote
- Force option available

---

### Task 4.3: Add Notification System
**File:** New file `lib/notifications.sh`, update `server.sh`
**Priority:** Feature
**Effort:** 2.5 hours

**Implementation:**
1. Create `lib/notifications.sh`:
   ```bash
   #!/bin/bash

   # Notification system for minecraft server tools

   function notify_success() {
       local message="$1"
       _send_notification "SUCCESS" "$message"
   }

   function notify_failure() {
       local message="$1"
       _send_notification "FAILURE" "$message"
   }

   function notify_warning() {
       local message="$1"
       _send_notification "WARNING" "$message"
   }

   function _send_notification() {
       local level="$1"
       local message="$2"

       # Email notification
       if [ -n "$NOTIFY_EMAIL" ]; then
           echo "$message" | mail -s "[$level] Minecraft Server - $WORLD_NAME" "$NOTIFY_EMAIL"
       fi

       # Discord webhook
       if [ -n "$NOTIFY_DISCORD_WEBHOOK" ]; then
           local color
           case $level in
               "SUCCESS") color="3066993" ;;  # Green
               "FAILURE") color="15158332" ;; # Red
               "WARNING") color="15105570" ;; # Orange
           esac

           curl -X POST -H "Content-Type: application/json" \
                -d "{\"embeds\":[{\"title\":\"[$level] $WORLD_NAME\",\"description\":\"$message\",\"color\":$color}]}" \
                "$NOTIFY_DISCORD_WEBHOOK" 2>/dev/null
       fi

       # Slack webhook
       if [ -n "$NOTIFY_SLACK_WEBHOOK" ]; then
           curl -X POST -H "Content-Type: application/json" \
                -d "{\"text\":\"[$level] $WORLD_NAME: $message\"}" \
                "$NOTIFY_SLACK_WEBHOOK" 2>/dev/null
       fi

       # Custom command
       if [ -n "$NOTIFY_CUSTOM_COMMAND" ]; then
           eval "$NOTIFY_CUSTOM_COMMAND \"$level\" \"$message\""
       fi
   }
   ```

2. Update server.sh to source notifications:
   ```bash
   # After line 13
   if [ -f "lib/notifications.sh" ]; then
       source "lib/notifications.sh"
   fi
   ```

3. Add notifications to key functions:
   ```bash
   # In create_backup after test_backup_integrity
   if [ $? -eq 0 ]; then
       notify_success "Backup completed successfully"
   else
       notify_failure "Backup integrity check failed"
   fi

   # In server_start
   notify_success "Server started (PID $pid)"

   # In server_stop
   notify_success "Server stopped"
   ```

4. Add to serverconf.sh:
   ```bash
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
   ```

**Testing:**
- Test email notifications
- Test Discord webhook
- Test Slack webhook
- Test custom command
- Verify no notifications when disabled

**Success Criteria:**
- Multiple notification channels work
- Configurable notification levels
- No failures when notification unavailable
- Documented with examples

---

### Task 4.4: Add Backup Metadata
**File:** `server.sh`, all backends
**Priority:** Feature
**Effort:** 2 hours

**Implementation:**
1. Add function to generate metadata:
   ```bash
   function generate_backup_metadata() {
       local metadata_file="$1"

       cat > "$metadata_file" << EOF
   {
     "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
     "world_name": "$WORLD_NAME",
     "backup_name": "$BACKUP_NAME",
     "backup_backend": "$BACKUP_BACKEND",
     "server_version": "$(grep -o 'version [0-9.]*' server.properties 2>/dev/null || echo 'unknown')",
     "world_size_mb": $(du -sm "$WORLD_NAME" 2>/dev/null | cut -f1 || echo "0"),
     "players_online": $(server_running && players_online && echo "true" || echo "false"),
     "hostname": "$(hostname)",
     "script_version": "1.0"
   }
   EOF
   }
   ```

2. Update backends to include metadata:

   **tar.sh:**
   ```bash
   # In tar_create_backup before tar command
   local metadata_file="/tmp/${BACKUP_NAME}_metadata.json"
   generate_backup_metadata "$metadata_file"

   tar -czf "$archname" \
       "./$WORLD_NAME" \
       "./${WORLD_NAME}_nether" \
       "./${WORLD_NAME}_the_end" \
       "./minecraft-server-tools" \
       "server.properties" \
       -C /tmp "${BACKUP_NAME}_metadata.json"

   rm -f "$metadata_file"
   ```

   **bup.sh:**
   ```bash
   # In bup_create_backup
   local metadata_file="${WORLD_NAME}/.backup_metadata.json"
   generate_backup_metadata "$metadata_file"

   bup -d "$(bup_local)" index "$WORLD_NAME"
   # ... continue with backup

   rm -f "$metadata_file"
   ```

   **borg.sh:**
   ```bash
   # In borg_create_backup
   local metadata_file="${WORLD_NAME}/.backup_metadata.json"
   generate_backup_metadata "$metadata_file"

   borg create ... "$WORLD_NAME"

   rm -f "$metadata_file"
   ```

3. Add metadata viewing command:
   ```bash
   function server_show_backup_info() {
       local backup_dir="$1"
       local snapshot="$2"

       # Implementation depends on backend
       backup_backend_run "show_metadata \"$backup_dir\" \"$snapshot\""
   }
   ```

**Testing:**
- Create backups with metadata
- Verify metadata is included
- Test metadata extraction
- Verify all fields are correct

**Success Criteria:**
- Metadata included in all backups
- Easy to view metadata
- Useful information captured
- JSON format for parsing

---

### Task 4.5: Add Pre-Backup Hooks
**File:** `server.sh`, `serverconf.sh`
**Priority:** Feature
**Effort:** 30 minutes

**Implementation:**
1. Add to serverconf.sh:
   ```bash
   # Pre-backup hook (runs before backup starts)
   BACKUP_PRE_HOOK=""

   # Post-backup hook (runs after successful backup)
   BACKUP_HOOK=""
   ```

2. Update create_backup():
   ```bash
   function create_backup() {
       # Run pre-backup hook
       if [ -n "$BACKUP_PRE_HOOK" ]; then
           log_info "Running pre-backup hook"
           if ! $BACKUP_PRE_HOOK; then
               log_error "Pre-backup hook failed"
               return 1
           fi
       fi

       init_backup
       backup_backend_run "create_backup"
       local status=$?

       if [ $status -eq 0 ]; then
           test_backup_integrity
           status=$?
       fi

       # Run post-backup hook only on success
       if [ $status -eq 0 ] && [ -n "$BACKUP_HOOK" ]; then
           log_info "Running post-backup hook"
           $BACKUP_HOOK
       fi

       return $status
   }
   ```

3. Document in README with examples:
   ```markdown
   ### Backup Hooks

   #### Pre-backup hook examples:
   - Dump MySQL databases
   - Stop specific plugins
   - Create additional data snapshots

   #### Post-backup hook examples:
   - Upload to cloud storage
   - Update monitoring systems
   - Send notifications
   ```

**Testing:**
- Test with pre-hook
- Test with post-hook
- Test with both hooks
- Verify hooks only run when expected
- Test hook failure handling

**Success Criteria:**
- Pre-hooks run before backup
- Post-hooks run only on success
- Hook failures are handled gracefully
- Documented with examples

---

### Task 4.6: Add Health Check Status File
**File:** `server.sh`, `serverconf.sh`
**Priority:** Feature
**Effort:** 1.5 hours

**Implementation:**
1. Add to serverconf.sh:
   ```bash
   # Status file for external monitoring
   STATUS_FILE="${STATUS_FILE:-$PWD/server_status.json}"
   ```

2. Add status update function:
   ```bash
   function update_status_file() {
       local status_type="$1"
       local status_value="$2"
       local message="$3"

       # Read existing status or create new
       local status_json="{}"
       if [ -f "$STATUS_FILE" ]; then
           status_json=$(cat "$STATUS_FILE")
       fi

       # Update status
       local updated_json=$(echo "$status_json" | jq \
           --arg type "$status_type" \
           --arg value "$status_value" \
           --arg message "$message" \
           --arg timestamp "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
           '. + {($type): {status: $value, message: $message, timestamp: $timestamp}}')

       echo "$updated_json" > "$STATUS_FILE"
   }

   function get_server_status_info() {
       cat > "$STATUS_FILE" << EOF
   {
     "server": {
       "running": $(server_running && echo "true" || echo "false"),
       "pid": $(server_running && cat "$PIDFILE" || echo "null"),
       "world": "$WORLD_NAME",
       "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
     },
     "last_backup": $([ -f "${STATUS_FILE}.backup" ] && cat "${STATUS_FILE}.backup" || echo "null"),
     "health": "ok"
   }
   EOF
   }
   ```

3. Update key operations to update status:
   ```bash
   # In server_start
   update_status_file "server" "started" "Server started with PID $pid"

   # In server_stop
   update_status_file "server" "stopped" "Server stopped"

   # In create_backup
   if [ $? -eq 0 ]; then
       echo "{\"status\":\"success\",\"timestamp\":\"$(date -u +"%Y-%m-%dT%H:%M:%SZ")\"}" > "${STATUS_FILE}.backup"
   else
       echo "{\"status\":\"failed\",\"timestamp\":\"$(date -u +"%Y-%m-%dT%H:%M:%SZ")\"}" > "${STATUS_FILE}.backup"
   fi
   ```

4. Add status command:
   ```bash
   # In case statement
   "health")
       get_server_status_info
       cat "$STATUS_FILE"
       ;;
   ```

**Testing:**
- Start/stop server and check status
- Run backup and check status
- Parse status file with monitoring tools
- Verify JSON is valid

**Success Criteria:**
- Status file always up to date
- Valid JSON format
- Contains useful information
- Easy to parse with monitoring tools

---

### Task 4.7: Create Comprehensive Documentation
**Files:** `README.md`, new `docs/` directory
**Priority:** Documentation
**Effort:** 4 hours

**Implementation:**
Create new documentation structure:

**docs/installation.md:**
```markdown
# Installation Guide

## Prerequisites
- Linux system with systemd
- User account for minecraft server
- Java Runtime Environment
- One of: tar, bup, or borgbackup

## Step-by-Step Installation

### 1. Create Minecraft User
### 2. Download Server Software
### 3. Configure Server
### 4. Install systemd Services
### 5. Test Configuration
### 6. Enable Automatic Backups

## Common Issues
## Next Steps
```

**docs/configuration.md:**
```markdown
# Configuration Guide

## serverconf.sh Settings

### Server Settings
### Backup Settings
### Performance Tuning
### Advanced Options

## Backend Selection

### TAR Backend
### BUP Backend
### BORG Backend

## Example Configurations

### Small Server (1-5 players)
### Medium Server (5-20 players)
### Large Server (20+ players)
```

**docs/backup-strategies.md:**
```markdown
# Backup Strategies

## Choosing a Backend

### TAR
**Pros:**
**Cons:**
**Best for:**

### BUP
**Pros:**
**Cons:**
**Best for:**

### BORG
**Pros:**
**Cons:**
**Best for:**

## Retention Policies
## Capacity Planning
## Remote Backup Best Practices
## Testing Your Backups
```

**docs/disaster-recovery.md:**
```markdown
# Disaster Recovery

## Recovery Scenarios

### Scenario 1: Corrupted World
### Scenario 2: Accidental Deletion
### Scenario 3: Server Hardware Failure
### Scenario 4: Rollback to Previous State

## Recovery Procedures

### Full Server Recovery
### Partial World Recovery
### Configuration Recovery

## Testing Recovery Procedures
## Recovery Time Objectives
```

**docs/operations.md:**
```markdown
# Operations Guide

## Daily Operations
## Monitoring
## Maintenance Tasks
## Troubleshooting

## Common Problems

### Backup Failures
### Server Won't Start
### Performance Issues
### Disk Space Problems
```

**docs/api.md:**
```markdown
# API Reference

## Commands
## Functions
## Configuration Variables
## Status Files
## Hooks
```

**Update README.md:**
```markdown
# minecraft-server-tools

Safe Minecraft server management with automated backups.

## Quick Start
## Documentation
- [Installation Guide](docs/installation.md)
- [Configuration](docs/configuration.md)
- [Backup Strategies](docs/backup-strategies.md)
- [Disaster Recovery](docs/disaster-recovery.md)
- [Operations Guide](docs/operations.md)
- [API Reference](docs/api.md)

## Features
## Requirements
## License
## Contributing
```

**Testing:**
- Verify all links work
- Follow installation guide on clean system
- Verify examples are correct
- Get feedback from users

**Success Criteria:**
- Complete documentation
- Easy to follow guides
- Working examples
- Covers all features

---

### Task 4.8: Expand Test Coverage
**File:** `tests.sh`, new `tests/` directory
**Priority:** Testing
**Effort:** 4 hours

**Implementation:**

1. Restructure testing:
   ```bash
   tests/
   ├── test_backends.sh       # Existing backend tests
   ├── test_server.sh         # Server start/stop tests
   ├── test_player_detection.sh
   ├── test_remote_backup.sh
   ├── test_purge.sh
   ├── test_restore.sh
   └── run_all_tests.sh
   ```

2. **test_server.sh:**
   ```bash
   #!/bin/bash

   function test_server_start_stop() {
       # Create mock server jar
       # Test start
       # Test status
       # Test stop
       # Verify cleanup
   }

   function test_pidfile_handling() {
       # Test with missing PID file
       # Test with empty PID file
       # Test with invalid PID
       # Test with valid PID
   }
   ```

3. **test_player_detection.sh:**
   ```bash
   #!/bin/bash

   function test_players_online() {
       # Mock log file with players
       # Test detection with players
       # Test detection without players
       # Test timeout handling
   }
   ```

4. **test_remote_backup.sh:**
   ```bash
   #!/bin/bash

   function test_remote_tar() {
       # Setup local SSH server or mock
       # Test remote backup creation
       # Test remote backup list
       # Test remote restore
   }

   # Similar for bup and borg
   ```

5. **test_purge.sh:**
   ```bash
   #!/bin/bash

   function test_tar_purge() {
       # Create backups with different ages
       # Run purge
       # Verify correct backups removed
       # Verify recent backups kept
   }
   ```

6. **test_restore.sh:**
   ```bash
   #!/bin/bash

   function test_restore_workflow() {
       # Create world
       # Backup
       # Modify world
       # Restore
       # Verify old world preserved
       # Verify restoration correct
   }
   ```

7. **run_all_tests.sh:**
   ```bash
   #!/bin/bash

   echo "Running shellcheck..."
   shellcheck server.sh backends/*.sh tests/*.sh

   echo "Running backend tests..."
   tests/test_backends.sh

   echo "Running server tests..."
   tests/test_server.sh

   echo "Running player detection tests..."
   tests/test_player_detection.sh

   echo "Running purge tests..."
   tests/test_purge.sh

   echo "Running restore tests..."
   tests/test_restore.sh

   echo "All tests completed!"
   ```

**Testing:**
- Run each test suite independently
- Run all tests together
- Verify tests catch regressions
- Ensure tests clean up after themselves

**Success Criteria:**
- Comprehensive test coverage
- All tests pass
- Tests are reproducible
- Easy to run tests

---

### Task 4.9: Setup CI/CD Pipeline
**File:** `.github/workflows/test.yml`
**Priority:** Testing
**Effort:** 2 hours

**Implementation:**

1. Create `.github/workflows/test.yml`:
   ```yaml
   name: Test Suite

   on:
     push:
       branches: [ master ]
     pull_request:
       branches: [ master ]

   jobs:
     shellcheck:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - name: Install shellcheck
           run: sudo apt-get install -y shellcheck
         - name: Run shellcheck
           run: |
             shellcheck server.sh
             shellcheck backends/*.sh
             shellcheck tests/*.sh

     test-tar:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - name: Install dependencies
           run: sudo apt-get install -y tmux
         - name: Run tar backend tests
           run: |
             cd tests
             ./test_backends.sh tar

     test-bup:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - name: Install dependencies
           run: sudo apt-get install -y tmux bup
         - name: Run bup backend tests
           run: |
             cd tests
             ./test_backends.sh bup

     test-borg:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - name: Install dependencies
           run: sudo apt-get install -y tmux borgbackup
         - name: Run borg backend tests
           run: |
             cd tests
             ./test_backends.sh borg

     integration-tests:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - name: Install dependencies
           run: sudo apt-get install -y tmux bup borgbackup
         - name: Run all tests
           run: |
             tests/run_all_tests.sh
   ```

2. Add status badge to README.md:
   ```markdown
   [![Test Suite](https://github.com/YOUR-USERNAME/minecraft-server-tools/actions/workflows/test.yml/badge.svg)](https://github.com/YOUR-USERNAME/minecraft-server-tools/actions/workflows/test.yml)
   ```

**Testing:**
- Push to trigger CI
- Verify all jobs pass
- Test with intentional failures
- Verify badge updates

**Success Criteria:**
- CI runs on every push
- All tests automated
- Clear failure messages
- Badge shows status

---

### Task 4.10: Implement Incremental tar Backups (Optional)
**File:** `backends/tar.sh`, `serverconf.sh`
**Priority:** Feature (Optional)
**Effort:** 3 hours

**Implementation:**
1. Add to serverconf.sh:
   ```bash
   # Use incremental tar backups (reduces backup size after first full backup)
   TAR_INCREMENTAL=false
   TAR_SNAPSHOT_FILE="$PWD/.tar_snapshot"
   ```

2. Update tar_create_backup:
   ```bash
   function tar_create_backup() {
       log_debug "tar: backing up..."

       local status
       local archname="${TEMP_DIR}/${BACKUP_NAME}_$(date +%F_%H-%M-%S).tar.gz"
       local tar_opts="-czf"

       if [ "$TAR_INCREMENTAL" = true ]; then
           tar_opts="$tar_opts --listed-incremental=$TAR_SNAPSHOT_FILE"
           log_info "tar: creating incremental backup"
       fi

       tar $tar_opts "$archname" \
           "./$WORLD_NAME" \
           "./${WORLD_NAME}_nether" \
           "./${WORLD_NAME}_the_end" \
           "./minecraft-server-tools" \
           "server.properties"

       status=$?
       # ... rest of function
   }
   ```

3. Add weekly full backup logic:
   ```bash
   # Reset snapshot file weekly for full backup
   if [ "$TAR_INCREMENTAL" = true ]; then
       local day_of_week=$(date +%u)
       if [ "$day_of_week" -eq 7 ]; then
           log_info "tar: performing weekly full backup"
           rm -f "$TAR_SNAPSHOT_FILE"
       fi
   fi
   ```

**Testing:**
- Create incremental backups
- Verify size reduction
- Test full restoration
- Verify weekly full backups

**Success Criteria:**
- Incremental backups work
- Restoration successful
- Documented limitations
- Optional feature

---

## Phase 5: Architecture Refactoring (Week 13-16, Optional)

**Goal:** Improve code organization, modularity, and maintainability.

### Task 5.1: Modularize Code Structure
**Files:** Create `lib/` directory, split `server.sh`
**Priority:** Architecture (Optional)
**Effort:** 6 hours

**Implementation:**

1. Create structure:
   ```
   lib/
   ├── core.sh           # Core functions (logging, dependencies)
   ├── server.sh         # Server management functions
   ├── backup.sh         # Backup functions
   ├── restore.sh        # Restore functions
   ├── notifications.sh  # Already created
   └── utils.sh          # Utility functions
   ```

2. **lib/core.sh:**
   ```bash
   #!/bin/bash
   # Core functionality

   SCRIPT_NAME="$(basename "$0")"

   # Logging functions
   # Dependency checking
   # Configuration validation
   ```

3. **lib/server.sh:**
   ```bash
   #!/bin/bash
   # Server management

   source "lib/core.sh"

   # server_start
   # server_stop
   # server_attach
   # server_running
   # server_status
   # players_online
   ```

4. **lib/backup.sh:**
   ```bash
   #!/bin/bash
   # Backup operations

   source "lib/core.sh"

   # create_backup
   # server_backup_safe
   # server_backup_unsafe
   # server_purge_backups
   # test_backup_integrity
   ```

5. **lib/restore.sh:**
   ```bash
   #!/bin/bash
   # Restore operations

   source "lib/core.sh"

   # server_restore
   # choose_from
   # is_in
   ```

6. **lib/utils.sh:**
   ```bash
   #!/bin/bash
   # Utility functions

   # send_cmd
   # same_world
   # check_disk_space
   # estimate_backup_size
   ```

7. Update main server.sh:
   ```bash
   #!/bin/bash

   # Load configuration
   if [ -e "serverconf.sh" ]; then
       source "serverconf.sh"
   else
       echo "[ERROR] No configuration found in PWD. Exiting."
       exit 1
   fi

   # Load libraries
   source "lib/core.sh"
   source "lib/server.sh"
   source "lib/backup.sh"
   source "lib/restore.sh"
   source "lib/utils.sh"
   source "lib/notifications.sh"

   # Load backends
   source "backends/tar.sh"
   source "backends/bup.sh"
   source "backends/borg.sh"

   # Main command dispatcher
   case $1 in
       "start") server_start ;;
       "stop") server_stop ;;
       # ... etc
   esac
   ```

**Testing:**
- Source each library independently
- Run full test suite
- Verify no regressions
- Check for circular dependencies

**Success Criteria:**
- Clean module separation
- No code duplication
- All tests pass
- Easier to maintain

---

### Task 5.2: Implement Structured Logging
**File:** `lib/core.sh`, update all scripts
**Priority:** Architecture (Optional)
**Effort:** 3 hours

**Implementation:**

1. Update logging in lib/core.sh:
   ```bash
   # Enable structured logging (JSON format)
   STRUCTURED_LOGGING="${STRUCTURED_LOGGING:-false}"
   LOG_FILE="${LOG_FILE:-}"

   function log_structured() {
       local level="$1"
       local message="$2"
       local context="${3:-}"

       local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

       local log_entry
       if [ "$STRUCTURED_LOGGING" = true ]; then
           log_entry=$(jq -n \
               --arg ts "$timestamp" \
               --arg lvl "$level" \
               --arg msg "$message" \
               --arg ctx "$context" \
               --arg script "$SCRIPT_NAME" \
               '{timestamp: $ts, level: $lvl, message: $msg, context: $ctx, script: $script}')
       else
           log_entry="[$timestamp][$level][$SCRIPT_NAME] $message"
       fi

       # Output to stderr for errors, stdout for others
       if [ "$level" = "ERROR" ] || [ "$level" = "WARNING" ]; then
           echo "$log_entry" >&2
       else
           echo "$log_entry"
       fi

       # Also log to file if configured
       if [ -n "$LOG_FILE" ]; then
           echo "$log_entry" >> "$LOG_FILE"
       fi
   }

   function log_debug() {
       if [ $VERBOSE -ne 0 ]; then
           log_structured "DEBUG" "$1" "${2:-}"
       fi
   }

   log_info() { log_structured "INFO" "$1" "${2:-}" ; }
   log_error() { log_structured "ERROR" "$1" "${2:-}" ; }
   log_warning() { log_structured "WARNING" "$1" "${2:-}" ; }
   ```

2. Add to serverconf.sh:
   ```bash
   # Logging configuration
   STRUCTURED_LOGGING=false
   LOG_FILE=""  # Optional: path to log file
   ```

**Testing:**
- Test with structured logging on/off
- Parse JSON logs
- Verify log file creation
- Test log rotation

**Success Criteria:**
- JSON logging available
- Easy to parse logs
- Backward compatible
- Configurable

---

### Task 5.3: Centralized State Management
**File:** New `lib/state.sh`
**Priority:** Architecture (Optional)
**Effort:** 3 hours

**Implementation:**

1. Create lib/state.sh:
   ```bash
   #!/bin/bash
   # Centralized state management

   STATE_FILE="${STATE_FILE:-$PWD/server_state.json}"

   function init_state() {
       if [ ! -f "$STATE_FILE" ]; then
           cat > "$STATE_FILE" << EOF
   {
     "server": {
       "running": false,
       "pid": null,
       "started_at": null
     },
     "backup": {
       "last_backup": null,
       "last_backup_status": null,
       "backup_in_progress": false
     },
     "version": "1.0"
   }
   EOF
       fi
   }

   function get_state() {
       local key="$1"
       jq -r "$key" "$STATE_FILE"
   }

   function set_state() {
       local key="$1"
       local value="$2"

       local tmp=$(mktemp)
       jq "$key = $value" "$STATE_FILE" > "$tmp"
       mv "$tmp" "$STATE_FILE"
   }

   function set_state_string() {
       local key="$1"
       local value="$2"

       local tmp=$(mktemp)
       jq --arg val "$value" "$key = \$val" "$STATE_FILE" > "$tmp"
       mv "$tmp" "$STATE_FILE"
   }
   ```

2. Use state management:
   ```bash
   # In server_start
   set_state_string ".server.pid" "$pid"
   set_state ".server.running" "true"
   set_state_string ".server.started_at" "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

   # In server_stop
   set_state ".server.running" "false"
   set_state ".server.pid" "null"

   # In backup
   set_state ".backup.backup_in_progress" "true"
   # ... after backup
   set_state ".backup.backup_in_progress" "false"
   set_state_string ".backup.last_backup" "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
   set_state_string ".backup.last_backup_status" "success"
   ```

**Testing:**
- Test state persistence
- Test concurrent access
- Verify state accuracy
- Test state recovery

**Success Criteria:**
- Centralized state tracking
- Easy to query state
- JSON format for parsing
- Atomic updates

---

## Implementation Timeline

### Week 1-2: Phase 1 (Critical Fixes)
- 5 critical tasks
- Estimated: 5-6 hours total
- **Deliverable:** Stable, secure baseline

### Week 3-4: Phase 2 (High Priority)
- 4 high priority tasks
- Estimated: 5-6 hours total
- **Deliverable:** Production-ready service

### Week 5-8: Phase 3 (Medium Priority & Code Quality)
- 11 tasks
- Estimated: 15-20 hours total
- **Deliverable:** High-quality, maintainable code

### Week 9-12: Phase 4 (Features & Documentation)
- 10 tasks
- Estimated: 25-30 hours total
- **Deliverable:** Feature-complete, well-documented

### Week 13-16: Phase 5 (Optional Architecture)
- 3 optional tasks
- Estimated: 12-15 hours total
- **Deliverable:** Architecturally sound, enterprise-grade

**Total Estimated Effort:** 60-75 hours

---

## Testing Strategy

### Unit Testing
- Test individual functions in isolation
- Mock external dependencies
- Verify error handling

### Integration Testing
- Test complete workflows
- Test with actual backends
- Test remote operations

### Regression Testing
- Run full test suite after each change
- Verify no existing functionality breaks
- Track test coverage

### Performance Testing
- Test with large worlds
- Test backup duration
- Test restore speed

### Security Testing
- Test with malicious input
- Test path traversal prevention
- Test command injection prevention

---

## Rollout Strategy

### Development
1. Create feature branch for each phase
2. Implement tasks
3. Test thoroughly
4. Code review

### Staging
1. Deploy to test environment
2. Run full test suite
3. Performance testing
4. User acceptance testing

### Production
1. Backup current installation
2. Deploy changes
3. Monitor for issues
4. Be ready to rollback

### Rollback Plan
1. Keep previous version tagged
2. Document rollback procedure
3. Test rollback process
4. Have backups ready

---

## Success Metrics

### Code Quality
- Zero shellcheck warnings
- 80%+ test coverage
- All tests passing
- No known security issues

### Functionality
- All features working
- No data loss
- Reliable backups
- Fast restores

### Documentation
- Complete installation guide
- All features documented
- Working examples
- Troubleshooting guides

### Operations
- Easy to install
- Easy to configure
- Easy to monitor
- Easy to maintain

---

## Risk Management

### Risks

**Data Loss:**
- **Mitigation:** Extensive testing, backup validation
- **Impact:** Critical
- **Probability:** Low with proper testing

**Breaking Changes:**
- **Mitigation:** Backward compatibility, migration scripts
- **Impact:** High
- **Probability:** Medium

**Performance Degradation:**
- **Mitigation:** Performance testing, benchmarks
- **Impact:** Medium
- **Probability:** Low

**Incomplete Implementation:**
- **Mitigation:** Phased approach, prioritization
- **Impact:** Low
- **Probability:** Medium

---

## Maintenance Plan

### Post-Implementation
1. Monitor for issues
2. Collect user feedback
3. Address bugs promptly
4. Plan future enhancements

### Ongoing
- Monthly dependency updates
- Quarterly security reviews
- Annual feature planning
- Community engagement

---

## Appendix A: Quick Reference Checklist

### Phase 1 (Must Do)
- [ ] Fix BACKUP_HOOK variable
- [ ] Implement server_ls_backups
- [ ] Quote all variables
- [ ] Fix PID file race condition
- [ ] Fix borg prune prefix

### Phase 2 (Should Do)
- [ ] Add WorkingDirectory to services
- [ ] Add error checking to backends
- [ ] Improve SSH error handling
- [ ] Fix unsafe find command

### Phase 3 (Nice to Have)
- [ ] Add dependency checking
- [ ] Improve error messages
- [ ] Configurable temp directory
- [ ] Remove hook example
- [ ] Add persistent timers
- [ ] Configure tmux permissions
- [ ] Standardize function syntax
- [ ] Make numbers configurable
- [ ] Fix deprecated systemd options
- [ ] Add timeouts
- [ ] Run shellcheck

### Phase 4 (Features)
- [ ] Backup rotation for all backends
- [ ] Disk space checking
- [ ] Notification system
- [ ] Backup metadata
- [ ] Pre-backup hooks
- [ ] Health check status
- [ ] Comprehensive docs
- [ ] Expand tests
- [ ] Setup CI/CD
- [ ] Incremental tar (optional)

### Phase 5 (Architecture - Optional)
- [ ] Modularize code
- [ ] Structured logging
- [ ] Centralized state

---

## Appendix B: Configuration Migration

When updating serverconf.sh, existing users need migration guide:

```bash
# New required variables (add these):
BACKUP_HOOK=""

# New optional variables (add if desired):
TAR_RETENTION_DAYS=7
TEMP_DIR="${TMPDIR:-/tmp}"
SAVE_WAIT_INITIAL=1
SAVE_WAIT_CHECK=1
SAVE_WAIT_POST=2
PLAYER_LIST_WAIT=1
PLAYER_CHECK_TIMEOUT=30
SAVE_TIMEOUT=60
BACKUP_FORCE_INSUFFICIENT_SPACE=0
NOTIFY_EMAIL=""
NOTIFY_DISCORD_WEBHOOK=""
STATUS_FILE="${STATUS_FILE:-$PWD/server_status.json}"

# Borg users: verify these are set correctly
BORG_KEEP_MINUTELY=2
BORG_KEEP_HOURLY=24
BORG_KEEP_DAILY=7
BORG_KEEP_WEEKLY=4
BORG_KEEP_MONTHLY=6
```

---

## Appendix C: Version Compatibility

| Version | Minimum tmux | Minimum systemd | Backends |
|---------|-------------|----------------|----------|
| 1.0     | 2.0+        | 219+           | tar, bup, borg |
| 1.1     | 2.0+        | 229+           | tar, bup, borg |

---

**Document Version:** 1.0
**Last Updated:** 2025-11-15
**Next Review:** After Phase 1 completion
