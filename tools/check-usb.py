"""Read-only USB map comparison on macOS. No device names or serials are printed."""
import argparse
import plistlib
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("profile", choices=sorted(p.name for p in root.glob("EFI-*-*WW")))
args = parser.parse_args()
path = root / args.profile / "EFI/OC/Kexts/UTBMap.kext/Contents/Info.plist"
maps = plistlib.loads(path.read_bytes())["IOKitPersonalities"]
controllers = plistlib.loads(subprocess.check_output(
    ["ioreg", "-a", "-r", "-c", "AppleUSBXHCI", "-l", "-w0"]))


def number(value):
    return int.from_bytes(value, "little") if isinstance(value, bytes) else value


def mapping(props):
    return {name: (number(item.get("port")), item.get("UsbConnector"))
            for name, item in props.get("ports", {}).items()}


def names(items):
    return ", ".join(sorted(items)) or "-"


print(args.profile, "(logical ports only)")
seen = set()
for controller in controllers:
    name = controller["IORegistryEntryName"]
    if name not in maps:
        continue
    seen.add(name)
    expected = maps[name]["IOProviderMergeProperties"]
    wanted, actual = mapping(expected), mapping(controller)
    children = {node["IORegistryEntryName"]: node for node in controller.get("IORegistryEntryChildren", [])
                if node["IORegistryEntryName"].startswith(("HS", "SS", "USR"))}
    print(f"{name}: port-count repo={number(expected['port-count'])}, live={number(controller.get('port-count'))}")
    print("  Map differences (number or connector):",
          names(k for k in wanted.keys() | actual.keys() if wanted.get(k) != actual.get(k)))
    print("  Enumerated:", names(children))
    print("  Mapped but not enumerated:", names(wanted.keys() - children.keys()))
    print("  Enumerated outside map:", names(children.keys() - wanted.keys()))
    print("  With attached devices:", names(k for k, node in children.items() if node.get("IORegistryEntryChildren")))
if not seen:
    raise SystemExit("No matching AppleUSBXHCI controller found")
if "TXHC" not in seen:
    print("TXHC not observed")
