# Development rules for this collection

- Run read-only commands and `--check` runs freely.
- Ask before any apply, any change to a device, or any lab redeploy.
- Check mode runs before apply. Never report check mode as a verified change.
- Every role proves idempotency: a second apply with the same input reports `changed=0`.
- Every role validates its inputs before it changes anything.
- Preserve unmanaged config. Compare before and after.
- Prefer Ansible resource modules. Use `ios_config` only where no resource module supports the setting.
- Keep Python out unless Ansible cannot do the job.
- Never write credentials, tokens, or real hostnames into the repo. Use variables.
- Report only results that came back. Never record a test as passed without its output.

## Scope is the contract

- Before building or changing a role, read `docs/<role>/scope.md`. Build only what its "In scope" section lists.
- Stop and ask before anything under "Out of scope" or "Open decisions".
- The `arp_inspection` role is not scoped. Do not build it.
- Keep scope files generic: no client names, no ticket IDs, no real hostnames.
