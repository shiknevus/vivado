# Vivado 工程

根目录使用 `tb` 分支，管理公共配置和文档。Y006 和 Y044 各自使用同名分支和独立工作树。两个工程都使用 Vivado 2018.3。

| 工作树和分支 | 打开或重建 |
| --- | --- |
| `Y006` | 首次检出后运行 `Y006\tool\mklinks.bat`，再打开 `Y006\syn\Y006\Y006.xpr`。自定义 IP 依赖见 `Y006/README.md`。 |
| `Y044` | A4、A5、A3 共用 `Y044/rtl/sources.csv`。已有工程直接打开 `Y044/Y044.xpr`。首次检出后在 Vivado Tcl Console 中从仓库根目录运行 `source Y044/scripts/create.tcl`，重建三个工程。 |

根目录的 `doc/` 存放项目文档，`lib/` 存放本机 ModelSim 预编译库。预编译库、ZIP 归档和本地生成文件不纳入 Git。`Y044/rtl/lib/` 是可综合的 RTL 源码，随 Y044 提交。

## 日常提交

在 VS Code 源代码管理中选择对应工程，或在根目录用以下命令查看各自的改动。根目录的 `git status` 只显示公共文件的改动。

```powershell
git worktree list
git -C Y006 status
git -C Y044 status
```

两个工作树都依赖根目录的 `.git`。请保留这三个目录的相对位置。要查看拆分前的版本，请另建工作树，避免旧版工程文件与当前目录重叠。

## 在新电脑上检出

当远端已有拆分后的三个分支时，在新目录执行以下命令。已有工作树无需重复创建。

```powershell
git clone --branch tb https://github.com/shiknevus/vivado.git .vivadoprj
Set-Location -LiteralPath .vivadoprj
git worktree add --track -b Y006 ./Y006 origin/Y006
git worktree add --track -b Y044 ./Y044 origin/Y044
```
