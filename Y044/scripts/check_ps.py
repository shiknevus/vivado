"""Validate the PS7 VIP run without suppressing any ModelSim diagnostic."""
from collections import Counter
from pathlib import Path
import re

REPORT=Path(__file__).resolve().parents[1]/"reports"/"modelsim"

def inspect():
    s=(REPORT/"tb_ps.log").read_text(encoding="utf-8-sig",errors="replace")
    for log in ("ps-ip-compile.log","ps-compile.log"):
        q=(REPORT/log).read_text(encoding="utf-8-sig",errors="replace")
        if "Errors: 0, Warnings: 0" not in q or "** Error:" in q:
            raise ValueError(f"Check {log}")
    if not all(f"Compiling DPI/PLI C file {path}" in q for path in ("../../sim/ip/net_dpi.c","../../sw/firmware/y044_net.c")):
        raise ValueError("Missing C parser compilation")
    totals=re.findall(r"^# Errors: (\d+), Warnings: (\d+)",s,re.M)
    if len(totals)!=1 or totals[0][0]!="0" or re.search(r"\*\* (Error|Fatal):|ZYNQ_VIP_ERR|AXI_ERR",s):
        raise ValueError("ModelSim PS7 reported an error")
    hints=[l for l in s.splitlines() if "** Warning:" in l]
    if len(hints)!=int(totals[0][1]):
        raise ValueError("Check PS7 ModelSim warning format")
    # On incremental vopt runs cached vendor diagnostics may appear fewer times.
    limits={"vopt-2241":29,"vopt-2697":7,"vopt-2576":14,"vopt-2685":2,"vopt-2718":299,"vsim-3015":12}
    codes=Counter()
    for line in hints:
        code=re.search(r"\(((?:vopt|vsim)-[0-9]+)\)",line)
        source=re.search(r"[/\\]([^/\\\s]+?\.[sv]+)\(\d+\)",line)
        if not code or not source or code[1] not in limits: raise ValueError(line)
        c,filename=code[1],source[1]
        if c in ("vopt-2685","vopt-2718"):
            if filename not in ("y044_ps.v","y044_ps_ps_0.v") or re.search(
                    r"'(?:M_AXI_GP0|FCLK_(?:CLK|RESET)[01]|PS_CLK|PS_(?:PORB|SRSTB)|peripheral_aresetn|ext_reset_in)",line):
                raise ValueError(line)
        elif filename not in ("processing_system7_vip_v1_0_vl_rfs.sv",
                              "processing_system7_vip_v1_0_6_axi_gp.v","processing_system7_vip_v1_0_6_axi_hp.v"):
            raise ValueError(line)
        codes[c]+=1
        if codes[c]>limits[c]: raise ValueError("New vendor diagnostic "+line)
    pattern=r"^# PASS tb_ps .*DPI (\d+) frames (\d+) accesses, total (\d+) writes (\d+) reads$"
    if re.findall(pattern,s,re.M)!=[("33","131","54","140")]:
        raise ValueError("PS7 DPI result missing or changed")
    for direction,num in (("Write",54),("Read",140)):
        msgs=re.findall(r"Done AXI "+direction+r" for Starting Address\(0x([a-fA-F0-9]+)\) with Response '([^']+)'",s)
        if len(msgs)!=num or not all(0x40000000<=int(a,16)<=0x40000ffc and int(a,16)%4==0 and
                                      r=="OKAY" for a,r in msgs):
            raise ValueError(f"Check GP0 responses for {direction}")
    summary=[f"PASS PS7 GP0 194 OKAY, 33 in-memory protocol frames via DPI-C, {len(hints)} vendor model warnings",
             "No warning suppression. Only the reviewed Xilinx VIP / BD wrapper diagnostics below are accepted.",
             "Incremental ModelSim optimization can reuse cached IP and emit fewer messages."]
    summary.extend(f"{code} {codes[code]} (fresh-build baseline {lim})" for code,lim in limits.items())
    (REPORT/"ps_check.txt").write_text("\n".join(summary)+"\n",encoding="ascii")
    return summary[0]

if __name__=="__main__":
    print(inspect())
