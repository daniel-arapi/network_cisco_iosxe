# NTP Role Specification

> The full behavior specification for the `ntp` role. It is the authoritative detail behind [scope.md](scope.md), [requirements.md](requirements.md) (inputs and Jira criteria), [design-decisions.md](design-decisions.md) and [test-matrix.md](test-matrix.md). If this file and `design-decisions.md` differ, `design-decisions.md` wins. Moved from the project specs into Git on 2026-11-09.
>
> The server list is authoritative (decision D1): the role removes servers that are not in `ntp_servers`. The section "Implementation Planning Requirements" at the end is the plan that was required before the role was built. The role now exists.

## Current Scope

The NTP capability currently supports:

* Configure authenticated NTP servers.
* Modify explicitly managed NTP attributes.
* Configure NTP authentication.
* Configure and trust an NTP authentication key.
* Configure an NTP source interface.
* Verify NTP configuration state.
* Verify operational NTP synchronization.
* Support multiple NTP servers for redundancy.
* Make the NTP server list on the device match `ntp_servers`. Add missing servers. Remove servers that are not listed.
* Preserve unrelated NTP configuration outside the role's ownership (keys, peers, access groups, logging).

The initial implementation is limited to server-based NTP configuration.

The role does not currently manage:

* NTP peers.
* NTP master mode.
* NTP broadcast or multicast.
* NTP access groups.
* NTP ACL creation.
* NTP logging configuration.
* NTP orphan mode.
* NTP poll interval tuning.
* NTP interface creation.
* VRF creation.
* Manual clock configuration.
* Timezone configuration.
* Calendar synchronization.
* Removal of arbitrary pre-existing NTP configuration.
* Unmanaged authentication keys.

Do not expand the current scope without an explicit requirement.

---

## Development Environment

The role will be developed and tested against a Cisco IOS-XE device in the CML lab.

Before implementation:

* Inspect the existing VLAN role and reuse established repository patterns where appropriate.
* Inspect the installed `cisco.ios` collection rather than assuming behavior from current online documentation.
* The pinned `cisco.ios` version is `3.3.2`.
* Inspect the actual `cisco.ios.ios_ntp_global` argument specification and supported states in that version.
* Determine the IOS-XE version running in CML.
* Determine which NTP authentication algorithms are supported by that IOS-XE version.
* Determine whether the CML image supports every feature required by this role.
* Document CML limitations where production behavior cannot be reproduced.
* Do not silently alter production requirements merely because the CML image has a limitation.

Prefer:

`cisco.ios.ios_ntp_global`

Use `cisco.ios.ios_config` only when functionality required by this role is not meaningfully or reliably supported by the pinned resource module.

Do not assume that a feature supported by a newer `cisco.ios` release exists in `3.3.2`.

---

## Inputs

The intended public interface should remain minimal.

Initial role inputs:

* `ntp_servers`
* `ntp_key_id`
* `ntp_auth_algorithm`
* `ntp_auth_key`
* `ntp_source_interface`
* `ntp_action`

Potential future inputs must not be added until required.

### Device Connection Variables

Device address and device credentials are not NTP role inputs.

They belong to Ansible inventory or connection configuration, such as:

* `ansible_host`
* `ansible_user`
* `ansible_password`
* `ansible_network_os`
* `ansible_connection`

The NTP role owns NTP intent, not Ansible transport configuration.

Never accept or duplicate device login credentials as NTP-specific role variables.

---

## NTP Action

`ntp_action` is required.

Initially supported actions:

* `configure`
* `verify`

Definitions:

### `configure`

Desired managed NTP state is present and compliant.

The role may:

* Validate.
* Gather.
* Evaluate.
* Apply necessary changes.
* Re-gather.
* Verify configuration convergence.
* Verify operational synchronization where applicable.

### `verify`

Read-only operation.

The role must:

* Validate.
* Gather.
* Evaluate.
* Verify configuration compliance.
* Evaluate operational synchronization where possible.
* Make no configuration changes.

Do not introduce a delete or remove action until removal behavior, ownership, dependency handling, and key-sharing safety have been explicitly designed.

---

# NTP Servers

`ntp_servers` is required.

It represents one or more NTP server IP addresses managed by this role.

Initial requirements:

* Must be a list.
* Must contain at least one server.
* Every server must be syntactically valid.
* Initial scope should use IP addresses rather than DNS names unless DNS support is explicitly required.
* Reject malformed addresses.
* Reject duplicate addresses rather than silently correcting the input.
* Do not silently reorder, replace, or normalize user intent in a way that changes meaning.
* Support multiple servers for redundancy.
* Treat every listed server as role-managed NTP intent.

Example:

```yaml
ntp_servers:
  - 10.10.10.10
  - 10.10.10.11
```

Determine whether IPv4 only or IPv4 and IPv6 are supported by the initial implementation after inspecting the pinned module and CML platform.

Do not claim IPv6 support until it is implemented and tested.

---

# NTP Authentication

NTP servers managed by this role must use authenticated NTP.

At minimum, the intended configuration includes the equivalent of:

```text
ntp authenticate
ntp authentication-key ...
ntp trusted-key ...
ntp server ... key ...
```

The role must not configure a managed NTP server without the required authentication association.

Authentication behavior must be deterministic and explicitly validated.

---

## NTP Key ID

`ntp_key_id` is required.

Requirements:

* Must be an integer.
* Must fall within the supported IOS-XE key-ID range.
* Determine the exact supported range from the target IOS-XE platform and pinned automation tooling before implementation.
* Do not guess the range.
* Reject values outside the supported range.
* Do not silently coerce invalid strings into integers.
* Reject Boolean values if they could otherwise be interpreted as integers.
* The configured trusted-key ID must correspond to the authentication key used by the managed NTP servers.

If the requested key ID already exists with conflicting configuration, do not blindly overwrite it.

Evaluate whether changing it would affect unmanaged NTP configuration before mutation.

If ownership cannot safely be determined, fail without making changes.

---

## NTP Authentication Algorithm

`ntp_auth_algorithm` is required.

The project requirement is that managed NTP servers use cryptographically based authentication.

The user may require algorithms such as:

* MD5
* SHA2-family authentication

However:

* Do not assume exact IOS-XE command keywords.
* Do not assume algorithm support from newer IOS-XE documentation.
* Do not assume the pinned `cisco.ios` module supports every platform capability.
* Inspect the actual CML IOS-XE version.
* Inspect the pinned `cisco.ios.ios_ntp_global` module.
* Establish an explicit allowed-values list based on supported and tested behavior.
* Reject unsupported algorithms before configuration.
* Never silently downgrade from a stronger requested algorithm to a weaker algorithm.
* Never silently substitute MD5 when SHA2 was requested.
* Keep cryptographic policy separate from platform capability.

If the requested algorithm is valid by project policy but unsupported by the target IOS-XE version, fail safely without making changes.

---

## NTP Authentication Key

`ntp_auth_key` is required.

It represents authentication key material supplied to IOS-XE.

Do not describe or treat this value as necessarily being a precomputed hash unless the target IOS-XE syntax specifically requires that representation.

Requirements:

* Must be a string.
* Must not be empty.
* Must satisfy any length or character requirements imposed by the selected authentication algorithm and supported IOS-XE version.
* Never log the key.
* Never store the key in test fixtures.
* Never include the key in `capability_result`.
* Never expose the key in debug output.
* Apply `no_log: true` to tasks or operations where the secret could otherwise appear.
* Do not include plaintext secrets in persistent evidence.
* Do not derive or transform the secret unless IOS-XE specifically requires it.
* Do not silently truncate or alter the supplied key.

Use fake values only in controlled CML testing and keep them outside committed test data if the repository's secret-handling policy requires that.

---

# NTP Source Interface

`ntp_source_interface` is required.

The role should support a valid Layer 3 IOS-XE interface capable of sourcing NTP traffic.

Examples may include:

* Loopback interface.
* SVI.
* Routed physical interface.

Do not restrict support only to SVI and physical interfaces if a valid Layer 3 loopback is supported by IOS-XE.

Requirements:

* Must be a string.
* Must not be empty.
* Validate basic syntax before device interaction where practical.
* Confirm the interface exists before applying NTP configuration.
* Confirm the interface has appropriate Layer 3 configuration required to act as an NTP source.
* Do not create the interface.
* Do not assign an IP address to the interface.
* Do not enable or otherwise modify the interface.
* The role may inspect interface state for validation but does not own interface configuration.

If the requested source interface does not exist, fail without changing NTP configuration.

If required source-interface state cannot be reliably determined, fail safely.

---

# Platform Support Validation

Before applying configuration, determine whether the requested NTP functionality is supported by the target platform.

Validate where reasonably possible:

* IOS-XE version.
* Requested authentication algorithm support.
* Required command syntax.
* Required `cisco.ios.ios_ntp_global` capability.
* Required platform capability.
* Licensing only where licensing is actually required for the requested NTP functionality.

Do not create a generic license check merely because licensing was mentioned in the Jira story.

If the supported IOS-XE platforms do not require a dedicated NTP feature license, document that fact rather than implementing meaningless validation.

If licensing differs by target platform or feature, validate only where deterministically possible.

Do not proceed with configuration when a requested feature is known to be unsupported.

---

# Validate

Validation consists of:

1. Input validation.
2. Platform validation.
3. Device-state validation.

Perform validation as early as possible.

### Input Validation

Validate before contacting the device where possible:

* `ntp_action` exists.
* `ntp_action` is supported.
* `ntp_servers` exists.
* `ntp_servers` is a list.
* `ntp_servers` is not empty.
* Every NTP server has a supported address format.
* Duplicate NTP servers are rejected.
* `ntp_key_id` exists.
* `ntp_key_id` has the correct type.
* `ntp_key_id` is within the supported range.
* `ntp_auth_algorithm` exists.
* `ntp_auth_algorithm` is an allowed value.
* `ntp_auth_key` exists.
* `ntp_auth_key` is a string.
* `ntp_auth_key` is not empty.
* Authentication-key restrictions are satisfied where they can be validated without contacting the device.
* `ntp_source_interface` exists.
* `ntp_source_interface` is a non-empty string.
* Conflicting or duplicate intent is rejected.

Use:

* `meta/argument_specs.yml` for types, required values, defaults, and simple choices.
* `ansible.builtin.assert` for relationships and rules that cannot be expressed cleanly in argument specifications.

Do not silently correct invalid input.

Fail with clear, actionable errors.

No device configuration may occur after validation failure.

---

## Device-State Validation

After connection, validate required device-dependent conditions.

At minimum determine:

* Requested source interface exists.
* Requested NTP functionality is supported by the target IOS-XE software where deterministically testable.
* Requested authentication algorithm is supported.
* Existing key ID does not create an unsafe conflict.
* Existing managed server configuration can be safely evaluated.
* Required current state is known before deciding to mutate.

Never interpret unknown state as compliant state.

Never interpret failure to gather state as absence.

If required state cannot be reliably determined, fail without making configuration changes.

---

# Gather

Gather only the state required to evaluate the requested NTP intent.

Prefer the appropriate resource-module gathered state when supported by the pinned collection.

At minimum, gather enough state to determine:

* Whether NTP authentication is enabled.
* Existing authentication keys relevant to the requested key ID.
* Existing trusted keys relevant to the requested key ID.
* Current NTP servers relevant to `ntp_servers`.
* Authentication-key associations for managed NTP servers.
* Current NTP source interface.
* Source-interface existence and required Layer 3 state.
* IOS-XE version where needed for platform validation.

For operational verification, gather sufficient information from:

```text
show ntp status
```

and:

```text
show ntp associations
```

Use structured Ansible state where available.

Use targeted `cisco.ios.ios_command` operational commands when no appropriate structured resource module exists.

Do not gather unrelated device configuration.

Requirements:

* Distinguish confirmed absence from unknown state.
* Do not treat parsing failure as absence.
* Do not infer compliance from incomplete state.
* If required state cannot be reliably gathered, fail safely.
* Preserve sufficient relevant state for evaluation and result evidence.
* Never expose NTP authentication secrets in gathered evidence.

---

# Desired State

For `ntp_action: configure`, desired managed state includes:

* NTP authentication enabled.
* Requested authentication key configured.
* Requested authentication key trusted.
* Requested NTP source interface configured.
* Every requested NTP server configured.
* Every requested NTP server associated with the requested authentication key.
* Requested authentication algorithm configured as intended.

Only explicitly managed attributes should participate in compliance evaluation.

Do not require unrelated NTP configuration to match the role's desired state.

---

# Evaluate

Evaluation must be read-only.

Compare current managed state with desired state and determine the required action.

Use the following conceptual classifications:

* Required managed NTP configuration absent → `provisioning required`
* Managed NTP configuration exists and matches intent → `compliant`
* Managed NTP configuration exists but one or more managed attributes differ → `remediation required`
* Valid requested intent cannot safely proceed because of a known conflict or supported safety policy → `blocked`
* Required state cannot be determined → execution failure

Examples of remediation:

* NTP authentication is disabled.
* Authentication key is missing.
* Authentication key uses the wrong managed algorithm.
* Key is not trusted.
* Source interface is incorrect.
* One or more requested servers are missing.
* Managed server exists without the requested key association.
* Managed server is associated with the wrong managed key.

Examples of blocking conditions:

* Requested key ID is already used by unmanaged NTP configuration and safely replacing it cannot be established.
* Requested source interface does not exist.
* Requested authentication algorithm is unsupported by the device.
* A known platform constraint prevents safe implementation of otherwise valid intent.

Definitions:

* `blocked` means user intent is valid but an implemented device-state or safety condition prevents the requested operation.
* Invalid user input is not `blocked`.
* Failure to gather required state is not `blocked`.
* Connection failure is not `blocked`.

Do not make changes during evaluation.

---

# Role Ownership

The NTP role initially owns only:

* Whether NTP authentication is enabled for role-managed NTP configuration.
* The requested `ntp_key_id` when it is safe for the role to manage it.
* Authentication algorithm associated with the managed key.
* Authentication secret associated with the managed key.
* Trusted status of the requested key ID.
* NTP source interface.
* The complete list of global NTP server entries. `ntp_servers` is authoritative: a server on the device that is not listed is removed.
* Authentication-key association for explicitly managed NTP servers.

The role may inspect additional configuration for:

* Validation.
* Conflict detection.
* Safety.
* Operational verification.
* Configuration verification.

Inspection does not imply ownership.

The role must not modify unrelated NTP configuration.

---

# Existing NTP Configuration

Assume devices may already contain NTP configuration created manually or by another automation system.

Examples may include:

* Additional NTP servers.
* Additional trusted keys.
* Additional authentication keys.
* NTP peers.
* NTP access groups.
* NTP logging.
* Platform-specific NTP settings.

Requirements:

* Preserve unrelated configuration.
* Treat a server that is not in `ntp_servers` as drift.
* Remove such a server with a targeted `no ntp server` line. Do not use a replacement state that also removes peers, access groups or keys.
* Report each removed server as a warning.
* Do not delete unrelated authentication keys.
* Do not replace the entire NTP configuration when a narrower change is sufficient.
* Avoid resource-module states that remove configuration not explicitly owned by this role.
* Do not use broad replacement semantics unless ownership of the entire affected configuration has explicitly been established.

Prefer narrow convergence of managed attributes.

---

# Authentication-Key Conflict Safety

Authentication keys may potentially be shared with configuration outside the role's immediate server list.

Before changing an existing key:

* Determine whether the requested key ID already exists.
* Determine whether changing that key could affect other NTP relationships where the required state is available.
* Do not assume the key is exclusively owned merely because the current role requested the same ID.
* Do not overwrite an existing conflicting key when ownership cannot be safely established.

If the existing key configuration conflicts with requested intent and changing it could affect unmanaged configuration:

* Make no change.
* Report the reason.
* Classify as `blocked` if the conflict is deterministically known.
* Classify as execution failure if required state cannot be gathered well enough to make the safety decision.

Do not expose existing or requested secret material while reporting the conflict.

---

# Apply

Apply only the changes required for convergence.

Requirements:

* Prefer `cisco.ios.ios_ntp_global` where the pinned version reliably supports the requested operation.
* Preserve idempotency.
* Preserve unrelated NTP configuration.
* Apply only explicitly managed attributes.
* Remove only NTP servers that are not in `ntp_servers`. Do not automatically remove other unmanaged NTP configuration.
* Do not automatically modify the source interface.
* Do not create interfaces.
* Do not create VRFs.
* Do not create ACLs.
* Do not silently change authentication algorithms.
* Do not silently change server addresses.
* Do not apply broader configuration than required.
* Do not report `changed = true` solely because a task executed.

If `cisco.ios.ios_ntp_global` cannot safely implement a specific required feature:

* Confirm the limitation in the pinned module version.
* Use the smallest appropriate fallback only if necessary.
* Prefer targeted `cisco.ios.ios_config` commands over replacing larger configuration sections.
* Document why the resource module could not be used.
* Preserve idempotency.
* Add explicit tests for the fallback behavior.

Do not create a custom module.

---

# Configuration Verification

Configuration verification is mandatory after a real mutation.

After a successful apply operation:

* Re-gather NTP configuration independently.
* Compare resulting managed state against requested intent.
* Verify NTP authentication is enabled.
* Verify requested authentication key state without exposing secret material.
* Verify requested trusted key exists.
* Verify the configured source interface.
* Verify every managed NTP server exists.
* Verify every managed server uses the intended key association.
* Verify the managed authentication algorithm where observable.
* Verify only attributes owned by the role.

Do not rely solely on the configuration module reporting success.

Successful module execution does not prove convergence.

If resulting state differs from intent:

* Verification fails.
* Do not report successful convergence.

If verification cannot be completed:

* Treat the mutation result as unverified.
* Do not claim successful convergence.
* Preserve enough non-sensitive evidence to determine what operation was attempted.

---

# Operational NTP Verification

Configuration convergence and operational synchronization are separate concepts.

A correctly configured device may require time before NTP synchronization is established.

Use operational state such as:

```text
show ntp status
```

and:

```text
show ntp associations
```

to determine synchronization.

Operational verification should determine, where reliably possible:

* Whether NTP is synchronized.
* Which association is currently selected as the system peer.
* Whether the selected peer is one of the approved role-managed servers.
* Whether managed servers are represented in the NTP association table.
* Whether an association is reachable.
* Whether authentication or association behavior indicates a problem.

Do not assume every configured server must become the active synchronization source.

With multiple configured servers:

* At least one approved managed NTP server becoming the valid synchronization source may satisfy operational synchronization.
* Other configured servers may remain candidate associations.
* Do not require every server to be selected simultaneously.

Do not treat temporary lack of synchronization immediately after configuration as configuration failure.

Use bounded operational verification retries.

Do not create an unlimited polling loop.

If configuration is verified but operational synchronization does not occur within the bounded verification period:

* Do not undo known-correct configuration.
* Do not claim operational synchronization.
* Report the operational verification result clearly.
* Distinguish this condition from configuration drift.

The exact result-contract representation must follow the existing `result_contract` semantics and established VLAN role patterns.

---

# Verify Action

For:

```yaml
ntp_action: verify
```

the role is read-only.

It must:

1. Validate intent.
2. Gather current configuration.
3. Evaluate managed configuration.
4. Determine configuration compliance.
5. Gather operational NTP state where supported.
6. Determine operational synchronization where possible.
7. Construct `capability_result`.
8. Make no configuration changes.

Expected high-level behavior:

* Configuration matches and operational NTP is healthy → compliant.
* Configuration matches but synchronization is not established → configuration compliant, operational state reported separately.
* Managed configuration differs → noncompliant.
* Required state cannot be gathered → execution failure.

A verify action discovering noncompliance is not itself an execution failure.

---

# Idempotency and Change Reporting

Expected behavior:

* Initial NTP provisioning → `changed = true`
* Remediation of managed drift → `changed = true`
* Already compliant → `changed = false`
* Pure verify action → `changed = false`
* Second identical configure run after convergence → `changed = false`

Never report `changed = true` solely because:

* A task ran.
* A show command ran.
* Operational NTP state changed naturally.
* Synchronization transitioned between NTP peers without configuration mutation.

An operational synchronization change does not itself represent an Ansible configuration change.

---

# Check Mode

When `--check` is supported and reliable:

* Do not modify the device.
* Perform validation.
* Gather current state where supported.
* Evaluate desired state.
* Report whether a configuration change would be required.
* Treat `changed` as a predicted change.
* Do not perform post-mutation verification that assumes the predicted configuration was applied.
* Do not report predicted configuration as verified convergence.
* Do not expose NTP secrets.

If the pinned NTP resource module has unreliable or incomplete check-mode behavior:

* Document the limitation.
* Do not fabricate correct check-mode behavior around an unreliable module unless explicitly required.
* Add tests for whatever check-mode behavior is officially supported by the role.

---

# Authentication and Authorization

* Do not make configuration changes when authentication or authorization fails.
* Preserve useful underlying Ansible or IOS-XE errors.
* Do not assume every authorization failure is caused by a missing enable password.
* Never expose passwords, NTP authentication secrets, tokens, or other credentials.
* Apply `no_log` narrowly where secrets may otherwise be exposed.
* Do not suppress useful non-secret diagnostic information unnecessarily.

---

# Connection Failures

Follow the repository-wide connection-failure policy and the established VLAN role behavior.

Requirements:

* Preserve Ansible's native host status for connection and execution failures.
* Do not reclassify `failed` as `unreachable` by parsing message strings.
* A connection failure must never be reported as successfully changed or converged.
* Do not report an unreachable host as compliant merely because intended state is known.
* Allow unaffected hosts to continue unless orchestration explicitly requires otherwise.
* If a connection or read operation fails before mutation, follow the repository's bounded retry behavior.
* Re-gather required NTP state after reconnecting.
* Do not reuse stale NTP state after a connection failure.

Do not introduce NTP-specific connection-handling abstractions.

Reuse existing repository patterns where they apply.

---

# Indeterminate Results

A lost connection after an NTP configuration attempt does not prove whether the configuration succeeded.

When the result is indeterminate:

* Do not assume the device remained unchanged.
* Do not automatically repeat the mutation.
* Do not report successful convergence.
* Follow the repository's bounded recovery behavior.
* Re-establish connectivity when possible.
* Re-gather NTP state.
* Determine whether requested configuration actually converged.
* Perform operational verification only after configuration state is known.
* Report `unverified` if state remains indeterminate after bounded recovery attempts.

Never blindly replay configuration after an ambiguous post-mutation failure.

---

# Concurrent Changes

Assume another engineer or automation process may modify NTP configuration between gather and apply.

Requirements:

* Apply only explicitly managed attributes.
* Avoid replacing complete NTP configuration.
* Preserve unrelated servers and keys.
* Re-gather state where necessary before a high-impact or conflict-sensitive change.
* Verify final state independently after mutation.
* Do not overwrite unrelated concurrent changes.

Pay particular attention to authentication-key conflicts because a key ID may be referenced by configuration outside the role's explicit server list.

---

# Multi-Device Execution

* Track each host independently.
* Do not allow one host's NTP state to affect another host.
* Preserve standard Ansible statuses such as `ok`, `changed`, `failed`, `unreachable`, and `skipped`.
* Continue processing unaffected hosts unless the playbook explicitly requires otherwise.
* Prefer Ansible's native play recap for execution summaries.
* Never share gathered NTP state through variables in a way that could leak between hosts.

---

# Logging and Evidence

Where persistent execution evidence is required, record only relevant non-sensitive data.

Potential evidence:

* Timestamp.
* Host.
* Requested operation.
* Requested NTP servers.
* Requested key ID.
* Authentication algorithm.
* Source interface.
* Previous relevant configuration state.
* Configuration change status.
* Configuration verification status.
* Operational synchronization status.
* Selected NTP peer where observable.
* Warnings.
* Errors.

Never record:

* `ntp_auth_key`
* Device passwords.
* Existing plaintext NTP authentication secrets.
* Unrelated sensitive configuration.

If gathered configuration contains secret material, sanitize it before placing it in `capability_result` or persistent evidence.

---

# Initial Result Contract Semantics

The NTP role must construct `capability_result` using the existing result contract and follow established VLAN role patterns.

Do not create an NTP-specific result framework.

## Configuration Verification

Configuration verification represents whether final observed managed NTP configuration satisfies requested intent.

Potential values should follow the shared result contract, such as:

* `passed`
* `failed`
* `not_attempted`

For `ntp_action: verify`:

* Managed configuration matches → `status: ok`, `outcome: compliant`
* Managed configuration differs → `status: ok`, `outcome: noncompliant`

A successful read-only verify operation that discovers NTP drift is not an execution failure.

## Operational State

Operational synchronization should be represented separately from configuration compliance where the existing result contract allows it.

Do not make these states synonymous:

* Configured correctly.
* Reachable NTP association.
* Fully synchronized NTP clock.

A device can have compliant configuration while operational synchronization is temporarily unavailable.

Do not invent new shared result-contract fields without first determining whether the existing contract supports the required evidence.

If new shared fields would be required, stop and propose the contract change before modifying `result_contract`.

---

# State Evidence

`previous_state` should represent relevant managed NTP state observed before potential mutation.

`resulting_state` should represent relevant managed NTP state observed after a mutation attempt.

Requirements:

* Omit secret material.
* Omit unrelated NTP configuration.
* Omit `resulting_state` for a pure verify action unless established repository semantics require otherwise.
* Do not include raw authentication-key secrets.
* Represent known absence distinctly from unknown state.
* Do not claim final state when post-change gathering failed.

---

# Outcome Semantics

Reuse existing domain outcome terminology where appropriate.

Potential outcomes include:

* `compliant`
* `noncompliant`
* `provisioned`
* `remediated`
* `blocked`
* `unverified`

Definitions:

### `compliant`

Managed NTP configuration satisfies requested intent.

### `noncompliant`

A successful read-only verification determined that managed NTP configuration differs from requested intent.

### `provisioned`

Required managed NTP configuration was absent and was successfully created and verified.

### `remediated`

Existing managed NTP configuration contained drift and was successfully corrected and verified.

### `blocked`

Requested intent was valid but a known platform, ownership, or safety condition prevented mutation.

### `unverified`

A mutation may have occurred, but resulting configuration state could not be conclusively determined after required verification and bounded recovery.

Operational synchronization state must not incorrectly convert otherwise known configuration state into a misleading provisioning/remediation outcome.

---

# CML Test Requirements

The role will be tested against the IOS-XE CML lab.

Maintain reusable test inputs under `ansible/tests/ntp/`.

Follow the same scenario-first test organization used by the VLAN role.

Tests should be:

* Repeatable.
* Reviewable.
* Safe for lab execution.
* Runnable through documented commands.
* Independent where practical.
* Explicit about required starting device state.
* Free of production credentials and secrets.

Because `ntp_auth_key` is secret material, do not commit real authentication secrets to fixture files.

Use an appropriate lab-safe secret-injection mechanism consistent with repository practices.

---

# Test Input Requirements

* Store non-secret test inputs in YAML files.
* Each test file represents one clear scenario.
* Test inputs should be runnable with the NTP management playbook using `--extra-vars @<file>` where practical.
* Do not rely exclusively on manually entered variables for input-validation testing.
* Document expected behavior for every scenario.
* Include positive and negative cases.
* Include idempotency tests.
* Include check-mode cases where supported.
* Include operational synchronization cases.
* Include failure and recovery cases that can reasonably be reproduced.
* Scenarios requiring connection failure simulation or other transport behavior may use integration or simulated tests rather than normal YAML intent fixtures.

---

# Minimum Test Coverage

## Provisioning

Test at least:

1. Configure one authenticated NTP server on an otherwise unconfigured device.
2. Configure multiple authenticated NTP servers.
3. Configure requested NTP source interface.
4. Enable NTP authentication.
5. Configure required authentication key.
6. Configure trusted key.
7. Associate managed servers with requested key.
8. Run configuration when all managed state already exists.
9. Run configuration when only some managed state exists.

---

## Remediation

Test at least:

1. NTP authentication disabled.
2. Authentication key missing.
3. Trusted key missing.
4. One managed NTP server missing.
5. Multiple servers requested and one missing.
6. Managed server configured without key association.
7. Managed server associated with wrong managed key.
8. Wrong source interface.
9. Supported managed authentication algorithm differs from requested intent.
10. Partial managed configuration requiring multiple corrections.

Verify that only required changes are made.

---

## Existing Unmanaged Configuration

Test at least:

1. A server that is not in `ntp_servers` exists, and the role removes it.
2. Additional authentication key exists.
3. Additional trusted key exists.
4. Unrelated NTP configuration exists.
5. Managed configuration converges while unrelated configuration remains unchanged.
6. Requested key ID conflicts with configuration outside safe role ownership.

The role must not delete or overwrite unrelated NTP configuration other than servers outside `ntp_servers`.

---

## Input Validation

Test at least:

1. Missing `ntp_action`.
2. Invalid `ntp_action`.
3. Missing `ntp_servers`.
4. `ntp_servers` wrong type.
5. Empty `ntp_servers`.
6. Invalid NTP server address.
7. Duplicate NTP server.
8. Missing `ntp_key_id`.
9. Invalid `ntp_key_id` type.
10. Key ID below supported range.
11. Key ID above supported range.
12. Missing `ntp_auth_algorithm`.
13. Unsupported `ntp_auth_algorithm`.
14. Missing `ntp_auth_key`.
15. Empty `ntp_auth_key`.
16. Authentication key violating known algorithm-specific requirements.
17. Missing `ntp_source_interface`.
18. Invalid or empty source interface input.
19. Source interface does not exist.
20. Unsupported IOS-XE authentication algorithm.
21. Conflicting or unsafe existing key configuration.

Invalid input must fail before mutation.

Where validation does not require device state, validate before device contact.

---

## Configuration Compliance

Test at least:

1. All managed configuration matches.
2. Authentication enabled but key missing.
3. Key exists but is not trusted.
4. Server exists but key association is missing.
5. Source interface differs.
6. One of multiple servers is absent.
7. An additional server outside `ntp_servers` exists. The result is noncompliant and verify makes no change.

Verify operations must make no changes.

---

## Operational Verification

Test at least:

1. Device synchronized to the only configured managed NTP server.
2. Device synchronized to one of multiple approved managed servers.
3. Managed servers configured but synchronization has not yet completed.
4. Managed server reachable but not selected as current peer.
5. One managed server unavailable while another provides synchronization.
6. No managed NTP server is reachable.
7. Authentication failure prevents successful synchronization.
8. Device reports unsynchronized state.
9. Operational show command fails.
10. Configuration is compliant but operational synchronization is unavailable.

Do not require every configured server to be the selected synchronization source.

---

## Idempotency

Test at least:

1. Run identical single-server configuration twice.
2. Run identical multi-server configuration twice.
3. Run identical source-interface intent twice.
4. Run identical authentication intent twice.
5. Run identical complete NTP intent twice.

After successful convergence, the second execution must report:

```text
changed = false
```

---

## Check Mode

Where supported and reliable, test:

1. Configuration change would be required.
2. Configuration already compliant.
3. Partial remediation would be required.
4. Multiple servers require configuration.
5. Unsupported or invalid input still fails validation.
6. No real device configuration occurs.
7. Predicted configuration is not reported as verified convergence.

Document any pinned-module limitations discovered during check-mode testing.

---

## Failure Handling

Test where practical:

1. Authentication failure to device.
2. Authorization failure.
3. Unreachable device.
4. Connection loss before gather completes.
5. Connection loss before configuration.
6. Connection loss after configuration attempt.
7. Post-change configuration verification failure.
8. Required gathered NTP state unavailable.
9. Required interface state unavailable.
10. Recovery succeeds after a post-mutation connection failure.
11. State remains indeterminate after bounded recovery.
12. Operational NTP command cannot be executed.
13. Module reports success but re-gathered configuration does not match intent.

Do not duplicate the entire shared `result_contract` failure-contract test suite if those behaviors are already comprehensively tested there.

Test NTP-specific integration with the shared contract.

---

# CML Lab Preparation

Before executing role tests, document the minimum CML prerequisites.

Determine and document:

* IOS-XE image/version.
* Device under test.
* Management connectivity.
* NTP server reachability.
* NTP server implementation used in the lab.
* Authentication algorithm supported by both server and IOS-XE.
* Authentication key configuration required on the lab NTP server.
* Source interface used by the IOS-XE node.
* Routing required between IOS-XE and NTP server.
* Any CML-specific limitations.

The NTP server itself may be represented by an appropriate CML node or reachable lab service.

Do not treat Internet NTP servers as a testing dependency.

The CML test environment must remain reproducible without relying on public Internet access.

---

# Documentation Requirements

Document:

* Supported inputs.
* Required inputs.
* Supported actions.
* Authentication behavior.
* Supported authentication algorithms.
* Supported IOS-XE/CML limitations.
* Source-interface behavior.
* Role ownership.
* Server list behaviour: `ntp_servers` is authoritative. Preservation of other unmanaged NTP configuration.
* Configuration verification.
* Operational synchronization verification.
* Check-mode behavior.
* Secret handling.
* Test scenarios.
* Commands required for repeatable CML testing.

Follow existing repository documentation conventions.

Keep documentation minimal and practical.

Do not duplicate generic repository rules already defined in the project rules unless the NTP role needs a more specific rule.

---

# Development Guardrails

* Plan before implementing this role.
* Inspect the VLAN role before designing the NTP implementation.
* Follow established repository conventions unless NTP requires different behavior.
* Do not blindly copy VLAN logic where the underlying NTP behavior differs.
* Implement only the functionality in current scope.
* Do not add NTP removal until explicitly designed.
* Do not create speculative abstractions.
* Do not create custom modules or plugins.
* Prefer native Ansible and `cisco.ios` functionality.
* Use FQCNs.
* Preserve idempotency.
* Fail safely when required state is unknown.
* Keep NTP-specific policy in the NTP role.
* Keep shared result-contract behavior in `result_contract`.
* Avoid role-to-role dependencies.
* Treat the role as independently usable.
* Do not modify `ansible.cfg`, `galaxy.yml`, or `requirements.yml` without explicit user approval.
* Do not make implementation changes directly on `main`.
* Follow the repository feature-branch policy before writing code.
* Do not commit secrets.
* Do not expose NTP authentication keys.
* Do not claim support for behavior that has not been tested.
* Do not assume newer `cisco.ios` behavior applies to the pinned collection.
* Validate all behavior against the actual CML IOS-XE image and pinned collection versions.
* Preserve existing public interfaces and repository conventions unless a change is explicitly approved.

---

# Implementation Planning Requirements

Before writing the role, produce a plan containing:

1. Existing VLAN patterns that will be reused.
2. Existing VLAN patterns that should not be reused for NTP.
3. Proposed NTP public variables.
4. Proposed role directory structure.
5. Proposed lifecycle task files.
6. Exact pinned-module capabilities discovered.
7. Actual CML IOS-XE NTP capabilities discovered.
8. Authentication algorithms that can be supported and tested.
9. State-gathering approach.
10. Desired-state representation.
11. Evaluation logic.
12. Mutation strategy.
13. Configuration verification approach.
14. Operational synchronization verification approach.
15. Secret-handling approach.
16. Key-conflict safety behavior.
17. Check-mode behavior.
18. Capability-result mapping.
19. Complete test-scenario matrix.
20. CML prerequisites and required topology/services.

Do not modify implementation files until the design has been reviewed and established.
