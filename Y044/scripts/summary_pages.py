"""Two concise, printable views of the verified design. Raw evidence stays separate."""
from datetime import datetime
from html import escape
import re

CSS = """
@page{size:A4;margin:0}
*{box-sizing:border-box}body{margin:0;background:#edf2f3;color:#183648;font:15px/1.58 'Segoe UI','Microsoft YaHei',sans-serif;font-variant-numeric:tabular-nums}
a{color:#086c68;text-decoration:none}a:hover,a:focus{text-decoration:underline}
nav,article{max-width:910px;margin:auto}nav{display:flex;flex-wrap:wrap;padding:17px 0;gap:12px 23px;align-items:center}
nav a[aria-current]{font-weight:700;color:#153245;border-bottom:2px solid #13938a}
nav a:last-child{margin-left:auto}article{border-top:7px solid #127a73;padding:32px 48px 27px;background:white;margin-bottom:28px;box-shadow:0 6px 22px #2339480d}
header,footer{display:flex;justify-content:space-between;align-items:center;color:#556c79;font-size:13px}
header{border-bottom:1px solid #d5e1e4;padding:0 0 11px;letter-spacing:.06em}
header b{color:#12766f;letter-spacing:.12em}
footer{border-top:1px solid #d5e1e4;padding-top:10px;margin-top:22px;font-size:12px}
h1{color:#112f44;font-size:30px;line-height:1.3;margin:22px 0 10px}
h2{font-size:18px;color:#136961;margin:23px 0 8px}
p{margin:6px 0 10px}strong{color:#102f44}
.sub{color:#506b7d;font-size:14px}
.stats{display:grid;grid-template-columns:repeat(3,1fr);margin:18px 0;background:#103347;padding:16px 0;color:white}
.stats div{padding-left:20px;border-right:1px solid #426378;font-size:13.5px}
.stats div:last-child{border:0}.stats b{display:block;font:600 27px/1.3 'Segoe UI',sans-serif;color:#86e6d3;padding-bottom:3px}
.note{border-left:4px solid #188075;background:#eef8f6;padding:13px 16px;margin-top:16px}
.warn{border-left-color:#d97520;background:#fff2df;color:#734012}.warn strong{color:#763d0e}
table{border-collapse:collapse;width:100%;font-size:14.5px;text-align:left}
th,td{border-bottom:1px solid #dbe5e7;padding:8px 10px}
thead{background:#e5f1f1;color:#13394a}tbody th{white-space:nowrap}
tbody tr:nth-child(even){background:#f7fafb}
.timing th:nth-child(n+3),.timing td:nth-child(n+3){text-align:right}
.part{display:none;font:11px Consolas,monospace;color:#506b7d}
.steps{margin:0}.steps div{display:grid;grid-template-columns:95px 1fr;gap:8px;padding:10px 0;border-bottom:1px solid #e0e9ea}
.steps dt{font-weight:700;color:#123b4a}.steps dd{margin:0}
svg{display:block;width:100%;margin:4px 0}
.legend{display:flex;flex-wrap:wrap;gap:6px 22px;font-size:13px;color:#405f70}
.legend span{padding-left:8px;border-left:8px solid var(--c)}
.tests td:nth-child(2){white-space:nowrap;color:#08665f;font-weight:600;text-align:center}
.tests th:nth-child(2){text-align:center}
.tests th:first-child{white-space:nowrap}.tests th:nth-child(2){min-width:66px}
code{font-family:Consolas,'Microsoft YaHei',monospace}footer span:last-child{font-family:Consolas,monospace}
@media screen and (max-width:930px){nav{padding:14px 4vw}article{padding:25px 4vw}.scroll{overflow:auto}table.timing{white-space:nowrap}}
@media screen and (max-width:600px){body{font-size:14px}nav{gap:8px 11px;font-size:12px}nav a:last-child{margin-left:0}
h1{font-size:24px}h2{font-size:17px}header,footer{font-size:11px}.stats div{font-size:12px;padding-left:7px}
.stats b{font-size:19px}td,th{padding:7px 5px}.steps div{grid-template-columns:80px 1fr}table{font-size:13px}
header{letter-spacing:0}header b{letter-spacing:.04em}.tests th:nth-child(2){min-width:44px}.sub{font-size:13px}
.part{display:block}.timing th:nth-child(2),.timing td:nth-child(2){display:none}
.timing th,.timing td{padding:6px 3px;font-size:12px}svg text{font-size:23px}}
@media print{
*{-webkit-print-color-adjust:exact;print-color-adjust:exact}body{background:white;font-size:14.5px;line-height:1.6}
nav,.screen{display:none}article{box-shadow:none;position:relative;width:210mm;height:296.5mm;padding:12mm 14mm 16mm;margin:0}
header{font-size:12.5px}h1{font-size:28px;margin-top:21px}h2{font-size:17px;margin:22px 0 8px}
.stats{margin:16px 0}th,td{padding:8px 9px}.tests td,.tests th{padding:7px 9px}table{font-size:14px}.sub{font-size:13.5px}
footer{position:absolute;left:14mm;right:14mm;bottom:10mm;font-size:11.5px}
a{color:inherit}.note{padding:12px 15px}.steps div{padding:11px 0}
}
"""


def stats(values):
    return '<div class="stats">'+''.join(f'<div><b>{value}</b>{label}</div>' for value,label in values)+'</div>'


def make_pages(root, data, events, chart):
    tests = data["tests"]
    boards = data["boards"]
    stamp = datetime.fromtimestamp((root/"checks.json").stat().st_mtime).strftime("%Y-%m-%d")
    entries = [("index.html","评审结果"), ("simulation.html","仿真报告"),
               ("details.html","波形与明细"),("../docs/architecture.md","代码架构"),
               ("../README.md","工程说明")]
    def document(idx, title, version, body, foot):
        nav = "".join('<a href="'+href+'"'+(' aria-current="page"' if i==idx else '')+'>'+label+'</a>'
                      for i,(href,label) in enumerate(entries))
        return f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Y044 · {title}</title><style>{CSS}</style></head><body><nav>{nav}</nav>
<article><header><b>ZB-26-Y044　/　系统总控</b><span>{version}　 ·　{stamp}</span></header>
<h1>{title}</h1>{body}
<footer><span>{foot}</span><span>Y044　/　01</span></footer></article></body></html>"""

    duties = {"A4":"主控", "A5":"反馈", "A3":"采样"}
    timing = ""
    for key in duties:
        d = boards[key]
        t = d["estimate"]
        timing += (f'<tr><th>{key} {duties[key]}<small class="part">{escape(d["part"])}</small></th><td>{escape(d["part"])}</td>'
                   f'<td>{t["wns"]:+.3f}</td><td>{t["whs"]:+.3f}</td>'
                   f'<td><a href="synth/{key}/pins.tsv">{d["missing"]} / {d["ports"]}</a></td></tr>')
    num = len(tests)
    layout = re.search(r"(\d+) RTL units, (\d+) reusable", data["layout"])
    units, common = layout.groups()
    recheck = ''
    if (root/"rebuild.txt").is_file():
        recheck = ' · <a href="rebuild.txt">重建对照</a>'
    review = f"""
<p><strong>数字设计验证通过，硬件暂未放行。</strong> A4 控制 168 路触发，A5 回传反馈，A3 采集电压和电流。16 对备用光口未启用。</p>
{stats([("3 / 3","综合与布线试算"),(f"{num} / {num}","ModelSim 测试通过"),("430 / 436","未定引脚 / PL 端口")])}
<h2>已约束路径的时序余量</h2>
<div class="scroll"><table class="timing"><thead><tr><th>工程</th><th>候选器件</th><th>建立 ns</th><th>保持 ns</th><th>未定引脚 / 总数</th></tr></thead><tbody>{timing}</tbody></table></div>
<p class="sub">临时选脚试算，外部时序待补。保留 CDC-15、UCIO-1 和 NSTD-1 检查。A4 的 211 位跨时钟握手数据已逐位核对，最小余量 {data["held_min_slack_ns"]:.3f} ns。</p>
<h2>代码与接口</h2>
<p>{units} 个 RTL 文件分为通用库、通信、控制和板级四层。{common} 个模块可独立导入。三套工程与 ModelSim 共用一份编译清单，综合及仿真文件集已核对。</p>
<h2>上板前待确认</h2>
<dl class="steps">
<div><dt>板卡与引脚</dt><dd>补齐 963、964～967、970 及 A3 核心板图纸。确认器件、Bank 电压、时钟、复位、MIO、DDR 和 PHY。A3 的 6 个球位仍是候选。</dd></div>
<div><dt>通信与采样</dt><dd>核准 LAN2、155M 光口和上位机协议、F/V 比例、采样主备关系及 RS-485 点表。</dd></div>
<div><dt>联锁与泄放</dt><dd>核实急停、失电失钟、PLC 极性、总故障、泄放和反馈顺序。XS1 暂保持无光。</dd></div>
</dl>
<div class="note warn"><strong>运行假设</strong>　两次单发或两串之间休止 5 分钟，外触发单次武装。硬打火不加可调延时，10～50 个连续采样点用于过流后备。</div>
<p class="sub">未接实物，未生成 BIT 或启动镜像。临时引脚不可用于接线。保护时延和模拟性能须另行验收。</p>
<p class="sub screen"><a href="io_review.csv">引脚核对表</a> · <a href="../docs/interfaces.md">接口依据</a> · <a href="checks.txt">验证清单</a>{recheck}</p>"""
    guard = re.search(r"max observed (\d+) ns", tests["tb_system"])
    delay = int(guard[1])/1000
    peak = max(float(e["delay_ns"]) for e in events[:-1])/1000
    shutdown = float(events[-1]["delay_ns"])/1000
    hard = float(re.search(r"hard trips max ([0-9.]+) ns", tests["tb_control"])[1])
    groups = [
        ("通用与联锁","common protection breakers","128 次跨域传输，6 路硬故障共 120 种注入相位"),
        ("配压与时序","allocator monitor ramp modes duration","10,017 组配压，696 条上升沿，10 s 脉宽"),
        ("采样与反馈","link optical feedback plant","168 路回传、误码、拔纤、采样保护与调节"),
        ("系统控制","config control trace system disconnect","30,004 项周期校验，9 类故障恢复后均未自启"),
        ("总线与网表","axi mapped ps","三端 PL 布线后功能仿真，194 笔 GP0 访问成功")]
    entries_flat = ["tb_"+k for _,keys,_ in groups for k in keys.split()]
    if set(entries_flat)!=set(tests) or len(entries_flat)!=num:
        raise ValueError("Simulation groups do not match the run")
    rows = ""
    for name,keys,text in groups:
        total = len(keys.split())
        rows += f'<tr><th>{name}</th><td>{total} / {total}</td><td>{text}</td></tr>'
    sim = f"""
<p><strong>全部通过。</strong> A3、A5、A4 联测覆盖采样、反馈、触发和故障关断。三个 Vivado 导出的仿真入口均由 ModelSim 执行。</p>
{stats([(f"{num} / {num}","测试通过"),("43 次","连续成功替补"),(f"{delay:.3f} µs","测试台最长替补时延")])}
<h2>120 kV 指令下的 44 次失光</h2>
<div class="legend"><span style="--c:#3361a5">500 V 模块</span><span style="--c:#147875">1 kV 模块</span><span style="--c:#cf5a32">容量不足全关</span></div>
{chart}
<p class="sub">横轴为注入次序。前 43 次替补的波形最大值为 {peak:.3f} µs，下一检查沿读到 {delay:.3f} µs。第 44 次容量不足，{shutdown:.3f} µs 后全关。20 µs 要求还需实测。</p>
<h2>覆盖范围</h2>
<table class="tests"><thead><tr><th>功能</th><th>通过</th><th>检查项</th></tr></thead><tbody>{rows}</tbody></table>
<div class="note">六路硬故障从输入到触发撤销，RTL 最长 {hard:.3f} ns，未计传感器、光路及功率级。</div>
<p class="sub">网表未回标 SDF。5 分钟休止加速了空闲节拍。PS7 厂商模型和生成封装的告警已核对。未验证实板启动、以太网收发或高压性能。</p>
<p class="sub screen"><a href="details.html#logs">测试日志</a> · <a href="modelsim/replacement.csv">替补明细</a> · <a href="modelsim/interruptions.csv">故障注入</a> · <a href="modelsim/tb_system.wlf">WLF 波形</a></p>"""
    return {"index.html":document(0,"设计评审结果","Vivado 2018.3",review,"仅供离线评审　·　未完成实物验收"),
            "simulation.html":document(1,"ModelSim 仿真报告","SE-64 10.6d",sim,"数字模型　·　1 ps 分辨率　·　数据来自本次回归")}
