#!/usr/bin/env bash
#
# Automated non-wireless test suite for tdmon.
# Usage: bash tests/test_tdmon.sh
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TDMON="$REPO_DIR/tdmon"
INSTALLER="$REPO_DIR/install.sh"

TMP_ROOT="$(mktemp -d /tmp/tdmon-suite.XXXXXX)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS=0
FAIL=0

ok_test()   { PASS=$((PASS + 1)); printf '  [PASS] %s\n' "$1"; }
fail_test() { FAIL=$((FAIL + 1)); printf '  [FAIL] %s\n' "$1" >&2; }

assert_eq() {
  local got="$1" want="$2" name="$3"
  if [[ "$got" == "$want" ]]; then
    ok_test "$name"
  else
    fail_test "$name (got: '$got', want: '$want')"
  fi
}

printf 'Running tdmon test suite...\n'

# 1. Static checks
bash -n "$TDMON" "$INSTALLER" "${BASH_SOURCE[0]}"
ok_test "bash -n syntax check"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S warning "$TDMON" "$INSTALLER" "${BASH_SOURCE[0]}"
  ok_test "shellcheck -S warning"
fi

# 2. CLI flags
v_out="$("$TDMON" --version)"
[[ "$v_out" =~ ^tdmon\ 1\.[0-9]+$ ]] && ok_test "--version output ($v_out)" || fail_test "--version output ($v_out)"
b_out="$("$TDMON" --banner 2 --version)"
assert_eq "$b_out" "$v_out" "--banner N followed by --version"
"$TDMON" --help >/dev/null && ok_test "--help exits 0"
if "$TDMON" --banner 9 >/dev/null 2>&1; then fail_test "invalid --banner should fail"; else ok_test "invalid --banner rejected"; fi
if "$TDMON" --no-such-flag >/dev/null 2>&1; then fail_test "unknown flag should fail"; else ok_test "unknown flag rejected"; fi

# 3. Source tdmon without triggering main() or EXIT traps
export HOME="$TMP_ROOT/home"
export TDMON_OUT_BASE="$TMP_ROOT/out"
export TDMON_LOOT_BASE="$TMP_ROOT/loot"
mkdir -p "$HOME" "$TDMON_OUT_BASE" "$TDMON_LOOT_BASE"
# shellcheck source=../tdmon
source "$TDMON"
init_paths "$TMP_ROOT/work"
mkdir -p "$WORK"
ok_test "source tdmon with init_paths"

# 4. Config loading (no trailing newline + invalid values rejected)
mkdir -p "$CONFIG_DIR"
printf 'CFG_TIMEOUT=notanumber\nCFG_BANNER=9\nCFG_DEAUTH=weird\nCFG_BELL=1\nCFG_LOOT=1' > "$CONFIG_FILE"
CFG_TIMEOUT=0; CFG_BANNER=0; CFG_DEAUTH=ask; CFG_BELL=0; CFG_LOOT=0
load_config
assert_eq "$CFG_TIMEOUT" "0" "load_config rejects non-numeric timeout"
assert_eq "$CFG_BANNER"  "0" "load_config rejects out-of-range banner"
assert_eq "$CFG_DEAUTH"  "ask" "load_config rejects invalid deauth mode"
assert_eq "$CFG_BELL"    "1" "load_config parses valid bell flag"
assert_eq "$CFG_LOOT"    "1" "load_config parses last line without trailing newline"

# 5. CSV parsing and sorting (-1 RSSI must sort after real signals)
cat > "${SCAN_PREFIX}-01.csv" <<'CSV'
BSSID, First time seen, Last time seen, channel, Speed, Privacy, Cipher, Authentication, Power, # beacons, # IV, LAN IP, ID-length, ESSID, Key
AA:AA:AA:AA:AA:AA, 2026-12-14, 2026-12-14, 6, 54, WPA2, CCMP, PSK, -1, 10, 0, 0.0.0.0, 7, Unknown,
BB:BB:BB:BB:BB:BB, 2026-12-14, 2026-12-14, 1, 54, WPA2, CCMP, PSK, -80, 10, 0, 0.0.0.0, 4, Weak,
CC:CC:CC:CC:CC:CC, 2026-12-14, 2026-12-14, 11, 54, WPA2, CCMP, PSK, -42, 10, 0, 0.0.0.0, 6, Strong,
DD:DD:DD:DD:DD:DD, 2026-12-14, 2026-12-14, 36, 54, WPA2, CCMP, PSK, -60, 10, 0, 0.0.0.0, 0, ,

Station MAC, First time seen, Last time seen, Power, # packets, BSSID, Probed ESSIDs
11:22:33:44:55:66, 2026-12-14, 2026-12-14, -50, 5, CC:CC:CC:CC:CC:CC,
22:33:44:55:66:77, 2026-12-14, 2026-12-14, -55, 2, CC:CC:CC:CC:CC:CC,
CSV
load_sorted
assert_eq "${#B_BSSID[@]}" "4" "load_sorted counts 4 APs"
assert_eq "${B_ESSID[0]}:${B_ESSID[1]}:${B_ESSID[2]}:${B_ESSID[3]}" "Strong::Weak:Unknown" "load_sorted orders -42 > -60 > -80 > -1"
assert_eq "${B_CLIENTS[0]}" "2" "load_sorted counts associated clients"
assert_eq "${B_PWR[3]}" "-1" "load_sorted preserves -1 display power"

# 6. Fingerprinting helpers
assert_eq "$(brand_key "JioFiber-5G")" "jio" "brand_key detects Jio"
assert_eq "$(brand_key "Airtel_Xstream_123")" "airtel" "brand_key detects Airtel"
assert_eq "$(brand_key "TP-Link_Archer_C6")" "tplink" "brand_key detects TP-Link"
assert_eq "$(essid_model "TP-Link_Archer_C6_5G")" "Archer_C6" "essid_model extracts Archer model"
assert_eq "$(brand_host "jio")" "jiofiber.lan" "brand_host maps Jio host"
assert_eq "$(oui_vendor "02:11:22:33:44:55")" "" "oui_vendor skips locally administered MACs"

# 7. Offline crack_file (.CAP without tshark) + hc22000_target_meta + output_dir
FAKEBIN="$TMP_ROOT/fakebin"
mkdir -p "$FAKEBIN"
ln -s "$(command -v basename)" "$FAKEBIN/basename"
ln -s "$(command -v awk)" "$FAKEBIN/awk"
touch "$WORK/empty.CAP"
out_notshark="$(PATH="$FAKEBIN" crack_file "$WORK/empty.CAP" 2>&1 || true)"
[[ "$out_notshark" == *"hcxtools isn't installed"* ]] \
  && ok_test "crack_file .CAP handles missing tshark without set -u crash" \
  || fail_test "crack_file .CAP without tshark unexpected output: $out_notshark"

python3 - <<'PY' "$WORK/sample.hc22000"
import sys, hashlib, hmac
pw = "MySecretPass99"
ssid = b"TestLabNet"
mac_ap = bytes.fromhex("aabbccddeeff")
mac_sta = bytes.fromhex("112233445566")
anonce = bytes.fromhex("11" * 32)
snonce = bytes.fromhex("22" * 32)

pmk = hashlib.pbkdf2_hmac("sha1", pw.encode(), ssid, 4096, 32)
pmkid = hmac.new(pmk, b"PMK Name" + mac_ap + mac_sta, hashlib.sha1).digest()[:16]
line1 = f"WPA*01*{pmkid.hex()}*{mac_ap.hex()}*{mac_sta.hex()}*{ssid.hex()}***"

eapol_body = bytearray(117)
eapol_body[0] = 0x02
eapol_body[1:3] = (0x010a).to_bytes(2, "big")
eapol_body[3:5] = (16).to_bytes(2, "big")
eapol_body[13:45] = snonce
eapol_body[93:95] = (22).to_bytes(2, "big")
eapol_body[95:117] = bytes.fromhex("30140100000fac040100000fac040100000fac020000")
eapol_zero = bytes([0x01, 0x03]) + (117).to_bytes(2, "big") + bytes(eapol_body)

out, i = b"", 0
while len(out) < 48:
    out += hmac.new(pmk, b"Pairwise key expansion\x00" + min(mac_ap, mac_sta) + max(mac_ap, mac_sta) + min(anonce, snonce) + max(anonce, snonce) + bytes([i]), hashlib.sha1).digest()
    i += 1
kck = out[:16]
mic = hmac.new(kck, eapol_zero, hashlib.sha1).digest()[:16]
line2 = f"WPA*02*{mic.hex()}*{mac_ap.hex()}*{mac_sta.hex()}*{ssid.hex()}*{anonce.hex()}*{eapol_zero.hex()}*02"

open(sys.argv[1], "w").write(line1 + "\n" + line2 + "\n")
PY

T_BSSID=""; T_ESSID=""
hc22000_target_meta "$WORK/sample.hc22000"
assert_eq "$T_BSSID" "AA:BB:CC:DD:EE:FF" "hc22000_target_meta extracts BSSID"
assert_eq "$T_ESSID" "TestLabNet" "hc22000_target_meta extracts ESSID"
CFG_LOOT=0
assert_eq "$(output_dir)" "$TDMON_OUT_BASE" "output_dir uses base dir when CFG_LOOT=0"
CFG_LOOT=1
assert_eq "$(output_dir)" "$TDMON_LOOT_BASE/TestLabNet_AABBCCDDEEFF" "output_dir uses loot_dir when CFG_LOOT=1 and BSSID known"

# 8. Evil Twin portal.py verification (PMKID + 4-way handshake + HTTP POST)
PORTAL_PY="$WORK/portal_test.py"
python3 - <<'PY' "$TDMON" "$PORTAL_PY"
import sys
src = open(sys.argv[1]).read()
py = src.split("cat > \"$WORK/portal.py\" <<'PYEOF'\n")[1].split("\nPYEOF")[0]
open(sys.argv[2], "w").write(py)
PY

python3 - <<'PY' "$PORTAL_PY" "$WORK/sample.hc22000" "$WORK/creds.tsv" "$WORK/wrong.tsv"
import sys, socket, subprocess, time, urllib.request, urllib.parse

portal_py, hc_path, creds_path, wrong_path = sys.argv[1:5]
with socket.socket() as s:
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]

proc = subprocess.Popen(
    ["python3", "-u", portal_py, "127.0.0.1", str(port), creds_path,
     "TestLabNet", "tplink", "", hc_path, "", "AA:BB:CC:DD:EE:FF", wrong_path],
    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
)
try:
    url = f"http://127.0.0.1:{port}/"
    for _ in range(30):
        try:
            with urllib.request.urlopen(url, timeout=1) as r:
                assert r.status == 200
                break
        except Exception:
            time.sleep(0.1)
    else:
        raise RuntimeError("portal.py failed to start")

    def post(pw):
        data = urllib.parse.urlencode({"wifi_password": pw}).encode()
        req = urllib.request.Request(f"http://127.0.0.1:{port}/login", data=data, method="POST")
        req.add_header("Host", "tplinkwifi.net")
        with urllib.request.urlopen(req, timeout=5) as r:
            return r.read().decode("utf-8")

    bad1 = post("1234")
    assert "Incorrect Wi-Fi password" in bad1, "short password should be rejected"
    bad2 = post("WrongPass123")
    assert "Incorrect Wi-Fi password" in bad2, "wrong password should be rejected"
    good = post("MySecretPass99")
    assert "Connection restored" in good, "valid password should be accepted"

    wrong_lines = open(wrong_path).read().strip().splitlines()
    creds_lines = open(creds_path).read().strip().splitlines()
    assert len(wrong_lines) == 2, f"expected 2 wrong attempts, got {len(wrong_lines)}"
    assert len(creds_lines) == 1 and "MySecretPass99" in creds_lines[0], f"unexpected creds: {creds_lines}"
finally:
    proc.terminate()
    proc.wait(timeout=5)
PY
ok_test "portal.py rejects wrong/short passwords and accepts verified WPA2 passphrase"

# 8b. WPA2 4-way MIC path on its own (without a PMKID line to short-circuit it)
python3 - <<'PY' "$PORTAL_PY" "$WORK/sample.hc22000" "$WORK/wpa2only.hc22000" "$WORK/creds_wpa2.tsv" "$WORK/wrong_wpa2.tsv"
import sys, socket, subprocess, time, urllib.request, urllib.parse

portal_py, both_path, hc_path, creds_path, wrong_path = sys.argv[1:6]
lines = [l for l in open(both_path) if l.startswith("WPA*02*")]
assert len(lines) == 1, "expected one WPA*02 handshake line"
open(hc_path, "w").writelines(lines)

with socket.socket() as s:
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]

proc = subprocess.Popen(
    ["python3", "-u", portal_py, "127.0.0.1", str(port), creds_path,
     "TestLabNet", "tplink", "", hc_path, "", "AA:BB:CC:DD:EE:FF", wrong_path],
    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
)
try:
    url = f"http://127.0.0.1:{port}/"
    for _ in range(30):
        try:
            with urllib.request.urlopen(url, timeout=1) as r:
                break
        except Exception:
            time.sleep(0.1)
    else:
        raise RuntimeError("portal.py failed to start (WPA2-only)")

    def post(pw):
        data = urllib.parse.urlencode({"wifi_password": pw}).encode()
        req = urllib.request.Request(url + "login", data=data, method="POST")
        req.add_header("Host", "tplinkwifi.net")
        with urllib.request.urlopen(req, timeout=5) as r:
            return r.read().decode("utf-8")

    assert "Incorrect Wi-Fi password" in post("WrongPass123")
    assert "Connection restored" in post("MySecretPass99")
finally:
    proc.terminate()
    proc.wait(timeout=5)

assert len(open(wrong_path).read().strip().splitlines()) == 1, "expected 1 wrong attempt"
assert len(open(creds_path).read().strip().splitlines()) == 1, "expected 1 verified password"
PY
ok_test "portal.py verifies WPA2 4-way MIC without a PMKID line"

# 8c. Captive-portal probes: Apple gets login page 200, Android gets 302
python3 - <<'PY' "$PORTAL_PY" "$WORK/probe_creds.tsv" "$WORK/probe_wrong.tsv"
import sys, socket, subprocess, time, http.client

portal_py, creds_path, wrong_path = sys.argv[1:4]
with socket.socket() as s:
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]

proc = subprocess.Popen(
    ["python3", "-u", portal_py, "127.0.0.1", str(port), creds_path,
     "Hacker", "tplink", "", "", "", "AA:BB:CC:DD:EE:FF", wrong_path],
    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
)
try:
    for _ in range(30):
        try:
            c = http.client.HTTPConnection("127.0.0.1", port, timeout=1)
            c.request("GET", "/", headers={"Host": "tplinkwifi.net"})
            c.getresponse().read()
            c.close()
            break
        except Exception:
            time.sleep(0.1)
    else:
        raise RuntimeError("portal.py failed to start for probe test")

    def get(path, host):
        c = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
        c.request("GET", path, headers={"Host": host})
        r = c.getresponse()
        body = r.read().decode("utf-8", "replace")
        loc = r.getheader("Location")
        c.close()
        return r.status, body, loc

    st, body, _ = get("/hotspot-detect.html", "captive.apple.com")
    assert st == 200 and "Wi-Fi Security Update" in body, f"Apple probe failed: {st}"
    st, _, loc = get("/generate_204", "connectivitycheck.gstatic.com")
    assert st == 302 and loc == "http://tplinkwifi.net/", f"Android probe failed: {st} {loc}"
    st, body, _ = get("/", "tplinkwifi.net")
    assert st == 200 and "Hacker" in body and "wifi_password" in body, "portal page missing"
    st, body, _ = get("/", "127.0.0.1")
    assert st == 200 and "Hacker" in body, "portal bound-address page missing"
finally:
    proc.terminate()
    proc.wait(timeout=5)
PY
ok_test "portal.py serves captive probes for Apple and Android"

grep -q 'dhcp-option=114,http://$(brand_host "\$T_BRAND")/' "$TDMON" \
  && ok_test "dnsmasq advertises RFC 8910 captive-portal URL (option 114)" \
  || fail_test "dnsmasq option 114 missing"

# 9. Rogue AP helpers: naming, clients, domains, events, finalize
assert_eq "$(rogue_ssid_slug 'My Net! 5G')" "My_Net__5G" "rogue_ssid_slug sanitizes SSID"
assert_eq "$(rogue_ssid_slug '')" "hidden" "rogue_ssid_slug maps empty to hidden"
assert_eq "$(rogue_os_guess 'Galaxy-S23')" "Android" "rogue_os_guess detects Android"
assert_eq "$(rogue_os_guess 'DESKTOP-ABC')" "Windows" "rogue_os_guess detects Windows"
assert_eq "$(rogue_os_guess 'iPhone.local')" "iOS/macOS" "rogue_os_guess detects Apple"

ROGUE_BASE="$TMP_ROOT/rogue-loot"
mkdir -p "$ROGUE_BASE"
DEST1="$(rogue_loot_dest "$ROGUE_BASE" "My Net!" 20261219_101500)"
assert_eq "$DEST1" "$ROGUE_BASE/rogue-ap_My_Net__20261219_101500" "rogue_loot_dest sanitizes SSID"
mkdir -p "$DEST1"
DEST2="$(rogue_loot_dest "$ROGUE_BASE" "My Net!" 20261219_101500)"
assert_eq "$DEST2" "$ROGUE_BASE/rogue-ap_My_Net__20261219_101500-2" "rogue_loot_dest avoids collisions"

RSTAGE="$WORK/rogue_test"
mkdir -p "$RSTAGE/logs"
cat > "$RSTAGE/logs/airbase.log" <<'EOF'
19/12/2026 10:14:02  Client aa:bb:cc:dd:ee:ff associated (WPA2-PSK)
19/12/2026 10:20:00  Client aa:bb:cc:dd:ee:ff disassociated
EOF
cat > "$RSTAGE/leases" <<'EOF'
1766140000 aa:bb:cc:dd:ee:ff 192.168.66.10 Galaxy-S23 *
1766140100 11:22:33:44:55:66 192.168.66.11 DESKTOP-ABC *
EOF
cat > "$RSTAGE/logs/dnsmasq.log" <<'EOF'
Dec 19 10:14:03 dnsmasq[123]: query[A] example.com from 192.168.66.10
Dec 19 10:14:04 dnsmasq[123]: query[A] example.com from 192.168.66.10
Dec 19 10:15:00 dnsmasq[123]: query[A] connectivitycheck.gstatic.com from 192.168.66.11
Dec 19 10:14:10 dnsmasq-dhcp[123]: DHCPACK(at0) 192.168.66.10 aa:bb:cc:dd:ee:ff Galaxy-S23
EOF
assert_eq "$(rogue_live_clients "$RSTAGE/leases" "$RSTAGE/logs/airbase.log")" "2" "rogue_live_clients counts leases/associations"

rogue_write_clients "$RSTAGE/logs/airbase.log" "$RSTAGE/leases" "$RSTAGE/clients.tsv"
clients_hdr="$(head -n1 "$RSTAGE/clients.tsv")"
assert_eq "$clients_hdr" $'mac\tvendor\tip\thostname\tos_guess\tfirst_seen\tlast_seen\tstatus' "rogue clients.tsv header"
grep -q $'aa:bb:cc:dd:ee:ff\t.*\t192.168.66.10\tGalaxy-S23\tAndroid\t19/12/2026 10:14:02\t19/12/2026 10:20:00\tdisassociated' "$RSTAGE/clients.tsv" \
  && ok_test "rogue clients.tsv merges association events and leases" \
  || fail_test "rogue clients.tsv merge output unexpected: $(cat "$RSTAGE/clients.tsv")"
grep -q $'11:22:33:44:55:66\t.*\t192.168.66.11\tDESKTOP-ABC\tWindows\t' "$RSTAGE/clients.tsv" \
  && ok_test "rogue clients.tsv includes DHCP-only clients" \
  || fail_test "rogue clients.tsv missing DHCP-only client"

rogue_write_domains "$RSTAGE/logs/dnsmasq.log" "$RSTAGE/leases" "" "$RSTAGE/domains.tsv"
head -n1 "$RSTAGE/domains.tsv" | grep -q $'client_mac\tclient_ip\tdomain\tsource\tfirst_seen\tlast_seen\thits' \
  && ok_test "rogue domains.tsv header" || fail_test "rogue domains.tsv header unexpected"
grep -q $'aa:bb:cc:dd:ee:ff\t192.168.66.10\texample.com\tdns\t2026-12-19 10:14:03\t2026-12-19 10:14:04\t2' "$RSTAGE/domains.tsv" \
  && ok_test "rogue domains.tsv dedupes and maps DNS to client MAC" \
  || fail_test "rogue domains.tsv DNS rows unexpected: $(cat "$RSTAGE/domains.tsv")"

rogue_write_events "$RSTAGE/logs/airbase.log" "$RSTAGE/logs/dnsmasq.log" "$RSTAGE/events.log"
grep -q $'2026-12-19 10:14:10\tdhcp-ack\taa:bb:cc:dd:ee:ff\t192.168.66.10\tGalaxy-S23' "$RSTAGE/events.log" \
  && grep -q $'2026-12-19 10:14:02\tassociate\t' "$RSTAGE/events.log" \
  && ok_test "rogue events.log normalizes association and DHCP events" \
  || fail_test "rogue events.log unexpected: $(cat "$RSTAGE/events.log")"

printf 'not-a-real-pcap' > "$RSTAGE/capture.pcap"
TDMON_LOOT_BASE="$ROGUE_BASE"
LOOTDIR="$(rogue_finalize "$RSTAGE" "My Net!" 6 wlan0mon 1797660000 1797660600)"
[[ -d "$LOOTDIR" && -f "$LOOTDIR/README.txt" && -f "$LOOTDIR/clients.tsv" \
   && -f "$LOOTDIR/domains-visited.tsv" && -f "$LOOTDIR/events.log" \
   && -f "$LOOTDIR/capture.pcap" && -f "$LOOTDIR/logs/airbase.log" \
   && -f "$LOOTDIR/logs/dnsmasq.log" ]] \
  && ok_test "rogue_finalize builds structured loot folder" \
  || fail_test "rogue_finalize layout incomplete under $ROGUE_BASE: $(find "$LOOTDIR" 2>/dev/null)"
[[ "$(stat -c %a "$LOOTDIR" 2>/dev/null)" == "700" && "$(stat -c %a "$LOOTDIR/clients.tsv" 2>/dev/null)" == "600" ]] \
  && ok_test "rogue_finalize sets folder 700 / files 600" \
  || fail_test "rogue_finalize permissions unexpected"
grep -q 'SSID       : My Net!' "$LOOTDIR/README.txt" \
  && grep -q 'HTTPS/TLS page content' "$LOOTDIR/README.txt" \
  && ok_test "rogue README records session details and HTTPS caveat" \
  || fail_test "rogue README missing expected content"
[[ ! -e "$LOOTDIR/http-objects" ]] \
  && ok_test "rogue_finalize omits empty http-objects folder" \
  || fail_test "rogue_finalize should omit empty http-objects"

# No capture present -> no capture.pcap, README says not captured
NO_PCAP_STAGE="$WORK/rogue_nopcap"
mkdir -p "$NO_PCAP_STAGE/logs"
: > "$NO_PCAP_STAGE/logs/airbase.log"
LOOTDIR2="$(rogue_finalize "$NO_PCAP_STAGE" "Hidden Lab" 11 wlan0mon 1797660000 1797660060)"
[[ -d "$LOOTDIR2" && ! -e "$LOOTDIR2/capture.pcap" ]] \
  && grep -q 'Packet cap : not captured' "$LOOTDIR2/README.txt" \
  && ok_test "rogue_finalize handles a session without pcap" \
  || fail_test "rogue_finalize no-pcap session unexpected"

# 10. Installer uses symlinks rather than drifting copies
grep -q 'ln -sfn "$SRC" "$t"' "$INSTALLER" && ! grep -q 'install -m 0755 "$SRC"' "$INSTALLER" \
  && ok_test "install.sh links tdmon instead of copying" \
  || fail_test "install.sh should symlink tdmon"

printf '\nResults: %d passed, %d failed\n' "$PASS" "$FAIL"
(( FAIL == 0 ))
