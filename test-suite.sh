#!/usr/bin/env bash
# Reproducible local tests. Creates only temporary files inside this project.
set -u
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$SCRIPT_DIR/daily-check.sh"
TMP_EMPTY="$SCRIPT_DIR/empty-test.log"
trap 'rm -f "$TMP_EMPTY"' EXIT

pass() { printf '[PASS] %s\n' "$1"; }
fail() { printf '[FAIL] %s\n' "$1"; exit 1; }

bash -n "$SCRIPT" || fail "bash syntax check"
pass "bash syntax check"

output="$("$SCRIPT" "$SCRIPT_DIR/sample.log" 100 2>&1)"
status=$?
[[ $status -eq 0 ]] || fail "normal sample log should exit 0 at threshold 100"
grep -q 'INFO count: 3' <<< "$output" || fail "INFO count should be 3"
grep -q 'WARN count: 1' <<< "$output" || fail "WARN count should be 1"
grep -q 'ERROR count: 2' <<< "$output" || fail "ERROR count should be 2"
pass "sample log counts (3 INFO, 1 WARN, 2 ERROR)"

: > "$TMP_EMPTY"
output="$("$SCRIPT" "$TMP_EMPTY" 100 2>&1)"
status=$?
[[ $status -eq 0 ]] || fail "empty log should exit 0 at threshold 100"
grep -q 'INFO count: 0' <<< "$output" || fail "empty INFO count"
grep -q 'WARN count: 0' <<< "$output" || fail "empty WARN count"
grep -q 'ERROR count: 0' <<< "$output" || fail "empty ERROR count"
pass "empty log produces zero counts"

output="$("$SCRIPT" "$SCRIPT_DIR/does-not-exist.log" 100 2>&1)"
status=$?
[[ $status -eq 3 ]] || fail "missing log should exit 3 (got $status)"
grep -q 'missing or unreadable' <<< "$output" || fail "missing-log message"
pass "missing log handled with exit status 3"

output="$("$SCRIPT" "$SCRIPT_DIR/sample.log" abc 2>&1)"
status=$?
[[ $status -eq 2 ]] || fail "malformed threshold should exit 2 (got $status)"
pass "malformed threshold rejected with exit status 2"

output="$("$SCRIPT" "$SCRIPT_DIR/sample.log" 101 2>&1)"
status=$?
[[ $status -eq 2 ]] || fail "threshold 101 should exit 2 (got $status)"
pass "out-of-range threshold rejected with exit status 2"

disk_used="$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')"
if [[ "$disk_used" =~ ^[0-9]+$ ]]; then
    output="$("$SCRIPT" "$SCRIPT_DIR/sample.log" "$disk_used" 2>&1)"
    status=$?
    [[ $status -eq 0 ]] || fail "threshold equality should exit 0 (got $status)"
    pass "threshold equality (${disk_used}%) accepted"

    if (( disk_used > 0 )); then
        lower=$((disk_used - 1))
        output="$("$SCRIPT" "$SCRIPT_DIR/sample.log" "$lower" 2>&1)"
        status=$?
        [[ $status -eq 1 ]] || fail "lower threshold should exit 1 (got $status)"
        pass "below-current threshold (${lower}%) warns with exit status 1"
    else
        printf '[SKIP] below-current threshold test: disk usage is 0%%; no lower valid threshold exists.\n'
    fi
else
    printf '[SKIP] threshold tests: unable to parse disk usage from df.\n'
fi

printf '\nTest suite finished. Reports created by tests are in reports/.\n'
