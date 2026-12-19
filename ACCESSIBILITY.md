# Accessibility

`tdmon` is a terminal (Bash TUI) application. We want it to be usable by as
many people as possible, and we treat accessibility barriers as bugs worth
fixing (or at least documenting honestly).

## Our commitment

- **Keyboard-first:** menu choices are typed (numbers/letters), confirmation is
  Enter, and stopping a live action is `Ctrl+C`. No mouse is required.
- **Not colour-only:** important states are shown with words and symbols as
  well as colour. ANSI colours are disabled when output is not a terminal
  (`[[ -t 1 ]]`), so redirected output does not depend on colour.
- **Optional sound:** the success bell is off by default and only sounds when
  enabled in Settings.
- **Built-in manual:** `tdmon --help` describes the workflow and file outputs
  as plain text.
- **Honest scope:** we do not currently claim conformance with WCAG, WAI-ARIA
  or any formal accessibility standard. This page describes what exists and
  where the gaps are.

## Supported environments

`tdmon` is built and tested for:

- **OS:** Kali Linux (primary); other Linux distributions with Bash 4+,
  `iproute2` (`ip`, `iw`) and the aircrack-ng suite may work.
- **Terminal:** a real interactive terminal (TTY) with ANSI/VT100 support.
  It must be run in a real terminal for the live display and `Ctrl+C` to work.
- **Privileges:** `root` is required by `main()` for all modes, including
  monitor-mode actions. The offline cracking path does not need a radio but
  currently still requires the same root launch check.
- **Wireless:** a monitor-mode and packet-injection capable adapter for scan,
  deauth, capture, PMKID, evil-twin and rogue-AP modes.
- **Required external tools:** Bash, `aircrack-ng` suite (`airmon-ng`,
  `airodump-ng`, `aireplay-ng`, `aircrack-ng`, `airbase-ng`), `iw`, `tshark`,
  `awk`/`sed`, `iproute2`. Evil twin additionally needs `dnsmasq` and
  `python3`. Rogue AP needs `dnsmasq`; `tcpdump`/`tshark` are optional for
  `capture.pcap`. Optional: `hashcat`, `hcxtools` (`hcxpcapngtool`).
- **Languages:** English only.

Not currently supported or tested:

- Native Windows or macOS shells.
- Running directly on an unrooted Android phone/tablet; Android needs a rooted
  environment such as Kali NetHunter and a supported USB Wi-Fi adapter.
- Shells other than Bash (the script uses Bash arrays and `[[ ... ]]`).
- A dedicated screen-reader or high-contrast mode.

## Known accessibility limitations

- **Live redraws:** `tdmon` is a full-screen TUI that clears the screen and
  scrollback and redraws frequently. Screen readers and braille displays can
  find this noisy, and there is no alternate non-interactive/screen-reader
  mode yet.
- **Unicode/box drawing:** banners and tables use box-drawing characters and
  block/bar symbols. Terminals or fonts without full Unicode support may show
  missing glyphs or misaligned tables.
- **Small screens:** fixed-width tables and the dashboard can wrap or truncate
  on narrow terminals, small phone screens or large font sizes.
- **Colour and contrast:** colours are ANSI 16-colour escapes and depend on
  the terminal palette and theme; contrast has not been formally tested. There
  is currently no `NO_COLOR` or theme/high-contrast switch.
- **Timing and motion:** live dashboards refresh every few seconds and some
  prompts use short sleeps; there is no reduced-motion or pause option.
- **Keyboard requirements:** `Ctrl+C` is central to stopping scans/captures and
  can be awkward on touch-only keyboards or terminals that remap it.
- **External dependencies:** the underlying tools and Linux wireless stack have
  their own accessibility and privilege barriers; `sudo`/root prompts and
  packet-capture tools are outside tdmon's control.
- **Error recovery:** some failures print technical diagnostics from external
  tools in raw form; not all messages have been reviewed for plain-language
  clarity.
- **No formal testing:** accessibility has not yet been tested with screen
  readers, switch access, screen magnifiers or formal contrast checkers.

## Reporting an accessibility barrier

Please open an issue on GitHub:

**https://github.com/dumaTd/tdmon/issues**

Put `Accessibility:` at the start of the title so it is easy to spot. Helpful
details include:

- What you were trying to do, the exact steps, and what happened instead.
- Your OS and version, terminal emulator and version, screen size/font size.
- Any assistive technology or settings involved (screen reader and version,
  braille display, magnification, high-contrast theme, keyboard-only setup,
  touch keyboard, `NO_COLOR`, locale).
- Output of `tdmon --version` and the mode/option involved (`--help`, offline
  crack, evil twin, rogue AP, etc.).
- A description of the visual/terminal output or a screenshot if useful.

**Please redact sensitive data first.** Do not paste real passwords, captured
handshakes, `.pcap` contents, or personal network details (SSIDs, BSSIDs, MAC
addresses, client hostnames) into public issues. Share only the minimal text
needed to describe the barrier.

We review reports on a best-effort basis; there is no formal response-time
guarantee. Clear, reproducible reports — especially ones that identify a
specific workflow that is unusable with assistive technology — are the most
likely to be prioritised.
