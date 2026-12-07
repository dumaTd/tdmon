#!/usr/bin/env python3
"""Common default/router/ISP WPA key *patterns* seen in India (educational). 8..63 chars."""
import itertools, random
isp="jio airtel bsnl act hathway excitel tikona mtnl vodafone idea railwire gtpl den spectra dishnet youbroadband alliance nextra siti connect fibernet gigatel asianet".split()
brand="dlink tplink netgear tenda binatone digisol iball syrotech beetel huawei zte nokia prolink dbc gpon cambium mercusys".split()
pwbase="admin password welcome support service user guest root login changeme default wireless internet broadband router modem".split()
words="wifi net fiber fibernet broadband home router modem secure".split()
nums="12345678 1234567890 123456789 11111111 00000000 88888888 12341234 123456789 87654321 admin123 1234 123456 98765432 00000000 12121212 11223344".split()
out=set()
def add(s):
    if 8<=len(s)<=63: out.add(s)
# standalone common defaults
for p in pwbase+nums:
    add(p); add(p+"123"); add(p+"@123"); add(p.capitalize()+"@123")
# isp / brand + number
for base in isp+brand:
    for n in nums+["@123","@1234","123","1234","12345","2024","2025","@12345","wifi123"]:
        add(base+n); add(base.capitalize()+n); add(base.upper()+n)
    for w in words:
        add(base+w); add(base+w+"123"); add(base+w+"@123"); add(base+"@"+w)
# user+pw style
for u,p in itertools.product(("admin","administrator","user","support","guest"),("admin","password","123456","12345678","@123","1234","changeme")):
    add(u+p); add(u+"@"+p); add(u+p+"123")
# DDMMYYYY dates (hugely common as WiFi keys)
for d in range(1,29):
    for m in range(1,13):
        for y in range(1980,2025):
            add(f"{d:02d}{m:02d}{y}")
c=sorted(out); random.seed(1947); random.shuffle(c); c=c[:10000]
open("router-defaults-india-10k.txt","w").write("\n".join(c)+"\n"); print("router-defaults:",len(c))
