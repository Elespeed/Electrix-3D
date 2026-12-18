# 浙江大学信电学院本科毕业论文文献综述和开题报告 LaTeX 模板

模板按 2026 年信电学院《本科生毕业论文（设计）文献综述和开题报告》Word 模板排版，包含封面、指导教师要求、目录、文献综述、开题报告、外文翻译、外文原文和考核表。[查看示例 PDF](main.pdf)

同一格式的 Typst 版本见 [zju-isee-typst](https://github.com/xw-Soleil/zju-isee-typst)。

## 更新记录

**2026-12-15**

- ![Fix][fix] 段落跨页后，下一页首行不再紧贴页眉横线。（感谢 [@JinggHS](https://github.com/JinggHS) 反馈）
- ![New][new] 中文表格新增自适应列 `L`（左对齐）、`C`（居中）和 `R`（右对齐）。（感谢 [@JinggHS](https://github.com/JinggHS) 建议）
- ![Docs][docs] 开题报告的“进度安排”新增三线表示例。

**2026-12-14**

- ![Fix][fix] 任务要求页填入完整日期后，“日”字不再换行。（感谢 Hamalan 反馈）
- ![New][new] 考核表可用 `\EvalDate` 单独设置日期，默认留空供答辩小组手写。

<details>
<summary><strong>旧版模板需要更新哪些文件？</strong></summary>

先备份已填写的内容，再按需合并以下改动。

- **修复跨页间距**　更新 `isee3in1.cls` 和 `contents/00_Info.tex`。
- **如果还没更新 12 月 14 日的日期修复**　另外更新 `contents/05_Eval.tex`，并在 `main.tex` 的 `\ReportDate` 定义后添加以下一行。

```tex
\newcommand{\EvalDate}{年\hspace{24bp}月\hspace{24bp}日}
```

</details>

<details>
<summary>查看排版细节与表格用法</summary>

- **跨页间距**　将 `\topskip` 从 `10pt` 调整为 `16.95bp`，续排正文首行与页眉横线的间距约为 `6bp`。以标题开头的示例页位置不变。
- **中文表格**　`tabularx` 的 `X` 列默认两端对齐，窄列中的汉字间距容易被拉大。可用 `\begin{tabularx}{\linewidth}{lLL}` 让后两列左对齐并自动分配宽度。
- **落款日期**　任务要求页的日期改为右对齐，日期越长越向左延伸。留空时位置不变。任务要求页仍用 `\ReportDate`，与考核表日期互相独立。

</details>

[fix]: https://img.shields.io/badge/Fix-c73746?style=flat-square
[new]: https://img.shields.io/badge/New-228047?style=flat-square
[docs]: https://img.shields.io/badge/Docs-7650ba?style=flat-square

## 填写与编译

1. 在 `main.tex` 开头填写姓名、学号、指导教师、年级、专业、学院和论文题目。任务要求页的落款日期写在 `\ReportDate`，考核表的落款日期写在 `\EvalDate`，不填则留空白“年　月　日”。
2. 在 `contents/` 中替换各部分的示例正文。表格推荐使用三线表（booktabs 的 `\toprule`、`\midrule`、`\bottomrule`），需要自动分配列宽时用 tabularx，中文列用 `L` 列。外文原文的 PDF 在 `contents/04_TransOriginal.tex` 中通过 `\OriginalFile` 指定，第一页与标题排在同一页，后续页自动插入。
3. 使用 XeLaTeX 编译。

本地安装 TeX Live 后，在仓库根目录运行：

```sh
latexmk -xelatex main.tex
```

使用 Overleaf 时，上传整个仓库，并在菜单中将编译器设为 XeLaTeX。

## 字体

- **仿宋（正文）**：按以下顺序查找，找到即使用：`assets/fonts/Fangsong.ttf`、macOS 上 Microsoft Word 自带的仿宋、系统已安装的 FangSong。都找不到时使用仓库自带的华文仿宋，字形与 Word 稿略有不同。
- **宋体、黑体**：使用仓库自带的 `assets/fonts/SimSun.ttc` 和 `assets/fonts/SimHei.ttf`。
- **西文**：Times New Roman。

## 与 Word 模板的差异

- **不插空白页。** Word 模板的分节符设为“奇数页”，导出 PDF 时会在各部分之间插入空白页。本模板各部分只另起一页。页眉按页码奇偶交替：奇数页右侧为论文题目，偶数页左侧为“浙江大学本科生毕业论文（设计）”。
- **各部分标题高度一致。** Word 模板中“一、文献综述”与“二、开题报告”的标题位置和其他部分略有不同，本模板统一为同一高度。
- **封面信息栏随内容换行。** 内容较长时只撑高所在一栏，四栏下划线等长。

## 文件结构

| 路径 | 内容 |
|---|---|
| `main.tex` | 入口文件，填写个人信息并按顺序引入各部分 |
| `isee3in1.cls` | 版式、字体、页眉页脚和封面定义 |
| `contents/00_Info.tex` | 指导教师要求页 |
| `contents/01_Review.tex` | 文献综述 |
| `contents/02_Report.tex` | 开题报告 |
| `contents/03_Translate.tex` | 外文翻译 |
| `contents/04_TransOriginal.tex` | 外文原文 |
| `contents/05_Eval.tex` | 考核表 |
| `refs/` | 文献综述和开题报告各自的 BibTeX 参考文献 |
| `figs/` | 正文插图 |
| `assets/` | 封面校名题字、校徽和字体 |

## 说明

本模板尽量还原学院 Word 模板，但 LaTeX 与 Word 的排版机制不同，无法保证完全一致。提交前请对照学院的最新要求自行检查。因使用本模板未通过格式检查，作者不承担责任。

## 致谢

- [cyc-987/zju-isee3in1-bachelor-thesis-template](https://github.com/cyc-987/zju-isee3in1-bachelor-thesis-template)：本模板在该仓库的基础上修改而来。
- [SuperbRa1n/ISEE_LaTeX_3in1](https://github.com/SuperbRa1n/ISEE_LaTeX_3in1)：感谢前辈的仓库对我进行标题和目录格式的修改提供了参考和启发。

## 许可证

本项目沿用上游仓库的 [GPL-3.0 许可证](LICENSE)。`assets/figs/` 中的浙江大学校名题字和校徽版权归浙江大学所有。
