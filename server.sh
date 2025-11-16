#!/bin/bash
# Minecraft server management script with modular architecture

# Load configuration
if [ -e "serverconf.sh" ]
then
	source "serverconf.sh"
else
	echo "[ERROR] No configuration found in PWD. Exiting."
	exit 1
fi

# Load core libraries
if [ -f "lib/core.sh" ]; then
	source "lib/core.sh"
else
	echo "[ERROR] lib/core.sh not found. Exiting."
	exit 1
fi

if [ -f "lib/utils.sh" ]; then
	source "lib/utils.sh"
else
	log_error "lib/utils.sh not found. Exiting."
	exit 1
fi

if [ -f "lib/state.sh" ]; then
	source "lib/state.sh"
	# Initialize state file
	init_state
else
	log_error "lib/state.sh not found. Exiting."
	exit 1
fi

if [ -f "lib/server.sh" ]; then
	source "lib/server.sh"
else
	log_error "lib/server.sh not found. Exiting."
	exit 1
fi

if [ -f "lib/backup.sh" ]; then
	source "lib/backup.sh"
else
	log_error "lib/backup.sh not found. Exiting."
	exit 1
fi

if [ -f "lib/restore.sh" ]; then
	source "lib/restore.sh"
else
	log_error "lib/restore.sh not found. Exiting."
	exit 1
fi

# Load notification system if available
if [ -f "lib/notifications.sh" ]; then
	source "lib/notifications.sh"
fi

# Load backend implementations
if [ -f "backends/tar.sh" ]; then
	source "backends/tar.sh"
else
	log_error "backends/tar.sh not found. Exiting."
	exit 1
fi

if [ -f "backends/bup.sh" ]; then
	source "backends/bup.sh"
else
	log_error "backends/bup.sh not found. Exiting."
	exit 1
fi

if [ -f "backends/borg.sh" ]; then
	source "backends/borg.sh"
else
	log_error "backends/borg.sh not found. Exiting."
	exit 1
fi

# Validate configuration
if ! validate_config; then
	exit 1
fi

# Check dependencies before executing commands
if ! check_dependencies; then
	exit 1
fi

# Main command dispatcher
case $1 in
	"start")
		server_start
		;;
	"stop")
		server_stop
		;;
	"attach")
		server_attach
		;;
	"backup")
		server_backup
		;;
	"restore")
		server_restore
		;;
	"status")
		server_status
		;;
	"fbackup")
		server_backup "true"
		;;
	"ls")
		server_ls_backups
		;;
	"health")
		get_server_status
		;;
	"state")
		show_state
		;;
	*)
		echo "Usage: $0 start|stop|attach|status|backup|fbackup|ls|restore|health|state"
		;;
esac
