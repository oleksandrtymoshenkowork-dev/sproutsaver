#!/bin/sh
# Установщик Sprout Saver для macOS и Linux: одна команда в терминале, её же выполняют скачанные файлы
# (Встановити Sprout Saver.command / .sh). Правами администратора не пользуется, ставит всё в одну папку.
#   curl -fsSL https://oleksandrtymoshenkowork-dev.github.io/sproutsaver/install.sh | sh -s uk
# Здесь только первый шаг: переносной Python и пакет. Остальное делает install.py из пакета.
# Повторный запуск — обновление и починка. Язык сообщений: uk, ru или en, без него — как в системе.
# Только возможности обычного sh: на Ubuntu это dash, на Mac — старый bash.
set -eu

BASE=${SPROUT_BASE:-https://raw.githubusercontent.com/oleksandrtymoshenkowork-dev/sproutsaver/main}
PYTHON=3.12.16
BUILD=20261215

say() { case $L in uk) echo "$1" ;; ru) echo "$2" ;; *) echo "$3" ;; esac; }
stop() { echo; say "Помилка: $1" "Ошибка: $2" "Error: $3" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

get() { # адрес файл — пять попыток (GitHub иногда отвечает 503), сначала во временный файл
  for try in 1 2 3 4 5; do
    if have curl; then curl -fsSL --connect-timeout 30 -o "$2.part" "$1" && mv "$2.part" "$2" && return 0
    else wget -q -T 30 -O "$2.part" "$1" && mv "$2.part" "$2" && return 0; fi
    sleep $((try * 3))
  done
  stop "не вдалося завантажити $1. Перевірте інтернет і запустіть ще раз." \
    "не получилось скачать $1. Проверьте интернет и запустите ещё раз." \
    "could not download $1. Check the internet connection and run it again."
}

sha256() {
  if have sha256sum; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

main() {
  SYSTEM=$(uname -s)
  L=${1:-}
  case $L in
    uk | ru | en) ;;
    *)
      if [ "$SYSTEM" = Darwin ]; then L=$(defaults read -g AppleLanguages 2>/dev/null | tr -d ' "(\n' | cut -c 1-2 || true)
      else L=$(printf %s "${LC_ALL:-${LANG:-en}}" | cut -c 1-2); fi
      case $L in uk | ru) ;; *) L=en ;; esac
      ;;
  esac

  # Под sudo всё попало бы в папку администратора, и браузер бы этого не увидел
  if [ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ]; then
    stop "запустіть без sudo: права адміністратора не потрібні." "запустите без sudo: права администратора не нужны." \
      "run it without sudo: administrator rights are not needed."
  fi

  CPU=$(uname -m)
  case $SYSTEM in
    Darwin)
      [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || true)" = 1 ] && CPU=arm64 # Терминал запущен через Rosetta
      if [ "$(sw_vers -productVersion | cut -d . -f 1)" -lt 12 ]; then
        stop "потрібна macOS 12 або новіша." "нужна macOS 12 или новее." "macOS 12 or later is required."
      fi
      D="$HOME/Library/Application Support/SproutSaver"
      case $CPU in
        arm64) T=aarch64-apple-darwin; SUM=608715a9847420a9928bdf8d2fb8138b85fdd688880a5f957c25513160597255 ;;
        *) T=x86_64-apple-darwin; SUM=c6383b7e07bfda82bde259e716b1a66b57e794601bc883c4a60a14d5685fa995 ;;
      esac
      ;;
    Linux)
      if ls /lib/ld-musl-* >/dev/null 2>&1; then
        stop "Alpine Linux не підтримується. Поставте завантажувач так: apk add yt-dlp ffmpeg deno" \
          "Alpine Linux не поддерживается. Поставьте загрузчик так: apk add yt-dlp ffmpeg deno" \
          "Alpine Linux is not supported. Install the downloader itself: apk add yt-dlp ffmpeg deno"
      fi
      D="${XDG_DATA_HOME:-$HOME/.local/share}/SproutSaver"
      case $CPU in
        x86_64 | amd64) T=x86_64-unknown-linux-gnu; SUM=482ab7e324d42b0701f9ae88a8a86e9591b84a9a89d69e91d760796474609aad ;;
        aarch64 | arm64) T=aarch64-unknown-linux-gnu; SUM=377068f63325422b75679c9c1b3f9a73d5630ea545b289cfe4bc6b969dfd1c20 ;;
        *) stop "процесор $CPU не підтримується." "процессор $CPU не поддерживается." "$CPU processors are not supported." ;;
      esac
      ;;
    *) stop "система $SYSTEM не підтримується." "система $SYSTEM не поддерживается." "$SYSTEM is not supported." ;;
  esac
  for tool in tar gzip; do
    have $tool || stop "бракує програми $tool. Встановіть її й запустіть ще раз." "не хватает программы $tool. Установите её и запустите ещё раз." \
      "$tool is missing. Install it and run this again."
  done
  have curl || have wget || stop "бракує програми curl. Встановіть її й запустіть ще раз." \
    "не хватает программы curl. Установите её и запустите ещё раз." "curl is missing. Install it and run this again."

  mkdir -p "$D/tmp"
  PY="$D/python/bin/SproutSaver"
  if ! "$PY" -E -s -c "import json, lzma, ssl, urllib.request, zipfile" >/dev/null 2>&1; then
    say "Завантажую Python (25 МБ)..." "Скачиваю Python (25 МБ)..." "Downloading Python (25 MB)..."
    get "https://github.com/astral-sh/python-build-standalone/releases/download/$BUILD/cpython-$PYTHON%2B$BUILD-$T-install_only_stripped.tar.gz" "$D/tmp/python.tar.gz"
    if [ "$(sha256 "$D/tmp/python.tar.gz")" != "$SUM" ]; then
      rm -f "$D/tmp/python.tar.gz"
      stop "файл Python завантажився пошкодженим. Запустіть ще раз." "файл Python скачался повреждённым. Запустите ещё раз." \
        "the Python file is damaged. Run it again."
    fi
    rm -rf "$D/python"
    tar xzf "$D/tmp/python.tar.gz" -C "$D"
    rm -f "$D/tmp/python.tar.gz"
    # Копия под своим именем: macOS показывает его, когда спрашивает доступ к папке «Загрузки»
    cp "$D/python/bin/python3.12" "$PY"
  fi

  say "Завантажую останню версію Sprout Saver..." "Скачиваю последнюю версию Sprout Saver..." "Downloading the latest Sprout Saver..."
  rm -rf "$D/tmp/setup"
  get "$BASE/release/SproutSaver.zip" "$D/tmp/setup.zip"
  "$PY" -E -s -m zipfile -e "$D/tmp/setup.zip" "$D/tmp/setup"
  rm -f "$D/tmp/setup.zip"
  "$PY" -E -s "$D"/tmp/setup/*/files/install.py "$L" </dev/null
  rm -rf "$D/tmp/setup"
}

main "$@"
