"""macOS regression tests for Recovery volume selection. No real diskutil calls."""
import plistlib
import subprocess
import tempfile
from pathlib import Path

helper = Path(__file__).with_name("recovery-volumes.sh")
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    # Use disposable mount points. The shell mock rejects all mount operations.
    source = helper.read_text().replace("/Volumes/", directory + "/")
    groups = []
    for n in (1, 2):
        volumes = []
        for role in ("System", "Data"):
            device = f"disk{n}s{len(volumes)+1}"
            mount = root / f"{role} {n}"
            if role == "System":
                kc = mount / "System/Library/KernelCollections/BootKernelExtensions.kc"
                kc.parent.mkdir(parents=True)
                kc.touch()
            else:
                (mount / "private/var/db").mkdir(parents=True)
            volumes.append(dict(Role=role, DeviceIdentifier=device))
            info = dict(MountPoint=str(mount), DeviceIdentifier=device, APFSVolumeGroupID=str(n))
            for name in (device, mount.name):
                (root / (name + ".plist")).write_bytes(plistlib.dumps(info))
        groups.append(dict(APFSVolumeGroupUUID=str(n), Volumes=volumes))

    script = source + """
diskutil() {
  case "$1 $2" in
    "apfs listVolumeGroups") cat tree.plist;;
    "info -plist") cat "${3##*/}.plist";;
    *) return 1;;
  esac
}
die() { echo "$*" >&2; exit 1; }
info() { :; }
DATA=$1; SYSV=$2
select_targets
printf '%s %s' "${DATA##*/}" "${SYSV##*/}"
"""

    def test(count, data, system, expected):
        tree = dict(Containers=[dict(ContainerReference="disk1", VolumeGroups=groups[:count])])
        (root / "tree.plist").write_bytes(plistlib.dumps(tree))
        args = [str(root / name) if name else "" for name in (data, system)]
        result = subprocess.run(["/bin/sh", "-uc", script, "test", *args], cwd=root,
                                text=True, capture_output=True)
        if expected:
            assert result.returncode == 0 and result.stdout == expected, result
        else:
            assert result.returncode == 1 and result.stderr, result

    test(0, "", "", None)
    test(1, "", "", "Data 1 System 1")
    test(2, "", "", None)
    test(2, "Data 2", "", "Data 2 System 2")
    test(2, "", "System 1", "Data 1 System 1")
    test(2, "Data 2", "System 2", "Data 2 System 2")
    test(2, "Data 1", "System 2", None)
    test(2, "System 1", "Data 1", None)
    test(2, "Data 3", "", None)
    print("Recovery volume selection: 9 tests passed")
