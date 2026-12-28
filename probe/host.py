import json, os, struct, subprocess, sys, threading, time
LOG = "/tmp/probe-host.log"
def log(*a):
    with open(LOG, "a") as f: f.write(time.strftime("%H:%M:%S ") + " ".join(map(str, a)) + "\n")
if "--worker" not in sys.argv:
    p = subprocess.Popen([sys.executable, "-u", __file__, "--worker"], start_new_session=True)
    log("parent", os.getpid(), "worker", p.pid, "chrome", os.getppid(), sys.argv[1:])
    os.close(0); os.close(1)
    sys.exit(p.wait())
def attempt(tag):
    d = os.path.expanduser("~/Downloads"); f = os.path.join(d, "probe-%s.txt" % tag)
    for name, act in (("write", lambda: open(f, "w").write("x")), ("rename", lambda: os.replace(f, f + ".b")), ("read", lambda: open(f + ".b").read()),
                      ("list", lambda: len(os.listdir(d))), ("child", lambda: subprocess.run([sys.executable, "-c", "import sys;open(sys.argv[1],'w').write('x')", f + ".c"], capture_output=True).returncode),
                      ("movies", lambda: open(os.path.expanduser("~/Movies/p.txt"), "w").write("x"))):
        t = time.time()
        try: r = act()
        except Exception as e: r = repr(e)
        log(tag, name, "->", r, "%.1fs" % (time.time() - t))
h = sys.stdin.buffer.read(4); m = json.loads(sys.stdin.buffer.read(struct.unpack("<I", h)[0]))
log("message", m); attempt(m["tag"])
d = json.dumps({"done": m["tag"]}).encode(); sys.stdout.buffer.write(struct.pack("<I", len(d)) + d); sys.stdout.buffer.flush()
def eof():
    while sys.stdin.buffer.read(1): pass
    log("EOF ppid", os.getppid())
    time.sleep(12); log("12s after EOF ppid", os.getppid()); attempt(m["tag"] + "-after"); log("finished"); os._exit(0)
eof()
