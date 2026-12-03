# Scope: vlan_cleanup

## Purpose

Remove unused, unprotected VLANs from the allowed-VLAN list of named trunk interfaces on IOS-XE switches.

## Definitions

- **Unused VLAN:** a VLAN that is in a trunk's allowed-VLAN list and has no ports assigned, as shown by `show vlan id <vlan-id>`.
- **Protected VLAN:** 0, 1, 1002 to 1005, and 4095. The role never changes them.
- **Excluded VLAN:** any VLAN ID the caller lists in `excluded_vlan_ids`. The role never removes it.

## In scope

- Remove unused, unprotected VLANs from the allowed-VLAN list of each named trunk interface.
- Report, per interface, which VLANs were removed and which were kept.
- Check mode: report the planned removals without changing the device.
- Refuse an interface that is not a trunk, and fail that host only.
- Write one audit line per change, per host.

## Out of scope

- Deleting a VLAN from the switch database. This needs a separate decision.
- Changing interfaces other than their allowed-VLAN list.
- Protected and excluded VLANs.
- Reading inventory from a source-of-truth system or writing comments to a ticket system. These are deferred.

## Inputs

- `trunk_interfaces`: list of trunk interface names. Required.
- `excluded_vlan_ids`: list of VLAN IDs that are never removed. Optional.

## Acceptance criteria

1. Unused VLANs are removed. The host reports `changed=1` for each interface changed.
2. No unused VLANs: `changed=0`.
3. Check mode changes nothing and reports the planned removals.
4. Excluded VLANs are never removed, and the log names each one kept.
5. A missing or non-trunk interface fails that host, and the other interfaces continue.
6. No privileged access: the host fails, and no change is made.
7. Unreachable host: marked unreachable, and the rest continue.
8. Each run writes a per-host audit line with the time, interface, and removed VLANs.

## Open decisions

- Whether a later version also deletes unused VLANs from the switch database.
- Retry policy for a transient failure. The VLAN rules allow up to two retries.
- Which command set to use. Prefer the `cisco.ios.ios_l2_interfaces` module if it supports the allowed-VLAN list. Use `ios_config` only where it does not.
