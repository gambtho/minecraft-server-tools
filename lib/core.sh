#!/bin/bash
# Core functionality for minecraft-server-tools
# Includes logging, dependency checking, and configuration validation

SCRIPT_NAME="$(basename "$0")"

# Enable structured logging (JSON format)
STRUCTURED_LOGGING="${STRUCTURED_LOGGING:-false}"
LOG_FILE="${LOG_FILE:-}"

# Structured logging function
log_structured() {
	local level="$1"
	local message="$2"
	local context="${3:-}"

	local timestamp
	timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

	local log_entry
	if [ "$STRUCTURED_LOGGING" = true ]; then
		# Use jq if available for proper JSON formatting
		if command -v jq >/dev/null 2>&1; then
			log_entry=$(jq -n \
				--arg ts "$timestamp" \
				--arg lvl "$level" \
				--arg msg "$message" \
				--arg ctx "$context" \
				--arg script "$SCRIPT_NAME" \
				'{timestamp: $ts, level: $lvl, message: $msg, context: $ctx, script: $script}')
		else
			# Fallback to manual JSON construction if jq not available
			log_entry="{\"timestamp\":\"$timestamp\",\"level\":\"$level\",\"message\":\"$message\",\"context\":\"$context\",\"script\":\"$SCRIPT_NAME\"}"
		fi
	else
		log_entry="[$timestamp][$level][$SCRIPT_NAME] $message"
	fi

	# Output to correct stream
	# DEBUG and ERROR go to stderr, INFO goes to stdout (like original)
	if [ "$level" = "DEBUG" ] || [ "$level" = "ERROR" ] || [ "$level" = "WARNING" ]; then
		echo "$log_entry" >&2
	else
		echo "$log_entry"
	fi

	# Also log to file if configured
	if [ -n "$LOG_FILE" ]; then
		echo "$log_entry" >> "$LOG_FILE"
	fi
}

# Logging functions
function log_debug() {
	if [ "${VERBOSE:-0}" -ne 0 ]; then
		log_structured "DEBUG" "$1" "${2:-}"
	fi
}

log_info() {
	log_structured "INFO" "$1" "${2:-}"
}

log_error() {
	log_structured "ERROR" "$1" "${2:-}"
}

log_warning() {
	log_structured "WARNING" "$1" "${2:-}"
}

# Dependency checking
function check_dependencies() {
	local missing=()
	local required=("tmux" "diff" "mktemp" "date")

	# Add backend-specific dependencies
	case ${BACKUP_BACKEND:-tar} in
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
	if [ -n "${BACKUP_DIRS+x}" ]; then
		for backup_dir in "${BACKUP_DIRS[@]}"
		do
			if [[ $backup_dir == *:* ]]; then
				required+=("ssh")
				break
			fi
		done
	fi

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

# Configuration validation
function validate_config() {
	local errors=()

	# Check required variables
	if [ -z "${WORLD_NAME+x}" ]; then
		errors+=("WORLD_NAME not set")
	fi

	if [ -z "${BACKUP_BACKEND+x}" ]; then
		errors+=("BACKUP_BACKEND not set")
	fi

	if [ -z "${BACKUP_DIRS+x}" ]; then
		errors+=("BACKUP_DIRS not set")
	fi

	if [ ${#errors[@]} -gt 0 ]; then
		log_error "Configuration validation failed:"
		for error in "${errors[@]}"; do
			log_error "  - $error"
		done
		return 1
	fi

	log_debug "Configuration validation passed"
	return 0
}
