# result_contract role

Checks that `capability_result` has the required keys and allowed values. It runs after a capability role, such as `vlan`, in the same playbook. It fails the play when the result is malformed.

## Capabilities

Read this list to see what the role can do. Marks: `[x]` ran offline on 2026-11-06 (`tests/result_contract/test_validate_result_contract.yml`, 18 negative cases rejected as expected), `[ ]` not supported.

- [x] Accept a minimal valid `capability_result`.
- [x] Accept a fully populated valid `capability_result`.
- [x] Reject an undefined result, or a result that is not a mapping.
- [x] Reject missing required keys and unknown keys.
- [x] Reject an invalid `status`, `execution_mode` or `verification`.
- [x] Reject an invalid `host`, `capability`, `requested_action` or `outcome` string.
- [x] Reject a malformed timestamp.
- [x] Reject `warnings` or `errors` that are not lists of strings.
- [x] Reject `previous_state` or `resulting_state` that is not a mapping.
- [ ] Redact, record or save results. The role only checks the shape. Allowed values are in `vars/main.yml`.
- [ ] Judge whether an `outcome` is right for the action. It accepts any non-empty string.

The checks run only when something is wrong, so a valid result shows these tasks as skipped.

## Inputs

None. It reads the `capability_result` fact set by the previous role.

## Usage

Place it after the capability role in `playbooks/vlan.yml`. It must come after, because it reads the fact that role sets.

The test suite runs offline on localhost. See [docs/testing/result_contract.md](../../../docs/testing/result_contract.md).
