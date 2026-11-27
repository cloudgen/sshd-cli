# =============================================================================
# tests/test_ssh.sh — ssh Host pick
# =============================================================================
# Primary REQs: requirement-domain-sshd, requirement-shell-cli-interface,
# requirement-shell-interactive-vs-noninteractive
# Host names are minted per run (synthetic-test-fixture).
# Fake OpenSSH client via SSHD_CLI_SSH (no real SSH session).
# =============================================================================

# shellcheck source=helpers.sh
. "${TESTS_ROOT}/helpers.sh"
# shellcheck source=ssh_fixture.sh
. "${TESTS_ROOT}/ssh_fixture.sh"

run_test_ssh() {
    t_header "ssh Host pick (TP-SSH)"

    require_cmd sh
    require_cmd tar
    require_cmd awk

    ci_isolated_env
    _ssh_dl_mint
    _ssh_dl_fixture
    _ssh_dl_fake
    _ssh_log="${CI_HOME}/ssh.log"
    : > "${_ssh_log}"

    # TP-SSH-01 help lists ssh
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" help 2>&1)
    assert_contains "TP-SSH-01 help lists ssh" "$_out" "ssh ["
    assert_contains "TP-SSH-01 help lists download" "$_out" "download ["

    # TP-SSH-02 non-interactive ssh by name uses Host alias
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh "${H_SSH}" 2>&1)
    _ec=$?
    assert_eq "TP-SSH-02 ssh by name exit 0" 0 "$_ec"
    _log=$(cat "${_ssh_log}")
    assert_contains "TP-SSH-02 log has alias" "$_log" "${H_SSH}"
    assert_not_contains "TP-SSH-02 log has no HostName" "$_log" "${IP_SSH}"
    assert_not_contains "TP-SSH-02 no legacy HostKeyAlgorithms" "$_log" "HostKeyAlgorithms"

    # TP-SSH-03 ssh by number
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh 1 2>&1)
    _ec=$?
    assert_eq "TP-SSH-03 ssh by number exit 0" 0 "$_ec"
    _log=$(cat "${_ssh_log}")
    assert_contains "TP-SSH-03 log first host" "$_log" "${H_SSH}"

    # TP-SSH-04 missing operand fail-closed
    _err=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" sh "${SCRIPT}" ssh 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-SSH-04 missing n exit 1" 1 "$_ec"
    assert_contains "TP-SSH-04 Next dns list" "$_err" "dns list"

    # TP-SSH-05 unknown host fail-closed
    _err=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" sh "${SCRIPT}" ssh no-such-host 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-SSH-05 unknown host exit 1" 1 "$_ec"
    assert_contains "TP-SSH-05 Next dns list" "$_err" "dns list"

    # TP-SSH-06 JSON does not start a session
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" --json ssh "${H_SSH}" 2>/dev/null)
    _ec=$?
    assert_eq "TP-SSH-06 json ssh exit 0" 0 "$_ec"
    assert_contains "TP-SSH-06 json type" "$_out" '"type":"ssh"'
    assert_contains "TP-SSH-06 json dns" "$_out" "\"dns\":\"${H_SSH}\""
    _log=$(cat "${_ssh_log}")
    assert_eq "TP-SSH-06 json did not invoke ssh" "" "${_log}"

    # TP-SSH-07 TTY pick 1
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" INTERACTIVE=1 SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<'EOF'
1
EOF
)
    _ec=$?
    assert_eq "TP-SSH-07 tty pick exit 0" 0 "$_ec"
    _log=$(cat "${_ssh_log}")
    assert_contains "TP-SSH-07 tty picked first alias" "$_log" "${H_SSH}"
    assert_contains "TP-SSH-07 tty default user -l" "$_log" "-l u1"

    # TP-SSH-08 TTY user override
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" INTERACTIVE=1 SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<'EOF'
1
otheruser
EOF
)
    _ec=$?
    assert_eq "TP-SSH-08 tty user override exit 0" 0 "$_ec"
    _log=$(cat "${_ssh_log}")
    assert_contains "TP-SSH-08 log -l otheruser" "$_log" "-l otheruser"
    assert_contains "TP-SSH-08 log alias" "$_log" "${H_SSH}"

    # TP-SSH-10 commented algorithm lines → -o HostKeyAlgorithms=+ssh-rsa
    _out=$(HOME="${CI_HOME}" TERMUX_VERSION=1 sh "${SCRIPT}" dns set "${H_SSH}" old-openssh yes 2>&1)
    _ec=$?
    assert_eq "TP-SSH-10 termux comment write exit 0" 0 "$_ec"
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh "${H_SSH}" 2>&1)
    _ec=$?
    assert_eq "TP-SSH-10 ssh with comment exit 0" 0 "$_ec"
    _log=$(cat "${_ssh_log}")
    assert_contains "TP-SSH-10 passes HostKeyAlgorithms=+ssh-rsa" "${_log}" "HostKeyAlgorithms=+ssh-rsa"
    assert_contains "TP-SSH-10 still uses alias" "${_log}" "${H_SSH}"
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" --json ssh "${H_SSH}" 2>/dev/null)
    assert_contains "TP-SSH-10 json command has -o" "${_out}" "HostKeyAlgorithms=+ssh-rsa"

    # TP-SSH-09 TTY menu numbers ssh / download
    _out=$(printf '%s\n' '1' '0' '9' | HOME="${CI_HOME}" USER_BIN="${CI_USER_BIN}" GLOBAL_BIN="${CI_GLOBAL_BIN}" TTY=1 TERMUX_VERSION=1 \
        sh "${SCRIPT}" 2>&1)
    assert_contains "TP-SSH-09 Termux menu ssh row 12" "$_out" "12."
    assert_contains "TP-SSH-09 Termux menu download row 13" "$_out" "13."
    assert_contains "TP-SSH-09 Termux menu user prompt not on main" "$_out" "Choose a number"

    ci_cleanup_env
}
