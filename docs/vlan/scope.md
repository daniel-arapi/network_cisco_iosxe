# Scope: vlan

## Purpose

Create, delete, and verify a VLAN by its ID, and set its name when the caller provides one.

## In scope

- Create, delete, and verify a VLAN by ID. The input vlan_action selects create, delete, or verify.
- Set the VLAN name when vlan_name is given. An omitted name is left unchanged.
- Block a delete when an access interface uses the VLAN.
- Block a delete when a trunk allowed-VLAN list includes the VLAN.
- Verify the result after every create and every delete.

## Out of scope

- Changes to interfaces, trunks, or SVIs. The role reads them only to check dependencies.
- Protected VLANs: 0, 1, 1002 to 1005, and 4095. The role never creates, changes, or deletes them.
- Dependency checks not yet built: VTP, voice VLANs, private VLANs, SPAN, EVPN and VXLAN, service instances, bridge domains, and authentication references.

## Inputs

- vlan_id (required)
- vlan_name (optional)
- vlan_action (required): create, delete, or verify

## Open items

None. A new dependency check needs a decision first, then tests.
