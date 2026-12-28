exec > >(tee out/gatekeeper.txt) 2>&1
O="$PWD/out"; W="$HOME/gk"; mkdir -p "$W"; cd "$W"
python3 - <<'P'
import zipfile
i = zipfile.ZipInfo("Install-Sprout-Saver.command", (2026, 12, 28, 12, 0, 0)); i.create_system = 3; i.external_attr = 0o100755 << 16; i.compress_type = 8
with zipfile.ZipFile("Sprout.zip", "w") as z: z.writestr(i, b"#!/bin/sh\necho RAN > /tmp/ran.txt\necho hello\n")
P
xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;$(uuidgen)" Sprout.zip
open Sprout.zip; sleep 6; ls -lR .; F=$(find . -name '*.command' | head -1); xattr -l "$F"
open "$F"; sleep 10; screencapture -x "$O/gk-1.png"; cat /tmp/ran.txt 2>/dev/null || echo NOT_RAN
for p in CoreServicesUIAgent UserNotificationCenter; do osascript -e "tell application \"System Events\" to tell process \"$p\" to get {value of every static text, name of every button} of window 1"; done
osascript -e 'tell application "System Events" to tell process "CoreServicesUIAgent" to click button "Done" of window 1'
open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Security"; sleep 8; screencapture -x "$O/gk-2.png"
osascript -e 'tell application "System Settings" to quit'
open -a "Google Chrome" "chrome://extensions"; sleep 12; screencapture -x "$O/open-ext.png"
osascript -e 'tell application "Google Chrome" to get URL of every tab of every window'
osascript -e 'tell application "Google Chrome" to quit'
