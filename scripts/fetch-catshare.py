#!/usr/bin/env python3
"""Fetch the preinstalled cross-brand file transfer app, CatShare, from the GitHub release of
gaokun3-dev/CatShare into the device tree's prebuilt-apps/catshare/, which git ignores.

The release and its sha256 are pinned here and in CatShare.apk.url / CatShare.apk.sha256 next
to the APK (prebuilt-apps/catshare/README.md); both must agree with this script, and the
download is checked before it replaces anything.

usage: python3 scripts/fetch-catshare.py [--check] OUTDIR
  OUTDIR   the device tree's prebuilt-apps/catshare/ (<source tree>/device/huawei/gaokun3/prebuilt-apps/catshare),
           which holds CatShare.apk.url and CatShare.apk.sha256
  --check  only verify what is there; exit 1 if it is missing or different
"""
import hashlib
import os
import sys
import tempfile
import urllib.request

URL = "https://github.com/gaokun3-dev/CatShare/releases/download/v1.6-gk3.1/app-release.apk"
SHA256 = "aa653b6441eef942664ce8390667fbc4364aa79b94e98d2c3e07ceb8f3e90778"
NAME = "CatShare.apk"


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def main():
    args = sys.argv[1:]
    check = "--check" in args
    args = [a for a in args if a != "--check"]
    if len(args) != 1 or args[0].startswith("-"):
        sys.exit(__doc__.split("\n\n")[-1].strip())
    out = os.path.abspath(args[0])
    pinned = os.path.join(out, NAME + ".sha256")
    if not os.path.isfile(pinned):
        sys.exit(f"{out} has no {NAME}.sha256: OUTDIR must be the device tree's prebuilt-apps/catshare/")
    with open(pinned) as f:
        if f.read().split()[0] != SHA256:
            sys.exit(f"{pinned} disagrees with the sha256 in this script")
    url_file = os.path.join(out, NAME + ".url")
    if not os.path.isfile(url_file):
        sys.exit(f"{out} has no {NAME}.url: OUTDIR must be the device tree's prebuilt-apps/catshare/")
    with open(url_file) as f:
        if f.read().strip() != URL:
            sys.exit(f"{url_file} disagrees with the URL in this script")
    apk = os.path.join(out, NAME)
    if os.path.isfile(apk) and sha256(apk) == SHA256:
        print(f"{NAME}: OK")
        return
    if check:
        sys.exit(f"{NAME}: {'different' if os.path.exists(apk) else 'missing'} in {out}")
    os.makedirs(out, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=out, prefix=".catshare-")
    try:
        with os.fdopen(fd, "wb") as f, urllib.request.urlopen(URL, timeout=120) as r:
            while block := r.read(1 << 20):
                f.write(block)
        got = sha256(tmp)
        if got != SHA256:
            sys.exit(f"{NAME}: downloaded sha256 {got}, expected {SHA256}")
        os.chmod(tmp, 0o644)
        os.replace(tmp, apk)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)
    print(f"{NAME}: fetched")


if __name__ == "__main__":
    main()
