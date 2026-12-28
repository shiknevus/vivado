"""Build the self-contained offline review page from checked evidence."""
from csv import DictReader
import json
from html import escape
from html.parser import HTMLParser
from pathlib import Path
from statistics import median
from summary_pages import make_pages

R=Path(__file__).resolve().parents[1]/"reports"
evidence=json.loads((R/"checks.json").read_text(encoding="utf8"))
snapshot=json.loads((R/"example"/"snapshot.json").read_text(encoding="utf8"))
def rows(name):
    return list(DictReader((R/"modelsim"/name).read_text(encoding="utf-8-sig").splitlines()))

events=rows("replacement.csv")
plant=rows("plant.csv")
interruptions=rows("interruptions.csv")
commands=rows("command.csv")
delays=[float(row["delay_ns"])/1000 for row in events[:-1]]
trip=float(events[-1]["delay_ns"])/1000
if len(evidence["tests"])!=20 or len(interruptions)!=9 or len(events)!=44:
    raise ValueError("Rerun the complete ModelSim regression and scripts/verify.py first")
for test,description in evidence["tests"].items():
    log=(R/"modelsim"/(test+".log")).read_text(encoding="utf-8-sig",errors="replace")
    if f"# PASS {test} {description}" not in log.splitlines():
        raise ValueError(f"Stale or missing evidence for {test}")

def txt(x,y,s,anchor="middle",color="#52657a"):
    return f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-size="14" fill="{color}">{s}</text>'

def frame(title,pts):
    return (f'<svg viewBox="0 0 936 256" role="img" aria-label="{title}" xmlns="http://www.w3.org/2000/svg">'
            f'<title>{title}</title>'+''.join(pts)+'</svg>')

def axis(points,sy,ticks):
    for n,label in ticks:
        y=sy(n)
        points.append(f'<path d="M64 {y}H913" stroke="#dde6e9"/>')
        points.append(txt(55,y+5,label,"end"))


def bars():
    items=[txt(12,18,"µs","start")]
    sy=lambda y:218-y*60
    axis(items,sy,[(k,str(k)) for k in (0,1,2,3)])
    for idx,row in enumerate(events):
        x=69+idx*19.2
        value=float(row["delay_ns"])/1000
        color="#cf5a32" if idx==43 else "#147875" if row["rating_V"]=="1000" else "#3361a5"
        label=f'第 {idx+1} 次 · PSM {row["psm"]} · {value:.3f} µs'
        items.append(f'<rect x="{x}" y="{sy(value)}" width="14" height="{value*60}" rx="2" fill="{color}"><title>{label}</title></rect>')
        if idx==0 or (idx+1)%5==0 or idx==43:
            items.append(txt(x+7,241,idx+1))
    return frame("44 次失光事件响应时间",items)


def step_plot(start,end,step,low,high,level_step,title,both):
    items=[txt(12,18,"kV","start")]
    sx=lambda t:64+(t-start)*849/(end-start)
    sy=lambda v:213-(v-low)*174/(high-low)
    axis(items,sy,[(k,f"{k/1000:g}") for k in range(low,high+1,level_step)])
    for n in range(start,end+1,step):
        items.append(txt(round(sx(n),1),242,n))
    for key,color in [("command_V","#3268b5"),("available_V","#c06227")][:2 if both else 1]:
        pts=[]
        prev=0
        for row in commands:
            t=float(row["time_ns"])/1000
            value=int(row[key])
            if t<=start: prev=value
            elif t>end: break
            else:
                if not pts: pts.append(f"M64 {sy(prev):.2f}")
                if value!=prev:
                    pts.append(f"H{sx(t):.2f}V{sy(value):.2f}")
                prev=value
        pts.append("H913")
        dash=' stroke-dasharray="6 4"' if both and key=="available_V" else ''
        items.append(f'<path d="{" ".join(pts)}" stroke="{color}" stroke-width="2.3" fill="none"{dash}/>')
    return frame(title,items)


series=[
    ("不校正，增益 0.988","#768398"),("校正，增益 0.988","#00887e"),
    ("校正，增益 1.012","#3268b5"),("限幅 3 步，增益 0.980","#c06227")]
def plot():
    items=[txt(12,18,"kV","start")]
    sy=lambda v:219-(v-96500)*0.036
    axis(items,sy,[(k,f"{k/1000:.0f}") for k in range(97000,102001,1000)])
    for t in range(200,1001,100):
        items.append(txt(64+(t-200)*1.06125,242,str(t)))
    for i,(title,col) in enumerate(series):
        sub=[(int(s["time_us"]),int(s["model_V"])) for s in plant if int(s["case_id"])==i and int(s["time_us"])>=200]
        if len(sub)!=801 or any(not (14<=sy(v)<=219) for _,v in sub):
            raise ValueError("Unexpected model range or sample count")
        xy=" ".join(f"{64+(t-200)*1.06125:.1f},{sy(v):.2f}" for t,v in sub)
        items.append(f'<polyline points="{xy}" fill="none" stroke="{col}" stroke-width="2.5" stroke-linejoin="round"><title>{title}</title></polyline>')
    return frame("简化离散模型的平顶电压",items)


CSS="""
*{box-sizing:border-box}body{margin:0;background:#f0f4f5;color:#172d3d;font:15px/1.66 "Segoe UI","Microsoft YaHei",sans-serif;font-variant-numeric:tabular-nums}
header{background:#102f42;color:white;border-top:6px solid #16a79a}main,header>div,footer{width:min(1100px,94%);margin:auto}
header>div{padding:34px 0 29px}h1{font-weight:600;font-size:clamp(23px,3.5vw,36px);margin:6px 0 9px;letter-spacing:.04em}
header p{margin:0;color:#dfeff2}header small{letter-spacing:.14em;color:#8cd7ce}
nav{display:flex;flex-wrap:wrap;gap:10px 21px;margin:18px 0 0}nav a{color:#fff;border-bottom:1px solid #46a99f}
a{color:#14616e;text-decoration:none}a:hover,a:focus{text-decoration:underline}main{padding-top:22px}
.hold{background:#fff4e5;color:#753d16;border-left:4px solid #d77924;padding:14px 20px;margin:0 0 18px}
.cards{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}.cards div,section{background:white;border:1px solid #dce5e8;border-radius:10px}
.cards div{padding:14px 20px;color:#526578}.cards b{font-size:28px;display:block;color:#106860;font-weight:600}
section{margin:18px 0;padding:22px 28px}h2{font-size:21px;margin:0 0 9px}h2 span{font:600 16px Consolas;color:#128278;margin-right:12px}
p{margin:8px 0 13px}svg{display:block;width:100%;margin:12px 0 8px}svg rect:hover{opacity:.7}
ul.legend{list-style:none;padding:0;margin:8px 0;display:flex;flex-wrap:wrap;gap:5px 24px;font-size:14px}
.legend li{border-left:10px solid var(--ink);padding-left:9px}.sub{color:#53677b;font-size:14px}
details{padding-top:6px}summary{cursor:pointer;color:#116764;font-weight:600}.scroll{overflow:auto}
table{border-collapse:collapse;width:100%;font-size:14px;white-space:nowrap;margin:10px 0;text-align:left}
th{background:#eaf1f3}th,td{padding:8px 12px;border-bottom:1px solid #e0e8eb}tbody tr:hover{background:#f3fbfa}
code{font:14px Consolas,monospace}footer{padding:4px 0 30px;font-size:14px;color:#495b67}
@media(max-width:720px){.cards{grid-template-columns:1fr 1fr}.cards div{padding:12px}.cards b{font-size:22px}section{padding:16px}h2{font-size:18px}}
@media print{body{background:white;font-size:11pt}header{background:white;color:#142e42}header p,header small{color:#164962}nav{display:none}section{break-inside:avoid}summary{display:none}}
"""
html=[f"""<!doctype html>
<html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Y044 波形与验证明细</title><style>{CSS}</style>
<body><header><div><small>ZB-26-Y044　/　FPGA + PS　/　V1.0</small>
<h1>波形与验证明细</h1>
<p>Vivado 2018.3　·　ModelSim SE-64 10.6d　·　Xilinx SDK 2018.3</p>
<nav><a href="index.html">评审结果</a><a href="simulation.html">仿真报告</a><a href="#fault">替补时延</a><a href="#loop">平顶校正</a><a href="#timing">时序与接口</a><a href="#logs">复测证据</a><a href="../README.md">工程说明</a></nav></div></header>
<main><p class="hold"><strong>限离线验证。</strong> 实装器件、引脚、电平、柜间协议及硬联锁待确认。临时布局只用于时序试算。未生成下载文件，未接入设备。</p>
<div class="cards"><div><b>3 / 3</b>正式工程综合通过</div><div><b>{len(evidence['tests'])} / 20</b>ModelSim 测试通过</div>
<div><b>168 + 16</b>模块与备用光口对</div><div><b>{max(delays):.3f} µs</b>波形最长替补时间</div></div>
<section id="fault"><h2><span>01</span>120 kV 指令下连续注入失光</h2>
<p>每次移除一只正在工作的模块，以 A5 反馈输入变化为起点，统计 A4 有效触发组合恢复到标称 120 kV 的时间。43 次替补的中位数为 {median(delays):.3f} µs。第 44 次容量不足，{trip:.3f} µs 后全部关闭。</p>
<ul class="legend"><li style="--ink:#3361a5">500 V 模块</li><li style="--ink:#147875">1 kV 模块</li><li style="--ink:#cf5a32">容量不足时全关</li></ul>
{bars()}<p class="sub">横轴为注入次序。WLF 读取输出变化时刻，测试台在下一检查沿取样，保守值为 2.920 µs。20 µs 要求还需核对实物光路和 PSM 响应。<a href="modelsim/tb_system.wlf">原始波形</a> · <a href="modelsim/replacement.csv">逐事件 CSV</a></p>
<details><summary>展开 44 次事件及模块编号</summary><div class="scroll"><table><thead><tr><th>次序</th><th>模块</th><th>额定值 V</th><th>注入时刻 µs</th><th>故障位熄灭 µs</th><th>结果</th><th>时延 µs</th></tr></thead><tbody>"""]
for e in events:
    result="替补" if e["result"]=="replaced" else "全关"
    html.append(f'<tr><td>{e["event"]}</td><td>PSM #{e["psm"]}</td><td>{e["rating_V"]}</td><td>{float(e["fault_ns"])/1000:.3f}</td><td>{float(e["channel_off_ns"])/1000:.3f}</td><td>{result}</td><td>{float(e["delay_ns"])/1000:.3f}</td></tr>')
html.append(f"""</tbody></table></div></details>
<details><summary>查看实际 ModelSim 指令波形和前两次替补</summary>
<p class="sub">横轴为仿真时刻，单位 µs。上升段共 120 个台阶，每步 1 kV，仿真步间隔为 410～420 ns。</p>
{step_plot(20,80,5,0,120000,30000,"A4 上升指令",False)}
<ul class="legend"><li style="--ink:#3268b5">A4 已发触发标称和</li><li style="--ink:#c06227">扣除失光模块后的标称和</li></ul>
{step_plot(102,108,1,119000,120000,500,"两次 500 V 替补放大图",True)}
<p class="sub">两组数值均按 WLF 中的信号与各模块额定值计算。第二图纵轴已放大。实际功率端波形需仪器测量。<a href="modelsim/command.csv">导出指令序列</a></p></details>
<details><summary>展开 9 项运行中故障注入与恢复检查</summary>
<p class="sub">每项均在输出稳定后注入，测至全部触发撤销。信号恢复后仍要求重新复位、武装。采样持续过流是 10 个样本的后备保护，独立的打火硬输入另测。仅为本次 RTL 取样相位的结果。</p>
<div class="scroll"><table><thead><tr><th>故障注入</th><th>故障位</th><th>撤销延迟 µs</th><th>恢复后</th></tr></thead><tbody>""")
cases=["A5 转发时钟停摆","A3 采样拔纤","A5 帧一位翻转","A3 曼彻斯特数据位翻转","串行采样过压",
       "采样持续过流后备","检测期后采样欠压","独立安全链反馈撤销","控制权切换"]
for c,v in zip(cases,interruptions):
    html.append(f'<tr><td>{c}</td><td>{v["fault_bit"]}</td><td>{float(v["delay_ns"])/1000:.3f}</td><td>无自动重启</td></tr>')
html.append("""</tbody></table></div><a href="modelsim/interruptions.csv">故障注入 CSV</a> · <a href="modelsim/tb_disconnect.log">ModelSim 日志</a></details></section>
<section id="loop"><h2><span>02</span>100 kV 平顶校正 · 假设模型</h2>
<p>给简化模型施加固定增益偏差，每微秒向当前目标移动一半。曲线用于检查调节方向、收敛与限幅。橙色曲线展示校正余量不足的情况。</p><ul class="legend">""")
for i,(s,c) in enumerate(series):
    v=[int(x["model_V"]) for x in plant if int(x["case_id"])==i][-1]
    html.append(f'<li style="--ink:{c}">{s} · {v/1000:.3f} kV</li>')
html.append(f"""</ul>{plot()}<p class="sub">横轴为脉冲开始后的时间，单位 µs。曲线仅绘出 200～1000 µs。该模型不能验证实际过冲、纹波、顶降或标定精度。<a href="modelsim/plant.csv">4000 个模型样本</a></p></section>
<section id="timing"><h2><span>03</span>时序和实物接口</h2>
<div class="scroll"><table><thead><tr><th>柜体</th><th>候选器件</th><th>独立 PL 建立 / 保持 ns</th><th>完整试算建立 / 保持 ns</th><th>缺引脚 / 声明端口</th></tr></thead><tbody>""")
for b,d in evidence["boards"].items():
    def sl(phase):
        return f'<a href="{phase}/{b}/timing.rpt">{d[phase]["wns"]:.3f} / {d[phase]["whs"]:.3f}</a>'
    html.append(f'<tr><td><b>{b}</b></td><td>{d["part"]}</td><td>{sl("routed")}</td><td>{sl("estimate")}</td><td><a href="synth/{b}/pins.tsv">{d["missing"]} / {d["ports"]}</a></td></tr>')
html.append(f"""</tbody></table></div>
<p>临时自动选脚模型的已约束路径通过。A4 的 211 位握手数据总线仍有 CDC-15 提示，逐位最大延迟余量最低 {evidence["held_min_slack_ns"]:.3f} ns。原始 UCIO-1、NSTD-1 检查保留。A3 的 6 个候选球位仍需实物核对。</p>
<p class="sub"><a href="routed/A4/held_bus.rpt">握手路径</a> · <a href="estimate/A4/unresolved_io.rpt">A4 DRC</a> · <a href="estimate/A5/unresolved_io.rpt">A5 DRC</a> · <a href="estimate/A3/unresolved_io.rpt">A3 DRC</a> · <a href="io_review.csv">436 个 PL 端口</a> · <a href="../docs/psm_map.csv">光口位号</a> · <a href="../docs/interfaces.md">接线及假设</a></p></section>
<section id="logs"><h2><span>04</span>复测证据</h2>
<p>打火样例的首次故障字为 <code>0x{snapshot["snapshot"]["fault_hex"]}</code>。撤销前的触发组合标称 {snapshot["snapshot"]["nominal_command_V"]/1000:.0f} kV，撤销后仍触发的模块为 {len(snapshot["live"]["commanded_modules"])} 只。冻结数据共 {snapshot["trace_count"]} 对。</p>
<p><a href="example/snapshot.json">快照 JSON</a> · <a href="example/trace.csv">录波 CSV</a> · <a href="checks.txt">核验清单</a> · <a href="software/test_net.log">通信解析测试</a> · <a href="modelsim/ps_check.txt">PS7 访问和告警核对</a> · <a href="../docs/verification.md">复测步骤</a></p>
<p class="sub">DPI-C 联测将 33 个内存报文送入固件解析器。PS7 模型全部 194 次访问均返回 OKAY，厂商 VIP 与生成封装的告警保留在日志中。未测试真实网络或 ARM 启动。</p>
<details><summary>展开全部 ModelSim 日志</summary><div class="scroll"><table><tbody>""")
for key,value in evidence["tests"].items():
    html.append(f'<tr><td><a href="modelsim/{key}.log"><code>{key}</code></a></td><td>{escape(value)}</td></tr>')
html.append("""</tbody></table></div></details></section></main>
<footer>Y044 · 仅显示本地文件中的验证结果。不读取设备，不提供控制操作。 · <a href="../docs/operation.md">离线操作与故障复核</a></footer></body></html>""")
content="\n".join(html)
if (R/"rebuild.txt").is_file():
    content=content.replace('<a href="checks.txt">核验清单</a>',
        '<a href="checks.txt">核验清单</a> · <a href="rebuild.txt">独立重建对照</a>')

class LinkCheck(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids=set()
        self.links=[]

    def handle_starttag(self,tag,attrs):
        values=dict(attrs)
        if "id" in values:
            self.ids.add(values["id"])
        if values.get("href"):
            self.links.append(values["href"])

pages=make_pages(R,evidence,events,bars())
pages["details.html"]=content
checked={}
for name,html_data in pages.items():
    parser=checked[name]=LinkCheck()
    parser.feed(html_data)
    parser.close()
for name,parser in checked.items():
    for href in parser.links:
        path,_,anchor=href.partition("#")
        target=path or name
        if target not in pages and not (R/target).is_file():
            raise ValueError(f"Broken report link: {href}")
        if anchor and (target not in checked or anchor not in checked[target].ids):
            raise ValueError(f"Broken report section: {href}")
for name,html_data in pages.items():
    (R/name).write_text(html_data,encoding="utf-8")
print("PASS review, ModelSim summary, link checks, 44 events, 9 interruptions, 4 model curves, 20 test logs")
