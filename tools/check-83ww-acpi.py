"""Read-only comparison with the original tables tested on the 83WW machine."""
import argparse
import hashlib
from pathlib import Path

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


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path, help="Original ACPI dump folder")
    args = parser.parse_args()
    try:
        verify_tables(args.tables)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    print("83WW: APIC, DSDT and SSDT20 match the reference. One USB table matches.")
