# Features

Each capability has a specification in Git and a test matrix. This page indexes them.

| Feature | Role | Specification | Tests | Status |
| --- | --- | --- | --- | --- |
| VLAN | `ansible/roles/vlan` | [docs/vlan/requirements.md](../vlan/requirements.md) | [docs/testing/vlan.md](../testing/vlan.md) | Built |
| NTP | `ansible/roles/ntp` | [docs/ntp/scope.md](../ntp/scope.md), [specification.md](../ntp/specification.md) | [docs/ntp/test-matrix.md](../ntp/test-matrix.md) | Code exists. No live test yet. |

## Capability checklists

Each role keeps one checklist of what it can do, in its role README under "Capabilities". A reader can scan it to learn which functions the role performs and which are tested.

| Role | Checklist | Status |
| --- | --- | --- |
| `ntp` | [Capabilities](../../ansible/roles/ntp/README.md#capabilities) | Written 2026-11-06 |
| `vlan` | [Capabilities](../../ansible/roles/vlan/README.md#capabilities) | Written 2026-11-06 from the testing record. Not re-run. |
| `result_contract` | [Capabilities](../../ansible/roles/result_contract/README.md#capabilities) | Written 2026-11-06. Offline test run. |

Marks: `[x]` ran on the lab, `[~]` implemented but not run on a device, `[ ]` not supported. Update the checklist in the same change that changes the role.

## Traceability

Every requirement maps to at least one test scenario. For NTP, the full mapping is in the test matrix. The sample below shows the idea.

| Requirement | Test scenario |
| --- | --- |
| Configure NTP servers | P1 to P7 (provisioning) |
| Remove undesired servers | U1 (drift remediation) |
| Preserve compliant configuration | I1 to I5 (idempotency) |
| Predict changes without applying | K1 to K7 (check mode) |
| Handle unreachable devices | F3 (connection failure) |

Add a row here when you add a feature. Do not copy the specification into this page.
