#!/bin/bash
# TAR backup backend for minecraft-server-tools

tar_init() {
    # nothing to do for tar?
    log_debug "tar: no tar init..."
}

tar_remove_old() {
    log_debug "tar: removing older backups..."

	local status
	local retcode=1
	local retention_days="${TAR_RETENTION_DAYS:-7}"

    for backup_dir in "${PURGEABLE_DIRS[@]}"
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

# TODO: Make default .tar with optional bup
tar_create_backup() {
    log_debug "tar: backing up..."

	local status
	local tar_opts="-czf"

    # Generate backup metadata
    local metadata_file="${TEMP_DIR}/${BACKUP_NAME}_metadata.json"
    generate_backup_metadata "$metadata_file"

	# Check if incremental backups are enabled
	if [ "$TAR_INCREMENTAL" = true ]; then
		tar_opts="$tar_opts --listed-incremental=$TAR_SNAPSHOT_FILE"

		# Reset snapshot file weekly for full backup (on Sundays)
		local day_of_week
		day_of_week=$(date +%u)
		if [ "$day_of_week" -eq 7 ]; then
			log_info "tar: performing weekly full backup (resetting snapshot)"
			rm -f "$TAR_SNAPSHOT_FILE"
		else
			log_info "tar: creating incremental backup"
		fi
	fi

    # Build list of files to back up (only include files that exist)
    local files_to_backup=()

    # Always include world if it exists
    if [ -d "./$WORLD_NAME" ]; then
        files_to_backup+=("./$WORLD_NAME")
    fi

    # Include nether and end dimensions if they exist
    if [ -d "./${WORLD_NAME}_nether" ]; then
        files_to_backup+=("./${WORLD_NAME}_nether")
    fi
    if [ -d "./${WORLD_NAME}_the_end" ]; then
        files_to_backup+=("./${WORLD_NAME}_the_end")
    fi

    # Include minecraft-server-tools if it exists
    if [ -d "./minecraft-server-tools" ]; then
        files_to_backup+=("./minecraft-server-tools")
    fi

    # Include server.properties if it exists
    if [ -f "server.properties" ]; then
        files_to_backup+=("server.properties")
    fi

    # save world to a temporary archive
    local archname="${TEMP_DIR}/${BACKUP_NAME}_$(date +%F_%H-%M-%S).tar.gz"
    tar $tar_opts "$archname" "${files_to_backup[@]}" -C "${TEMP_DIR}" "${BACKUP_NAME}_metadata.json"
	status=$?
    rm -f "$metadata_file"
    if [ $status -ne 0 ]; then
        log_error "tar: failed to save the world"
        rm "$archname" #remove (probably faulty) archive
        return 1
    fi
    log_debug "tar: world saved to $archname, pushing it to backup directories..."

	# 0 if could save to at least one backup dir
	# TODO: make more strict?
    local retcode=1
    for backup_dir in "${BACKUP_DIRS[@]}"
    do
        log_info "tar: backing up to \"$backup_dir\""
        # scp acts as cp for local destination directories
        scp "$archname" "$backup_dir/"
		status=$?
        if [ $status -ne 0 ]; then
            log_error "tar: failed pushing to \"$backup_dir\", moving on"
        else
            retcode=0
        fi
     done

    rm "$archname"

    log_debug "tar: backup finished"

    return $retcode
}

# server_restore relies on output format of this function
tar_ls() {
    local backup_dir="$1"

    if [[ "$backup_dir" == *:* ]]; then
        local remote
        local remote_dir
        remote="$(echo "$backup_dir" | cut -d: -f1)"
        remote_dir="$(echo "$backup_dir" | cut -d: -f2)"
        ssh "$remote" "ls -1 \"$remote_dir\"" | grep "tar.gz" | sort -r
	else
        ls -1 "$backup_dir" | grep "tar.gz" | sort -r
	fi
}

tar_restore() {
    local remote="$1"
    local snapshot="$2"
	local dest="$3"
	local status

    scp "$remote/$snapshot" "${TEMP_DIR}/"
	status=$?
    if [ $status -ne 0 ]; then
        log_error "tar: failed to get archive from \"$remote/$snapshot\""
        return 1
    fi

    tar -xzf "${TEMP_DIR}/$snapshot" -C "$dest"
	status=$?
	if [ $status -ne 0 ]; then
		log_error "tar: failed to extract archive"
		rm -f "${TEMP_DIR}/$snapshot"
		return 1
	fi
	rm -f "${TEMP_DIR}/$snapshot"
	return 0
}
