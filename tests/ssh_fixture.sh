# =============================================================================
# tests/ssh_fixture.sh — minted Host fixture and fake ssh for client verbs
# =============================================================================
# Source from test_ssh.sh, test_download.sh, and test_upload.sh.
# Host names are minted per run. Fake OpenSSH client via SSHD_CLI_SSH.
# =============================================================================

_ssh_dl_mint() {
    H_SSH=$(t_rand_host)
    H_DL=$(t_rand_host)
    H_TILDE=$(t_rand_host)
    IP_SSH=$(t_rand_ip)
    IP_DL=$(t_rand_ip)
    IP_TILDE=$(t_rand_ip)
}

_ssh_dl_fixture() {
    mkdir -p "${CI_HOME}/.ssh"
    cat > "${CI_HOME}/.ssh/config" <<EOF
Host ${H_SSH}
    HostName ${IP_SSH}
    User u1

Host ${H_DL}
    HostName ${IP_DL}

Host ${H_TILDE}
    HostName ${IP_TILDE}

Host *
    StrictHostKeyChecking accept-new
EOF
    chmod 700 "${CI_HOME}/.ssh"
    chmod 600 "${CI_HOME}/.ssh/config"
}

_ssh_dl_fake() {
    mkdir -p "${CI_HOME}/bin"
    _fake_ssh="${CI_HOME}/bin/ssh"
    cat > "${_fake_ssh}" <<'FAKESSH'
#!/bin/sh
log="${SSHD_CLI_SSH_LOG:-}"
if [ -n "${log}" ]; then
    printf '%s\n' "$*" >> "${log}"
fi
_in="${SSHD_CLI_SSH_STDIN:-}"
if [ -n "${_in}" ]; then
    cat > "${_in}"
else
    cat >/dev/null
fi
fix="${SSHD_CLI_TAR_FIXTURE:-}"
base="${SSHD_CLI_TAR_BASE:-}"
if [ -n "${fix}" ] && [ -d "${fix}" ]; then
    if [ -z "${base}" ]; then
        base=$(basename "${fix}")
    fi
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/fake-ssh-tar.XXXXXX") || exit 1
    mkdir -p "${tmp}/${base}"
    (cd "${fix}" && tar cf - .) | (cd "${tmp}/${base}" && tar xf -)
    tar czf - -C "${tmp}" "${base}"
    rm -rf "${tmp}"
    exit 0
fi
exit 0
FAKESSH
    chmod 0755 "${_fake_ssh}"
}
