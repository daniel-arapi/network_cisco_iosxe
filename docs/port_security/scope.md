# Scope: port_security

## Purpose

Clear port-security violations on named access interfaces, so an endpoint can be re-admitted after a violation.

## Design rules

- The role never changes interface configuration. It only clears violation state.
- The role acts only on interfaces the caller names. It never sweeps a device.
- A change_id is required, because clearing a violation re-admits an endpoint that was denied for a security reason.
- A reset bounces the link (shutdown, then no shutdown), which affects the attached endpoint.
- A port that is down for a reason other than port security must not be reset.

## In scope

- Check for a port-security violation on each named interface.
- Reset the named interfaces that are in violation, with the change_id recorded.
- Verify the port is up after the reset.
- Report, per interface, whether it was in violation and whether it was reset.

## Out of scope

- Configuring port security, sticky MAC addresses, or maximum counts.
- 802.1X and authentication-manager settings. These are treated as mutually exclusive with port security.
- BPDU guard or other errdisable causes that are not port security.
- Sweeping a device for violations.

## Inputs

- interfaces: list of access interface names. Required.
- change_id: string. Required.

## Open decisions

- Pre-reset checks and rollback steps. The vault ticket lists the open questions.
- How to handle a loop risk if the reset path is used without the loop guard in place.
