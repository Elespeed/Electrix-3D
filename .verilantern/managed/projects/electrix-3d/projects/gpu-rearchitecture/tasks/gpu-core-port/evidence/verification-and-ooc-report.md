# Task 02 验证与 XC7A200T OOC 综合证据报告（`gpu-core-port`）

- **任务**：`electrix-3d / gpu-rearchitecture / gpu-core-port`（Issue #7）
- **上游固定提交**：`londey/pico-gs @ 07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`（MIT）
- **工具链实测版本**：
  - WSL Ubuntu 22.04：`Verilator 5.048 2026-04-26 rev v5.048`、`g++ 11.4.0`、`python3`、`vl`（VeriLantern `73c96c7b`）
  - Windows：`Vivado v.2020.2 (win64) Build 3064766`
- **隔离证据目录**：`<VL_WORKSPACE>/upstream-eval/{gate-a,gate-c}/`（主仓库内零原始日志、零大体积 PNG）

---

## 1. Gate A：上游基线恢复实测（未修改 `pico-gs@07eaf6c4`）

通过隔离目录的轻量 C++20 `<format>` 兼容头（`<VL_WORKSPACE>/upstream-eval/compat_include/format`，仅用于日志与文件名格式化，零全局安装、零修改上游源码），在 `g++ 11.4.0` + `Verilator 5.048` 下编译并运行未修改上游 `gpu_top` harness：

| 场景 | 维度 | 判定 | 字节级一致 | 解码像素一致 | 像素差异数 | 输出文件 SHA-256 | 解码像素 SHA-256 | Hi-Z 实测诊断 |
| --- | --- | --- | :---: | :---: | ---: | --- | --- | --- |
| `ver_011_depth_test.png` | 512×480 RGB888 | **PASS** | Yes | Yes | 0 | `e39ec5f4c47fed6f3f7df747d49406b40ab4a74f7b914144534343470727e649` | `aaab0c80976826d90d8f0883f6f16695d001611a30464d7c02a882978a879edf` | `rejected_tiles = 0`（近三角形未被误拒） |
| `ver_014_textured_cube.png` | 512×512 RGB888 | **PASS** | Yes | Yes | 0 | `e434bb8086051b6de7d3470400b35f558e980999572453c1205e55da893c6bba` | `7bc5df2a4ed6f4cb4ef4b65dc6e0510fe9071e75fd86cd2ca0c03a65d48aa450` | `rejected_tiles = 4937` |
| 原生 `tb_rasterizer` Case 15a | 单元 TB | **上游 FAIL 已定因** | — | — | — | — | — | 见下方根因分析 |
| Rust 数字孪生 (`cargo test`) | Host | **BLOCKED** | — | — | — | — | — | 本机未安装 `rustc`/`cargo`；以独立 C++/Python 数学参考替代 |

### 1.1 `test-rasterizer` Case 15a 根因结论

- **根因归属**：**上游单测陈旧缺陷（非 Verilator 调度问题，非 RTL 缺陷）**。
- **定位证据**：
  1. `raster_hiz_meta.sv:313-319` 为保持 lazy-fill 不变量：当非权威写端口 `hiz_wr_en`（`wr_s1_auth == 0`）首次写入处于哨兵态 `9'h1FF` 的 tile 时，故意写入 `9'd0`（因未写像素默认 `Z=0x0000`），仅权威端口 `hiz_auth_wr_en` 无条件写入全 tile `min_z`。
  2. 上游 `tb_rasterizer.sv:209-226` 的 `write_hiz_entry` 仍驱动非权威 `hiz_wr_en` 而非 `hiz_auth_wr_en`，导致 `min_z` 被置为 `9'd0`，随后 `Z=0x2000`（`9'h040 < 9'd0` 为假）无法触发拒绝，放出 41 个片元。
  3. 上游全帧 `textured_cube` 实测 `Hi-Z rejected tiles = 4937` 且与 golden 100% 一致，证实完整流水线中 Hi-Z RTL 工作正常。

---

## 2. Gate C：移植后单元测试与 VeriLantern 受控执行

所有 6 套单元回归均通过 `sim/test/gpu_pico/unit/run_unit_tests.sh` 及 `vl run <target> --config verilantern.toml`（WSL Verilator 5.048）实测通过：

| VeriLantern 目标 | 测试文件 | 文件清单 | 实测检查数 (PASS/FAIL) | `vl run` 状态 |
| --- | --- | --- | --- | --- |
| `pico_gs_tag_bram_smoke` | `sim/test/gpu_pico/unit/tb_tag_bram.sv` | `fpga/verilator/filelist/tb_pico_gs_tag_bram.f` | **144 / 0** | **PASS** |
| `pico_gs_early_z_smoke` | `sim/test/gpu_pico/unit/tb_early_z.sv` | `fpga/verilator/filelist/tb_pico_gs_early_z.f` | **30 / 0** | **PASS** |
| `pico_gs_zbuf_uninit_smoke` | `sim/test/gpu_pico/unit/tb_zbuf_uninit.sv` | `fpga/verilator/filelist/tb_pico_gs_zbuf_uninit.f` | **4 / 0** | **PASS** |
| `pico_gs_color_tile_cache_smoke` | `sim/test/gpu_pico/unit/tb_color_tile_cache.sv` | `fpga/verilator/filelist/tb_pico_gs_color_tile_cache.f` | **24 / 0** | **PASS** |
| `pico_gs_dither_smoke` | `sim/test/gpu_pico/unit/tb_dither.sv` | `fpga/verilator/filelist/tb_pico_gs_dither.f` | **79 / 0** | **PASS** |
| `pico_gs_rasterizer_smoke` | `sim/test/gpu_pico/unit/tb_rasterizer.sv` | `fpga/verilator/filelist/tb_pico_gs_rasterizer.f` | **63 / 0** | **PASS** |

- `tb_tag_bram.sv` 覆盖 `zbuf_tag_bram` 与 `color_tile_tag_bram` 全部 32 项、1 周期同步读延迟、`zbuf_tag_bram` `re=0` 保持输出、同拍同址读写读旧值（read-first）及次拍读新值、背靠背写。
- `tb_rasterizer.sv` 保留原非权威路径为 `15a_lazy_fill_guard`（确认置 `9'd0` 输出 41 片元），新增权威路径 `15a_auth_reject`（`hiz_auth_wr_en` 置 `9'h0C0` 拒绝输出 0 片元），并保留 `15b` 放行回归（41 片元）。

---

## 3. Gate C：独立核心定向与全帧验证（`pico_gs_core_top`）

构建与运行入口：`sim/test/gpu_pico/core/run_core_tests.sh`（Verilator 5.048 + `g++ 11.4.0` + `mock_vram.hpp`）。

### 3.1 定向正确性与反压压力测试（9/9 PASS）

每项用例均在 128×32 表面（4,096 像素，`kWidth=128, kHeight=32`，`FB_CONFIG` 中 `width_log2=7, height_log2=5`；Gate A 勘误：原报告误记为 64×64）与独立软件参考逐像素比对 RGB565 与 16 位 Z，**差异均为 0**：
1. 前后遮挡（远→近）与绘制顺序互换（近→远，避开等深歧义）
2. 等深规则（`GEQUAL`，后提交片元覆盖）
3. 相交 / 斜坡 Z 变化三角形
4. 深度边界值（`0x0000`、`0x0001`、`0xFFFE`、`0xFFFF`）
5. 清屏 / 未初始化 tile lazy-fill
6. 连续同址 Z 更新、cache 驱逐脏回写与确认刷写（`flush_done`）
7. VRAM 反压（实测触发 120 周期请求等待 + 152 拍读间隙，与零等待基线逐位一致）
8. 透视校正纹理三角形（`INDEXED8_2X2` 调色板 + UV/Q 插值）

### 3.2 移植核心全帧对比（颜色与 Z16）

| 场景 | 上游颜色 PNG 像素差异 | 原 Gate A Z PNG 差异 | 修正 32-set 导出后 Z PNG / 原始 Z16 差异 | 移植核心原始 Z16 SHA-256 |
| --- | ---: | ---: | --- | --- |
| `ver_011_depth_test` (512×480) | **0 (PASS)** | 54,849 (**FAIL**, 见注) | **0 / 0 (PASS)** | `c6070868db9275b658de3435d03663182039aa982c7f2e0be89f15d94ceac108` |
| `ver_014_textured_cube` (512×512) | **0 (PASS)** | 101,070 (**FAIL**, 见注) | **0 / 0 (PASS)** | `c131d2acbd0db01b6559798b627008841bfc7b330eee78aa9d0240e72ebf29b9` |

> **注（如实保留原 Gate A Z 图差异）**：上游 `rtl/tb/harness.cpp` 的 Z-buffer 导出器按旧版 128 组重建缓存地址，而固定提交 RTL 实际为 32 组。保留原 Gate A 比对为 FAIL，同时在隔离目录使用同一未修改上游模型按 32 组几何修正导出后重测，两场景全部 **507,904 个 16 位原始深度值**与移植核心 `pico_gs_core_top` 逐位一致（0 差异）。

---

## 4. Gate C：Vivado 2020.2 XC7A200T OOC 综合实测

- **命令**：`vivado -mode batch -nojournal -nolog -source fpga/vivado/ooc/synth_pico_gs_core_ooc.tcl -tclargs <out_dir>`
- **配置**：`top = pico_gs_core_top`、`part = xc7a200tfbg676-1`、`mode = out_of_context`、时钟约束 `core_clk = 50 MHz (20.000 ns)`（`fpga/vivado/ooc/pico_gs_core_ooc.xdc`）
- **结果**：**`VIVADO_EXIT = 0`**，0 Error，0 Critical Warning，0 Latch，0 组合环，0 未解析原语（`PDPW16KD` 阻塞已彻底解除），`dither.sv` 改为纯组合 4×4 Bayer 查找表后消除全部 100 条 `dither_matrix` 初始化告警，`recip_q_init.hex` 与 `recip_area_init.hex` 均正确加载。

### 4.1 综合时序估算（50 MHz OOC）

| 时钟 | 目标周期 (ns) | WNS (ns) | TNS (ns) | Failing Endpoints | Total Endpoints | WPWS (ns) | 综合估算 Fmax |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `core_clk` | 20.000 | **+2.135** | **0.000** | **0** | 40,160 | +8.750 | ~55.98 MHz（仅 OOC 综合估算，不代表整机 P&R 收敛） |

### 4.2 分层资源利用率（`xc7a200tfbg676-1`）

| 实例 | 模块 | Total LUTs | Logic LUTs | LUTRAM | SRL | FFs | RAMB36E1 | RAMB18E1 | DSP48E1 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **`pico_gs_core_top` (总计)** | `(top)` | **17,471 (12.98%)** | 14,876 | 2,540 | 55 | **10,032 (3.73%)** | **10 (2.74%)** | **7 (0.96%)** | **18 (2.43%)** |
| `u_rasterizer` | `rasterizer` | 7,876 | 7,448 | 428 | 0 | 4,258 | 8 | 2 | 11 |
| `u_zbuf_tile_cache` | `zbuf_tile_cache` | 2,980 | 1,924 | 1,056 | 0 | 670 | 1 | 0 | 0 |
| └ `u_tag0..3` (4×) | `zbuf_tag_bram` | 404 | 372 | **32 (8×4)** | 0 | 36 | **0** | **0** | 0 |
| `u_color_tile_cache` | `color_tile_cache` | 2,805 | 1,749 | 1,056 | 0 | 594 | 1 | 0 | 0 |
| └ `u_tag0..3` (4×) | `color_tile_tag_bram` | 325 | 293 | **32 (8×4)** | 0 | 36 | **0** | **0** | 0 |
| `u_register_file` | `register_file` | 1,948 | 1,948 | 0 | 0 | 1,874 | 0 | 0 | 0 |
| `u_pixel_pipeline` | `pixel_pipeline` | 1,363 | 1,341 | 0 | 22 | 1,771 | 0 | 5 | 0 |
| `u_color_combiner` | `color_combiner` | 169 | 136 | 0 | 33 | 300 | 0 | 0 | 7 |
| `u_sram_arbiter` | `sram_arbiter` | 69 | 69 | 0 | 0 | 70 | 0 | 0 | 0 |
| `(pico_gs_core_top)` 顶层胶水 | `(top)` | 263 | 263 | 0 | 0 | 495 | 0 | 0 | 0 |

- **BRAM 总计**：**13.5 / 365 Block RAM Tiles（3.70%）**（10 RAMB36E1 + 7 RAMB18E1），为 Task 03 规划的 320×240 双 RGB332 + Z16（76 BRAM36）及 LoongArch SoC 留出充裕余量。
