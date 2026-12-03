# NTP Testing

NTP tests use YAML `--extra-vars` fixtures from `ansible/tests/ntp/`. The scenario list and the result of each run are in [docs/ntp/test-matrix.md](../ntp/test-matrix.md). This file holds the run steps.

Run every command from the `ansible/` directory, inside the container:

```bash
/Users/darapi/Developer/client-01/Container/run-iosxe.sh 'ansible-playbook playbooks/ntp.yml -l SW-IOL-L2-02 --extra-vars @tests/ntp/<fixture>.yml'
```

## Before you start

1. Start the lab. Follow `lab/cml/README.md`.
2. Update `~/.ssh/known_hosts` if the lab was rebuilt.
3. Check that the NTP data path is up: `Vlan900` or `Vlan901` is up/up, and the switch pings the server.
4. Check that `ansible/inventory/group_vars/cisco_switches/vault.yml` holds `vault_ntp_auth_key`. The file is git-ignored.
5. Set the lab values in `ansible/inventory/host_vars/<switch>.yml` (`ntp_lab_server`, `ntp_lab_source`).

## Offline checks (no device change)

```bash
/Users/darapi/Developer/client-01/Container/run-iosxe.sh 'yamllint . && ansible-lint roles playbooks'
/Users/darapi/Developer/client-01/Container/run-iosxe.sh 'ansible-playbook --syntax-check playbooks/ntp.yml'
```

As of 2026-11-06, `yamllint` and the syntax check pass. `ansible-lint` fails with 9 findings from this role. They are listed in [design-decisions.md](../ntp/design-decisions.md).

## Input validation fixtures

These fixtures fail before any device contact. The expected result is `failed` in the PLAY RECAP with the message shown.

| Fixture | Expected message (start) |
| --- | --- |
| `missing_ntp_action`, `missing_key_id`, `missing_auth_algorithm`, `missing_auth_key`, `missing_source_interface` | `Validation of arguments failed: missing required arguments: <name>` |
| `invalid_ntp_action` | `value of ntp_action must be one of: configure, verify` |
| `missing_ntp_servers`, `empty_ntp_servers` | `ntp_servers variable is required` |
| `ntp_servers_wrong_type` | `ntp_servers must be a list of IPv4 addresses; got a string.` |
| `invalid_server_address` | `Invalid NTP server address: 10.10.90.300` |
| `duplicate_server` | `ntp_servers contains duplicate addresses` |
| `key_id_wrong_type`, `key_id_numeric_string` | `ntp_key_id must be an integer` |
| `key_id_boolean` | `ntp_key_id must be an integer, not a boolean.` |
| `key_id_below_range`, `key_id_above_range` | `ntp_key_id must be between 1 and 4294967295` |
| `unsupported_auth_algorithm` | `ntp_auth_algorithm must be one of md5` |
| `empty_auth_key`, `auth_key_whitespace` | `ntp_auth_key must be a non-empty string without whitespace.` |
| `empty_source_interface`, `invalid_source_interface` | `ntp_source_interface must be an interface name` |

All of these gave the expected message on 2026-11-06.

## Live fixtures

Live runs contact a switch. Ask for approval, and run `--check` first.

| Step | Command | Expected result |
| --- | --- | --- |
| 1 | `... -l SW-IOL-L2-02 --check --extra-vars @tests/ntp/configure_one_server.yml` | status `changed` (predicted), verification `not_attempted`, no outcome. No device change. |
| 2 | Same command without `--check`. | status `changed`, outcome `provisioned`, verification `passed`. |
| 3 | Run step 2 again. | status `ok`, `changed=0`, outcome `compliant`, verification `passed`. |
| 4 | `... --extra-vars @tests/ntp/verify_compliant.yml` | status `ok`, outcome `compliant`, no change. |
| 5 | `... --extra-vars @tests/ntp/verify_unconfigured.yml` on an empty switch. | status `ok`, outcome `noncompliant`, verification `failed`, no change. |

Results on 2026-11-06: steps 2 and 3 ran on both switches. Steps 1, 4 and 5 ran on SW-IOL-L2-02 only (step 4 also ran on SW-IOL-L2-01 as a `verify` through `-e ntp_action=verify`). Each gave the expected result. Step 5 ran on an empty switch.

### Sync warnings

Each live result can carry one warning about the clock:

- `clock is not synchronized (system peer ... selected)`: the clock needs more time.
- `stratum 5 is above the limit of 3`: the lab switch is stratum 5. Set `ntp_max_stratum` in the lab host variables to change the limit.
- `NTP operational state unavailable`: the show commands failed.

## Remediation procedure (not run yet)

Each scenario breaks one NTP setting on a lab switch, then lets the role repair it. They change live configuration, so each needs approval. Run the role with `--check` first, then for real, using `configure_one_server.yml`. Each scenario should end with outcome `remediated`, verification `passed`, and the switch back to the managed state. A second run must report `changed=0`.

| Scenario (matrix ID) | Setup lines on SW-IOL-L2-02 | Expected |
| --- | --- | --- |
| Extra server outside the list (U1) | `ntp server 10.10.91.99` | The role removes it and warns about the removal. |
| Trusted key missing (R3) | `no ntp trusted-key 1` | The role adds the trusted key. |
| Wrong source interface (R8) | `ntp source Ethernet0/0` | The role sets `Vlan901`. |
| Server without key (R6) | `no ntp server 10.10.91.10 key 1`, then `ntp server 10.10.91.10` | The role sets `key 1` on the server. |
| Authentication off (R1) | `no ntp authenticate` | The role turns it on and warns. |
| Different key, no peers using it (R9) | `ntp authentication-key 1 md5 <another key> 0` | The role writes the managed key. |

Two scenarios change no device: use `configure_one_server.yml` with `-e ntp_source_interface=Vlan999` (IV19, expect `blocked`, no change), and run the validation fixtures as above.

Restore: the role is the repair. If a run fails, apply `lab/cml/configs/SW-IOL-L2-02-startup-captured.cfg` NTP lines by hand or reload the switch to its saved startup configuration. Never touch `Ethernet0/0` or the management VRF.

## Scenarios that still need a fixture or a run

See the blank rows in [test-matrix.md](../ntp/test-matrix.md). Examples that need a prepared switch state: a missing trusted key, a server with a wrong key, an extra server that must be removed, and a missing source interface (outcome `blocked`).

Prepare the state with read-only inspection first. Change a lab switch only with approval, and restore it afterward. Do not touch the management interface (`Ethernet0/0`) or the protected VLAN IDs.

## Result summary

Last run: 2026-11-06. Passed: 18 input scenarios, provisioning, two idempotency runs, check mode, `verify` on a compliant and an empty switch. Not run: remediation, servers outside the list, blocked cases, and failure handling.
