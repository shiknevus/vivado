"""Compare the delivered directory to a completed, independent source-ZIP rebuild.

Usage: python scripts/compare_builds.py <fresh-Y044-directory>
No Vivado command, equipment connection or binary export is performed.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import struct
from zipfile import ZipFile

ROOT=Path(__file__).resolve().parents[1]

def require(ok,msg):
    if not ok: raise ValueError(msg)

def digest(data):
    return sha256(data).hexdigest()

def loaded_bytes(root):
    # SDK .debug_* records contain build paths. Compare what the loader sees.
    data=(root/"build/sdk/y044_net/Debug/y044_net.elf").read_bytes()
    require(data[:6]==b"\x7fELF\x01\x01" and data[18:20]==b"\x28\0","ELF32 ARM required")
    entry,offset=struct.unpack_from("<II",data,24)
    size,count=struct.unpack_from("<HH",data,42)
    segments=[]
    for i in range(count):
        kind,pos,vma,lma,filesz,memsz,flags,align=struct.unpack_from("<8I",data,offset+i*size)
        if kind!=1: continue
        # A zero-file-size PT_LOAD (BSS/heap/stack) consumes memory only.
        # Its alignment offset can be beyond EOF. Compare its full memory map.
        require(memsz>=filesz and (filesz==0 or pos+filesz<=len(data)), "Invalid load segment")
        segments.append((vma,lma,filesz,memsz,flags,align,digest(data[pos:pos+filesz])))
    require(segments and any(s[2]>0 for s in segments),"No load data")
    return entry,segments

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("directory",type=Path)
    dst=ap.parse_args().directory.resolve()
    require(dst.is_dir() and dst!=ROOT,"Need a distinct completed clean build")
    package=ROOT/"dist/Y044_sources.zip"
    results=["Y044 INDEPENDENT REBUILD CROSS-CHECK",f"Archive SHA256 {digest(package.read_bytes())}"]
    with ZipFile(package) as z:
        require(z.testzip() is None, "Damaged ZIP")
        manifest=z.read("Y044/SHA256SUMS.txt")
        require(manifest==(dst/"SHA256SUMS.txt").read_bytes(),"Unexpected archive revision")
        names=set()
        for line in manifest.decode("utf-8").splitlines():
            expected,rel=line.split("  ",1)
            path=PurePosixPath(rel)
            require(not path.is_absolute() and ".." not in path.parts and ":" not in rel and "\\" not in rel
                    and rel not in names, "Invalid manifest entry")
            names.add(rel)
            for data in (z.read("Y044/"+rel),(ROOT/rel).read_bytes(),(dst/rel).read_bytes()):
                require(digest(data)==expected,f"Source mismatch for {rel}")
        require(len(z.namelist())==len(names)+1,"Manifest coverage")
    results.append(f"PASS {len(names)} identical project inputs in archive, source tree and rebuilt tree")
    ref,rebuilt=[json.loads((p/"reports/checks.json").read_text(encoding="utf-8")) for p in (ROOT,dst)]
    require(ref["tests"]==rebuilt["tests"] and len(ref["tests"])==20,"ModelSim results differ")
    for key in ("A4","A5","A3"):
        a,b=ref["boards"][key],rebuilt["boards"][key]
        require(all(a[field]==b[field] for field in ("part","top","bench","ports","missing","unassigned_after_opt")),
                f"Project configuration changed in {key}")
        for label in ("routed","estimate"):
            for timing in (a[label],b[label]):
                require(min(timing["wns"],timing["whs"],timing["wpws"])>=0,f"Timing in {key}")
                require(not any(timing[k] for k in ("setup_fail","hold_fail","width_fail")),f"Failing endpoints {key}")
            results.append(f"PASS {key} {label:8s} WNS/WHS ns    local {a[label]['wns']:.3f}/{a[label]['whs']:.3f}"
                           f"    rebuilt {b[label]['wns']:.3f}/{b[label]['whs']:.3f}")
    results.append("PASS identical 20 ModelSim result messages")
    files=["modelsim/"+s for s in ["replacement.csv","command.csv","plant.csv","interruptions.csv",
           "fault_dump.hex","wave_check.txt","summary.txt"]]+["example/trace.csv","example/snapshot.json",
           "io_review.csv","software/test_net.log"]+[f"synth/{board}/pins.tsv" for board in ("A3","A4","A5")]
    for name in files:
        require((ROOT/"reports"/name).read_bytes()==(dst/"reports"/name).read_bytes(),f"Result changed {name}")
    results.append(f"PASS {len(files)} byte-identical reports, including wave scores, interruptions, capture, I/O and C tests")
    arm=loaded_bytes(ROOT)
    require(arm==loaded_bytes(dst),"SDK entry, memory layout or load bytes differ")
    results.append(f"PASS ARM entry and {len(arm[1])} load segments match. Debug-only paths excluded.")
    for vma,lma,filesz,memsz,flags,align,sha in arm[1]:
        results.append(f"  LOAD VMA 0x{vma:08X} LMA 0x{lma:08X} bytes {filesz} memory {memsz} SHA256 {sha}")
    for name in ("create","synth","inspect","check_a3_pins","route_logic","netlists","estimate_full","export_modelsim"):
        log=(dst/"build/vivado"/(name+".log")).read_text(encoding="utf-8",errors="replace")
        require("Exiting Vivado" in log and not any(x.startswith(("ERROR:","CRITICAL WARNING:"))
                for x in log.splitlines()),f"Review clean Vivado {name}")
    require("Y044_SDK_ELF" in (dst/"build/sdk.log").read_text(encoding="utf-8",errors="replace"),"SDK marker")
    results.append("PASS eight Vivado stages and SDK, plus independent ModelSim regression")
    for filename in ("Y044_sources.zip","Y044_common.zip"):
        local=ROOT/"dist"/filename
        clean=dst/"dist"/filename
        with ZipFile(local) as original, ZipFile(clean) as repacked:
            require(original.namelist()==repacked.namelist() and all(
                    original.read(f)==repacked.read(f) for f in original.namelist()),"Repack content "+filename)
        match = local.read_bytes()==clean.read_bytes()
        results.append("PASS repack "+filename+(" byte-identical" if match else " same files, different ZIP metadata"))
    results.append("HOLD BOARD RELEASE. This comparison excludes hardware. Temporary auto-placement only.")
    results.append("---- CLEAN BUILD SUMMARY ----")
    results.append((dst/"reports/checks.txt").read_text(encoding="utf-8").strip())
    (ROOT/"reports/rebuild.txt").write_text("\n".join(results)+"\n",encoding="utf-8")
    print("\n".join(results[:12]))

if __name__=="__main__":
    main()
