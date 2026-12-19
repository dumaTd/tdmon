# tdmon — Project Plan & Specification

**"The friendly neighbourhood WiFi thief."**
A guided, menu-driven WPA/WPA2 handshake capture & audit tool for Kali Linux.
Last updated: 2026-12-06

---

## 1. Intent & purpose

A single, user-friendly CLI that walks a user through the full WPA/WPA2 audit
workflow against **networks they own or are authorised to test**:

scan → pick target → deauth → capture handshake → crack password.

Design priorities (in order): **user-friendliness**, a **live display** at every
stage, a **darkly funny tone**, and never leaving the user's Wi-Fi broken.

- Command name: `tdmon`
- Lives at: `/root/tdmon` (symlinked to `/usr/sbin/tdmon` so `sudo tdmon` works —
  sudo's `secure_path` does **not** include `/usr/local/bin` on this box).
- Language: Bash, wrapping the `aircrack-ng` suite.

### Legal / ethics (non-negotiable, kept serious in the tool)
Only for networks the user owns or is explicitly authorised to audit. The tool
prints this plainly (not as a joke) at startup and in `--help`.

---

## 2. Startup flow (exact order)

1. **Banner** — one of six ASCII banners (random each launch, or forced).
2. **Pre-flight self-check** — verifies the rig can actually do the job, each
   check printed live with `[ OK ]` / `[WARN]` / `[FAIL]`.
3. **Press ENTER** to continue into the main loop.
4. **Main loop**: scan → select → action → menu (repeat; never auto-exits).

---

## 3. Banners

Six banners, selectable; **no face/portrait art** (those were rejected). Random
by default; stable across redraws within a run.

| # | Name | Flavour |
|---|------|---------|
| 1 | Block Bandit  | big block TDMON + "friendly neighbourhood WiFi thief" |
| 2 | Wanted Poster | ╔═╗ frame, "for crimes against weak WiFi" |
| 3 | Kerala Kasavu | ≋≋≋ gold weave + Malayalam "നമസ്കാരം — your WiFi is my WiFi now" |
| 4 | Slim Hacker   | ┌─┐ box, ">> intercepting handshakes since 2026" |
| 5 | Slant 3D      | figlet-style TDMON + "silent. masked. online." |
| 6 | Loot Bag      | swag sack: "1x handshake / 0x remorse" |

Boxed banners (2, 4) use auto-sizing helpers (`box_center` / `box_left`) so
borders always align. Avoid multibyte chars (e.g. `·`) inside boxes — they break
width math in some locales.

Banners skipped by request: a "Skeleton Key" and a "God's Own Country" design.

---

## 4. Pre-flight self-check

Runs after the banner, prints each result on screen:

1. Root privileges
2. aircrack-ng toolkit present (airmon-ng, airodump-ng, aireplay-ng, aircrack-ng)
3. `iw` present
4. Wireless adapter + chipset (from `airmon-ng`)
5. Monitor mode (actually enabled here)
6. **Packet injection** via `aireplay-ng --test` (proves deauth will work)
7. Capture engine (airodump can open the interface)
8. Optional: `hashcat`, `hcxtools` (`hcxpcapngtool`)

**Gating:** critical failures (tools, iw, monitor mode) abort the tool. Injection
/ capture that can't be confirmed → warn but continue. Optional tools → warn only.

### Auto-install missing dependencies
Any check that finds a tool missing offers to `apt install` it:
- Critical → `aircrack-ng`, `iw` (installs, re-checks; still missing = abort).
- Optional → `hashcat`, `hcxtools` (offer only, never blocks).
Done via `offer_install <pkg> <label>` → `apt-get update && apt-get install -y`.

---

## 5. Scan phase (live)

- `airodump-ng --band abg --output-format csv`, parsed into our own table.
- Columns: `# | SIG (bars) | CH | ENCRYPT | CLNT | BSSID | NETWORK NAME`.
- `CLNT` = connected devices (green when >0; you need 1+ for a handshake).
- Sorted by signal strength. Refreshes in place every 3s.
- **Ctrl+C stops scanning** and moves to target selection.

### Known bug that was fixed (keep fixed)
- Screen refresh must use ANSI `\033[3J\033[2J\033[H`, **not** the `clear`
  binary (unreliable when redirected).
- `load_sorted()` MUST reset the `B_*` arrays itself. The reset cannot live in
  `parse_csv()` because that runs in a subshell (process substitution) and can't
  mutate the parent's arrays — doing it there made the list grow every refresh
  (the "numbers climbing to 163 / repeating" bug).
- Note: tdmon is a full-screen TUI. It must be run in a **real terminal**, not
  through a non-interactive or piped shell, or the live redraw
  and Ctrl+C won't work.

---

## 6. Target selection

Renders the final table, then: pick a number, `r` = rescan, `q` = quit.
Shows the chosen target (name, BSSID, channel, clients).

---

## 7. Action choice

Per target: `1` deauth only · `2` capture & crack · `3` clientless PMKID ·
`4` evil twin · `b` back to target list.

### Deauth target (asked before any deauth, both modes)
`pick_deauth_target`:
- **Blanket** — broadcast deauth to the whole AP (all devices).
- **Specific device** — sniffs the target ~10s, lists connected clients
  (MAC, signal, packets), user picks one (or `0` = blanket). Falls back to
  blanket if no clients are seen.
- Implemented via `aireplay-ng --deauth N -a <bssid> [-c <client>] <mon>`.

### Live output (required — user must see what's happening)
- Both modes show **raw aireplay-ng output** each burst (the
  `[ sent | acknowledged ACKs ]` line — acks>0 means a device felt it).
- Capture mode also shows a live status block: deauth bursts sent, last ACKs,
  **data frames** and **client count** (parsed from the capture CSV via
  `cap_stats`), and handshake state (searching… / CAPTURED ✓).

---

## 8. Capture & crack

1. `airodump-ng -c <ch> --bssid <bssid> --output-format pcap,csv` in background.
2. Deauth loop until handshake detected (`aircrack-ng <cap>` reports
   `1 handshake` for the BSSID) → big "GOTCHA" box.
3. Save raw capture to `/root/handshake_<net>_<time>.cap`.
4. **Crack with a wordlist** — default `/usr/share/wordlists/rockyou.txt`
   (already present, unzipped), user may supply another path.
5. On success: "CRACKED IT" box + the password.
6. **On wordlist failure:** always convert to a hashcat file
   `/root/tdmon_<net>_<time>.hc22000` (via `hcxpcapngtool`), then offer:
   - `1` **Take the loot and run** — keep the `.hc22000` to crack on a more
     powerful machine (prints the exact `hashcat -m 22000 <file> <wordlist>`).
   - `2` **Crack here now** — local `hashcat -m 22000`, result to
     `/root/tdmon_hashcat_<net>.txt`.

**Capture self-check / airodump must be stopped with SIGINT + hard kill:**
`timeout -s INT -k 3 <secs> airodump-ng …` — airodump ignores plain SIGTERM and
will otherwise hang.

---

## 9. Evil twin (mode 4, single adapter)

A single-card evil twin built on `airbase-ng`, so it runs on the same monitor
interface tdmon already has open — no second adapter and no `hostapd`.

1. Explicit **"type YES"** authorisation gate before anything starts.
2. Requires `airbase-ng` (aircrack-ng suite), `dnsmasq`, and `python3`; missing
   packages are offered via `offer_install`.
3. `airbase-ng -e <T_ESSID> -c <T_CH> -P <MON>` creates the clone: same SSID
   and channel, open security, plus an `at0` tap interface. The target BSSID is
   deliberately **not** spoofed, so broadcast deauth cannot kick clients off our
   own twin.
4. `at0` gets `192.168.66.1/24`; `dnsmasq` serves DHCP and resolves every name
   to that address (wildcard DNS, no NAT/internet).
5. **Password verification material**: before raising the clone, looks for an
   existing target `.hc22000` (live capture, loot, `/root/`); otherwise offers
   a quick capture+deauth (max 45 s) or skipping verification. The portal
   checks each guess against PMKID (`WPA*01`) or the WPA2/WPA1 4-way MIC
   (`WPA*02`) in pure Python, with `aircrack-ng` as fallback for a raw `.cap`.
   Wrong or invalid-length guesses get an "Incorrect Wi-Fi password" response
   and are logged to `$WORK/evil_twin_wrong.tsv`; only verified passwords go to
   `$WORK/evil_twin_creds.tsv`.
6. **Fingerprinting**: reuses an existing target capture or takes a short
   (~10 s) beacon capture, then reads WPS manufacturer/model via `wash` (or
   `tshark`); falls back to ESSID heuristics and BSSID OUI (skipped for
   locally-administered MACs), then TP-Link. Brand set: JioFiber, Airtel, BSNL,
   TP-Link, Huawei, ZTE.
7. A Python `http.server` portal (generated inside `$WORK`, so tdmon stays a
   single file) is served on `192.168.66.1:80`, skinned to the detected brand
   and showing the model when known. It answers OS captive-portal probes
   (`/generate_204`, `/hotspot-detect.html`, `/connecttest.txt`, `/ncsi.txt`, …)
   with a 302 to the brand login host (`tplinkwifi.net`, `jiofiber.lan`,
   `airtel.lan`, `bsnl.lan`, `huaweiwifi.lan`, `zte.lan`), and redirects any
   other non-canonical `Host` there too — so the address bar no longer shows
   `google.com`. Verified passwords are appended as TSV (timestamp, client IP,
   password, user-agent) to `$WORK/evil_twin_creds.tsv`; rejected guesses go to
   `$WORK/evil_twin_wrong.tsv`.
8. A background loop sends short `aireplay-ng --deauth` bursts at the real AP's
   clients (from the scan CSV) plus a broadcast sweep, then sleeps 5 s so the
   single radio can serve beacons between bursts. A stop-flag file ends the
   subshell cleanly even though it has its own copy of the shell variables.
9. The live dashboard shows twin status, the brand login URL, verification
   state and wrong-attempt count, clients on the twin (airbase association
   events + DHCP leases), deauth rounds/last ACK, and the latest harvested
   password. The first verified password beeps and prints the success box.
10. Ctrl+C tears down in order (portal → dnsmasq → airbase → deauth loop),
   deletes `at0`, saves verified passwords and wrong guesses to separate TSV
   files in the loot dir, and returns to the menu. The global EXIT trap kills
   any leftovers too.

Caveats surfaced in the UI: a single radio time-shares beaconing with deauth; a
PMF-required target ignores deauth; 5 GHz depends on the adapter; with
verification on the password is only harvested if a victim types the correct
one (skip verification to log any entry).

---

## 10. Main menu / looping (never closes unexpectedly)

- After **any** action (or Ctrl+C out of deauth/capture), return to a **main
  menu**: `1` pick another target (same scan) · `2` scan again · `3` quit.
- Ctrl+C during deauth/capture returns to the menu, it does **not** exit.
- Only `q`/quit choices and critical pre-flight failures exit the tool.

---

## 11. Cleanup (always)

On exit (including Ctrl+C), an `EXIT` trap:
- kills any background airodump/capture and the evil-twin processes
  (portal, dnsmasq, airbase-ng, deauth loop) and deletes their `at0` tap,
- `airmon-ng stop <mon>`,
- restarts NetworkManager if services were killed,
- removes the temp work dir.
Result: the user's normal Wi-Fi is restored every time.

---

## 12. Command surface

```
sudo tdmon                 # run (random banner)
sudo tdmon --banner N      # force banner 1-6
tdmon --help  |  -h        # full manual (no root needed)
tdmon --version | -V       # show version (1.<git commits>)
```

Versioning: `1.<git rev-list --count HEAD>` when run from a checkout;
`install.sh` writes the same value to `/usr/share/tdmon/VERSION` for installed
copies (fallback `1.0`). The startup banner always prints `tdmon v1.x`.

Output files (all in /root/):
```
handshake_<net>_<time>.cap     raw captured handshake
tdmon_<net>_<time>.hc22000     hashcat-ready export
tdmon_hashcat_<net>.txt        local hashcat result (if cracked)
evil_twin_<net>_<time>.tsv        evil-twin verified portal harvest (TSV)
evil_twin_wrong_<net>_<time>.tsv  rejected wrong guesses from the portal (TSV)
```

---

## 13. Tone

Darkly funny ("eviction notice", "victims currently home", "weak password,
weaker soul", "respect to the victim, honestly"), **except** the legal warning,
which stays serious so it isn't lost in the bit.

---

## 14. Environment it was built for

Kali Linux VM. Adapter: TP-Link TL-WN722N v2/v3 (Realtek RTL8188EUS, `8188eu`
DKMS driver). Injection confirmed working on this adapter. `rockyou.txt` present
and unzipped at `/usr/share/wordlists/rockyou.txt`.

---

## 15. Possible future ideas (not yet built)

- Optional second adapter: dedicated `hostapd` AP + separate deauth radio.
- Alternate portal templates (ISP login, firmware update, voucher page).
- 5 GHz scanning if the adapter supported it (this one is 2.4 GHz only).
- Saving a session log / report of what was done.
- Choosing a default banner persistently (config file).
