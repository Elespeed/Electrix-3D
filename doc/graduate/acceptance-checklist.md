# 毕业设计开题三合一验收清单与引文核对报告

- **中文题目**：面向 FPGA 的自适应三角形光栅化与像素写入架构设计
- **英文题目**：Design of an Adaptive Triangle Rasterization and Pixel Write Architecture for FPGAs
- **学生与指导教师信息**：陈麒安（3230106320），23级，电子科学与技术，信息与电子工程学院；指导教师：丁勇；任务书落款日期：2026年12月19日（签名及考核表日期留空手写）
- **关联 Issue**：`Elespeed/Electrix-3D#9`（含补充评论及终轮收口复核意见）
- **模板与编译**：`doc/graduate/zju-isee-latex-1.0.0/main.tex`（`isee3in1.cls`，TeX Live 2025 XeLaTeX + `gbt7714-numerical` + `chapterbib`）

## 1. 正文字数统计（实际口径）

统计口径：剔除 LaTeX 注释、封面/目录、各级标题、公式/代码环境、参考文献块及外文原文 PDF。

| 部分 | 源文件 | 纯正文汉字数 | 含表格汉字数 | 含中文标点正文字符数 | 要求下限 | 判定 |
|---|---|---:|---:|---:|---:|:---:|
| 文献综述 | `contents/01_Review.tex` | **5,558** | 6,103 | 5,978 | ≥ 4,000 | PASS |
| 开题报告 | `contents/02_Report.tex` | **5,012** | 5,671 | 5,439 | ≥ 4,500 | PASS |
| 外文翻译 | `contents/03_Translate.tex` | **8,816** | 9,117 | 9,599 | ≥ 3,500 | PASS |

（注：外文翻译字数不含文末 34 篇原语言参考文献。）

## 2. 参考文献统计与 1:1 核验

- **文献综述**（`refs/01_Review.bib`）：实际引用 **14 篇**（≥ 11），全部对照本地 `doc/graduate/ref_essay/` PDF 原文逐条核验，1:1 对应（0 缺失、0 冗余）。外文 **12 篇**（≥ 5，扣除国内团队英文论文仍有 11 篇），近 5 年（2022–2026）**4 篇**（≥ 3，不含 2021 年 Vortex）。
- **开题报告**（`refs/02_Report.bib`）：实际引用 **12 篇**，1:1 对应（0 缺失、0 冗余）。

## 3. 外文翻译许可核验与章节/图表对照清单

- **版本与权威许可证据**：
  - 原文版本：`arXiv:2604.21749v2 [cs.GR]`（2026-04-24，共 11 页），URL：`https://arxiv.org/abs/2604.21749v2`（对应正式出版 *Computer Graphics Forum*, 2026, 45(4): e70538, DOI `10.1111/cgf.70538`）。
  - 权威许可：`https://arxiv.org/abs/2604.21749` 页面 `<div class="abs-license">` 明确标注为 **Creative Commons Attribution-ShareAlike 4.0 International（CC BY-SA 4.0）**（`https://creativecommons.org/licenses/by-sa/4.0/`）。该许可明确允许在署名并以相同方式共享的前提下制作与公开分发衍生译文；本译文首部已附完整署名与 CC BY-SA 4.0 相同方式共享声明，原 PDF 仅留本地通过相对路径附入学校提交 PDF，不推入公开 Git。
- **章节、图注、表格与参考文献 1:1 对照清单（对照本地 `arXiv:2604.21749v2` 11 页原文）**：

| 原文结构 | 原文页码 | 译文对应位置（`03_Translate.tex`） | 状态 |
|---|---|---|---|
| Title / Authors / Affiliation / Abstract / Fig. 1 | p. 1 | 标题块、CC BY-SA 4.0 声明、摘要、图 1 完整译注 | 完整对应 |
| 1. Introduction | p. 2 | 1 引言 | 完整对应 |
| 2. Related Work (2.1–2.5) | pp. 2–3 | 2 相关工作（2.1–2.5） | 完整对应 |
| 3. Preliminaries (3.1–3.2, Code, Fig. 2) | pp. 3–4 | 3 预备知识（3.1–3.2、代码段、图 2 译注） | 完整对应 |
| 4. Method (4.1–4.6, Eq. 1–3, Code, Fig. 3–4) | pp. 4–7 | 4 方法（4.1–4.6、公式(1)–(2)/索引压缩公式、代码段、图 3–4 译注） | 完整对应 |
| 5. Evaluation (5.1, 5.1.1, 5.1.2, 5.2, Table 1–5, Fig. 5) | pp. 7–10 | 5 实验评估（全部子节、完整 Table 1、完整 26 行 Table 2、独立 Table 3/4/5、图 5 译注） | 完整对应 |
| 6. Conclusion and Future Work / 7. Acknowledgments | p. 10 | 6 结论与未来工作 / 7 致谢 | 完整对应 |
| References (`[BFH10]`–`[WHG84]` 共 34 篇) | pp. 10–11 | 参考文献（保留原文语言，34 篇逐条对应） | 完整对应 |

## 4. 本地编译与逐页 QC 结果

- **最终 PDF 本地路径**：`D:\FPGA\Electrix-3d\doc\graduate\zju-isee-latex-1.0.0\main.pdf`（公开 Git 分支仅提交 `.tex`/`.bib`/清单源文件，不提交第三方 PDF 与编译生成物）。
- **逐页 QC 项**：共 55 页（封面 p.1、指导教师要求页 p.2、目录 p.3、文献综述 pp.4–14、开题报告 pp.15–25、外文翻译 pp.26–43、外文原文 11 页 pp.44–54、考核表 p.55），逐页截图核查无乱码、无表格溢出、无双重编号、签名与考核日期留空。
