# NTP scope

Jira story: ACITXNDEV-33, NTP Configuration and Authentication. Linear parent issue: NETAUTO-28.

Related files: [specification.md](specification.md), [requirements.md](requirements.md), [design-decisions.md](design-decisions.md), [test-matrix.md](test-matrix.md) and the role guide [ansible/roles/ntp/README.md](../../ansible/roles/ntp/README.md).

## Objective

The `ntp` role configures and verifies authenticated NTP servers on Cisco IOS-XE switches. The story applies STIG CISC-ND-001150 (vulnerability V-215843): NTP sources must use cryptographic authentication.

## What the role manages

- NTP authentication (`ntp authenticate`).
- One authentication key: `ntp_key_id`, its algorithm and its key string.
- The trusted-key entry for that key.
- The NTP source interface.
- The complete list of global NTP servers. Each server uses the managed key.

## What the role does not manage

- Other authentication keys and trusted keys.
- NTP peers, master mode, broadcast, multicast, access groups, ACLs, logging, orphan mode and poll intervals.
- Interface creation, IP addressing and VRF creation.
- Manual clock, timezone and calendar settings.
- Servers inside a VRF. The role manages the global routing table only.
- DNS names and IPv6 addresses.
- Removal of the whole NTP configuration. No remove action exists.
- Licensing checks. No separate NTP license applies on the supported platforms. This is unverified on the lab image.

Do not widen this scope without a new requirement.

## Ownership

| Item | Owner |
| --- | --- |
| Server list, managed key, trusted key, authentication flag, source setting | `ntp` role |
| Source interface, VLANs, trunks, SVIs, VRFs | Not the role. The role reads them and never changes them. |
| Device address and login | Inventory. The role never accepts them as inputs. |
| Result schema | `result_contract` role |

## Boundaries

- Validation runs before any device contact.
- Unknown state is a failure. It is never absent and never compliant.
- Configuration compliance and clock synchronization are separate results.
- Secrets never appear in logs, results, fixtures or Git.
