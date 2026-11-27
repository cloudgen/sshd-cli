#!/bin/sh
# =============================================================================
# tests/run.sh — CI entrypoint for sshd-cli
# =============================================================================
#
# GENERAL PURPOSE:
# Run the product test suite offline-friendly, isolated HOME, no public network.
#
# Usage:
#   ./tests/run.sh
#   ./tests/run.sh ssh
#   sh tests/run.sh hosts
#
# Subject names: all, cli, lifecycle, dns, fix-config, config-backup,
# ssh, download, upload, os-transfer, upplace, hosts, uname.
#
# Exit 0 when all assertions pass; non-zero when any fail.
# =============================================================================

set -u

TESTS_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "${TESTS_ROOT}/.." && pwd)
export TESTS_ROOT REPO_ROOT
SCRIPT="${REPO_ROOT}/src/sshd-cli"
export SCRIPT
APP_NAME="sshd-cli"
export APP_NAME

# shellcheck source=helpers.sh
. "${TESTS_ROOT}/helpers.sh"
# shellcheck source=test_cli.sh
. "${TESTS_ROOT}/test_cli.sh"
# shellcheck source=test_local_lifecycle.sh
. "${TESTS_ROOT}/test_local_lifecycle.sh"
# shellcheck source=test_dns.sh
. "${TESTS_ROOT}/test_dns.sh"
# shellcheck source=test_fix_config.sh
. "${TESTS_ROOT}/test_fix_config.sh"
# shellcheck source=test_config_backup.sh
. "${TESTS_ROOT}/test_config_backup.sh"
# shellcheck source=test_ssh.sh
. "${TESTS_ROOT}/test_ssh.sh"
# shellcheck source=test_download.sh
. "${TESTS_ROOT}/test_download.sh"
# shellcheck source=test_upload.sh
. "${TESTS_ROOT}/test_upload.sh"
# shellcheck source=test_os_transfer.sh
. "${TESTS_ROOT}/test_os_transfer.sh"
# shellcheck source=test_upplace.sh
. "${TESTS_ROOT}/test_upplace.sh"
# shellcheck source=test_hosts.sh
. "${TESTS_ROOT}/test_hosts.sh"
# shellcheck source=test_uname.sh
. "${TESTS_ROOT}/test_uname.sh"

PASS=0
FAIL=0
SKIP=0

_cleanup() {
    ci_cleanup_env 2>/dev/null || true
}
trap _cleanup EXIT INT HUP TERM

printf 'sshd-cli CI tests\n'
printf 'script: %s\n' "${SCRIPT}"

if [ ! -f "${SCRIPT}" ]; then
    printf 'ERROR: ship unit missing: %s\n' "${SCRIPT}" >&2
    exit 2
fi
if [ ! -x "${SCRIPT}" ]; then
    chmod +x "${SCRIPT}" 2>/dev/null || true
fi

_subject="${1:-all}"
case "${_subject}" in
    all)
        run_test_cli
        run_test_local_lifecycle
        run_test_dns
        run_test_fix_config
        run_test_config_backup
        run_test_ssh
        run_test_download
        run_test_upload
        run_test_os_transfer
        run_test_upplace
        run_test_hosts
        run_test_uname
        ;;
    cli) run_test_cli ;;
    lifecycle) run_test_local_lifecycle ;;
    dns) run_test_dns ;;
    fix-config) run_test_fix_config ;;
    config-backup) run_test_config_backup ;;
    ssh) run_test_ssh ;;
    download) run_test_download ;;
    upload) run_test_upload ;;
    os-transfer) run_test_os_transfer ;;
    upplace) run_test_upplace ;;
    hosts) run_test_hosts ;;
    uname) run_test_uname ;;
    *)
        printf 'Unknown subject: %s\n' "${_subject}" >&2
        exit 2
        ;;
esac

printf '\n== summary ==\n'
printf 'PASS=%s FAIL=%s SKIP=%s\n' "${PASS}" "${FAIL}" "${SKIP}"

if [ "${FAIL}" -gt 0 ]; then
    printf 'RESULT: FAILED\n' >&2
    exit 1
fi

printf 'RESULT: OK\n'
exit 0
