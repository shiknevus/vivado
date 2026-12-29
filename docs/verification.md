# 构建与验证附录

[评审结果](../reports/index.html) · [仿真报告](../reports/simulation.html) · [波形与逐项数据](../reports/details.html) · [代码分层](architecture.md)

## 1. 直接复测

工具为本机 Vivado / Xilinx SDK 2018.3、ModelSim SE-64 10.6d、Python 3.11 和 Vivado 自带 MinGW。所有硬件回归均使用 ModelSim。C 测试覆盖网络协议解析和寄存器调用顺序。Python 工具用于读取仿真数据、核对图纸和生成报告。

在工程根目录运行需要的命令。脚本对本次 PowerShell 进程使用 RemoteSigned，不更改系统执行策略。常规回归和完整回归选一个即可。完整回归追加执行三个 Vivado 导出的 .do、离线 C 测试、WLF 波形核验和快照解析，并刷新 HTML 报告。纸版可在 HTML 页面打印，或单独执行 scripts/print_reports.ps1。脚本会覆盖同名的验证输出，需保留的实测副本请存放在报告目录以外。

```powershell
Set-Location D:\.vivadoprj\Y044
.\sim\run_modelsim.cmd
.\sim\run_modelsim.cmd all
```

单项复查、现场数据解码和报告刷新分别使用以下入口。覆盖同名波形和日志前应保存需保留的旧记录。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\run.ps1 -Only tb_system -Wave tb_system
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\run.ps1 -Long
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\ip\run.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\ip\run_mapped.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\ip\run_ps.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sim\run_vivado_do.ps1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\sw\tests\run.ps1
python .\scripts\check_wave.py
python .\sw\decode_capture.py .\reports\modelsim\fault_dump.hex --out .\reports\example --check-example
python .\sw\tests\test_decode.py
python .\scripts\verify.py
python .\scripts\report.py
```

- 常规回归 16 组，完整回归 20 组。分组复测如 `.\sim\run_modelsim.cmd link`，其余分组见 [代码定位](architecture.md)。
- `sim/run.ps1` 按 [统一文件清单](../rtl/sources.csv) 先编译包，再编译 RTL 和测试台。使用 `vsim -batch -t 1ps`。本机交互式 `-c` 入口出现过 RPC 问题，推荐直接使用批处理。没有改 ModelSim 安装、全局 INI 或系统网络设置。
- Vivado 工程启用寄存器、网络和端口可见性 `+acc=rnp`，保留 1 ps 分辨率。旧版工具执行嵌套 `vsim` 和无限制 `+acc` 的组合时，时间函数可能返回错误的量纲。三个工程导出的真实 .do 均在 ModelSim 中单独验证。重复编译可提示 vlib-34 已有库和 vlog-159 忽略冗余 -64。行为仿真日志以明确的 PASS 行和退出错误计数共同判定。
- `all` 的后三项依赖综合产生的 IP 功能网表、`build/netlists` 的 PL 功能网表、MinGW 64 位编译器、Python 和预编译的 Xilinx 库 `D:\.vivadoprj\lib`。常规回归独立于这些 IP。在改动 RTL 后须重新综合、布线和导出网表，单独运行已有网表测试无法验证新的 RTL。
- `sim/view_system.cmd` 只打开既有 WLF，如缺失则重跑 tb_system。关注约 102～108 µs 的前两次 500 V 替补，约 229～233 µs 的容量用尽及停机。数字波形分辨率为 1 ps。check_wave.py 核对波形查看脚本指定的 35 个信号、120 个 1 kV 台阶及相邻台阶的 410～420 ns 间距。
- 可选的 `python scripts/check_eplan.py` 依赖 PyMuPDF，读取原始 39 页 PDF，比对两端通道并刷新 docs/psm_map.csv 和 reports/eplan_check.txt。默认路径见脚本，也可用唯一位置参数指定文件。脚本不修改原图。
- 可选的 `python scripts/check_wiring.py` 读取 R7 的 DOCX，验证 34 条接线两端，刷新 docs/cabinet_wiring.csv。脚本记录原文档 SHA-256。重建时用随源码交付的两份核对表，无需访问原始文档。

## 2. 已覆盖用例

| ModelSim 日志 | 重点检查 |
|---|---|
| [tb_common](../reports/modelsim/tb_common.log) | 通用库复位、计时、稳定判定、128 次跨时钟传输、27 项帧检查、分合闸、频率与采样 |
| [tb_allocator](../reports/modelsim/tb_allocator.log) | 10017 组逐拍独立算术核对，601 个电压 × 10 相位，168 路逐一屏蔽和随机组合 |
| [tb_ramp](../reports/modelsim/tb_ramp.log) | 96 个 T1 档、600 个非零设定，共 696 条边沿 |
| [tb_monitor](../reports/modelsim/tb_monitor.log) | 启动暗态、投用后掉光、备用失光排除、跨脉冲隔离、最后一对半压模块 |
| [tb_modes](../reports/modelsim/tb_modes.log) | 100 Hz 有限串、非整毫秒周期连续串、串间隙联锁、武装超时和外触发粘连 |
| [tb_duration](../reports/modelsim/tb_duration.log) | 100 MHz 实跑 10 亿个输出时钟，验证 1 s 延时与 10 s 脉宽。休止以每个空闲时钟一个逻辑微秒加速，完整执行 300000000 次计数 |
| [tb_config](../reports/modelsim/tb_config.log) | 41 次基本提交与拒绝检查，另有 30,004 项周期校验。覆盖 0～10,000 ms 脉宽在最小周期前一微秒、下限和后一微秒，以及非法写入后读回 |
| [tb_breakers](../reports/modelsim/tb_breakers.log) | 129 项检查，两柜 32 种触点组合、操作互斥与抢占、超时、反馈粘连和供电掉落 |
| [tb_protection](../reports/modelsim/tb_protection.log) | 6 路各 20 个相位，1.5 ns RTL 注入。验证展宽与锁存优先级，不能据此推出物理最小光脉宽 |
| [tb_feedback](../reports/modelsim/tb_feedback.log) | 调节方向和限幅、正满码及相邻码、首样本峰值、过压削顶、10 档欠压、41 档后备延时、阈值和监控 F/V 计数 |
| [tb_plant](../reports/modelsim/tb_plant.log) | 测量每 µs 向目标移动一半的假设模型。100 kV、±1.2% 静态误差和限幅不足，共 4000 点。仅用于回路逻辑 |
| [tb_trace](../reports/modelsim/tb_trace.log) | 连续 1301 点，双回绕后逐字核对 512 点、冻结和重新启动 |
| [tb_link](../reports/modelsim/tb_link.log) | 两侧异步时钟、全部 168 路逐位、固定首帧校验值、传输边沿、CRC、停钟和序号回绕 |
| [tb_optical](../reports/modelsim/tb_optical.log) | A3 ADC 模型、首帧独立校验、采集窗、通道顺序、光纤相位漂移、误码和拔纤 |
| [tb_control](../reports/modelsim/tb_control.log) | 180 项寄存器到输出检查。单次回令、外部门宽、200 V 替补、无法配压、6 路硬故障、联锁及冻结读回 |
| [tb_system](../reports/modelsim/tb_system.log) | A3 真实 RTL 接 U42 模型、A5 真实 RTL、A4 PL，独立时钟。43 次连续替补，第 44 次全关。备用端始终无光 |
| [tb_disconnect](../reports/modelsim/tb_disconnect.log) | 与 tb_system 共用测试台，连续模拟 9 次独立运行，破坏物理层模型、改变 ADC 输入、撤销联锁与切换控制权，检查停机、故障快照及恢复后禁止自启。见 [数据](../reports/modelsim/interruptions.csv) |
| [tb_axi](../reports/modelsim/tb_axi.log) | GP0 主机测试驱动、Vivado 生成的 AXI 协议转换和 AXI BRAM 两个 IP 功能网表、控制 RTL。26 写、36 读，含反压、分离的地址与数据以及字节使能 |
| [tb_mapped](../reports/modelsim/tb_mapped.log) | 三个布线后的 PL 功能网表，检查生产参数、上电闭锁、ADC 配对、LAN2、硬故障、关断。仿真只覆盖上电阶段，没有等待 300 s，也没有回标 SDF |
| [tb_ps](../reports/modelsim/tb_ps.log) | A4 完整顶层、BD、Xilinx PS7 VIP、复位 IP、A3/A5，实际 100 / 200 MHz 仿真时钟。合计 54 写、140 读，含 DPI-C 调用固件解析器产生的 131 笔访问 |

完整主控测试为节省仿真时长会缩短休止、设备动作、反馈判定和稳定等待。tb_control 的休止/延时为 120/80 µs，tb_system 为 20/75 µs。工程默认值不会采用测试台的参数。长脉冲时标由 tb_duration 单独验证，三端网表使用工程默认值。WLF 独立统计采用实际输出变更时刻。测试台在下一检查沿判定，2.915 µs 和 2.920 µs 的差别为半个控制时钟。

### 运行中故障注入

[tb_disconnect](../sim/tb/system/tb_disconnect.sv) 以故障模式复用 [tb_system](../sim/tb/system/tb_system.sv)。每例均从 120 kV 稳定指令开始，在约 90 µs 时注入变化。测试台对每次停机核对撤销、灯光、PLC 使能、故障字、快照、链路计数和恢复后拒绝再次武装。前 8 例按工程默认的复位脉宽和延时恢复后，才进入下一例。进入下一例须重新下令。串行采样由 A3 的 ADC 行为模型输入。没有强制内部许可、状态机或链路有效位。

| CSV case_id | 注入条件 | 故障位 | 本次测至全关 µs |
|---|---|---|---|
| 0 / 1 | 停 A5 转发时钟 / A3 模拟拔纤 | 11 / 12 | 4.562 / 0.395 |
| 2 / 3 | 翻转 A5 帧中一位 / 反转 A3 的一对曼彻斯特码片 | 11 / 12 | 0.941 / 0.756 |
| 4 / 5 / 6 | 采样过压 / 10 点持续过流后备 / 检测期后欠压 | 15 / 16 / 17 | 2.455 / 12.455 / 2.455 |
| 7 / 8 | 安全链许可撤销 / 控制权切换 | 7 / 13 | 0.025 / 0.025 |

本表在固定相位检查数字动作。CSV 的 test_limit_ns 是本测试的判错限值。拔纤恰好使当前帧校验失败，其他相位可能走超时路径。采样持续过流的后备延迟包括等待下次转换、传输和样本计数，独立的硬打火保护不经过此计数器。实际传感器、光电转换、线缆与功率级时间未计入。

### PS7 与固件解析器联测

[tb_ps](../sim/ip/tb_ps.sv) 先确认 PS 软件复位、启动闭锁、配方、设备标识、A5 失光位和 A3 链路。再通过 [DPI-C 测试接口](../sim/ip/net_dpi.c) 将 33 个在内存中分段的 Modbus/TCP 报文送入 SDK 应用使用的同一份 [y044_net.c](../sw/firmware/y044_net.c)。读写回调经 PS7 VIP、GP0、AXI 协议转换、AXI BRAM 到达 A4，读值和命令接收状态均由 RTL 返回。测试覆盖站点切换限制、令牌回绕、非法参数拒绝、重提、整份配方、上电休止、非选中站关断及只读区保护。活动配方在 PS 复位后清零，时钟和链路重新建立。全程不打开套接字，不驱动实物。此测试不运行 ARM 指令、lwIP、DDR 或网卡。

PS7 联测保留厂商模型告警。[逐项检查](../reports/modelsim/ps_check.txt) 只接受已核对的来源与类别。新建库的一次运行有 363 条，其中生成封装的端口数量与省略端口 301 条，VIP 内部宽度 41 条、位选和范围 21 条。增量优化可能减少显示次数。没有屏蔽告警，也不允许自有 RTL 或测试台的同类告警。全部 194 个 GP0 事务均逐条检查应答 OKAY。另用独立的 tb_axi 检查通道反压、ID 及字节使能。

## 3. 时序与剩余告警

[评审结果](../reports/index.html) 给出各工程最新的完整试算。[详细数据](../reports/details.html#timing) 同时列出独立 PL 与临时选脚的布局布线结果。[checks.txt](../reports/checks.txt) 保留综合阶段估计值。WNS 为最差建立余量，WHS 为最差保持余量。预布线估计值可能为负，已约束路径最终以布线后结果为准。

1. 独立 PL 试验排除 PS、焊盘和板级传输。OOC 报告中的 Route 35-198 表示未指定分区接口落点，不能用于端口时延签核。A3 该试验只对 200 MHz 内部时钟约束。A4 的控制、采样和 LAN2 三个时钟独立分析。
2. 完整试算用实际综合工程在内存中运行 opt/place/route，缺少的 I/O 位置让工具临时选择。流程只保存报告。A4 含 PS 和 AXI。已约束寄存器内部无漏时钟或漏最大延迟。A4 仍有 187 个输出未给外部延迟，A5 有一个输入，A3 有一个输入和两个输出未给外部延迟。异步输入和转发时钟另看 check_timing 条目。不能据此声明实板时序收敛。
3. 端口表中未指定 I/O 的显示值可能是 Vivado 默认 LVCMOS18。禁止据此推断板卡电压。优化会去掉 3 个 A4、16 个 A5 备用输入，所以最终 DRC 的口径为 [A4 235](../reports/estimate/A4/unresolved_io.rpt)、[A5 174](../reports/estimate/A5/unresolved_io.rpt)、[A3 2](../reports/estimate/A3/unresolved_io.rpt) 个端口缺约束。UCIO-1、NSTD-1 仍有效。
4. A4 完整设计保留 211 条 CDC-15。A5 链路 178 位、采样链路 33 位，源寄存器保持整帧，控制令牌双级同步，目的端锁存后才确认。握手位首级单独切断，数据位约束 9 ns 最大路径。独立 PL 的 [211 个端点](../reports/routed/A4/held_bus.rpt) 已逐位核对，最小余量见 [本次记录](../reports/checks.txt)。仍需要在最终板级实现进行 CDC、复位释放、相位和抖动评审。
5. 独立 PL 中 A4 的 25 条、A5 的 168 条 CDC-26 均已追溯到带 ASYNC_REG 的寄存器 D/PRE 端，核验脚本按原语逐项检查。完整工程中不再出现该分类。没有整体切断时钟域之间的时序。
6. 备用输出驱动常数、未用接收口和 A3 PDEN 恒低是设计选择。Vivado 综合会提示部分 hold 例外仅在实现时使用，时序报告需以打开综合设计和实现后结果为准。AXI BRAM IP 生成时有禁用参数被忽略提示，已做生成网表访问测试。
7. SDK 的 lwIP202 适配层编译出现指针类型及可能未初始化变量告警。工程应用源编译通过，离线 C 测试通过 19416 项断言。未验证 BSP 在实物 PHY、DMA、DDR 和中断下的行为，也未验证实际网络时延和权限体系。

## 4. 重新创建

交付目录可直接打开 XPR。完整源码包只含自有源码、脚本、文档和图纸核对结果，不含任何商业仿真库、Xilinx 生成网表、设备镜像或原始工程资料。解压到一个新短路径，在解压后的 Y044 目录运行下列命令。脚本遇到已有工程会停止以保留原件。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\rebuild.ps1
```

重建脚本先按来源文件的修改时间生成含 SHA-256 清单的源码包和通用库，随后创建三个 XPR、HDF，执行综合、检查、独立 PL 布线、功能网表导出、完整时序试算、SDK、ModelSim、波形复核及报告整理。可用参数指定 Vivado、Xsct、ModelSim、Libraries、Compiler。ModelSim 库必须与工具版本匹配，包含 unisims_ver、secureip、axi_vip_v1_1_4、processing_system7_vip_v1_0_6 和 xilinx_vip。维护时可分别调用以下文件。

| 脚本 | 用途 |
|---|---|
| [create.tcl](../scripts/create.tcl) | 建工程和 BD，默认写源码根目录。可传全新目标路径，外部工程仍引用当前源码树 |
| [synth.tcl](../scripts/synth.tcl) | 重置并运行 synth_1，更新报告。可传工程根目录及板号，如 A3 |
| [inspect.tcl](../scripts/inspect.tcl) | 重新打开三个 XPR 检查顶层、仿真器、源码顺序和综合状态 |
| [route_logic.tcl](../scripts/route_logic.tcl) / [netlists.tcl](../scripts/netlists.tcl) | 在同一工作目录先生成独立 PL DCP，再导出 ModelSim 用功能网表 |
| [estimate_full.tcl](../scripts/estimate_full.tcl) | 完整试算，含 I/O DRC 和 A3 的 MISO 分项路径 |
| [export_modelsim.tcl](../scripts/export_modelsim.tcl) | 仅生成 Vivado 的 ModelSim .do 和启动文件。执行由 sim/run_vivado_do.ps1 负责 |
| [build_sdk.tcl](../scripts/build_sdk.tcl) | XSCT 中使用新的 SDK 工作区，创建 Cortex-A9 standalone、lwIP202 及应用。参数为 HDF 和空工作区 |
| [hdl.py](../scripts/hdl.py) | 核对 RTL 分层和清单。用 `--projects` 核对工程，`--package` 单独导出通用库 |
| [verify.py](../scripts/verify.py) | 核对项目、20 组日志、波形、网表、同步寄存器、地址、ELF 和未放行条件。实物约束改变后需更新审查基线 |
| [io_review.py](../scripts/io_review.py) | 逐行比对综合端口与图纸接口说明，重建 [PL 核对表](../reports/io_review.csv)。请将实物评审记录另存。verify.py 已调用 |
| [test_decode.py](../sw/tests/test_decode.py) | 检查 168 位模块序号、五种满环指针、空记录、未冻结、非法值和损坏的转储。verify.py 已调用 |
| [compare_builds.py](../scripts/compare_builds.py) | 在交付目录运行，以重建完成的另一份 Y044 根目录为参数。对照 dist 中源码包的 SHA-256 清单、20 组测试、14 个数据文件、时序、ARM 入口与加载段以及两个 ZIP 的内容，在 reports/rebuild.txt 写入比较结果 |

SDK 输出位于 `build/sdk/y044_net/Debug/y044_net.elf`。未创建启动镜像。报告使用 `reports/`，工作缓存使用 `build/`。验证脚本检查主要生成物与对应源文件的修改时间，也会核对 SDK 中 C 源文件的内容。移动目录或恢复旧缓存造成时间戳失配时，应在新目录从源码重建。

## 5. 后续验收门槛

- 核对实装器件、板卡版本、连接器到球位、Bank 电源、光收发极性、晶振、复位来源、PS DDR 和 PHY。逐项处理未确认端口并重新走完整设计检查。
- 在独立隔离、无高压能量的输入输出模拟工装上，按光口表逐路核对 168 对和 16 对备用，确认急停常态与断线行为、许可丢失、输出上电默认态、光纤脱落、失钟和失电时的独立保护。
- 由项目负责人确认启动失光窗口、5 分钟间隔定义、外部连续时序、打火判据、供电与泄放顺序、操作脉冲和站点权限。提供 RS-485 保护信息点表及上位机协议。
- 在确定的量程和仪器条件下验证零点、绝对增益、通道时间差、ADC 与 F/V 链路、保护响应、掉线后的实际替补及容量不足行为。分别记录触发端和功率端时刻。
- 整机过冲、顶降、纹波、反馈精度、额定电流和保护时间需由有资质的项目团队在批准的试验条件下单独签核。保留仪器记录、硬件版本、源代码版本和试验报告。
