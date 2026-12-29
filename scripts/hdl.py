"""Check rtl/sources.csv, the four RTL layers and optional Vivado file sets."""
import argparse
import csv
import hashlib
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "rtl/sources.csv"
BOARDS = {"A4": "Y044.xpr", "A5": "A5/Y044_A5.xpr", "A3": "A3/Y044_A3.xpr"}
LAYERS = {"lib": {"lib"}, "link": {"lib", "link"},
          "control": {"lib", "control"}, "board": {"lib", "link", "control", "board"}}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_manifest():
    with MANIFEST.open(encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    require(rows and list(rows[0]) == ["path", *BOARDS, "suite"], "Unexpected CSV header")
    return rows


def check_sources(rows):
    paths = [r["path"] for r in rows]
    actual = {p.relative_to(ROOT).as_posix() for folder in ["rtl", "sim"]
              for p in (ROOT / folder).rglob("*.sv")}
    require(len(paths) == len(set(paths)), "Duplicate file in manifest")
    require(set(paths) == actual, f"Manifest mismatch {sorted(set(paths) ^ actual)}")
    declared = {}
    for row in rows:
        rel = row["path"]
        path = ROOT / rel
        require(re.fullmatch(r"(?:rtl|sim)/[a-z0-9_/]+\.sv", rel), f"Invalid path {rel}")
        roles = {row[b] for b in BOARDS}
        require(roles <= {"rtl", "sim", "-"}, f"Invalid role in {rel}")
        is_rtl = rel.startswith("rtl/")
        if is_rtl:
            require(row["suite"] == "-" and "rtl" in roles, f"Missing synthesis role in {rel}")
        else:
            require(row["suite"] in ("quick", "long", "axi", "ps") and "rtl" not in roles,
                    f"Invalid simulation file role in {rel}")
        body = re.sub(r"//[^\n]*|/\*.*?\*/", "", path.read_text(encoding="utf8"), flags=re.S)
        units = re.findall(r"^\s*(?:module|package)\s+(\w+)", body, re.M)
        name = path.stem
        require(units == [name] and name not in declared, f"One unique unit per file required in {rel}")
        if is_rtl:
            layer = rel.split("/")[1]
            require(layer in LAYERS, f"Unknown layer in {rel}")
            require(not re.search(r"\(\s*\.\*\s*\)", body), f"Implicit wildcard connection in {rel}")
            # Project convention uses u_* instance names. Packages precede modules.
            references = set(re.findall(r"\b(\w+)::", body))
            for inst in re.finditer(r"^\s*(\w+)\s+(?:#\s*\([^;]*?\)\s+)?u_\w+\s*\(\s*(.)", body, re.M):
                ref, first = inst.groups()
                require(first == ".", f"Use named ports for {ref} in {rel}")
                if ref == "y044_ps_wrapper" and name == "y044_a4":
                    continue
                references.add(ref)
            for ref in references:
                require(ref in declared, f"Missing or out-of-order dependency {ref} in {rel}")
                dep = declared[ref]
                require(dep["path"].split("/")[1] in LAYERS[layer], f"Layer violation {name} -> {ref}")
                for board in BOARDS:
                    if row[board] != "-":
                        require(dep[board] == "rtl" or dep[board] == row[board],
                                f"Dependency missing on {board} for {name} -> {ref}")
        declared[name] = row
    lib = sum(p.startswith("rtl/lib/") for p in paths)
    rtl = sum(p.startswith("rtl/") for p in paths)
    return f"PASS {rtl} RTL units, {lib} reusable, {len(paths)-rtl} testbench files, manifest and layer checks"


def check_xpr(rows, board):
    xpr = ROOT / BOARDS[board]
    doc = ET.parse(xpr)
    for group, role in [("sources_1", "rtl"), ("sim_1", "sim")]:
        actual = []
        for f in doc.findall(f".//FileSet[@Name='{group}']/File"):
            path = f.get("Path", "")
            if path.endswith(".sv"):
                p = Path(path.replace("$PPRDIR", xpr.parent.as_posix())).resolve()
                actual.append(p.relative_to(ROOT).as_posix())
        expected = [r["path"] for r in rows if r[board] == role]
        require(sorted(actual) == sorted(expected),
                f"{board} {group} differs from source manifest {set(actual)^set(expected)}")


def write_bundle(name, files, folder=None):
    """Store source timestamps. Generated lists inherit the latest input time."""
    folder = folder or name
    latest = max(ZipInfo.from_file(p).date_time for p in files.values() if isinstance(p, Path))
    data, dates = {}, {}
    for rel, source in sorted(files.items()):
        if isinstance(source, Path):
            data[rel] = source.read_bytes()
            dates[rel] = ZipInfo.from_file(source).date_time
        else:
            data[rel] = source
    sums = "".join(hashlib.sha256(b).hexdigest()+"  "+rel+"\n" for rel, b in data.items())
    require(len(sums.splitlines())==len(files), "One checksum per input required")
    data["SHA256SUMS.txt"] = sums.encode("utf-8")
    out = ROOT/"dist"/(name+".zip")
    out.parent.mkdir(exist_ok=True)
    tmp = out.with_suffix(".tmp")
    with ZipFile(tmp, "w") as z:
        for rel, b in data.items():
            item = ZipInfo(folder+"/"+rel, dates.get(rel, latest))
            z.writestr(item, b, compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(tmp) as z:
        require(z.testzip() is None and all(z.read(folder+"/"+r)==b for r,b in data.items()),
                "Archive verification failed for "+name)
    out_hash = hashlib.sha256(tmp.read_bytes()).hexdigest()
    tmp.replace(out)
    print(f"PASS {out.name} {len(files)} files, SHA-256 {out_hash}")


def package_lib(rows):
    files = [r["path"] for r in rows if r["path"].startswith("rtl/lib/")]
    tests = [r["path"] for r in rows if r["path"].startswith("sim/tb/common/")]
    require(tests and files, "Empty library")
    data = {name: ROOT/name for name in files + tests}
    data["library.f"] = ("\n".join(files)+"\n").encode("ascii")
    data["tests.f"] = ("\n".join(tests)+"\n").encode("ascii")
    require(data["library.f"].decode("ascii").splitlines()==files and
            data["tests.f"].decode("ascii").splitlines()==tests, "Invalid ModelSim file list")
    data["README.md"] = ROOT/"docs/reuse.md"
    data["run_modelsim.cmd"] = ROOT/"sim/common_standalone.cmd"
    write_bundle("Y044_common",data)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--projects", action="store_true", help="Compare all three Vivado file sets")
    ap.add_argument("--package", action="store_true", help="Export the standalone SystemVerilog library")
    args = ap.parse_args()
    inputs = read_manifest()
    print(check_sources(inputs))
    if args.projects:
        for b in BOARDS:
            check_xpr(inputs, b)
        print("PASS 3 Vivado synthesis and simulation file sets")
    if args.package:
        package_lib(inputs)
