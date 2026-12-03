# Test guide: vlan and vlan_cleanup

Copy each command, run it, and compare the output with "Expected". You do not need to read any Ansible code.

All commands run on `ansible-dev` from this folder:

```bash
cd ~/client01/network_cisco_iosxe/ansible
```

Lab only: the two switches SW-IOL-L2-01 and SW-IOL-L2-02 in containerlab `iosxe-lab`. Never run these against another device.

Every run ends with a recap table. Find the line for each switch. The fields that matter are `changed=` and `failed=`.

To show only the result fields of a run, add this to the end of any command:

```bash
 2>&1 | grep -E '"(outcome|verification|status|execution_mode)"|ok=|fatal'
```

## Part 0. Lab setup (once)

Creates VLANs 910 to 913, an SVI for VLAN 912, and trunk Ethernet0/2 allowing VLANs 910 to 913. This changes both switches.

```bash
ansible-playbook tests/vlan_cleanup/fixtures_create.yml
```

Expected: both switches show `changed=3 failed=0`.

Re-run this command any time to put Ethernet0/2 back to "allowed 910-913" before repeating the vlan_cleanup tests.

## Part 1. vlan_cleanup

What the role does: removes unused, unprotected VLANs from the allowed-VLAN list of the trunk interfaces you name. It never deletes a VLAN from the switch.

### 1.1 Rejects an empty interface list (no device contact)

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check -e @tests/vlan_cleanup/empty_trunk_interfaces.yml
```

Expected: both switches fail with `trunk_interfaces must name at least one trunk interface.` and the recap shows `failed=1`.

### 1.2 Rejects an out-of-range excluded VLAN (no device contact)

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check -e @tests/vlan_cleanup/excluded_out_of_range.yml
```

Expected: `excluded_vlan_ids must hold values between 1 and 4094; got 5000.` and `failed=1`.

### 1.3 Rejects a non-number excluded VLAN (no device contact)

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check -e @tests/vlan_cleanup/excluded_wrong_type.yml
```

Expected: `Validation of arguments failed` mentioning `excluded_vlan_ids`, and `failed=1`.

### 1.4 Refuses an interface that is not a trunk

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check -e @tests/vlan_cleanup/not_a_trunk.yml
```

Expected: both switches fail with `Refused interface(s) on <switch>: Ethernet0/0 (not_trunk)`. No change is made.

### 1.5 Live NTP trunk: nothing to remove

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check --diff -e @tests/vlan_cleanup/live_trunk_excluded.yml
```

Expected: both switches show `"outcome": "compliant"`, `"status": "ok"`, `changed=0 failed=0`. The result shows `"remove": []`.

### 1.6 Check mode on the fixture trunk (shows the plan, changes nothing)

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check --diff -e @tests/vlan_cleanup/fixture_trunk.yml
```

Expected, on both switches:

- The planned commands are exactly:
  ```
  interface Ethernet0/2
  switchport trunk allowed vlan remove 910-911
  ```
- The result shows `"execution_mode": "check"`, `"remove": [910, 911]`, `"kept_in_use": [912]` (it has an SVI), `"kept_protected": [913]` (excluded).
- The recap shows `changed=1 failed=0`. In check mode this means "would change". The switch is not changed.

### 1.7 Real apply

```bash
ansible-playbook tests/capture_state.yml -e label=before
ansible-playbook playbooks/vlan_cleanup.yml -e @tests/vlan_cleanup/fixture_trunk.yml
ansible-playbook tests/capture_state.yml -e label=after
```

Expected for the apply, on both switches: `"outcome": "removed"`, `"status": "changed"`, `"verification": "passed"`, recap `changed=2 failed=0`.

### 1.8 Repeat apply (idempotency)

```bash
ansible-playbook playbooks/vlan_cleanup.yml -e @tests/vlan_cleanup/fixture_trunk.yml
```

Expected, on both switches: `"outcome": "compliant"`, `"status": "ok"`, recap `changed=0 failed=0`.

### 1.9 Only the allowed list changed

```bash
diff reports/state_before_SW-IOL-L2-01.txt reports/state_after_SW-IOL-L2-01.txt
```

Expected: exactly one changed line, the Ethernet0/2 allowed list. Repeat with `SW-IOL-L2-02` for the other switch.

```
<  switchport trunk allowed vlan 910-913
>  switchport trunk allowed vlan 912,913
```

VLANs 910 and 911 must still be listed in `show vlan brief` (the role does not delete VLANs). Check:

```bash
grep -E '^(910|911|912|913) ' reports/state_after_SW-IOL-L2-01.txt
```

Expected: four lines, 910, 911, 912 and 913.

### 1.10 Audit lines

```bash
cat reports/vlan_cleanup/audit_*.log
```

Expected: one line per switch, with a time, `host=`, `interface=Ethernet0/2` and `removed=910,911`.

## Part 2. vlan

What the role does: creates, deletes or verifies one VLAN by ID.

Use `-e` with JSON, as shown. Plain `vlan_id=920` passes text and fails.

### 2.1 Rejects a protected VLAN (no device contact)

```bash
ansible-playbook playbooks/vlan.yml --check -l SW-IOL-L2-01 -e '{"vlan_id": 1, "vlan_action": "delete"}'
```

Expected: `vlan_id 1 is protected or reserved and cannot be managed by this role.` and `failed=1`.

### 2.2 Verify an existing VLAN

```bash
ansible-playbook playbooks/vlan.yml -l SW-IOL-L2-01 -e '{"vlan_id": 900, "vlan_name": "NTP-DATA", "vlan_action": "verify"}'
```

Expected: `"outcome": "compliant"`, `"verification": "passed"`, `changed=0 failed=0`.

### 2.3 Verify reports a wrong name as drift, not as an error

```bash
ansible-playbook playbooks/vlan.yml -l SW-IOL-L2-01 -e '{"vlan_id": 900, "vlan_name": "WRONG", "vlan_action": "verify"}'
```

Expected: `"outcome": "noncompliant"`, `"verification": "failed"`, `failed=0`.

### 2.4 Create in check mode (changes nothing)

```bash
ansible-playbook playbooks/vlan.yml --check -l SW-IOL-L2-01 -e '{"vlan_id": 920, "vlan_name": "DEMO", "vlan_action": "create"}'
```

Expected: `"execution_mode": "check"`, `"status": "changed"`, `"verification": "not_attempted"`. VLAN 920 does not exist afterward.

### 2.5 Create, for real, on both switches

```bash
ansible-playbook tests/capture_state.yml -e label=vlan_before
ansible-playbook playbooks/vlan.yml -e '{"vlan_id": 920, "vlan_name": "DEMO", "vlan_action": "create"}'
ansible-playbook tests/capture_state.yml -e label=vlan_after_create
```

Expected: both switches show `"outcome": "provisioned"`, `"verification": "passed"`, `changed=1 failed=0`.

### 2.6 Repeat create (idempotency)

```bash
ansible-playbook playbooks/vlan.yml -e '{"vlan_id": 920, "vlan_name": "DEMO", "vlan_action": "create"}'
```

Expected: `"outcome": "compliant"`, `"status": "ok"`, `changed=0 failed=0`.

### 2.7 Only one line was added

```bash
diff reports/state_vlan_before_SW-IOL-L2-01.txt reports/state_vlan_after_create_SW-IOL-L2-01.txt
```

Expected: exactly one added line: `920  DEMO   active`.

### 2.8 Delete is blocked while a trunk allows the VLAN (check mode)

```bash
ansible-playbook playbooks/vlan.yml --check -l SW-IOL-L2-01 -e '{"vlan_id": 912, "vlan_action": "delete"}'
```

Expected: `"outcome": "blocked"` and the warning `VLAN 912 is in use by interface(s): Ethernet0/2. Deletion aborted.` `changed=0`.

### 2.9 Delete, for real

```bash
ansible-playbook playbooks/vlan.yml -e '{"vlan_id": 920, "vlan_action": "delete"}'
```

Expected: `"outcome": "removed"`, `"verification": "passed"`, `changed=1 failed=0` on both switches.

### 2.10 Repeat delete (idempotency)

```bash
ansible-playbook playbooks/vlan.yml -e '{"vlan_id": 920, "vlan_action": "delete"}'
```

Expected: `"outcome": "compliant"`, `changed=0 failed=0`.

### 2.11 Back to the starting state

```bash
ansible-playbook tests/capture_state.yml -e label=vlan_after_delete
diff reports/state_vlan_before_SW-IOL-L2-01.txt reports/state_vlan_after_delete_SW-IOL-L2-01.txt && echo IDENTICAL
```

Expected: no diff lines, then `IDENTICAL`. Repeat with `SW-IOL-L2-02`.

## Part 3. Lab teardown (changes both switches)

```bash
ansible-playbook tests/vlan_cleanup/fixtures_remove.yml
```

Expected: both switches `changed=3 failed=0`. Then `show vlan brief` no longer lists 910 to 913, and Ethernet0/2 is back to default.

## What was and was not tested

Run on 2026-12-03, output came back as written under "Expected":

- Cases 1.1 to 1.6, 1.8 and 1.10, on both switches.
- Case 1.7, the apply itself, on both switches. The before and after captures around it were not taken, because the capture playbook wrote to the wrong folder on that run. The path is fixed now.
- Cases 2.5, 2.6, 2.9, 2.10 and 2.11 on both switches. In 2.11 both switches showed IDENTICAL.
- Cases 2.1, 2.2, 2.3 and 2.8 on SW-IOL-L2-01 only.
- Case 2.4 was run with VLAN 100 instead of 920. The behavior is the same.

Not run yet, so the "Expected" text is the intended result and not a recorded one:

- Case 1.9 (the before and after diff). Re-run Part 0 and then 1.7 to produce it.
- Case 2.7 (the one-line diff). The 2.5 captures exist, but I only looked at the diff output in the run log.
- Case 2.7 and 2.11 on SW-IOL-L2-02 beyond what the log shows, and Part 3 (teardown).

Not tested at all: access-port and voice-VLAN dependencies, the empty-allowed-list refusal, ranges in a trunk allowed list, a switch without privilege level 15, an unreachable switch, and connection loss during a change.

Raw output is in `reports/vlan_cleanup/` and `reports/vlan/`.
