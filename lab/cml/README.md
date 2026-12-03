# CML lab

This folder holds what you need to rebuild the Cisco Modeling Labs (CML) lab and what the automation needs to know about it. The lab holds two virtual switches, one Ubuntu server and an unmanaged switch.

Explanations of the design live in the knowledge base, not here. Lab setup tasks are tracked in Linear.

## Files

| Path | Purpose |
| --- | --- |
| `configs/SW-IOL-L2-01.cfg`, `configs/SW-IOL-L2-02.cfg` | Switch startup configurations. |
| `configs/SW-IOL-L2-01-ntp-datapath.cfg`, `configs/SW-IOL-L2-02-ntp-datapath.cfg` | VLAN, trunk and SVI that carry NTP traffic. Apply to the running configuration. |
| `configs/SRV-INFRA-01-cloud-init.yaml` | Cloud-init configuration for the Ubuntu server. |
| `configs/SW-IOL-L2-01-startup-captured.cfg`, `configs/SW-IOL-L2-02-startup-captured.cfg` | Startup configurations captured from the devices on 2026-11-06, with placeholders. They include the data path and the NTP lines. |
| `configs/SRV-INFRA-01-chrony-lab.conf`, `configs/SRV-INFRA-01-netplan-ntp.yaml` | NTP server side. The netplan file holds the files created on 2026-11-06. |
| `topology.yaml` | CML topology export. **Not yet exported.** Export it from CML and add it here. |

## Login values

The CML Virtual Sandbox uses one lab-only login (user `cisco`, same password and enable secret). The owner allows it in Git (decision of 2026-11-09). The hand-written files `SW-IOL-L2-0x.cfg` and `SRV-INFRA-01-cloud-init.yaml` hold it, so you can paste them into a node as they are. The files captured from the live switches (`*-startup-captured.cfg`) keep the placeholders `<LAB_USERNAME>`, `<LAB_PASSWORD>` and `<LAB_ENABLE_SECRET>`, because the switch stores only a hash. This exception covers the lab login only. The NTP key, every other credential and every production credential stay out of Git. Ansible reads the login and the NTP key from the git-ignored `ansible/inventory/group_vars/cisco_switches/vault.yml`.

## Devices

| Device | Role | Platform | Management address |
| --- | --- | --- | --- |
| SW-IOL-L2-01 | Layer 2 switch | Cisco IOL L2, IOS-XE 17.15.1 | 10.10.20.101/24 |
| SW-IOL-L2-02 | Layer 2 switch | Cisco IOL L2, IOS-XE 17.15.1 (assumed) | 10.10.20.102/24 |
| SRV-INFRA-01 | NTP server (Chrony), planned DNS and syslog | Ubuntu 24.04 | 10.10.20.10/24 |
| Unmanaged switch | Management network | Not applicable | None |
| External connector | VPN access to the lab, bridge mode | Not applicable | 10.10.20.161 |

The management network is 10.10.20.0/24 with default gateway 10.10.20.254. The switches use the management VRF `Mgmt-intf` on `Ethernet0/0`.

## Connections

| Device A | Interface A | Device B | Interface B | Purpose |
| --- | --- | --- | --- | --- |
| Unmanaged switch | Port 1 | SW-IOL-L2-01 | Ethernet0/0 | Management |
| Unmanaged switch | Port 2 | SW-IOL-L2-02 | Ethernet0/0 | Management |
| Unmanaged switch | Port 3 | SRV-INFRA-01 | ens2 | Management |
| SW-IOL-L2-01 | Ethernet0/1 | SW-IOL-L2-02 | Ethernet0/1 | 802.1Q trunk |
| SW-IOL-L2-01 | Ethernet0/3 | SRV-INFRA-01 | ens3 | NTP data path, VLAN 900 |
| SW-IOL-L2-02 | Ethernet0/3 | SRV-INFRA-01 | ens4 | NTP data path, VLAN 901 |
| External connector | Bridge | Unmanaged switch | Port 0 | VPN access |

## NTP data path

| Host | Interface | VLAN | Address |
| --- | --- | --- | --- |
| SW-IOL-L2-01 | `Vlan900` | 900 | 10.10.90.1/24 |
| SW-IOL-L2-02 | `Vlan901` | 901 | 10.10.91.2/24 |
| SRV-INFRA-01 | `ens3.900` | 900 | 10.10.90.10/24 |
| SRV-INFRA-01 | `ens4.901` | 901 | 10.10.91.10/24 |

The NTP source interface is `Vlan900` on SW-IOL-L2-01 and `Vlan901` on SW-IOL-L2-02. The lab NTP server is the server address on the same VLAN. NTP traffic uses the global routing table, not the management VRF.

## NTP server and switch values

| Item | SW-IOL-L2-01 | SW-IOL-L2-02 |
| --- | --- | --- |
| NTP server (`ntp_servers`) | 10.10.90.10 | 10.10.91.10 |
| Source interface (`ntp_source_interface`) | `Vlan900` | `Vlan901` |
| VRF | None. The global routing table. | None. The global routing table. |
| Key ID | 1 | 1 |
| Algorithm | `md5` | `md5` |

- The key ID, algorithm and server list are the role inputs. The key string is the type-7 value `vault_ntp_auth_key`. The server uses the plaintext `vault_ntp_key_plaintext`. Both are only in the git-ignored `vault.yml`. **Back up `vault.yml` outside Git before you end the lab.**
- A role run adds the lines below. The switches hold no NTP configuration before it.

```text
ntp authenticate
ntp authentication-key 1 md5 <type-7 string> 7
ntp trusted-key 1
ntp source Vlan900            ! Vlan901 on SW-IOL-L2-02
ntp server 10.10.90.10 key 1  ! 10.10.91.10 on SW-IOL-L2-02
```

- Server side files: `configs/SRV-INFRA-01-chrony-lab.conf` and `configs/SRV-INFRA-01-netplan-ntp.yaml`. The netplan file holds the files created on 2026-11-06.

## Rebuild order

1. Import `topology.yaml` (not yet exported) or rebuild the nodes and links from the Connections table.
2. Start the nodes. Paste the hand-written switch configs and the cloud-init file. They already hold the lab login.
3. Apply the `-ntp-datapath.cfg` files to the switches.
4. On the server, add DNS, install Chrony, add the key and the drop-in file, and add the VLAN interfaces. The steps are in the knowledge base note `NTP Lab Setup`.
5. Restore `vault.yml`. Accept the new SSH host keys. See the note `SSH Host Keys`.
6. Ping the server from each switch. Then run the NTP role with `--check`.

## Known limits

- The switch startup configurations were saved on 2026-11-06 and include the data path and the NTP lines. The VLANs 900 and 901 live in the VLAN database on the device. They are not in the startup text, so keep `vlan 900` and `vlan 901` in the `-ntp-datapath.cfg` files.
- Both hand-written switch files (`SW-IOL-L2-0x.cfg`) have the line `switchport mode trunk end` under `Ethernet0/3`. The captured startup configs show the switch applied only `switchport mode trunk`. The `end` is a paste error and ended configuration mode early. Fix it before the next rebuild.
- Server-side setup (DNS, Chrony, the lab key, VLAN interfaces) is not in the cloud-init file. The steps are in the knowledge base note `NTP Lab Setup` (Obsidian).
- The Ansible inventory is `ansible/inventory/`. This folder does not duplicate it.
