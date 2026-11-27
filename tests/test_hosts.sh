# =============================================================================
# tests/test_hosts.sh — numbered host list for connection verbs
# =============================================================================
# Primary REQs: requirement-domain-sshd, requirement-shell-cli-storage,
# requirement-shell-interactive-vs-noninteractive, requirement-shell-script-coding
# TP family: TP-HOST-*
# Host names are minted per run. The list is not sorted: ssh-config Host
# tokens stay in file order, then hosts-file domains, then remote-hosts.
# =============================================================================

# shellcheck source=helpers.sh
. "${TESTS_ROOT}/helpers.sh"

_host_fake_ssh() {
    mkdir -p "${CI_HOME}/bin"
    _fake_ssh="${CI_HOME}/bin/ssh"
    cat > "${_fake_ssh}" <<'FAKESSH'
#!/bin/sh
log="${SSHD_CLI_SSH_LOG:-}"
if [ -n "${log}" ]; then
    printf '%s\n' "$*" >> "${log}"
fi
cat >/dev/null
exit 0
FAKESSH
    chmod 0755 "${_fake_ssh}"
    _ssh_log="${CI_HOME}/ssh.log"
    : > "${_ssh_log}"
}

run_test_hosts() {
    t_header "numbered hosts list (TP-HOST)"

    require_cmd sh
    require_cmd awk

    ci_isolated_env
    _host_fake_ssh
    H_CFG=$(t_rand_host)
    H_DESK=$(t_rand_host)
    H_SHORT=$(t_rand_host)
    H_HIST=$(t_rand_host)
    H_OUT=$(t_rand_host)
    H_HN=$(t_rand_host)
    IP_BOX=$(t_rand_ip)
    IP_V4=$(t_rand_ip)
    mkdir -p "${CI_HOME}/.ssh" "${CI_HOME}/.local/sshd-cli"
    _hosts_fix="${CI_HOME}/hosts-fixture"
    cat > "${_hosts_fix}" <<EOF
127.0.0.1 localhost
::1 localhost ip6-localhost
${IP_BOX} ${H_CFG} ${H_SHORT}
${IP_BOX} ${H_CFG}
EOF
    cat > "${CI_HOME}/.ssh/config" <<EOF
Host *
    User nope

Host ${H_CFG}
    HostName ${IP_BOX}

Host ${H_DESK} extra*
    HostName ${H_HN}
EOF
    chmod 700 "${CI_HOME}/.ssh"
    chmod 600 "${CI_HOME}/.ssh/config"
    _hist="${CI_HOME}/.local/sshd-cli/remote-hosts"
    printf '%s\n' "${H_CFG}" "${H_HIST}" "${H_HIST}" "ops@notahost" > "${_hist}"
    chmod 0600 "${_hist}"

    # TP-HOST-01 order: config aliases, HostName, hosts-file name, history.
    # IPv4, localhost, Host *, and user@host are not rows.
    # The unknown-choice warning is on stderr.
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh 2>&1 <<'EOF'
99
EOF
)
    assert_contains "TP-HOST-01 row 1 is first Host" "${_out}" "1. ${H_CFG}"
    assert_contains "TP-HOST-01 row 2 is second Host" "${_out}" "2. ${H_DESK}"
    assert_contains "TP-HOST-01 row 3 is HostName" "${_out}" "3. ${H_HN}"
    assert_contains "TP-HOST-01 row 4 is hosts-file name" "${_out}" "4. ${H_SHORT}"
    assert_contains "TP-HOST-01 row 5 is history" "${_out}" "5. ${H_HIST}"
    assert_contains "TP-HOST-01 row 0 enters a host" "${_out}" "0. Enter a host"
    assert_contains "TP-HOST-01 choose prompt" "${_out}" "Choose a number, or type a host:"
    assert_not_contains "TP-HOST-01 omits IPv4" "${_out}" "${IP_BOX}"
    assert_not_contains "TP-HOST-01 omits localhost" "${_out}" "localhost"
    assert_not_contains "TP-HOST-01 omits wildcard user" "${_out}" "nope"
    assert_not_contains "TP-HOST-01 omits user half" "${_out}" "ops"
    assert_not_contains "TP-HOST-01 omits extra wildcard token" "${_out}" "extra*"
    assert_contains "TP-HOST-01 unknown number warns" "${_out}" "Unknown host choice '99'"

    # TP-HOST-02 number pick uses that row and stores it once.
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<EOF
5

EOF
)
    _ec=$?
    assert_eq "TP-HOST-02 number pick exit 0" 0 "${_ec}"
    assert_contains "TP-HOST-02 log is history host" "$(cat "${_ssh_log}")" "${H_HIST}"
    _once=$(grep -c -x "${H_HIST}" "${_hist}" || true)
    assert_eq "TP-HOST-02 history host stored once" "1" "${_once}"
    _cfg_n=$(grep -c -x "${H_CFG}" "${_hist}" || true)
    assert_eq "TP-HOST-02 config host still once" "1" "${_cfg_n}"

    # TP-HOST-03 row 0 and a typed host outside the list are stored once.
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<EOF
0
${H_OUT}

EOF
)
    _ec=$?
    assert_eq "TP-HOST-03 outside host exit 0" 0 "${_ec}"
    assert_contains "TP-HOST-03 outside prompt" "${_out}" "Remote host (IPv4 or domain):"
    assert_contains "TP-HOST-03 log is typed host" "$(cat "${_ssh_log}")" "${H_OUT}"
    _outn=$(grep -c -x "${H_OUT}" "${_hist}" || true)
    assert_eq "TP-HOST-03 typed host stored once" "1" "${_outn}"
    : > "${_ssh_log}"
    HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh >/dev/null <<EOF
${H_OUT}

EOF
    _outn=$(grep -c -x "${H_OUT}" "${_hist}" || true)
    assert_eq "TP-HOST-03 typed host still once" "1" "${_outn}"
    _smode=$(stat -c '%a' "${_hist}" 2>/dev/null || stat -f '%OLp' "${_hist}" 2>/dev/null || echo "")
    assert_eq "TP-HOST-03 remote-hosts mode 0600" "600" "${_smode}"
    case "${_hist}" in
        */.local/sshd-cli/remote-hosts) t_pass "TP-HOST-03 leaf is remote-hosts" ;;
        *) t_fail "TP-HOST-03 leaf is remote-hosts (${_hist})" ;;
    esac

    # TP-HOST-04 argv ssh stores the alias once. An unknown argv name still dies.
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh "${H_DESK}" 2>&1)
    _ec=$?
    assert_eq "TP-HOST-04 argv alias exit 0" 0 "${_ec}"
    assert_contains "TP-HOST-04 argv log" "$(cat "${_ssh_log}")" "${H_DESK}"
    _desk_n=$(grep -c -x "${H_DESK}" "${_hist}" || true)
    assert_eq "TP-HOST-04 argv host stored once" "1" "${_desk_n}"
    HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" \
        SSHD_CLI_SSH="${_fake_ssh}" \
        sh "${SCRIPT}" ssh "${H_DESK}" >/dev/null 2>&1
    _desk_n=$(grep -c -x "${H_DESK}" "${_hist}" || true)
    assert_eq "TP-HOST-04 argv host still once" "1" "${_desk_n}"
    _err=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" \
        sh "${SCRIPT}" ssh "no-such-host" 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-HOST-04 unknown argv exit 1" 1 "${_ec}"
    assert_contains "TP-HOST-04 unknown argv Next" "${_err}" "dns list"
    # JSON accepts the host and remembers it. It does not start ssh.
    grep -v -x "${H_CFG}" "${_hist}" > "${_hist}.tmp"
    mv "${_hist}.tmp" "${_hist}"
    chmod 0600 "${_hist}"
    : > "${_ssh_log}"
    _j=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" --json ssh "${H_CFG}" 2>/dev/null)
    assert_contains "TP-HOST-04 json type" "${_j}" '"type":"ssh"'
    assert_eq "TP-HOST-04 json did not invoke ssh" "" "$(cat "${_ssh_log}")"
    _cfg_n=$(grep -c -x "${H_CFG}" "${_hist}" || true)
    assert_eq "TP-HOST-04 json remembered the alias" "1" "${_cfg_n}"

    # TP-HOST-05 a typed IPv4 is used and stored, and is not a later row.
    # Loopback is used and is not stored.
    : > "${_ssh_log}"
    HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh >/dev/null <<EOF
${IP_V4}

EOF
    assert_contains "TP-HOST-05 typed IPv4 is the target" "$(cat "${_ssh_log}")" "${IP_V4}"
    _ipn=$(grep -c -x "${IP_V4}" "${_hist}" || true)
    assert_eq "TP-HOST-05 IPv4 stored once" "1" "${_ipn}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<'EOF'
99
EOF
)
    assert_not_contains "TP-HOST-05 IPv4 is not a row" "${_out}" "${IP_V4}"
    : > "${_ssh_log}"
    HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh >/dev/null <<'EOF'
127.0.0.1

EOF
    assert_contains "TP-HOST-05 loopback is the target" "$(cat "${_ssh_log}")" "127.0.0.1"
    if grep -q -x '127.0.0.1' "${_hist}"; then
        t_fail "TP-HOST-05 loopback was stored"
    else
        t_pass "TP-HOST-05 loopback was not stored"
    fi

    # TP-HOST-06 a hosts-file block list does not stall and adds no rows.
    _block="${CI_HOME}/hosts-block"
    {
        printf '%s\n' '127.0.0.1 localhost'
        _bi=0
        while [ "${_bi}" -lt 4000 ]; do
            printf '%s\n' "0.0.0.0 blocked${_bi}.invalid"
            _bi=$((_bi + 1))
        done
        printf '%s\n' "${IP_BOX} ${H_SHORT}"
    } > "${_block}"
    : > "${_ssh_log}"
    _out=$(PTY_TIMEOUT=8 PTY_IN="1
" HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_block}" \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        ci_pty_capture "${SCRIPT}" ssh)
    assert_contains "TP-HOST-06 block list shows the domain" "${_out}" "1. ${H_CFG}"
    assert_not_contains "TP-HOST-06 block list omits blocked name" "${_out}" "blocked0.invalid"
    assert_not_contains "TP-HOST-06 block list omits localhost" "${_out}" "localhost"
    assert_contains "TP-HOST-06 block list offers row 0" "${_out}" "0. Enter a host"
    assert_contains "TP-HOST-06 block list pick" "$(cat "${_ssh_log}")" "${H_CFG}"

    # TP-HOST-07 --rc-root plus Android selects the prefix fixture.
    # A multiuser override and SSHD_CLI_HOSTS_FILE do not hide that.
    _rc="${CI_HOME}/rc-root-termux"
    mkdir -p "${_rc}/usr/etc" "${_rc}/etc" "${_rc}/.ssh"
    printf '%s\n' '127.0.0.1 localhost' > "${_rc}/usr/etc/hosts"
    printf '%s\n' "0.0.0.0 blocked.invalid" > "${_rc}/etc/hosts"
    cat > "${_rc}/.ssh/config" <<EOF
Host ${H_DESK}
    HostName ${H_HN}
    User carol
Host *
    HostName star.invalid
EOF
    : > "${_hist}"
    _host_m=$(uname -m 2>/dev/null || echo x86_64)
    _android_a="Linux localhost 0.0 ${_host_m} Android"
    : > "${_ssh_log}"
    _out=$(HOME="${CI_HOME}" SSHD_CLI_HOSTS_FILE="${_hosts_fix}" \
        SSHD_CLI_HOST_OVERRIDE=multiuser INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" --uname-s Linux --uname-a "${_android_a}" --rc-root "${_rc}" ssh <<'EOF'
2

EOF
)
    _ec=$?
    assert_eq "TP-HOST-07 Termux fixture exit 0" 0 "${_ec}"
    assert_contains "TP-HOST-07 lists ssh Host" "${_out}" "1. ${H_DESK}"
    assert_contains "TP-HOST-07 lists ssh HostName" "${_out}" "2. ${H_HN}"
    assert_not_contains "TP-HOST-07 skips prefix localhost" "${_out}" "localhost"
    assert_not_contains "TP-HOST-07 skips block list" "${_out}" "blocked.invalid"
    assert_not_contains "TP-HOST-07 skips Host star" "${_out}" "star.invalid"
    assert_not_contains "TP-HOST-07 rc-root ignores the other hosts file" "${_out}" "${H_SHORT}"
    assert_contains "TP-HOST-07 number pick is HostName" "$(cat "${_ssh_log}")" "${H_HN}"

    # TP-HOST-08 Termux PREFIX/etc/hosts is the file when it is readable.
    # A missing prefix file does not call uname -a. Android /etc/hosts is not used.
    _pfx="${CI_HOME}/prefix"
    mkdir -p "${_pfx}/etc"
    H_PFX=$(t_rand_host)
    printf '%s\n' "${IP_BOX} ${H_PFX}" > "${_pfx}/etc/hosts"
    _ulog="${CI_HOME}/uname.log"
    _real_uname=$(command -v uname)
    # Record uname only when this product is the caller. A guarded rm on
    # PATH calls uname -a while deleting the hosts-file temp, and that
    # call is not the prefix detector.
    cat > "${CI_HOME}/bin/uname" <<EOF
#!/bin/sh
_uu_parent=""
if [ -r "/proc/\${PPID}/cmdline" ]; then
    _uu_parent=\$(tr '\\0' '\\n' < "/proc/\${PPID}/cmdline" | sed -n '2p')
fi
case "\${_uu_parent}" in
    */sshd-cli|sshd-cli)
        printf '%s\\n' "\$*" >> "${_ulog}"
        ;;
    "")
        printf '%s\\n' "\$*" >> "${_ulog}"
        ;;
esac
unset _uu_parent
exec ${_real_uname} "\$@"
EOF
    chmod 0755 "${CI_HOME}/bin/uname"
    : > "${_ulog}"
    : > "${_ssh_log}"
    _out=$(env -u SSHD_CLI_HOSTS_FILE HOME="${CI_HOME}" PREFIX="${_pfx}" TERMUX_VERSION=1 \
        PATH="${CI_HOME}/bin:${PATH}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<'EOF'
99
EOF
)
    assert_contains "TP-HOST-08 prefix hosts name is a row" "${_out}" "${H_PFX}"
    if grep -q -- '-a' "${_ulog}" || grep -q -- '-o' "${_ulog}"; then
        t_fail "TP-HOST-08 TERMUX_VERSION called uname -a or -o"
    else
        t_pass "TP-HOST-08 TERMUX_VERSION did not call uname -a or -o"
    fi
    : > "${_ulog}"
    _miss="${CI_HOME}/prefix-missing"
    _out=$(env -u SSHD_CLI_HOSTS_FILE HOME="${CI_HOME}" PREFIX="${_miss}" \
        PATH="${CI_HOME}/bin:${PATH}" INTERACTIVE=1 \
        SSHD_CLI_SSH="${_fake_ssh}" SSHD_CLI_SSH_LOG="${_ssh_log}" \
        sh "${SCRIPT}" ssh <<'EOF'
99
EOF
)
    assert_not_contains "TP-HOST-08 missing prefix file is not a source" "${_out}" "${H_PFX}"
    if grep -q -- '-a' "${_ulog}" || grep -q -- '-o' "${_ulog}"; then
        t_fail "TP-HOST-08 missing prefix file called uname -a or -o"
    else
        t_pass "TP-HOST-08 missing prefix file did not call uname -a or -o"
    fi

    # dns editor still says 0. Exit. It does not become the connection list.
    # 111 opens Edit, which is the host picker. 0 leaves that picker.
    _out=$(HOME="${CI_HOME}" INTERACTIVE=1 sh "${SCRIPT}" dns <<'EOF'
111
0
EOF
)
    assert_contains "TP-HOST-09 dns picker still says Exit" "${_out}" "0. Exit"
    assert_not_contains "TP-HOST-09 dns picker is not Enter a host" "${_out}" "0. Enter a host"

    ci_cleanup_env
    unset H_CFG H_DESK H_SHORT H_HIST H_OUT H_HN H_PFX IP_BOX IP_V4
    unset _hosts_fix _hist _block _rc _pfx _miss _ulog _android_a _host_m
    unset _out _ec _err _j _once _cfg_n _outn _smode _desk_n _ipn _bi _fake_ssh _ssh_log
}
