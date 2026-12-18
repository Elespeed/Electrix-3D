# 开源 GPU 候选调研与选型报告（Issue #6 / Task 01）

- **任务**：`electrix-3d / gpu-rearchitecture / upstream-gpu-selection`
- **基线提交**：`origin/main` @ `b14fed9c46fa411a16c1b7d689973288e4b24e86`
- **隔离调研目录**：`<VL_WORKSPACE>/upstream-eval/repos/`（独立工作区，未向主仓库提交任何第三方源码、日志或下载缓存）
- **原则**：所有结论均基于实际检出或 GitHub API 核实的 commit SHA、LICENSE、RTL 源码、构建脚本与实测运行结果；不把 README 宣称当作已验证事实。

---

## 1. 候选仓库固定版本与许可证核查清单

| 候选 | 角色 | 仓库地址 | 核实 HEAD SHA | 根 LICENSE | 子模块 / 第三方 / 素材许可风险 | 语言 / 工具链依赖 |
| --- | --- | --- | --- | --- | --- | --- |
| **pico-gs** | 主候选 | `https://github.com/londey/pico-gs` | `07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f` | **MIT**（Nicholas Londey, 2026） | 见下表 1.1 逐项核查（子模块、Rust Git 依赖、模型/贴图素材均显式标注未核验并严格排除在复用范围外） | SystemVerilog RTL + Verilator + C++20（`harness.cpp` 需 `<format>`，GCC 13+）+ Rust (`rust-version = "1.93"`) + Yosys/nextpnr-ecp5（仅 ECP5 上板） |
| **RasterIX** | 主候选 | `https://github.com/ToNi3141/RasterIX` | `3e2ee5aa5214b829c2a824250c445ce799ac8dc0` | **GPL-3.0-or-later**（硬门槛） | 见下表 1.1；整体强 Copyleft GPLv3，与当前仓库无显式 GPL 声明且含 Loongson BSD-3-Clause 外壳存在许可传染风险，**禁止复制任何代码** | Verilog-2001/SV + CMake + Verilator + C++20/Catch2 + Vivado（含 NexysVideo XC7A200T、CmodA7 AsyncSRAM 参考） |
| **vortex** | 辅助 | `https://github.com/vortexgpgpu/vortex` | `441f4341d83d43814cb6ec7f54bd97fd2c4fc018` | **Apache-2.0**（API 核实） | 完整可编程 SIMT GPGPU（`hw/rtl/{core,cache,fpu,raster,om,tex,Vortex_axi.sv}`） | SystemVerilog + Verilator + RISC-V/LLVM 工具链 |
| **tt_um_pongsagon_tinygpu_v2** | 辅助 | `https://github.com/pongsagon/tt_um_pongsagon_tinygpu_v2` | `09c0ede417039003a901de8071f347b246f51e1a` | **Apache-2.0**（API 核实） | `src/` 仅 10 个小型 Verilog 文件（`project.v`, `vsfs.v`, `div.v`, `dot4.v`, `slowmpy.v`, `sine_rom.v`, `color_palette.v`, `vga.v`, `spi_flash_controller.v`, `gamepad_pmod.v`），Tiny Tapeout ASIC 极简规模 | 纯 Verilog |
| **raster-i** | 辅助 | `https://github.com/raster-gpu/raster-i` | `206371454184f604ddf842559a994a7bae84ff7d` | **MIT**（API 核实） | `renderer/` 为 **Vitis HLS** C++（`hls_config.cfg`, `vitis-comp.json`），`system/` 为 **Chisel/SBT**（`build.sbt`）+ Vivado | Vitis HLS + Chisel/SBT（本机未安装） |

### 1.1 子模块、第三方依赖与独立素材许可核查及排除范围

| 所属仓库 | 子模块 / 依赖 / 素材项 | 核查状态 | 处置与排除规则 |
| --- | --- | --- | --- |
| `pico-gs` | `.claude/skills/*`（5 个子模块）与 `external/icepi-zero`（`33d7388d`） | 未初始化，独立许可 **未核验** | **严格排除**：不检出、不复制到 Electrix-3D |
| `pico-gs` | `integration/scripts/gen/nissan_skyline_r32_pixel_art/`（含 `license.txt`、`scene.gltf`、`scene.bin`、PNG）及 `window_square_closed.png` | 独立第三方素材许可 **未逐项核验** | **严格排除**：不复制到 Electrix-3D，Electrix-3D 仅使用程序生成几何与合规自建测试图 |
| `pico-gs` | Rust Git 依赖 `systemrs/qfixed`（`fe292eaf4a82e5b81848f97455a208162d7f4007`）、`systemrs/systemrs`（`20cb1c83`）及 `Cargo.lock` 依赖树 | 未安装 Cargo，传递依赖许可 **未核验** | **仅限隔离评估**：若 Task 02 在隔离区启用 Rust Twin，须先补做 `cargo` 许可核查；不将 Rust 依赖合入主仓库 |
| `pico-gs` | 核心 RTL（`rtl/pkg/fp_types_pkg.sv`、`rtl/components/{rasterizer,early-z,zbuf,pixel-write,color-combiner,dither,stipple,texture}/`） | 根 `LICENSE` **已核实为 MIT**（Nicholas Londey, 2026） | **允许择模块复用**：移植时保留上游 MIT 许可声明与逐文件来源清单 |
| `RasterIX` | 主仓及子模块 `rtl/Float`（`ToNi3141/Float`）、`HyperRAM`（`MJoergen/HyperRAM`） | 主仓 **已核实为 GPL-3.0-or-later**；子模块未初始化 | **硬许可隔离**：严禁向 Electrix-3D 复制任何源码，仅作隔离区只读架构参考 |

---

## 2. 功能实装对比（严格区分 RTL 已实装 vs 软件端 / 未实装）

| 能力维度 | `pico-gs` (`07eaf6c4`) | `RasterIX` (`3e2ee5aa`) | 说明与选型影响 |
| --- | --- | --- | --- |
| **顶点变换 / 裁剪 / 投影** | **软件端**（主机/MCU 提交屏幕空间三顶点坐标、Z、颜色、ST/Q；RTL 无独立顶点处理器） | **软件端**（`lib/gl/` 软件几何管线提交三角形流至 `TriangleStreamF2XConverter`） | 两者均采用“CPU 软几何 + FPGA 固定功能光栅/像素管线”，完全契合 Electrix-3D 初期目标 |
| **三角形 Setup 与光栅化** | **RTL 已实装**：`rasterizer.sv`（`raster_deriv`, `raster_edge_walk`, `raster_attr_accum`, `raster_recip_area`, `raster_recip_q`, `raster_setup_fifo`），支持透视校正（1/Q） | **RTL 已实装**：`Rasterizer.v`, `AttributeInterpolator.v`, `AttributePerspectiveCorrectionX.v` | `pico-gs` 的 12 个光栅化 SV 文件已实测 **Vivado 2020.2 XC7A200T 零修改综合通过** |
| **深度插值与 Z-Buffer** | **RTL 已实装**：16-bit 深度（`frag_z[15:0]`）、`early_z.sv`、`raster_hiz_meta.sv`（8×BRAM Hi-Z）、`zbuf_tile_cache.sv`（4-way SA write-back 4×4 tile cache） | **RTL 已实装**：`PerFragmentPipeline.v`, `TestFunc.v`, `InternalFramebuffer.v` / 外部帧缓冲 | `pico-gs` 的 `early_z` 与 `zbuf_uninit` 单测通过；但 `tb_rasterizer` Hi-Z 用例 `15a` 失败（须在 Task 02 排查） |
| **同址 Z 读改写 (RMW) 冲突** | `zbuf_tile_cache.sv` 采用 4×4 tile cache + last-tag FF 旁路 + 驱逐回写；未在本轮穷举所有同址 hazard 场景，需在 Task 02 专项验证 | 采用 tile/internal framebuffer 分块缓冲或外部 AXI 内存管线 | 两者的片上 tile cache 思路均适合降低外部存储带宽压力 |
| **纹理与颜色管线** | **RTL 已实装**：`texture_uv_coord.sv`, `texture_index_cache.sv`, `texture_palette_lut.sv`（`INDEXED8_2X2` 调色板纹理）, `color_combiner.sv`（双 pass 含 alpha blend）, `stipple.sv`, `dither.sv` | **RTL 已实装**：`TextureSampler.v`, `TextureCacheDirectMapped.v`, `TexEnv.v`, `ColorBlender.v`, `Fog.v`, `StencilOp.v`, `LogicOp.v` | `pico-gs` 功能聚焦复古 3D 游戏（Gouraud + 透视纹理 + Z + 混合 + 抖动），规模适中 |
| **命令与主机接口** | `spi_slave.sv` + `command_fifo.sv` + `register_file.sv`（板级为 SPI，不适配 SoC，需替换为 AXI/MMIO） | `CommandParser.v` + `AxisToAxiAdapter.v`（原生 AXI-Stream / AXI4 风格） | `pico-gs` 核心管线与 `register_file` 边界清晰，易于挂接 CPU-neutral AXI/MMIO 前端 |
| **显存与 FPGA 原语依赖** | **实测确认**：全仓仅 **3 个文件** 硬例化 ECP5 原语：`pll_core.sv` (`EHXPLLL`)、`zbuf_tag_bram.sv` (`PDPW16KD`)、`color_tile_tag_bram.sv` (`PDPW16KD`)；其余 BRAM/DSP 均为可综合行为级 SV。顶层绑定外部 SDRAM 与 DVI | 原生包含 Xilinx 工程（含 `NexysVideo` XC7A200T、`CmodA7` AsyncSRAM），无 ECP5 依赖 | 实测推翻了“pico-gs 到处是 ECP5 硬原语”的猜测：剔除顶层 SPI/SDRAM/PLL 后，仅需替换 2 个 32×9 SDP Tag BRAM 封装即可在 XC7A200T 综合 |
| **黄金参考模型与测试** | Rust bit-accurate digital twin（`twin/`, `integration/gs-twin-srs/`）+ 10 张 `integration/golden/*.png` + 20+ Verilator 单测与帧级 `harness.cpp` | C++ 软件光栅器 + Catch2/Verilator 单测（`unittest/verilator/`，30+ 模块级单测） | `pico-gs` 拥有现成定点规范、模块级与帧级 golden 对比体系；但本地需补 GCC 13+（C++20 `<format>`）与 Rust 1.93 才能跑全套 |

---

## 3. 三种路线对比（整体 Adopt/Fork vs 择模块复用 vs 从头实现）

| 路线 | 适用对象 | 优势 | 风险与缺陷 | 预计适配工作量 |
| --- | --- | --- | --- | --- |
| **A. 整体 Adopt / Fork 上游 GPU** | `pico-gs` 或 `RasterIX` | 短期看似完整 | `pico-gs` 顶层耦合 SPI 主机、ECP5 PLL、SDRAM 控制器与未审计素材；`RasterIX` 受 GPL-3.0 强 Copyleft 限制且体量面向完整 OpenGL 1.5 | **高（不推荐）** |
| **B. 择模块复用成熟核心 RTL（推荐）** | **`pico-gs` 核心光栅/像素/Z 缓冲 RTL** | 1) MIT 许可清晰，可直接集成；2) 核心 `rasterizer` 已实测 XC7A200T 零修改综合通过（仅占 6.28% LUT / 2.19% BRAM / 1.49% DSP）；3) 仅 2 个 Tag BRAM 封装需替换为 Xilinx 可综合模板；4) 保留其定点规范、单元 TB 与 golden 帧对拍思路 | 需自建 CPU-neutral AXI/MMIO 前端、可插拔 VRAM backend（BRAM/SRAM/DDR）与 RGB332 扫描适配层；需修复/核实上游 `tb_rasterizer` 用例 `15a`（Hi-Z） | **中（核心适配低-中，系统边界封装中）** |
| **C. 完全从头实现** | 自研固定功能 GPU | 100% 贴合自定义接口，零外部依赖 | 需从零验证三角形 setup、透视 1/Q 定点精度、Z-buffer tile cache 与同址 RMW 冲突、参考模型一致性，研发与调试周期长 | **高（仅作备选）** |

---

## 4. 最终选型结论

1. **主基底（Primary）**：**择模块复用 `londey/pico-gs`（固定提交 `07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`，MIT）的核心固定功能 3D 渲染管线 RTL**（`fp_types_pkg`、`rasterizer/*`、`early_z`、`zbuf_tile_cache`、`color_tile_cache`、`pixel_pipeline`、`color_combiner`、`dither`、`stipple`、`texture/*`）。
   - **不整仓 Fork**，不引入 `spi_slave`、`sdram_controller`、`pll_core`、`.claude/skills` 子模块及第三方未审素材（如 `nissan_skyline_r32_pixel_art`）。
   - 仅保留纯 MIT 核心 RTL 与自建/合规测试场景，在 Electrix-3D 中保留上游 MIT 版权声明与来源追溯清单。
2. **备选方案（Backup）**：若 Task 02 中发现 `pico-gs` 的 `zbuf_tile_cache` / Hi-Z（用例 `15a`）或像素管线在 BRAM/SRAM 后端下存在难以收敛的结构缺陷，则回退为**精简自研固定功能光栅+Z 缓冲核**，并沿用 `pico-gs` 的定点约定与独立 C++/Python 黄金参考对比框架。
3. **关于 `RasterIX` 与辅助候选的处置**：
   - **`RasterIX`（GPL-3.0-or-later）**：因许可证硬门槛，**严禁复制任何代码到 Electrix-3D**；仅作为只读架构参考（例如观察其 `CmodA7` 异步 SRAM 适配与 AXI 边界设计思路）。
   - **`vortex`（Apache-2.0）**：完整可编程 GPGPU，规模远超本项目固定功能目标与 XC7A200T 验证预算，不采用。
   - **`tt_um_pongsagon_tinygpu_v2`（Apache-2.0）**：Tiny Tapeout 极简规模，缺少通用 Z-Buffer/纹理/命令队列架构，不采用。
   - **`raster-i`（MIT）**：依赖 Vitis HLS + Chisel/SBT 双重工具链，本机不可用且维护成本高，不采用。

---

## 5. 可复现获取命令（隔离工作区）

```powershell
# 在主仓库外的隔离工作区获取并锁定版本（切勿提交至 Electrix-3D）
# 将 $EVAL_ROOT 设为本机 VeriLantern 独立工作区下的 upstream-eval/repos 目录
$EVAL_ROOT = "<VL_WORKSPACE>/upstream-eval/repos"

# 1. 主候选 pico-gs (MIT)
git clone https://github.com/londey/pico-gs.git "$EVAL_ROOT/pico-gs"
git -C "$EVAL_ROOT/pico-gs" checkout 07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f

# 2. 对比候选 RasterIX (GPL-3.0-or-later — 仅隔离区只读评估/运行原生单测，严禁复制代码入主仓)
git clone https://github.com/ToNi3141/RasterIX.git "$EVAL_ROOT/RasterIX"
git -C "$EVAL_ROOT/RasterIX" checkout 3e2ee5aa5214b829c2a824250c445ce799ac8dc0
```
