"""Compute exact component keys from tracked build inputs, never from run IDs."""
import hashlib
import subprocess

def digest(paths):
    # Hash Git objects including executable bits, paths and deletions.
    data = subprocess.check_output(["git", "ls-files", "-s", "-z", "--", *paths])
    if not data:
        raise ValueError(paths)
    return hashlib.sha256(data).hexdigest()

common = ["board.sha256", "scripts/component.sh", "scripts/create-board.py",
          "scripts/unpack.sh", "scripts/prepare.sh", "scripts/cloud.Dockerfile",
          "scripts/cache-keys.py"]
base = digest(common)
for part in ("packages", "recovery"):
    print(f"{part}=atk-v1-{part}-{base}")
system = digest(common + ["scripts/cloud-build.sh", "overlay"])
print(f"system=atk-v1-system-{system}")
