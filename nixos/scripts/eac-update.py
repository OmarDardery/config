"""Refresh nixos/pkgs/cachyos-eac.json from CachyOS's live repository.

CachyOS keeps only the latest signed linux-cachyos-eac build on its mirror, so
this script tracks whatever it currently publishes instead of a fixed version:

* linux-cachyos-eac, linux-cachyos-eac-nvidia-open, systemd-boot-cachyos-signed
  and cachyos-eac-signing-key: version, URL and SRI hash from cachyos.db.
* NVIDIA userspace: the exact nvidia-utils version the signed open module
  depends on, so the kernel module and userspace are always CachyOS's tested
  pair. Its .run installer and open-gpu-kernel-modules hashes are prefetched.

Usage: nix run .#eac-update   (writes the JSON; exits 0 whether or not it changed)
"""

import base64
import io
import json
import subprocess
import sys
import tarfile
import urllib.request
from pathlib import Path

REPO = "https://mirror.cachyos.org/repo/x86_64/cachyos"
PACKAGES = {
    "kernel": "linux-cachyos-eac",
    "nvidiaOpen": "linux-cachyos-eac-nvidia-open",
    "systemdBoot": "systemd-boot-cachyos-signed",
    "signingKey": "cachyos-eac-signing-key",
}
NVIDIA_UTILS = "nvidia-utils="
JSON_PATH = Path(__file__).resolve().parent.parent / "pkgs" / "cachyos-eac.json"


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "nixos-config eac-update"})
    with urllib.request.urlopen(request, timeout=300) as response:
        return response.read()


def unzstd(data: bytes) -> bytes:
    return subprocess.run(["zstd", "-dcq"], input=data, capture_output=True, check=True).stdout


def sri(hex_digest: str) -> str:
    return "sha256-" + base64.b64encode(bytes.fromhex(hex_digest)).decode()


def nix_hash(url: str, unpack: bool = False) -> str:
    args = ["nix-prefetch-url", "--type", "sha256"] + (["--unpack"] if unpack else []) + [url]
    base32 = subprocess.run(args, capture_output=True, text=True, check=True).stdout.strip()
    return subprocess.run(
        ["nix", "--extra-experimental-features", "nix-command", "hash", "convert",
         "--hash-algo", "sha256", "--to", "sri", base32],
        capture_output=True, text=True, check=True,
    ).stdout.strip()


def read_db() -> dict[str, dict[str, str]]:
    packages: dict[str, dict[str, str]] = {}
    with tarfile.open(fileobj=io.BytesIO(unzstd(fetch(f"{REPO}/cachyos.db")))) as tar:
        for member in tar.getmembers():
            if not member.name.endswith("/desc"):
                continue
            fields: dict[str, list[str]] = {}
            key = None
            for line in tar.extractfile(member).read().decode().splitlines():
                if line.startswith("%") and line.endswith("%"):
                    key = line.strip("%")
                    fields[key] = []
                elif line and key:
                    fields[key].append(line)
                else:
                    key = None
            packages[fields["NAME"][0]] = {
                "version": fields["VERSION"][0],
                "filename": fields["FILENAME"][0],
                "sha256": fields["SHA256SUM"][0],
                "depends": fields.get("DEPENDS", []),
            }
    return packages


def main() -> int:
    db = read_db()
    result: dict = {}
    for key, name in PACKAGES.items():
        if name not in db:
            sys.exit(f"eac-update: {name} is missing from {REPO}/cachyos.db")
        pkg = db[name]
        result[key] = {
            "version": pkg["version"],
            "url": f"{REPO}/{pkg['filename']}",
            "hash": sri(pkg["sha256"]),
        }

    if result["nvidiaOpen"]["version"] != result["kernel"]["version"]:
        sys.exit("eac-update: CachyOS kernel and NVIDIA open module builds differ; retry later")

    depends = db[PACKAGES["nvidiaOpen"]]["depends"]
    nvidia = next((d[len(NVIDIA_UTILS):] for d in depends if d.startswith(NVIDIA_UTILS)), None)
    if nvidia is None:
        sys.exit(f"eac-update: no {NVIDIA_UTILS}<version> dependency in {PACKAGES['nvidiaOpen']}")

    old = json.loads(JSON_PATH.read_text()) if JSON_PATH.exists() else {}
    if old.get("nvidia", {}).get("version") == nvidia:
        result["nvidia"] = old["nvidia"]
    else:
        result["nvidia"] = {
            "version": nvidia,
            "sha256_64bit": nix_hash(
                f"https://download.nvidia.com/XFree86/Linux-x86_64/{nvidia}/NVIDIA-Linux-x86_64-{nvidia}.run"
            ),
            "openSha256": nix_hash(
                f"https://github.com/NVIDIA/open-gpu-kernel-modules/archive/refs/tags/{nvidia}.tar.gz",
                unpack=True,
            ),
        }

    JSON_PATH.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    changed = result != old
    print(
        f"linux-cachyos-eac {result['kernel']['version']} + NVIDIA {nvidia}"
        + (" (updated)" if changed else " (unchanged)")
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
