# Scope: line_vty

## Purpose

Manage settings on the console line and named VTY ranges, safely, without cutting off the session that runs the change.

## In scope

- Manage transport input, exec timeout, and access class on line con 0 and on named VTY ranges.
- Read the VTY range the platform supports. Do not assume a range.
- Refuse any change that removes the transport the current connection uses.
- Verify the configured state after each change.

## Out of scope

- Login method and credentials: login local, login authentication, password, AAA, and local user accounts.
- Creating or editing the ACL that an access class names.
- The AUX line, and VTY line numbers the platform does not have.
- SSH server settings, RSA keys, and ip ssh options.
- Any change over a connection the change could break, unless a rollback exists.

## Inputs

- line_action: configure or verify.
- line_console_* and line_vty_* settings.

## Risks to design for

- Setting transport input to a protocol Ansible does not use ends the session.
- An access class that excludes the Ansible controller locks it out.
- A short exec timeout closes idle sessions during a long play.
- VTY ranges differ by platform, such as 0 4 and 0 15.
- A lost connection has no safe automatic retry. Treat an indeterminate result as a stop, and report it.

## Open decisions

- Whether a rollback guard is required before any change.
- Whether a second access path is required before any change.
- Which VTY ranges are in scope on each platform.
