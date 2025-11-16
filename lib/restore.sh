#!/bin/bash
# Restore operations for minecraft-server-tools

# Create a selection dialog for user to choose from array
choose_from() {
	local items=("$@")
	select item in "${items[@]}"; do
		echo "$item"
		return
	done
}

# Check if an item is in the array
is_in() {
	local item="$1"
	shift
	local array=("$@")

	# These :space: things allow checking that *exactly* this item is in array
	if [[ ${array[*]} =~ (^|[[:space:]])"$item"($|[[:space:]]) ]]; then
		return
	fi
	false
}

# Restore a backup snapshot
server_restore() {
	local backup_dir
	local snapshot_index
	local dest="$PWD"

	# Parameters are only used for testing backups, so thorough checks are not needed
	if [ $# -ge 2 ]; then
		backup_dir="$1"
		snapshot_index=$2
	fi
	if [ $# -eq 3 ]; then
		dest="$3"
	fi

	# Only check if server is running when restoring to current directory
	if [ "$dest" = "$PWD" ]; then
		assert_not_running
	fi

	if [ ${#BACKUP_DIRS[@]} -eq 0 ]; then
		log_error "No backup directories found, abort"
		return 1
	fi

	# Select backup directory
	if [ -z ${backup_dir+x} ]; then
		log_info "From where get the snapshot?"
		backup_dir="$(choose_from "${BACKUP_DIRS[@]}")"
	fi
	if ! is_in "$backup_dir" "${BACKUP_DIRS[@]}" ; then
		log_error "No valid backup directory selected, abort"
		return 1
	fi

	# Get list of snapshots
	local snapshots
	snapshots="$( backup_backend_run "ls \"$backup_dir\"" )"
	log_debug "Snapshots found:"
	log_debug "$snapshots"
	if [ -z "$snapshots" ]; then
		log_error "No snapshots found, abort"
		return 1
	fi
	# Convert multiline string to bash array
	snapshots=($(echo "$snapshots"))

	# Select snapshot
	local snapshot
	if [ -z ${snapshot_index+x} ]; then
		log_info "Select which snapshot to restore"
		snapshot=$(choose_from "${snapshots[@]}")
	else
		snapshot="${snapshots[snapshot_index]}"
	fi
	if ! is_in "$snapshot" "${snapshots[@]}" ; then
		log_error "No valid snapshot selected, abort"
		return 1
	fi

	log_debug "Restoring snapshot \"$snapshot\" from \"$backup_dir\""

	# If we restore to PWD, we will overwrite the current world, which might be harmful
	local oldworld_name
	if [ "$dest" = "$PWD" ] && [[ -d "$WORLD_NAME" ]]; then
		oldworld_name="${WORLD_NAME}.old.$(date +'%F_%H-%M-%S.%N')"
		log_info "Preserving old world: $(mv -n -v "$PWD/$WORLD_NAME" "$PWD/$oldworld_name")"
	fi

	# Perform the restore
	backup_backend_run "restore \"$backup_dir\" \"$snapshot\" \"$dest\""
	local status=$?

	# If we preserved the current world, but failed to restore the snapshot
	if [ -n "${oldworld_name+x}" ] && [ $status -ne 0 ]; then
		log_error "Failed to restore snapshot, putting old world back where it was:"
		rm -rv "${PWD:?}/$WORLD_NAME"
		mv -v "$PWD/$oldworld_name" "$PWD/$WORLD_NAME"
		return 1
	fi

	log_debug "Snapshot restored"

	# Update status file
	if type update_status_file >/dev/null 2>&1; then
		update_status_file "restore" "success" "Restored snapshot $snapshot from $backup_dir"
	fi

	return 0
}
