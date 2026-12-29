# 通用 SystemVerilog 模块库

10 个可综合模块，每个文件一个同名模块。无 Y044 包、板卡引脚、PS7 或厂商 IP 依赖。已在 Vivado 2018.3 和 ModelSim SE-64 10.6d 验证。

## 导入与测试

- 在完整工程中运行 `.\sim\run_modelsim.cmd common`。运行 `python scripts/hdl.py --package` 可更新 `dist/Y044_common.zip`。
- 解压独立包后，在 `Y044_common` 内运行 `.\run_modelsim.cmd`。可设置环境变量 `MODELSIM_BIN` 为 ModelSim 的可执行文件目录。仅编译设计用 `vlog -sv -f library.f`，测试台在 `tests.f`。
- Vivado 可直接添加 `rtl/lib` 下所需的 `.sv`。使用 `trip_capture` 或 `frame_mailbox` 时一并加入 `levels_sync.sv`。时钟和跨域约束按目标工程重新建立。

## 模块和时序约定

| 路径 | 作用 | 接口要点 |
|---|---|---|
| cdc/reset_sync | 复位同步 | 低有效异步拉低，目标时钟 3 拍释放。各域独立实例 |
| cdc/levels_sync | 独立电平同步 | W 位独立通道，INIT 为复位值。多位数据字使用邮箱 |
| cdc/trip_capture | 短脉冲锁存 | 异步置位、展宽、同步，活动故障优先于 clear |
| cdc/frame_mailbox | 跨域传输 | 源域 push 与 ready 同拍接收，目标域 valid 一拍，W 位快照 |
| timing/tick_gen | 周期使能 | PERIOD ≥ 1，tick 作为同步使能 |
| timing/qualify_level | 稳定判定 | 连续 TICKS 个 tick 电平为真时有效，失效在下一个 clk 清零 |
| link/frame_guard | 帧有效性 | SEQ_W 位自然回绕。连续 GOOD_FRAMES 帧后上线，TIMEOUT_CYCLES 拍无帧下线 |
| io/ads7945_pair | ADC 串口 | 200 MHz 时钟，每 200 拍输出一对 14 位样本，首个转换结果丢弃 |
| io/breaker | 分合闸单通道 | tick_us 为微秒使能。fb 从高到低为设备正常、接地、工作位、已合、远程 |
| io/threshold_tx | 频率输出 | 平均频率为 clk × setting / (DIVISOR × FS)。DIVISOR ≥ 2，禁用、零值或越界时熄灭 |

帧检查的 data 保留最近一帧通过检查的数据，必须以 fresh 或 online 判断有效性。邮箱发送端应在 ready 低时保留待发数据，双域复位期间丢弃在途数据并由上层重新同步。为 held 到 data 的各位建立最大延迟约束，核对每一位及握手同步器。独立包不带板级 XDC。

`tb_common` 检查异步传输、帧错误与恢复、计时和 I/O。`tb_protection` 检查 6 路共 120 种注入相位。仿真不验证器件最小脉宽和实际光电接口。
