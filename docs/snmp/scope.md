# Scope: snmp

## Purpose

Manage SNMPv3 users and trap hosts on IOS-XE switches.

## In scope

- Add, update, and remove SNMPv3 users.
- Add, update, and remove trap hosts.
- Verify the configured state after every change.
- Validate all inputs before the role connects to a switch.
- Report the name of anything removed, so a dependent monitoring system can be checked.

## Out of scope

- SNMPv1 and SNMPv2c communities.
- Writable (RW) access.
- System contact and location text.
- Inform destinations.
- MIB views, SNMP ACLs, trap source interfaces, and trap types.
- Configuration on the monitoring system.
- Any SNMP setting the role does not own.

## Inputs

- snmp_action: add, update, remove, or verify.
- snmp_users: list. Each entry has a name, a group, authentication settings, and privacy settings.
- snmp_trap_hosts: list. Each entry has a host address and a user name.

## Rules

- SNMPv3 keys are secrets. Use no_log. Keys must not appear in output, logs, or capability_result.
- A switch does not return a stored key. The role cannot compare a key with the switch, so key idempotency needs a design decision.
- Removing a user that a monitoring system uses breaks that monitoring. The role must report the removal.

## Open decisions

- Where SNMPv3 keys are stored, and how key changes are detected without reading the key back.
- Whether the lab image supports SNMPv3 priv. The lab image has rejected the priv form, so live testing of privacy settings is blocked until this is resolved.
- Whether the cisco.ios version in requirements has the needed resource module. Check before building.
