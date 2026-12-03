# ntp role

Configures or verifies authenticated NTP servers on a Cisco IOS-XE device. It sets the `capability_result` fact, which the `result_contract` role then checks.

## Capabilities

Read this list to see what the role can do. The marks show the test status:

- `[x]` Works. It ran on the CML lab (IOS-XE 17.15.1, IOL-L2), or it fails before device contact in a fixture that ran.
- `[~]` Implemented. It has not run on a device yet.
- `[ ]` Not supported. The role does not do this.

Last checked: 2026-11-06. The scenario list is [docs/ntp/test-matrix.md](../../../docs/ntp/test-matrix.md). Run steps are in [docs/testing/ntp.md](../../../docs/testing/ntp.md).

### Configure (`ntp_action: configure`)

- [x] Enable NTP authentication.
- [x] Add the authentication key (`md5`) and trust it.
- [x] Set the NTP source interface.
- [x] Add an authenticated NTP server (`ntp server <ip> key <id>`).
- [~] Add several NTP servers.
- [~] Correct a server that uses a different key.
- [~] Correct a different key, algorithm or source interface.
- [~] Remove servers that are not in `ntp_servers`, with a warning.
- [x] Make no change when the device already matches (`changed=false`).
- [x] Check mode: predict the change and change nothing (`--check`).
- [x] Gather state again after a change and compare it (verification `passed`).
- [~] Report `unverified` when the second gather fails.
- [~] Report `blocked` and change nothing (missing source interface, key ID in use by peers with different content, server in a VRF).
- [~] Reject a login without privilege level 15 before any change.

### Verify (`ntp_action: verify`)

- [x] Compare the device with the request and change nothing.
- [x] Report `compliant` when everything matches.
- [x] Report `noncompliant` when something is missing or different.
- [x] Read the clock state, reference, stratum and system peer.
- [x] Report a clock that is unsynchronized or above the stratum limit as a warning. It never fails the host.
- [~] Report operational state as unavailable when the show commands fail.

### Input checks (before any device contact)

- [x] Missing or invalid `ntp_action`.
- [x] Missing, empty, wrong-type, duplicate or malformed `ntp_servers`.
- [x] Missing, wrong-type, boolean, numeric-string or out-of-range `ntp_key_id`.
- [x] Missing or unsupported `ntp_auth_algorithm`.
- [x] Missing, empty or whitespace `ntp_auth_key`.
- [x] Missing, empty or malformed `ntp_source_interface`.

### Safety

- [x] The key never appears in the result, facts or output of the role.
- [~] Reads are retried a bounded number of times. Configuration is never retried.
- [~] The role does not create or change the source interface, VLANs or VRFs.
- [~] The role does not change other keys, peers or access groups.
- [x] The role keeps host status separate from the outcome (`ok` with `noncompliant`, `changed` with `provisioned`).

### Not supported

- [ ] IPv6 addresses and DNS names.
- [ ] Algorithms other than `md5`.
- [ ] NTP peers, master mode, broadcast, multicast, access groups, logging, poll tuning.
- [ ] Servers in a VRF.
- [ ] Removing all NTP configuration.
- [ ] A consolidated log file (the Ansible recap and `capability_result` are the record).

## Inputs

All inputs are required. The authoritative input contract is `meta/argument_specs.yml`. Limits are in `defaults/main.yml`.

| Variable | Description |
| --- | --- |
| `ntp_action` | `configure` or `verify`. |
| `ntp_servers` | List of NTP server IPv4 addresses. Must not be empty. Duplicates and malformed addresses are rejected. |
| `ntp_key_id` | Authentication key ID. An integer from 1 to 4294967295. A string or a boolean is rejected. |
| `ntp_auth_algorithm` | Key algorithm. Only `md5` is allowed. |
| `ntp_auth_key` | Key string in the form IOS-XE stores it (encryption type 7). It must not be empty or contain whitespace. |
| `ntp_source_interface` | Layer 3 interface that sends NTP traffic, for example `Vlan900`. |

The key ID range was confirmed on the lab image (IOS-XE 17.15.1). The role does not accept device login values.

## Actions

- `configure`: makes the managed NTP state present and compliant. The role validates, gathers, evaluates, applies, then re-gathers and verifies.
- `verify`: checks the device and changes nothing. Drift gives `outcome: noncompliant`. It is not a failure.

## What the role manages

- NTP authentication (`ntp authenticate`).
- The key `ntp_key_id` with its algorithm and key string.
- The trusted key `ntp_key_id`.
- The NTP source interface.
- The complete list of global NTP servers. Each server uses `key ntp_key_id`.

`ntp_servers` is authoritative. The role adds missing servers. It removes servers that are not listed, one `no ntp server` line each, and reports each removal as a warning. If a listed server uses a different key, the role corrects the key.

The role does not change other NTP configuration, such as other keys, peers and access groups. It never creates or changes the source interface.

## Blocked outcomes

The role makes no change and reports `outcome: blocked` when:

- The source interface does not exist or has no IPv4 address.
- The key ID already exists with a different algorithm or key, and NTP peers use it.
- A listed server is configured in a VRF. The role manages the global routing table only.

If the device state cannot be read, the host fails. That case is never `blocked`.

## Verification

After a real change, the role gathers the state again and compares it with the request. A mismatch fails the host. If the second gather fails after bounded retries, the outcome is `unverified`.

Synchronization is a separate check. The role reads `show ntp status` and `show ntp associations`. After a real change it reads up to `ntp_sync_retries` times (3), `ntp_sync_delay` seconds apart (20). If the clock is still unsynchronized, the last reading is reported as a warning. If the show commands fail, the state is reported as unavailable. Neither case fails the host or undoes configuration.

## Secret handling

The key string is never logged, stored or returned. Gather and apply tasks use `no_log`. The state in `capability_result` holds only whether the key matches, differs or is absent.

## Check mode

With `--check`, the role validates, gathers and predicts the change. `status` shows the predicted change. `verification` is `not_attempted` and no outcome is set. Check mode does not prove the result. Whether `cisco.ios.ios_ntp_global` predicts changes reliably in 3.3.2 has not been tested on a device.

## Usage

Run from the `ansible/` directory. Run commands through the container wrapper, as `docs/testing/ntp.md` shows. Put the key in the git-ignored `inventory/group_vars/cisco_switches/vault.yml` as `vault_ntp_auth_key`. See `vault.yml.example`.

```bash
ansible-playbook playbooks/ntp.yml -l SW-IOL-L2-02 --check --extra-vars @tests/ntp/configure_one_server.yml
```

Remove `--check` to apply the change. The commands above contact the device. Ask for approval first.

## Tests

Fixtures are in `tests/ntp/`. Each file holds one scenario and its expected result in the header comments. The input fixtures fail before any device contact. The other fixtures need a lab switch. The scenario list and the result of each run are in [docs/ntp/test-matrix.md](../../../docs/ntp/test-matrix.md). Run steps are in [docs/testing/ntp.md](../../../docs/testing/ntp.md).

## Limits

- IPv4 only. DNS names and IPv6 are out of scope.
- Only `md5` is tested. Other algorithms are not allowed until a sync test passes on the lab image.
- No removal action for the whole NTP configuration.
