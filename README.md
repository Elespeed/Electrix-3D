# Electrix-3D

Electrix-3D 是基于 LoongArch 的 FPGA SoC，集成 3D 图形渲染与显示。当前先完善工程基础和可复现的帧验证，再推进高级 3D 渲染器及 Z-buffer。

| 目录 | 内容 |
| --- | --- |
| `rtl/` | SoC 与图形硬件 RTL |
| `sim/` | 仿真 testbench、监视器和帧输出 |
| `fpga/` | FPGA 工程与 Verilator 批量仿真 |
| `sdk/` | 固件、示例与工具链配置 |
| `tools/` | 帧检查、图形资产与回归工具 |
| `assets/` | 图形资产和测试素材 |
| `experiments/` | 可复现的实验配置与汇总 |
| `doc/` | 工程资料 |
| `.verilantern/` | VeriLantern 受管记录与策略 |

## 快速开始

在 Linux 或 WSL 中准备 Python 3.10+、GNU Make、支持协程的 C++ 编译器和 Verilator 5.048+。完整检出官方 [Elespeed/VeriLantern](https://github.com/Elespeed/VeriLantern) 的 `73c96c7b8bdb413d1440f47ea667b7c86c0ccc41`，在其检出目录执行 `python -m pip install -e .`。直接从该版本激活 `skills/verilantern/SKILL.md`，领域技能由统一入口按需加载。

回到本仓库根目录，在安装了 `vl` 的环境中运行以下命令。现有 Make 入口按本机配置调用 WSL。

```sh
vl run scene_cmd_fifo_smoke --config verilantern.toml
vl run sketch_book_smoke --config verilantern.toml
make -C fpga/verilator TB=scene_cmd_fifo_tb run-batch
python tools/frame_output_check.py --help
```

查看 [帧检查说明](tools/README.md)、[仓库工作约定](AGENTS.md)、[仿真目标配置](verilantern.toml)和[受管项目入口](.verilantern/managed.yaml)。

### 帧与固件路径

SketchBook 的 PPM 和元数据直接写入本次 VeriLantern 运行目录 `.verilantern/runs/sketch_book_smoke/<run_id>/`。Make 批处理的帧目录为 `sim/frame_output/`。

SoC 冒烟测试需要先在 WSL 中构建 Sketch OS。默认运行目录下，testbench 的 `../../sdk/axi_ram.mif` 指向 `.verilantern/runs/sdk/axi_ram.mif`，需在运行前复制生成的映像。

```sh
make -C sdk/software/examples/sk_os
mkdir -p .verilantern/runs/sdk
cp sdk/axi_ram.mif .verilantern/runs/sdk/axi_ram.mif
vl run sketch_soc_smoke --config verilantern.toml
```
