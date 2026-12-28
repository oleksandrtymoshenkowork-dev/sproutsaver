#!/bin/sh
# Проверка установщика в чистом контейнере Linux (запускает test.yml на GitHub): ставит так, как написано на сайте,
# скачивает видео и звук, говорит с помощником как Chrome, чинит испорченное, удаляет. Аргументы: адрес пакета, пользователь.
BASE=$1 WHO=${2:-user}
if ! command -v curl >/dev/null || ! command -v tar >/dev/null || ! command -v gzip >/dev/null || ! command -v ps >/dev/null || ! command -v su >/dev/null; then
  { apt-get update && apt-get install -y curl ca-certificates procps || dnf install -y --allowerasing curl tar gzip procps-ng util-linux ||
    zypper -n install curl tar gzip procps || pacman -Sy --noconfirm curl tar gzip procps-ng; } >/tmp/pkg.log 2>&1 || tail -5 /tmp/pkg.log
fi
if [ "$WHO" = root ]; then H=/root; run() { sh -c "cd ~ && $1"; }
else useradd -m "$WHO"; H=/home/$WHO; run() { su "$WHO" -s /bin/sh -c "cd ~ && $1"; }; fi
fail=0
ok() { if [ "$1" = 0 ]; then echo "ок     $2"; else echo "ОШИБКА $2"; fail=1; fi; }
. /etc/os-release; echo "== $PRETTY_NAME $(uname -m), пользователь $WHO"

run "curl -fsSL --retry 5 $BASE/install.sh | SPROUT_BASE=$BASE sh -s uk" >/tmp/1.log 2>&1; [ $? = 0 ] && grep -q "Готово!" /tmp/1.log; ok $? "установка одной командой"; cat /tmp/1.log
S=$H/.local/share/SproutSaver C=$H/.local/bin/sproutsaver; [ "$WHO" = root ] && C=/usr/local/bin/sproutsaver
[ -n "$(run "$C --version")" ] && [ "$(run "$C --version")" = "$(sed -n 's/.*"version": "\(.*\)".*/\1/p' "$S/extension/manifest.json")" ]; ok $? "sproutsaver --version"

run "mkdir -p v && cd v && $C https://www.w3schools.com/html/mov_bbb.mp4" >/tmp/2.log 2>&1; ok $? "видео из терминала"; tail -2 /tmp/2.log
run "cd v && $C https://www.w3schools.com/html/mov_bbb.mp4 --mp3 && ls -A" >/tmp/3.log 2>&1; ok $? "MP3 из терминала"; tail -4 /tmp/3.log
[ -s "$(ls "$H"/v/*.mp4 | head -1)" ] && [ -s "$(ls "$H"/v/*.mp3 | head -1)" ] && [ ! -e "$H/v/.sprout-saver" ]; ok $? "оба файла на месте, видео не удалено"
run "$C https://example.com/" >/dev/null 2>&1; [ $? != 0 ]; ok $? "страница без видео — код ошибки"
run "$C 'https://www.youtube.com/watch?v=jNQXAC9IVRw' --to yt" >/tmp/4.log 2>&1 && echo "       YouTube: скачалось" || { echo "       YouTube из облака:"; grep ERROR /tmp/4.log | cut -c1-200; }

cp "$(dirname "$0")/protocol.py" /tmp/protocol.py; chmod a+r /tmp/protocol.py
run "'$S/python/bin/SproutSaver' /tmp/protocol.py '$S'"; ok $? "разговор с помощником, как у Chrome"

run "head -c 1000 /dev/zero > '$S/bin/deno'; curl -fsSL --retry 5 $BASE/install.sh | SPROUT_BASE=$BASE sh -s ru" >/tmp/5.log 2>&1; ok $? "установка поверх"
grep -q "yt-dlp уже есть" /tmp/5.log && grep -q "ffmpeg уже есть" /tmp/5.log && grep -q "deno не запускается" /tmp/5.log; ok $? "целое не качается, испорченное заменено"
[ -e "$S" ] && run "$C --remove" && [ ! -e "$S" ] && [ ! -e "$C" ] && ! ls "$H"/.config/*/NativeMessagingHosts/com.local.sproutsaver.json >/dev/null 2>&1; ok $? "удаление"
exit $fail
