# vlan_cleanup role

Removes unused, unprotected VLANs from the allowed-VLAN list of named trunk interfaces on a Cisco IOS-XE switch. It never deletes a VLAN from the switch database. It sets the `capability_result` fact, which the `result_contract` role then checks. The contract for this role is [docs/vlan_cleanup/scope.md](../../../docs/vlan_cleanup/scope.md).

## What the role does

For each named trunk it removes a VLAN from the allowed list only when all of these hold:

- the VLAN is in the explicit allowed list (single IDs and ranges are expanded);
- no access port and no voice port on any interface uses it;
- no SVI (`interface VlanN`) exists for it;
- it is not the native VLAN of that trunk;
- it is not protected (0, 1, 1002-1005, 4095) and not in `excluded_vlan_ids`.

The SVI and native-VLAN checks go beyond "no ports assigned". They keep a routed or untagged VLAN on its trunk.

Only the allowed list changes. The role sends the full gathered entry of the interface back with the new list through `cisco.ios.ios_l2_interfaces` (`state: replaced`), so nothing else on the interface is altered.

## What the role refuses

A named interface is refused when it is missing, is not in mode trunk, has an unparseable allowed list, or would end with an empty allowed list. The other named interfaces on the host are still processed. The host then fails with a message that names each refused interface. A host without privilege level 15 fails before any change.

A trunk on the default allow-all list (or `none`) has no explicit list. It is reported as a warning and nothing is removed.

## Inputs

| Variable | Required | Description |
| --- | --- | --- |
| `trunk_interfaces` | yes | List of trunk interface names, as the switch reports them. |
| `excluded_vlan_ids` | no | VLAN IDs (1-4094) never removed from any named trunk. Default `[]`. |

The input contract is `meta/argument_specs.yml`. Range checks run in `tasks/validate.yml` before any device contact. Protected IDs live in `vars/main.yml`, so `-e` cannot override them.

## Usage

Run from the `ansible/` directory. Always run check mode first.

```bash
ansible-playbook playbooks/vlan_cleanup.yml --check --diff -e @tests/vlan_cleanup/fixture_trunk.yml
ansible-playbook playbooks/vlan_cleanup.yml -e @tests/vlan_cleanup/fixture_trunk.yml
```

Check mode prints the planned device commands and leaves `outcome` unset. A real run re-reads the interfaces and checks that each changed trunk has the planned list, that nothing else on it changed, and that every other interface is identical. If the re-read fails, `outcome` is `unverified`.

## Audit

A real run writes one line per changed interface to `reports/vlan_cleanup/audit_<host>.log`, with the time, host, interface and removed VLANs.

## Result

`capability: vlan_cleanup`. `outcome` is `removed`, `compliant`, or `unverified`. `previous_state.interfaces` lists, per interface: `status`, `allowed_before`, `remove`, `keep`, `kept_in_use` and `kept_protected`. `resulting_state` is added after a real verification.

## Not built (future scope)

Backup before change, recovery policy and batch failure policy. Deleting VLANs from the database needs a separate decision.

## Tests

Scenario files are in `tests/vlan_cleanup/`. `fixtures_create.yml` and `fixtures_remove.yml` set up and tear down VLANs 910-913, an SVI for 912, and trunk Et0/2 in the containerlab `iosxe-lab` only. Results are in the vault note `Ansible - vlan_cleanup Role Test Results`.
