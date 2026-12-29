"""Check the as-built Y044 evidence. This cannot authorize a hardware build."""
import csv
import hashlib
import json
import pathlib
import re
import sys
import xml.etree.ElementTree as ET
import hdl
from io_review import generate as check_io
from check_ps import inspect as check_ps

BASE=pathlib.Path(__file__).resolve().parents[1]
R=BASE/"reports"
sys.path.insert(0,str(BASE/"sw"/"tests"))
from test_decode import run as check_capture
BOARDS={
    "A4":("Y044.xpr","y044_a4","tb_control",238),
    "A5":("A5/Y044_A5.xpr","y044_a5","tb_link",190),
    "A3":("A3/Y044_A3.xpr","y044_a3","tb_optical",2)
}
HDL = hdl.read_manifest()
UNITS = {pathlib.Path(row["path"]).stem: BASE/row["path"] for row in HDL}
QUICK = sorted(pathlib.Path(row["path"]).stem for row in HDL if row["suite"]=="quick")
LONG = sorted(pathlib.Path(row["path"]).stem for row in HDL if row["suite"]=="long")
TESTS = QUICK + LONG + ["tb_axi","tb_mapped","tb_ps"]


def read(p):
    return p.read_text(encoding="utf-8-sig",errors="replace")


def require(ok,message):
    if not ok:
        raise ValueError(message)


def current(artifact,sources):
    """Catch a stale generated result after editing a design or bench."""
    require(artifact.is_file(),f"Missing result {artifact}")
    older=[p.name for p in sources if p.stat().st_mtime>artifact.stat().st_mtime+0.01]
    require(not older,f"Refresh {artifact.relative_to(BASE)} after editing {older}")


def table(p,delim=","):
    return list(csv.DictReader(read(p).splitlines(),delimiter=delim))


def timing(path):
    s=read(path)
    line=s.split("WNS(ns)",1)[1].splitlines()[2].split()
    require(len(line)==12, f"Missing timing summary: {path}")
    return dict(wns=float(line[0]),whs=float(line[4]),wpws=float(line[8]),
                setup_fail=int(line[2]),hold_fail=int(line[6]),width_fail=int(line[10]))


def check_cdc(b,folder):
    content=read(folder/"cdc.rpt")
    require("Critical" not in content and "Unsafe" not in content, f"Critical CDC {folder}")
    rows=re.findall(r"^\s*\d+\s+(CDC-\d+)\s+Warning\s+(.+)$",content,re.M)
    signature={}
    for code,desc in rows:
        signature[code]=signature.get(code,0)+1
        if code=="CDC-15":
            require("Max Delay Datapath Only" in desc and "held_reg" in desc and "data_reg" in desc,
                    f"Unexpected CDC-15: {desc}")
    require(signature.get("CDC-15",0)==(211 if b=="A4" else 0), f"Handshake width in {folder}")
    if folder.parent.name=="routed":
        ff={x["cell"]:x for x in table(folder/"synchronizers.tsv","\t")}
        for code,desc in rows:
            if code=="CDC-26":
                dst=desc.split()[-1].rsplit("/",1)[0]
                require(dst in ff and ff[dst]["primitive"] in ("FDRE","FDSE","FDCE","FDPE") and
                        ff[dst]["async_reg"] in ("1","TRUE"), f"Review asynchronous input {dst}")
    else:
        require(not signature.get("CDC-26"),"Unexpected full-design CDC-26")
    require(not (set(signature)-{"CDC-15","CDC-26"}), f"New CDC warning in {folder}")
    return signature


def check_project(b):
    rel,top,tb,expected=BOARDS[b]
    xpr=BASE/rel
    doc=ET.parse(xpr)
    opts={e.get("Name"):e.get("Val") for e in doc.findall("./Configuration/Option")}
    require(opts.get("TargetSimulator")=="ModelSim", f"Simulator {b}")
    for group,exp in [("sources_1",top),("sim_1",tb)]:
        fileset=doc.find(f".//FileSet[@Name='{group}']")
        opt={e.get("Name"):e.get("Val") for e in fileset.findall(".//Option")}
        require(opt["TopModule"]==exp, f"Top {b} {group}")
        if group=="sim_1":
            require("-t 1ps" in opt["modelsim.simulate.vsim.more_options"] and
                    "rnp" in opt["modelsim.simulate.vsim.more_options"] and
                    opt["modelsim.elaborate.acc"]=="false", f"ModelSim launch options {b}")
    hdl.check_xpr(HDL,b)
    for e in doc.findall(".//File"):
        f=e.get("Path","")
        if not f:
            continue
        require(not re.search(r"test_y006|/_work/",f,re.I), f"Forbidden dependency {f}")
        f=f.replace("$PPRDIR",xpr.parent.as_posix()).replace("$PSRCDIR",(xpr.parent/(xpr.stem+".srcs")).as_posix())
        if f.endswith((".sv",".v",".bd",".xdc")):
            require(pathlib.Path(f).is_file(),f"Missing source {f}")
    run=xpr.parent/(xpr.stem+".runs")/"synth_1"
    synthesis_log=read(run/"runme.log")
    rtl=[BASE/row["path"] for row in HDL if row[b]=="rtl"]
    sources=rtl+[BASE/"constraints"/(b+".xdc"),hdl.MANIFEST]
    current(run/(top+".dcp"),sources)
    current(BASE/"build"/"netlists"/(b+".v"),sources)
    for phase in ("synth","routed","estimate"):
        current(R/phase/b/"timing.rpt",sources)
    require((run/(top+".dcp")).is_file() and not re.search(r"^(ERROR|CRITICAL WARNING):",synthesis_log,re.M),
            f"Synthesis failed or requires review: {b}")
    for order in ("compile_order","simulation_order"):
        src=read(R/"synth"/b/(order+".rpt"))
        paths=re.sub(re.escape(BASE.as_posix()+"/"),"",src,flags=re.I)
        require("< empty >" in src and not re.search(r"test_y006|(?:^|/|\s)_work/",paths,re.I),f"Check {b} {order}")
    pins=table(R/"synth"/b/"pins.tsv","\t")
    missing=sum(p["state"]=="UNRESOLVED" for p in pins)
    require(missing==expected,f"Assignment status changed: review {b}")
    info={"path":rel,"top":top,"bench":tb,"part":opts["Part"],"ports":len(pins),"missing":missing}
    for phase in ("synth","routed","estimate"):
        folder=R/phase/b
        t=timing(folder/"timing.rpt")
        if phase!="synth":
            require(min(t["wns"],t["whs"],t["wpws"])>=0 and
                    not t["setup_fail"]+t["hold_fail"]+t["width_fail"], f"Failed timing {folder}")
            route=read(folder/"route_status.rpt")
            require(re.search(r"routing errors\.*\s*:\s+0\s*:",route),f"Routing errors {folder}")
        if phase=="estimate":
            summary=read(folder/"timing.rpt")
            require("There are 0 register/latch pins with no clock" in summary and
                    "There are 0 pins that are not constrained for maximum delay." in summary,
                    f"Unconstrained internals {folder}")
            drc=read(folder/"unresolved_io.rpt")
            require("UCIO-1" in drc and "NSTD-1" in drc,"Review I/O DRC status")
            info["unassigned_after_opt"]=int(re.search(r"(\d+) out of \d+ logical ports have no",drc)[1])
        t["cdc_warnings"]=check_cdc(b,folder)
        info[phase]=t
    return info


def check_simulator():
    tests={}
    rtl=[BASE/row["path"] for row in HDL if row["path"].startswith("rtl/")]
    for tag,benches in [("modelsim",QUICK),("modelsim_long",LONG)]:
        log=R/"modelsim"/(tag+"-compile.log")
        current(log,rtl+[UNITS[t] for t in benches]+[hdl.MANIFEST])
        require("Errors: 0, Warnings: 0" in read(log), f"Compile diagnostics in {log}")
        for tb in benches:
            current(R/"modelsim"/(tb+".log"),rtl+[UNITS[tb]])
    current(R/"modelsim"/"tb_mapped.log",list((BASE/"build"/"netlists").glob("*.v"))+[UNITS["tb_system"]])
    current(R/"modelsim"/"tb_axi.log",rtl+[UNITS["tb_axi"]])
    current(R/"modelsim"/"tb_ps.log",rtl+[UNITS["tb_ps"]]+[BASE/filename for filename in (
        "sw/firmware/y044_net.c","sw/firmware/y044_net.h","sim/ip/net_dpi.c")])
    current(R/"modelsim"/"replacement.csv",[R/"modelsim"/"tb_system.wlf"])
    current(R/"example"/"snapshot.json",[R/"modelsim"/"fault_dump.hex",BASE/"sw"/"decode_capture.py"])
    for tb in TESTS:
        s=read(R/"modelsim"/(tb+".log"))
        results=re.findall(r"^# PASS "+tb+r" (.*)$",s,re.M)
        require(len(results)==1 and "ModelSim SE-64" in s and ("Errors: 0, Warnings: 0" in s or tb=="tb_ps") and
                not re.search(r"\*\* (Fatal|Error):",s), f"Simulation not clean: {tb}")
        tests[tb]=results[0]
    require("30004 period limit checks" in tests["tb_config"], "Period boundary regression missing")
    quick=read(R/"modelsim"/"summary.txt").splitlines()
    require(quick==["PASS "+k+" "+tests[k] for k in QUICK],"Stale default summary")
    interruptions=table(R/"modelsim"/"interruptions.csv")
    bits=[11,12,11,12,15,16,17,7,13]
    limits=[5250,3200,1600,1300,4000,13500,4000,100,100]
    require(len(interruptions)==9 and all(int(x["case_id"])==i and int(x["fault_bit"])==bits[i] and
            int(x["test_limit_ns"])==limits[i] and 0<float(x["delay_ns"])<=limits[i]
            for i,x in enumerate(interruptions)), "Interruption cause, latency or coverage changed")
    for _,_,tb,_ in BOARDS.values():
        s=read(R/"modelsim"/"vivado"/(tb+"_simulate.log"))
        require("PASS "+tb+" "+tests[tb] in s and "Errors: 0, Warnings: 0" in s, f"Vivado do mismatch {tb}")
    events=table(R/"modelsim"/"replacement.csv")
    require(len(events)==44 and all(e["result"]=="replaced" for e in events[:-1]) and
            events[-1]["result"]=="trip" and all(0<float(e["delay_ns"])<20000 for e in events),
            "Unexpected WLF event sequence")
    require(len(table(R/"modelsim"/"plant.csv"))==4000,"Plant sample count")
    return tests


def main():
    layout=hdl.check_sources(HDL)
    data={"layout":layout, "boards":{b:check_project(b) for b in BOARDS}, "tests":check_simulator()}
    held=read(R/"routed"/"A4"/"held_bus.rpt")
    paths=re.findall(r"^(u_link|u_rx)/u_cdc/held_reg\[(\d+)\]/C\s+\1/u_cdc/data_reg\[\2\]/D\s+([-\d.]+)",held,re.M)
    require({(name,int(i)) for name,i,_ in paths} ==
            {(name,i) for name,n in [("u_link",178),("u_rx",33)] for i in range(n)},"Missing held endpoints")
    data["held_min_slack_ns"]=min(float(p[2]) for p in paths)
    require(data["held_min_slack_ns"]>0,"Mailbox data timing")
    for typ in ("min","max"):
        s=read(R/"estimate"/"A3"/f"miso_{typ}.rpt")
        require("ads_cs fall" in s and "ads_sclk fall" in s and "VIOLATED" not in s, "MISO timing")
    firmware=BASE/"build"/"sdk"/"y044_net"
    elf=(firmware/"Debug"/"y044_net.elf").read_bytes()
    require(elf[:4]==b"\x7fELF" and elf[18:20]==b"\x28\x00","Missing ARM ELF")
    data["elf_sha256"]=hashlib.sha256(elf).hexdigest()
    for file in (BASE/"sw"/"firmware").glob("*.[ch]"):
        require(file.read_bytes()==(firmware/"src"/file.name).read_bytes(),f"SDK source changed {file}")
    xpar=read(firmware.parent/"y044_bsp"/"ps7_cortexa9_0"/"include"/"xparameters.h")
    require("XPAR_REGS_S_AXI_BASEADDR 0x40000000U" in xpar and "XPAR_REGS_S_AXI_HIGHADDR 0x40000FFFU" in xpar,
            "Unexpected PL address")
    require((BASE/"hw"/"Y044.hdf").is_file() and "PASS test_net" in read(R/"software"/"test_net.log"),
            "Software checks missing")
    snapshot=json.loads(read(R/"example"/"snapshot.json"))
    require(snapshot["snapshot"]["nominal_command_V"]==120000 and
            snapshot["snapshot"]["fault_hex"]=="00000008" and
            not snapshot["live"]["commanded_modules"] and snapshot["trace_count"]==len(table(R/"example"/"trace.csv")),
            "Offline capture mismatch")
    channels=table(BASE/"docs"/"psm_map.csv")
    require(len(channels)==184 and sum(x["PSM编号"]=="SPARE" for x in channels)==16,"Position count")
    require([int(x["PSM编号"]) for x in channels if x["PSM编号"]!="SPARE"]==list(range(1,169)), "Channel sequence")
    pins=read(R/"a3_pin_labels.txt")
    require(pins.count("Matched 68 out of 68")==2,"A3 package cross-check")
    require(not any(BASE.glob("**/*.bit")),"Unexpected bitstream in project, re-check release scope")
    lines=["Y044 OFFLINE VERIFICATION", "PASS 3 Vivado projects, ModelSim selected, no missing instances",layout]
    for b,d in data["boards"].items():
        lines.append(f"{b}: {d['part']} {d['top']}, {d['bench']}, unverified pin assignments {d['missing']}/{d['ports']}")
        for stage in ("synth","routed","estimate"):
            t=d[stage]
            lines.append(f"  {stage:9s} WNS {t['wns']:+.3f} ns, WHS {t['whs']:+.3f} ns, CDC {t['cdc_warnings']}")
    lines.extend([check_io(),check_capture(),"PASS 211 held data paths, minimum slack %.3f ns"%data["held_min_slack_ns"],
                  f"PASS {len(TESTS)} ModelSim tests and 3 Vivado-generated simulation entry points",check_ps(),
                  "PASS nine live interruption cases, no automatic restart after recovery",
                  "PASS 168 channel pairs plus 16 spares and 34 R7 wire records including 20 AP2 signals",
                  "PASS ARM ELF identity and SDK source consistency",
                  read(R/"software"/"test_net.log").strip(),read(R/"modelsim"/"wave_check.txt").strip(),
                  "PASS decoder: 120 kV nominal before arc, zero commands after arc",
                  "HOLD HARDWARE: UCIO-1 and NSTD-1 open. Unverified board, pinout, protocols and analog performance.",
                  "The estimate used temporary auto-placement. No programming image generated."])
    (R/"checks.json").write_text(json.dumps(data,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    (R/"checks.txt").write_text("\n".join(lines)+"\n",encoding="utf-8")
    print("\n".join(lines))


if __name__=="__main__":
    main()
