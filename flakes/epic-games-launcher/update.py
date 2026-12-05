"""Point pins.json at Epic's current Linux AppImage.

Epic's download endpoint redirects to a versioned CDN URL; the hash is computed
by streaming the AppImage (only when the version changed).
Usage: nix run .#update   (from this directory; prints the version)
"""

import base64
import hashlib
import json
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

LATEST = ("https://launcher-public-service-prod06.ol.epicgames.com"
          "/launcher/api/installer/download/EpicGamesLauncher-x86_64.AppImage")
PINS = Path.cwd() / "pins.json"
HEADERS = {"User-Agent": "epic-games-launcher-flake updater"}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def latest_url() -> str:
    opener = urllib.request.build_opener(NoRedirect)
    try:
        opener.open(urllib.request.Request(LATEST, method="HEAD", headers=HEADERS), timeout=60)
    except urllib.error.HTTPError as e:
        if e.code in (301, 302, 303, 307, 308) and e.headers.get("Location"):
            return e.headers["Location"].split("?", 1)[0]
        raise
    sys.exit("update: Epic's download endpoint did not redirect to a versioned build")


def version_of(url: str) -> str:
    # .../Builds/EGLv2/<version>%2B<build>/Linux/EpicGamesLauncher-x86_64.AppImage
    return urllib.parse.unquote(url.split("/EGLv2/", 1)[1].split("/", 1)[0])


def sri_of(url: str) -> str:
    digest = hashlib.sha256()
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=600) as r:
        for chunk in iter(lambda: r.read(1 << 20), b""):
            digest.update(chunk)
    return "sha256-" + base64.b64encode(digest.digest()).decode()


def main() -> int:
    if not PINS.exists():
        sys.exit("update: run from the epic-games-launcher flake directory (pins.json not found)")
    url = latest_url()
    version = version_of(url)
    old = json.loads(PINS.read_text())
    if old.get("version") == version and old.get("url") == url:
        print(f"Epic Games Launcher {version} (unchanged)")
        return 0
    PINS.write_text(json.dumps({"hash": sri_of(url), "url": url, "version": version}, indent=2, sort_keys=True) + "\n")
    print(f"Epic Games Launcher {old.get('version', '?')} -> {version} (updated)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
