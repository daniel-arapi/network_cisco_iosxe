# VLAN Role Requirements

> Behavior requirements for the `vlan` role. This is the authoritative specification. The role guide is [ansible/roles/vlan/README.md](../../ansible/roles/vlan/README.md) and the test record is [docs/testing/vlan.md](../testing/vlan.md). Moved from the project rules into Git on 2026-11-09.

## Current Scope

The VLAN capability currently supports:

* Create VLANs.
* Modify explicitly managed VLAN attributes.
* Delete VLANs.
* Verify VLAN state.
* Prevent VLAN deletion when the requested VLAN has a supported configured Layer 2 dependency.

Current deletion dependency checks are limited to:

* Access interfaces configured with the requested VLAN as their access VLAN.
* Trunk interfaces whose configured allowed VLAN set includes the requested VLAN.

The absence of a supported dependency permits deletion but does not prove that no other configuration on the device references the VLAN.

VTP safety and additional VLAN dependency types remain outside the current scope unless explicitly moved into scope.

## Inputs

* `vlan_id` is required.
* `vlan_name` is optional.
* `vlan_action` is required and must be one of: `create`, `delete`, or `verify`.
* `create` means the desired VLAN state is `present`.
* `delete` means the desired VLAN state is `absent`.
* `verify` performs validation, gathering, and evaluation without applying configuration changes.
* Do not rename or replace the existing `vlan_action` public interface unless explicitly requested.
* Validate all supplied inputs before making configuration changes.
* Reject duplicate or conflicting VLAN intent.

## VLAN ID

* `vlan_id` must be an integer between `1` and `4094`.
* VLAN 0: Reserved and not configurable.
* VLAN 1: Protected default VLAN. Do not modify or delete.
* VLANs 1002-1005: Cisco-reserved legacy VLANs. Do not modify or delete.
* VLAN 4095: Reserved and not configurable.
* Account for normal-range and extended-range VLAN behavior where relevant.
* Reject invalid, protected, or reserved VLAN IDs before making configuration changes.

## VLAN Name

* `vlan_name` is optional.
* If omitted for an existing VLAN, preserve the existing VLAN name and treat the name as unmanaged.
* Do not interpret an omitted `vlan_name` as an empty value or a request to reset the name.
* If creating a VLAN without `vlan_name`, create only the VLAN and accept the platform-assigned/default naming behavior.
* If provided, `vlan_name` must be a string between 1 and 32 characters.
* Validate the name against restrictions of the supported IOS-XE and `cisco.ios` versions.
* Reject an invalid VLAN name before making configuration changes.
* If the provided name matches the current name, make no change to the name.
* If the provided name differs from the current name, update it and report `changed = true`.

## VLAN Name Character Restrictions

When validating `vlan_name`, enforce a conservative and predictable naming policy.

Allowed characters:

* Uppercase letters: `A-Z`
* Lowercase letters: `a-z`
* Numbers: `0-9`
* Hyphen: `-`
* Underscore: `_`

Use the following validation pattern:

`^[A-Za-z0-9_-]+$`

Reject VLAN names containing spaces, whitespace, control characters, or special characters outside this allowed set.

Treat this as the project's VLAN naming policy rather than a claim about every VLAN name that Cisco IOS-XE may technically accept.

Do not broaden the allowed character set without an explicit requirement.

## Validate

* Validate required inputs.
* Validate data types.
* Validate ranges and allowed values.
* Validate required and conflicting variable combinations.
* Validate protected and reserved VLAN restrictions.
* Validate platform-specific constraints.
* Perform all validation that does not require device state before configuration changes.
* Fail with a clear, actionable error when validation fails.
* Make no configuration changes after validation failure.

## Gather

Gather only the device state required to safely evaluate the requested operation.

At minimum, gather:

* Current VLAN state.
* Relevant VLAN attributes managed by the role.
* Required access-interface and trunk dependency state when removal is requested.

Requirements:

* Distinguish confirmed absence from unknown or incomplete state.
* Never interpret unknown state as absent state.
* If required state cannot be reliably determined, fail without making changes.
* Do not gather unrelated device state unless required for safety or verification.

## VLAN Removal Dependency Checks

For VLAN removal, check dependencies that can be reliably determined on the supported IOS-XE platform.

### Required Initial Checks

At minimum, check:

* Access interfaces configured with the requested VLAN as their access VLAN.
* Trunk interfaces whose configured allowed VLAN set includes the requested VLAN.

For trunk dependencies:

* Evaluate the configured allowed VLAN set.
* Correctly account for individual VLANs and VLAN ranges.
* Treat confirmed membership in the configured allowed VLAN set as a dependency.
* Do not require proof that the VLAN is actively forwarding traffic on the trunk.

General requirements:

* Treat any confirmed dependency as a reason to block VLAN removal.
* If required dependency state cannot be reliably determined, fail without making changes rather than assuming no dependency exists.
* Dependency discovery is read-only.
* Do not automatically modify or remove dependencies.

### Future Dependency Checks

The following dependency types are intentionally outside the current implementation scope but must remain documented for future evaluation:

* VTP safety and propagation.
* SVI dependencies.
* Voice VLAN assignments.
* Private VLAN relationships.
* SPAN/RSPAN configuration.
* EVPN/VXLAN mappings.
* Service instances.
* Ethernet Virtual Circuits (EVCs).
* Bridge domains.
* Authentication configuration referencing the VLAN.
* 802.1X or dynamic VLAN assignment configuration.
* Policy-based VLAN references.
* Other platform-specific features that explicitly reference the VLAN.

Future dependency checks should only be implemented when:

* The dependency can be reliably discovered on the supported IOS-XE platform.
* The required device state can be gathered deterministically.
* The implementation can be tested against supported IOS-XE versions.
* Appropriate automated and CML test scenarios exist.
* Failure to determine the dependency state results in safe behavior.

Do not claim comprehensive dependency discovery for dependency types that have not been explicitly implemented and tested.

## Evaluate

Compare current state with desired state and determine the required action.

* VLAN absent + desired `present` → `provisioning required`
* VLAN present + managed attributes match → `compliant`
* VLAN present + managed attributes differ → `remediation required`
* VLAN present + desired `absent` + no supported dependency → `removal required`
* VLAN present + desired `absent` + supported dependency → `blocked`
* VLAN absent + desired `absent` → `compliant`
* Required state cannot be determined → execution failure

Definitions:

* `blocked` means the requested intent is valid, but a known device dependency or implemented safety policy prevents the operation.
* A blocked operation must make no configuration changes and must report why it was blocked.
* Failure to obtain state required to make a safety decision is an execution failure, not `blocked`.

Only evaluate attributes explicitly managed by the requested intent.

Do not make configuration changes during evaluation.

## Role Ownership

The VLAN management role owns only:

* VLAN existence for the requested `vlan_id`.
* VLAN name when `vlan_name` is explicitly provided.

The role may inspect other configuration for dependency, validation, safety, and verification purposes but must not modify that configuration.

## Apply

* Apply only changes required for convergence.
* Prefer the appropriate `cisco.ios` resource module where it can reliably perform the required operation.
* Preserve idempotency.
* Preserve attributes outside the role's ownership.
* Treat omitted optional attributes as unmanaged.
* Do not make unrelated configuration changes.
* Do not automatically modify dependent interfaces, trunks, or other resources.
* Do not automatically retry rejected, invalid, or incomplete configuration commands.
* Do not automatically repeat a mutation when it is unknown whether the previous attempt reached the device.
* Do not overwrite unrelated configuration changes made by another engineer or automation process.
* Do not force functionality into a `cisco.ios` resource module when that functionality is not meaningfully supported by the module.

## Safe Removal

Treat VLAN removal as a destructive operation requiring additional safety checks.

Before removing a VLAN:

* Confirm the VLAN exists.
* Confirm required dependency discovery completed successfully.
* Check supported access-interface and trunk dependencies.
* Confirm the operation can be safely performed within the supported dependency scope.

Abort removal when:

* The VLAN is protected or reserved.
* A supported dependency exists.
* Required dependency state cannot be gathered or reliably interpreted.
* The operation cannot be determined to be safe within the supported dependency scope.

When a known dependency blocks removal:

* Make no configuration changes.
* Do not automatically remove dependencies.
* Report `changed: false`.
* Report capability outcome `blocked`.
* Report verification `not_attempted`.
* Report affected resources where known.

Failure to gather or interpret required dependency state is an execution failure, not a `blocked` outcome.

Example:

`VLAN 100 is currently in use. Removal aborted.`

## VTP Safety

VTP safety and propagation analysis are outside the current implementation scope.

When VTP safety is explicitly moved into scope:

* Determine whether the requested VLAN operation could propagate through VTP.
* Treat VTP server mode as a potential multi-device blast-radius condition.
* If the requested operation can propagate through VTP, abort unless propagation is explicitly permitted by role policy.
* If VTP state cannot be reliably determined for an operation that may propagate, abort without making changes.
* Do not assume a VLAN operation affects only the target switch.

## Verify

After every successful create, modify, remediate, or remove operation:

* After every successful `create` or `delete` operation, automatically verify the resulting state.
* This automatic verification is part of the role lifecycle and is separate from the user-requested `vlan_action: verify` operation.
* Re-gather the relevant VLAN state.
* Compare resulting state with desired state.
* Verify only attributes managed by the requested intent.
* Confirm creation or modification produced the requested configuration.
* Confirm removal resulted in verified absence.
* Report convergence only when verification succeeds.
* Fail verification when resulting state does not match desired state.
* Do not rely solely on the configuration module reporting success.

If verification cannot be completed:

* Treat the result as unverified.
* Do not report successful convergence.
* Preserve enough information to determine what operation was attempted.

## Idempotency and Change Reporting

* Created → `changed = true`
* Modified or remediated → `changed = true`
* Removed → `changed = true`
* Already compliant → `changed = false`
* Already absent when removal requested → `changed = false`
* Second identical run after convergence → `changed = false`

Never report `changed = true` solely because a configuration task executed.

## Check Mode

When `--check` is supported and reliable:

* Do not modify the device.
* Report whether a change would be required.
* Treat `changed` as a predicted change.
* Do not perform verification that assumes the predicted configuration was applied.
* Do not report check-mode results as verified convergence.

## Authentication and Authorization

* Do not make configuration changes when authentication or authorization fails.
* Preserve useful underlying Ansible or IOS-XE errors.
* Do not assume every privilege failure is caused by a missing enable password.
* Never expose passwords, secrets, tokens, or other credentials.

## Connection Failures

- Preserve Ansible's native host status for connection and execution failures.
- Do not reclassify `failed` as `unreachable` based on error-message parsing.
- A connection failure must never be reported as successfully changed or converged.
* Do not report an unreachable host as successfully changed or converged.
* Allow unaffected hosts to continue unless explicitly configured otherwise.
* If a connection or read operation fails before mutation, wait 10 seconds before retrying.
* After reconnecting, re-gather required state before deciding whether to mutate.
* Do not reuse stale state after a connection failure.
* Keep retries bounded.

Retries are intentionally uniform: the implementation does not distinguish a transient
failure (e.g. a network blip, worth retrying) from a deterministic one (e.g. wrong
credentials, which will never succeed no matter how many times it is retried). The pinned
`ansible.netcommon` execution path (its "dexec" fast path, `import_modules`) collapses every
connection/execution failure - auth rejection, timeout, refused connection - into plain
message text before it reaches this role's tasks; no structured error type survives to
branch on. Distinguishing retryable from non-retryable failures would require parsing that
message text, which is the same volatile, version-coupled anti-pattern already rejected
above for `unreachable` classification. The bounded cost (at most `retries` x `delay`
seconds) on an already-rare failure path was judged not worth that fragility. Left as a
known, accepted limitation rather than worked around.

## Indeterminate Results

A lost connection after a configuration attempt does not prove whether the change succeeded or failed.

When the result is indeterminate:

* Do not assume the device remained unchanged.
* Do not automatically repeat the mutation.
* Do not report successful convergence.
* Wait 10 seconds before attempting recovery.
* Re-establish connectivity and gather current state when possible.
* Verify resulting state before determining the final outcome.
* Report the result as `unverified` if state still cannot be determined after bounded recovery attempts.

## Concurrent Changes

* Assume another engineer or automation system may modify the device between gather and apply.
* Apply only explicitly managed attributes.
* Avoid replacing complete configuration structures when a narrower change is sufficient.
* Do not overwrite unrelated configuration.
* Re-gather state before destructive or high-impact operations when necessary.

## Multi-Device Execution

* Track each host independently.
* Do not allow one host's state or result to incorrectly affect another host.
* Preserve standard Ansible statuses such as `ok`, `changed`, `failed`, `unreachable`, and `skipped`.
* Continue processing unaffected hosts unless the playbook explicitly requires otherwise.
* Prefer Ansible's native play recap for execution summaries.

## Logging and Evidence

Where persistent execution evidence is required, record:

* Timestamp.
* Host.
* Requested operation.
* VLAN ID.
* Previous relevant state.
* Change status.
* Verification status.
* Warnings.
* Errors.

Requirements:

* Never log credentials or secrets.
* Do not expose unrelated sensitive configuration.
* Prefer native Ansible reporting and logging where sufficient.

## Test Scenarios

Maintain reusable test input files under `ansible/tests/vlan/` for every supported VLAN scenario and important edge case.

Failure or transport scenarios that cannot be represented as input files require an appropriate simulated or integration test instead.

### Test Input Requirements

* Store test inputs in YAML files.
* Each test file must represent one clear scenario.
* Test inputs must be runnable with the VLAN management playbook using `--extra-vars @<file>`.
* Do not rely only on manually entered CLI variables for validation testing.
* Keep expected behavior documented alongside each scenario.
* Include both positive and negative test cases.
* Include idempotency tests where the same intent is executed more than once.
* Include destructive-operation safety tests.
* Include check-mode test scenarios where supported.
* Test files must be suitable for peer review and repeatable execution.
* Test data must not contain production credentials, secrets, or sensitive device information.

### Minimum Test Coverage

Include test scenarios for at least:

#### Provisioning

* Create VLAN without a name.
* Create VLAN with a name.
* VLAN already exists.
* VLAN already exists with matching name.
* VLAN exists with a different managed name.

#### Removal

* Remove existing unused VLAN.
* Remove VLAN that is already absent.
* Attempt removal with an access-interface dependency.
* Attempt removal with a trunk dependency.
* Attempt removal when access-interface state cannot be determined.
* Attempt removal when trunk state cannot be determined.

#### Input Validation

* Missing `vlan_id`.
* Non-integer `vlan_id`.
* VLAN ID below supported range.
* VLAN ID above supported range.
* VLAN 0.
* VLAN 1.
* VLANs 1002-1005.
* VLAN 4095.
* Invalid desired state.
* Invalid VLAN name.
* VLAN name exceeding supported length.
* Duplicate or conflicting intent.

#### Idempotency

* Run identical `present` intent twice.
* Run identical named VLAN intent twice.
* Run identical `absent` intent twice.

The second execution after successful convergence must report `changed = false`.

#### Failure Handling

* Authentication failure.
* Authorization failure.
* Unreachable device.
* Connection loss before configuration.
* Connection loss after configuration attempt.
* Verification failure.
* Required gathered state unavailable.
* Recovery succeeds after a post-mutation connection failure.
* State remains indeterminate after bounded recovery attempts.

#### Check Mode

* Change would be required.
* No change would be required.
* Delete blocked by an access-interface dependency.
* Delete blocked by a trunk dependency.

### Future Test Coverage

When a future dependency check is implemented, add corresponding test inputs and expected results before considering that dependency supported.

Future tests should eventually cover:

* VTP safety and propagation.
* SVI dependencies.
* Voice VLAN dependencies.
* Private VLAN dependencies.
* SPAN/RSPAN dependencies.
* EVPN/VXLAN dependencies.
* Service instance/EVC dependencies.
* Bridge-domain dependencies.
* Authentication and 802.1X VLAN references.
* Policy-based VLAN references.
* Other platform-specific VLAN dependencies added to the supported scope.

---

## Initial Result Contract Semantics

The VLAN role must construct `capability_result` using the result contract.

### Verification

`verification` means whether the final observed state satisfies requested intent:

* `passed`: observed state satisfies requested intent.
* `failed`: observed state does not satisfy requested intent.
* `not_attempted`: verification could not or did not occur.

For `vlan_action: verify`:

* Matching state → `status: ok`, `outcome: compliant`, `verification: passed`.
* Mismatching state → `status: ok`, `outcome: noncompliant`, `verification: failed`.

A successful verify action that discovers noncompliance is not an execution failure.

A blocked deletion uses `verification: not_attempted`.

### State Evidence

* `previous_state` represents relevant state observed before any potential mutation.
* `resulting_state` represents relevant state observed after a mutation was attempted.
* Omit `resulting_state` for a pure `verify` action.
* Omit `resulting_state` for an already-compliant `create` action where no mutation occurred.
* An empty state mapping may represent confirmed VLAN absence when interpreted with the corresponding outcome and verification fields.

### Outcome Semantics

Use domain outcomes such as:

* `compliant`
* `noncompliant`
* `provisioned`
* `remediated`
* `removed`
* `blocked`
* `unverified`

`blocked` means the request itself is valid, but a known device dependency or implemented safety policy prevents the operation.

Invalid user input or inability to obtain state required for a safety decision is not a `blocked` outcome.

`unverified` means a mutation may have occurred, but the resulting state could not be determined after required verification and bounded recovery attempts.

---

## Development Guardrails

* Implement only the functionality in the current development scope.
* Current development scope includes `create`, `delete`, and `verify`.
* Current deletion dependency safety is limited to configured access-interface and trunk allowed-VLAN dependencies.
* Treat VTP and additional dependency types documented above as future requirements until explicitly moved into current scope.
* Prefer native Ansible and `cisco.ios` functionality over custom implementations.
* Keep VLAN-specific policy in this role.
* Keep shared mechanisms and contracts in `result_contract`.
* Do not duplicate the full `result_contract` contract-validator test suite in VLAN tests.
* Do not add abstractions without a demonstrated reuse requirement.
* Do not build custom recovery, reporting, persistence, or orchestration frameworks unless explicitly required.
* Preserve idempotency and fail safely when required state cannot be determined.
