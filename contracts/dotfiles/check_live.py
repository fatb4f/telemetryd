"""Read-only drift check between .admin/contracts/telemetry and live ~/.config/telemetryd/<host>.json."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys

HERE = Path(__file__).resolve().parent


def resolve_cue(requested: str | None) -> str:
    if requested:
        return requested
    found = shutil.which("cue")
    if found:
        return found
    raise ValueError("cue executable not found")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cue", default=None, help="CUE executable")
    parser.add_argument(
        "--host",
        required=True,
        choices=["cx34", "pixel", "kvm", "gpu"],
        help="Target host profile",
    )
    parser.add_argument(
        "--live",
        type=Path,
        default=None,
        help="Path to live telemetryd JSON config (default: ~/.config/telemetryd/<host>.json)",
    )
    args = parser.parse_args()

    live_path = args.live or (Path.home() / ".config" / "telemetryd" / f"{args.host}.json")
    cue_bin = resolve_cue(args.cue)
    raw = subprocess.check_output(
        [cue_bin, "export", ".", "-e", f"hosts.{args.host}"],
        cwd=HERE,
        text=True,
    )
    want = json.loads(raw)

    if not live_path.is_file():
        print(f"DRIFT missing live telemetryd config: {live_path}")
        return 1

    live = json.loads(live_path.read_text(encoding="utf-8"))
    if live != want:
        for key in sorted(set(want) | set(live)):
            if live.get(key) != want.get(key):
                print(f"DRIFT {key}: live={live.get(key)!r} want={want.get(key)!r}")
        return 1

    print(f"OK telemetryd config matches CUE contract for host={args.host}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
