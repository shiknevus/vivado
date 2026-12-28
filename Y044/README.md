# Y044 系统总控

**[评审结果](reports/index.html)　[ModelSim 仿真报告](reports/simulation.html)　[代码架构](docs/architecture.md)　[通用模块](docs/reuse.md)**

| 工程 | 作用 | RTL 顶层 | ModelSim 默认测试 |
|---|---|---|---|
| [Y044.xpr](Y044.xpr) | A4 主控、配压、触发与联锁 | y044_a4 | tb_control |
| [A5/Y044_A5.xpr](A5/Y044_A5.xpr) | A5 反馈柜，168 路光口 | y044_a5 | tb_link |
| [A3/Y044_A3.xpr](A3/Y044_A3.xpr) | A3 采样与光纤发送 | y044_a3 | tb_optical |

先打开 A4。三个工程共用 [文件清单](rtl/sources.csv)，均使用 Vivado 2018.3 和 ModelSim SE-64 10.6d。A4 含 PS7、AXI 和 BRAM，处理器应用见 [sw/firmware](sw/firmware)。

## 仿真

~~~powershell
.\sim\run_modelsim.cmd common    # 通用库独立测试
.\sim\run_modelsim.cmd           # 16 组常规测试
.\sim\run_modelsim.cmd all       # 20 组完整回归及 3 个工程入口
~~~

[打开波形](sim/view_system.cmd) · [逐项数据](reports/details.html) · [重建与复测](docs/verification.md) · [操作和故障复核](docs/operation.md)

## 交付范围

可供离线评审。器件、引脚、板级时钟、DDR、PHY、通信协议和独立安全链尚未确认。未生成 BIT 或启动镜像，未连接设备。临时选脚不可用于接线。

[控制需求](docs/control.md) · [接口与假设](docs/interfaces.md) · [寄存器](docs/registers.md) · [光口表](docs/psm_map.csv) · [开关量接线](docs/cabinet_wiring.csv) · [引脚核对表](reports/io_review.csv)

[完整源码包](dist/Y044_sources.zip) 可在新目录重建。[独立通用库](dist/Y044_common.zip) 包含 10 个模块、编译清单和两个自检测试台。
