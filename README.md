# ReTup

Interactive Bash server setup toolkit for Ubuntu and Debian. **Version 0.2 performs real changes.** Review the source before running it as root. Use a disposable VM for the first run. The terminal UI needs only Bash. Operations require their usual system tools and network access.

## Run from an interactive SSH terminal

```bash
(echo "Downloading ReTup..."; u=https://raw.githubusercontent.com/sbolhasani/ReTup/main/setup.sh; s=$(if command -v curl >/dev/null; then curl -fL --connect-timeout 8 -m 25 "$u"; elif command -v wget >/dev/null; then wget -T 10 -t 1 -O- "$u"; else echo "Need curl or wget" >&2; exit 1; fi) || exit 1; case "$s" in '#!/bin/bash'*) echo "Starting ReTup..."; bash -c "$s";; *) echo "Empty or unexpected response" >&2; exit 1;; esac)
```

Requires Bash 4.2+, an ANSI terminal, HTTPS access to raw.githubusercontent.com and either curl or wget. The launcher downloads the current main branch into memory and starts Bash only after a successful transfer. Keyboard input remains connected to the terminal.

If neither downloader is installed, transfer setup.sh from another computer with scp and run `bash setup.sh` on the server.

If the download stalls, check the last message for DNS, connection or TLS errors. If `Starting ReTup...` appears but the menu does not, use an interactive terminal with a TTY (for example, `ssh -t`).

## Applying a plan

Use a root shell for changes. Select an action, edit fields, press R and review the plan. Enter saves a preview in memory. To execute, press A on the review screen and type APPLY. Diagnostics can also run without root. Output remains in terminal history after leaving the UI.

- Quick setup combines APT, packages, timezone, SSH and UFW. The Docker and project variants add Engine, Compose and deployment. A selected quick proxy applies to APT and the current operation, plus the daemon for Docker variants.
- Enter the base URL of your chosen Iranian mirror including /ubuntu or /debian. Only recognized source URLs are changed. The mirror must support the configured suites. Debian security sources are kept separate.
- Use a systemd host. DNS configuration requires systemd-resolved. SSH port changes retain existing ports and may require manual socket configuration. Keep console access available. Check exposed Docker ports separately from UFW.
- A registry mirror change restarts Docker. Use trusted Compose projects with a Compose file at the source root. Update pulls images. Remove runs compose down without deleting the project directory.
- Reverse proxies support Nginx and Caddy. Enabling TLS on an existing site targets Nginx. Caddy replacement requires confirmation. Open web ports separately as needed.
- Configuration snapshots are stored under /var/backups/retup. Standalone backups include /etc and/or inactive Docker volumes. Restore extracts into staging under /var/backups without overwriting active data. Protect backups as secrets.
- A failure stops the workflow. Earlier actions can remain applied. There is no full transaction rollback. Test against your OS image before production use.

## Controls

- Up / Down to navigate, Enter to select, Esc to go back
- Left / Right to change choices, Enter to edit text
- R to review a plan or save session defaults
- Q (lowercase) to leave a menu

Session settings are discarded on exit. Avoid entering secrets.
