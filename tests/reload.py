"""Measure real HTTP reloads, including child cleanup and watcher growth."""
import argparse
import csv
import http.client
import math
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import socket
import statistics
import subprocess
import tempfile
import time


def command(*args):
    return subprocess.check_output(args, text=True).strip()


def group_gone(pid):
    try:
        os.killpg(pid, 0)
    except ProcessLookupError:
        return True
    return False


def resources(pid, project):
    rss = int(command("ps", "-o", "rss=", "-p", str(pid)))
    proc_fds = Path(f"/proc/{pid}/fd")
    if proc_fds.is_dir():
        fds = len(list(proc_fds.iterdir()))
    else:
        fds = len(re.findall(r"^f\d+", command("lsof", "-nP", "-p", str(pid), "-Ff"), re.M))
    files = sum(p.is_file() for p in (project / "tmp").rglob("*"))
    return rss, fds, files


def wait_ready(proc, log, port, version, previous):
    pid = worker = build = switch = None
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline and proc.poll() is None:
        for line in log:
            if line.startswith("build took "):
                build = int(line.split()[2][:-2])
            if line.startswith("Switch "):
                switch = int(line.split()[1].split("ms")[0])
            if line.startswith("started "):
                pid = int(line.split()[1])
            if line.startswith("worker "):
                worker = int(line.split()[1])
        if pid and worker and pid != previous and build is not None and switch is not None:
            conn = http.client.HTTPConnection("127.0.0.1", port, timeout=1)
            try:
                conn.request("GET", "/")
                response = conn.getresponse()
                if response.status == 200 and response.read() == f"{version} {pid}".encode():
                    ready = time.monotonic()
                    if os.getpgid(worker) != pid or (previous and not group_gone(previous)):
                        raise RuntimeError("worker group mismatch or previous group still running")
                    return pid, build, switch, ready
            except (OSError, http.client.HTTPException):
                pass
            finally:
                conn.close()
        time.sleep(.005)
    raise RuntimeError(f"no HTTP response for {version}, watcher status {proc.poll()}")


def measure(args, root, output):
    fixture = Path(__file__).resolve().parent / "fixture"
    project = root / "app"
    shutil.copytree(fixture, project)
    # Intentional rapid repeated writes would activate the feedback loop guard.
    (project / ".reblood.toml").write_text("[watch]\nloop_guard = false\n")
    source = project / "version.blood"
    template = source.read_text()
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    print(command(str(args.cli), "--version"), command("blood", "--version"), platform.platform())
    writer = csv.writer(output)
    writer.writerow(["iteration", "edit", "build_ms", "switch_ms", "http_ms", "rss_kib", "fds", "files"])
    timings = {}
    path = root / "session.log"
    with path.open("w") as stream, path.open() as log:
        proc = subprocess.Popen([args.cli, "--verbose", "--no-color", "--", str(port)],
                                stdout=stream, stderr=stream, cwd=project)
        try:
            version = "A"
            pid, _, _, _ = wait_ready(proc, log, port, version, None)
            baseline = resources(proc.pid, project)
            print("initial rss_kib/fds/files", baseline, flush=True)
            for i in range(1, args.runs + 1):
                kind = ("save", "comment", "body")[(i - 1) % 3]
                if kind == "body":
                    version = f"v{i}"
                if kind != "save":
                    content = template.replace('"A"', f'"{version}"')
                    if kind == "comment":
                        content += f"// {i}\n"
                else:
                    content = source.read_text()
                stage = project / "next"
                stage.write_text(content)
                start = time.monotonic()
                stage.replace(source)
                pid, build, switch, ready = wait_ready(proc, log, port, version, pid)
                elapsed = round((ready - start) * 1000, 2)
                timings.setdefault(kind, []).append(elapsed)
                sample = ("", "", "")
                if i % args.sample == 0 or i == args.runs:
                    sample = resources(proc.pid, project)
                    print(i, "rss_kib/fds/files", sample, flush=True)
                writer.writerow([i, kind, build, switch, elapsed, *sample])
                output.flush()
                if sample[0] and (sample[0] > baseline[0] + args.max_growth * 1024 or
                                  sample[1] > baseline[1] + 3 or sample[2] > baseline[2] + 1):
                    raise RuntimeError(f"resource budget exceeded at reload {i}")
        except BaseException:
            print(path.read_text()[-2500:])
            raise
        finally:
            if proc.poll() is None:
                proc.send_signal(signal.SIGINT)
                try:
                    proc.wait(timeout=12)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()
                    raise
    if proc.returncode or not group_gone(pid) or list(project.glob("tmp/.reblood.blood-tmp-*")):
        raise RuntimeError("unclean shutdown")
    for kind, values in timings.items():
        print(kind, "n", len(values), "HTTP p50", round(statistics.median(values), 2),
              "p95", sorted(values)[math.ceil(.95 * len(values)) - 1], "ms")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cli", type=Path)
    parser.add_argument("csv", type=Path)
    parser.add_argument("--runs", type=int, default=30)
    parser.add_argument("--sample", type=int, default=10)
    parser.add_argument("--max-growth", type=int, default=64, help="RSS growth budget in MiB")
    args = parser.parse_args()
    args.cli = args.cli.resolve()
    if min(args.runs, args.sample, args.max_growth) < 1:
        parser.error("counts and budget must be positive")
    with tempfile.TemporaryDirectory() as tmp, args.csv.open("x", newline="") as output:
        measure(args, Path(tmp), output)
