schema: chimera-project

# Aero Classified Networks - Cisco IOS XE Automation v1.2.1

This collection automates network operations on Cisco IOS XE devices.

## Table of Contents

1. [About The Project](#about-the-project)
2. [Supported Deployment Models](#supported-deployment-models)
3. [Prerequisites](#prerequisites)
   - [Required 1LM Roles](#required-1lm-roles)
   - [Group Variables](#group-variables)
4. [Deployment & Setup](#deployment--setup)
   - [Step 1: Clone or Install the Project](#step-1-clone-or-install-the-project)
   - [Step 2: Install Dependencies & Required Roles](#step-2-install-dependencies--required-roles)
   - [Step 3: Configure Inventory & Host/Group Variables](#step-3-configure-inventory--hostgroup-variables)
   - [Step 4: Configure Secrets & Vault](#step-4-configure-secrets--vault)
5. [Documentation](#documentation)
6. [Roles](#roles)
7. [Documentation Map](#documentation-map)
8. [Road Map](#road-map)
9. [Risk Acceptance](#risk-acceptance)
10. [Changelog](#changelog)
11. [Contact](#contact)

## About The Project

This project is used to automate Cisco IOS XE networking devices in classified environments. It can be deployed as a modular component and configured via variables to target an array of functions on those devices, including compliance checking and remediation.

**Key Features:**

- Automated L2S STIG checks and remediation plays for Cisco IOS XE switches and routers.
- Hardening routines: Removal of legacy services, secure cryptographic protocol enforcement, and automated Splunk logging configuration.
- Support for air-gapped classified environment operations using local control nodes.

[Back to top](#table-of-contents)

## Supported Deployment Models

| Deployment Type | Support Status | Notes |
|---|---|---|
| Standalone Ansible Controller (CLI) | Supported | Primary operational model. Executed via standard control node CLI. |
| AWX / Ansible Automation Platform (AAP) | Unsupported | Controller-only support in current release; template mapping pending. |
| Containerized / Execution Environments (EE) | Unsupported | Direct execution from container images is not currently packaged. |
| CI/CD Pipeline Runners | Unsupported | Automated non-interactive runner support is planned for future milestones. |

> **Note:** Currently, all playbooks must be executed from a dedicated, bare-metal or VM-based Standalone Ansible Controller having network reachability to targeted device management planes.

[Back to top](#table-of-contents)

## Prerequisites

This modular collection can be downloaded to an Ansible controller in classified environments and used to automate routine Cisco IOS XE operations. The Ansible controller node must meet the following baseline requirements:

- **Operating System:** RHEL 8/9 or equivalent air-gapped hardened baseline.
- **Core Dependencies:**
  - Python 3.9+
  - Ansible Core >= 2.15.0
  - `cisco.ios` Ansible collection
  - `ansible.netcommon` Ansible collection
- **Network Access:** SSH (TCP/22) permitted from the controller to device management interfaces (OOBM/VRF).

### Required 1LM Roles

The following common roles from the ARK codebase are required for this project:

| Role | Purpose | Link |
|---|---|---|
| 1LM Ansible Vault Resolver | Uses 1LM Format to retrieve secrets from Ansible Vault | [secret_resolver_ansible_vault](https://gitlab.us.lmco.com/1lm/collections/onelm.adapters/-/tree/main/roles/secret_resolver_ansible_vault) |

### Group Variables

This project uses various group variables defined in `inventory/group_vars/all/all.yml` for authenticating to inventoried devices. Furthermore, it uses role-specific variables located at both `roles/<yourrolehere>/vars/main.yml` and `roles/<yourrolehere>/defaults/main.yml` to power each individual role and target the system towards specific configurations and actions.

For a comprehensive list of all group variables, their purposes, and which roles use them, refer to the Group Variables Documentation.

[Back to top](#table-of-contents)

## Deployment & Setup

### Step 1: Clone or Install the Project

Deploy the project repository onto your standalone Ansible controller:

```bash
# Clone via internal Git server (or extract provided air-gap archive)
git clone <INTERNAL_GITLAB_REPOSITORY_URL>
cd network_cisco_iosxe
```

To successfully clone the repository, you need a personal access token (PAT) with `read_repository` permissions on the 1LM GitLab instance. This can be found by going to **Preferences > Access > Personal access tokens** and then selecting **Generate token**.

Alternatively, if building and installing as an Ansible collection artifact:

```bash
ansible-galaxy collection build
ansible-galaxy collection install aero-cisco_ios_xe-1.0.0.tar.gz -p ./collections
```

### Step 2: Install Dependencies & Required Roles

Install all required internal and third-party dependencies from your local directory or internal mirror:

```bash
ansible-galaxy collection install -r requirements.yml
```

To successfully install collections, you need the personal access token mentioned in the clone step. Insert that PAT in the format shown in `requirements.yml` and run the command above.

### Step 3: Configure Inventory & Host/Group Variables

1. Define target devices inside your inventory file (`inventory/hosts.ini`):

```ini
[cisco_switches]
sw01 ansible_host=""
sw02 ansible_host=""

[cisco_switches:vars]
ansible_connection=network_cli
ansible_network_os=cisco.ios.ios
ansible_become=true
ansible_become_method=enable
ansible_user={{ vault_ansible_username }}
ansible_password={{ vault_ansible_password }}
```

2. Adjust default variables in `inventory/group_vars/all/all.yml` or specific group files (e.g., `group_vars/cisco_switches.yml`):

| Variable | Type | Required | Description |
|---|---|---|---|
| `control_tier` | String | Yes | Operational tier of the run (e.g., `standard`, `disruptive`). If set to `disruptive`, the four change management parameters below are mandatory. |
| `change_id` | String | Conditional | Approved Change Management / Ticket ID (e.g., `CHG0012345`). Mandatory if `control_tier: "disruptive"`. |
| `change_window` | String | Conditional | Approved timeframe for execution (e.g., `2026-10-15T02:00Z/04:00Z`). Mandatory if `control_tier: "disruptive"`. |
| `ack_disruptive_controls` | Boolean | Conditional | Explicit confirmation (`true` / `false`) acknowledging disruptive changes. Mandatory if `control_tier: "disruptive"`. |
| `change_owner` | String | Conditional | Identity or email of the engineer executing the change. Mandatory if `control_tier: "disruptive"`. |
| `autonomous_reload_timer` | String / Integer | No | Fallback reload timer (in minutes) configured on the target device prior to disruptive tasks to prevent lockout if connectivity is severed. |

For a comprehensive list of all group variables, their purposes, and which roles use them, refer to the Group Variables Documentation.

### Step 4: Configure Secrets & Vault

Device administrative credentials and TACACS/local secrets must be encrypted via Ansible Vault:

```bash
# Create or update your encrypted secrets file
ansible-vault edit inventory/group_vars/all/vault.yml
```

Ensure your `vault.yml` includes the variables required by the playbook:

```yaml
vault_ansible_username: ""
vault_ansible_password: ""
```

[Back to top](#table-of-contents)

## Documentation

Additional documentation is available to help you understand, deploy, and troubleshoot Cisco IOS XE automation playbooks.

### Architecture Overview

The Architecture Overview identifies repo and collection structure for 1LM network automation playbooks. It also provides information about standard features found in Network Automation playbooks. This includes, but is not necessarily limited to, management controls, automated/manual rollback, and report generation.

### Playbook Information

In-depth information about each playbook and their features can be found at the following locations:

- L2S STIG
- Local Account
- Password 9
- Splunk
- Unnecessary Services
- Version

### Troubleshooting

The Troubleshooting Guide can help you resolve common issues with: **COMING SOON**

[Back to top](#table-of-contents)

## Documentation Map

| I want to...                        | Refer to                                        |
| ----------------------------------- | ----------------------------------------------- |
| Understand the collection           | [README.md](README.md)                          |
| Understand the VLAN role            | [ansible/roles/vlan/README.md](ansible/roles/vlan/README.md) |
| Understand the NTP role             | [ansible/roles/ntp/README.md](ansible/roles/ntp/README.md) |
| Understand the architecture         | [docs/architecture/README.md](docs/architecture/README.md) |
| See features and traceability       | [docs/features/README.md](docs/features/README.md) |
| Run or review VLAN tests            | [docs/testing/vlan.md](docs/testing/vlan.md)    |
| Run or review NTP tests             | [docs/testing/ntp.md](docs/testing/ntp.md)      |
| Read the NTP specification          | [docs/ntp/scope.md](docs/ntp/scope.md)          |
| Read the VLAN requirements          | [docs/vlan/requirements.md](docs/vlan/requirements.md) |
| Run or review result-contract tests | [docs/testing/result_contract.md](docs/testing/result_contract.md) |
| Review the lab and rebuild it       | [lab/cml/README.md](lab/cml/README.md)          |

## Roles

Roles live in `ansible/roles/` and are called by short name. Run commands from the `ansible/` directory. Test procedures are in [docs/testing/](docs/testing/README.md).

| Role | Purpose |
| --- | --- |
| `vlan` | Creates and deletes VLANs. Sets the `capability_result` fact. |
| `ntp` | Configures or verifies authenticated NTP servers. Sets the `capability_result` fact. |
| `result_contract` | Validates `capability_result`. Run it after the capability role in the playbook. |

Capability roles produce `capability_result` and never call `result_contract` themselves. The playbook decides how to validate it, so the validator can later become a separate collection or an adapter by changing one playbook line.

## Road Map

- [ ] Increased streamlining features for targeted devices
- [ ] Troubleshooting guide
- [ ] Detailed role guides

[Back to top](#table-of-contents)

## Risk Acceptance

- CHANGELOG is in `/docs` as per QA pipeline, but ansible-lint fails because it expects it in root.
- `meta/runtime.yml` exists but ansible-lint is unable to find it.
- Numerous "line too long" errors in ansible-lint but all code has been tested in lab.
- ansible-lint fails due to `run_once` being used because that may behave differently if strategy is set to `free`; these are controller-focused rollback tasks. **The final risk-mitigation wording is truncated in the screenshot.**

[Back to top](#table-of-contents)

## Changelog

For a detailed history of changes to this project, see the [Changelog](docs/CHANGELOG.md).

[Back to top](#table-of-contents)

## Contact

*Lockheed Martin Proprietary Information*  
Copyright Lockheed Martin Corporation, as an unpublished work.  
All rights reserved.

**Author(s):**

- Lane, Patrick A
- Robles, Johnathan
- Medina, Jonas R

<!-- Reconstruction notes: The complete clone URL was cut off in the screenshot and is represented by a placeholder. The README's embedded logo and personal email addresses were omitted. Documentation links were not visible, so section titles are plain text. The collection archive name is transcribed from the screenshot and may differ from the current Galaxy metadata. -->
