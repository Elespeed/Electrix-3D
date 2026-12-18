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
| `cmd_valid` / `cmd_ready` | in / out | 1 | 握手接受单条寄存器读写命令；未就绪时主机保持载荷稳定 |
| `cmd_rw` | in | 1 | `0`=写寄存器，`1`=读寄存器 |
| `cmd_addr` | in | 7 | 寄存器索引（沿用 `register_file.sv` 地址空间） |
| `cmd_wdata` | in | 64 | 写数据 |
| `cmd_rvalid` / `cmd_rdata` | out | 1 / 64 | 读命令接受后下一拍拉高并输出捕获的读数据 |
| `cmd_error` | out | 1 | 访问未支持寄存器时单拍拉高，并抑制解码器副作用 |
| `busy` / `idle` | out | 1 | 管线真空闲（无待发三角形、`rasterizer.drained`、无在途片元、`pixel_pipeline` 与两级缓存空闲、仲裁器空闲）；`busy = !idle` |
| `draw_done` | out | 1 | 单次绘制（含退化三角形）排空完成后单拍脉冲 |
| `flush_done` | out | 1 | `FB_CACHE_CTRL`（`0x45`）触发颜色+Z 刷写并收到末笔提交确认后单拍脉冲 |

- **三角形提交**：按 `VERTEX_NOKICK`（`0x06`）写两顶点 + `VERTEX_KICK_012`（`0x07`）或 `VERTEX_KICK_021`（`0x08`）触发绘制；每顶点复用当前 `COLOR` / `ST0_ST1` 状态。
- **缓存与清屏**：
  - `FB_CACHE_CTRL[0]`：排空后刷写颜色缓存与 Z 缓存并等待末笔 `mem_ack`，随后发 `flush_done`。
  - `FB_CACHE_CTRL[1]`：排空后失效两级缓存并执行 Hi-Z fast-clear（512 拍）。
  - `FB_CONFIG` 写入：重新绑定表面并触发两级缓存未初始化标记清零与 Hi-Z fast-clear。
  - 支持 `MEM_DATA` / `MEM_FILL` 路径，便于无 CPU 仿真脚本直接加载纹理/调色板与清屏。

### 1.2 统一 VRAM 内存接口（核心 ↔ 仿真 VRAM / Task 03 后端）

| 信号 | 方向 | 位宽 | 语义 |
| --- | --- | ---: | --- |
| `mem_req` / `mem_ready` | out / in | 1 | `mem_req` 为电平保持直至 `mem_ack`；后端以 `mem_ready` 接受请求（单笔在途） |
| `mem_we` | out | 1 | `0`=读，`1`=写 |
| `mem_addr` | out | 24 | 统一字节地址（端口 3 纹理/调色板字地址已在顶层左移 1 位归一为字节地址） |
| `mem_burst_len` | out | 8 | `0`=32 位单次访问；`>0`=16 位拍数（颜色/Z=16 拍，纹理索引=8 拍，调色板≤32 拍） |
| `mem_burst_col_step2` | out | 1 | 恒为 `1`，第 `i` 拍对应 `mem_addr + 2*i` |
| `mem_burst_cancel` | out | 1 | 独立核心固定 `ALLOW_BURST_PREEMPTION=0`，不中途打断突发 |
| `mem_wdata` / `mem_rdata` | out / in | 32 | 单次 32 位读写数据 |
| `mem_burst_wdata` / `mem_burst_wdata_req` | out / in | 16 / 1 | 写突发数据与推进脉冲（除末拍外每拍拉高） |
| `mem_rdata_16` / `mem_burst_data_valid` | in | 16 / 1 | 读突发返回数据与有效脉冲（允许拍间间隙） |
| `mem_ack` / `mem_burst_done` | in | 1 | 事务提交确认脉冲（仲裁器以 `mem_ack` 作为事务退休依据） |

---

## 2. 定点、深度与 Tile 布局约定

- **屏幕坐标**：命令总线为 **Q12.4**，光栅器取 `[13:4]` 作为无符号整数像素坐标（Gate B 要求预裁剪的非负屏幕坐标，10 位像素范围）。
- **透视与纹理坐标**：`S=U/W`、`T=V/W` 与还原后 UV 为有符号 **Q4.12**；`Q=1/W` 为无符号 **Q4.12**（`16'h1000 = 1.0`）。
- **深度格式与比较**：16 位无符号 **Reverse-Z**（远平面清零值 `0x0000`，近平面 `0xFFFF`），默认比较规则 `GEQUAL (3'b011)`，等深时后提交片元覆盖先提交片元。
- **颜色与 Tile 布局**：内部颜色计算为 Q4.7，颜色缓存存储 **RGB565**；每个 4×4 tile 占 32 字节（行优先 16×16b）：
  - `tile_idx = ((y >> 2) << (width_log2 - 2)) | (x >> 2)`
  - `pixel_idx = ((y & 3) << 2) | (x & 3)`
  - `byte_addr = base_512B * 512 + 32 * tile_idx + 2 * pixel_idx`

---

## 3. Task 03 必须继承的假设与风险边界

1. **Tag RAM 替换**：`zbuf_tag_bram` 与 `color_tile_tag_bram` 已去除 ECP5 `PDPW16KD`，统一采用 `(* ram_style = "distributed" *)` 32×9 同步读模板（每实例 8 LUTRAM + 9 FF，0 BRAM）；Task 03 不应改回器件硬原语。
2. **端口 3 地址归一化与非抢占突发**：`sram_arbiter` 在独立核心配置 `ALLOW_BURST_PREEMPTION=0`，Task 03 接入 BRAM/Scanout 仲裁时须以有界突发（≤32 拍）满足扫描服务时限，不得在突发中间丢弃缓存拍。
3. **Z 缓存 Flush 补丁**：`zbuf_tile_cache.sv` 已修复 `flush_at_last` 位宽截断问题（`SET_BITS'(NUM_SETS - 1)`），Task 03 翻页前应依赖 `FB_CACHE_CTRL` 刷写并等待 `flush_done`。
4. **OOC 时序定位**：`xc7a200tfbg676-1` 50 MHz OOC 综合 WNS = `+2.135 ns`（约 56 MHz 综合估算），仅代表独立像素核心模块级综合，不代表整机含 LoongArch SoC + BRAM 后端后的布局布线收敛。
5. **RGB332 板级适配**：当前核心保持内部 RGB565 写回以维持上游 golden 逐位一致性；Task 03 在片内 320×240 BRAM 后端及扫描适配器中实现 RGB565→RGB332 量化/抖动。
