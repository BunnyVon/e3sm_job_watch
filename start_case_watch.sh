#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WATCH_SCRIPT="${SCRIPT_DIR}/watch_case_submit.sh"
PID_FILE="${SCRIPT_DIR}/watch_case_submit.pid"
LAUNCH_LOG="${SCRIPT_DIR}/logs/watch_case_submit.launch.log"

mkdir -p "${SCRIPT_DIR}/logs"

if [[ -f "${PID_FILE}" ]]; then
	old_pid="$(cat "${PID_FILE}" 2>/dev/null || true)"
	if [[ -n "${old_pid}" ]] && kill -0 "${old_pid}" 2>/dev/null; then
		echo "watcher already running with pid ${old_pid}"
		echo "launch log: ${LAUNCH_LOG}"
		exit 0
	fi
fi

nohup "${WATCH_SCRIPT}" >> "${LAUNCH_LOG}" 2>&1 &
new_pid=$!

# Give the process a moment to fail fast (for example: lock contention).
sleep 1
if ! kill -0 "${new_pid}" 2>/dev/null; then
	echo "watcher failed to start; see logs:"
	echo "  ${LAUNCH_LOG}"
	echo "  ${SCRIPT_DIR}/logs/watch_case_submit.log"
	exit 1
fi

echo "${new_pid}" > "${PID_FILE}"
echo "started watcher with pid ${new_pid}"
echo "launch log: ${LAUNCH_LOG}"
