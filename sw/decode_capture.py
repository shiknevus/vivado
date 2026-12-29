"""Offline, read-only Y044 snapshot decoder. No network or MMIO access.
Input: one zero-based hex BYTE offset and one 32-bit hex word per line.
Never emit unfilled trace entries or mix a live ring with a frozen one.
"""
import argparse
import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FAULTS = [
    "XS15 过压", "XS19 过流", "XS17 放电棒", "XS18 打火", "XS16 泄放反馈", "总故障",
    "PLC 未许可", "联锁链异常", "供电未确认", "H1 未就绪", "H2 未就绪", "A5 链路",
    "A3 采样链路", "控制权或心跳", "无法精确配压", "采样过压", "采样持续过流",
    "延时欠压", "外时序超限", "H1 操作失败", "H2 操作失败", "供电操作失败", "参数未就绪",
] + [f"保留位 {i}" for i in range(23,31)] + ["状态机非法状态"]
STATES = ["空闲","待触发","脉冲中","串内间隔","复位中","故障","非法6","非法7"]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def load_dump(path):
    m = {}
    for number, text in enumerate(Path(path).read_text(encoding="utf-8-sig").splitlines(), 1):
        text = text.partition("#")[0].strip()
        if not text:
            continue
        addr, value = text.split()
        a = int(addr, 16)
        require(0 <= a < 4096 and a % 4 == 0 and a not in m, f"Invalid or duplicate offset line {number}")
        digits=value.lower().removeprefix("0x")
        require(re.fullmatch("[0-9a-fxz]{1,8}",digits),f"Invalid data at {a:x}")
        if "x" in digits or "z" in digits:
            require(a >= 2048, f"Indeterminate register at {a:x}")
            m[a] = None
        else:
            m[a] = int(value,16)
            require(0 <= m[a] <= 0xffffffff, f"Invalid data at {a:x}")
    return m


def vi(word):
    return {"voltage_V":round((word>>16)*150000/65536,3), "current_A":round((word&65535)*500/65536,4)}


def flags(word):
    return [label for i,label in enumerate(FAULTS) if word & (1<<i)]


def bitmap(m, base):
    b = sum(m[base+4*i] << (32*i) for i in range(6))
    require(b < 1<<168, f"Bad channel mask at 0x{base:03X}")
    return [i+1 for i in range(168) if b & (1<<i)]


def nominal(channels):
    return sum(200 if n in (1,84,85,168) else 500 if n in (2,83,86,167) else 1000 for n in channels)


def decode(m):
    require(m[0]==0x59303434 and m[4]==0x00010000, "Unknown device or map revision")
    info = m[0xb0]
    head, count = info&511, (info>>16)&1023
    require(info>>31 and (info&0x7c00fe00)==0 and count<=512 and (count==512 or head==count),
            "Expected a consistent frozen trace")
    frame = []
    for n in range(count):
        slot = (head-count+n) % 512
        word = m[0x800+4*slot]
        require(word is not None, f"Missing valid sample {slot}")
        frame.append({"sample_index":n, "relative_to_last_us":n-count+1, "ram_index":slot, **vi(word)})
    fire = bitmap(m,0x108)
    snapshot = {
        "clock_us_mod_2_32":m[0x150], "pulse":m[0x158], "state":STATES[m[0x15c]&7],
        "fault_hex":f"{m[0xbc]:08X}", "faults":flags(m[0xbc]), **vi(m[0x154]),
        "commanded_modules":fire, "nominal_command_V":nominal(fire),
        "dark_modules":bitmap(m,0x120), "quarantined_modules":bitmap(m,0x138),
    }
    live = {
        "state":STATES[m[8]&7], "faults":flags(m[12]), "inhibits":flags(m[0x80]),
        "commanded_modules":bitmap(m,0xf0), "frame_errors_a5":m[0xa4], "frame_errors_a3":m[0xa8],
        "configured_rest_us":m[0x178], "configured_guard_us":m[0x17c],
    }
    return {"board":"Y044", "live":live,"snapshot":snapshot,"trace_count":count,"trace_head":head}, frame


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("dump",type=Path)
    p.add_argument("--out",type=Path,default=ROOT/"build"/"decoded")
    p.add_argument("--check-example",action="store_true",help="Check the ModelSim tb_control fixture only")
    args=p.parse_args()
    result,frame=decode(load_dump(args.dump))
    snap=result["snapshot"]
    if args.check_example:
        require(result["live"]["state"]=="故障" and not result["live"]["commanded_modules"],"Still firing")
        require(snap["fault_hex"]=="00000008" and snap["nominal_command_V"]==120000,"Bad pre-fault state")
        require(len(frame)==66 and all(s["voltage_V"]==snap["voltage_V"] for s in frame),"Misaligned trace")
        require(result["live"]["configured_guard_us"]==80,"Expected shortened simulation guard")
    args.out.mkdir(parents=True,exist_ok=True)
    (args.out/"snapshot.json").write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    with (args.out/"trace.csv").open("w",encoding="utf-8-sig",newline="") as f:
        writer=csv.DictWriter(f,fieldnames=["sample_index","relative_to_last_us","ram_index","voltage_V","current_A"])
        writer.writeheader()
        writer.writerows(frame)
    print(f"PASS decode mask={snap['fault_hex']} nominal={snap['nominal_command_V']} V samples={len(frame)}")


if __name__=="__main__":
    main()
