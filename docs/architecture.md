# Y044 代码与复用

[编译清单](../rtl/sources.csv) 定义 3 个工程和 ModelSim 的文件顺序。每个 `.sv` 只定义一个同名模块或包，手写 RTL 使用具名端口。

## 四层分工

| 目录 | 职责 | 可以依赖 |
|---|---|---|
| [rtl/lib](../rtl/lib) | 复位、跨域、计时、帧检查、单通道分合闸、ADC、频率输出 | 库内模块 |
| [rtl/link](../rtl/link) | LAN2 和采样光口的收发、CRC 与帧解码 | lib、同层协议 |
| [rtl/control](../rtl/control) | 配压、脉冲、调节、联锁、寄存器和故障记录 | lib、同层控制 |
| [rtl/board](../rtl/board) | A3、A4、A5 的时钟、复位、端子映射和顶层连接 | 上述各层、生成的 PS 接口 |

控制层与链路层独立。A4 在 [y044_pl](../rtl/board/a4/y044_pl.sv) 汇合数据。[y044_control](../rtl/control/y044_control.sv) 只处理归一化信号。更换接口时保持数据位序与时序约定，重新核对约束和联锁。

```text
A5 光口  →  LAN2 接收  →  loss[167:0] / link_fresh / link_ok  ┐
A3 ADC   →  光口解码   →  raw_v, raw_i / adc_fresh / adc_ok  ├→  A4 控制  →  触发、回令
PS7      →  BRAM 接口  →  配方、命令、心跳                    ┘       ↑
独立故障 →  捕获与锁存 ────────────────────────────────────────────┘
```

## 代码定位

| 工作内容 | 主要模块 | ModelSim 分组 |
|---|---|---|
| 通用模块、异步硬故障捕获 | [通用库接口表](reuse.md) | common |
| A3 与 A5 传输 | [optical](../rtl/link/optical)、[lan2](../rtl/link/lan2)、[帧校验](../rtl/link/link_crc_pkg.sv) | link |
| 任务模式、定时和上升沿 | [pulse_engine、linear_ramp](../rtl/control/sequence) | sequence |
| 模块顺序、替补、隔离 | [psm_pkg、psm_allocator、psm_monitor](../rtl/control/psm) | psm |
| 运行许可与两柜分合闸 | [y044_interlock、cabinet](../rtl/control/interlock) | interlock、system |
| 电压电流、采样保护和校正 | [vi_monitor](../rtl/control/regulation/vi_monitor.sv) | regulation |
| 命令、参数和总线 | [配置包](../rtl/control/y044_pkg.sv)、[control_regs](../rtl/control/registers/control_regs.sv) | registers、system |
| 故障快照、环形记录 | [fault_snapshot、trace_recorder](../rtl/control/diagnostics) | diagnostics、system |

## 快速复用

1. 直接复用库时解压 [Y044_common.zip](../dist/Y044_common.zip)。在解压目录执行 `.\run_modelsim.cmd`，独立验证 10 个模块。工程集成用 `library.f`。时钟和跨域约束跟随新设计。
2. 改动 Y044 时只在 [sources.csv](../rtl/sources.csv) 维护文件路径。A4/A5/A3 各列填 `rtl` 进入综合，`sim` 仅进入仿真，`-` 排除。按依赖先后排列。测试台用 `quick`、`long`、`axi` 或 `ps` 标注。布线后网表测试沿用 tb_system。
3. 执行 `python scripts/hdl.py` 核对文件覆盖、命名、分层和顺序。建好工程后加 `--projects` 核对 6 个 Vivado 文件集。新增或移动文件需从清单重新创建工程，现有 XPR 不会自动读入清单。
4. 在工程根目录运行 `.\sim\run_modelsim.cmd psm` 可单测某一组。分组名称见上表。修改时钟、接口或 RTL 后，按照 [构建说明](verification.md) 重新生成综合结果和网表，再跑完整回归。

`sim/tb` 存放按功能分组的普通测试台。依赖 Xilinx IP 和处理器仿真模型的用例在 `sim/ip`。厂商生成文件不放入 rtl。单元检查和系统联测的覆盖关系见 [完整测试清单](verification.md)。
