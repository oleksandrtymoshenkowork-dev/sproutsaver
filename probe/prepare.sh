mkdir -p out; exec > >(tee out/prepare.txt) 2>&1
sw_vers; uname -m; csrutil status; spctl --status
case $(uname -m) in arm64) P=aarch64; F=arm64;; *) P=x86_64; F=x64;; esac
D="$HOME/Library/Application Support/SproutProbe"; mkdir -p "$D/host" "$D/bin"
curl -fsSL "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.12.16%2B20261215-$P-apple-darwin-install_only_stripped.tar.gz" | tar xz -C "$D"
cp "$D/python/bin/python3.12" "$D/python/bin/SproutSaver"
codesign -dv "$D/python/bin/SproutSaver"; codesign -v "$D/python/bin/SproutSaver" && echo SIGN_OK
"$D/python/bin/SproutSaver" -c "import sys,ssl,urllib.request as u,sqlite3,ctypes; print('PY',sys.version,sys.prefix); print('HTTPS',u.urlopen('https://raw.githubusercontent.com/oleksandrtymoshenkowork-dev/sproutsaver/main/release/version.json',timeout=30).read())"
curl -fsSL -o "$D/bin/yt-dlp" https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_macos; chmod +x "$D/bin/yt-dlp"
for i in 1 2 3; do /usr/bin/time "$D/bin/yt-dlp" --version; done
for t in ffmpeg ffprobe; do curl -fsSL https://github.com/eugeneware/ffmpeg-static/releases/download/b6.1.1/$t-darwin-$F.gz | gunzip > "$D/bin/$t"; chmod +x "$D/bin/$t"; done
"$D/bin/ffmpeg" -hide_banner -version | head -1; "$D/bin/ffprobe" -hide_banner -version | head -1
"$D/bin/ffmpeg" -hide_banner -encoders 2>/dev/null | grep -E 'libvpx|libopus|libmp3lame|libx264 |  aac |mjpeg|png' 
cp probe/host.py "$D/host/"; cp probe/host.sh "$D/host/"; chmod +x "$D/host/host.sh"
