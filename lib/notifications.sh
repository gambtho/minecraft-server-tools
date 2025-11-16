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
		echo "$message" | mail -s "[$level] Minecraft Server - $WORLD_NAME" "$NOTIFY_EMAIL" 2>/dev/null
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
