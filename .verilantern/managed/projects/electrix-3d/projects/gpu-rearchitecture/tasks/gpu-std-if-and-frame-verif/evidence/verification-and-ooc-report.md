# Task 03 验证与 XC7A200T OOC 综合验收报告（`gpu-std-if-and-frame-verif`）

- **任务**：`electrix-3d / gpu-rearchitecture / gpu-std-if-and-frame-verif`（Issue #8）
- **基线起点**：`b4ab56942e2d23da470109a8d3ee6becfddbe775`（Task 02 候选分支 `gpu-rearchitecture/task02-gpu-core-port`，核心上游 `londey/pico-gs @ 07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`，MIT）
- **工具链实测版本**：
  - WSL Ubuntu 22.04：`Verilator 5.048 2026-04-26 rev v5.048`、`g++ 11.4.0`、`vl`（VeriLantern `73c96c7b`）
  - Windows：`Vivado v.2020.2 (win64) Build 3064766`
- **隔离综合报告目录**：`<VL_WORKSPACE>/upstream-eval/task03-vivado-ooc-final/`（主仓库内零原始大日志、零二进制产物；冻结源码回执及 Vivado 退出码记录在同一隔离目录）

---

## 1. Gate A：前序收口与架构冻结

1. **VL 策略与托管状态收口**：
   - 经用户当前会话显式授权，通过官方 `vl policy grant` 在本地建立最小权限策略（`execution=true`、`branch_publication=true`、`issue_delivery=true`；`main_integration=false`、`branch_delete=false`、`force_push=false`），解除 `execution_not_authorized` 阻塞。
   - 合法登记 Task 03（`gpu-std-if-and-frame-verif`），保留 Task 01（`pending_acceptance`）只读不静默升级；如实记录因历史文档任务 `upstream-gpu-selection` 仍为 `pending_acceptance` 导致 DAG 调度器对下游任务保持前置等待的框架限制。
2. **Task 02 文档勘误与上游验证补丁沉淀**：
   - 修正 Task 02 [verification-and-ooc-report.md](../../gpu-core-port/evidence/verification-and-ooc-report.md) 定向测试表面为实际 `128×32`（4,096 像素），完整保留原 Gate A Z 导出 FAIL 与 32-set 修正后 PASS 记录。
   - 将许可允许的轻量 C++20 `<format>` 兼容头（`sim/test/gpu_pico/upstream_compat/compat_include/format`）、32-set Z 导出最小统一差异补丁（`sim/test/gpu_pico/upstream_compat/harness_zbuf_32set_export.patch`）及隔离复现说明（`sim/test/gpu_pico/upstream_compat/README.md`）沉淀入库。
3. **架构冻结**：详见 [gpu-subsystem-architecture.md](../spec/gpu-subsystem-architecture.md)，冻结 320×240 密集 4,800 tile 映射、双页 RGB565 + 单 Z16 + 72 KiB 纹理/调色板 BRAM 方案、逐像素 Reverse-Z（关闭整块 Hi-Z 拒绝并拒绝不兼容深度模式）、物理/逻辑 Z 同步清零、AXI4-Lite 寄存器地图及 800×525 @ 25.0 MHz 双时钟 RGB332 扫描契约。

---

## 2. Gate C：VeriLantern 受控仿真回归（10/10 PASS）

全部目标通过 `vl run <target> --config verilantern.toml`（WSL Verilator 5.048）执行并生成受控 `result.json`：

| VeriLantern 目标 | 测试平台 | 实测检查 / 覆盖摘要 | 状态 |
| --- | --- | --- | :---: |
| `gpu_subsystem_vram` | `sim/test/gpu_subsystem/gpu_subsystem_vram_tb.sv` | **197,602 / 0**：密集映射校验向量、不可见裁剪、16-bit 突发与 32-bit 单拍、24 次预期 `vram_fault_pulse`、同址 RMW、单/双页与 Z16 清屏、并发扫描前页 76,800 像素零冲突 | **PASS** |
| `gpu_subsystem_axi` | `sim/test/gpu_subsystem/gpu_subsystem_axi_tb.sv` | **126,895 / 0**：复位门禁、AW/W 乱序与 B/R 背压、旧读响应阻塞与 `RREADY->ARREADY` 无组合路径连续读断言、WSTRB、非法访问、原子快照、16 种深度模式全遍历（`BAD_Z_MODE`）、FIFO 16 项满（第 17 条 `SLVERR + FIFO_FULL`）、58 命令退休、2 次 PRESENT、执行期错误恢复与 IRQ/W1C | **PASS** |
| `gpu_subsystem_frame_sync` | `sim/test/gpu_subsystem/gpu_subsystem_frame_tb.sv` | **23 / 23（`SEED=1`，50/25 MHz 同源）**：681 条 AXI 命令、两帧全 76,800 RGB565 + 76,800 Z16 零差异、640×480 RGB332 307,200 像素零差异、前页扫描期间渲染后页零撕裂、故障注入与自动恢复 | **PASS** |
| `gpu_subsystem_frame_async` | `sim/test/gpu_subsystem/gpu_subsystem_frame_tb.sv` (`+ASYNC_CLOCKS`) | **23 / 23（`SEED=1`，50/~25.38 MHz 异步偏频）**：全部 RGB565 / Z16 / RGB332 CRC32 与同步模式逐位一致、跨域握手与故障恢复全部通过 | **PASS** |
| `pico_gs_tag_bram_smoke` | `sim/test/gpu_pico/unit/tb_tag_bram.sv` | 既有核心回归（144 / 0） | **PASS** |
| `pico_gs_early_z_smoke` | `sim/test/gpu_pico/unit/tb_early_z.sv` | 既有核心回归（30 / 0） | **PASS** |
| `pico_gs_zbuf_uninit_smoke` | `sim/test/gpu_pico/unit/tb_zbuf_uninit.sv` | 既有核心回归（4 / 0） | **PASS** |
| `pico_gs_color_tile_cache_smoke` | `sim/test/gpu_pico/unit/tb_color_tile_cache.sv` | 既有核心回归（24 / 0，默认 `COLOR_LAZY_ZERO=1` 兼容） | **PASS** |
| `pico_gs_dither_smoke` | `sim/test/gpu_pico/unit/tb_dither.sv` | 既有核心回归（79 / 0） | **PASS** |
| `pico_gs_rasterizer_smoke` | `sim/test/gpu_pico/unit/tb_rasterizer.sv` | 既有核心回归（63 / 0，默认 `ENABLE_HIZ_REJECT=1` 兼容） | **PASS** |

### 2.1 全链路 320×240 帧级对照与扫描诊断实测（真实 BRAM 后端）

- **参考模型来源**：独立 SystemVerilog 软件参考模型（基于整数重心坐标、定点 Q12.4、16 位 Reverse-Z、`INDEXED8_2X2` 透视纹理及 RGB565→RGB332 高位截断），严禁以 DUT 输出生成 golden。
- **帧级 CRC32 与周期统计**：

| 阶段 | RGB565 差异 / CRC32 | Z16 差异 / CRC32 | RGB332 扫描差异 / CRC32 | 核心周期（同步 / 异步） |
| --- | --- | --- | --- | ---: |
| Frame 1 清屏后（320×240） | — | `0` / `066e64a1`（全零） | — | — |
| Frame 1 完整场景 | **0 / 76,800** (`64641499`) | **0 / 76,800** (`11c98f5a`) | **0 / 307,200** (`54b12a60`) | 93,558 / 93,558 |
| Frame 2 仅清色后保留 Z + 渲染 | **0 / 76,800** (`0263f226`) | **0 / 76,800** (`09f935cb`) | **0 / 307,200** (`f26715f0`) | 57,154 / 57,153 |
| Frame 3 故障注入（停顿 5,000 拍） | 沿用 Frame 2 (`0263f226`) | 沿用 Frame 2 (`09f935cb`) | 精确 2,560 黑屏像素 (`6cc4bb04`) | 0 / 0 |
| 恢复后下一完整帧 | 沿用 Frame 2 (`0263f226`) | 沿用 Frame 2 (`09f935cb`) | **0 / 307,200** (`f26715f0`) | 0 / 0 |

- **扫描服务上界与诊断计数器实测**：

| 指标 | 同步 50 / 25 MHz | 异步 50 / ~25.38 MHz | 规范门禁 |
| --- | ---: | ---: | --- |
| 完整扫描帧周期 | 16.800 ms | 16.548 ms | 800×525 总时序 |
| 正常模式 `UNDERFLOW_CNT` | **0** | **0** | `== 0`（PASS） |
| 正常模式 `MAX_SCAN_LATENCY` | **165 像素拍** | **168 像素拍** | `<= 200`（PASS） |
| 正常模式 `FIFO_MIN_LEVEL` | **1 行** | **1 行** | `>= 1`（PASS） |
| 故障注入黑屏像素 / `UNDERFLOW_CNT` | **2,560 / 2,560** | **2,560 / 2,560** | 精确匹配 + `IRQ[5]` 置位（PASS） |
| 故障后累计 `MAX_SCAN_LATENCY` / `FIFO_MIN_LEVEL` | 4,625 拍 / 0 行 | 4,627 拍 / 0 行 | 解除后紧接帧 0 差异恢复（PASS） |

---

## 3. Gate C：Vivado 2020.2 XC7A200T OOC 综合实测（`gpu_subsystem_top`）

- **入口**：`vivado -mode batch -nojournal -nolog -source fpga/vivado/ooc/synth_gpu_subsystem_ooc.tcl -tclargs <out_dir>`
- **结果**：**`VIVADO_EXIT = 0`**，0 Errors、0 Critical Warnings、0 组合环、0 Latch。

### 3.1 分层资源利用率（`xc7a200tfbg676-1`）

| 实例 | 模块 | Total LUTs | Logic LUTs | LUTRAM | SRL | FFs | RAMB36E1 | RAMB18E1 | DSP48E1 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **`gpu_subsystem_top` (总计)** | `(top)` | **22,272 (16.55%)** | 20,630 | 1,588 | 54 | **13,913 (5.17%)** | **142** | **8** | **18 (2.43%)** |
| `u_core` | `pico_gs_core_top` | 16,789 | 15,219 | 1,516 | 54 | 9,729 | 10 | 7 | 18 |
| `u_vram` | `gpu_vram_bram_backend` | 4,447 | 4,447 | 0 | 0 | 147 | **132** | 0 | 0 |
| `u_axi_if` | `gpu_axi_lite_if` | 478 | 478 | 0 | 0 | 554 | 0 | 0 | 0 |
| `u_cmd_fifo` | `gpu_cmd_fifo` | 91 | 19 | 72 | 0 | 13 | 0 | 0 | 0 |
| `u_scanout` (含 `u_line_fifo`) | `gpu_scanout_top` | 446 | 446 | 0 | 0 | 476 | 0 | **1** | 0 |

- **BRAM36 当量总计**：**146.0 / 365（40.00%）**（142 `RAMB36E1` + 8 `RAMB18E1`），低于 Gate A 预算（147.5），为后续 Task 04 LoongArch SoC 留出 **219.0 块 BRAM36（60.0%）**；VRAM 精确推断为 132 块 `RAMB36E1`（两色页各 38 + Z16 38 + 72 KiB 纹理/调色板 18），零碎片偏离；行 FIFO 推断为 1 块 `RAMB18E1`。
- **CPU/SoC 预算说明**：当前 SoC 精确分层实测仍标记为 `unknown`，留待 Task 04 整机集成综合与布局布线实测。

### 3.2 双时钟综合时序与物理 CDC 约束核查（OOC）

| 时钟 / 跨域路径 | 约束 (ns) | WNS (ns) | TNS (ns) | Failing Endpoints | WPWS (ns) | 说明 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `core_clk` (50 MHz) | 20.000 | **+2.135** | **0.000** | **0** (47,231) | +8.750 | 域内 OOC 综合估算 |
| `pixel_clk` (25 MHz) | 40.000 | **+32.934** | **0.000** | **0** (527) | +19.500 | 域内 OOC 综合估算 |
| `pixel_clk -> core_clk` | 20.000 (`-datapath_only`) | **+14.612** | **0.000** | **0** (210) | — | 实测最大物理延迟 5.388 ns |
| `core_clk -> pixel_clk` | 20.000 (`-datapath_only`) | **+13.742** | **0.000** | **0** (162) | — | 实测最大物理延迟 6.258 ns |

- **CDC 约束与端点归因（`report_cdc -details` 共 372 端点，`No ASYNC_REG = 0`）**：
  - XDC 已移除屏蔽优先级的 `set_clock_groups -asynchronous`，对全部跨域路径施加 `set_max_delay -datapath_only 20.000` 并对 3 组 Gray 指针总线（`wr_gray`、`rd_gray` 含归并后的 `rd_bin_reg[1]`、`underflow_gray`）按源时钟域施加 `set_bus_skew 10.000`，三组 `report_bus_skew` 均全部 MET；
  - `CDC-3`（9 项）：单 bit 2-FF `ASYNC_REG` 同步器（含 `rd_gray_meta_reg[1:0]` 两读指针位及 `init`、`present`、`frame`、`frame_ack`、`snap`、`snap_ack`、`core_up`）；
  - `CDC-6`（2 项）：多 bit Gray 编码指针 2-FF `ASYNC_REG` 同步器（`wr_gray`、`underflow_gray`）；
  - `CDC-15`（66 项）：握手门控的诊断快照寄存器（`snap_min[1:0]`、`snap_latency[31:0]`、`snap_underflow[31:0]` → `diag_*`），仅在 `snap_ack` 2-FF 同步边沿由 CE 门控采样；
  - `CDC-1`（211 项）：握手门控的稳定邮箱载荷（`frame_cmd_open/page/swap`、`present_page_hold`、`slot_y[0:1]` 等），均在发送端保持稳定并由 2-FF 同步控制事件门控后采样，且物理延迟 ≤ 6.26 ns ≪ 20.0 ns；
  - `CDC-13`（80 项）：其中 76 项为 `frame_cmd_open` 门控 VRAM 双色页 BRAM 扫描口 `ENBWREN`（仅在 OPEN 同步建立后使能读），其余 4 项为行 FIFO `pixels` SDP BRAM（由 Gray 指针所有权保证读写槽互斥）；
  - `CDC-11`（2 项）：复位单调就绪标志 `pixel_up_reg` 扇出至两处独立 2-FF `ASYNC_REG` 同步器（单调 0→1 仅跳变一次，无多 bit 相关性）。
- 整机 P&R、板级 I/O 约束及布线后 `report_bus_skew` 实测留待 Task 04。

---

## 4. 已知限制与后续交接边界

1. OOC 综合未包含板级引脚约束、整机 MMCM/BUFG 偏斜与布局布线（P&R）时序收敛；整机集成与板级验证属于 Task 04。
2. `sdk/software/bsp/include/gpu_regs.h` 的 `gpu_wait_seq` 在整整 $2^{32}$ 次提交期间无新执行错误时，由于硬件仅保留最近一次失败的 `EXEC_ERR_SEQ`（`ERROR_STATUS` W1C 不清除 `EXEC_ERR_SEQ`），历史错误序号回绕重合时可能误判成功命令为失败；驱动应在发现错误后于软件侧记录已消费的错误序号，或避免跨越 $2^{32}$ 周期未核对。
3. 历史调研任务 `upstream-gpu-selection` 保持 `pending_acceptance` 只读，未静默变更历史状态。
