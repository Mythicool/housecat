#!/usr/bin/env bash
# Pushes main and browser to GitHub (only the main session does that). When this computer cannot look up github.com (24 Dec 2026: every DNS server timed out, https worked), it asks 1.1.1.1 over https. The certificate is checked as always.
cd "$(dirname "$0")/.."; timeout 20 git push -q origin main browser 2>/dev/null || { IP=$(timeout 15 curl -s -H "accept: application/dns-json" "https://1.1.1.1/dns-query?name=github.com&type=A" | grep -oE '"data":"[0-9.]+"' | head -1 | grep -oE "[0-9.]+"); [ -n "$IP" ] && timeout 60 git -c http.curloptResolve="github.com:443:$IP" push -q origin main browser; }
git status -sb | head -1
