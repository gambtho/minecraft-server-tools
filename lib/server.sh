#!/bin/bash
# Server management functions for minecraft-server-tools

# Send command to minecraft server via tmux
send_cmd() {
	tmux -S "$TMUX_SOCKET" send -t "$TMUX_WINDOW" "$1" enter
}

# Assert server is not running
assert_not_running() {
	if server_running; then
		log_info "It seems a server is already running. If this is not the case,\
			manually attach to the running screen and close it."
		exit 1
	fi
}

# Assert server is running
assert_running() {
	if ! server_running; then
		log_info "Server not running"
		exit 1
	fi
}

# Start the minecraft server
server_start() {
	assert_not_running

	# Ensure tmux socket directory exists with correct permissions
	if [ ! -d "$TMUX_SOCKET_DIR" ]; then
		mkdir -p "$TMUX_SOCKET_DIR"
		chmod 750 "$TMUX_SOCKET_DIR"
		log_debug "Created tmux socket directory: $TMUX_SOCKET_DIR"
	fi

	if [ ! -f "eula.txt" ]
	then
		log_info "eula.txt not found. Creating and accepting EULA."
		echo "eula=true" > "eula.txt"
	fi

	tmux -S "$TMUX_SOCKET" new-session -s "$TMUX_WINDOW" -d \
		$JRE_JAVA $JVM_ARGS -jar "$JAR" $JAR_ARGS
	pid=$(tmux -S "$TMUX_SOCKET" list-panes -t "$TMUX_WINDOW" -F "#{pane_pid}")
	echo $pid > "$PIDFILE"
	log_info "Started with PID $pid"

	# Update state
	if type set_state_string >/dev/null 2>&1; then
		set_state_string ".server.pid" "$pid"
		set_state ".server.running" "true"
		set_state_string ".server.started_at" "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
	fi

	# Send notifications
	if [ "${NOTIFY_ON_SERVER_START:-0}" -eq 1 ] && type notify_success >/dev/null 2>&1; then
		notify_success "Server started (PID $pid)"
	fi

	# Update status file
	if type update_status_file >/dev/null 2>&1; then
		update_status_file "server_start" "success" "Server started with PID $pid"
	fi

	exit
}

# Stop the minecraft server
server_stop() {
	assert_running
	send_cmd "stop"

	if [ ! -f "$PIDFILE" ] || [ ! -s "$PIDFILE" ]; then
		log_error "PID file missing or empty, cannot monitor shutdown"
		exit 1
	fi

	local pid
	pid="$(cat "$PIDFILE")"

	local RET=1
	while [ ! $RET -eq 0 ]
	do
		sleep 1
		ps -p "$pid" > /dev/null 2>&1
		RET=$?
	done

	log_info "stopped the server"

	rm -f "$PIDFILE"

	# Update state
	if type set_state >/dev/null 2>&1; then
		set_state ".server.running" "false"
		set_state ".server.pid" "null"
	fi

	# Send notifications
	if [ "${NOTIFY_ON_SERVER_STOP:-0}" -eq 1 ] && type notify_success >/dev/null 2>&1; then
		notify_success "Server stopped"
	fi

	# Update status file
	if type update_status_file >/dev/null 2>&1; then
		update_status_file "server_stop" "success" "Server stopped"
	fi

	exit
}

# Attach to server console
server_attach() {
	assert_running
	tmux -S "$TMUX_SOCKET" attach -t "$TMUX_WINDOW"
	exit
}

# Check if server is running
server_running() {
	if [ -f "$PIDFILE" ] && [ -s "$PIDFILE" ]; then
		local pid
		pid="$(cat "$PIDFILE")"
		if [ -n "$pid" ] && ps -p "$pid" > /dev/null 2>&1; then
			return 0
		fi
	fi
	return 1
}

# Display server status
server_status() {
	if server_running
	then
		log_info "Server is running"
	else
		log_info "Server is not running"
	fi
	exit
}

# Check if players are online
players_online() {
	local timeout="${PLAYER_CHECK_TIMEOUT:-30}"
	local elapsed=0

	send_cmd "list"
	sleep "${PLAYER_LIST_WAIT:-1}"

	while [ "$(tail -n 3 "$LOGFILE" | grep -c "There are")" -lt 1 ]
	do
		if [ $elapsed -ge $timeout ]; then
			log_error "Timeout waiting for player list response"
			return 1
		fi
		sleep "${PLAYER_LIST_WAIT:-1}"
		((elapsed += PLAYER_LIST_WAIT))
	done

	[ "$(tail -n 3 "$LOGFILE" | grep -c "There are 0")" -lt 1 ]
}

# Get server status and output as JSON
get_server_status() {
	local status_file="${STATUS_FILE:-server_status.json}"
	cat > "$status_file" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "server": {
    "running": $(server_running && echo "true" || echo "false"),
    "pid": $(server_running && cat "$PIDFILE" 2>/dev/null || echo "null"),
    "world": "$WORLD_NAME",
    "hostname": "$(hostname)"
  },
  "backup_backend": "$BACKUP_BACKEND",
  "health": "ok"
}
EOF
	cat "$status_file"
}

# Check if backup service is running
backup_running() {
	systemctl is-active --quiet mc-backup.service
}

# Check if force backup service is running
fbackup_running() {
	systemctl is-active --quiet mc-fbackup.service
}
