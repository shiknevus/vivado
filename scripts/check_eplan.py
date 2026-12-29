"""Extract connector positions from EPLAN export and verify every PSM channel.
Read-only on the project material. Requires PyMuPDF. No PDF text is copied out.
"""
import argparse
import collections
import csv
import hashlib
import pathlib
import re

import pymupdf

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = pathlib.Path("D:/eplanprj/Y044/Y044_la/Y044.edb/DOC/Y044_原理图文件.pdf")


def require(test, message):
    if not test:
        raise ValueError(message)


def parse_page(doc, page, ap, tx):
    s = " ".join(doc[page-1].get_text().split())
    label = "触发OUT" if tx else "故障IN"
    require(f"-AP{ap}" in s and ("ZB2.909.965" if tx else "ZB2.909.964") in s, f"p{page} card changed")
    items = re.findall(r"XS([0-9]+) PSM#([0-9]+)" + label + r"(?:\(([0-9]+)V\))?", s)
    spare = re.findall(r"XS([0-9]+) 备用ST([0-9]+)", s)
    require(len(items) == 42 and len(spare) == 4, f"p{page} expected 42+4")
    result = {int(xs): (int(psm), int(v or 1000)) for xs, psm, v in items}
    for xs, n in spare:
        require(int(xs) == 42+int(n), f"p{page} spare {n}")
        result[int(xs)] = (None, None)
    require(set(result) == set(range(1, 47)), f"p{page} connector positions")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pdf", type=pathlib.Path, nargs="?", default=SOURCE)
    args = parser.parse_args()
    digest = hashlib.sha256(args.pdf.read_bytes()).hexdigest()
    rows, volts = [], {}
    with pymupdf.open(str(args.pdf)) as doc:
        require(len(doc) == 39, "Unexpected drawing revision")
        for j in range(4):
            ap, ptx, prx = j+3, j+14, j+32
            tx, rx = parse_page(doc, ptx, ap, True), parse_page(doc, prx, ap, False)
            require(tx == rx, f"AP{ap} trigger and feedback mismatch")
            for xs in range(1, 47):
                psm, v = tx[xs]
                if xs <= 42:
                    require(psm == j*42+xs and psm not in volts, f"Unexpected PSM #{psm}")
                    volts[psm] = v
                    reg, bit = divmod(psm-1, 32)
                    masks = [f"0x{base+4*reg:03X}" for base in (0x58, 0xC0, 0xD8, 0xF0)]
                    fields = [psm, v, psm-1, bit, *masks]
                else:
                    fields = ["SPARE", "", "", "", "", "", "", ""]
                rows.append([f"AP{ap}", f"XS{xs}", f"ap{ap}_tx[{xs-1}]",
                             f"ap{ap}_rx_n[{xs-1}]", ptx, prx, *fields])
    require(collections.Counter(volts.values()) == {200: 4, 500: 4, 1000: 160}, "Ratings changed")
    require({i for i, v in volts.items() if v == 200} == {1, 84, 85, 168}, "200V map")
    require({i for i, v in volts.items() if v == 500} == {2, 83, 86, 167}, "500V map")
    with (ROOT/"docs"/"psm_map.csv").open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["板号","光口","A4输出","A5输入","图纸发送页","图纸接收页","PSM编号","标称电压V",
                         "RTL位号","寄存器位","离线掩码偏移","失光偏移","隔离偏移","触发偏移"])
        writer.writerows(rows)
    summary = [
        f"Input PDF SHA256 = {digest}",
        "A4 AP3..6 (965) pages 14..17, A5 AP3..6 (964) pages 32..35",
        "200V: #1 #84 #85 #168",
        "500V: #2 #83 #86 #167",
        "1000V: remaining 160 (nominal value from specification)",
        "PASS EPLAN 168 paired positions and 16 paired spares. Package pins outside scope.",
    ]
    (ROOT/"reports").mkdir(exist_ok=True)
    (ROOT/"reports"/"eplan_check.txt").write_text("\n".join(summary)+"\n", encoding="ascii")
    print("\n".join(summary))


if __name__ == "__main__":
    main()
