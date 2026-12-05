# Proxmox

Terraform manages these guests on `https://192.168.1.86:8006`:

| File | Guests |
| --- | --- |
| `vms.tf` | 100: Home Assistant, 105: server |
| `containers.tf` | 101: Tailscale, 103: AdGuard |
| `agent-lab.tf` | 106: Debian agent lab |

Edit the CPU, RAM, and disk settings in these files, then review and apply:

```bash
cd ~/dotfiles/proxmox
terraform init -lockfile=readonly
terraform validate
./tf-local plan -out=review.tfplan && terraform show review.tfplan
# After reviewing the saved plan:
./tf-local apply review.tfplan
```

## Credentials and state

`tf-local` loads the machine/user-bound encrypted token and verifies TLS using
these files outside Git:

```text
${XDG_DATA_HOME:-$HOME/.local/share}/proxmox-terraform/
├── proxmox-api-token.cred
└── pve-root-ca.pem
```

On another workstation, provide `PROXMOX_VE_API_TOKEN` securely and trust the
cluster CA via `SSL_CERT_FILE`. Do not copy the machine-bound credential.
Revoke exposed tokens in Proxmox.

Keep Terraform state securely backed up. State, saved plans, credentials, and
`.terraform/` must not be committed; commit `.terraform.lock.hcl`.

## Operational notes

- `imports.tf` adopts existing guests; it does not recreate them.
- `prevent_destroy` protects guests while their resource blocks remain in configuration.
- Updates to VMs 100/105 may reboot them. VM 106 disables automatic update reboots
  and does not auto-start at host boot with its current ballooning profile.
  Terraform's `started = true` can start it on apply.
- Disks only grow; VM partitions/filesystems may need a separate expansion.
- Use router DHCP reservations for stable guest addresses.
- VM 106 uses `~/.ssh/id_home_server.pub` for the `debian` user. Its ballooning
  ceiling is not guaranteed RAM; check host capacity before starting it.
- `guest/agent-lab-swap` and its systemd unit are manually installed inside
  VM 106, not by Terraform. They require `cryptsetup` and the dedicated empty
  2 GiB `scsi1` disk with serial `BUZZSWAP106`. Install the helper as
  `/usr/local/libexec/agent-lab-swap` (root-owned, mode 0755) and the unit under
  `/etc/systemd/system/` (mode 0644). Run the helper's `check` before first
  activation, then `systemctl daemon-reload` and
  `systemctl enable --now agent-lab-swap`. Never use a disk containing data.
  Swap is excluded from backups; recreate its empty disk before restoring
  service. Guest desktop software and credentials are managed separately.
