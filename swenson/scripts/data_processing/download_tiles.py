#!/usr/bin/env python3
"""
Download NEON LiDAR tiles (DTM, slope, aspect) for OSBS.

Fetches the 2023-05 OSBS collection (RELEASE-2026) of two NEON products:
  - DP3.30024.001  Elevation - LiDAR:        *_DTM.tif    -> data/neon/dtm/
  - DP3.30025.001  Slope and Aspect - LiDAR: *_Slope.tif  -> data/neon/slope/
                                             *_Aspect.tif -> data/neon/aspect/

By default every tile in the collection is downloaded (233 DTM, 231 slope,
231 aspect; about 1.9 GB). To fetch only the 90 production-domain tiles,
uncomment the second TILES line below.

Files that already exist are skipped, never overwritten.

A NEON API token is optional. If the API returns 403 (as it does from some
HPC networks), create a free token at https://data.neonscience.org and set:
    export NEON_TOKEN=<your token>

Usage:
    python download_tiles.py

Next step: stitch_mosaic.py
"""

import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

SITE = "OSBS"
MONTH = "2023-05"  # pinned collection; newer OSBS collections exist
RELEASE = "RELEASE-2026"

# NEON product -> {filename suffix: output subdirectory}
PRODUCTS = {
    "DP3.30024.001": {"_DTM.tif": "dtm"},
    "DP3.30025.001": {"_Slope.tif": "slope", "_Aspect.tif": "aspect"},
}

# Tile lower-left corners (easting, northing), EPSG:32617.
TILES = None  # all tiles
# TILES = {(394000 + c * 1000, 3292000 - r * 1000) for r in range(4, 13) for c in range(5, 15)}  # production domain only (R4C5-R12C14, 90 tiles)

DATA_DIR = Path(__file__).resolve().parents[2] / "data" / "neon"
API = "https://data.neonscience.org/api/v0/data"
TOKEN = os.environ.get("NEON_TOKEN", "")


def list_files(dpid: str) -> list[dict]:
    """Return the file listing for one product, site and collection."""
    url = f"{API}/{dpid}/{SITE}/{MONTH}?release={RELEASE}"
    req = urllib.request.Request(url, headers={"X-API-Token": TOKEN} if TOKEN else {})
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            return json.load(resp)["data"]["files"]
    except urllib.error.HTTPError as err:
        if err.code == 403:
            sys.exit(
                f"HTTP 403 from the NEON API for {dpid}. Set NEON_TOKEN and retry."
            )
        raise


def tile_of(name: str) -> tuple[int, int]:
    """Parse (easting, northing) from NEON_D03_OSBS_DP3_<E>_<N>_<Product>.tif."""
    parts = name.split("_")
    return int(parts[4]), int(parts[5])


def download(url: str, dest: Path, size: int) -> bool:
    """Download to dest.part, check the byte count, then rename to dest."""
    part = dest.with_name(dest.name + ".part")
    for attempt in (1, 2):
        try:
            with (
                urllib.request.urlopen(url, timeout=300) as resp,
                open(part, "wb") as out,
            ):
                while chunk := resp.read(1 << 20):
                    out.write(chunk)
            if part.stat().st_size != size:
                raise OSError(f"size {part.stat().st_size} != expected {size}")
            part.rename(dest)
            return True
        except (urllib.error.URLError, OSError) as err:
            print(f"    attempt {attempt} failed for {dest.name}: {err}")
    part.unlink(missing_ok=True)
    return False


def main() -> int:
    failed = 0
    for dpid, suffixes in PRODUCTS.items():
        print(f"{dpid}: listing {SITE} {MONTH} ({RELEASE})")
        files = list_files(dpid)  # signed URLs expire; download right after listing
        for suffix, subdir in suffixes.items():
            out_dir = DATA_DIR / subdir
            out_dir.mkdir(parents=True, exist_ok=True)
            wanted = [
                f
                for f in files
                if f["name"].endswith(suffix)
                and (TILES is None or tile_of(f["name"]) in TILES)
            ]
            got = skipped = 0
            for f in wanted:
                dest = out_dir / f["name"]
                if dest.exists():
                    skipped += 1
                    continue
                if download(f["url"], dest, int(f["size"])):
                    got += 1
                else:
                    failed += 1
            print(
                f"  {subdir}: {len(wanted)} tiles, {got} downloaded, {skipped} already present"
            )
    if failed:
        print(f"{failed} file(s) failed; rerun to retry them.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
