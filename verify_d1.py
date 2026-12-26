"""Run with python verify_d1.py <Godot console executable>."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile
import time


PROJECT = Path(__file__).resolve().parent
TIMEOUT = 60


def stop(process):
    if process.poll() is not None:
        return
    if os.name == "nt":
        # The Windows console launcher may have a separate engine child.
        subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"],
                       check=False, stdout=subprocess.DEVNULL)
    if process.poll() is None:
        process.kill()
    process.wait()


def run(exe, directory, roles):
    jobs = {}
    deadline = time.monotonic() + TIMEOUT
    ok = True
    try:
        for role in roles:
            out = directory / (role + ".stdout")
            err = directory / (role + ".stderr")
            log = directory / (role + ".log")
            cmd = [exe, "--headless", "--path", str(PROJECT), "--max-fps", "60",
                   "--log-file", str(log), "--", role]
            print(subprocess.list2cmdline(cmd), flush=True)
            with out.open("wb") as stdout, err.open("wb") as stderr:
                proc = subprocess.Popen(cmd, stdout=stdout, stderr=stderr)
            jobs[role] = proc, out, err, log
            if role == "d1_host":
                while b"D1 READY" not in out.read_bytes().splitlines():
                    if proc.poll() is not None or time.monotonic() >= deadline:
                        print("D1 READY missing, client skipped")
                        return False
                    time.sleep(0.05)
        for proc, *_ in jobs.values():
            proc.wait(timeout=max(0, deadline - time.monotonic()))
    except (OSError, subprocess.TimeoutExpired) as exc:
        print(exc)
        ok = False
    finally:
        for proc, *_ in jobs.values():
            stop(proc)
        for role, (proc, out, err, log) in jobs.items():
            stdout = out.read_text(encoding="utf-8", errors="replace")
            stderr = err.read_text(encoding="utf-8", errors="replace")
            engine = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
            print(f"[{role}] exit={proc.returncode}")
            print(stdout, stderr, sep="")
            passed = (proc.returncode == 0 and f"TEST {role} true" in stdout.splitlines()
                      and "ERROR" not in stdout + stderr + engine)
            if not passed and engine:
                print(f"[{role}] engine log\n{engine}")
            ok &= passed
    return ok


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="postal-d1-") as tmp:
        if not run(args.godot, Path(tmp), ["d1_solo"]):
            return 1
        return 0 if run(args.godot, Path(tmp), ["d1_host", "d1_client"]) else 1


if __name__ == "__main__":
    raise SystemExit(main())
