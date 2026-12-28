# Y006

Vivado 2018.3 工程，器件为 `xc7z035ffg900-2`。设计顶层为 `zb_26_y006`，仿真顶层为 `project_tb`。

## 打开工程

1. 首次检出后进入 `Y006/` 目录，在 Windows 上运行 `tool\mklinks.bat`，在 `syn/src/` 下创建指向源码目录的本地联接。该脚本不会覆盖已有目录。移动工程目录时需检查联接是否仍指向当前仓库。
2. 用 Vivado 2018.3 打开 `syn/Y006/Y006.xpr`。
3. ModelSim 预编译库默认放在仓库根目录的 `lib/`（相对 Y006 为 `../lib/`）。使用其他路径时，在 Vivado 的仿真设置中修改编译库位置。

## 自定义 IP

原工程缺少 `ads7946`、`pwm_ctrl`、`sync_mode`、`Zlink_128` 的 1.0 版 IP 包。仓库保留了现有 HDL、子核配置及块设计。重新生成 IP 前，需要将对应的完整 IP 包（含 `component.xml`）放到 `ip_repo/`，刷新 IP Catalog 并执行 `report_ip_status`。若已有外部 IP 库，也可以在 Vivado 的 IP 设置中指定其路径。

## 版本管理

- `rtl/` 保存设计源码和 `system_wrapper.v`，`xdc/` 保存约束。
- `sim/` 保存测试平台和 COE 初始化文件，`ip/` 保存 IP 配置、块设计及现有自定义 IP 源码。
- `syn/Y006/` 保存工程文件。`lib/`、SDK 工作区、Vivado 缓存、运行结果和日志不纳入 Git。
