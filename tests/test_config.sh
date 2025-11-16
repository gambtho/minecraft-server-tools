#!/bin/bash
# Test configuration loading and validation

source tests/test_functions.sh

echo "Testing Configuration Loading..."
echo ""

# Test 1: Configuration file should exist
assert_file_exists "serverconf.sh" "serverconf.sh should exist"

# Test 2: Configuration should load without errors
assert_success "source serverconf.sh" "Configuration should load successfully"

# Test 3: Required variables should be set
source serverconf.sh

assert_equals "tar" "$BACKUP_BACKEND" "BACKUP_BACKEND should be set"
assert_equals "7" "$TAR_RETENTION_DAYS" "TAR_RETENTION_DAYS should be 7"
assert_equals "1" "$SAVE_WAIT_INITIAL" "SAVE_WAIT_INITIAL should be 1"
assert_equals "30" "$PLAYER_CHECK_TIMEOUT" "PLAYER_CHECK_TIMEOUT should be 30"
assert_equals "60" "$SAVE_TIMEOUT" "SAVE_TIMEOUT should be 60"

# Test 4: Borg retention variables
assert_equals "2" "$BORG_KEEP_MINUTELY" "BORG_KEEP_MINUTELY should be 2"
assert_equals "24" "$BORG_KEEP_HOURLY" "BORG_KEEP_HOURLY should be 24"
assert_equals "7" "$BORG_KEEP_DAILY" "BORG_KEEP_DAILY should be 7"

# Test 5: Notification variables
assert_equals "1" "$NOTIFY_ON_BACKUP_SUCCESS" "NOTIFY_ON_BACKUP_SUCCESS should be 1"
assert_equals "1" "$NOTIFY_ON_BACKUP_FAILURE" "NOTIFY_ON_BACKUP_FAILURE should be 1"

print_test_summary
