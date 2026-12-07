#!/usr/bin/env bash
# VisionSpark - Independent Daily Lab Server Report
# Usage: ./daily-check.sh [log-file] [disk-threshold-percent]

set -u
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPORT_DIR="$SCRIPT_DIR/reports"

if (( $# > 2 )); then
    echo "Usage: $0 [log-file] [disk-threshold-percent]" >&2
    exit 2
fi

LOG_FILE="${1:-$SCRIPT_DIR/sample.log}"
THRESHOLD="${2:-80}"

if [[ ! "$THRESHOLD" =~ ^[0-9]+$ ]]; then
    echo "Error: disk threshold must be a whole number from 0 to 100." >&2
    exit 2
fi
THRESHOLD_NUM=$((10#$THRESHOLD))
if (( THRESHOLD_NUM > 100 )); then
    echo "Error: disk threshold must be between 0 and 100." >&2
    exit 2
fi

if [[ "$LOG_FILE" != /* ]]; then
    LOG_FILE="$SCRIPT_DIR/$LOG_FILE"
fi

for cmd in date df free awk mkdir chmod cat hostname; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: required command '$cmd' is unavailable." >&2
        exit 4
    fi
done

if ! mkdir -p "$REPORT_DIR"; then
    echo "Error: cannot create report directory: $REPORT_DIR" >&2
    exit 4
fi

DISK_OUTPUT="$(df -hP /)" || {
    echo "Error: could not collect disk capacity." >&2
    exit 4
}
DISK_USED="$(df -P / | awk 'NR == 2 {gsub(/%/, "", $5); print $5}')" || {
    echo "Error: could not determine disk usage." >&2
    exit 4
}
if [[ ! "$DISK_USED" =~ ^[0-9]+$ ]]; then
    echo "Error: disk usage output was not understood." >&2
    exit 4
fi

MEMORY_OUTPUT="$(free -h)" || {
    echo "Error: could not collect memory information." >&2
    exit 4
}
MEMORY_AVAILABLE="$(free -h | awk '/^Mem:/ {print $7; found=1} END {if (!found) exit 1}')" || {
    echo "Error: could not determine available memory." >&2
    exit 4
}

UTC_TIMESTAMP="$(date -u '+%Y-%m-%dT%H:%M:%SZ')" || {
    echo "Error: could not create UTC timestamp." >&2
    exit 4
}
FILE_TIMESTAMP="$(date -u '+%Y%m%d-%H%M%S')" || exit 4
REPORT_FILE="$REPORT_DIR/daily-report-$FILE_TIMESTAMP.txt"

LOG_STATUS=0
if [[ -f "$LOG_FILE" && -r "$LOG_FILE" ]]; then
    LOG_COUNTS="$(awk '
        /INFO/  { info++ }
        /WARN/  { warn++ }
        /ERROR/ { error++ }
        END {
            printf "INFO count: %d\nWARN count: %d\nERROR count: %d\n",
                   info, warn, error
        }
    ' "$LOG_FILE")" || {
        echo "Error: could not parse log file." >&2
        exit 4
    }
    LOG_MESSAGE="Log file: $LOG_FILE"
else
    LOG_STATUS=3
    LOG_COUNTS="INFO count: unavailable\nWARN count: unavailable\nERROR count: unavailable"
    LOG_MESSAGE="Warning: log file is missing or unreadable: $LOG_FILE"
fi

{
    echo "===== Daily College Lab Server Report ====="
    echo "UTC timestamp: $UTC_TIMESTAMP"
    echo "Host: $(hostname)"
    echo
    echo "===== Disk Capacity ====="
    printf '%s\n' "$DISK_OUTPUT"
    echo "Disk usage percentage: ${DISK_USED}%"
    echo "Configured disk threshold: ${THRESHOLD_NUM}%"
    echo
    echo "===== Memory Information ====="
    printf '%s\n' "$MEMORY_OUTPUT"
    echo "Available memory (human-readable): $MEMORY_AVAILABLE"
    echo
    echo "===== Application Log Analysis ====="
    echo "$LOG_MESSAGE"
    printf '%b\n' "$LOG_COUNTS"
    echo
    echo "===== Report Complete ====="
} > "$REPORT_FILE" || {
    echo "Error: could not write report: $REPORT_FILE" >&2
    exit 4
}

if ! chmod 600 "$REPORT_FILE"; then
    echo "Error: could not set report permissions." >&2
    exit 4
fi

cat "$REPORT_FILE"
echo
echo "Report saved to: $REPORT_FILE"

if (( LOG_STATUS == 3 )); then
    exit 3
elif (( DISK_USED > THRESHOLD_NUM )); then
    echo "Warning: disk usage (${DISK_USED}%) exceeds threshold (${THRESHOLD_NUM}%)."
    exit 1
else
    echo "Disk usage (${DISK_USED}%) is within threshold (${THRESHOLD_NUM}%)."
    exit 0
fi
