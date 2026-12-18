# 毕业设计开题三合一验收清单与引文核对报告

- **中文题目**：面向 FPGA 的自适应三角形光栅化与像素写入架构设计
- **英文题目**：Design of an Adaptive Triangle Rasterization and Pixel Write Architecture for FPGAs
- **关联 Issue**：`Elespeed/Electrix-3D#9`（含补充评论：GPU 系统自主搭建纳入毕设正式工作量）
- **模板与编译**：`doc/graduate/zju-isee-latex-1.0.0/main.tex`（`isee3in1.cls`，TeX Live 2025 XeLaTeX + `gbt7714-numerical` + `chapterbib`）

## 1. 正文字数统计（实际口径）

统计口径：剔除 LaTeX 注释、封面/目录、`\iseepart`/`\subsection`/`\subsubsection`/`\paragraph` 标题、公式环境（`equation`/`verbatim`）、参考文献块及外文原文 PDF，分别统计纯正文汉字数、含表格正文汉字数、含中文标点正文字符数。

| 部分 | 源文件 | 纯正文汉字数 | 含表格汉字数 | 含标点正文字符数 | 要求下限 | 判定 |
|---|---|---:|---:|---:|---:|:---:|
| 文献综述 | `contents/01_Review.tex` | **5,556** | 6,101 | 5,976 | ≥ 4,000 | PASS |
| 开题报告 | `contents/02_Report.tex` | **5,017** | 5,676 | 5,446 | ≥ 4,500 | PASS |
| 外文翻译 | `contents/03_Translate.tex` | **8,365** | 8,452 | 9,079 | ≥ 3,500 | PASS |

## 2. 参考文献统计与 1:1 核验

- **文献综述**（`refs/01_Review.bib`）：实际引用 **14 篇**（≥ 11 篇），全部 14 篇均已对照本地 `doc/graduate/ref_essay/` PDF 原文核验作者、题名、刊物/会议、年份、页码与结论；引用与 BibTeX 条目 1:1 对应（0 缺失、0 冗余）。
  - 外文文献：**12 篇**（≥ 5 篇；含 1 篇国内团队英文论文 `xue2022tile`，即使扣除仍为 11 篇）。
  - 近 5 年（2022–2026）文献：**4 篇**（`xue2022tile` 2022、`tine2023skybox` 2023、`tomas2024libra` 2024、`schutz2026curast` 2026；≥ 3 篇，不含 2021 年 `tine2021vortex`）。
- **开题报告**（`refs/02_Report.bib`）：实际引用 **12 篇**，引用与 BibTeX 条目 1:1 对应（0 缺失、0 冗余）。

## 3. 外文翻译选文与版权合规

- **首选 #11 核验结果**：`xue2022tile`（CC BY 3.0）正文实际英文词数仅约 1,450 词，忠实直译中文正文仅约 2,400–2,700 字，不满足 ≥ 3,500 字符硬要求，故未强行扩写凑字。
- **最终选文（按 Issue #9 顺位）**：#14 `schutz2026curast` — *CuRast: Cuda-Based Software Rasterization for Billions of Triangles*（Markus Schütz, Lukas Lipp, Elias Kristmann, Michael Wimmer, TU Wien; *Computer Graphics Forum* 2026, 45(4): e70538, DOI `10.1111/cgf.70538`；本地依据作者预印本 `arXiv:2604.21749v2`，2026 年 4 月 24 日，全文 12 页忠实翻译）。
- **版权与仓库合规**：原论文 PDF 仅保存于本地 `doc/graduate/ref_essay/`，不推入公开 Git；`contents/04_TransOriginal.tex` 使用相对路径 `\IfFileExists` 在本地编译时自动附入完整 12 页原文，公开仓库仅提交可编辑 `.tex`/`.bib` 源文件与核对清单。若导师/学院要求翻译篇目必须具备显式 CC-BY 许可，可替换为本地已核验的 #12 `tine2023skybox`（ASPLOS 2023，CC BY 4.0）。

## 4. 编译与版式检查

- **本地完整编译**（`D:\FPGA\Electrix-3d\doc\graduate\zju-isee-latex-1.0.0\main.pdf`）：`latexmk -xelatex` 退出码 `0`，共 **52 页**（含封面、任务要求页、目录、文献综述、开题报告、外文翻译、12 页外文原文 PDF、考核表），0 未定义引用/交叉引用、0 缺失字符、0 浮动体超页、0 表格溢出。

## 5. 事实与计划区分核查

- Task 01–03 作为本毕业设计已完成的阶段性工程成果（自主搭建的 FPGA GPU 子系统基线），明确保留 Pico-GS（MIT，`07eaf6c4`）上游来源及移植修改边界；
- Task 03 的 10/10 仿真与 XC7A200T OOC 综合数据均明确标注为既有候选报告且 OOC 不等于整机 P&R 或板测；
- 自适应光栅化与 Span/写合并架构（B2/B3/B4）及 Task 04 LoongArch SoC 集成均明确标注为开题计划与待实施研究，未虚构任何未实测加速比、FPS 或已达成数据。
