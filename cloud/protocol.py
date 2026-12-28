"""Говорит с установленным помощником как Chrome на macOS и Linux: через host.sh, с почти пустым окружением.
Проверяет отказ чужой ссылке, скачивание с длинным русским названием, паузу, отмену и то, что загрузка
доходит до конца, когда браузер закрылся и убил запущенный им процесс. Аргумент — папка установки."""
import http.server
import json
import os
import signal
import struct
import subprocess
import sys
import threading
import time

ROOT = sys.argv[1]
TITLE = "Урок 1. " + "Композиция и цвет " * 20
CLIP = b""
failures = 0


def check(ok, text):
    global failures
    failures += not ok
    print("  ок    " if ok else "  ОШИБКА", text, flush=True)


class Site(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        page = self.path.startswith("/page")
        body = ("<title>%s</title><video src='/fast.mp4'></video>" % TITLE).encode() if page else CLIP
        start = 0
        asked = self.headers.get("Range")
        if asked and not page:
            start = int(asked.split("=")[1].split("-")[0])
        part = body[start:]
        self.send_response(206 if asked and not page else 200)
        self.send_header("Content-Type", "text/html; charset=utf-8" if page else "video/mp4")
        self.send_header("Accept-Ranges", "bytes")
        if asked and not page:
            self.send_header("Content-Range", "bytes %d-%d/%d" % (start, len(body) - 1, len(body)))
        self.send_header("Content-Length", str(len(part)))
        self.end_headers()
        try:
            step = len(part) or 1 if "slow" not in self.path else 100_000
            for i in range(0, len(part), step):
                self.wfile.write(part[i:i + step])
                if "slow" in self.path:
                    time.sleep(0.2)
        except OSError:
            pass

    do_HEAD = do_GET

    def log_message(self, *a):
        pass


class Helper:
    def __init__(self):
        env = {"HOME": os.environ["HOME"], "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"}
        self.p = subprocess.Popen([os.path.join(ROOT, "host", "host.sh"), "chrome-extension://bcidiahbaobcegpipddiaclahocmafgp/"],
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=env, cwd=os.path.join(ROOT, "host"))
        self.seen = []
        threading.Thread(target=self.listen, daemon=True).start()

    def listen(self):
        while True:
            head = self.p.stdout.read(4)
            if len(head) < 4:
                self.seen.append({"id": "eof", "status": "eof"})
                return
            self.seen.append(json.loads(self.p.stdout.read(struct.unpack("<I", head)[0])))

    def send(self, message):
        data = json.dumps(message).encode()
        self.p.stdin.write(struct.pack("<I", len(data)) + data)
        self.p.stdin.flush()

    def wait(self, job, test, limit=40):
        end = time.time() + limit
        while time.time() < end:
            for m in list(self.seen):
                if m.get("id") == job and test(m):
                    return m
            time.sleep(0.1)
        print("    последние:", self.seen[-2:])
        return {}


def main():
    global CLIP
    tmp = os.path.join(ROOT, "tmp", "clip.mp4")
    subprocess.run([os.path.join(ROOT, "bin", "ffmpeg"), "-v", "error", "-y", "-f", "lavfi", "-i", "testsrc2=s=640x360:d=8",
                    "-f", "lavfi", "-i", "sine=d=8", "-c:v", "libx264", "-b:v", "3M", "-minrate", "3M", "-bufsize", "3M",
                    "-x264-params", "nal-hrd=cbr", "-c:a", "aac", "-shortest", tmp], check=True)
    with open(tmp, "rb") as f:
        CLIP = f.read()
    os.remove(tmp)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    base = "http://127.0.0.1:%d/" % server.server_port

    h = Helper()
    h.send({"id": "a", "url": "file:///etc/passwd"})
    check(h.wait("a", lambda m: m["status"] == "error").get("error") == "это не веб-ссылка", "чужая ссылка отклонена")
    h.send({"id": "b", "url": base + "page", "referer": base})
    done = h.wait("b", lambda m: m["status"] in ("done", "error"))
    name = os.path.basename(done.get("file", ""))
    check(os.path.isfile(done.get("file", "")) and len(name.encode()) <= 255, "длинное русское название: %d байт, %s…" % (len(name.encode()), name[:30]))
    folder = os.path.dirname(done.get("file", ""))
    print("    папка:", folder)
    h.send({"id": "m", "url": base + "fast.mp4", "referer": base, "audio": True, "format": "mp3"})
    done = h.wait("m", lambda m: m["status"] in ("done", "error"))
    check(done.get("file", "").endswith(".mp3") and os.path.dirname(done["file"]) == folder, "MP3 рядом с видео")

    h.send({"id": "s", "url": base + "slow1.mp4", "referer": base})
    h.wait("s", lambda m: m.get("percent", 0) > 10)
    t = time.time()
    h.send({"action": "pause", "id": "s"})
    check(h.wait("s", lambda m: m["status"] == "paused").get("status") == "paused", "пауза (%.1f с)" % (time.time() - t))
    check(any(n.startswith("slow1") and n.endswith(".part") for n in os.listdir(folder)), "недокачанная часть сохранена")
    h.seen.clear()
    h.send({"id": "s", "url": base + "slow1.mp4", "referer": base})
    done = h.wait("s", lambda m: m["status"] == "done")
    check(done and os.path.getsize(done["file"]) >= len(CLIP) * 0.9, "продолжение до конца")
    h.send({"id": "c", "url": base + "slow2.mp4", "referer": base})
    h.wait("c", lambda m: m.get("percent", 0) > 10)
    h.send({"action": "cancel", "id": "c"})
    h.wait("c", lambda m: m["status"] == "cancelled")
    check(not any(n.startswith("slow2") for n in os.listdir(folder)), "отмена убирает недокачанное")

    # Браузер закрыли посреди загрузки: каналы закрыты, через 2 секунды запущенный процесс убит
    h.send({"id": "q", "url": base + "slow3.mp4", "referer": base})
    h.wait("q", lambda m: m.get("percent", 0) > 10)
    h.p.stdin.close()
    time.sleep(2)
    h.p.send_signal(signal.SIGKILL)
    h.p.wait()
    end = time.time() + 40
    while time.time() < end and not any(n.startswith("slow3") and n.endswith(".mp4") for n in os.listdir(folder)):
        time.sleep(0.5)
    check(any(n.startswith("slow3") and n.endswith(".mp4") for n in os.listdir(folder)), "браузер закрыт — загрузка доделана")
    time.sleep(2)
    left = subprocess.run(["ps", "-A", "-o", "args="], capture_output=True, text=True).stdout
    check(os.path.join(ROOT, "host", "host.py") not in left, "помощник закрылся сам")

    # Помощник упал: Chrome должен узнать об этом сразу
    h = Helper()
    h.send({"id": "a", "url": "file:///"})
    h.wait("a", lambda m: True)
    for line in subprocess.run(["ps", "-A", "-o", "pid=,args="], capture_output=True, text=True).stdout.splitlines():
        if "--worker" in line and ROOT in line:
            os.kill(int(line.split()[0]), signal.SIGKILL)
    check(h.wait("eof", lambda m: True, 5) != {}, "падение помощника видно браузеру")
    sys.exit(1 if failures else 0)


main()
