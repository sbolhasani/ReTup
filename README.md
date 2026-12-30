# ReTup

Interactive Bash server setup toolkit for Ubuntu and Debian. **UI preview only.** No installation or system changes. No root access required.

## Run from an interactive SSH terminal

```bash
(echo "Downloading ReTup..."; u=https://raw.githubusercontent.com/sbolhasani/ReTup/main/setup.sh; s=$(if command -v curl >/dev/null; then curl -fL --connect-timeout 8 -m 25 "$u"; elif command -v wget >/dev/null; then wget -T 10 -t 1 -O- "$u"; else echo "Need curl or wget" >&2; exit 1; fi) || exit 1; case "$s" in '#!/bin/bash'*) echo "Starting ReTup..."; bash -c "$s";; *) echo "Empty or unexpected response" >&2; exit 1;; esac)
```

Requires Bash 4.2+, an ANSI terminal, HTTPS access to raw.githubusercontent.com and either curl or wget. The launcher downloads the current main branch into memory and starts Bash only after a successful transfer. Keyboard input remains connected to the terminal.

If neither downloader is installed, transfer setup.sh from another computer with scp and run `bash setup.sh` on the server.

If the download stalls, check the last message for DNS, connection or TLS errors. If `Starting ReTup...` appears but the menu does not, use an interactive terminal with a TTY (for example, `ssh -t`).

## Controls

- Up / Down to navigate, Enter to select, Esc to go back
- Left / Right to change choices, Enter to edit text
- R to review a plan or save session defaults
- Q (lowercase) to leave a menu

Session settings are discarded on exit. Avoid entering secrets.
