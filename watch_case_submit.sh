#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CASE_DIR="/lcrc/group/e3sm/ac.sfeng1/E3SM_Simulations/2026080415_20TR_BGCv3LNDATM_ne30pg2_f09_oEC60to30v3/case_scripts"
INTERVAL_SECONDS="${INTERVAL_SECONDS:-21600}"
QUEUE_USER="${QUEUE_USER:-${USER}}"
LOG_DIR="${SCRIPT_DIR}/logs"
LOG_FILE="${LOG_DIR}/watch_case_submit.log"
LOCK_FILE="${SCRIPT_DIR}/watch_case_submit.lock"

mkdir -p "${LOG_DIR}"

exec 9>"${LOCK_FILE}"
if ! flock -n 9; then
    echo "$(date -u '+%Y-%m-%dT%H:%M:%SZ') another watcher is already running" >> "${LOG_FILE}"
    exit 1
fi

timestamp() {
    date -u '+%Y-%m-%dT%H:%M:%SZ'
}

log_msg() {
    echo "$(timestamp) $*" | tee -a "${LOG_FILE}"
}

run_sq() {
    bash -lc '
        source ~/.bashrc >/dev/null 2>&1 || true
        shopt -s expand_aliases
        if alias sq >/dev/null 2>&1; then
            sq
        else
            squeue -u "$USER"
        fi
    ' 2>&1
}

queue_has_jobs() {
    if command -v squeue >/dev/null 2>&1; then
        if squeue -h -u "${QUEUE_USER}" | grep -q .; then
            return 0
        fi
        return 1
    fi

    local sq_output
    sq_output="$(run_sq)"
    if echo "${sq_output}" | grep -Evi '^(JOBID| *JOBID|no jobs|$)' | grep -q .; then
        return 0
    fi
    return 1
}

submit_case() {
    log_msg "queue is empty; running ./case.submit in ${CASE_DIR}"
    local submit_rc
    if (
        cd "${CASE_DIR}"
        ./case.submit
    ) >> "${LOG_FILE}" 2>&1; then
        submit_rc=0
    else
        submit_rc=$?
    fi

    if [[ ${submit_rc} -eq 0 ]]; then
        log_msg "case.submit finished successfully"
    else
        log_msg "case.submit failed with exit code ${submit_rc}; watcher will continue"
    fi
}

log_msg "watcher started; queue_user=${QUEUE_USER}; checking every ${INTERVAL_SECONDS} seconds"

while true; do
    sq_output="$(run_sq)"
    log_msg "current queue snapshot:"
    while IFS= read -r line; do
        log_msg "  ${line}"
    done <<< "${sq_output}"

    if queue_has_jobs; then
        log_msg "detected at least one queued or running job for ${QUEUE_USER}; not submitting"
    else
        submit_case
    fi

    log_msg "sleeping for ${INTERVAL_SECONDS} seconds"
    # Use bash builtin timeout wait so child processes do not inherit lock fd.
    read -r -t "${INTERVAL_SECONDS}" _ || true
done
