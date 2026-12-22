"""Generate Linux dependency notices after cargo fetch --locked."""
import argparse
import json
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--target", default="x86_64-unknown-linux-gnu")
parser.add_argument("--output", type=Path, default=Path("licenses"))
args = parser.parse_args()
metadata = json.loads(subprocess.check_output([
    "cargo", "metadata", "--format-version=1", "--frozen",
    "--filter-platform", args.target,
]))

kiss = Path("aosp/src/kiss_fft.rs").read_text().split("*/", 1)[0][2:].strip()
notices = {
    "BSD-3-Clause": ["KissFFT", kiss],
    "MIT": [],
    "Unicode-3.0": [],
    "Rust": ["Rust dependencies (including build tools) and selected licenses"],
}
for pkg in sorted(metadata["packages"], key=lambda p: (p["name"], p["version"])):
    if not pkg["source"]:
        continue
    directory = Path(pkg["manifest_path"]).parent
    name = f"{pkg['name']} {pkg['version']}"
    license_id = pkg["license"]
    if license_id == "(MIT OR Apache-2.0) AND Unicode-3.0":
        selected = "Apache-2.0 AND Unicode-3.0"
        notices["Unicode-3.0"].extend([name, (directory / "LICENSE-UNICODE").read_text()])
    elif "Apache-2.0" in license_id.split(" OR "):
        selected = "Apache-2.0"
    elif license_id in ("MIT", "Unlicense OR MIT"):
        selected = "MIT"
        notices["MIT"].append(name)
        for file in sorted(directory.glob("LICENSE-MIT*")) or [directory / "LICENSE"]:
            notices["MIT"].append(file.read_text())
    else:
        raise ValueError((name, license_id))
    notices["Rust"].append(f"{name} ({selected})")

args.output.mkdir(parents=True, exist_ok=True)
for key, parts in notices.items():
    filename = "RUST-NOTICES" if key == "Rust" else "LICENSE-" + key
    separator = "\n" if key == "Rust" else "\n\n"
    body = separator.join(part.strip() for part in parts)
    (args.output / filename).write_text("".join(line.rstrip() + "\n" for line in body.splitlines()))
