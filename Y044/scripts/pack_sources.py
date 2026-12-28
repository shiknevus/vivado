"""Package the source-only Y044 project and the independent RTL library."""
import hdl

rows = hdl.read_manifest()
print(hdl.check_sources(rows))
hdl.package_lib(rows)
root = hdl.ROOT
suffixes = {".tcl",".sv",".xdc",".py",".h",".c",".ps1",".cmd",".do",".md",".csv"}
files = {p.relative_to(root).as_posix():p
         for name in ("rtl","constraints","sim","sw","scripts","docs")
         for p in (root/name).rglob("*")
         if p.is_file() and "__pycache__" not in p.parts and p.suffix.lower() in suffixes}
for name in ("README.md", ".gitignore", "reports/eplan_check.txt"):
    files[name] = root/name
hdl.write_bundle("Y044_sources", files, folder="Y044")
