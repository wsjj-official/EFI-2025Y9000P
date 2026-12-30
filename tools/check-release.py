"""Check all EFI profiles, the display-driver variant and the shared 83WW ACPI settings."""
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


# Both builds report 2.4.0. Verify the embedded build ID as well as the
# Darwin range so swapping whole kexts cannot pass a regenerated manifest.
WIFI_BUILD = {
    ("Sequoia", 78): b"_FIX69_20261205",
    ("Sequoia", 83): b"_20261230-36fda8572",
    ("Tahoe", 78): b"_20261216-80b82f201",
    ("Tahoe", 83): b"_20261230-36fda8572",
}


def inspect_wifi(system, bios, prefix, kexts):
    name = "AirportItlwm.kext"
    active = [k for k in kexts if "itlwm" in k.lower()]
    check(active == [name], prefix + ": unexpected Wi-Fi entries " + str(active))
    if name not in kexts:
        return
    wifi = kexts[name]
    darwin = "24" if system == "Sequoia" else "25"
    check((wifi["MinKernel"], wifi["MaxKernel"]) == (darwin + ".4.0", darwin + ".99.99"),
          prefix + ": AirportItlwm kernel range")
    check(wifi["Arch"] == "x86_64" and wifi["ExecutablePath"] == "Contents/MacOS/AirportItlwm"
          and wifi["PlistPath"] == "Contents/Info.plist", prefix + ": Wi-Fi paths")
    if not sys.argv[1:]:
        binary = root / prefix / "Kexts" / name / "Contents/MacOS/AirportItlwm"
        check(binary.is_file() and WIFI_BUILD[(system, bios)] in binary.read_bytes(),
              prefix + ": verify Wi-Fi OS and embedded build ID")


def inspect_driver_variant():
    prefix = "EFI-Sequoia-83WW/EFI/OC/"
    path = prefix + "config-with-driver.plist"
    check(path in manifest, "Missing checksum: " + path)
    standard = plistlib.loads((root / prefix / "config.plist").read_bytes())
    variant = plistlib.loads((root / path).read_bytes())
    blocks = variant["Kernel"]["Block"]
    extra = [b for b in blocks if b["Identifier"] == "com.apple.iokit.IONDRVSupport"]
    check(len(extra) == 1 and extra[0]["Enabled"] and extra[0]["Strategy"] == "Exclude"
          and extra[0]["Arch"] == "x86_64" and extra[0]["MinKernel"] == "20.0.0"
          and not extra[0]["MaxKernel"], path + ": invalid display driver block")
    standard["Kernel"]["Block"].extend(extra)
    check(variant == standard, path + ": only the IONDRVSupport exclusion may differ")


def inspect(system, bios):
    prefix = f"EFI-{system}-{bios}WW/EFI/OC/"
    path = prefix + "config.plist"
    cfg = plistlib.loads((root / path).read_bytes())
    check(path in manifest, f"Missing checksum: {path}")
    check(not any(b["Enabled"] and b["Identifier"] == "com.apple.iokit.IONDRVSupport"
                  for b in cfg["Kernel"]["Block"]),
          path + ": installer must allow IONDRVSupport")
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
    check("APIC-CPU24.aml" not in acpi, path + ": unexpected APIC injection")
    for table, expected in (("DSDT.aml", 78), ("SSDT-RHUB83.aml", 83)):
        check((table in acpi) == (bios == expected), path + ": check " + table)
    if bios == 78:
        check("SSDT-RHUB83.aml" not in acpi, path + ": 83WW USB table on 78WW")
        check(not any(x["Enabled"] and x["TableSignature"] == b"SSDT"
                      and x["TableLength"] == 5466 for x in cfg["ACPI"]["Delete"]),
              path + ": 83WW USB table deletion on 78WW")
        check(not any(x["Enabled"] and x["TableSignature"] == b"DSDT"
                      and x["TableLength"] == 672147 for x in cfg["ACPI"]["Patch"]),
              path + ": 83WW DSDT patch on 78WW")
    drops = [(x["OemTableId"], x["TableLength"], x["All"]) for x in cfg["ACPI"]["Delete"]
             if x["Enabled"] and x["TableSignature"] == b"APIC"]
    check(not drops, path + ": preserve firmware APIC")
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
    compact = bios == 83  # both 83WW profiles (Tahoe measured; Sequoia shares the same hardware map)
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
    bootargs = cfg["NVRAM"]["Add"]["7C436110-AB2A-4BBB-A880-FE41995C9F82"]["boot-args"].split()
    check("-itlawdl" in bootargs, path + ": missing -itlawdl")
    check(("-itlawdlcoex" in bootargs) == (bios == 83), path + ": unexpected -itlawdlcoex")
    inspect_wifi(system, bios, prefix, kexts)
    print(path, len(kexts), "enabled kexts")


def inspect_604():
    prefixes = ["EFI-" + system + "-83WW/EFI/OC/" for system in ("Sequoia", "Tahoe")]
    sections = [plistlib.loads((root / prefix / "config.plist").read_bytes())["ACPI"]
                for prefix in prefixes]
    check(sections[0] == sections[1], "83WW ACPI differs between Sequoia and Tahoe")
    acpi = sections[0]
    usb_drops = [x for x in acpi["Delete"] if x["Enabled"] and x["TableSignature"] == b"SSDT"]
    check(len(usb_drops) == 1, "Expected one 83WW USB table deletion rule")
    if not usb_drops:
        return
    drop = usb_drops[0]
    check(drop["Enabled"] and not drop["All"] and drop["TableSignature"] == b"SSDT"
          and drop["OemTableId"] == b"CB-01   " and drop["TableLength"] == 5466,
          "Unsafe SSDT20 delete rule")
    check(len(acpi["Patch"]) == 12, "Expected 12 patches on 83WW")
    for size, entry in zip((51, 102), acpi["Patch"][-2:]):
        check(entry["Enabled"] and entry["TableSignature"] == b"DSDT"
              and entry["TableLength"] == 672147 and entry["OemTableId"] == b"CB-01   "
              and entry["Count"] == 1 and len(entry["Find"]) == len(entry["Replace"]) == size
              and not any(entry[k] for k in ("Mask", "ReplaceMask", "Base", "BaseSkip", "Skip", "Limit")),
              "Unexpected 604 DSDT patch")
    for prefix in prefixes:
        table = prefix + "ACPI/SSDT-RHUB83.aml"
        check(manifest.get(table) == "4d81cdbd068596a53b05a4beb5edb06c8f21d99b612955a37b8b364a8bc51b7a",
              table + ": unexpected RHUB build")
        if (root / table).is_file():
            aml = (root / table).read_bytes()
            check(aml[:4] == b"SSDT" and len(aml) == int.from_bytes(aml[4:8], "little") == 6179
                  and sum(aml) % 256 == 0, table + ": invalid replacement")


inspect_driver_variant()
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
