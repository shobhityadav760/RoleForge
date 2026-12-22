# RoleForge — Multi-Team Linux User Governance & Collaborative Workspace

Implements declarative Linux RBAC, fixed-UID users, non-interactive service accounts, SGID team collaboration directories, least-privilege `sudoers.d` drop-ins, and a production-grade `mysearch` auditing script.

## PDF Topics Covered
- **Q5 (p.3–4):** Creating groups, secondary group memberships (`usermod -aG`), and non-interactive accounts (`-s /sbin/nologin`)
- **Q6 (p.4):** Collaborative directory with group ownership and SGID permissions (`chmod 2770`)
- **Q12 (p.7):** User creation with a specific UID (`useradd -u 2112`)
- **Q13 (p.7):** `sudo` privileges (`visudo` / `/etc/sudoers.d/`) and the `mysearch` shell script in `/usr/local/bin` finding files `< 10M` with SGID under `/usr`

## RBAC Matrix
| User | UID | Secondary Group | Login Shell | Shared Workspace |
| :--- | :--- | :--- | :--- | :--- |
| `natasha` | auto | `sysadmin` | `/bin/bash` | `/common/sysadmin` (`2770`) |
| `sarah` | auto | `sysadmin` | `/bin/bash` | `/common/sysadmin` (`2770`) |
| `barry` | `2112` | `devs` | `/bin/bash` | `/common/devs` (`2770`) |
| `harry` | auto | *(none)* | `/sbin/nologin` | No access to team dirs |
| `auditor` | auto | `auditors` | `/bin/bash` | `/common/auditors` (`2770`) |

## Directory Structure
- `configs/teams.conf` — Declarative users, UIDs, groups, and shells
- `configs/sudoers-ops` — Scoped least-privilege drop-in for `/etc/sudoers.d/ops` (replaces blind `NOPASSWD: ALL`)
- `scripts/provision-users.sh` — Provisions groups, users, SGID directories, `sudoers` drop-in, and installs `mysearch` into `/usr/local/bin`
- `scripts/mysearch` — Clean, parameterized version of the PDF's `mysearch` script (saves `/usr` files `<10M` with SGID bit to `/root/lines` or a custom path)
- `scripts/audit-access.sh` — Audits UIDs, shells, SGID directories, `sudoers` syntax (`visudo -c`), and writes a summary
- `scripts/verify.sh` — Verifies every user, group, permission bit, and `sudoers` rule

## Quick Start
```bash
# Preview changes safely
./scripts/provision-users.sh --dry-run

# Apply on a RHEL/Rocky/AlmaLinux VM
sudo ./scripts/provision-users.sh

# Run the security/permission audit
sudo ./scripts/audit-access.sh

# Run mysearch directly
sudo /usr/local/bin/mysearch /usr /root/lines

# Verify compliance
sudo ./scripts/verify.sh
```

> **Security Note:** This script intentionally does **not** hardcode passwords like `atenorth` in plaintext. Set initial passwords interactively (`passwd <user>`), force rotation (`chage -d 0 <user>`), or deploy SSH public keys.

## EC2 Verification Screenshot
![RoleForge EC2 dry-run output](docs/screenshots/ec2-provision-dry-run.jpg)

## Interview Talking Points
1. **Why `chmod 2770` instead of `chmod 770`?**  
   The leading `2` sets the **SGID** bit on the directory so every newly created file/subdirectory inherits the directory's group (`sysadmin`, `devs`, etc.) rather than the creator's primary group.
2. **Why `/etc/sudoers.d/ops` instead of editing `/etc/sudoers` directly?**  
   Drop-in files make automation cleaner, survive package upgrades, and are safely validated with `visudo -cf /etc/sudoers.d/ops` before activation.
3. **Why avoid `echo password | passwd --stdin` in scripts?**  
   It leaks credentials into shell history, process lists, and Git repositories. Use SSH keys or secrets management in production.
