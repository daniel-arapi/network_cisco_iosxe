# NTP requirements

This file holds the Jira acceptance criteria and the role input contract. Choices that settle conflicts between them are in [design-decisions.md](design-decisions.md). Scenarios are in [test-matrix.md](test-matrix.md).

## Input contract

All inputs are required. `meta/argument_specs.yml` is the machine-readable contract. Limits are in `defaults/main.yml`.

| Variable | Type | Rule |
| --- | --- | --- |
| `ntp_action` | string | `configure` or `verify`. |
| `ntp_servers` | list of strings | Not empty. IPv4 dotted-quad only. No duplicates. The list is authoritative. |
| `ntp_key_id` | integer | 1 to 4294967295 (confirmed on the lab image, IOS-XE 17.15.1). A string or a boolean is rejected. |
| `ntp_auth_algorithm` | string | `md5` only. |
| `ntp_auth_key` | string | Not empty. No whitespace. IOS-XE storage form (type 7). Never logged. |
| `ntp_source_interface` | string | Interface name such as `Vlan900`. The interface must exist and have an IPv4 address. |

Device address and login values are inventory variables. They are not role inputs.

## Acceptance criteria from Jira

| # | Criterion | Requirement |
| --- | --- | --- |
| 1 | Configure authenticated servers | Each listed server is configured with the key. `changed=1`. The running configuration holds the server lines. |
| 2 | Configuration matches | `changed=0`. The log says `NTP already aligned - no changes required`. |
| 3 | Configuration differs | The role removes undesired server entries, adds missing ones and reports `changed=1`. |
| 4 | Missing servers variable | Validation fails before device contact with `ntp_servers variable is required`. |
| 5 | Invalid server address | Validation fails with `Invalid NTP server address: ...`. |
| 6 | Insufficient privileges | The host fails. No partial configuration remains. **Decision 2026-11-09:** the role shows the device message and does not assume a missing enable password. The rule applies to every role that deploys configuration. |
| 7 | Unreachable switch | The error is logged and other hosts continue. The status is `unreachable` when Ansible reports it. With the pinned `ansible.netcommon` 3.1.3 the status is `failed` (see D11). |
| 8 | Check mode | No change is applied. The role reports what it would do. |
| 9 | Consolidated logging | A log file lists timestamps, host status, warnings and errors for all hosts. |
| 10 | Verify synchronization | `show ntp status` shows `synchronized` and stratum 3 or lower. **Decision 2026-11-09:** this role logs a warning that starts with `NTP sync verification failed`. It does not fail the host. Validating operational state becomes a separate feature (Linear NETAUTO-215). |
| 11 | Transient network glitch | A failed task is retried up to 2 more times. The host fails if the retries fail. |
| 12 | Idempotency | A repeated run with the same variables reports `changed=0`. |

## Result contract

- The role builds `capability_result`. The playbook passes it to `result_contract`.
- Outcomes used: `compliant`, `noncompliant`, `provisioned`, `remediated`, `blocked`, `unverified`.
- `verify` that finds drift is `status: ok`, `outcome: noncompliant`. It is not a failure.
- No NTP-specific result fields exist. Any new shared field needs a proposal first.
