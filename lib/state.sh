#!/bin/bash
# Centralized state management for minecraft-server-tools

STATE_FILE="${STATE_FILE:-$PWD/server_state.json}"

# Initialize state file if it doesn't exist
init_state() {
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
		log_debug "Initialized state file: $STATE_FILE"
	fi
}

# Get a value from the state file
get_state() {
	local key="$1"

	if [ ! -f "$STATE_FILE" ]; then
		init_state
	fi

	# Check if jq is available
	if command -v jq >/dev/null 2>&1; then
		jq -r "$key" "$STATE_FILE"
	else
		log_error "jq is required for state management but not installed"
		return 1
	fi
}

# Set a value in the state file (for boolean/numeric values)
set_state() {
	local key="$1"
	local value="$2"

	if [ ! -f "$STATE_FILE" ]; then
		init_state
	fi

	# Check if jq is available
	if ! command -v jq >/dev/null 2>&1; then
		log_error "jq is required for state management but not installed"
		return 1
	fi

	local tmp
	tmp=$(mktemp)
	jq "$key = $value" "$STATE_FILE" > "$tmp" && mv "$tmp" "$STATE_FILE"
	log_debug "Updated state: $key = $value"
}

# Set a string value in the state file
set_state_string() {
	local key="$1"
	local value="$2"

	if [ ! -f "$STATE_FILE" ]; then
		init_state
	fi

	# Check if jq is available
	if ! command -v jq >/dev/null 2>&1; then
		log_error "jq is required for state management but not installed"
		return 1
	fi

	local tmp
	tmp=$(mktemp)
	jq --arg val "$value" "$key = \$val" "$STATE_FILE" > "$tmp" && mv "$tmp" "$STATE_FILE"
	log_debug "Updated state: $key = \"$value\""
}

# Get current server state
get_server_state() {
	get_state ".server"
}

# Get current backup state
get_backup_state() {
	get_state ".backup"
}

# Display full state in human-readable format
show_state() {
	if [ ! -f "$STATE_FILE" ]; then
		log_error "State file not found: $STATE_FILE"
		return 1
	fi

	if command -v jq >/dev/null 2>&1; then
		cat "$STATE_FILE" | jq '.'
	else
		cat "$STATE_FILE"
	fi
}
