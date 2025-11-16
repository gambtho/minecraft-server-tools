#!/bin/bash
# Backup operations for minecraft-server-tools

# Run backend-specific backup command
backup_backend_run() {
	local cmd
	# Determine backend command prefix
	if [ "${BACKUP_BACKEND:-tar}" = "bup" ]; then
		cmd="bup"
	elif [ "${BACKUP_BACKEND:-tar}" = "borg" ]; then
		cmd="borg"
	else
		cmd="tar"
	fi
	cmd="${cmd}_$1"
	log_debug "Backup backend command: \"$cmd\""
	eval "$cmd"
}

# Initialize backup directories and backend
init_backup() {
	local retcode=0
	for backup_dir in "${BACKUP_DIRS[@]}"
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

# Generate backup metadata file
generate_backup_metadata() {
	local metadata_file="$1"

	# Get server version if available
	local server_version="unknown"
	if [ -f "version_history.json" ]; then
		server_version=$(grep -o '"id":"[^"]*"' version_history.json | head -1 | cut -d'"' -f4)
	fi

	# Get world size
	local world_size_mb
	world_size_mb=$(du -sm "$WORLD_NAME" 2>/dev/null | cut -f1 || echo "0")

	# Check if players are online
	local players_status="false"
	if server_running && players_online 2>/dev/null; then
		players_status="true"
	fi

	cat > "$metadata_file" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "world_name": "$WORLD_NAME",
  "backup_name": "$BACKUP_NAME",
  "backup_backend": "$BACKUP_BACKEND",
  "server_version": "$server_version",
  "world_size_mb": $world_size_mb,
  "players_online": $players_status,
  "hostname": "$(hostname)",
  "script_version": "1.0"
}
EOF
}

# Update status file with backup information
update_status_file() {
	local event_type="$1"
	local status_value="$2"
	local message="$3"

	local status_file="${STATUS_FILE:-server_status.json}"

	# Create minimal status file
	cat > "$status_file" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "server": {
    "running": $(server_running && echo "true" || echo "false"),
    "pid": $(server_running && cat "$PIDFILE" 2>/dev/null || echo "null"),
    "world": "$WORLD_NAME"
  },
  "last_event": {
    "type": "$event_type",
    "status": "$status_value",
    "message": "$message",
    "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  },
  "health": "ok"
}
EOF
}

# Test backup integrity by restoring and comparing
test_backup_integrity() {
	if [ ${BACKUP_CHECK_MODE:-0} = 0 ]; then
		log_info "Backup integrity check: skipped"
		return 0
	fi

	local retcode=0
	for backup_dir in "${BACKUP_DIRS[@]}"
	do
		if [[ "$backup_dir" == *:* ]] && [ "${BACKUP_CHECK_MODE:-0}" = 1 ]; then
			log_info "Skipping check of remote backup at $backup_dir"
			continue
		fi

		local tmpdir
		tmpdir=$(mktemp -d)

		# Restore most recent backup to a temporary dir
		if ! server_restore "$backup_dir" 0 "$tmpdir" ; then
			log_error "Failed to get latest snapshot from \"$backup_dir\""
			retcode=1
		elif ! same_world "$WORLD_NAME" "$tmpdir/$WORLD_NAME" ; then
			log_error "Latest backup from \"$backup_dir\" differs from current world!"
			retcode=1
		else
			log_info "Backup at \"$backup_dir\" is OK"
		fi

		rm -r "$tmpdir"
	done

	if [ $retcode -ne 0 ] ; then
		log_error "Backup integrity check: FAILED"
	else
		log_info "Backup integrity check: OK"
	fi
	return $retcode
}

# Create backup
create_backup() {
	# Run pre-backup hook
	if [ -n "${BACKUP_PRE_HOOK:-}" ]; then
		log_info "Running pre-backup hook"
		if ! eval "$BACKUP_PRE_HOOK"; then
			log_error "Pre-backup hook failed"
			return 1
		fi
	fi

	# Initialize backup directories first
	init_backup

	# Update state - backup in progress
	if type set_state >/dev/null 2>&1; then
		set_state ".backup.backup_in_progress" "true"
	fi

	# Check disk space before backup
	local required_size
	required_size=$(estimate_backup_size)
	local all_ok=true

	for backup_dir in "${BACKUP_DIRS[@]}"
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
	local backup_status=$?

	test_backup_integrity
	local integrity_status=$?

	# Update state - backup completed
	if type set_state >/dev/null 2>&1; then
		set_state ".backup.backup_in_progress" "false"
		set_state_string ".backup.last_backup" "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
	fi

	# Send notifications and run post-backup hook based on results
	if [ $backup_status -eq 0 ] && [ $integrity_status -eq 0 ]; then
		# Update state - success
		if type set_state_string >/dev/null 2>&1; then
			set_state_string ".backup.last_backup_status" "success"
		fi

		# Run post-backup hook only on success
		if [ -n "${BACKUP_HOOK:-}" ]; then
			log_info "Running post-backup hook"
			eval "$BACKUP_HOOK"
		fi

		if [ "${NOTIFY_ON_BACKUP_SUCCESS:-1}" -eq 1 ] && type notify_success >/dev/null 2>&1; then
			notify_success "Backup completed successfully"
		fi

		# Update status file
		update_status_file "backup" "success" "Backup completed successfully"
		return 0
	else
		# Update state - failure
		if type set_state_string >/dev/null 2>&1; then
			set_state_string ".backup.last_backup_status" "failed"
		fi

		if [ "${NOTIFY_ON_BACKUP_FAILURE:-1}" -eq 1 ] && type notify_failure >/dev/null 2>&1; then
			notify_failure "Backup failed - check logs for details"
		fi

		# Update status file
		update_status_file "backup" "failed" "Backup failed - check logs"
		return 1
	fi
}

# Safe backup with server running (disables autosave)
server_backup_safe() {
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

	sleep "${SAVE_WAIT_INITIAL:-1}"
	while [ "$(tail -n 3 "$LOGFILE" | grep -c "Saved the game")" -lt 1 ]
	do
		if [ $elapsed -ge $timeout ]; then
			log_error "Timeout waiting for save to complete"
			send_cmd "save-on"
			return 1
		fi
		sleep "${SAVE_WAIT_CHECK:-1}"
		((elapsed += SAVE_WAIT_CHECK))
	done
	sleep "${SAVE_WAIT_POST:-2}"
	log_info "Done! starting backup..."

	create_backup

	local RET=$?

	log_info "Re-enabling auto-save"
	send_cmd "save-on"

	server_purge_backups
}

# Unsafe backup (server not running)
server_backup_unsafe() {
	log_info "No running server detected. Running Backup"
	create_backup
}

# Main backup function
server_backup() {
	local force=$1

	if [ "$force" = "true" ]; then
		if backup_running; then
			log_info "A backup is running. Aborting..."
			return
		fi
	else
		if fbackup_running; then
			log_info "A force backup is running. Aborting..."
			return
		fi
	fi

	if server_running; then
		server_backup_safe "$force"
	else
		server_backup_unsafe
	fi
}

# Purge old backups
server_purge_backups() {
	log_info "Purging old backups..."
	backup_backend_run "remove_old"
}

# List backups from all backup directories
server_ls_backups() {
	if [ ${#BACKUP_DIRS[@]} -eq 0 ]; then
		log_error "No backup directories configured"
		return 1
	fi

	for backup_dir in "${BACKUP_DIRS[@]}"
	do
		log_info "Backups in $backup_dir:"
		backup_backend_run "ls \"$backup_dir\""
		echo ""
	done
}
