# NTP test matrix

Scenario list for the `ntp` role. Run commands and procedures are in [docs/testing/ntp.md](../testing/ntp.md). Requirements are in [requirements.md](requirements.md). Fixtures live in `ansible/tests/ntp/`.

A fixture runs with `--extra-vars @<file>` from the `ansible/` directory. The key comes from the git-ignored `vault.yml` as `vault_ntp_auth_key`. A live run needs approval and starts with `--check`.

Status key: a file name means the fixture exists. A blank cell means no fixture yet. `ran 2026-11-06` means the scenario ran on the CML lab and gave the expected result. A fixture with no mark has not run on its own. 24 scenarios plus one extra fixture have run. The rest have not.

## Provisioning

Starts from the stated device state. Expected: changed, verification passed, outcome provisioned unless noted.

| ID | Scenario | Fixture |
| --- | --- | --- |
| P1 | Configure one authenticated server on an unconfigured device | configure_one_server.yml (ran 2026-11-06, both switches) |
| P2 | Configure multiple authenticated servers |  |
| P3 | Configure the requested source interface |  |
| P4 | Enable NTP authentication |  |
| P5 | Configure the required authentication key |  |
| P6 | Configure the trusted key |  |
| P7 | Associate managed servers with the requested key |  |
| P8 | Run configure when all managed state exists (compliant, changed=false) |  |
| P9 | Run configure when only some managed state exists (remediated) |  |

## Remediation

Only the needed changes are made. Expected: changed, verification passed, outcome remediated.

| ID | Scenario | Fixture |
| --- | --- | --- |
| R1 | NTP authentication disabled |  |
| R2 | Authentication key missing |  |
| R3 | Trusted key missing |  |
| R4 | One managed server missing |  |
| R5 | Several servers requested, one missing |  |
| R6 | Server configured without key association |  |
| R7 | Server associated with a wrong key |  |
| R8 | Wrong source interface |  |
| R9 | Algorithm differs from intent |  |
| R10 | Partial configuration needing several corrections |  |

## Servers outside the list and unrelated configuration

Servers outside `ntp_servers` are removed (D1). Other keys, peers and access groups stay unchanged.

| ID | Scenario | Fixture |
| --- | --- | --- |
| U1 | A server outside `ntp_servers` exists: removed, warning reported |  |
| U2 | Additional authentication key exists: unchanged |  |
| U3 | Additional trusted key exists: unchanged |  |
| U4 | Unrelated NTP configuration exists: unchanged |  |
| U5 | Managed state converges while unrelated configuration stays unchanged |  |
| U6 | Key ID conflicts with a key used by peers: outcome blocked, no change |  |

## Input validation

Fails before any device contact. No change. Message names the problem.

| ID | Scenario | Fixture |
| --- | --- | --- |
| IV1 | Missing `ntp_action` | missing_ntp_action.yml (ran 2026-11-06) |
| IV2 | Invalid `ntp_action` | invalid_ntp_action.yml (ran 2026-11-06) |
| IV3 | Missing `ntp_servers` | missing_ntp_servers.yml (ran 2026-11-06) |
| IV4 | `ntp_servers` wrong type | ntp_servers_wrong_type.yml (ran 2026-11-06) |
| IV5 | Empty `ntp_servers` | empty_ntp_servers.yml (ran 2026-11-06) |
| IV6 | Invalid server address | invalid_server_address.yml (ran 2026-11-06) |
| IV7 | Duplicate server | duplicate_server.yml (ran 2026-11-06) |
| IV8 | Missing `ntp_key_id` | missing_key_id.yml (ran 2026-11-06) |
| IV9 | Invalid `ntp_key_id` type | key_id_wrong_type.yml, key_id_boolean.yml, key_id_numeric_string.yml (ran 2026-11-06) |
| IV10 | Key ID below range | key_id_below_range.yml (ran 2026-11-06) |
| IV11 | Key ID above range | key_id_above_range.yml (ran 2026-11-06) |
| IV12 | Missing `ntp_auth_algorithm` | missing_auth_algorithm.yml (ran 2026-11-06) |
| IV13 | Unsupported `ntp_auth_algorithm` | unsupported_auth_algorithm.yml (ran 2026-11-06) |
| IV14 | Missing `ntp_auth_key` | missing_auth_key.yml (ran 2026-11-06) |
| IV15 | Empty `ntp_auth_key` | empty_auth_key.yml (ran 2026-11-06) |
| IV16 | Key violates algorithm rules (whitespace) | auth_key_whitespace.yml (ran 2026-11-06) |
| IV17 | Missing `ntp_source_interface` | missing_source_interface.yml (ran 2026-11-06) |
| IV18 | Invalid or empty source interface | invalid_source_interface.yml, empty_source_interface.yml (ran 2026-11-06) |
| IV19 | Source interface does not exist on the device: blocked |  |
| IV20 | Algorithm unsupported by the device: fails, no change |  |
| IV21 | Conflicting or unsafe existing key: blocked |  |

## Configuration compliance (verify)

Read-only. No change. status ok.

| ID | Scenario | Fixture |
| --- | --- | --- |
| C1 | All managed configuration matches: compliant | verify_compliant.yml (ran 2026-11-06) |
| C2 | Authentication enabled but key missing: noncompliant |  |
| C3 | Key exists but is not trusted: noncompliant |  |
| C4 | Server exists without key association: noncompliant |  |
| C5 | Source interface differs: noncompliant |  |
| C6 | One of several servers absent: noncompliant |  |
| C7 | A server outside `ntp_servers` exists: noncompliant (D1) |  |

## Operational verification

Reported separately from configuration. Never fails the host.

| ID | Scenario | Fixture |
| --- | --- | --- |
| O1 | Synchronized to the only managed server | (observed 2026-11-06 with the verify run) |
| O2 | Synchronized to one of several managed servers |  |
| O3 | Servers configured, synchronization not finished: warning |  |
| O4 | Server reachable but not selected as peer |  |
| O5 | One server unavailable, another synchronizes |  |
| O6 | No managed server reachable: warning |  |
| O7 | Authentication failure prevents synchronization: warning |  |
| O8 | Device reports unsynchronized: warning |  |
| O9 | Operational show command fails: sync unavailable warning |  |
| O10 | Configuration compliant, synchronization unavailable |  |

## Idempotency

The second run reports changed=false.

| ID | Scenario | Fixture |
| --- | --- | --- |
| I1 | Identical single-server configuration twice | (ran 2026-11-06, second run changed=0) |
| I2 | Identical multi-server configuration twice |  |
| I3 | Identical source-interface intent twice |  |
| I4 | Identical authentication intent twice |  |
| I5 | Identical complete intent twice | (ran 2026-11-06, second run changed=0) |

## Check mode

No device change. Predicted change is not verified convergence.

| ID | Scenario | Fixture |
| --- | --- | --- |
| K1 | Change would be required | (ran 2026-11-06, `--check` on SW-IOL-L2-02) |
| K2 | Already compliant |  |
| K3 | Partial remediation would be required |  |
| K4 | Several servers require configuration |  |
| K5 | Invalid input still fails validation |  |
| K6 | No real configuration occurs |  |
| K7 | Predicted configuration is not reported as verified |  |

## Failure handling

Host status stays native. Failure is never reported as converged.

| ID | Scenario | Fixture |
| --- | --- | --- |
| F1 | Authentication failure to device |  |
| F2 | Authorization failure |  |
| F3 | Unreachable device |  |
| F4 | Connection loss before gather completes |  |
| F5 | Connection loss before configuration |  |
| F6 | Connection loss after configuration attempt: unverified or recovered |  |
| F7 | Post-change verification failure |  |
| F8 | Required gathered state unavailable |  |
| F9 | Required interface state unavailable |  |
| F10 | Recovery succeeds after a post-change connection failure |  |
| F11 | State stays indeterminate after bounded recovery: unverified |  |
| F12 | Operational command cannot run |  |
| F13 | Module reports success but re-gathered state differs |  |

## Extra fixture

`verify_unconfigured.yml` runs verify on an empty switch. Expected: status ok, verification failed, outcome noncompliant, no change. It ran on 2026-11-06 and gave that result. It has no number above.

Total: 88 scenarios.
