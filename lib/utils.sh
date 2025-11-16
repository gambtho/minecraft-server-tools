#!/bin/bash
# Utility functions for minecraft-server-tools

# Compare two world directories for differences
same_world() {
	local delta
	delta=$(diff -r "$1" "$2")
	if [ $? -ne 0 ]; then
		return 1
	fi
	if [ -z "$delta" ] ; then
		return 0
	fi
	return 1
}

# Check available disk space
check_disk_space() {
	local path="$1"
	local required_mb="$2"

	# Extract directory from potential remote path
	if [[ $path == *:* ]]; then
		local remote
		local remote_dir
		local available
		remote="$(echo "$path" | cut -d: -f1)"
		remote_dir="$(echo "$path" | cut -d: -f2)"
		available=$(ssh "$remote" "df -BM '$remote_dir' | tail -1 | awk '{print \$4}'" | tr -d 'M')
	else
		local available
		available=$(df -BM "$path" | tail -1 | awk '{print $4}' | tr -d 'M')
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

# Estimate backup size based on current world size
estimate_backup_size() {
	# Estimate size as current world size + 20% margin
	local world_size
	world_size=$(du -sm "$WORLD_NAME" 2>/dev/null | cut -f1)
	if [ -z "$world_size" ]; then
		log_debug "Could not determine world size, using default estimate"
		echo "1000"
		return
	fi
	echo $((world_size + world_size / 5))
}
