# 独立 GPU 核心接口契约与 Task 03 继承假设（`pico_gs_core_top`）

- **任务**：`electrix-3d / gpu-rearchitecture / gpu-core-port`（Issue #7，Task 02）
- **上游基线**：`londey/pico-gs @ 07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`（MIT）
- **顶层模块**：`rtl/gpu_pico/pico_gs_core_top.sv`（单时钟同步设计，无 CPU / SPI / PLL / SDRAM / DVI / 旧 SoC 依赖）

---

## 1. 端口契约

### 1.1 命令与寄存器接口（主机 / 仿真驱动 → 核心）

| 信号 | 方向 | 位宽 | 语义 |
| --- | --- | ---: | --- |
| `clk` / `rst_n` | in | 1 | 单一核心时钟与低有效异步复位 |
| `cmd_valid` / `cmd_ready` | in / out | 1 | 握手接受单条寄存器读写命令；仅在 `idle=1` 时拉高 `cmd_ready`，未就绪时主机保持载荷稳定 |
| `cmd_rw` | in | 1 | `0`=写寄存器，`1`=读寄存器 |
| `cmd_addr` | in | 7 | 寄存器索引（沿用 `register_file.sv` 地址空间） |
| `cmd_wdata` | in | 64 | 写数据 |
| `cmd_rvalid` / `cmd_rdata` | out | 1 / 64 | 读命令接受后下一拍拉高并输出捕获的读数据 |
| `cmd_error` | out | 1 | 访问未支持寄存器（或 `FB_CACHE_CTRL` 同时置 `wdata[1:0]==2'b11`）时单拍拉高，并抑制解码器副作用 |
| `busy` / `idle` | out | 1 | 管线真空闲（无待发三角形、`rasterizer.drained`、无在途片元、`pixel_pipeline` 与两级缓存空闲、无调色板/上传/清零活动、仲裁器空闲）；`busy = !idle` |
| `draw_done` | out | 1 | 单次绘制（含退化三角形）排空完成后单拍脉冲 |
| `flush_done` | out | 1 | `FB_CACHE_CTRL[0]` 触发颜色+Z 刷写并收到两级缓存完成且仲裁器空闲后单拍脉冲 |

- **三角形提交**：按 `VERTEX_NOKICK`（`0x06`）写两顶点 + `VERTEX_KICK_012`（`0x07`）或 `VERTEX_KICK_021`（`0x08`）触发绘制；每顶点复用当前 `COLOR` / `ST0_ST1` 状态。
- **缓存、清屏与表面重绑定语义（与 RTL 严格一致）**：
  - `FB_CACHE_CTRL[0]`（`0x45` bit 0）：触发**颜色缓存 + Z 缓存联合刷写**，等待两级缓存刷写完成且末笔内存事务退休后发 `flush_done`。
  - `FB_CACHE_CTRL[1]`（`0x45` bit 1）：仅失效**颜色 tile 缓存**（不失效 Z 缓存、不触发 Hi-Z clear）。不允许单次写入同时置位 `wdata[1:0] == 2'b11`（返回 `cmd_error`）。
  - `FB_CONFIG`（`0x40`）写入：重新绑定表面并触发**Z tile 缓存延迟清零标志复位 + Hi-Z fast-clear**（512 拍），**不失效颜色缓存**。
  - **完整表面重绑定 / 清屏推荐序列**：(1) 写 `FB_CACHE_CTRL = 1` 并等待 `flush_done` → (2) 写 `FB_CACHE_CTRL = 2` 失效颜色缓存 → (3) 写 `FB_CONFIG` 触发 Z 与 Hi-Z 清零（若需清颜色显存，辅以 `MEM_FILL` 或后端清零）。
  - 支持 `MEM_DATA`（`0x71`）/ `MEM_FILL`（`0x44`）路径，便于无 CPU 仿真脚本直接上传纹理/调色板与清屏。

### 1.2 统一 VRAM 内存接口（与 `pico_gs_core_top.sv` / `sram_arbiter.sv` / `mock_vram.hpp` 严格一致）

| 信号 | 方向 | 位宽 | 语义 |
| --- | --- | ---: | --- |
| `mem_req` / `mem_ready` | out / in | 1 | 请求在 `mem_req && mem_ready` 当拍被接收（单笔在途）；接收后核心拉低 `mem_req`（`mem_req = arb_mem_req && !mem_admitted`）直至本笔事务退休 |
| `mem_we` | out | 1 | `0`=读，`1`=写 |
| `mem_addr` | out | 24 | **16-bit 半字槽索引地址**（与上游 `sram_arbiter` 与 `mock_vram.hpp` 一致；见下方分端口步长约定） |
| `mem_burst_len` | out | 8 | `0`=32 位单次访问（占 `addr` 与 `addr+1` 两个 16-bit 槽）；`>0`=16-bit 突发拍数（颜色/Z=16 拍，纹理索引=8 拍，调色板≤32 拍，`MEM_DATA`=4 拍，`MEM_FILL`≤32 拍） |
| `mem_burst_col_step2` | out | 1 | **分端口步长标志**：`1` 表示第 `i` 拍访问 `mem_addr + 2*i`（端口 1 颜色、端口 2 Z、`MEM_FILL`）；`0` 表示第 `i` 拍访问 `mem_addr + i`（端口 3 纹理/调色板读、`MEM_DATA` 上传） |
| `mem_burst_cancel` | out | 1 | 独立核心固定 `ALLOW_BURST_PREEMPTION=0`，恒为 `0`，不中途打断突发 |
| `mem_wdata` / `mem_rdata` | out / in | 32 | 单次 32 位读写数据（`mem_burst_len==0`） |
| `mem_burst_wdata` / `mem_burst_wdata_req` | out / in | 16 / 1 | 写突发数据与推进脉冲；后端在接收后的每个写拍（除末拍 `beat == len-1` 外）拉高 `mem_burst_wdata_req` |
| `mem_rdata_16` / `mem_burst_data_valid` | in | 16 / 1 | 读突发返回数据与有效脉冲（允许拍间任意间隙，无返回端反压） |
| `mem_ack` / `mem_burst_done` | in | 1 | **退休信号**：`mem_burst_len == 0` 由单拍 `mem_ack` 退休；`mem_burst_len > 0` 由末拍完成后的单拍 `mem_burst_done` 退休 |

> **Task 03 适配注记**：Task 03 若对外暴露统一字节地址 AXI/BRAM 后端，须在核心与后端之间的适配器层按 `mem_burst_col_step2` 明确转换 16-bit 槽索引与步长，或重构 `sram_arbiter` 端口地址映射。

---

## 2. 定点、深度与 Tile 布局约定

- **屏幕坐标**：命令总线为 **Q12.4**，光栅器取 `[13:4]` 作为无符号整数像素坐标（Gate B 要求预裁剪的非负屏幕坐标，10 位像素范围）。
- **透视与纹理坐标**：
  - `S = U/W`、`T = V/W` 与还原后 UV 为有符号 **Q4.12**。
  - `Q = 1/W` 在 `raster_recip_q.sv` 中实际编码为**无符号 UQ1.15**（`16'h8000 = 1.0`，正交投影常量取 `16'h8000`；注意部分上游早期单测注释仍写 Q4.12，以 `raster_recip_q.sv` 实测数据通路为准）。
- **深度格式与比较**：16 位无符号 **Reverse-Z**（远平面清零值 `0x0000`，近平面 `0xFFFF`）。逐像素深度比较函数由 `RENDER_MODE[15:13]` 可编程配置（`RENDER_MODE[4:2]` 分别控制颜色写、Z 写与 Z 测试使能；Gate A/C 场景配置为 `GEQUAL = 3'b011`，等深时后提交片元覆盖先提交片元）。**Hi-Z 约束**：光栅器 Hi-Z 拒绝谓词在 Z 测试使能时固定按 Reverse-Z（`fragment_Z[15:7] < min_z`）判定，不随 `RENDER_MODE[15:13]` 切换；Task 03 若使用非 Reverse-Z 比较函数，须确保不使用不兼容的 Hi-Z 拒绝假设。
- **颜色与 Tile 布局**：内部颜色计算为 Q4.7，颜色缓存存储 **RGB565**；每个 4×4 tile 含 16 个 16-bit 像素（行优先）：
  - `tile_idx = ((y >> 2) << (width_log2 - 2)) | (x >> 2)`
  - `pixel_idx = ((y & 3) << 2) | (x & 3)`

---

## 3. Task 03 必须继承的假设与风险边界

1. **Tag RAM 与 Dither 替换**：`zbuf_tag_bram` 与 `color_tile_tag_bram` 已去除 ECP5 `PDPW16KD`，统一采用 `(* ram_style = "distributed" *)` 32×9 同步读模板（每实例 8 LUTRAM + 9 FF，0 BRAM）；`dither.sv` 已改为纯组合 4×4 Bayer 查找表消除 Vivado 2020.2 综合忽略 `initial` 数组的告警。
2. **非抢占突发**：`sram_arbiter` 在独立核心配置 `ALLOW_BURST_PREEMPTION=0`，Task 03 接入 BRAM/Scanout 仲裁时须以有界突发（≤32 拍）满足扫描服务时限，不得在突发中间丢弃缓存拍。
3. **Z 缓存 Flush 补丁**：`zbuf_tile_cache.sv` 已修复 `flush_at_last` 位宽截断问题（`SET_BITS'(NUM_SETS - 1)`），Task 03 翻页前应依赖 `FB_CACHE_CTRL[0]` 刷写并等待 `flush_done`。
4. **OOC 时序定位**：`xc7a200tfbg676-1` 50 MHz OOC 综合仅代表独立像素核心模块级综合估算，不代表整机含 LoongArch SoC + BRAM 后端后的布局布线收敛。
5. **RGB332 板级适配**：当前核心保持内部 RGB565 写回以维持上游 golden 逐位一致性；Task 03 在片内 320×240 BRAM 后端及扫描适配器中实现 RGB565→RGB332 量化/抖动。
