# tdmon

**The friendly neighbourhood WiFi thief** — a guided, menu-driven WPA/WPA2
handshake capture & audit tool for Kali Linux.

`tdmon` wraps the [aircrack-ng](https://www.aircrack-ng.org/) suite into one
simple, colourful, live-updating terminal app that walks you through the whole
Wi‑Fi security audit workflow:

> **scan → pick a target → deauthenticate → capture the handshake → crack the password**

It is built for **authorised testing of your own networks**. See
[Legal and ethics](#legal-and-ethics).

---

## Legal and ethics

This tool deauthenticates devices and captures/cracks WPA/WPA2 handshakes. Doing
that to a network **you do not own or do not have explicit permission to test is
illegal** in most countries.

Only use `tdmon` on:

- networks **you own**, or
- networks you have **written authorisation** to audit (e.g. a pentest engagement).

That includes the **evil twin** and **rogue AP** modes: they clone a network's
SSID (or broadcast an open SSID) and collect client telemetry/credentials.
Pointing either at anyone else's network is illegal.

You alone are responsible for how you use it. The author(s) accept no liability
for misuse.

---

## Disclaimer

`tdmon` is strictly for **academic and educational purposes only** — a noble
instrument of science, for studying the tragic fragility of WPA2 in the privacy
of your own lab, on your own router, like the responsible scholar you surely are.

If you instead point it at the neighbour's WiFi, your ex's router, or the café
downstairs, and later find yourself explaining your "research" to someone with a
badge and absolutely no sense of humour — that is a **you** problem. Entirely.
The creator was clearly just writing a thesis and has, to be perfectly clear,
**never met you**.

So: you're a grown adult with root access and poor impulse control. **If you get
caught, you're on your own.** The creator is **not responsible** for your life
choices, your criminal record, your awkward court date, or your questionable
taste in targets. Test what you own. Stay in the lab. Cite your sources.

*(Translation for the humourless: use only on networks you own or are explicitly
authorised to test. Everything else is illegal and on you, not the author.)*

---

## What it does

1. **Self-check** — on launch it verifies your adapter, drivers, monitor mode and
   (critically) **packet injection**, so you know the attack will actually work
   before you start. Missing dependencies can be auto-installed.
2. **Live scan** — a clean, auto-refreshing table of nearby networks with signal
   bars, channel, encryption, **connected-client count**, BSSID and name.
3. **Pick a target** by number.
4. **Choose an action** — *deauth only*, *capture & crack*, *clientless
   PMKID* (no deauth and no connected client required — tdmon asks the AP
   directly and many routers simply hand over crackable material), or the
   **evil twin** (clone the SSID on your single card and harvest the password
   through a fake "router update" page).
5. **Choose who to deauth** — the **whole network** (blanket, which cycles
   *targeted* deauth across every connected client — far more effective than a
   plain broadcast) or a **single device** you pick from a live client list.
6. **Knows when deauth can't work** — detects **802.11w / PMF** (Protected
   Management Frames) on the target. If PMF is *required*, deauth is ignored by
   design, so tdmon tells you honestly instead of hammering forever (and points
   you at passive capture / PMKID).
7. **Live attack view** — you see the real deauth frames leaving your card (with
   ACK counts), captured traffic, client count, and the **EAPOL handshake
   frame count** forming in real time.
8. **Verified capture** — a handshake is only declared when `hcxpcapngtool`
   confirms it's actually *crackable* (no false "got it" on a partial capture),
   with a short grace capture to grab the full exchange.
9. **Clientless PMKID (option 3)** — for networks with no connected device,
   tdmon uses `hcxdumptool` to request the **PMKID** straight from the access
   point (no deauth, no victim needed), targeting only the chosen BSSID via a
   compiled BPF filter, and verifies the captured material with `hcxpcapngtool`.
10. **Crack** — tries a wordlist (default `rockyou`, plus bundled India-focused
    lists, switchable). If one wordlist misses it offers to **try another
    wordlist** before moving on. When wordlists are exhausted it exports a
    hashcat‑ready file for a stronger machine, or runs **hashcat** locally with
    optional **rules** or **router-default mask** attacks.
11. **Evil twin (option 4)** — works on a **single adapter**. `airbase-ng`
    clones the target's **SSID and channel** on your monitor interface, a
    background deauth loop boots its clients toward the clone, and `dnsmasq`
    hands out DHCP/DNS so every address lands on a built-in **"Wi-Fi security
    update"** portal. tdmon fingerprints the router (WPS, ESSID, OUI) and skins
    the page as **TP-Link, JioFiber, Airtel, BSNL, Huawei, or ZTE** (unknown →
    TP-Link), then redirects the OS captive-portal probe to that brand's login
    host (`tplinkwifi.net`, `jiofiber.lan`, …) so the address bar no longer shows
    `google.com`. Before raising the clone, tdmon looks for a target handshake/
    PMKID (`.hc22000`); if there is none it offers a short (~45 s) capture or
    skipping verification. With verification on, portal guesses are checked
    against the real hash (WPA2/WPA1 4-way MIC or PMKID): wrong or too-short
    passwords get **"Incorrect Wi-Fi password"**, and only the verified one is
    harvested. The password is shown live and saved to the loot folder; wrong
    guesses are counted live and saved separately. No second adapter, no
    `hostapd`.
12. **Rogue AP (option 5 or Home menu 3)** — a **pure open AP** with any SSID
    and channel you choose (no cloning, no deauth, no portal). `airbase-ng`
    broadcasts it on your single card and `dnsmasq` serves DHCP/DNS while
    logging queries. tdmon collects associated client MACs, DHCP
    leases/hostnames/OS hints, DNS queries, TLS SNI / plaintext HTTP domains
    from the optional pcap, and plaintext HTTP objects. Everything is written
    at teardown into a structured, permission-protected loot folder. HTTPS
    payloads/photos are **not** recoverable from a rogue AP.
13. **Menu-driven** — after any action you return to a menu (pick another target /
    rescan / quit); your normal Wi‑Fi is **always restored on exit**.
14. **Versioned** — the startup banner and `tdmon --version` show a
    `1.<commit-count>` version; the installer stamps it for installed copies.

---

## Home menu, offline cracking & settings

After the startup checks, tdmon opens a **home menu**:

- **Scan & attack** — the live flow above.
- **Crack an existing capture** — point tdmon at a `.cap`, `.pcapng`, or
  `.hc22000` you already have and crack it **offline** (no adapter or radio
  needed). It auto-detects the network from a `.cap`, or sends hashcat material
  straight to the cracking menu.
- **Rogue AP** — click **Rogue AP** in the Home menu (or pick a scanned target
  and choose action 5) to broadcast any SSID as an open AP and collect
  structured client telemetry; see the loot folder layout below.
- **Settings** — defaults that **persist between runs** in
  `~/.config/tdmon/`:
  default wordlist, startup banner, default deauth style (ask/blanket),
  capture timeout, a success **bell**, **loot folders** (group each target's
  files under `/root/tdmon-loot/<net>/`), an **explain / learn mode** that
  prints short "why this matters" notes, and a manager for your **own custom
  wordlists** (added lists then appear in every wordlist picker).

---

## Requirements

- **Kali Linux** (or any distro with the tools below) and **root**.
- A Wi‑Fi adapter that supports **monitor mode** and **packet injection**
  (e.g. TP‑Link TL‑WN722N v2/v3, Alfa cards, etc.). Using a TL-WN722N v2/v3? Get its RTL8188EUS driver working first with [tp-link-tl-wn722n-v2-v3-kali-driver](https://github.com/dumaTd/tp-link-tl-wn722n-v2-v3-kali-driver).
- The **aircrack-ng** suite, **iw**, and **tshark** (required; tshark powers PMF
  detection and the live EAPOL counter).
- For the **evil twin** mode: **`dnsmasq`** and **`python3`** (both standard on
  Kali). Everything else it needs is already in the aircrack-ng suite
  (`airbase-ng`, `aireplay-ng`). Optional: **`wash`** (from `reaver`) improves
  make/model fingerprinting; without it tdmon falls back to ESSID/OUI or
  TP-Link.
- For the **rogue AP** mode: **`dnsmasq`** and `airbase-ng` (aircrack-ng
  suite). Optional: **`tcpdump`** or **`tshark`** for `capture.pcap`; `tshark`
  also extracts TLS-SNI/HTTP domains and plaintext HTTP objects.
- Optional for the GPU/advanced route: **hashcat** and **hcxtools**
  (`hcxpcapngtool`, also used for reliable handshake verification).

On Kali these are usually preinstalled. `tdmon` will offer to `apt install`
anything that is missing.

```bash
sudo apt update
sudo apt install aircrack-ng iw tshark hashcat hcxtools dnsmasq
```

---

## Installation

```bash
git clone https://github.com/<your-username>/tdmon.git
cd tdmon
sudo ./install.sh
```

`install.sh` links `tdmon` into `/usr/local/bin` **and** `/usr/sbin` (so it
works under `sudo`, whose `secure_path` often excludes `/usr/local/bin`). Both
entries are symlinks to the repository's `tdmon`, so installed commands never
drift from source, and it stamps the current version in
`/usr/share/tdmon/VERSION`. Check it with
`tdmon --version` or look under the startup banner.

Or just run it in place:

```bash
chmod +x tdmon
sudo ./tdmon
```

> **Run it in a real terminal.** `tdmon` is a full-screen app: it needs a real
> TTY for the live display and for **Ctrl+C** to work. Don't run it through a
> non-interactive wrapper.

### Offline tests

No root, adapter, or live wireless traffic is needed:

```bash
bash tests/test_tdmon.sh
```

The suite checks CLI flags, config parsing, CSV sorting, fingerprinting, offline
capture paths, evil-twin portal password verification, and rogue-AP loot
parsing/structure/permissions.

---

## Usage

```bash
sudo tdmon                 # run (random startup banner)
sudo tdmon --banner N      # force a startup banner (1–6)
tdmon --help               # full built-in manual
```

### A typical run

1. Launch `sudo tdmon`, let the self-check pass, press **ENTER**.
2. Watch the scan fill in. Press **Ctrl+C** when you see your target.
3. Type the target's number.
4. Choose **2) The full heist** (capture & crack).
5. Choose **blanket** or a **specific device** to deauth.
6. Watch the live view until you see **“GOTCHA. HANDSHAKE IN THE BAG.”**
7. Press **ENTER** to crack with `rockyou`, or give another wordlist.

### Output files (written to `/root/`)

| File | What it is |
|------|------------|
| `handshake_<net>_<time>.cap`   | the raw captured handshake |
| `tdmon_<net>_<time>.hc22000`   | hashcat-ready export (mode 22000) |
| `tdmon_hashcat_<net>.txt`      | hashcat result, if cracked locally |
| `evil_twin_<net>_<time>.tsv` | verified passwords harvested by the evil-twin portal (timestamp, client IP, password, user-agent) |
| `evil_twin_wrong_<net>_<time>.tsv` | rejected wrong portal guesses, saved separately (when verification is on) |

When a capture succeeds, tdmon offers to let you **name the file** yourself
(e.g. `lab_router_test1`); press **ENTER** to keep the automatic
`<net>_<time>` name. Names are sanitised to safe filename characters.

### Rogue AP loot folder

Every Rogue AP session always writes a structured, sensitive-data folder under
`${TDMON_LOOT_BASE:-/root/tdmon-loot}` (folder `700`, files `600`, written
atomically at teardown):

```
rogue-ap_<ssid>_<YYYYMMDD-HHMMSS>/
├── README.txt            session summary, file guide, column meanings, caveats
├── clients.tsv           mac, vendor, ip, hostname, os_guess, first_seen,
│                         last_seen, status
├── domains-visited.tsv   client_mac, client_ip, domain, source (dns/sni/http),
│                         first_seen, last_seen, hits
├── events.log            timestamp, event, mac, ip, hostname
├── capture.pcap          raw packets from the AP tap (optional; prompted)
├── http-objects/         plaintext HTTP files only (absent if none)
└── logs/
    ├── airbase.log       raw association events
    └── dnsmasq.log       raw DHCP + DNS query log
```

DNS queries, TLS SNI/destination domains and plaintext HTTP are meaningful.
HTTPS/TLS page contents, photos and URLs paths are **not** recoverable from a
pure rogue AP without installing a trusted CA on the client.

---

## Bundled wordlists

`tdmon` ships with three India-focused wordlists under `wordlists/` (installed to
`/usr/share/wordlists/tdmon/`). They are **generated pattern dictionaries for
education** — common *name+number* and *factory-default* styles — **not** real
per-device keys (those are device-specific and unknowable). Each entry respects
the WPA2 rule of ≥8 characters.

| List | Entries | What it covers |
|------|---------|----------------|
| `indian-50k.txt`              | 50,000 | pan-India names, cities, culture + number/year patterns |
| `south-indian-50k.txt`        | 50,000 | South-Indian names, places, culture + number/year patterns |
| `router-defaults-india-10k.txt` | 10,000 | common ISP/router default & factory-style keys |

Each has a reproducible generator (`wordlists/generate_*.py`) so you can see
exactly how it's built or tweak it. They're a *starting point* — for serious
work, pair them with bigger lists (SecLists, weakpass) and hashcat rules.

## How it works (under the hood)

| Stage | Tooling |
|-------|---------|
| Monitor mode        | `airmon-ng start <iface>` (+ `airmon-ng check kill`) |
| Injection test      | `aireplay-ng --test <mon>` |
| Scan                | `airodump-ng` → CSV, parsed into the live table |
| Capture             | `airodump-ng -c <ch> --bssid <bssid> -w <file>` (channel-locked) |
| Deauth              | `aireplay-ng --deauth N -a <bssid> -c <client>` cycled per client |
| PMKID (clientless)  | `hcxdumptool -i <mon> -c <ch>a\|b --bpf=<target>` → `hcxpcapngtool` |
| Evil twin verify    | existing target `.hc22000`, or ~45 s deauth capture → PMKID / WPA 4-way MIC check |
| Evil twin AP        | `airbase-ng -e <ssid> -c <ch> -P <mon>` (single card, monitor mode) |
| Evil twin DHCP/DNS  | `dnsmasq` on the `at0` tap: DHCP + wildcard DNS to the portal |
| Evil twin portal    | Python `http.server` (generated at runtime), verified creds → `.tsv`; wrong guesses → separate `.tsv` |
| Evil twin deauth    | `aireplay-ng --deauth` bursts on the same card, background loop |
| Rogue AP            | `airbase-ng -e <ssid> -c <ch> -P <mon>` open AP (no clone/deauth/portal) |
| Rogue AP DHCP/DNS   | `dnsmasq` on `at0` with `log-queries` + `log-dhcp` → leases/query log |
| Rogue AP capture    | `tcpdump`/`tshark` on `at0` → `capture.pcap`; `tshark` SNI/HTTP extraction |
| PMF / 802.11w detect| `tshark` reads beacon `wlan.rsn.capabilities.mfpr/mfpc` |
| Handshake detection | `hcxpcapngtool` extracts a hash (authoritative); `aircrack-ng` as backup |
| EAPOL progress      | `tshark -Y eapol` frame count, shown live |
| Crack (wordlist)    | `aircrack-ng -w <wordlist> -b <bssid> <cap>` |
| hashcat export      | `hcxpcapngtool -o <file>.hc22000 <cap>` |
| Crack (GPU)         | `hashcat -m 22000 <file>.hc22000 <wordlist> [-r rules]` |

On exit (including Ctrl+C) `tdmon` stops monitor mode and restarts
NetworkManager, so your Wi‑Fi returns to normal.

See [`docs/PLAN.md`](docs/PLAN.md) for the full design/specification.

---

## Accessibility

`tdmon` aims to be keyboard-first and honest about its terminal-UI barriers.
See **[ACCESSIBILITY.md](ACCESSIBILITY.md)** for our accessibility commitment,
supported environments, known limitations, and how to report a barrier
(GitHub issues with `Accessibility:` in the title).

## Troubleshooting

- **`sudo: tdmon: command not found`** — your sudo `secure_path` excludes
  `/usr/local/bin`. Use `sudo ./install.sh` (it also installs to `/usr/sbin`).
- **Injection check warns/fails** — your adapter or driver may not support
  injection; try a known-good adapter (TL‑WN722N v2/v3, Alfa, etc.). On a TL-WN722N v2/v3, install the RTL8188EUS driver with [tp-link-tl-wn722n-v2-v3-kali-driver](https://github.com/dumaTd/tp-link-tl-wn722n-v2-v3-kali-driver).
- **No handshake captured** — the target needs at least one **connected device**
  to deauth. Watch the `CLNT` column; pick a network that shows clients.
- **Evil twin finds no victims / feels sluggish** — one radio time-shares
  between beaconing the clone and sending deauth bursts. It works, but a target
  with an active client nearby (and no PMF) pays off fastest.
- **Evil twin with PMF required** — forced deauth is ignored; the clone can
  still catch clients that roam to it naturally.
- **Evil twin on a hidden network** — enter the real SSID when prompted; there
  is nothing to clone otherwise.
- **Evil twin rejects the real password** — verification material is missing,
  stale, or for a different BSSID. Choose *Skip verification*, or recapture the
  target's handshake/PMKID and try again.
- **Display looks garbled / repeats** — run it in a real terminal, not a piped
  or non-TTY environment.

---

## License

[MIT](LICENSE) — do no harm, and only test what you're allowed to.
