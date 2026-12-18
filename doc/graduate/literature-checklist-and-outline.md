# 毕业设计开题三合一：文献核对表与章节大纲

- **中文题目**：面向 FPGA 的自适应三角形光栅化与像素写入架构设计
- **英文题目**：Design of an Adaptive Triangle Rasterization and Pixel Write Architecture for FPGAs
- **关联 Issue**：`Elespeed/Electrix-3D#9`（含补充评论：GPU 系统自主搭建纳入毕设正式工作量）
- **模板入口**：`doc/graduate/zju-isee-latex-1.0.0/main.tex`（`isee3in1.cls`，XeLaTeX + `gbt7714-numerical` + `chapterbib`）

---

## 一、文献核对表（14/14 篇本地 PDF 原文核验）

| 序号 | BibTeX Key | 作者与年份 | 题名 | 刊物 / 会议与页码 / DOI | 语言 / 近5年 | 本地核验结论与核心贡献 |
|---:|---|---|---|---|---|---|
| 1 | `pineda1988parallel` | Pineda (1988) | A Parallel Algorithm for Polygon Rasterization | *ACM SIGGRAPH Computer Graphics*, 22(4): 17–20 | 外文 / 经典 | 提出线性边函数与增量/并行多边形覆盖测试，奠定硬件并行光栅化基础；讨论逐行与中心增量遍历及插值。 |
| 2 | `greene1996hierarchical` | Greene (1996) | Hierarchical Polygon Tiling with Coverage Masks | *Proc. SIGGRAPH '96*, pp. 65–74 | 外文 / 经典 | 提出基于覆盖掩码的分层多边形分块（inside/outside/intersecting 三态分类），结合层次 Z 缓冲；注意其前端可见性排序假设。 |
| 3 | `olano1997triangle` | Olano, Greer (1997) | Triangle Scan Conversion using 2D Homogeneous Coordinates | *Proc. Graphics Hardware '97*, pp. 89–95 | 外文 / 经典 | 在二维齐次坐标系中直接构造边函数与透视插值，免去几何拆分裁剪，setup 仅需一次面积倒数运算。 |
| 4 | `mccormack2000tiled` | McCormack, McNamara (2000) | Tiled Polygon Traversal Using Half-Plane Edge Functions | *Proc. Graphics Hardware '00*, pp. 15–21, DOI `10.2312/EGGH/EGGH00/015-021` | 外文 / 经典 | 将半空间边函数扩展为矩形分块（Tile）遍历，改善帧缓冲页局部性与纹理缓存命中率。 |
| 5 | `akenine2003masses` | Akenine-Möller, Ström (2003) | Graphics for the Masses: A Hardware Rasterization Architecture for Mobile Phones | *ACM TOG*, 22(3): 801–808 | 外文 / 经典 | 面向资源与功耗受限移动平台提出低开销多重采样、纹理压缩与基于扫描线的深度剔除，聚焦外部存储带宽节省。 |
| 6 | `park2003effective` | Park, Lee, Kim, Han, Yang (2003) | An Effective Pixel Rasterization Pipeline Architecture for 3D Rendering Processors | *IEEE TC*, 52(11): 1501–1508, DOI `10.1109/TC.2003.1244948` | 外文 / 经典 | 提出纹理映射前后的双阶段深度测试与预取像素流水线，减少无效像素访问并将像素缓存缺失惩罚显著降低。 |
| 7 | `huang2008fpga` | 黄锐, 付宇卓, 赵峰 (2008) | 基于FPGA的三角形光栅化模块 | 《计算机工程》, 34(22): 242–244 | 中文 / 国内 | 在 Xilinx Virtex-2P XC2VP30 上实现裁剪与填充一体化的解耦扫描/采样模块；边长 5 像素等边三角形约 2500 ns。 |
| 8 | `guo2009hardware` | 郭安泰, 郭立, 杨毅, 吴思 (2009) | 一种图形光栅的硬件实现算法 | 《中国图象图形学报》, 14(1): 176–182 | 中文 / 国内 | 结合 4×4 像素块半空间法线极值优化（12 次边函数减至 3 次）、Zigzag 扫描、重心插值与 4 子区透视校正；XC2VP30 上 60.87 MHz、2666 LUT、23 乘法器。 |
| 9 | `laine2011high` | Laine, Karras (2011) | High-Performance Software Rasterization on GPUs | *Proc. HPG '11*, pp. 79–88 | 外文 / 经典 | 在 GPU 上构建 Bin/Coarse/Fine 三级软件光栅化流水线，严格满足图形 API 顺序与无裂缝（顶左规则）约束。 |
| 10 | `tine2021vortex` | Tine, Elsabbagh, Yalamarthy, Kim (2021) | Vortex: Extending the RISC-V ISA for GPGPU and 3D-Graphics | *Proc. MICRO '21*, pp. 754–766, DOI `10.1145/3466752.3480128` | 外文 / 2021（不计近5年） | 提出面向 GPGPU 与 3D 图形的最小化 RISC-V ISA 扩展及开源 FPGA 软 GPU 平台（Stratix 10 可扩展至 32 核、200 MHz）。 |
| 11 | `xue2022tile` | Xue, Ai, Wang (2022) | Tile-based multiple parallel triangle rasterization algorithm implemented in FPGA | *J. Phys.: Conf. Ser.*, 2253: 012015, DOI `10.1088/1742-6596/2253/1/012015` | 外文（国内团队） / **近5年** | 提出基于 8×4 Tile 与中间 Y 顶点上下左右多向并行中点遍历的 FPGA 光栅器（XC7Z100 上 200 MHz）；许可 CC BY 3.0。 |
| 12 | `tine2023skybox` | Tine, Saxena, Srivatsan, Simpson, Alzammar, Cooper, Kim (2023) | Skybox: Open-Source Graphic Rendering on Programmable RISC-V GPUs | *Proc. ASPLOS '23*, Vol. 3, pp. 616–630, DOI `10.1145/3582016.3582024` | 外文 / **近5年** | 基于 Vortex 构建可编程 RISC-V GPU 开源软硬件混合图形流水线，在固定功能与可编程单元之间权衡面积与性能；许可 CC BY 4.0。 |
| 13 | `tomas2024libra` | Tomás, Aragón, Parcerisa, González (2024) | LIBRA: Memory Bandwidth- and Locality-Aware Parallel Tile Rendering | *Proc. MICRO '24*, pp. 1058–1072, DOI `10.1109/MICRO61859.2024.00081` | 外文 / **近5年** | 指出光栅化占每帧 GPU 时间约 88%，提出并行 Tile 渲染与帧间相关性感知的局部性调度，缓解多核并行引发的访存拥塞。 |
| 14 | `schutz2026curast` | Schütz, Lipp, Kristmann, Wimmer (2026) | CuRast: Cuda-Based Software Rasterization for Billions of Triangles | *Computer Graphics Forum*, 45(4): e70538, DOI `10.1111/cgf.70538`（本地为作者版 `arXiv:2604.21749v2`） | 外文 / **近5年** | 提出面向小/中/大三角形的三阶段自适应软件光栅化管线（Stage 1 直接微三角形光栅、Stage 2/3 分级处理中大三角形）；局限于稠密不透明网格与 CUDA GPU，不可直接与 FPGA 性能横比。 |

- **统计校验**：文献综述共引用 **14 篇**（≥11 篇），外文文献 **12 篇**（≥5 篇），近 5 年（2022–2026）文献 **4 篇**（≥3 篇，不含 2021 年文献）。
- **外文翻译选文决策**：
  - 首先核验首选 #11（`xue2022tile`，CC BY 3.0），其正文实际英文词数仅约 1,450 词（不含页眉、图框文字、表格与参考文献），忠实直译中文正文仅约 2,400–2,700 字，**不满足 ≥3,500 中文字符要求**，且严禁扩写凑字。
  - 按 Issue #9 顺位切换至 **#14（`schutz2026curast`，`CuRast: Cuda-Based Software Rasterization for Billions of Triangles`）** 的本地作者预印本（`arXiv:2604.21749v2`，2026 年 4 月 24 日，对应 *Computer Graphics Forum* 2026, 45(4): e70538），主题直接聚焦小/中/大三角形三阶段自适应光栅化，全文忠实翻译中文正文将远超 3,500 字符。原 PDF 不推入公开 Git，仅留本地通过相对路径附入学校提交 PDF；同时在回复中说明 #12（`tine2023skybox`，CC BY 4.0）可作为显式 CC-BY 许可备选供导师确认。

---

## 二、三合一章节大纲

### 第一部分：文献综述（`contents/01_Review.tex`，目标 4,500–5,200 中文字符）
1. **引言与研究背景**：嵌入式/资源受限 FPGA 图形渲染流水线面临的无效候选像素计算、几何尺度分化与片上/片外存储带宽压力；三角形覆盖数学基础（半空间边函数、重心坐标与顶左填充规则）。
2. **面向 FPGA 的 GPU 体系结构与系统背景**：开源 FPGA GPU 平台（Vortex、Skybox）与嵌入式固定功能/软硬件混合架构的发展脉络；主机接口、命令调度、片上 BRAM 显存映射、深度缓存与跨时钟显示扫描在 FPGA 图形系统中的制约关系。
3. **国内外三角形光栅化与像素写入研究现状**：
   - 3.1 经典遍历算法与边函数演进（扫描线、Pineda 边函数包围盒、Olano 齐次坐标、国内黄锐解耦扫描与郭安泰 4×4 极值+Zigzag）。
   - 3.2 分层分块覆盖与高并行光栅化（Greene 三态覆盖掩码、McCormack 分块遍历、Laine/Karras 三级软件管线、Xue 多向并行中点 Tile 遍历）。
   - 3.3 动态路径选择、像素流水线与存储局部性协同（Akenine-Möller 移动带宽优化、Park 双阶段深度测试与预取、LIBRA 带宽/局部性感知 Tile 调度、CuRast 小/中/大三阶段自适应光栅；附综合对比表，明确不同平台不可直接横比）。
   - 3.4 现有研究的不足与本课题切入点（说明各单一技术已存在，分析小/中/大/狭长几何与片上 BRAM 物理写路径联合优化的工程空白；简述神经/学习型渲染背景并说明不以深度学习为本课题核心）。
4. **研究展望与小结**。

### 第二部分：开题报告（`contents/02_Report.tex`，目标 5,000–5,800 中文字符）
1. **问题提出的背景**：
   - 1.1 背景介绍（FPGA 平台 3D 图形子系统与光栅化瓶颈，明确区分本课题核心研究问题与旧 Scene Controller 方案）。
   - 1.2 本研究的目的和意义（面向 FPGA 的 GPU 子系统自主构建 + 自适应光栅化与 Span/像素写入协同优化的双重工程与学术价值）。
2. **论文的主要内容和技术路线**：
   - 2.1 主要研究内容（四层架构）：
     1. 面向 FPGA 的 GPU 子系统构建与 SoC 集成（架构选型、Pico-GS MIT 核心移植适配、CPU 无关 AXI4-Lite 主机接口、命令 FIFO、BRAM 显存映射、双缓冲/Z16、跨时钟显示扫描与自动化帧验证）；
     2. 几何特征感知的自适应三角形光栅化与三态分层覆盖架构；
     3. 覆盖掩码转 Span 与物理地址感知的像素写入合并机制（明确几何 full coverage ≠ 深度通过、不跨行/不跨物理不连续块合并、BRAM 宽写与未来 DDR burst 区分）；
     4. 公平对照实验、消融评估（B0–B4）与整机 SoC 集成/上板评估。
   - 2.2 技术路线（GPU 系统搭建 + 自适应光栅/Span 核心改造 + 综合/SoC 验证三条主线，附清晰架构流程说明）。
   - 2.3 可行性分析与已完成阶段性工作（如实交代 Task 01–03 阶段性成果与边界：Pico-GS MIT 来源与自主构建子系统的区分、10/10 仿真与 XC7A200T OOC 综合数据及 OOC≠板测、SoC 尚未集成的限制；分析技术难点与替代方案）。
3. **研究计划进度安排及预期目标**：
   - 3.1 进度安排（采用相对周序表并标注待按学校校历确认）。
   - 3.2 预期目标与量化评估指标（明确标明“预期目标/待预实验确定”，不虚构已达成数值）。

### 第三部分：外文翻译与外文原文（`contents/03_Translate.tex` & `contents/04_TransOriginal.tex`）
- 翻译篇目：*CuRast: Cuda-Based Software Rasterization for Billions of Triangles*（Markus Schütz, Lukas Lipp, Elias Kristmann, Michael Wimmer, TU Wien, `arXiv:2604.21749v2`, 2026; *Computer Graphics Forum* 2026, 45(4): e70538）。
- 完整保留题名、作者、单位、出处、DOI、许可说明、摘要、第 1–7 节完整忠实译文（公式、关键表格与段落严格对应原文）。
- `04_TransOriginal.tex` 通过相对路径指向本地 PDF（`../ref_essay/A tile/CuRast_Cuda-Based Software Rasterization for Billions of Triangles.pdf`），不将原文 PDF 推入公开 Git。
