# vlan role

Creates, deletes, or verifies a single VLAN on a Cisco IOS-XE device. It sets the `capability_result` fact, which the `result_contract` role then checks.

## Capabilities

Read this list to see what the role can do. Marks: `[x]` the testing record says it ran on the CML lab, `[~]` implemented but no lab record, `[ ]` not supported. The marks come from [docs/testing/vlan.md](../../../docs/testing/vlan.md). They were not re-run when this list was written (2026-11-06).

### Create (`vlan_action: create`)

- [x] Create a VLAN without a name.
- [x] Create a VLAN with a name.
- [x] Rename an existing VLAN when the name differs.
- [x] Make no change when the VLAN already matches (`changed=false`).
- [x] Check mode: predict the change and change nothing (`--check`).
- [x] Gather state again after a change and compare it.

### Delete (`vlan_action: delete`)

- [x] Remove an unused VLAN.
- [x] Make no change when the VLAN is already absent.
- [x] Block removal when an access port uses the VLAN (`blocked`, no change).
- [x] Block removal when a trunk allows the VLAN (`blocked`, no change).
- [x] Check mode: predict removal or a block and change nothing.
- [ ] Check other dependencies (SVI, voice VLAN, private VLAN, SPAN, VTP and others). See the capability rule in the project instructions.

### Verify (`vlan_action: verify`)

- [x] Report a present VLAN with a matching or a different name.
- [x] Report an absent VLAN.
- [x] Report drift as a result, not as a failure.

### Input checks (before any device contact)

- [x] Reject a missing, non-integer, out-of-range or reserved VLAN ID (0, 1, 1002-1005, 4095).
- [x] Reject an invalid action.
- [x] Reject an invalid name (characters or length).

### Failure handling

- [x] Fail safely on an authentication failure or an unreachable device. Host status is `failed`, not `unreachable` (a known limit).
- [ ] Failure cases that need failure injection: unknown dependency state, connection loss after a change, recovery, authorization failure. The testing record lists them as deferred.

## Inputs

| Variable | Required | Description |
| --- | --- | --- |
| `vlan_id` | yes | VLAN ID. 0, 1, 1002-1005, 4095 and out-of-range values are rejected before any device change. |
| `vlan_name` | no | Desired name. Omit to leave an existing name unmanaged. |
| `vlan_action` | yes | `create`, `delete` or `verify`. |

The authoritative input contract is `meta/argument_specs.yml`.

## Actions

- `create`: makes the VLAN present with the given name, if any.
- `delete`: removes the VLAN. Blocked when an access port or a trunk's allowed list uses it.
- `verify`: checks the device and changes nothing.

## Usage

Run from the `ansible/` directory:

```bash
ansible-playbook playbooks/vlan.yml -l SW-IOL-L2-01 --extra-vars "vlan_id=100 vlan_name=USERS vlan_action=create"
```

Add `--check` to preview. Behavior rules and the full test matrix are in [docs/testing/vlan.md](../../../docs/testing/vlan.md).
