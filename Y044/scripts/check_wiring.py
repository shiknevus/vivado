"""Verify Y044 cabinet wire numbers against the project wiring schedule (read only)."""
import argparse
import csv
import hashlib
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile

ROOT=Path(__file__).resolve().parents[1]
SOURCE=Path("D:/eplanprj/Y044/doc/03_电气输出/ZB3.624.145JL 系统总控_20261221.docx")
# design port, wire number and terminal from R3 / R7. Point-to-point check only.
AP2={
    32:("xs10_6_close1","K1:A1"),33:("xs10_7_open1","K2:A1"),
    36:("xs11_6_close2","K3:A1"),37:("xs11_7_open2","K4:A1"),
    38:("xs12_1_red","H2:R"),39:("xs12_2_green","H2:G"),40:("xs12_3_power","AP8/XS01:3"),
    41:("xs12_4_dev2_ok","AP10/XS02:2"),42:("xs12_6_yellow","H2:Y"),43:("xs12_7_buzzer","H2:BZ"),
    44:("xs12_8_power_fb","AP8/XS02:2"),45:("xs12_9_earth2","AP9/XS04:6"),
    46:("xs13_1_closed1","AP8/XS04:4"),47:("xs13_2_remote1","AP8/XS04:2"),
    48:("xs13_3_earth1","AP9/XS02:2"),49:("xs13_4_remote2","AP9/XS02:6"),
    50:("xs13_6_closed2","AP9/XS04:2"),51:("xs13_7_work1","AP8/XS04:6"),
    52:("xs13_8_dev1_ok","AP9/XS02:4"),53:("xs13_9_work2","AP9/XS04:4")
}

def expected():
    wires={9:("A1-X4:1:1（上）","S1:1","硬接线"),10:("A1-X4:2:1（上）","S1:2","硬接线")}
    for i,(line,terminal) in enumerate([("1A",1),("1B",6),("2A",3),("2B",8)]):
        wires[19+i]=("A8:"+line,"XT11:"+str(terminal),"串口服务器")
    for i in range(4):
        term=f"X{14+2*(i//2)}:{1+i%2}"
        wires[125+i]=(f"S1:{i+3}",term+":1（上）","硬接线")
        wires[134+i]=(term+":2（下）",f"XT14:{i+1}","硬接线")
    for k,(port,endpoint) in AP2.items():
        connector,contact,_=port.split("_",2)
        wires[k]=(f"AP2/{connector.upper()}:{contact}",endpoint,port)
    return wires

def parse(path):
    with ZipFile(path) as z:
        tree=ET.fromstring(z.read("word/document.xml"))
    found={}
    for row in tree.iter():
        if not row.tag.endswith("}tr"): continue
        cells=["".join(x.text or "" for x in cell.iter() if x.tag.endswith("}t")).strip().replace("：",":")
               for cell in row if cell.tag.endswith("}tc")]
        if len(cells)<4 or not cells[1].isdigit(): continue
        k=int(cells[1])
        if k in found: raise ValueError(f"Repeated wire {k}")
        found[k]=cells[2],cells[3],cells[-2]
    return found

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("docx",type=Path,nargs="?",default=SOURCE)
    source=p.parse_args().docx
    found=parse(source)
    sha=hashlib.sha256(source.read_bytes()).hexdigest()
    records=[]
    for k,(start,end,port) in sorted(expected().items()):
        if k not in found or found[k][:2]!=(start,end):
            raise ValueError(f"Review wire {k}, got {found.get(k)}, expected {start} -> {end}")
        if k>=125 and "急停常开" not in found[k][2]:
            raise ValueError(f"Emergency annotation differs on wire {k}")
        records.append([f"W{k:03d}",start,end,port,found[k][2],"R7",sha])
    with (ROOT/"docs"/"cabinet_wiring.csv").open("w",encoding="utf-8-sig",newline="") as f:
        w=csv.writer(f)
        w.writerow(["线号(W后为原编号)","端点一","端点二","逻辑端口或去向","原备注","资料","文档SHA256"])
        w.writerows(records)
    print(f"PASS R7 {len(records)} cabinet connections including {len(AP2)} AP2 ports. Check contact polarity on site.")

if __name__=="__main__":
    main()
