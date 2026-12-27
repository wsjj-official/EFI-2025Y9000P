"""Build a separate EFI directory for the verified 83WW firmware tables."""
import argparse
import hashlib
from pathlib import Path
import plistlib
import shutil

ROOT = Path(__file__).resolve().parents[1]
BASE = "EFI-Tahoe-83WW/EFI/"
PROFILE = "profiles/Tahoe-83WW-604/"
RHUB = "ACPI/SSDT-RHUB83.aml"
TABLES = {
    "APIC": "5a797b6099df1b73b7d80d2328d4794e79eac2acd8fad4fe1b14e79992e34653",
    "DSDT": "0fa39f5224b478a62bbfb07aa83a022ed114370d436eca543dd8cc6cb0b86262",
    "SSDT20": "ef713fac3c384d4c172539f7f1a49b87522ce7992141139b0c96c76a0e1a0fa5",
}


def verify_tables(folder):
    for name, digest in TABLES.items():
        data = (folder / (name + ".aml")).read_bytes()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unverified {name} table")
    tables = list(folder.glob("SSDT*.aml"))
    matches = []
    for table in tables:
        data = table.read_bytes()
        if data[:4] == b"SSDT" and len(data) == 5466 and data[16:24] == b"CB-01   ":
            matches.append(table.name)
    if len(tables) != 25 or matches != ["SSDT20.aml"]:
        raise ValueError("Expected 25 original SSDTs and one matching USB table")


def build(folder, output):
    verify_tables(folder)
    manifest = {}
    for line in (ROOT / "SHA256SUMS.txt").read_text().splitlines():
        digest, name = line.split("  ./", 1)
        manifest[name] = digest
    files = {name[len(BASE):]: name for name in manifest if name.startswith(BASE)}
    for name in ("config.plist", RHUB):
        files["OC/" + name] = PROFILE + name
    cfg = plistlib.loads((ROOT / PROFILE / "config.plist").read_bytes())
    for item in cfg["ACPI"]["Add"]:
        if item["Enabled"] and "OC/ACPI/" + item["Path"] not in files:
            raise ValueError("Missing ACPI file " + item["Path"])
    if not {"BOOT/BOOTx64.efi", "OC/OpenCore.efi"} <= files.keys():
        raise ValueError("Missing boot files")
    output.mkdir()
    try:
        for target, name in files.items():
            if Path(target).is_absolute() or ".." in Path(target).parts:
                raise ValueError("Invalid manifest path")
            dest = output / target
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / name, dest)
            if hashlib.sha256(dest.read_bytes()).hexdigest() != manifest[name]:
                raise ValueError("Checksum mismatch: " + name)
    except BaseException:
        shutil.rmtree(output)
        raise
    print(f"Verified {len(files)} files in {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path, help="Original ACPI dump folder")
    parser.add_argument("output", type=Path, help="New EFI directory, must not exist")
    args = parser.parse_args()
    try:
        build(args.tables, args.output)
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
