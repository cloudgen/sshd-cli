# =============================================================================
# tests/test_uname.sh — util_uname and test-purpose switches
# =============================================================================
# Primary REQs: requirement-shell-script-coding
# TP family: TP-UNAME-*
# =============================================================================

# shellcheck source=helpers.sh
. "${TESTS_ROOT}/helpers.sh"

run_test_uname() {
    t_header "uname wrapper and test-purpose switches (TP-UNAME)"

    require_cmd sh
    require_cmd awk

    # TP-UNAME-01: no $(uname or backtick uname outside the wrapper.
    # The remote probe builds the command without those adjacent characters.
    _uu_bad=$(awk '
        {
            line = $0
            sub(/#.*/, "", line)
            if (line ~ /\$\(uname/) print NR ":" $0
            if (line ~ /`uname/) print NR ":" $0
        }
    ' "${SCRIPT}" || true)
    if [ -z "${_uu_bad}" ]; then
        t_pass "TP-UNAME-01 no raw uname substitution in the ship unit"
    else
        t_fail "TP-UNAME-01 raw uname substitution: ${_uu_bad}"
    fi
    if grep -q '^util_uname()' "${SCRIPT}" && grep -q 'command -v uname' "${SCRIPT}"; then
        t_pass "TP-UNAME-01 util_uname and command -v uname are present"
    else
        t_fail "TP-UNAME-01 missing util_uname or command -v uname"
    fi

    ci_isolated_env
    HOME="${CI_HOME}" USER_BIN="${CI_USER_BIN}" sh "${SCRIPT}" install >/dev/null 2>&1
    _out=$(HOME="${CI_HOME}" USER_BIN="${CI_USER_BIN}" sh "${SCRIPT}" --uname-s Linux 2>&1)
    _ec=$?
    assert_eq "TP-UNAME-01 overlay without a verb exit 0" 0 "${_ec}"
    assert_contains "TP-UNAME-01 overlay without a verb is empty argv" "${_out}" "already installed"
    assert_not_contains "TP-UNAME-01 overlay is not a command" "${_out}" "Unknown command"
    _plant=$(find "${CI_HOME}" -name uname -type f 2>/dev/null || true)
    if [ -n "${_plant}" ]; then
        t_fail "TP-UNAME-01 planted a regular file named uname"
    else
        t_pass "TP-UNAME-01 did not plant a regular file named uname"
    fi
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" help 2>/dev/null)
    assert_contains "TP-UNAME-01 help lists --uname-s" "${_out}" "--uname-s"
    assert_contains "TP-UNAME-01 help lists --uname-a" "${_out}" "--uname-a"
    assert_contains "TP-UNAME-01 help lists --rc-root" "${_out}" "--rc-root"
    ci_cleanup_env

    # TP-UNAME-02: the switch may follow the verb. It is not an unknown command.
    ci_isolated_env
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" version --uname-s Linux 2>&1)
    _ec=$?
    assert_eq "TP-UNAME-02 switch after verb exit 0" 0 "${_ec}"
    assert_contains "TP-UNAME-02 version still prints" "${_out}" "${PRODUCT_VERSION}"
    assert_not_contains "TP-UNAME-02 switch after verb is not a command" "${_out}" "Unknown command"
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" --uname-s Foo --uname-s Linux version 2>&1)
    assert_contains "TP-UNAME-02 last overlay still runs version" "${_out}" "${PRODUCT_VERSION}"
    ci_cleanup_env

    # TP-UNAME-03: --uname-a is accepted before a verb and is not a command token.
    ci_isolated_env
    _host_m=$(uname -m 2>/dev/null || echo x86_64)
    _android_a="Linux localhost 0.0 ${_host_m} Android"
    _out=$(HOME="${CI_HOME}" sh "${SCRIPT}" --uname-a "${_android_a}" version 2>&1)
    _ec=$?
    assert_eq "TP-UNAME-03 --uname-a before verb exit 0" 0 "${_ec}"
    assert_contains "TP-UNAME-03 version prints" "${_out}" "${PRODUCT_VERSION}"
    assert_not_contains "TP-UNAME-03 Android line is not a command" "${_out}" "Unknown command"
    ci_cleanup_env

    # TP-UNAME-04: missing, empty, and dash-leading operands die with Next:.
    ci_isolated_env
    _err=$(HOME="${CI_HOME}" sh "${SCRIPT}" --uname-s 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-UNAME-04 missing --uname-s exit 1" 1 "${_ec}"
    assert_contains "TP-UNAME-04 missing --uname-s names the switch" "${_err}" "--uname-s"
    assert_contains "TP-UNAME-04 missing --uname-s Next" "${_err}" "Next:"
    _err=$(HOME="${CI_HOME}" sh "${SCRIPT}" --uname-a "" 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-UNAME-04 empty --uname-a exit 1" 1 "${_ec}"
    assert_contains "TP-UNAME-04 empty --uname-a names the switch" "${_err}" "--uname-a"
    assert_contains "TP-UNAME-04 empty --uname-a Next" "${_err}" "Next:"
    _err=$(HOME="${CI_HOME}" sh "${SCRIPT}" version --uname-s -nope 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-UNAME-04 dash-leading --uname-s exit 1" 1 "${_ec}"
    assert_contains "TP-UNAME-04 dash-leading names the switch" "${_err}" "--uname-s"
    assert_contains "TP-UNAME-04 dash-leading Next" "${_err}" "Next:"
    _err=$(HOME="${CI_HOME}" sh "${SCRIPT}" --json --uname-a 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-UNAME-04 missing --uname-a under --json exit 1" 1 "${_ec}"
    assert_contains "TP-UNAME-04 json die names the switch" "${_err}" "--uname-a"
    assert_contains "TP-UNAME-04 json die Next" "${_err}" "Next:"
    assert_contains "TP-UNAME-04 json die is out_error" "${_err}" '"type":"out_error"'
    _err=$(HOME="${CI_HOME}" sh "${SCRIPT}" --rc-root 2>&1 >/dev/null)
    _ec=$?
    assert_eq "TP-UNAME-04 missing --rc-root exit 1" 1 "${_ec}"
    assert_contains "TP-UNAME-04 missing --rc-root names the switch" "${_err}" "--rc-root"
    assert_contains "TP-UNAME-04 missing --rc-root Next" "${_err}" "Next:"
    ci_cleanup_env
    unset _uu_bad _out _ec _err _plant _host_m _android_a
}
