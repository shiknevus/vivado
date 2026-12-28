# Vivado 工程

本仓库统一管理 Y006、Y044 和项目文档，使用 Vivado 2018.3。

| 工程 | 打开或重建 |
| --- | --- |
| [Y006](Y006/README.md) | 首次检出后运行 `Y006\tool\mklinks.bat`，再打开 `Y006\syn\Y006\Y006.xpr`。自定义 IP 依赖见工程说明。 |
| [Y044](Y044/README.md) | 保留原有的源码和脚本管理方式。新检出时可在 Vivado Tcl Console 中运行 `source Y044/scripts/create.tcl`，从仓库根目录重建 A4、A5、A3 工程。 |

[doc](doc/) 存放项目文档。根目录的 `lib/` 是本机 ModelSim 预编译库，不纳入 Git。`Y044/rtl/lib/` 是可综合的 RTL 源码，随工程提交。ZIP 归档和本地生成文件不随仓库分发。
