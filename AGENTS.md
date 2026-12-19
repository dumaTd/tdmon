# Repository Guidelines

## Project Structure & Module Organization

`tdmon` is the main Bash application and contains the interactive workflow. `install.sh` installs or removes the command and bundled wordlists. `wordlists/` contains text lists distributed with the app and Python scripts that generate selected lists. `docs/PLAN.md` records project planning; `README.md` is the user guide. There is no dedicated test directory at present.

## Build, Test, and Development Commands

There is no compile or build step. Run the app directly in a real terminal with `sudo ./tdmon`; use `./tdmon --help` to inspect its built-in manual. For shell syntax validation and unit/offline tests, run `bash -n tdmon install.sh` and `bash tests/test_tdmon.sh`. Install locally with `sudo ./install.sh` and remove with `sudo ./install.sh -u`. These commands may require Kali/Linux tools and root privileges; avoid running capture or deauthentication flows except in an authorized lab.

## Coding Style & Naming Conventions

Keep shell code compatible with Bash: `tdmon` uses `set -u` (strict unset-variable checking without `set -e` so interactive TUI checks can handle non-zero exits gracefully), while helper scripts such as `install.sh` and `tests/test_tdmon.sh` use `set -euo pipefail`. Use two spaces for shell indentation, quote variable expansions, and use uppercase names for constants/configuration variables. Keep user-facing prompts consistent with the existing terminal UI. Python wordlist generators should use descriptive `snake_case` filenames and avoid changing generated list formats without updating their consumers.

## Testing Guidelines

Run `bash -n tdmon install.sh`, `shellcheck -S warning tdmon install.sh` (if installed), and `bash tests/test_tdmon.sh` after changes. `tests/test_tdmon.sh` exercises CLI flags, config parsing, CSV sorting, router fingerprinting, offline capture metadata/loot paths, Evil Twin password verification, and Rogue AP loot parsing/structure without requiring root or a wireless adapter. Do not require live wireless activity to validate unrelated changes.

## Commit & Pull Request Guidelines

Recent commits use short, imperative subjects (for example, “Fix crash picking…” and “Add home menu…”). Follow that style and keep each commit focused. A pull request should explain the behavior change, list validation performed, link any related issue, and include terminal screenshots or captured output when a UI change is difficult to review from code alone.

## Security & Configuration

This tool interacts with wireless networks and can disrupt clients. Make changes with authorized testing in mind. Never add real network credentials, packet captures, or machine-specific configuration to the repository. Runtime settings and captures belong outside the source tree, as described in `README.md`.
