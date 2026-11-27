# Filled run: connection host list — sshd-cli 1.37.0

**Date:** 2026-11-27  
**Checklist:** `docs/checklists/2026-11-27-implementation-hosts-list.md` (**CL-IMPLEMENTATION-CIAO**)  
**Product:** sshd-cli (`src/sshd-cli` and `./sshd-cli`, same bytes)  
**Change type:** connection host list, local uname wrapper, smaller test scripts  
**Related law:** `requirement-domain-sshd` **1.30.0** · `requirement-domain-upplace` **1.2.1** · `requirement-shell-cli-interface` **1.14.20** · `requirement-shell-cli-storage` **1.3.5** · `requirement-shell-cli-language` **1.7.6** · `requirement-shell-script-coding` **1.1.6** · `requirement-shell-interactive-vs-noninteractive` **1.2.8** · menu law stays **1.19.0**  
**Proof:** **TP-HOST-01** .. **TP-HOST-09** (`tests/test_hosts.sh`) · **TP-UNAME-01** .. **TP-UNAME-04** (`tests/test_uname.sh`) · **TP-SSH-01** .. **TP-SSH-10** (`tests/test_ssh.sh`) · **TP-DL-01** .. **TP-DL-17** (`tests/test_download.sh`) · **TP-UL-01** .. **TP-UL-18** (`tests/test_upload.sh`)  
**Suite:** PASS=1374 FAIL=0 SKIP=0 (`./tests/run.sh`, 2026-11-27, product 1.37.0).

## Verdict

- [x] **Pass** — a terminal `ssh`, `download`, `upload`, or `upplace` with no host shows one numbered list. Host aliases stay in file order, then HostName domains, then `/etc/hosts` (on Termux, `$PREFIX/etc/hosts`), then hosts already used. The list is not sorted. An IPv4 address is accepted and stored, and it is not a row. Row 0 asks for a host. Argv `N` stays the dns index. The dns picker still says `0. Exit`. Local `uname` goes through `util_uname`
- [ ] **Revise**
- [ ] **Block**

Reviewer / role: Implement + Review (this change)  
Date: 2026-11-27

## Checklist

- [x] Display order is aliases, then HostName domains, then the hosts file (at most 64 new domain rows from that file), then `remote-hosts`
- [x] The same host appears once. Loopback is not stored. A `user@host` history line is dropped, not split
- [x] Missing or unreadable hosts files add no rows and do not fail. A block-list row is not offered
- [x] `--json`, `--quiet`, and a non-terminal run do not prompt. EOF leaves. Empty Enter on the first prompt reprints
- [x] An unknown number warns and reprints. An unknown argv name stays fail-closed and names `dns list`
- [x] `remote-hosts` is mode 0600 under the persistence root. It is not `remote-users`
- [x] `--uname-s`, `--uname-a`, and `--rc-root` are parsed before storage. `rc-test` still uses `--root`. A missing value dies with `Next:`
- [x] The ship unit has no adjacent `$(uname`. A missing Termux prefix file returns before `uname`
- [x] Requirements, the review matrix, the test plan, and the TP ids name the same behavior
- [x] README shows `screenshots/hosts.png` and a fenced transcript of that list. Other versioned boards were recaptured. `screenshots/sudoers.png` was left as-is
- [x] `src/sshd-cli` and `./sshd-cli` are the same bytes, and `sshd-cli.sha256` is the bare hex of that file

## Proof

- **TP-HOST-01** order is alias, alias, HostName, hosts-file name, history; IPv4 is absent; an unknown number warns
- **TP-HOST-02** a history number connects and is stored once
- **TP-HOST-03** row 0 accepts a typed host; the leaf is mode 0600
- **TP-HOST-04** an argv alias is stored; an unknown name names `dns list`; JSON does not start ssh
- **TP-HOST-05** a typed IPv4 is stored and is not a later row; loopback is not stored
- **TP-HOST-06** a hosts-file block list adds no row
- **TP-HOST-07** `--rc-root` with Android reads `usr/etc/hosts`
- **TP-HOST-08** a readable prefix file is the source; a missing prefix file does not call `uname -a` or `-o`
- **TP-HOST-09** the dns picker still says `0. Exit`
- **TP-UNAME-01** .. **TP-UNAME-04** cover the wrapper, switch placement, and the missing-value die
- **TP-SSH-07** still picks the first Host alias as row 1
- Full suite PASS=1374 FAIL=0 SKIP=0

## Scope

| Field | Value |
|-------|--------|
| Script / ship unit | `src/sshd-cli` 1.37.0 |
| Digest | `689fca56a8555073e37887b82d38d48861a155bbfb1fb85172c115b878b38e2c` |
| Related requirements | domain-sshd 1.30.0, domain-upplace 1.2.1, interface 1.14.20, storage 1.3.5, language 1.7.6, script-coding 1.1.6, interactive 1.2.8 |
| Change type | connection host list, `util_uname`, test split |
| Screens | `screenshots/` recaptured from this ship unit, plus `screenshots/hosts.png` |
