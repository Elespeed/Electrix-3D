# GPU 与 SoC 边界及后续任务 DAG

Issue #6 · `electrix-3d/gpu-rearchitecture/upstream-gpu-selection` · Task 01 架构草案

## 1. 架构概览与分层

```mermaid
flowchart TD
    LA["当前主机 · OpenLA500 / LoongArch32R SoC"]
    RV["后续主机 · LiteX + VexRiscv"]
    IF["CPU 无关入口 · AXI4-Lite / AXI4 从口 · MMIO · 命令 FIFO · 状态与 IRQ"]
    SIM["无 CPU 仿真 · 命令流驱动 · 帧与 Z 导出 · golden 对照"]
    GPU["固定功能 GPU · 光栅化 / Hi-Z / Early-Z / Z 与颜色 tile cache / 纹理 / 颜色合成 / 抖动"]
    VRAM["统一 VRAM 端口 · 读写突发与 tile 请求应答 · 扫描优先 QoS"]
    BRAM["片内 BRAM · 320×240 首选 / 400×300 候选"]
    SRAM["双异步 SRAM · ExtRAM / BaseRAM"]
    DDR["未来 DDR · AXI4 VRAM Master"]
    VM["仿真 VRAM 模型 · 同一请求应答契约"]
    VIDEO["板级视频适配 · 像素域 CDC FIFO · RGB565 到 RGB332 量化/抖动 · 视频时序"]
    PINS["RGB332 · video_red/green/blue/hsync/vsync/de/clk"]
    LA --> IF
    RV --> IF
    SIM --> IF
    IF --> GPU
    GPU <--> VRAM
    VRAM <--> BRAM
    VRAM <--> SRAM
    VRAM <--> DDR
    VRAM <--> VM
    VM --> SIM
    VRAM --> VIDEO
    VIDEO --> PINS
```

- **主机边界（GPU-01）**。驱动提交顶点、绘制、清屏和翻页命令。主机软件承担顶点变换、裁剪和透视或正交投影，再提交屏幕空间顶点和插值所需属性。先冻结定点和舍入规则再写驱动。固定功能顶点单元留待后续评估。
- **核心边界（GPU-02）**。择取并适配 MIT 许可的 `londey/pico-gs`，固定提交 `07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`。复用候选为 `rasterizer`（setup、edge walk、deriv、attr_accum、recip_area、recip_q、Hi-Z）、`early_z`、`zbuf_tile_cache`、`color_tile_cache`、`pixel_pipeline`、`color_combiner`、`dither` 与 `texture_sampler`。保留 MIT 声明和逐文件来源记录。
- **平台边界（GPU-03）**。Scene Controller、SketchBook、GRU、SK3D 均在新核心依赖图之外。板级包装负责时钟、复位、地址译码和视频引脚。驱动命令语义不依赖 CPU ISA 或板级显存类型。
- **许可边界**。RasterIX 固定于 `3e2ee5aa`，GPL-3.0-or-later，仅作为隔离的只读架构参考，禁止复制代码。

### 已有证据与移植风险

| 项目 | Task 01 已知结果 | 后续门槛 |
| --- | --- | --- |
| 光栅器综合 | Vivado 2020.2 在 `xc7a200tfbg676-1` 对 12 个未修改 SV 文件 OOC 综合通过。8,459 LUT（6.28%）、4,607 FF（1.71%）、8 RAMB36E1（2.19%）、11 DSP48E1（1.49%）。 | 全像素流水线 OOC 资源与时序由 Task 02 实测，整 SoC 由 Task 04 实测。 |
| ECP5 硬原语 | 审计仅发现 3 个文件。`pll_core.sv` 的 `EHXPLLL` 由板级 Xilinx `clk_pll` 取代。`zbuf_tag_bram.sv` 与 `color_tile_tag_bram.sv` 各含 `PDPW16KD`。 | 用可综合推断或 `RAMB18E1` 替换两处 32×9 SDP tag RAM，核对读延迟和同址碰撞语义，解除已知综合阻塞。 |
| Hi-Z | `tb_rasterizer.sv` 61/62 通过。用例 `15a` 期望 0 个片元，实际 41 个。 | 保留原失败证据，定位根因后重跑原用例及 Hi-Z 正反向回归。 |
| 帧级对照 | 原生深度帧测试在 C++20 `<format>` 编译处阻塞。Rust 参考模型本轮也未运行。 | 修复 harness 或升级其工具链，实际运行深度及纹理 golden 对照，记录可复现结果。 |

PoC 与板级依据见[原生 PoC 报告](../evidence/native-poc-report.md)、[上游选型](../research/upstream-gpu-selection.md)和 [SoC BRAM 审计](../research/soc-bram-audit.md)。

## 2. 接口契约与带宽瓶颈

以下是 Task 03 要冻结的接口语义。寄存器偏移、字段位宽、时钟和 FIFO 深度由对应任务依据测试与资源报告确定。

### 2.1 MMIO 与命令 FIFO（GPU-04）

| 信号组 | 方向 | 契约 |
| --- | --- | --- |
| AXI4-Lite / AXI4 从口 | 主机 ↔ GPU | 读地址/读数据、写地址/写数据/写响应独立握手。寄存器支持字节使能，非法地址或不支持的访问返回总线错误。 |
| `VERTEX` / `DRAW` | 主机 → GPU | `VERTEX` 暂存屏幕坐标、深度、颜色、纹理属性及透视所需量。提交 `DRAW` 时原子快照顶点与绘制状态，按 FIFO 顺序执行。 |
| `CLEAR` / `PRESENT` | 主机 → GPU | 清屏仅作用于渲染页和对应 Z。翻页须等先前绘制结束、脏 tile 写回且 VRAM 确认提交，再于帧边界交换前后页。 |
| `cmd_valid/ready/payload` | 解码器 → 核心 | 握手一次接收一条完整命令。满队列反压，已接收命令不得被覆盖。仿真可驱动同一解码后的命令入口。 |
| `STATUS` / `IRQ_*` | GPU ↔ 主机 | 暴露可用队列空间、忙闲、最近完成序号和错误。提供完成/错误黏滞位、IRQ 屏蔽及写 1 清除。接收完成与渲染或翻页完成分别可见。 |

- 提交寄存器最后写入。驱动按平台 MMIO 顺序规则确保此前参数写入可见。
- 复位清除未完成命令和中断状态。使能扫描前由驱动或初始化流程建立有效前页。

### 2.2 VRAM 后端端口（GPU-05）

| 信号组 | 方向 | 契约 |
| --- | --- | --- |
| `req_valid/ready, op, addr, len, id, client` | GPU/扫描 → 后端 | 统一字节地址，长度以拍计。tile 缓存在端口前拆成对齐突发。客户区分扫描、颜色、Z 和纹理；请求被反压时保持稳定。 |
| `w_valid/ready, data, strb, last` | GPU → 后端 | 数据按请求顺序发送，以字节掩码选择有效写入。后端保持掩码语义，必要时在后端内部完成 RMW。 |
| `rsp_valid/ready, id, data, last, status` | 后端 → 客户 | 读返回数据及末拍标志。写返回完成或错误。写完成后，对同址的新读取须可见；同一 ID 内保序。 |
| `scan_urgent` / 仲裁 | 扫描 → 后端 | 低水位触发扫描优先。限制不可抢占突发长度，并跟踪扫描服务的最坏等待；有余量时服务渲染，持续超载时记录错误。 |

- 扫描只读前页，GPU 只写后页。页交换须等旧前页的在途读取退出以及旧页预取数据排空或失效。
- 以扫描端可用像素数除以活动段像素消费率估算剩余服务时间。仲裁等待、首拍延迟及跨域开销之和须低于该时间，并为后续突发保留余量。
- tile 回写或后端 RMW 必须保护同址更新。双口 BRAM 的跨端口同址冲突同样由调用约束或仲裁消除。
- 纹理、颜色和 Z 各有独立区域及 stride。后端处理物理端口、掩码和等待，核心只依赖上述契约。

### 2.3 Scanout 与板级视频端口（GPU-06）

| 信号组 | 方向 | 契约 |
| --- | --- | --- |
| `front_base, stride, width, height, format, present_seq` | GPU → 扫描 | 只有帧边界能锁存新页配置。跨时钟传递使用握手，避免多位配置撕裂。 |
| `pixel_valid/ready, pixel_data` | VRAM 预取 → 视频域 | 按行顺序填充异步 CDC FIFO。以水位控制突发读取，按像素时钟和既有视频时序持续消费可见像素。 |
| `underflow` | 视频 → 状态 | 欠载输出约定填充值并记录黏滞错误。HSYNC、VSYNC、DE 和像素时钟继续按时序输出。 |
| `video_red[2:0]` / `video_green[2:0]` / `video_blue[1:0]` | 视频 → 板卡 | RGB332 直接输出。RGB565 存储时由视频适配器按像素坐标抖动或量化，并对齐 `video_hsync/vsync/de/clk`。 |

- 初期两页均存 RGB332，因此 RGB565 内部结果在颜色写入适配器量化。若颜色合成读取目的颜色，读回扩展和写回舍入须进入 golden 规则。
- 以后采用 RGB565 显存时移至扫描适配器量化，现有板级引脚仍为 RGB332。

### 2.4 无 CPU 仿真入口（GPU-07）

| 信号组或产物 | 流向 | 契约 |
| --- | --- | --- |
| 命令驱动与状态 | Verilator harness ↔ GPU | 驱动 `cmd_*` 并消费完成/错误信息。另走 MMIO 适配器验证寄存器快照、反压和 IRQ。全程无需启动 CPU。 |
| 虚拟 VRAM 及 BRAM 后端 | DUT ↔ 仿真 | 同一 VRAM 契约。虚拟模型提供确定性初始化和可配置等待/反压；同一参考场景再走真实 BRAM RTL。 |
| 颜色帧、Z dump、CRC / diff | DUT → 对照程序 | 在指定帧提交后导出，记录格式、stride、定点和量化规则。先比 CRC，再以像素或 Z 差异定位首个不同坐标。 |
| 测试向量与超时 | 对照程序 → 结果 | 覆盖遮挡与绘制顺序、透视纹理、清屏/翻页、VRAM 反压及扫描欠载。记录提交、工具、seed、帧数和 PASS/FAIL/BLOCKED。 |

### 2.5 容量与仲裁

板级基线为 `origin/main` @ `b14fed9`，目标器件 `xc7a200tfbg676-1`（FBG676、365 BRAM36、740 DSP48E1、134,600 LUT）。系统输入时钟 50 MHz。OpenLA500 经 `AxiCrossbar_2x8.v` 及 `axi2sram_sp_external.v` 接外部 SRAM。两片异步 SRAM 接口各为 32 位数据、20 位字地址（对应单组接口 4 MiB 寻址上限，实际板载芯片容量待 BOM 确认）。板上没有 DDR 引脚或控制器。`fpga/constraints/soc.xdc` 约束 8 位并行 RGB332。

| 配置 | 双颜色页 + 单 Z16 逻辑容量 | 后端及规划预算 |
| --- | ---: | --- |
| 320×240 RGB332 | 307,200 B | 首上板。物理映射下颜色 38 块 + Z16 38 块 = **76 BRAM36**（20.8%，规划留余按约 80 块 / 21.9% 计）。 |
| 400×300 RGB332 | 480,000 B | 次选。物理映射下颜色 60 块 + Z16 59 块 = **119 BRAM36**（32.6%，规划留余按约 120 块 / 32.9% 计）。待 Task 04 取得整机分层实测再决策。 |
| 640×480 RGB565 | 1,843,200 B | 外部 VRAM 目标。Task 05 以 DDR 验收，双 SRAM 仅在带宽分析通过后考虑。 |

预算按物理宽深映射留余量，仅计颜色和 Z。320×240 方案预留其余约 285 BRAM36 供 CPU/ROM/cache、纹理、核心 tile cache 和 FIFO 等使用。现有 SoC 分层 BRAM 实测为 `unknown`，仓库无相应 Vivado `.rpt`。最终余量取自 Task 04 分层报告。

- **计算口径**。扫描有效数据率为宽 × 高 × 帧率 × 颜色字节数。以 60 Hz 举例，三档分别为 4.608、7.200、36.864 MB/s。FIFO 按活动段峰值像素率和最坏无服务间隔定深度，预算计入突发对齐损耗及跨域余量。
- **渲染需求**。按 Z 读写、颜色读写、纹理读取和清屏分别计数。若 RGB332 目标上的一个通过深度测试片元触发 Z 读写和一次颜色写，净载荷为 5 B；需目的颜色读取则为 6 B。实际后端流量取决于 tile 命中、回写、突发对齐与掩码 RMW。
- **BRAM**。首版采用片内显存，优先给扫描独立读口或独立前页 bank。用 BRAM 实测时钟、端口位宽及端口冲突核算供给，同时测试渲染峰值下 FIFO 最低水位。
- **双异步 SRAM**。按 bank 测量控制器稳态读写周期、读写换向及 CPU 竞争。每片理想有效载荷上限为 `4 × 控制器时钟 / 每字服务周期` B/s；两片能否叠加取决于并发路径。RGB332 子字更新优先用有效字节掩码；缺少掩码支持时须计整字读加整字写并锁住同址事务。扫描优先、有界突发，必要时拆分扫描与渲染热点。Task 04 可测量，启用前须验证最坏等待和 CPU 可用带宽。
- **DDR**。Task 05 将统一端口映射到 AXI4 Master。对齐并合并 tile 回写与扫描读，用 FIFO 及未完成事务覆盖刷新、行切换等延迟。基于实测同时报告持续带宽、最坏扫描服务间隔、欠载和 CPU 竞争。640×480 能力由目标板验收。

## 3. `gpu-rearchitecture` 后续任务 DAG

```mermaid
flowchart LR
    T01["Task 01 · upstream-gpu-selection"]
    T02["Task 02 · gpu-core-port"]
    T03["Task 03 · gpu-std-if-and-frame-verif"]
    T04["Task 04 · loongarch-soc-integration"]
    T05["Task 05 · riscv-ddr-platform-migration"]
    T01 --> T02
    T02 --> T03
    T03 --> T04
    T04 -->|验收关闭后才启动| T05
```

| Task ID | 依赖 | 入口门槛 | 退出条件与证据 | 验证层级 |
| --- | --- | --- | --- | --- |
| 02 `gpu-core-port` | 01 | 选型与许可审核完成，冻结上游 SHA 和 PoC 复现输入。 | 两个 32×9 tag RAM 置换并通过兼容性测试。定位 `15a` 根因并通过回归。修复 C++20 harness 并实际完成深度/纹理 golden 对照。取得 Vivado 2020.2 的 XC7A200T 全像素流水线 OOC 资源和时序报告。 | L1 构建冒烟、L2 模块/原生帧级回归与 OOC 综合。 |
| 03 `gpu-std-if-and-frame-verif` | 02 | 核心回归通过，接入时钟及延迟假设有据可查。 | 冻结 CPU 无关 AXI/MMIO、命令、统一 VRAM 及扫描契约，实现 320×240 BRAM 后端。无 CPU 验证逐像素 Z、透视纹理三角形、清屏、翻页、反压和中断；帧 CRC / 图像 diff 与 Z 对照通过。 | L1 接口冒烟、L2 协议与确定性帧级回归。 |
| 04 `loongarch-soc-integration` | 03 | 接口冻结，无 CPU 回归和 BRAM 后端通过。 | 以替代包装接入 `soc_top_sketch` 的 SoC 边界，复用 PLL、UART、SRAM 控制器及 RGB332 引脚。WSL 构建最小 C 驱动 demo，验证绘制/清屏/翻页。取得 `xc7a200tfbg676-1` 分层利用率和实现时序报告，并验收 320×240 扫描。 | L1 固件冒烟、L2 SoC 定向回归、实现报告与板级冒烟，收口按影响范围决定 L3。 |
| 05 `riscv-ddr-platform-migration` | 04 | Task 04 已验收关闭，具备目标板与 DDR 验证环境。 | LiteX + VexRiscv 复用命令与驱动语义，启用 DDR AXI4 VRAM Master。验证 640×480 双页 RGB565 + Z16、显示翻页、并发压力和时序，记录 DDR 吞吐量及扫描欠载结果。 | L1 平台启动、L2 AXI/DDR 与帧级定向回归、目标板压力验证，收口按影响范围决定 L3。 |

Task 04 验收记录须给出使用的器件、时钟约束、分层 RAMB36/RAMB18 用量、最差时序裕量及扫描欠载计数，供 Task 05 继承接口和测试向量。

Task 04 与 Task 05 严格串行.Task 05 只在 Task 04 验收关闭后启动。各任务通过 VeriLantern 保存冻结版本、测试命令、环境、结果及证据引用，明确区分已执行、失败与阻塞。

## 4. Task 01 范围约束

- Task 01 交付选型、审计、最小 PoC 证据、边界草案及依赖关系。
- Task 01 不实现完整新 GPU，不迁移 CPU，不删除旧图形代码，不执行 `main_integration`。
- 本草案的 BRAM 与带宽预算是后续验收输入。全像素流水线综合、帧级 golden 和 SoC 实测按上述任务门槛关闭。
