#!/bin/bash
# Проверка на настоящем рабочем столе macOS или Linux (запускает test.yml на GitHub): файл-установщик, как его скачает
# человек, затем Chrome и Edge с кнопкой на видео, команда sproutsaver, установка поверх, удаление. Аргумент — адрес пакета.
BASE=$1 O="$PWD/out" T="$PWD"; mkdir -p "$O"
fail=0
ok() { if [ "$1" = 0 ]; then echo "ок     $2"; else echo "ОШИБКА $2"; fail=1; fi; }
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; } # osascript зависает, если macOS ждёт разрешения
echo "== $(uname -s) $(uname -m) $(sw_vers -productVersion 2>/dev/null || . /etc/os-release && echo "$PRETTY_NAME")"
W=$(mktemp -d); cd "$W"
if [ "$(uname -s)" = Darwin ]; then
  S="$HOME/Library/Application Support/SproutSaver" D="$HOME/Library/Application Support"
  shot() { screencapture -x "$O/$1.png"; }
  ditto -xk "$T/install/SproutSaver-uk-mac.zip" .
  F=$(ls *.command); ls -l "$F"
  CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" EDGE="/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
  CP="$D/Google/Chrome" EP="$D/Microsoft Edge"
else
  sudo apt-get update >/dev/null; sudo apt-get install -y --no-install-recommends xvfb xterm openbox imagemagick dbus-x11 thunar xclip xdotool >/dev/null 2>&1
  export DISPLAY=:99; Xvfb :99 -screen 0 1400x900x24 >/dev/null 2>&1 & sleep 2
  export DISPLAY=:99; eval "$(dbus-launch --sh-syntax)"; openbox >/dev/null 2>&1 &
  S="$HOME/.local/share/SproutSaver"
  shot() { import -window root "$O/$1.png"; }
  tar xzf "$T/install/SproutSaver-uk-linux.tar.gz"; F=$(ls *.sh); ls -l "$F"
  CHROME=/usr/bin/google-chrome EDGE=/usr/bin/microsoft-edge CP="$HOME/.config/google-chrome" EP="$HOME/.config/microsoft-edge"
fi
C="$HOME/.local/bin/sproutsaver"
[ -x "$F" ]; ok $? "файл из архива можно запускать"
# На сайте install.sh ещё нет — берём из тестовой ветки
perl -pi -e "s#^URL=.*#export SPROUT_BASE=$BASE\nURL=$BASE/install.sh#" "$F"; chmod +x "$F"
if [ "$(uname -s)" = Darwin ]; then open "$F"; else (setsid "./$F" </dev/null >/dev/null 2>&1 &); fi # как двойной щелчок
for _ in $(seq 100); do [ -x "$C" ] && break; sleep 2; done
sleep 3; shot install
[ -x "$C" ] && [ -x "$S/bin/deno" ]; ok $? "двойной щелчок по файлу всё поставил"
ls "$CP/NativeMessagingHosts" "$EP/NativeMessagingHosts"
if [ "$(uname -s)" = Darwin ]; then P=$(pbpaste); else P=$(timeout 5 xclip -o -selection clipboard); fi
[ "$P" = "$S/extension" ]; ok $? "путь к расширению скопирован"

mkdir n; cd n; npm init -y >/dev/null; npm i puppeteer-core >/dev/null 2>&1; cp "$T"/cloud/*.mjs .; mkdir -p out
limit 60 node unpacked.mjs "$CHROME" "$S/extension"; ok $? "подключение по шагам с сайта"; mv out/*.png "$O"
for B in chrome edge; do
  mkdir -p out; [ $B = chrome ] && E="$CHROME" N="$CP" || { E="$EDGE"; N="$EP"; }
  [ -x "$E" ] || { echo "       $B здесь не установлен"; continue; }
  rm -f "$HOME"/Downloads/{one,Урок,slow}* "$S/host/log.txt"
  echo "-- $B"; limit 280 node browser.mjs "$E" "$N" "$S"; ok $? "$B"
  for f in out/*.png; do mv "$f" "$O/$B-$(basename "$f")"; done
done
if [ "$(uname -s)" = Darwin ]; then
  tccutil reset SystemPolicyDownloadsFolder; rm -f "$HOME"/Downloads/{one,Урок}*
  echo "-- chrome, доступ к «Загрузкам» запрещён"; limit 90 node browser.mjs "$CHROME" "$CP" "$S" deny; ok $? "доступ запрещён"
  for f in out/*.png; do mv "$f" "$O/deny-$(basename "$f")"; done
  tccutil reset SystemPolicyDownloadsFolder
fi
cd ..

"$C" https://www.w3schools.com/html/mov_bbb.mp4 --to v >2.log 2>&1 && [ -s "v/mov_bbb [mov_bbb].mp4" ]; ok $? "видео из терминала"
"$C" "https://www.youtube.com/watch?v=jNQXAC9IVRw" --to yt >4.log 2>&1 && echo "       YouTube: скачалось" || { echo "       YouTube из облака:"; grep ERROR 4.log | cut -c1-160; }
rm -f "$HOME"/Downloads/slow*
"$S/python/bin/SproutSaver" "$T/cloud/protocol.py" "$S"; ok $? "разговор с помощником"
head -c 1000 /dev/zero >"$S/bin/ffprobe"
curl -fsSL --retry 5 "$BASE/install.sh" | SPROUT_BASE=$BASE sh -s ru >5.log 2>&1; grep -q "обновлён до версии" 5.log && grep -q "yt-dlp уже есть" 5.log && grep -q "ffmpeg не запускается" 5.log; ok $? "установка поверх чинит испорченное"
cat 5.log
"$C" --remove; [ ! -e "$S" ] && [ ! -e "$C" ] && [ ! -e "$CP/NativeMessagingHosts/com.local.sproutsaver.json" ]; ok $? "удаление"
exit $fail
