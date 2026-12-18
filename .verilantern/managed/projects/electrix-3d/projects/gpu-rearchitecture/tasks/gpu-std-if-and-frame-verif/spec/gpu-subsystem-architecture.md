# GPU 子系统架构冻结规范

任务 `gpu-std-if-and-frame-verif`（Issue #8），适用 Gate A-3 至 A-5、Gate B 和 Gate C。集成基线候选为 `b4ab56942e2d23da470109a8d3ee6becfddbe775`。核心上游为 MIT `pico-gs@07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`。本规范定义待实现及待验收的契约，历史 OOC 数字仅用于预算。依据为本任务 [Prompt](../prompt.md)、[Task 02 核心接口](../../gpu-core-port/spec/pico-gs-core-interface-and-contract.md)、[Task 01 SoC 审计](../../upstream-gpu-selection/research/soc-bram-audit.md) 及下述 RTL。

## VRAM-01　地址、区域与坐标

可见窗口为 320×240，逻辑表面为 512×256，`fb_width_log2=9`、`fb_height_log2=8`。颜色和 Z 的 4×4 tile 内为像素行优先。两级 tile cache 的 `tile_byte_addr` 名称沿用上游，**该值到达 `mem_addr[23:0]` 后按 16 位半字槽编号解释**。令原生 tile 号为 `t=(y>>2)*128+(x>>2)`，像素偏移为 `p=((y&3)<<2)|(x&3)`，则 `slot=(base_field[14:0]<<9)+(t<<5)+(p<<1)`。基址字段 bit 15 禁用，基本对齐 512 槽，以下表面区域额外按 `0x40000` 槽对齐。通用槽字节地址为 `byte_addr=2*slot`，用 25 位或更宽计算，解码前不截断。

| 后端区域 | 槽半开区间 | 基址字段 | 有效物理容量 |
|---|---|---|---|
| 颜色页 0 | `[0x000000,0x040000)` | `FB_CONFIG` 颜色 `0x0000` | 76,800 RGB565 |
| 颜色页 1 | `[0x040000,0x080000)` | 若直连核心地址公式，颜色字段为 `0x0200` | 76,800 RGB565 |
| 单 Z16 平面 | `[0x080000,0x0C0000)` | `FB_CONFIG` 深度 `0x0400` | 76,800 Z16 |
| 纹理索引区 | `[0x0C0000,0x0C8000)` | `TEX0_CFG[47:32]=0x0C00` 对应区首 | 64 KiB |
| 调色板源区 0 | `[0x0C8000,0x0C8800)` | `PALETTE0[15:0]=0x0C80` | 4 KiB |
| 调色板源区 1 | `[0x0C8800,0x0C9000)` | `PALETTE1[15:0]=0x0C88` | 4 KiB |

`FB_CONFIG(0x40)` 固定写 `64'h0000_0089_0400_0000`，位域 `[39:36]=8, [35:32]=9, [31:16]=0x0400, [15:0]=0`，其余零。核心颜色窗口固定为页 0 地址区。子系统在握手前只对该窗口的合法颜色请求做页重定位，`slot_backend=slot_core+(back_page<<18)`。后端使用表内物理窗口解码，事务接收时锁存有效物理页，原始核心页 1 槽请求按越界处理。这样翻页可以保留单 Z 平面，同时核心颜色 tag 在翻页前由控制器失效。原始 `FB_CONFIG` 写仅由内部控制器产生。

逐拍映射规则如下。以至少 25 位计算 `a_i=mem_addr+i*step`，其中 `step=2` 对应 `mem_burst_col_step2=1`，否则为 1。物理颜色/Z 区域选定后，令 `d=a_i-base_slot`，`tx=d[11:5]`，`ty=d[17:12]`，`p=d[4:1]`。有效条件是 step2、`d[0]=0`、`tx<80`、`ty<60`。可见存储为 `T=80*ty+tx`（0…4799）及 `q=(T<<4)|p`（17 位，0…76799）。色/Z RAM 内部采用 32 位配对字，`physical_bram_addr=q>>1`，`lane=q[0]`，0 对应 `[15:0]`，1 对应 `[31:16]`，本地物理字节偏移为 `2*q`。地图同时消除水平/垂直填充 tile 和每像素一个空槽。索引与调色板共享紧密 32 位 bank，`q=a_i-0x0C0000`，`physical_bram_addr=q>>1`，`lane=q[0]`，仅接受 step1。该类无 `tx,ty,p`。

校验向量用各表面 `base_slot` 加偏移表示。x=319、y=3 为 `0x09FE → q=1279`，x=0、y=4 为 `0x1000 → q=1280`，x=319、y=239 为 `0x3B9FE → q=76799`，`0x0A00`（tx=80）和 `0x3C000`（ty=60）读零、弃写且无错误。每笔传输在入队时固定其起始区域。使用完整地址预检尾拍，越过起始区域、24 位回绕、表面奇槽、错误步长、访问未分配区及访问当前前页的渲染端请求均整笔抑制副作用，返回零并正常退休，同时置 `VRAM_FAULT`。不可见区域裁剪逐拍处理。32 位单次访问规定为 step1、偶数起始槽且两个槽同属一个纹理或调色板子区，低半字对应较低槽。合法的核心 16 拍 tile 事务从 `d[4:0]=0` 开始。

主机顶点按核心 `X[15:0],Y[31:16],Z[47:32],Q[63:48]` 编码，XY 为 Q12.4。提交写 `0x06/07/08` 时检查无符号原始 `X<512*16,Y<256*16`，从而防止核心取 `[13:4]` 时坐标绕回。带负坐标或跨逻辑边界的几何由主机预裁剪并重插值。逻辑范围内超出可见区的片元在后端自然裁剪。独立核心的 `FB_CONTROL` scissor 输出悬空，本版不向主机提供 scissor。

### VRAM-02　纹理及上传位域

核心 `texture_uv_coord` 先计算 apparent 坐标，再取 `u_idx=u_wrapped>>1, v_idx=v_wrapped>>1`，象限为 `{v_wrapped[0],u_wrapped[0]}`。`TEX0_CFG(0x10)` bit 0 为使能，`[11:8]/[15:12]` 为 apparent W/H log2，`[17:16]/[19:18]` 为 U/V wrap，bit 24 选择片内 palette slot，`[47:32]` 为 512 **字节**单位（起始槽 `field<<8`）。使能时限制两个 log2 均为 1…9，基址与计算后窗口完全落在纹理索引区，高位禁止截断。定义 `bx=max(1,2^(W-3)), by=max(1,2^(H-3))`（负指数时取 1），所需 `16*bx*by` 字节。索引存储为 4×4 block 顺序，块内行优先。字节偏移 `16*((v_idx>>2)*bx+(u_idx>>2))+4*(v_idx&3)+(u_idx&3)`，低地址在半字低字节。8 拍 step1 读 16 字节。256×256 **索引**对应 apparent 512×512，占完整 64 KiB。

每个 palette 源区含 256 个索引，每索引四象限，每象限一个 RGBA8888 字（内存顺序 R/G/B/A，先 R/G 槽，再 B/A 槽），偏移为 `4*(4*index+quadrant)` 字节。写 `PALETTE0/1(0x12/13)` 的 `[15:0]` 为起始槽右移 8 位，bit 16 为装载触发，其余为零。使用表内各自固定源区，按核心 2048 半字及每段最多 32 拍装入。加载器将源字节 c 转为 UQ1.7，公式为 `(c+c[7])>>1`，片内输出字位域为 `[31:24]=R,[23:16]=G,[15:8]=B,[7:0]=A`。修改源区后重新装载，修改索引数据后重写 `TEX0_CFG` 触发索引 cache 失效，再绘制。GPU 初始化后由主机先上传再启用/装载所用资源。

`MEM_ADDR(0x70)` 单位为 64 位双字，随后 `MEM_DATA(0x71)` 写值的 `[16*i+:16]` 按 4 拍 step1 写入槽 `4*MEM_ADDR+i`，核心指针递增一。包装层在执行时维护同序指针镜像，检查双字全在纹理/调色板的某个子区，执行成功才推进地址。无合法指针时上传命令执行失败。原生 `MEM_FILL(0x44)` 由 `[22:0]<<1` 产生偶数槽，`[39:24]` 为值、`[59:40]` 为半字拍数，实际为 step2，bit 23 不进地址。主机使用本规范物理 CLEAR 操作，原生 MEM_FILL 和 PERF_TIMESTAMP 写不开放。核心 `MEM_DATA` 读在此接口不可用。

## MEM-01　颜色格式、BRAM 预算与端口

采用方案 A，RGB565 双页。GPU 的目标色读取和写回保持 RGB565 位值，目的颜色参与核心 combiner/alpha 混合时没有显存量化误差。扫描出口固定 `rgb332={rgb565[15:13],rgb565[10:8],rgb565[4:3]}`，显示转换无额外抖动，独立参考模型使用同一高位截断。核心原有写入 dither 仍由 `RENDER_MODE[10]` 选择，位精确参考模型须与场景配置一致。

| 项目 | 按 RAMB36E1 实际模式估算 | A RGB565 | B RGB332 |
|---|---|---:|---:|
| 颜色每页 RGB565 | 76,800×16，`ceil(76800/2048)=38`，或 38,400 配对字按 `1024×36` | 38 | — |
| 颜色每页 RGB332 | 76,800×8，`ceil(76800/4096)=19`，或 38,400 配对字按 `2048×18` | — | 19 |
| 双颜色页 | 每页独立，无容量合并 | 76 | 38 |
| 单 Z16 | 38,400 配对字，`ceil(38400/1024)=38` | 38 | 38 |
| 64 KiB 参考工作区 | 16,384×32 按 `1024×36` | 16 | 16 |
| 核心 OOC ＋扫描行缓冲预算 | 13.5（历史核心）＋预留 2 | 15.5 | 15.5 |
| 64 KiB 比较口径 | `/365` | 145.5（39.9%） | 107.5（29.5%） |
| **冻结工作区 72 KiB** | 64 KiB 索引 ＋ 两个 4 KiB 调色板，18,432×32 计 18 块 | **147.5（40.4%）** | **109.5（30.0%）** |

参考口径 A 留 219.5 块（60.1%），冻结容量后留 217.5 块（59.6%）用于 SoC 和实现余量。64 KiB 只有在索引区少于 64 KiB 时才能容纳独立调色板。两方案每颜色页均需一个 GPU R/W 端口和一个专用扫描读端口，B 节省块数而不减端口数。B 若采用写时高位截断并读时位复制（3→5 `{r,r[2:1]}`，3→6 `{g,g}`，2→5 `{b,b,b[1]}`），同一 RGB332 码会合并多个不同 RGB565 目标色，混合结果与核心 RGB565 golden 可能不同。预算采用 [AMD UG473 的 RAMB36E1 深宽与字节写模式](https://docs.amd.com/r/en-US/ug473_7Series_Memory_Resources)，以 `RAMB36E1 + 0.5*RAMB18E1` 汇总。SoC 分层占用需在 Task 04 实测。配对后的色/Z 末块各有 512 个未映射 32 位字。命令 FIFO 用 FF/LUTRAM，实际核心、外围占用及推断碎片由 Gate C 分层综合核验。

## DEPTH-01　Reverse-Z、比较与 Hi-Z

`early_z.sv` 实现无符号 Z16。0 为远、65535 为近。通过条件如下，`s` 为片元值、`d` 为缓存目标值。`raster_hiz_meta.sv` 保存 9 位 tile 最小深度，`raster_edge_walk.sv` 的固定拒绝谓词为 `min_z!=9'h1FF && out_z[15:7]<min_z`，`9'h1FF` 为 fast-clear 哨兵。

| `z_compare[2:0]` | 函数 | 当候选 Z 确为被拒范围的上界且 min 元数据保守时，与固定拒绝谓词兼容 | 主机 `z_test=1` 时 |
|---|---|---|---|
| 000 | LESS，s<d | 否 | 拒绝 |
| 001 | LEQUAL，s≤d | 否 | 拒绝 |
| 010 | EQUAL，s=d | 是，严格小于最小值不可能相等 | 接受 |
| 011 | GEQUAL，s≥d | 是，等深保留 | 接受，场景默认 |
| 100 | GREATER，s>d | 是 | 接受 |
| 101 | NOTEQUAL，s≠d | 否 | 拒绝 |
| 110 | ALWAYS | 否，early Z 自身旁路仍会被光栅器拒绝挡住 | 拒绝 |
| 111 | NEVER | 是，逐像素本就全拒绝 | 接受 |

**整块安全门控**：当前 `EW_HIZ_TEST` 在拒绝时令 `px/py=3,3` 跳过整个 tile，输入却是 `out_z`，未见跨 tile 片元的保守最大 Z 计算。斜率变化时首点深度不能代表其余片元。Gate B 在 `pico_gs_core_top` 增加默认开启的编译参数 `parameter bit ENABLE_HIZ_REJECT = 1'b1`，子系统实例显式设 0，仅把连接到 `u_rasterizer.z_test_en` 的信号改为 `ENABLE_HIZ_REJECT && mode_z_test`。保留 `RENDER_MODE` 逐像素比较路径、元数据写反馈和 fast-clear 链路。即使 `GEQUAL/GREATER` 也走逐像素路径，允许 Z 梯度和任意覆盖顺序。拒绝规则使用 `RENDER_MODE(0x30)[2]=z_test,[3]=z_write,[4]=color_write,[15:13]=z_compare`，`[0]=GOURAUD` 主机写 1。测试关闭时八种编码均可写且比较旁路。测试开启且模式被拒时 COMMIT 返回 `SLVERR`，置 `BAD_Z_MODE`，不入队且不改变先前模式。禁止用 `z_test=0` 代替硬件门控来处理被拒深度模式。现有独立核心和六项单元目标使用原默认行为。

## CTL-01　初始化、CLEAR、FLUSH 与 PRESENT

- **初始化**。复位后前页 0、后页 1、序号和事件为 0，视频时序恢复后输出黑屏。后台并行清两颜色页及 Z 每 bank 地址 0…38399；待硬件 sweep、内部固定 `FB_CONFIG` 和核心重新 idle 后置 `INIT_DONE`。在下一可用帧边界启用实际取数，初始化及未启用前的黑屏不计欠载。初始化期间提交返回 `SLVERR` 并置错误位。纹理物理内容须由主机加载。
- **缓存装订**。颜色 cache 的 `FB_CACHE_CTRL=2` 会失效并将 16,384 个 tile 标记为未初始化，现有首次 miss 会从零填回，覆盖保留页或非零清屏的真实数据。新增默认开启的 `parameter bit COLOR_LAZY_ZERO = 1'b1` 参数，由核心顶层传给 `color_tile_cache`。子系统实例关掉此参数，使有效 `uninit_flag=0`，所有 miss 从 BRAM 回填，保留缓存失效及原 sweep 完成握手。新参数默认开启用于 Task 02 原路径。Z lazy-zero 机制保留。
- **FLUSH**。内部写 `FB_CACHE_CTRL(0x45)=1`，等待核心 `flush_done` 且后端空闲，确保颜色、Z 两级 cache 及最后一笔实际 BRAM 写完成。即使绘制结束，主机也应先等待 FLUSH 再采集颜色和 Z。原生写 2 只失效颜色，不影响 Z，写 3 非法。失效完成由内部命令接受之后的 `idle` 返回确认。
- **CLEAR**。支持单条清后页颜色、清 Z 或并行清两者。先等核心 idle，执行并确认联合 flush。若清色，颜色失效后才写物理后页，RGB565 清屏值由命令快照给定。若清 Z，在后端 sweep 启动时提交固定 `FB_CONFIG`，让 Z cache 失效和逻辑 lazy-zero 与 Hi-Z fast-clear 同步启动。物理 Z 清始终写 `32'h0`。Hi-Z fast-clear 为 512 核心拍，Z flags 实际 sweep 16,384 核心拍。物理每拍写 2 像素，每 bank 38,400 拍，50 MHz 时为 0.768 ms，另计等待 flush、颜色失效及控制开销。所有要求的物理末拍及核心重新 idle 后才报告 `clear_done`，期间无后继命令提交至核心。逻辑零值与物理 dump 无条件一致，包括从未访问的 tile。跨帧标准流程为 CLEAR（依场景明确清色/Z）→绘制→PRESENT。单 Z 平面随渲染保留，PRESENT 自身保留 Z。
- **PRESENT**。严格按队列执行，等待 GPU idle、联合 flush 完成、颜色失效完成，然后向像素域发送待呈现物理页（当前后页）。从 flush 开始冻结后继命令执行。扫描在结束旧帧有效区后停止旧页发读并排空旧读及行队列，达到释放条件后于像素域下一可用帧边界原子更新 `front_page`。像素侧确认带新页返回核心域后，核心域更新 `back_page=!front_page`、`frame_seq++` 和 `PRESENT_DONE`，才允许后继命令执行。翻页无需重写核心 `FB_CONFIG`，因此无需清 Z。未提交 CLEAR_COLOR 的后页保留上次物理内容，可继续作目标色读回。

## AXI-01　AXI4-Lite 与命令执行

从机与 GPU 共用 `core_clk=50 MHz`，小端 32 位读写，顶层端口采用 `s_axi_awaddr[31:0],s_axi_awprot[2:0],s_axi_awvalid,s_axi_awready`，`s_axi_wdata[31:0],s_axi_wstrb[3:0],s_axi_wvalid,s_axi_wready`，`s_axi_bresp[1:0],s_axi_bvalid,s_axi_bready`，`s_axi_araddr[31:0],s_axi_arprot[2:0],s_axi_arvalid,s_axi_arready`，`s_axi_rdata[31:0],s_axi_rresp[1:0],s_axi_rvalid,s_axi_rready`。系统互连向模块传递 MMIO 局部字节偏移，严格比较完整地址，4 KiB aperture 内只接受表中对齐偏移。PROT 接收并忽略。读写可并行，单读响应槽、单写响应槽，AW 和 W 各有独立一项缓冲。两者齐备且 B 槽可用时完成写副作用，整笔只执行一次。VALID 及响应载荷在背压时保持。错误返回 `SLVERR=2'b10`，合法为 `OKAY=2'b00`；读错误数据清零。同拍读写同一寄存器时读返回边沿前值。W1C 同拍新事件优先。

命令 FIFO 深度 16，记录包含 4 位 OP、1 位 RAW_RW、7 位索引、64 位数据和 32 位序号，共 108 位，严格顺序，执行器另有一条在途槽，状态寄存器的 level 只计 FIFO。每个 staging 字维护 4 位自上次成功 COMMIT 后的字节写入图，写入由 WSTRB 累积。成功 COMMIT 原子快照两个数据字、操作和序号，并清除 staging 有效位图，数据寄存器值保留供读回。失败保留 staging 值和位图，允许修正或重试。FIFO 满判定用执行写边沿前的 level，同拍 pop 也报告满。不同主机线程需串行化完整 staging＋COMMIT 序列。

| 偏移 | 名称 | 访问 | 位域和含义 |
|---|---|---|---|
| 0x00 | VERSION | RO | `0x00010000`（ABI 1.0） |
| 0x04 | CAPS | RO | `[7:0]=16` FIFO 深度，bits 8 RGB565、9 RGB332、10 双页、11 Z16、12 CLEAR、13 双时钟扫描，均 1 |
| 0x08 | STATUS | RO | bit 0 INIT_DONE，1 BUSY，2 IDLE，3 FIFO_FULL，4 PRESENT_PENDING（进入帧握手后），5 FRONT_PAGE（核心域确认值），6 DIAG_BUSY，`[12:8]` FIFO_LEVEL |
| 0x0C | ERROR_STATUS | RW1C | bit 0 BAD_MMIO，1 FIFO_FULL，2 BAD_CMD，3 BAD_Z_MODE，4 CORE_ERROR，5 VRAM_FAULT，6 NOT_READY；其它读 0 |
| 0x10/14 | CMD_DATA_LO/HI | RW | staging 对应 `[31:0]/[63:32]` |
| 0x18 | CMD_COMMIT | WO | `[6:0]` 核心寄存器索引，bit 7 RAW_RW（0 写、1 读），`[11:8]` OP，`[31:12]=0` |
| 0x1C | ACCEPT_SEQ | RO | 最近一次成功快照入队的序号 |
| 0x20 | CMD_SEQ | RO | 最近退休命令序号，包含入队后执行失败的命令 |
| 0x24 | DRAW_SEQ | RO | 最近成功完成的绘制对应命令序号 |
| 0x28 | FLUSH_SEQ | RO | 最近显式 FLUSH 成功命令序号 |
| 0x2C | CLEAR_SEQ | RO | 最近 CLEAR 成功命令序号 |
| 0x30 | FRAME_SEQ | RO | 成功呈现次数 |
| 0x34 | PRESENT_SEQ | RO | 最近 PRESENT 成功命令序号 |
| 0x38/3C | CMD_READ_LO/HI | RO | 最近成功核心寄存器读的 64 位结果 |
| 0x40 | CMD_READ_SEQ | RO | 对应 CMD_READ 数据的命令序号 |
| 0x44 | IRQ_STATUS | RW1C | bit 0 DRAW_DONE，1 FLUSH_DONE，2 PRESENT_DONE，3 CLEAR_DONE，4 ERROR，5 UNDERFLOW，6 CMD_RETIRED |
| 0x48 | IRQ_ENABLE | RW | 与 IRQ_STATUS 位对齐，`irq=|(IRQ_ENABLE & IRQ_STATUS)` |
| 0x4C | UNDERFLOW_CNT | RO | DIAG_SNAPSHOT 所锁存的累计缺失输出像素数 |
| 0x50 | MAX_SCAN_LATENCY | RO | DIAG_SNAPSHOT 所锁存的最大行服务延迟，单位像素拍 |
| 0x54 | FIFO_MIN_LEVEL | RO | DIAG_SNAPSHOT 所锁存的最低完整行水位，0…2；初始化值 2 |
| 0x58 | DIAG_SNAPSHOT | WO | bit 0 写 1 请求一致性诊断快照，其余零；忙时写请求返回 SLVERR 并置 BAD_MMIO |
| 0x5C | EXEC_ERR_SEQ | RO | 最近入队后执行失败的命令序号 |
| 0x60 | EXEC_ERR_CODE | RO | 对应 EXEC_ERR_SEQ，值为 ERROR_STATUS 定义的位掩码 |

RO 写、WO 读、保留地址、非对齐访问置 BAD_MMIO；所有已定义状态的保留位读零。RW 和 RW1C 仅更新 WSTRB 指定字节，未知位无副作用。COMMIT 和 DIAG_SNAPSHOT 要求 WSTRB=`4'b1111`。BUSY 表示初始化、队列非空、执行器在途、核心非 idle 或显存忙，IDLE 为其反。ERROR_STATUS 和 IRQ_STATUS 独立 W1C，发生错误的事件直接置 IRQ_STATUS[4]，不因 ERROR_STATUS 仍有历史错误而持续重置 IRQ 位。序号 32 位自然回绕，从 1 开始。一次动作可同时报告动作完成及 CMD_RETIRED。

| OP | 操作 | 参数校验 |
|---|---|---|
| 0 | RAW | RAW 写要求两字全有效。RAW 读只使用索引，数据 staging 忽略 |
| 1 | FLUSH | COMMIT[7:0]=0，数据 staging 忽略 |
| 2 | PRESENT | COMMIT[7:0]=0，数据 staging 忽略 |
| 3 | CLEAR | COMMIT[7:0]=0，两字全有效， DATA[0]=清色、[1]=清 Z，至少选一；[31:16]=RGB565 清色值；[63:32]、[15:2] 为零 |
| 4…15 | 保留 | 返回 SLVERR，置 BAD_CMD |

RAW 写白名单为 `00,01,06,07,08,10,12,13,18,19,30,31,32,70,71`（十六进制）。RAW 读白名单为 `00,01,10,18,19,30,31,32,40,70,7F`。固定绑定、原生 cache 控制、scissor、显示寄存器、MEM_FILL 和 timestamp 均由白名单挡住；驱动使用封装操作。静态命令字段、顶点、纹理区域、调色板和深度模式在 COMMIT 检查。同笔错误按 BAD_MMIO → NOT_READY → BAD_CMD → BAD_Z_MODE → FIFO_FULL 优先，只置首个。依赖执行状态的检查（如上传指针）在出队执行时做，失败项更新 EXEC_ERR_SEQ/CODE、ERROR_STATUS、CMD_SEQ 和 IRQ；错误操作无后继内部触发。检测到非预期核心错误或后端故障时记录该命令失败，等待已接收事务安全退休，报告错误而非动作成功。故障前已完成的写 beat 保持有效。

核心侧 `cmd_valid/cmd_ready` 采样 `cmd_rw[0:0],cmd_addr[6:0],cmd_wdata[63:0]`，背压时保持稳定。握手后至少跨一拍观察 `cmd_error`、`cmd_rvalid/cmd_rdata[63:0]`，或等待核心重新 idle；KICK 必须等 `draw_done` 和 idle，含退化绘制。读结果数据与 CMD_READ_SEQ 同拍锁存；状态型 RAW 写等其真实活动退休（含调色板加载或上传），FLUSH/PRESENT/CLEAR 以 CTL-01 完成条件为准。内部 FLUSH 产生的核心 `flush_done` 只供执行器使用。由被主机提交的显式 FLUSH 单独更新 FLUSH_SEQ 和 FLUSH_DONE。

`sdk/software/bsp/include/gpu_regs.h` 提供所有字节偏移、位掩码、OP、字段 pack 宏及 32 位 MMIO 回调/屏障接口（平台负责 device 顺序）。驱动顺序为初始化等待 → 串行 staging（低后高）→ 写 COMMIT 前 I/O 写屏障 → 读 ACCEPT_SEQ/ERROR_STATUS 核对接收 → 按命令类型等 CMD_SEQ 及需要的动作序号，检查执行错误。序号比较按模 2³² 且观察间隔小于 2³¹，执行依赖结果的调用在下一条可能覆盖该结果的读或错误操作前消费结果。无 AXI BRESP 直接可读的平台用错误位和 ACCEPT_SEQ 区分失败，各错误 W1C 后再归因。IRQ W1C 循环结合序号处理合并的边沿事件。最小 API 为 `gpu_submit_raw`、`gpu_read_core`、`gpu_clear`、`gpu_flush`、`gpu_present` 及 `gpu_wait_seq`，由调用方提供超时。CPU 运行时接口不向应用映射物理显存。

## BUS-01　真实 BRAM 后端时序

后端在 `mem_req && mem_ready` 的 `core_clk` 上升沿锁存 `mem_addr[23:0],mem_we,mem_wdata[31:0],mem_burst_len[7:0],mem_burst_col_step2`。每次最多一笔在途，`mem_ready` 表示可接收，退休边沿后才可接收下一笔。内部设置一拍请求锁存/预检，同步 BRAM 读预算为发起后 1～2 个核心周期（包含输出/选 bank 寄存）。前页扫描用每页独立的第二端口，GPU/clear 使用该页第一个端口，两个端口仅能在各自所有权下使能。Z、纹理只需本域一个读写端口，清零走独占写模式。

- `len=0` 走完整 32 位配对字，读数据用 `mem_rdata[31:0]`；写的四个字节全更新。数据有效或写真正提交后用一拍 `mem_ack` 退休。核心此边界无写掩码引脚；AXI WSTRB 只作用于 MMIO。后端字节使能来自访问类型，32 位为 1111，16 位低/高半字为 0011/1100，裁剪/拒绝为 0000。
- `len=1…32` 走 16 位 burst，读返回用 `mem_burst_data_valid` 和 `mem_rdata_16[15:0]`，可插空且对端无返回背压。写每拍只在采样 `mem_burst_wdata[15:0]` 后推进，除末拍外每个实际消费拍同时脉冲 `mem_burst_wdata_req`，包含被裁剪或错误吸收的拍。第 0 拍可在请求握手后直接采样，无需先发推进脉冲。末拍后独立一拍 `mem_burst_done`。读末拍同理。核心固定 `mem_burst_cancel=0`，禁止抢占。异常长 burst 按原 len 吸收和返回，报错并退休。
- 同址连续写→读必须读出已退休的最新字节，靠单笔在途和同步写后再发下一笔实现。不能依赖 BRAM 跨端口碰撞的 READ_FIRST/WRITE_FIRST 行为。清屏只在核心停止出新请求且后端 idle 时启动，先等待当前请求尾拍真正落盘。调试导出通过仿真 monitor 在 FLUSH/CLEAR 完成后读取物理 bank，取 `q` 逆变换并转换为可见行优先顺序。

## VID-01　扫描、帧边界与跨时钟

`gpu_subsystem_top` 接收 `core_clk, pixel_clk, rst_n`，输出 `irq` 和 `video_red[2:0],video_green[2:0],video_blue[1:0],video_hsync,video_vsync,video_de,video_clk`，`video_clk=pixel_clk`。核心域 50 MHz、像素域标称 25.0 MHz。采用 800×525 总时序，实际刷新率 `25,000,000/(800*525)=59.5238 Hz`（640×480 的 60 Hz 档）。精确 60.000 Hz 同总时序需 25.2 MHz，首版保持 25.0 MHz 可同源二分频。帧周期 16.8 ms。复位统一异步断言，两域各用两级同步释放；FIFO 指针、邮箱和带外状态同批复位；两侧同步确认释放后允许跨域事务。

| 计数器 | 有效区间 | 同步低脉冲 | 总长 |
|---|---|---|---:|
| h | [0,640) | [656,752) | 800 |
| v | [33,513) | [523,525) | 525 |

该垂直坐标将 33 行 back porch 放在帧开头，保留 10 行 front porch 与 2 行同步。定义帧边界为计数回卷至 `h=0,v=0`，仅此边沿可提交新 front page。有效区 `x=h>>1, y=(v-33)>>1`，相同源像素横纵各输出两次。RAM 读与 `video_de, hsync, vsync` 同步流水对齐，所有像素信号等延时。消隐及故障填充 RGB332 均为 `8'h00`，同步与计数不因欠载暂停。

### VID-02　行 FIFO、端口服务和所有权

扫描生产器在核心域，使用前页的专用读端口按 `y,x` 发起 `q=16*(80*(y>>2)+(x>>2))+4*(y&3)+(x&3)` 的读取。可按一个 32 位读取得两相邻 RGB565 像素，同一地址留对齐检查，依顺序量化成 RGB332。写入 2 槽的**完整行 FIFO**，每槽 320 字节，存储地址 `slot*512+x`。也可每核心拍取一个像素以简化生产器，冻结的性能下限为在 FIFO 有行信用时连续至少一像素/核心拍，行启动及读取流水开销不超过 16 核心拍。每个槽保存对应逻辑行号 `y[7:0]`，数据与标签先写完，再发布行指针。像素域在每对输出行的首个有效像素前锁存是否存在对应完整行，重复读取该槽两次，至第二行结束才释放。首像素预读安排在上一行水平消隐或通过统一输出寄存延时对齐。任何时候只写空槽、只读已发布槽，维持稳定直到消费确认。

同源配置由外部给出 50/25 MHz 同源时钟，仍可复用同一个双时钟 FIFO 实现。独立像素时钟配置使用双时钟 BRAM 和 2 位二进制/Gray 行指针（1 位位置、1 位回卷），指针双触发同步，比较满/空前不使用未经同步的对侧指针。发布后的行标签随槽稳定，接收域在同步发布后采样。每槽可用一个同步读 SDP 切片，或两槽合用一块 1024 深的 BRAM 配数据与标签旁路，预算 1–2 个 RAMB36。两种配置均使用带确认的 CDC 邮箱传递帧描述符和关闭确认，源保持 payload 到确认，接收端仅在同步事件后取样。异步实现约束包括 `ASYNC_REG`、Gray 总线位间偏斜/最大延迟及明确跨域例外，同源生成时钟由集成约束声明。禁止在活动显示时单侧复位 FIFO 指针。

每帧交接顺序如下。

1. 像素计数到 `h=0,v=513` 时结束旧帧取数生命周期，释放正在占用的行槽，发 CLOSE，且开始丢弃还未显示的旧行。核心见 CLOSE 后停止新发旧页读，等 BRAM 读与正在发布的行结束，取消未发布的半行并回 CLOSED。CLOSED 后写指针稳定，像素域等同步指针可见且 FIFO 排空，形成安全释放条件。行槽释放甚至在注入欠载时仍持续执行。
2. 像素域在 `h=0,v=0` 采样已同步的 PRESENT 请求。旧扫描端满足释放条件时可交换前后页并通过返回帧描述符确认本次呈现。若请求来晚，留待下次边界。旧页尚在关闭时也留待下一边界，当前帧以黑色填充并按欠载统计。已经成功交换的边界结果保持到核心收到确认。
3. 每个可安全启动的边界向核心生产器发 OPEN 帧描述符（物理页、是否换页），生产器从行 0 开始。核心域见带换页的 OPEN 后才可让后继渲染使用旧前页。正常每帧一轮 CLOSE/OPEN，两邮箱在各自 ack 前禁止覆盖。像素侧收到晚行时，按行号丢弃已过期项，未来行保留供对应行消费。因此一次缺行不会让像素永久错位。行号可跨帧复用，由 CLOSE、排空、OPEN 顺序防止旧行进入新帧。
4. 正常行信用返回后到下一行发布可见的服务上界为 200 像素拍（50/25 MHz 标称条件，含同步及流水裕量），两输出行消费 1600 像素拍，首行预取窗口 26,400 像素拍。常态测试须按实际扫描相位核验该上界。生产带宽不等待 GPU burst，诊断测量仅在目标行未发布且存在生产信用时开始。即使同周期内渲染另页并清 Z，也不占用扫描端口。

像素域在已启用的有效显示区逐个缺失输出像素累加 `UNDERFLOW_CNT`（32 位饱和）；若逻辑行未按时准备好，两个输出行均填黑。每个出现欠载的帧，在其第一缺失像素推进一次 Gray 编码事件计数，核心域检测同步计数变化后置 IRQ_STATUS[5]，同帧多个缺失像素合并为一个 IRQ 事件。诊断 `MAX_SCAN_LATENCY` 计一次带生产信用的行服务开始至整行可消费的像素域拍数，像素域在 OPEN 或释放行而产生一项新补充义务时计时，若目标行已准备则该项为 0。只统计可消费的有效逻辑行，窗口结束时仍欠缺的项目以已等待拍数更新最大值。`FIFO_MIN_LEVEL` 在各有效逻辑行开始取当时可见的完整行数（含本次要消费的行）。DIAG_SNAPSHOT 用请求/确认邮箱在同一像素域边沿锁存三计数器，并原子拷贝到核心域影子寄存器；主机等待 STATUS.DIAG_BUSY=0 后读影子。计数器自复位统计，清 IRQ 不改统计值。

## BUILD-01　模块路径、filelist 与时钟域

```text
core_clk / core_rst_n
  AXI4-Lite -> gpu_axi_lite_if -> gpu_cmd_fifo -> gpu_subsystem_top 的执行器
                                                  | cmd / ready / done
                                            pico_gs_core_top
                                                  | VRAM 半字槽协议 + 页重定位
                                            gpu_vram_bram_backend
                                                  | 颜色专用读口 -> 行 FIFO 写侧
                                                  | 帧邮箱、行 FIFO、诊断邮箱 CDC
pixel_clk / pixel_rst_n                           v
                                            gpu_scanout_top 行 FIFO 读侧
                                            视频计数器、前页、RGB332 输出
```

| Gate B 路径 | 职责 |
|---|---|
| `rtl/gpu_subsystem/gpu_subsystem_top.sv` | AXI 与 GPU 的集成、初始化和命令执行 FSM、页重定位、公开端口 |
| `rtl/gpu_subsystem/gpu_axi_lite_if.sv` | 独立 AXI 通道、寄存器与原子提交、IRQ 及诊断 |
| `rtl/gpu_subsystem/gpu_cmd_fifo.sv` | 16 项命令 FIFO |
| `rtl/gpu_subsystem/gpu_vram_bram_backend.sv` | 区域解码、密集映射、BRAM、逐拍事务、清屏和扫描读口 |
| `rtl/gpu_subsystem/gpu_scanout_top.sv` | 时序、行生产与消费、页切换及诊断 |
| `rtl/gpu_subsystem/gpu_scan_line_fifo.sv` | 两行 BRAM 与 Gray 指针、行所有权 |
| `rtl/gpu_subsystem/gpu_subsystem.f` | 可综合源，先嵌套 `-f rtl/gpu_pico/pico_gs_core.f`，然后 FIFO、AXI、VRAM、扫描行 FIFO、扫描顶层、子系统顶层 |
| `sdk/software/bsp/include/gpu_regs.h` | CPU-neutral C ABI |
| `fpga/vivado/ooc/synth_gpu_subsystem_ooc.tcl`、`fpga/vivado/ooc/gpu_subsystem_ooc.xdc` | 沿用 Vivado 2020.2 核心 OOC 的器件、ROM 初始化和报告入口，补齐双时钟约束 |

核心文件既有端口及 filelist 沿用，Gate B 的两处默认兼容参数见 DEPTH-01 和 CTL-01。核心统一内存口没有请求源 ID 或字节掩码输出，包装层按地址窗口和步长分类。

## VERIF-01　Gate C 执行与验收

验证平台放在 `sim/test/gpu_subsystem/`，分离事务 driver、无侵入 monitor、独立 reference model 和 scoreboard，支持固定 seed 及显式注入。每个新 SystemVerilog 顶层由 `fpga/verilator/filelist/tb_<顶层>.f` 引用子系统 filelist 和测试组件。复用 Task 02 的定点场景、基准对照和上传编码，避免以 DUT dump 生成 golden。以下为 `verilantern.toml` 待增加的最小目标。

| VL 目标 | 顶层和源 | 验收条目 |
|---|---|---|
| `gpu_subsystem_axi` | `gpu_subsystem_axi_tb.sv` | AW/W 两序及间隔，B/R 任意背压，WSTRB 遍历、读写非法地址、FIFO 满、原子快照、不兼容深度拒绝、执行期地址错误、IRQ/W1C 并发事件及序号 |
| `gpu_subsystem_vram` | `gpu_subsystem_vram_tb.sv` | 对真实后端驱动全部事务类型，包括集成核心一般不会发出的 32 位单次访问。首末像素、非幂次行跨度、可见边界、奇槽、越界、尾拍、两半字掩码、同址反复、清屏和双端口隔离 |
| `gpu_subsystem_frame_sync` | `gpu_subsystem_frame_tb.sv` | 同源 2:1 时钟，真实 AXI→核心→BRAM→RGB332 全链路，多帧逐像素 |
| `gpu_subsystem_frame_async` | 同顶层及 filelist，设置 `+ASYNC_CLOCKS` | 独立相位和小偏频，覆盖跨域页确认、背压及强制行生产停顿恢复 |

各目标配置 `top` 为同名测试文件去扩展名、`filelists` 指向相应 testbench 清单、`build_args=["-sv","--timing","-Wall","-Wno-fatal"]`、`reporter="exit_code"`。例程入口为 `vl run gpu_subsystem_frame_sync --config verilantern.toml`。含核心的运行目标沿用 `pico_gs_rasterizer_smoke` 的 `runtime_files` 两个 reciprocal ROM，并按实际用到的 filelist/核心初始化入口补充资源。六项兼容目标保持原有名称 `pico_gs_tag_bram_smoke`、`pico_gs_early_z_smoke`、`pico_gs_zbuf_uninit_smoke`、`pico_gs_color_tile_cache_smoke`、`pico_gs_dither_smoke`、`pico_gs_rasterizer_smoke`，全通过并核对既有 344 项断言检查。

- 至少一个完整 320×240 场景对照所有 76,800 个 RGB565 与 76,800 个 Z16。场景含遮挡、交叉几何、透视纹理和实际目的色混合。覆盖等深、斜率跨 tile 的 Z 反例、可见区边缘、末 tile 与全地址 alias 向量。比较条件为逐位相同，允许依核心定点规则构建 reference model。遇到无法逐位独立复现的输入，须在运行前限定场景参数并记录适用条件。
- 验证换页后保留 Z 的绘制、先清 Z 再稀疏覆盖的多帧、保留页混合、非零清色后首次 miss、前页扫描期间清后页/渲染及同时清 Z。对不可见及未触及 tile 查物理读回，检查 flush/clear 前后及真实最后写拍。
- 点对点比较正常帧每个 640×480 有效 RGB332 样本、2× 重复、sync/de 长度和页标签，断言无撕裂、无欠载。故障测试故意扣留行发布，检查黑色补齐、计数增量精确、IRQ 与恢复后行序正确。记录最坏服务拍数、最低水位、拥塞下吞吐、完整帧周期、数字时钟相位、CRC 及首个差异坐标等机器可判结果。
- Vivado 2020.2 对 `xc7a200tfbg676-1` 的实际 RTL 做 50 MHz 核心与 25 MHz 像素 OOC，记录层级 LUT/FF/RAMB36E1/RAMB18E1/DSP、实际端口模式和深度碎片、关键时序、时钟报告及 CDC。检查每色页第二端口真正独立、写使能推断正确，预算偏离表格须说明。另行记录实现或板级证据的实际取得范围。
- 回执保留 seed、命令、env、源码和基线 SHA、原始结果哈希、测试 PASS/FAIL/BLOCKED 及参考来源。不把 mock 或旧核心结果当真实后端验收。需要受控运行与回执时从固定 VeriLantern 版本的官方入口执行，以当前本地门禁授权及源码作用域为准。
