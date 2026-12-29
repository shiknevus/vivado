"""Re-score tb_system independently from the top-level ModelSim WLF.
Use ModelSim wlf2vcd and only the cabinet-side light and dark vectors.
All event times are in ps internally. Nominal values omit load dynamics.
"""
import argparse
import csv
import pathlib
import re
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "reports" / "modelsim"
FS = 120000


def voltage(channel):
    return 200 if channel in (1,84,85,168) else 500 if channel in (2,83,86,167) else 1000


def require(test, msg):
    if not test:
        raise ValueError(msg)


def vectors(file):
    scope, symbols, names = [], {}, set()
    view=set(re.findall(r"/tb_system/[A-Za-z0-9_/]+",(ROOT/"sim"/"view_system.do").read_text(encoding="utf-8")))
    require(len(view)>=35,"ModelSim view is incomplete")
    unit = False
    for line in file:
        t = line.split()
        if not t:
            continue
        if t[0] == "$scope":
            scope.append(t[2])
        elif t[0] == "$upscope":
            scope.pop()
        elif t[0] == "$var":
            view.discard("/"+"/".join(scope+[t[4]]))
            if scope != ["tb_system"] or t[4] not in ("lit","dark"):
                continue
            idx = re.fullmatch(r"\[(\d+)\]", t[5])
            symbols[t[3]] = (t[4], None if idx is None else int(idx[1]))
            names.add(t[4])
        elif "1ps" in line.replace(" ",""):
            unit = True
        elif t[0] == "$enddefinitions":
            break
    require(unit and names=={"lit","dark"}, "Expected a tb_system WLF at 1 ps")
    require(not view,f"Missing wave view signals: {sorted(view)}")
    state = {"lit":0,"dark":0}
    time, dirty = 0, False
    for line in file:
        if line.startswith("#"):
            if dirty:
                yield time, state["lit"], state["dark"]
                dirty=False
            time = int(line[1:])
        elif line[0] in "01xXzZ":
            sym=line[1:].strip()
            if sym not in symbols:
                continue
            name, idx = symbols[sym]
            if line[0] in "xXzZ":
                require(time<500000, f"Unknown {name} at {time}")
                continue
            mask=1<<idx
            state[name]=(state[name]&~mask) | (mask if line[0]=="1" else 0)
            dirty=True
        elif line[0] in "bB":
            data,sym=line.split()
            if sym not in symbols:
                continue
            name,idx=symbols[sym]
            require(idx is None,"Unexpected scalar encoding")
            if re.search("[xXzZ]",data):
                require(time<500000, f"Unknown {name} at {time}")
                continue
            state[name]=int(data[1:],2)
            dirty=True
    if dirty:
        yield time, state["lit"], state["dark"]


def evaluate(path):
    prev_dark, prev_lit, high = 0, 0, 0
    events, timeline, pending, stopped = [], [], None, False
    with path.open(encoding="ascii",errors="replace") as f:
        for t,lit,dark in vectors(f):
            total=sum(voltage(n+1) for n in range(168) if (lit>>n)&1)
            present=sum(voltage(n+1) for n in range(168) if ((lit&~dark)>>n)&1)
            high=max(high,total)
            require(total<=FS, "Nominal command exceeds target")
            if dark!=prev_dark:
                delta=dark^prev_dark
                require(not stopped and pending is None and delta.bit_count()==1 and delta&prev_lit and delta&dark,
                        f"Unexpected injection sequence at {t}")
                pending={"event":len(events)+1, "psm":delta.bit_length(), "rating_V":voltage(delta.bit_length()),
                         "fault_ns":t/1000, "channel_off_ns":None}
            if pending:
                if not lit & (1<<(pending["psm"]-1)) and pending["channel_off_ns"] is None:
                    pending["channel_off_ns"]=t/1000
                if present==FS or lit==0:
                    require(pending["channel_off_ns"] is not None,"Stale trigger on failed module")
                    delay=t/1000-pending["fault_ns"]
                    require(0<delay<20000,f"Latency {delay} ns outside limit")
                    stopped=lit==0
                    pending.update(result="trip" if stopped else "replaced",end_ns=t/1000,delay_ns=delay)
                    events.append(pending)
                    pending=None
            if lit!=prev_lit or dark!=prev_dark:
                timeline.append([t/1000,total,present,dark.bit_count()])
            prev_dark, prev_lit=dark,lit
    require(len(events)==44 and high==FS and stopped and not prev_lit and not pending,
            "Expected 43 replacements followed by capacity trip")
    return events,timeline


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--converter",default=shutil.which("wlf2vcd") or r"D:\modeltech64_10.6d\win64\wlf2vcd.exe")
    args=p.parse_args()
    path=ROOT/"build"/"modelsim"/"system_check.vcd"
    path.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run([args.converter,"-quiet","-o",str(path),str(OUT/"tb_system.wlf")],check=True)
    events,timeline=evaluate(path)
    first=timeline[:120]
    require([v for _,v,_,_ in first]==list(range(1000,120001,1000)), "Nonmonotonic 1 kV command steps")
    require(all(v==available and not failed for _,v,available,failed in first),"Unexpected early loss")
    require(all(410<=n[0]-p[0]<=420 for p,n in zip(first,first[1:])), "Unexpected ramp spacing")
    with (OUT/"replacement.csv").open("w",newline="",encoding="ascii") as f:
        writer=csv.DictWriter(f,fieldnames=list(events[0]))
        writer.writeheader()
        writer.writerows(events)
    with (OUT/"command.csv").open("w",newline="",encoding="ascii") as f:
        writer=csv.writer(f)
        writer.writerow(["time_ns","command_V","available_V","failed_count"])
        writer.writerows(timeline)
    mx=max(x["delay_ns"] for x in events[:-1])
    msg=f"PASS WLF 43 replacements, max event delay {mx:.3f} ns; next loss to shutdown {events[-1]['delay_ns']:.3f} ns"
    (OUT/"wave_check.txt").write_text(msg+"\n",encoding="ascii")
    print(msg)


if __name__ == "__main__":
    main()
