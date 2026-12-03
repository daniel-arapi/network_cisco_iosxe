# NTP design decisions

Each entry gives the decision, the reason and the source. The knowledge-base notes explain the longer reasoning.

## Decided

| # | Decision | Reason |
| --- | --- | --- |
| D1 | `ntp_servers` is authoritative. The role adds missing servers and removes servers that are not listed. | Jira criterion 3. Decided by the project owner on 2026-11-05. It replaces the earlier rule that forbade removal. |
| D2 | The role removes servers with targeted `no ntp server` lines through `cisco.ios.ios_config`. | `ios_ntp_global` has no state that removes only some servers. `replaced` and `overridden` also delete peers, access groups and keys. |
| D3 | The role adds and corrects settings with `ios_ntp_global` in state `merged`, built only from what the comparison found different. | `merged` never removes anything. Sending only the difference keeps the module idempotent. |
| D4 | Configuration compliance and clock synchronization are separate results. | A correct configuration can need time to synchronize. Sync problems are warnings. They never fail the host or undo configuration. |
| D5 | The key is read with one targeted `show running-config` line, never through the resource module. | `ios_ntp_global` masks the key in gathered state. The gather tasks use `no_log` and keep only `absent`, `match` or `differs`. |
| D6 | Read tasks retry twice, 10 seconds apart. Configuration tasks are never retried. | A repeated mutation with an unknown result is unsafe. This covers criterion 11 for reads only. |
| D7 | A failed re-gather after a change gives `outcome: unverified`. A mismatch after a change fails the host. | The role does not claim convergence it could not confirm. |
| D8 | `blocked` covers: source interface missing or without IPv4, key ID in use by peers with different content, and a listed server in a VRF. | The request is valid but a known device state prevents safe change. |
| D9 | Only `md5` is allowed. | Only `md5` is tested. SHA2 stays out until it is tested on the lab image. |
| D10 | Check mode predicts the change. `verification` is `not_attempted` and no outcome is set. | Predicted configuration is not verified convergence. |

## Decided on 2026-11-09

| # | Decision | Reason |
| --- | --- | --- |
| D11 | Insufficient privilege fails the host (`failed`, never `unreachable`). The device was reached, so the cause is permission, not transport. The role shows the device message and does not assume a missing enable password. The check runs before any change. The rule applies to every role that deploys configuration. A shared pre-flight check is tracked in Linear NETAUTO-216. | Keeps triage clear: `unreachable` means the network, `failed` means permission or content. |
| D12 | An unreachable switch reports `unreachable` only when Ansible reports it. The pinned collection reports a connection failure as `failed`, and the role does not parse messages to change that. | A message-parsing workaround would break with the next version. Revisit with NETAUTO-136. |
| D13 | Operational state (clock synchronization, stratum) is a warning in this role. The role owns configuration deployment. Validating operational state is a separate future feature (NETAUTO-215). | Synchronization lags a correct configuration, and the lab stratum is 5. |

## Open

| # | Question | Effect |
| --- | --- | --- |
| O3 | Criterion 9 asks for a consolidated log file. The role relies on the Ansible recap and `capability_result`. | A log writer would be new work. |
| O4 | Is stratum 3 a strict limit? The role uses `ntp_max_stratum: 3`. In the lab the server is stratum 4 and a switch is stratum 5, so the limit cannot pass there. | Set `ntp_max_stratum: 5` for the lab only. |
| O8 | `sync.yml` reports "show ntp command failed" when the poll runs out of retries before the clock synchronizes. The command worked. | Fix: keep the last reading and report it as unsynchronized. |
| O5 | How does key presence differ from key equality when IOS-XE transforms stored keys? The role compares the stored type 7 string to `ntp_auth_key`. | A different key form would break idempotency. |
| O6 | SHA2 and other algorithms: the lab switch stores them, but only `md5` passed a sync test. The key ID range is confirmed. | Needs a sync test per algorithm. |
| O7 | Should synchronization verification wait for convergence in check mode? The role skips it. | Check mode never reports sync. |
