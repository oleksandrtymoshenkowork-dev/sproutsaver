#!/bin/bash
# Что видит человек на Mac, когда открывает скачанный файл-установщик: архив и .command помечены «из интернета».
# Снимки экрана — в out. osascript может ждать разрешения вечно, поэтому у каждого вызова предел.
O="$PWD/out" T="$PWD"; mkdir -p "$O"; cd "$(mktemp -d)"
osa() { perl -e 'alarm shift; exec @ARGV' 8 osascript -e "$1" 2>&1; }
echo "== macOS $(sw_vers -productVersion) $(uname -m)"
cp "$T/install/SproutSaver-en-mac.zip" "Install Sprout Saver.zip"
xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;$(uuidgen)" "Install Sprout Saver.zip"
open "Install Sprout Saver.zip"; sleep 5
F=$(ls *.command); ls -l "$F"; xattr -l "$F"
open "$F" & sleep 8; screencapture -x "$O/gk-1.png"
ps -A -o args= | grep -c "[I]nstall Sprout Saver.command" | sed 's/^/запущен: /'
for p in CoreServicesUIAgent UserNotificationCenter; do osa "tell application \"System Events\" to tell process \"$p\" to get {value of every static text, name of every button} of window 1"; done
osa 'tell application "System Events" to tell process "CoreServicesUIAgent" to click button "Done" of window 1'
osa 'tell application "System Events" to key code 53'
open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Security" & sleep 7; screencapture -x "$O/gk-2.png"
osa 'tell application "System Settings" to quit'
open -a "Google Chrome" "chrome://extensions" & sleep 9; screencapture -x "$O/open-ext.png"
osa 'tell application "Google Chrome" to get URL of every tab of every window'
osa 'tell application "Google Chrome" to quit'
kill $(jobs -p) 2>/dev/null
exit 0
