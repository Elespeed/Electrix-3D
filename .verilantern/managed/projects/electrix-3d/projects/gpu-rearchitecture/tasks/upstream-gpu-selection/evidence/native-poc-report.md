# 原生最小验证与 XC7A200T 综合 PoC 报告（Issue #6 / Task 01）

- **执行日期**：2026-12-18
- **隔离工作目录**：`<VL_WORKSPACE>/upstream-eval/`（所有上游源码、仿真产物与 Vivado 综合日志均保留在主仓库外）
- **证据类型**：本地真实命令执行（`manual_local_poc`，原始日志保存在 `<VL_WORKSPACE>/upstream-eval/poc-logs/` 与 `vivado-poc/`）

---

## 1. 工具链与环境实测版本

| 环境 | 工具 | 实测版本 / 路径 | 状态 |
| --- | --- | --- | --- |
| WSL (Ubuntu 22.04) | `verilator` | `Verilator 5.048 2026-04-26 rev v5.048` (`/usr/local/bin/verilator`) | 可用 |
| WSL (Ubuntu 22.04) | `g++` | `g++ (Ubuntu 11.4.0-1ubuntu1~22.04.3) 11.4.0` | 可用（**不支持 C++20 `<format>`**） |
| WSL (Ubuntu 22.04) | `make` / `cmake` | `GNU Make 4.3` / `/usr/bin/cmake` | 可用 |
| WSL & Windows | `rustc` / `cargo` | 未安装 | **缺失**（阻塞 `pico-gs` Rust 数字孪生） |
| Windows | `vivado` | `Vivado v.2020.2 (win64) Build 3064766` (`<VIVADO_HOME>/bin/vivado.bat`) | 可用 |
| Windows | `iverilog` / `vsim` | 已安装（本轮未调用） | 备用 |

---

## 2. 执行结果汇总（严格区分 PASS / FAIL / BLOCKED）

| 候选与固定 SHA | 验证项 | 工具 | 判定 | 实测结果与关键观察 | 日志位置 |
| --- | --- | --- | --- | --- | --- |
| `pico-gs` (`07eaf6c4`) | `make test-early-z`（深度测试单元） | WSL Verilator 5.048 | **PASS** | `30 passed, 0 failed`，`ALL TESTS PASSED`（walltime 3.74s） | `poc-logs/pico_gs_test_early_z.log` |
| `pico-gs` (`07eaf6c4`) | `make test-zbuf-uninit`（Z-Buffer tile cache 延迟清零标志） | WSL Verilator 5.048 | **PASS** | `Passed: 4, Failed: 0`，`RESULT: PASS` | `poc-logs/pico_gs_test_zbuf_uninit.log` |
| `pico-gs` (`07eaf6c4`) | `make test-color-tile-cache`（4-way SA 颜色 tile cache） | WSL Verilator 5.048 | **PASS** | `Passed: 24, Failed: 0`，`RESULT: PASS` | `poc-logs/pico_gs_test_color_tile_cache.log` |
| `pico-gs` (`07eaf6c4`) | `make test-dither`（4×4 Bayer 有序抖动） | WSL Verilator 5.048 | **PASS** | `79 passed, 0 failed`，`ALL TESTS PASSED` | `poc-logs/pico_gs_test_dither.log` |
| `pico-gs` (`07eaf6c4`) | `make test-rasterizer`（光栅器集成单测） | WSL Verilator 5.048 | **FAIL** | `Passed: 61, Failed: 1`（总输出 3014 fragments）；失败项为 **`15a — Expected 0 fragments, got 41`**（Hi-Z 拒绝测试未拦截） | `poc-logs/pico_gs_test_rasterizer.log` |
| `pico-gs` (`07eaf6c4`) | `make test-depth-test`（帧级 golden PNG 对比 `ver_011_depth_test.png`） | WSL Verilator 5.048 + `g++ 11.4.0` | **BLOCKED** | Verilator 成功生成 `Vgpu_top`，但在编译 `rtl/tb/harness.cpp:33` 时报 `fatal error: format: No such file or directory`（需 GCC 13+ / Clang 14+ 支持 C++20 `<format>`） | `poc-logs/pico_gs_test_depth_test.log` |
| `pico-gs` (`07eaf6c4`) | `cargo test --workspace`（Rust 数字孪生） | Rust/Cargo | **BLOCKED** | 本机 Windows 与 WSL 均未安装 `cargo`/`rustc`（上游 `Cargo.toml` 要求 `rust-version = "1.93"`） | 环境核查 |
| `pico-gs` (`07eaf6c4`) | **XC7A200T OOC 综合：`rasterizer`**（12 个未修改 SV 文件） | Windows Vivado 2020.2 | **PASS** | `xc7a200tfbg676-1` 零修改综合成功：`VIVADO EXIT: 0`；**8,459 LUTs (6.28%) / 4,607 FFs (1.71%) / 8 RAMB36E1 (2.19%) / 11 DSP48E1 (1.49%)** | `vivado-poc/rasterizer_util.rpt` |
| `pico-gs` (`07eaf6c4`) | **XC7A200T OOC 综合：`zbuf_tile_cache`**（未修改） | Windows Vivado 2020.2 | **FAIL** | `ERROR: [Synth 8-439] module 'PDPW16KD' not found [zbuf_tag_bram.sv:43]`；精准定位到全仓仅有的 2 个 ECP5 Tag BRAM 硬原语封装之一 | `vivado-poc/vivado_zbuf.log` |
| `RasterIX` (`3e2ee5aa`) | 原生 Verilator 单测：`Scissor` | WSL Verilator 5.048 (`-Wno-fatal`) | **PASS** | `All tests passed (14 assertions in 2 test cases)` | `poc-logs/rasterix_Scissor_run.log` |
| `RasterIX` (`3e2ee5aa`) | 原生 Verilator 单测：`StencilOp` | WSL Verilator 5.048 (`-Wno-fatal`) | **PASS** | `All tests passed (62 assertions in 5 test cases)` | `poc-logs/rasterix_StencilOp_run.log` |
| `RasterIX` (`3e2ee5aa`) | 原生 Verilator 单测：`FramebufferClear` | WSL Verilator 5.048 (`-Wno-fatal`) | **PASS** | `All tests passed (1437 assertions in 8 test cases)` | `poc-logs/rasterix_FramebufferClear_run.log` |
| `RasterIX` (`3e2ee5aa`) | 原生 Verilator 单测：`TestFunc`（深度/Alpha 比较单元尝试） | WSL Verilator 5.048 | **BLOCKED** | 上游仓库不存在 `unittest/verilator/cpp/sim_TestFunc.cpp`，`make` 报 `No rule to make target` | `poc-logs/rasterix_testfunc_build.log` |
| `RasterIX` (`3e2ee5aa`) | 原生 Verilator 单测：`Rasterizer` | WSL Verilator 5.048 | **BLOCKED** | `sim_rasterizer.cpp` 未在 `unittest/verilator/CMakeLists.txt` 注册，代码硬编码 `#include "Vtop.h"`，且 Verilator 5.048 对 `Rasterizer.v` 报 5 条 `WIDTHTRUNC` 告警 | `poc-logs/rasterix_rasterizer_build.log` |

---

## 3. `pico-gs` `rasterizer` 在 `xc7a200tfbg676-1` 的 Vivado 2020.2 分层实测资源

命令：`vivado -mode batch -source synth_pico_gs_rasterizer.tcl`（`synth_design -top rasterizer -part xc7a200tfbg676-1 -mode out_of_context`，未修改上游任何一行 RTL）。

| 层级实例 | 模块 | Total LUTs | Logic LUTs | LUTRAM | FFs | RAMB36E1 | RAMB18 | DSP48E1 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **`rasterizer` (总计)** | `(top)` | **8,459** (6.28%) | 8,031 | 428 | **4,607** (1.71%) | **8** (2.19%) | 0 | **11** (1.49%) |
| `u_attr_accum` | `raster_attr_accum` | 2,130 | 2,130 | 0 | 1,792 | 0 | 0 | 0 |
| `u_deriv` | `raster_deriv` | 2,185 | 2,185 | 0 | 1,057 | 0 | 0 | 2 |
| `u_edge_walk` | `raster_edge_walk` | 1,939 | 1,939 | 0 | 652 | 0 | 0 | 2 |
| `u_setup_fifo` | `raster_setup_fifo` | 851 | 423 | 428 | 7 | 0 | 0 | 0 |
| `u_hiz_meta` | `raster_hiz_meta` | 608 | 608 | 0 | 75 | 8 | 0 | 0 |
| `(rasterizer)` 顶层胶水 | `(top)` | 591 | 591 | 0 | 947 | 0 | 0 | 5 |
| `u_recip_area` | `raster_recip_area` | 85 | 85 | 0 | 41 | 0 | 0 | 1 |
| `u_recip_q` | `raster_recip_q` | 78 | 78 | 0 | 36 | 0 | 0 | 1 |

> 注：以上为 OOC 综合实测（`Design State: Synthesized`），不含布局布线后优化及时钟约束时序收敛结果，不外推为整颗 GPU 或整颗 SoC 的最终实测资源。

---

## 4. 关键复现命令与阻塞解除建议

### 4.1 已执行的复现命令

```bash
# 设 EVAL_ROOT="<VL_WORKSPACE>/upstream-eval"

# 1. pico-gs 原生 Verilator 单元与帧级验证（WSL）
cd "$EVAL_ROOT/repos/pico-gs/integration"
make test-early-z
make test-zbuf-uninit
make test-color-tile-cache
make test-dither
make test-rasterizer        # FAIL: 61/62 (15a Hi-Z rejection)
make test-depth-test        # BLOCKED: g++ 11.4.0 缺少 <format>

# 2. pico-gs XC7A200T OOC 综合 PoC（Windows Vivado 2020.2 batch，自包含 Tcl）
# 2a) rasterizer (PASS): 将以下内容保存为 synth_pico_gs_rasterizer.tcl，并以环境变量 PICO_RTL 指向 "$EVAL_ROOT/repos/pico-gs/rtl"
#     set r $env(PICO_RTL)
#     read_verilog -sv [list \
#       $r/pkg/fp_types_pkg.sv \
#       $r/components/rasterizer/src/raster_dsp_mul.sv \
#       $r/components/rasterizer/src/raster_shift_mul_47x11.sv \
#       $r/components/rasterizer/src/raster_shift_mul_32x11.sv \
#       $r/components/rasterizer/src/raster_deriv.sv \
#       $r/components/rasterizer/src/raster_attr_accum.sv \
#       $r/components/rasterizer/src/raster_edge_walk.sv \
#       $r/components/rasterizer/src/raster_recip_area.sv \
#       $r/components/rasterizer/src/raster_recip_q.sv \
#       $r/components/rasterizer/src/raster_setup_fifo.sv \
#       $r/components/rasterizer/src/raster_hiz_meta.sv \
#       $r/components/rasterizer/src/rasterizer.sv]
#     synth_design -top rasterizer -part xc7a200tfbg676-1 -mode out_of_context
#     report_utilization -hierarchical -file rasterizer_util_hier.rpt
#     report_utilization -file rasterizer_util.rpt
vivado -mode batch -nojournal -nolog -source synth_pico_gs_rasterizer.tcl

# 2b) zbuf_tile_cache (FAIL: PDPW16KD not found at zbuf_tag_bram.sv:43):
#     set r $env(PICO_RTL)
#     read_verilog -sv [list \
#       $r/pkg/fp_types_pkg.sv \
#       $r/components/zbuf/src/zbuf_tag_bram.sv \
#       $r/components/zbuf/src/zbuf_tile_cache.sv]
#     synth_design -top zbuf_tile_cache -part xc7a200tfbg676-1 -mode out_of_context
vivado -mode batch -nojournal -nolog -source synth_pico_gs_zbuf.tcl

# 3. RasterIX 原生 Verilator 单测（WSL，仅用于隔离评估，严禁复制 GPL 代码）
cd "$EVAL_ROOT/repos/RasterIX"
# 3a) 已注册且通过的 3 项模块单测（PASS）
for mod in Scissor StencilOp FramebufferClear; do
  verilator -DUNITTEST -Wno-fatal \
    -CFLAGS "-std=c++20 -I$PWD/unittest/verilator/cpp -I$PWD/unittest/3rdParty" \
    --cc --exe --build --Mdir "$EVAL_ROOT/poc-logs/rasterix_verilator_obj/$mod" \
    -Irtl/RasterIX -Irtl/Float/rtl/float -Irtl/Util -Irtl/3rdParty \
    --top-module $mod rtl/RasterIX/${mod}.v $PWD/unittest/verilator/cpp/sim_${mod}.cpp
  "$EVAL_ROOT/poc-logs/rasterix_verilator_obj/$mod/V$mod"
done
# 3b) TestFunc / Rasterizer 阻塞尝试（BLOCKED: 缺少 sim_TestFunc.cpp；sim_rasterizer.cpp 需 Vtop.h）
verilator -DUNITTEST -Wno-fatal -CFLAGS "-std=c++20 -I$PWD/unittest/verilator/cpp" --cc --exe --build \
  --Mdir "$EVAL_ROOT/poc-logs/rasterix_verilator_obj/Rasterizer" \
  -Irtl/RasterIX -Irtl/Float/rtl/float -Irtl/Util -Irtl/3rdParty \
  --top-module Rasterizer rtl/RasterIX/Rasterizer.v $PWD/unittest/verilator/cpp/sim_rasterizer.cpp
```

### 4.2 本轮阻塞与 Task 02 解除动作

1. **帧级 golden 对比阻塞（`harness.cpp:33` `<format>`）**：在 WSL 安装 `g++-13`（或 `clang++-16`）并在 Task 02 以 `CXX=g++-13` 运行 `make test-depth-test` 与 `make test-textured-cube`，完成字节级 golden PNG / SHA-256 核对。
2. **`tb_rasterizer` 用例 `15a` 失败**：在 Task 02 复核 `rtl/components/rasterizer/tests/tb_rasterizer.sv` 与 `raster_hiz_meta.sv` / `rasterizer.sv` 在 Verilator 5.048 下的 Hi-Z 拒绝时序，判断是上游 bug 还是仿真器版本差异。
3. **`PDPW16KD` 综合阻塞（`zbuf_tag_bram.sv` 实测失败 + `color_tile_tag_bram.sv` 源码同源风险）**：本轮 Vivado 2020.2 OOC 综合实测已确认 `zbuf_tile_cache` 在 `zbuf_tag_bram.sv:43` 因缺失 ECP5 原语 `PDPW16KD` 失败；静态源码核查同时发现 `color_tile_tag_bram.sv:39` 在 `` `ifdef SYNTHESIS `` 下存在完全相同的 `PDPW16KD` 硬例化。Task 02 须将两处 32×9 SDP Tag RAM 封装统一替换为 Xilinx 可综合模板/`RAMB18E1` 后，复测全像素管线 XC7A200T 综合与时序。
