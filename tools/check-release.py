"""Check the four published EFI profiles without mounting an ESP (Python 3)."""
import hashlib
import plistlib
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
manifest = {}
errors = []


def check(ok, message):
    if not ok:
        errors.append(message)


for line in (root / "SHA256SUMS.txt").read_text().splitlines():
    digest, name = line.split("  ./", 1)
    check(name not in manifest, f"Duplicate path: {name}")
    manifest[name] = digest


def inspect(system, bios):
    prefix = f"EFI-{system}-{bios}WW/EFI/OC/"
    path = prefix + "config.plist"
    cfg = plistlib.loads((root / path).read_bytes())
    check(path in manifest, f"Missing checksum: {path}")
    generic = cfg["PlatformInfo"]["Generic"]
    check(generic["SystemProductName"] == "MacBookPro16,4", path + ": model")
    for key in ("MLB", "SystemUUID", "SystemSerialNumber", "ROM"):
        check(generic[key] == (bytes(6) if key == "ROM" else ""), path + ": redact " + key)
    enabled = {}
    for section, group, folder, field in (
        ("ACPI", "Add", "ACPI", "Path"), ("Kernel", "Add", "Kexts", "BundlePath"),
        ("UEFI", "Drivers", "Drivers", "Path"), ("Misc", "Tools", "Tools", "Path"),
    ):
        items = enabled[folder] = {}
        for entry in cfg[section][group]:
            if not entry["Enabled"]:
                continue
            name = entry[field]
            identity = (name, entry["Arguments"]) if folder == "Tools" else name
            check(identity not in items, path + ": duplicate " + name)
            items[identity] = entry
            base = prefix + folder + "/" + name
            targets = [base]
            if folder == "Kexts":
                targets = [base + "/" + entry[k] for k in ("PlistPath", "ExecutablePath") if entry[k]]
            for target in targets:
                check(target in manifest, "Missing in manifest: " + target)
    acpi = enabled["ACPI"]
    for table, expected in (("DSDT.aml", 78), ("APIC-CPU24.aml", 83)):
        check((table in acpi) == (bios == expected), path + ": check " + table)
    kexts = enabled["Kexts"]
    check(("NMTrust.kext" in kexts) == (system == "Tahoe"), path + ": NMTrust")
    check(not any(k.startswith("IntelBTPatcher") for k in kexts), path + ": IntelBTPatcher conflict")
    wifi = kexts["AirportItlwm.kext"]
    darwin = "24" if system == "Sequoia" else "25"
    check((wifi["MinKernel"], wifi["MaxKernel"]) == (darwin + ".4.0", darwin + ".99.99"),
          path + ": AirportItlwm kernel range")
    print(path, len(kexts), "enabled kexts")


for os_name in ("Sequoia", "Tahoe"):
    for revision in (78, 83):
        inspect(os_name, revision)

if sys.argv[1:] == ["--profiles-only"]:
    print("Only profiles and manifest references checked. File hashes skipped.")
elif not sys.argv[1:]:
    for filename, expected_hash in manifest.items():
        file = root / filename
        check(file.is_file() and hashlib.sha256(file.read_bytes()).hexdigest() == expected_hash,
              "Missing or modified: " + filename)
else:
    sys.exit("Usage: python3 tools/check-release.py [--profiles-only]")
if errors:
    sys.exit("\n".join(errors))
print("OK")
