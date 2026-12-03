# Architecture

This page shows how the collection fits together. Policy for contributors is in the project rule `architecture.md`.

## Layers

| Layer | Where | Responsibility |
| --- | --- | --- |
| Playbooks | `ansible/playbooks/` | Orchestrate execution. Run a capability role, then `result_contract`. |
| Capability roles | `ansible/roles/vlan`, `ansible/roles/ntp` | Implement one network capability each. Build `capability_result`. |
| Shared result handling | `ansible/roles/result_contract` | Validate `capability_result` against the contract. |
| Inventory | `ansible/inventory/` | Identify devices and connection settings. |
| Lab | `lab/cml/` | Rebuild files and context for the CML test lab. |

## Execution flow

1. The playbook targets the `cisco_switches` group.
2. The capability role validates input, gathers state, evaluates, applies if needed, verifies and builds `capability_result`.
3. The playbook runs `result_contract`, which checks the result.

A capability role never calls `result_contract`. A playbook can later replace the validator by changing one line.

## Capability role lifecycle

Validate (no device contact), gather, evaluate (read-only), apply (only when needed), verify (after a real change), report.

## Result separation

Ansible host status and the capability outcome are separate fields. Allowed values are in `ansible/roles/result_contract/vars/main.yml`.

## Source of Truth

No external Source of Truth is connected. The inventory supplies device data. When one is connected, it replaces the inventory as the data source and the roles stay the same.
