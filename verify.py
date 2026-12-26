"""Smoke test for network movement and solo play."""
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.dont_write_bytecode = True
from verify_d1 import PROJECT, stop


def main(exe):
    jobs = {}
    with tempfile.TemporaryDirectory(prefix="postal-smoke-") as tmp:
        ok = True
        try:
            for role in ("host", "client", "solo"):
                output = Path(tmp) / (role + ".stdout")
                cmd = [exe, "--headless", "--path", str(PROJECT),
                       "--log-file", str(Path(tmp) / (role + ".log")),
                       "--max-fps", "60", "--quit-after", "1000", "--", role]
                with output.open("wb") as stream:
                    proc = subprocess.Popen(cmd, stdout=stream, stderr=subprocess.STDOUT)
                jobs[role] = proc, output
                if role == "host":
                    deadline = time.monotonic() + 10
                    while b"peer host 0 " not in output.read_bytes():
                        if proc.poll() is not None or time.monotonic() >= deadline:
                            print("Host did not start")
                            return 1
                        time.sleep(0.025)
            for proc, _ in jobs.values():
                proc.wait(timeout=22)
        except subprocess.TimeoutExpired as exc:
            print(exc)
            ok = False
        finally:
            for proc, _ in jobs.values():
                stop(proc)
            for role, (proc, output) in jobs.items():
                data = output.read_text(encoding="utf-8", errors="replace")
                print(role, proc.returncode, data, sep="\n")
                ok &= (proc.returncode == 0 and f"TEST {role} true " in data
                       and "ERROR:" not in data)
        return int(not ok)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
