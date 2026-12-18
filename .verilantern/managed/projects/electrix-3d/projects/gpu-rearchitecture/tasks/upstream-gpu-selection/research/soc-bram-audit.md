# 当前 SoC 解耦边界与 XC7A200T BRAM / 带宽审计（Issue #6 / Task 01）

- **审计对象**：干净检出 `origin/main` @ `b14fed9c46fa411a16c1b7d689973288e4b24e86`
- **原则**：严格区分 **Simulation 配置** vs **实际 FPGA 综合/板级约束**，严格区分 **仓库实测事实** vs **分析估算**；不沿用旧论文中未经本检出报告验证的“85/365 BRAM”。

---

## 1. 板级器件、约束与内存子系统（仓库可核验事实）

| 审计项 | 仓库实测事实 | 证据路径 | 备注（仿真 vs FPGA） |
| --- | --- | --- | --- |
| **精确 FPGA 器件** | **`xc7a200tfbg676-1`**（Artix-7 200T，FBG676 封装，-1 速度等级；365×BRAM36、740×DSP48E1、134,600 LUTs） | `fpga/create_project.tcl:1-18` | 注意与口头描述的 484 封装不同，以工程 Tcl 与 XDC 约束为准 |
| **系统时钟与复位** | 板载输入 `clk` 约束 `20.000 ns`（**50 MHz**）；FPGA 模式由 `clk_pll` 生成 `cpu_clk`/`sys_clk` | `fpga/constraints/soc.xdc:4`, `rtl/soc_top_sketch.sv:89-129` | `SIMULATION=1` 时旁路 `clk_pll`，改用 `#15` 仿真时钟 |
| **物理视频输出口** | **8-bit 并行 RGB332**：`video_red[2:0]`、`video_green[2:0]`、`video_blue[1:0]` + `video_hsync`、`video_vsync`、`video_de`、`video_clk`（LVCMOS33） | `fpga/constraints/soc.xdc:13-25`, `rtl/soc_top_sketch.sv:49-55` | 物理硬件显示口为 8-bit RGB332（而非原生 16/24-bit TMDS）；GPU 内部仍可用 RGB565 计算并在输出/写入时抖动量化至 RGB332 |
| **外部存储（BaseRAM / ExtRAM）** | 两组 32-bit 异步 SRAM：`base_ram_data[31:0]` / `base_ram_addr[19:0]`（20 位字地址）、`ext_ram_data[31:0]` / `ext_ram_addr[19:0]`（20 位字地址）+ `be_n/ce_n/oe_n/we_n`；经 `axi2sram_sp_external.v` 挂接 AXI | `fpga/constraints/soc.xdc:106-280`, `rtl/soc_top_sketch.sv:63-76`, `rtl/ip/Bus_interconnects/axi2sram_sp_external.v` | 20 位字地址 × 4B = 单片地址空间上限 4 MiB（双片 8 MiB），实际板载芯片容量仍须以板卡 BOM/手册复核；仿真 TB 用 `sram_sp #(.AW(20))` 建模 |
| **DDR 存在性** | **当前板卡约束无 DDR 引脚**（`rtl/ip/ddr/` 及仿真 stub 存在，但 `create_project.tcl` 未接入且 `soc.xdc` 无 DDR 约束） | `fpga/create_project.tcl`, `fpga/constraints/soc.xdc` | 不能假定现板有可用 DDR；DDR 迁移属于后续独立平台阶段 |
| **CPU 与工具链** | OpenLA500（LoongArch32R）+ AXI4 主接口，片上 ICache/DCache 使用 `data_bank_sram`（256×32b）与 `tagv_sram`（256×21b，`ram_style="block"`）；C 固件通过 WSL `make` 生成 `sdk/axi_ram.mif` | `rtl/ip/open-la500/{icache.v,dcache.v}`, `rtl/ip/ram_wrap/cache_sram.v`, `AGENTS.md` | 仅可确认 RTL 推断风格，实际综合后 BRAM 数量须以 Vivado 报告为准 |
| **现有 GPU 接入与可复用板级设施** | 旧 `SketchBook` / `GRU` / `Scene Controller` 通过 `AxiCrossbar_2x8.v` MMIO 从口及 ExtRAM 模型读取路径接入 `soc_top_sketch.sv` | `rtl/soc_top_sketch.sv`, `rtl/ip/Bus_interconnects/AxiCrossbar_2x8.v` | **可复用**：`soc_top_sketch` CPU/AXI 骨架、UART、PLL、异步 SRAM 控制器、并行 RGB332 视频管脚与时序；**整体替换**：`SketchBook`、`GRU`、`Scene Controller`、`SK3D` |

---

## 2. 当前 SoC 分层 BRAM 实测状态

在 `origin/main`（`b14fed9`）中检索全部 `.rpt`、`.xpr`、`.dcp` 及 utilization 日志，**未发现可复核的 Vivado 分层利用率报告**。

- CPU ICache/DCache、Boot ROM / 片上 AXI RAM、现有 SketchBook/GRU 帧缓冲与 FIFO、视频扫描缓冲的**分层实测 BRAM36/BRAM18/LUT/FF/DSP 均为 `unknown`**。
- 历史文稿（`doc/面向龙芯FPGA云平台的帧级3D场景卸载架构.md`）摘要中记录的 `31.75% LUT / 14.79% FF / 23.29% BRAM / 5.41% DSP`（约 85/365 BRAM）缺少对应 `.rpt` 与层级明细，仅记为历史文稿陈述，**不作为新架构的实测依据**。
- 后续在 Task 04（龙芯 SoC 集成）中必须运行 Vivado `report_utilization -hierarchical` 获取真实分层基线。

---

## 3. XC7A200T（365 BRAM36）帧缓冲与总资源预算（分析估算）

### 3.1 逻辑下限 vs 物理 BRAM36 映射估算

Artix-7 单块 `RAMB36E1` 容量为 36 Kib（36,864 bit），常用无奇偶校验深宽配置包括 `4096×9`、`2048×18`、`1024×36`。因地址深度非 2 的幂及端口宽度对齐，**实际物理块数显著高于逻辑位宽下限**：

| 分辨率 | 像素数 | 双页 RGB332 (8bpp) 逻辑下限 / 物理估算 (`4096×9`) | 双页 RGB565 (16bpp) 逻辑下限 / 物理估算 (`2048×18`) | 单页 Z16 (16bpp) 逻辑下限 / 物理估算 (`2048×18`) | 单页 Z24 (24bpp) 逻辑下限 / 物理估算 (`16+8` 双 bank / `1024×36` 单 bank) |
| --- | ---: | ---: | ---: | ---: | ---: |
| **320×240** | 76,800 | 34 / **38** | 67 / **76** | 34 / **38** | 51 / **57** (单 bank **75**) |
| **400×300** | 120,000 | 53 / **60** | 105 / **118** | 53 / **59** | 79 / **89** (单 bank **118**) |
| **640×480** | 307,200 | 134 / **150** | 267 / **300** | 134 / **150** | 200 / **225** (单 bank **300**) |

> 估算说明：逻辑下限 = $\lceil \text{像素数} \times \text{bpp} \times \text{页数} / 36864 \rceil$；物理映射下，RGB332 按 `4096×9` 切片（320×240 单页 $\lceil 76800/4096 \rceil = 19$ 块，双页 38 块），RGB565/Z16 按 `2048×18` 切片（320×240 单页 $\lceil 76800/2048 \rceil = 38$ 块，双页 76 块）；Z24 若按 `16+8` 拆分为 `2048×18 + 4096×9` 双 bank，320×240 为 $38+19=57$ 块，若直接用 `1024×36` 单 bank（每字浪费 12 bit）则需 $\lceil 76800/1024 \rceil = 75$ 块。若再按行宽 2 的幂对齐（如 320→512），碎片会进一步扩大。

### 3.2 整片 XC7A200T（365 BRAM36）综合预算与保守配置推荐

除帧缓冲外，整片还必须预留：
- **GPU 核心逻辑 BRAM（部分已实测）**：`pico-gs` `rasterizer` Hi-Z 元数据实测 **8 BRAM36**（Vivado 2020.2 OOC 实测）；`zbuf_tile_cache` + `color_tile_cache` + 纹理 L1/调色板 + 命令/像素 CDC FIFO 预计 **20–35 BRAM36**（估算，待 Task 02 全管线综合实测）。
- **纹理 / 顶点 / 索引片上缓存（估算）**：轻量复古 3D 场景按 **16–32 BRAM36**（64–128 KB）预留。
- **CPU / SoC（实测 `unknown`，保守估算）**：OpenLA500 ICache/DCache + Boot ROM / 片上 AXI RAM 保守预留 **30–60 BRAM36**（须由 Task 04 Vivado 分层报告实测替代）。
- **布局布线与迭代安全余量**：至少预留 **15–20%（55–73 BRAM36）**。

| 候选配置 | 帧缓冲物理估算 (Color + Z) | 加 GPU 核/纹理/FIFO 估算 (~55 块) | 加 SoC 保守估算 (~50 块) | 总计估算 / 365 | 可行性结论 |
| --- | ---: | ---: | ---: | ---: | --- |
| **配置 A（首推保守片上基线）：320×240 双页 RGB332 + 单页 Z16** | 38 + 38 = **76** | ~131 | ~181 | **~49.6%** | **高可行性**，余量充裕，无需争抢外部 SRAM，且直接匹配板级 RGB332 视频口 |
| **配置 B（进阶片上候选）：400×300 双页 RGB332 + 单页 Z16** | 60 + 59 = **119** | ~174 | ~224 | **~61.4%** | **可行（中等余量）**，需等 Task 04 实测 SoC BRAM 后确认纹理缓存上限 |
| **配置 C（片上 RGB565）：320×240 双页 RGB565 + 单页 Z16** | 76 + 38 = **114** | ~169 | ~219 | **~60.0%** | **可行**，适合需高精度帧缓冲混合的场景（扫描端抖动输出 RGB332） |
| **配置 D：640×480 双页 RGB332 + Z16** | 150 + 150 = **300** | ~355 | ~405 | **>110%** | **片上不可行**，必须使用外部 SRAM/DDR 后端 |
| **配置 E：640×480 双页 RGB565 + Z16/Z24** | 300 + 150/225 = **450/525** | ~505/580 | ~555/630 | **>152%** | **片上不可行**，须待未来 DDR 平台迁移阶段实现 |

---

## 4. 外部异步 SRAM 显存带宽与仲裁瓶颈分析（分析估算）

- **纯显示扫描保底带宽（仅 active 区，不含 blanking 突发峰值）**：
  - `320×240 @ 60Hz` RGB332：`4.61 MB/s`；RGB565：`9.22 MB/s`
  - `400×300 @ 60Hz` RGB332：`7.20 MB/s`（或按 60Hz 有效像素估算）；`640×480 @ 60Hz` RGB332：`18.43 MB/s`，RGB565：`36.86 MB/s`
- **32-bit 异步 SRAM 理论吞吐上限**：在 50 MHz 系统时钟下，单次随机读写若需 $N$ 周期，则理论峰值仅 $200 / N\text{ MB/s}$（$N=4$ 时仅 **50 MB/s**，未计读写换向 turnaround、AXI 仲裁与地址建立开销）。
- **核心瓶颈**：3D 光栅化在 Z-Buffer 路径上存在高频 **读-改-写（读 Z → 比较 → 写 Z + 写 Color）**，叠加纹理读取、显示扫描与 CPU 取指/数据访问后，若把帧缓冲直接放单路异步 SRAM，最坏仲裁延迟极易导致显示扫描 FIFO 下溢（画面撕裂/花屏）与渲染吞吐骤降。
- **架构对策**：
  1. **近期（龙芯板卡）**：优先采用 **片上 BRAM 帧缓冲（320×240 双页 RGB332 + Z16）** 消除扫描与 Z-RMW 带宽瓶颈；保留 `ExtRAM` 存放大型纹理/网格数据或作为可选二级显存后端。
  2. **接口层**：在 GPU 内部保留 `pico-gs` 的 `zbuf_tile_cache` / `color_tile_cache`（4×4 tile 写回合并），并在 VRAM backend 抽象层强制 **Scanout 最高优先级 + 行缓存 FIFO**，为未来迁移 DDR（AXI4 Burst）铺平道路。
