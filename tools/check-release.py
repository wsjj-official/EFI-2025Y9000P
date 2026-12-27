"""Check the four EFI profiles and Tahoe 604-byte APIC overlay without mounting an ESP (Python 3)."""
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
    drops = [(x["OemTableId"], x["TableLength"], x["All"]) for x in cfg["ACPI"]["Delete"]
             if x["Enabled"] and x["TableSignature"] == b"APIC"]
    check(drops == ([(b"CB-01   ", 856, False)] if bios == 83 else []), path + ": APIC delete")
    patches = {
        bytes.fromhex("a04e2f929350434841005b82432f50433032"): bytes.fromhex("a3" * 10 + "5b82432f50433032"),
        bytes.fromhex("a08e771692935043484100"): bytes.fromhex("a3" * 11),
    }
    active = [x for x in cfg["ACPI"]["Patch"] if x["Enabled"] and
              (x["Find"] in patches or "PC02" in x["Comment"])]
    expected = list(patches.items()) if bios == 83 else []
    check([(x["Find"], x["Replace"]) for x in active] == expected, path + ": PC02 patches")
    for item in cfg["Kernel"]["Add"]:
        check(all(32 <= ord(c) <= 126 for c in item["Comment"]),
              path + ": non-ASCII or control character in " + item["BundlePath"])
    kexts = enabled["Kexts"]
    check("UTBMap.kext" in kexts, path + ": UTBMap disabled")
    usb = root / prefix / "Kexts/UTBMap.kext/Contents/Info.plist"
    compact = system == "Tahoe" and bios == 83
    check(cfg["Kernel"]["Quirks"]["XhciPortLimit"] is (not compact),
          path + ": unexpected XhciPortLimit")
    if usb.is_file():
        personalities = plistlib.loads(usb.read_bytes())["IOKitPersonalities"]
        check(set(personalities) == {"TXHC", "XHCI", "XHC2"}, path + ": USB controllers")
        for controller, personality in personalities.items():
            check(personality.get("IONameMatch") == controller, path + ": match " + controller)
            props = personality["IOProviderMergeProperties"]
            if controller in ("XHCI", "XHC2"):
                if compact:
                    # Physical port numbers must survive pruning. SS05 is still port 21.
                    expected_ports = {
                        "HS01": (1, 9), "HS02": (2, 255), "HS03": (3, 255), "HS04": (4, 255),
                        "HS06": (6, 9), "HS07": (7, 3), "HS08": (8, 3), "HS10": (10, 3),
                        "HS11": (11, 255), "HS14": (14, 255), "SS02": (18, 9),
                        "SS03": (19, 3), "SS04": (20, 3), "SS05": (21, 3),
                    }
                    actual = {k: (int.from_bytes(v["port"], "little"), v.get("UsbConnector"))
                              for k, v in props["ports"].items()}
                    check(actual == expected_ports, path + ": USB14 map " + controller)
                else:
                    check(len(props["ports"]) == 24, path + ": expected 24 ports on " + controller)
            numbers = [int.from_bytes(port["port"], "little") for port in props["ports"].values()]
            label = f"{usb.relative_to(root)}: {controller}"
            check(len(numbers) == len(set(numbers)) and min(numbers, default=0) > 0,
                  label + ": duplicate or invalid port number")
            check(props["port-count"] == max(numbers, default=0).to_bytes(4, "little"),
                  label + ": port-count does not match highest port number")
        ports = personalities["TXHC"]["IOProviderMergeProperties"]["ports"]
        check(len(ports) == (3 if bios == 78 else 5), path + ": TXHC port count")
    elif not sys.argv[1:]:
        check(False, "Missing USB map: " + str(usb))
    check(("NMTrust.kext" in kexts) == (system == "Tahoe"), path + ": NMTrust")
    check(not any(k.startswith("IntelBTPatcher") for k in kexts), path + ": IntelBTPatcher conflict")
    wifi = kexts["AirportItlwm.kext"]
    darwin = "24" if system == "Sequoia" else "25"
    check((wifi["MinKernel"], wifi["MaxKernel"]) == (darwin + ".4.0", darwin + ".99.99"),
          path + ": AirportItlwm kernel range")
    print(path, len(kexts), "enabled kexts")


def inspect_604():
    prefix = "profiles/Tahoe-83WW-604/"
    name = "SSDT-RHUB83.aml"
    path = prefix + "config.plist"
    table = prefix + "ACPI/" + name
    check(path in manifest and table in manifest, "Missing 604 profile checksums")
    cfg = plistlib.loads((root / path).read_bytes())
    base = plistlib.loads((root / "EFI-Tahoe-83WW/EFI/OC/config.plist").read_bytes())
    # Account for every allowed change, including disabled APIC rules.
    for group, key, value in (("Add", "Path", "APIC-CPU24.aml"),
                              ("Delete", "TableSignature", b"APIC")):
        for entry in base["ACPI"][group]:
            if entry[key] == value:
                entry["Enabled"] = False
    acpi = cfg["ACPI"]
    add = acpi["Add"].pop()
    drop = acpi["Delete"].pop()
    check(add["Enabled"] and add["Path"] == name, "Missing RHUB replacement")
    check(drop["Enabled"] and not drop["All"] and drop["TableSignature"] == b"SSDT"
          and drop["OemTableId"] == b"CB-01   " and drop["TableLength"] == 5466,
          "Unsafe SSDT20 delete rule")
    for size in (102, 51):
        entry = acpi["Patch"].pop()
        check(entry["Enabled"] and entry["TableSignature"] == b"DSDT"
              and entry["TableLength"] == 672147 and entry["OemTableId"] == b"CB-01   "
              and entry["Count"] == 1 and len(entry["Find"]) == len(entry["Replace"]) == size
              and not any(entry[k] for k in ("Mask", "ReplaceMask", "Base", "BaseSkip", "Skip", "Limit")),
              "Unexpected 604 DSDT patch")
    check(cfg == base, "604 profile differs from base outside approved ACPI changes")
    if not sys.argv[1:] or (root / table).exists():
        aml = (root / table).read_bytes()
        check(aml[:4] == b"SSDT" and len(aml) == int.from_bytes(aml[4:8], "little") == 6179
              and sum(aml) % 256 == 0, "Invalid RHUB replacement")
    print(path, "604-byte APIC overlay")


inspect_604()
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
