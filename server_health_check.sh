
#!/usr/bin/env bash

# Server Health Check - DevOps Project
# Checks multiple remote Linux servers via SSH.

set -euo pipefail

# Log file
LOG_FILE="server_health_$(date +%Y%m%d_%H%M%S).log"
readonly LOG_FILE

# Failed server counter
FAILED=0

# Logging functions
log_info() {
    echo "[INFO] $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo "[ERROR] $1" | tee -a "$LOG_FILE" >&2
}

# Usage information
print_usage() {
    echo "Usage: $0 -f <server_list_file> -u <remote_user>"
    echo "  -f  Server list file"
    echo "  -u  Remote SSH username"
    echo "  -h  Display help"
}

# Handle interruption
on_interrupt() {
    log_error "Interrupted. Partial results saved in $LOG_FILE"
    exit 130
}

trap on_interrupt INT TERM

# Remote server health check
check_server() {
    local server="$1"
    local user="$2"

    log_info "--- Checking Server: $server ---"

    if ssh -T \
        -o BatchMode=yes \
        -o ConnectTimeout=5 \
        -o StrictHostKeyChecking=accept-new \
        "${user}@${server}" "bash -s" <<'EOF' | tee -a "$LOG_FILE"

set -euo pipefail

echo "--- System Uptime ---"
uptime

echo "--- Disk Usage (Root /) ---"
df -h / | awk 'NR==2 {
    print "Used: " $5 " (" $3 "/" $2 ")"
}'

echo "--- Memory Usage ---"
free -m | awk 'NR==2 {
    printf "Used: %sMB / Total: %sMB (%.2f%%)\n",
    $3, $2, ($2 > 0 ? ($3/$2)*100 : 0)
}'

echo "--- SSH Security Check ---"

AUTH_LOG="/var/log/auth.log"

if [[ -f /var/log/secure ]]; then
    AUTH_LOG="/var/log/secure"
fi

if [[ ! -f "$AUTH_LOG" ]]; then
    echo "SSH authentication log not found."
elif [[ ! -r "$AUTH_LOG" ]]; then
    echo "SSH authentication log is not readable."
else
    count=$(grep -c "Failed password" "$AUTH_LOG" || true)
    echo "Failed SSH Attempts: $count"
fi

EOF
    then
        log_info "--- Finished Check: $server ---"
        return 0
    else
        log_error "SSH or remote health check failed: $server"
        return 1
    fi
}

# Main function
main() {
    local server_file=""
    local remote_user=""

    while getopts ":f:u:h" opt; do
        case "$opt" in
            f) server_file="$OPTARG" ;;
            u) remote_user="$OPTARG" ;;
            h)
                print_usage
                return 0
                ;;
            \?)
                log_error "Invalid option: -$OPTARG"
                print_usage
                return 1
                ;;
            :)
                log_error "Option -$OPTARG requires an argument."
                print_usage
                return 1
                ;;
        esac
    done

    if [[ -z "$server_file" || -z "$remote_user" ]]; then
        log_error "Missing required arguments."
        print_usage
        return 1
    fi

    if [[ ! -f "$server_file" ]]; then
        log_error "Server file not found: $server_file"
        return 1
    fi

    local -a servers=()
    local line

    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"

        [[ -z "$line" || "$line" == \#* ]] && continue

        servers+=("$line")
    done < "$server_file"

    if [[ ${#servers[@]} -eq 0 ]]; then
        log_error "No servers found."
        return 1
    fi

    log_info "Found ${#servers[@]} server(s)."
    log_info "Starting health checks..."

    local server_host

    for server_host in "${servers[@]}"; do
        if ! check_server "$server_host" "$remote_user"; then
            FAILED=$((FAILED + 1))
        fi
    done

    log_info "All checks completed."
    log_info "Log saved to: $LOG_FILE"

    if [[ "$FAILED" -gt 0 ]]; then
        log_error "$FAILED of ${#servers[@]} server check(s) failed."
        return 1
    fi

    log_info "All servers passed successfully."
    return 0
}

main "$@"

