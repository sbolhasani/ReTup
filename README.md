# ReTup

Interactive Bash server setup toolkit for Ubuntu and Debian. **UI preview only.** No installation or system changes. No root access required.

## Run from an interactive SSH terminal

```bash
(u=https://raw.githubusercontent.com/sbolhasani/ReTup/main/setup.sh; s=$(if command -v curl >/dev/null; then curl -fsSL "$u"; else wget -O- "$u"; fi) && bash -c "$s")
```

Requires Bash 4.2+, an ANSI terminal, HTTPS access to raw.githubusercontent.com and either curl or wget. The launcher downloads the current main branch into memory and starts Bash only after a successful transfer. Keyboard input remains connected to the terminal.

If neither downloader is installed, transfer setup.sh from another computer with scp and run `bash setup.sh` on the server.

## Controls

- Up / Down to navigate, Enter to select, Esc to go back
- Left / Right to change choices, Enter to edit text
- R to review a plan or save session defaults
- Q (lowercase) to leave a menu

Session settings are discarded on exit. Avoid entering secrets.
