"""Reconcile the actual synth_1 port reports with the EPLAN and board review list.
Only produces a CSV. Never creates XDC or promotes default I/O standards to assignments.
"""
from pathlib import Path
import csv
import re
from check_wiring import expected as cabinet_wires

ROOT=Path(__file__).resolve().parents[1]

def rows(p, sep=","):
    with p.open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f, delimiter=sep))

def expected():
    d={}
    def add(b,port,direction,card,terminal,desc,level,source):
        if (b,port) in d or direction not in ("IN","OUT"):
            raise ValueError("Invalid or duplicate port "+port)
        d[b,port]=(direction,card,terminal,desc,level,source)

    for r in rows(ROOT/"docs"/"psm_map.csv"):
        spare=r["PSM编号"]=="SPARE"
        descr="备用" if spare else f'PSM {r["PSM编号"]} · {r["标称电压V"]} V'
        for b,col,direction,card,ref,active,unused in [
            ("A4","A4输出","OUT","965","图纸发送页","1 发光触发","恒 0"),
            ("A5","A5输入","IN","964","图纸接收页","0 有光正常","不参与许可")]:
            add(b,r[col],direction,r["板号"]+" / "+card,r["光口"],descr,unused if spare else active,
                "R3 p."+r[ref])

    out={"xs10_6_close1":"H1 合闸","xs10_7_open1":"H1 分闸","xs11_6_close2":"H2 合闸",
         "xs11_7_open2":"H2 分闸","xs12_1_red":"红灯","xs12_2_green":"绿灯","xs12_6_yellow":"黄灯",
         "xs12_3_power":"供电请求","xs12_7_buzzer":"蜂鸣器"}
    contacts={"xs12_4_dev2_ok":"H2 装置正常","xs12_8_power_fb":"供电已吸合","xs12_9_earth2":"H2 接地刀合",
              "xs13_1_closed1":"H1 合闸","xs13_2_remote1":"H1 远程","xs13_3_earth1":"H1 接地刀合",
              "xs13_4_remote2":"H2 远程","xs13_6_closed2":"H2 合闸","xs13_7_work1":"H1 手车工作",
              "xs13_8_dev1_ok":"H1 装置正常","xs13_9_work2":"H2 手车工作"}
    wires=rows(ROOT/"docs"/"cabinet_wiring.csv")
    links={r["逻辑端口或去向"]:r for r in wires if r["逻辑端口或去向"].startswith("xs")}
    if set(links)!=set(out)|set(contacts) or len(wires)!=34:
        raise ValueError("Check R7 wire count or port names")
    for wire,(k,(x1,x2,tag)) in zip(wires,sorted(cabinet_wires().items())):
        if (wire["线号(W后为原编号)"],wire["端点一"],wire["端点二"],wire["逻辑端口或去向"])!=(f"W{k:03d}",x1,x2,tag):
            raise ValueError(f"Check R7 wire {k}")
    for p,desc in {**out,**contacts}.items():
        conn,pin,_=p.split("_",2)
        add("A4",p,"OUT" if p in out else "IN","AP2 / 967",f"{conn.upper()}.{pin}",desc,
            "1 请求动作" if p in out else "1 表示左列条件成立",
            "R3 p.13,19-21,23-26 / R7 "+links[p]["线号(W后为原编号)"]+" "+links[p]["端点二"])
    ap7=["泄放控制未定义","过压设置镜像","过流设置镜像","无故障且联锁就绪","复位","时序回令",
         "备用","备用","备用","过流阈值","过压阈值","外复位","外使能","外时序","过压故障",
         "泄放反馈","放电棒故障","打火故障","过流故障","备用","备用","备用"]
    for k,desc in enumerate(ap7,1):
        tx=k<12
        if k in (1,7,8,9): level="恒 0"
        elif k in (2,3,10,11): level="频率草案，1 发光"
        elif tx: level="1 发光"
        elif k<=14: level="0 有效，复位取下降沿" if k==12 else "0 有效"
        elif k<=19: level="暂按 1 异常" if k==16 else "1 失光故障"
        else: level="不参与许可"
        add("A4",("ap7_tx" if tx else "ap7_rx_n")+f"[{k}]","OUT" if tx else "IN",
            "AP7 / 970",f"XS{k}",desc,level,"R2 / R3 p.18,39")
    for p,direction,desc,level in [
        ("plc_ok","IN","PLC 许可","1 正常"),("plc_enable_n","OUT","PLC 使能","暂按 0 使能，资料冲突"),
        ("total_fault","IN","总故障","1 故障"),("remote_select","IN","选站","1 远程，0 本地"),
        ("room_i_fv","OUT","中控室电流回传","频率草案"),("room_v_fv","OUT","中控室电压回传","频率草案"),
        ("safety_chain_ok","IN","独立安全链反馈","1 正常")]:
        add("A4",p,direction,"待确认","待确认",desc,level,
            "设计预留" if p in ("safety_chain_ok","remote_select") else "R1，落点待确认")
    for b,dr,conn,page in [("A4","IN","XT17","12"),("A5","OUT","XT02","31")]:
        for p in ["lan2_clk"]+[f"lan2_d[{i}]" for i in range(3)]:
            add(b,p,dr,"AP1 / 963","LAN2 / "+conn,"转发时钟" if p.endswith("clk") else "同步串行数据",
                "协议及物理层待定","R2 / R3 p."+page)
    add("A4","xt21_fiber_rx","IN","AP1 / 963","XT21","A3 采样光输入","编码和极性待定","R3 p.12,39")
    for b,mhz in [("A3",200),("A5",100)]:
        add(b,f"clk_{mhz}","IN","核心板","待确认",f"{mhz} MHz 时钟","上升沿，来源待定","设计假设")
        add(b,"reset_n","IN","核心板","待确认","硬件复位","暂按 0 有效","设计假设")
    for p,conn,desc,level in [
        ("spi_miso","J1.18","U42 SDO","上次转换结果"),("spi_sclk","J1.16","U42 SCLK","40 MHz 突发"),
        ("spi_cs_n","J1.14","U42 CS","0 有效"),("spi_pden","J1.12","U42 PDEN","连续模式恒 0"),
        ("spi_ch_sel","J1.10","U42 CH SEL","暂按 0 电流，1 电压"),
        ("fiber_tx","J2.13","CN25 采样光输出","编码和极性待定")]:
        add("A3",p,"IN" if p=="spi_miso" else "OUT","AP1 / 1032",conn,desc,level,"R4 p.1 / R3 p.39")
    return d

def generate():
    refs=expected()
    header=["位置","RTL端口","方向","板卡","端子或连接器","用途","逻辑约定（非管脚电平）","依据",
            "当前状态","候选球位","候选IO标准","实装板号版本","核准球位","Bank","VCCO_V",
            "实装IO标准","反相级与上电状态","时钟或外部时延","依据图页与网络名","复核人日期"]
    result=[]
    provisional=0
    for b,n in [("A4",238),("A5",190),("A3",8)]:
        ports=rows(ROOT/f"reports/synth/{b}/pins.tsv","\t")
        if len(ports)!=n:
            raise ValueError(f"Unexpected {b} port count")
        pins=set()
        for item in ports:
            p=item["port"]
            dr,*details=refs.pop((b,p))
            if dr!=item["direction"]: raise ValueError(f"Direction mismatch {b}/{p}")
            ball=item["package_pin"]
            if ball:
                if b!="A3" or item["state"]!="PROVISIONAL" or ball in pins or not re.fullmatch("[A-Z]+[0-9]+",ball):
                    raise ValueError(f"Review {b}/{p} candidate {ball}")
                pins.add(ball)
                provisional+=1
            elif item["state"]!="UNRESOLVED":
                raise ValueError(f"Missing assignment status {b}/{p}")
            result.append([b,p,dr,*details,"候选待复核" if ball else "待提供",ball,
                           item["io_standard"] if ball else ""]+[""]*9)
    if refs or provisional!=6 or any(len(row)!=len(header) for row in result):
        raise ValueError(f"Unreconciled ports {refs}")
    path=ROOT/"reports"/"io_review.csv"
    with path.open("w",encoding="utf-8-sig",newline="") as f:
        writer=csv.writer(f)
        writer.writerow(header)
        writer.writerows(result)
    return f"PASS {len(result)} PL port directions and references, {len(result)-provisional} unassigned, {provisional} tentative"

if __name__=="__main__":
    print(generate())
