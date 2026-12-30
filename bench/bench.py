import os, sys, time, json, shutil, signal, subprocess, statistics
# Usage, depuis la racine du dépôt :
#   mkdir -p /tmp/claude/tkdiff-bench && (cd /tmp/claude/tkdiff-bench && python3 "$OLDPWD/bench/gen.py")
#   xvfb-run -a -s "-screen 0 1280x900x24" python3 bench/bench.py full
# Il faut Xvfb, dbus-run-session, ImageMagick et les logiciels comparés.
# WINXMERGE=/chemin/vers/winxmerge choisit cet exécutable.
HERE = os.path.dirname(os.path.abspath(__file__))
B = os.environ.get("BENCH_DIR", "/tmp/claude/tkdiff-bench")
APPS = {
    "meld": ["meld"],
    "tkdiff": [os.path.join(HERE, "..", "tkdiff")],
    "winxmerge": [os.environ.get("WINXMERGE", "winxmerge")],
    "kdiff3": ["kdiff3"],
}
HZ = os.sysconf("SC_CLK_TCK")
def setup(app):
    """Fresh isolated profile, word wrap on, 1200x800 window."""
    home = f"{B}/home/{app}"
    shutil.rmtree(home, ignore_errors=True)
    cfg = home + "/.config"
    for d in (cfg + "/glib-2.0/settings", cfg + "/winxmerge", home + "/run"):
        os.makedirs(d, exist_ok=True)
    os.chmod(home + "/run", 0o700)
    open(cfg + "/glib-2.0/settings/keyfile", "w").write(
        "[org/gnome/meld]\nwrap-mode='word'\n\n[org/gnome/meld/window-state]\nwidth=1200\nheight=800\n")
    json.dump({"word_wrap": True, "show_toolbar": True, "window_width": 1200, "window_height": 800,
               "show_location_pane": True, "show_word_diff": True, "show_line_numbers": True,
               "syntax_highlighting": False, "detect_moved_lines": False, "font_size": 13},
              open(cfg + "/winxmerge/settings.json", "w"))
    open(home + "/.tkdiffrc", "w").write("define prefsVrsn 6.0\ndefine geometry 140x44\n")
    open(cfg + "/kdiff3rc", "w").write(
        "[Common]\nWordWrap=1\n[KDiff3 Options]\nWordWrap=true\n[General Options]\nWordWrap=1\n"
        "[MainWindow]\nWidth=1200\nHeight=800\nWidth 1280=1200\nHeight 900=800\n1280x900 screen: Width=1200\n1280x900 screen: Height=800\n1 screen: Width=1200\n1 screen: Height=800\nScreen0 width=1200\nScreen0 height=800\n")
    env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=cfg, XDG_DATA_HOME=home + "/data",
               XDG_CACHE_HOME=home + "/cache", XDG_RUNTIME_DIR=home + "/run",
               GSETTINGS_BACKEND="keyfile", NO_AT_BRIDGE="1")
    env.pop("WAYLAND_DISPLAY", None)
    return env
def procs():
    table = {}
    for p in os.listdir("/proc"):
        if p.isdigit():
            try:
                s = open(f"/proc/{p}/stat").read()
            except OSError:
                continue
            name = s[s.index("(") + 1:s.rindex(")")]
            f = s[s.rindex(")") + 2:].split()
            table[int(p)] = (name, int(f[1]), sum(int(x) for x in f[11:15]))
    return table
def tree(root):
    """The application and its children, without the private session bus."""
    t = procs()
    members = {root}
    while True:
        more = {p for p, v in t.items() if v[1] in members} - members
        if not more:
            break
        members |= more
    return {p: t[p] for p in members if p in t and not t[p][0].startswith("dbus")}
def pss(pids):
    total = 0
    for p in pids:
        try:
            for line in open(f"/proc/{p}/smaps_rollup"):
                if line.startswith("Pss:"):
                    total += int(line.split()[1])
        except OSError:
            pass
    return total / 1024
def run(app, name, shot=None, limit=90):
    env = setup(app)
    args = ["dbus-run-session", "--"] + APPS[app] + [f"{B}/{name}-a.txt", f"{B}/{name}-b.txt"]
    start = time.monotonic()
    proc = subprocess.Popen(args, env=env, cwd=B, stdout=subprocess.DEVNULL,
                            stderr=open(f"{B}/{app}.log", "w"), start_new_session=True)
    # Ready = the last moment the CPU was busy before 1.5 s of calm
    last_busy, history, cpu = 0.0, [], 0
    while True:
        time.sleep(0.05)
        now = time.monotonic() - start
        cpu = sum(v[2] for v in tree(proc.pid).values()) / HZ
        history.append((now, cpu))
        window = [c for t, c in history if t >= now - 0.3]
        if window[-1] - window[0] > 0.03:
            last_busy = now
        if now - last_busy > 1.5 and cpu > 0.05:
            break
        if now > limit:
            last_busy = None
            break
    time.sleep(0.3)
    memory = pss(tree(proc.pid))
    alive = proc.poll() is None
    if shot:
        subprocess.run(["import", "-window", "root", shot])
    try:
        os.killpg(proc.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    proc.wait()
    return {"ready": last_busy, "cpu": cpu, "pss": memory, "alive": alive}
if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "shots":
        for app in APPS:
            print(app, run(app, sys.argv[2], f"{B}/{app}-{sys.argv[2]}.png"), flush=True)
    else:
        results = {}
        for name in ("lettre", "roman", "gros"):
            for app in APPS:
                run(app, name)                      # warm the disk cache
            samples = {app: [] for app in APPS}
            for i in range(5):
                for app in APPS:                    # interleaved, so that drift hits all alike
                    samples[app].append(run(app, name))
            for app, rows in samples.items():
                done = [r["ready"] for r in rows if r["ready"] is not None]
                out = {k: round(statistics.median(r[k] for r in rows), 2) for k in ("cpu", "pss")}
                out["ready"] = round(statistics.median(done), 2) if len(done) == 5 else None
                out["spread"] = [round(min(done), 2), round(max(done), 2)] if done else None
                out["alive"] = all(r["alive"] for r in rows)
                results[f"{name}/{app}"] = out
                print(name, app, out, "load", os.getloadavg()[0], flush=True)
        json.dump(results, open(f"{B}/results.json", "w"), indent=1)
