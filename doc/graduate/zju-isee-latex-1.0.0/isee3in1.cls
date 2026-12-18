\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{isee3in1}[2026/12/09 ZJU ISEE 3-in-1 report class]
%-----------------------------------------------------------------
% load class options
%-----------------------------------------------------------------
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{ctexart}}
\ProcessOptions\relax
\LoadClass[fontset=fandol]{ctexart}
%-----------------------------------------------------------------
% import packages
%-----------------------------------------------------------------
\RequirePackage{geometry}
\RequirePackage{eso-pic}
\RequirePackage{graphicx}
\RequirePackage{xcolor}
\RequirePackage{setspace}
\RequirePackage{indentfirst}
\RequirePackage{calc}
\RequirePackage{fancyhdr}
\RequirePackage{titlesec}
\RequirePackage{titletoc}
\RequirePackage{subfigure}
\RequirePackage{caption}
\RequirePackage{float}
\RequirePackage{booktabs}
\RequirePackage{longtable}
\RequirePackage{multirow}
\RequirePackage{array}
\RequirePackage{enumerate}
\RequirePackage{enumitem}
\RequirePackage{amsmath}
\RequirePackage{algorithm}
\RequirePackage{algpseudocode}
\RequirePackage{chapterbib}
\RequirePackage[sort&compress]{gbt7714}
\RequirePackage{fontspec}
\RequirePackage{tabularx}
\RequirePackage{amssymb}
\RequirePackage{pdfpages}
\RequirePackage{xfp}
%-----------------------------------------------------------------
% format settings
%-----------------------------------------------------------------
% 页边距
\geometry{papersize={595.32bp,841.92bp},top=72bp,bottom=72bp,
          left=89.9bp,right=89.9bp,headheight=24bp,headsep=0.2bp,footskip=25.8bp}
% 每页第一行的基线位置。Word 正文（小四、1.5 倍行距）每行高 23.4pt，基线在行顶下方 16.95pt，
% 页首正文因此与页眉横线隔开约 6pt。不设置时沿用 10pt 的默认值，段落跨页后首行会紧贴页眉横线。
\setlength{\topskip}{16.95bp}
% 首行缩进
\setlength{\parindent}{2em}
% 全局行距1.5
\onehalfspacing
% 字体族
\setmainfont{Times New Roman}
% Word 的正文使用仿宋。优先使用可用的同名字体，缺失时保留上游自带的华文仿宋。
\newcommand{\iseesetfangsong}[2]{%
    \setCJKmainfont[AutoFakeBold=2.84645,AutoFakeSlant=0.2,#1]{#2}%
    \newfontfamily\iseeformlatin[AutoFakeBold=2.84645,#1]{#2}}
\IfFileExists{assets/fonts/Fangsong.ttf}
    {\iseesetfangsong{Path=assets/fonts/}{Fangsong.ttf}}
    {\IfFileExists{/Applications/Microsoft Word.app/Contents/Resources/DFonts/Fangsong.ttf}
        {\iseesetfangsong{Path=/Applications/Microsoft Word.app/Contents/Resources/DFonts/}{Fangsong.ttf}}
        {\IfFontExistsTF{FangSong}
            {\iseesetfangsong{}{FangSong}}
            {\iseesetfangsong{Path=assets/fonts/}{STFangsong.ttf}}}}
\setCJKfamilyfont{simhei}{SimHei.ttf}[Path=assets/fonts/, AutoFakeBold=2.84645]
\setCJKfamilyfont{simsun}{SimSun.ttc}[Path=assets/fonts/, AutoFakeBold=2.84645]
% 图表设定
% 自适应宽度的表格列，配合 tabularx 使用：L 左对齐，C 居中，R 右对齐。
% tabularx 自带的 X 列两端对齐，较窄的中文列会被拉开字距，中文表格建议改用 L 列。
\newcolumntype{L}{>{\raggedright\arraybackslash}X}
\newcolumntype{C}{>{\centering\arraybackslash}X}
\newcolumntype{R}{>{\raggedleft\arraybackslash}X}
\renewcommand{\thetable}{\arabic{subsection}.\arabic{table}}
\renewcommand{\figurename}{\ptheadingfont{图}}
\renewcommand{\tablename}{\ptheadingfont{表}}
\captionsetup{labelsep=space}
\DeclareCaptionFont{zjuCapBase}{\CJKfamily{simsun}\zihao{5}\setstretch{1.5}}
\captionsetup{
  font=zjuCapBase,      % 整体五号宋体 + 1.5 行距
  labelfont=bf,         % “图/表 + 编号”加粗
  textfont=bf,  % 标题正文加粗
  labelsep=space,
  singlelinecheck=true  % 单行要保留居中
}
\RequirePackage[colorlinks=true,linkcolor=black,citecolor=black,CJKbookmarks=true]{hyperref}
% 公式设定
\numberwithin{equation}{subsection} % 将公式编号与章节关联
\numberwithin{figure}{subsection} % 图的编号与章节关联
\numberwithin{table}{subsection}  % 表的编号与章节关联
% 设置 enumerate 的编号格式为 (1)
\renewcommand{\theenumi}{(\arabic{enumi})}
\renewcommand{\labelenumi}{\theenumi}
%-----------------------------------------------------------------
% Syntactic sugar
%-----------------------------------------------------------------
\newcommand{\setfont}[2]{\zihao{#1}\linespread{\fpeval{(#2)*1.625/1.5}}\selectfont}
% 常用字体
\newcommand{\mainfont}[1]{{\setfont{-4}{1.5}{#1}}} % 正文：小四12磅仿宋1.5行距
\newcommand{\globalmainfont}{\setfont{-4}{1.5}}
\newcommand{\ptheadingfont}[1]{{\CJKfamily{simsun}\setfont{5}{1.5}\bfseries{#1}}} % 图表标题：五号宋体10.5磅加粗1.5行距
\newcommand{\ptmainfont}[1]{{\CJKfamily{simsun}\setfont{5}{1}{#1}}} % 图表正文：五号宋体10.5磅1行距
\newcommand{\headfont}[1]{{\CJKfamily{simsun}\setfont{-5}{1}{#1}}}
\newcommand{\footfont}[1]{{\setfont{-5}{1}{#1}}}
% 落款日期：右端与空白日期“年　月　日”的右端对齐，填写后向左延伸，不会换行
\newcommand{\iseedate}[1]{\makebox[\widthof{年\hspace{24bp}月\hspace{24bp}日}][r]{#1}}
% 示例占位文字
\newcommand{\sampletext}{{
尝试写一点正文，用于测试。尝试写一点正文，用于测试。尝试写一点正文，用于测试。尝试写一点正文，用于测试。尝试写一点正文，用于测试。尝试写一点正文，用于测试。尝试写一点正文，用于测试。

Test content. Test content. Test content. Test content. Test content. Test content. Test content. Test content. Test content. Test content. Test content. 
}}
%-----------------------------------------------------------------
% head&foot settings
%-----------------------------------------------------------------
% 在带页眉的页面放置文字与横线。
\newcommand{\iseeheader}[1]{%
    \AddToShipoutPictureFG*{\AtPageUpperLeft{%
        \iseeat{#1}{68.64}{\makebox[\dimexpr\paperwidth-#1bp-#1bp+0.10bp\relax][\ifodd\c@page r\else l\fi]{%
            \headfont{\ifodd\c@page\ProjectName\else 浙江大学本科生毕业论文（设计）\fi}}}%
        \put(\dimexpr#1bp-1.44bp\relax,-72.96bp){%
            \rule{\dimexpr\paperwidth-#1bp-#1bp+3bp\relax}{0.72bp}}}}}
\newcommand{\iseeheaders}[1]{%
    \fancyhf{}\renewcommand{\headrulewidth}{0pt}%
    \fancyhead[C]{\iseeheader{#1}}}
\fancypagestyle{infoPage}{\iseeheaders{90.02}}
\fancypagestyle{mainPage}{\iseeheaders{89.90}\fancyfoot[C]{{\footfont{\thepage}}}}
\fancypagestyle{originalPage}{\iseeheaders{89.90}\fancyfoot[C]{\raisebox{15.6bp}{{\footfont{\thepage}}}}}
\fancypagestyle{indexPage}{\iseeheaders{90.02}\fancyfoot[C]{\raisebox{15.6bp}{{\footfont{\thepage}}}}}
%-----------------------------------------------------------------
% heading settings
%-----------------------------------------------------------------
% 多级标题设置
\setcounter{secnumdepth}{4}
% 各部分另起一页，标题上方留白统一。参数为从版心顶端量起的基线距离。
\newlength{\iseeparttop}
\setlength{\iseeparttop}{30.14bp}
\newcommand{\iseepart}[2][30.14bp]{%
    \clearpage\setlength{\iseeparttop}{#1}%
    \section{#2}\setlength{\iseeparttop}{30.14bp}}
\titleformat{\section}[block]{\centering\setfont{3}{1}\bfseries}{\chinese{section}、}{0pt}{\rule{0pt}{\iseeparttop}}
\titleformat{\subsection}[block]{\setfont{3}{1}\bfseries}{\arabic{subsection}}{0.5em}{\rule{0pt}{22.34bp}}
\titleformat{\subsubsection}[block]{\setfont{-3}{1}\bfseries}{\arabic{subsection}.\arabic{subsubsection}}{0.5em}{\rule{0pt}{21.55bp}}
\titleformat{\paragraph}{\setfont{4}{1.5}\bfseries}{\arabic{subsection}.\arabic{subsubsection}.\arabic{paragraph}}{0.5em}{}
% 设置段间距
\titlespacing{\section}{0pt}{12pt}{9.42bp}
\titlespacing{\subsection}{0pt}{8bp}{10.32bp}
\titlespacing{\subsubsection}{0pt}{7.5bp}{7.5bp}
\titlespacing{\paragraph}{0pt}{0bp}{0bp}
%-----------------------------------------------------------------
% content settings
%-----------------------------------------------------------------
\renewcommand{\contentsname}{\setfont{3}{2}\bfseries\centering 目录} 
\setcounter{tocdepth}{3}
\renewcommand{\thesection}{\CJKfamily{simhei}\chinese{section}、}
\renewcommand{\thesubsection}{\arabic{subsection}}
\renewcommand{\thesubsubsection}{\arabic{subsection}.\arabic{subsubsection}}
\renewcommand{\theparagraph}{\arabic{subsection}.\arabic{subsubsection}.\arabic{paragraph}}
\titlecontents{section}[2em]{\CJKfamily{simhei}\bfseries\setfont{-4}{1.5}}{\contentslabel{2em}}{}{\titlerule*[3bp]{.}\contentspage}
\titlecontents{subsection}[23.16bp]{\setfont{-4}{1.5}}{\contentslabel{12.12bp}}{}{\titlerule*[3bp]{.}\contentspage}
\titlecontents{subsubsection}[43.2bp]{\setfont{-4}{1.5}}{\contentslabel{21.24bp}}{}{\titlerule*[3bp]{.}\contentspage}
\titlecontents{paragraph}[5.5em]{\setfont{-4}{1.5}}{\contentslabel{2.67em}}{}{\titlerule*[3bp]{.}\contentspage}
%-----------------------------------------------------------------
% cover
%-----------------------------------------------------------------
% 固定表单使用 PDF 的 bp（1/72 英寸）。坐标从页面左上角量到文字基线。
\newcommand{\iseeform}[1]{%
    \thispagestyle{empty}%
    \AddToShipoutPictureFG*{\AtPageUpperLeft{%
        \begingroup\setlength{\unitlength}{1bp}%
        \xeCJKsetup{PunctStyle=plain,CJKecglue={}}%
        #1\endgroup}}%
    \null}
\newcommand{\iseeat}[3]{\put(#1bp,-#2bp){#3}}
\newcommand{\iseeformsize}[1]{\fontsize{#1bp}{\fpeval{#1*1.3}bp}\selectfont}
\newcommand{\iseeformrule}[4]{\iseeat{#1}{#2}{\rule{#3bp}{#4bp}}}
% 封面信息栏：从第一栏基线起逐栏下排，栏距 38.64bp；内容换行时每多一行再下移 31.23bp。
% 标签与内容最后一行对齐，下划线在基线下方 10.32bp，四栏等长。
\newsavebox{\iseecoverbox}
\newcommand{\iseecovery}{536.35}
\newcommand{\iseecoverrow}[2]{%
    \sbox{\iseecoverbox}{\parbox[b]{246.05bp}{\centering\setlength{\baselineskip}{31.23bp}#2\par}}%
    \edef\iseecovery{\fpeval{\iseecovery + floor(\the\ht\iseecoverbox / 31.23bp) * 31.23}}%
    \iseeat{123.62}{\iseecovery}{{\bfseries\xeCJKsetup{CJKglue={\hskip0.12bp}}#1}}%
    \iseeat{211.37}{\iseecovery}{\usebox{\iseecoverbox}}%
    \iseeat{211.37}{\fpeval{\iseecovery + 10.32}}{\rule{246.05bp}{0.48bp}}%
    \edef\iseecovery{\fpeval{\iseecovery + 38.64}}}
% Word 封面第一行采用分散对齐，每个字的起点按纸面坐标保留。
\newcommand{\iseecoverchar}[2]{\iseeat{#1}{242.90}{\textcolor{black}{#2}}}
\newcommand{\makecover}{%
    \iseeform{%
        \iseeat{149.25}{187.5}{\includegraphics[width=306bp,height=76.5bp]{assets/figs/heading.png}}%
        \iseeat{249.30}{453.70}{\includegraphics[clip,width=85.05bp,height=85.35bp]{assets/figs/logo.png}}%
        {\CJKfamily{simhei}\iseeformsize{24}\bfseries
         \xeCJKsetup{CJKglue={\hskip0.098bp}}%
         \iseecoverchar{126.02}{本}\iseecoverchar{162.26}{科}\iseecoverchar{198.41}{生}%
         \iseecoverchar{234.53}{毕}\iseecoverchar{270.77}{业}\iseecoverchar{306.89}{论}%
         \iseecoverchar{343.03}{文}\iseecoverchar{367.15}{（}\iseecoverchar{391.27}{设}%
         \iseecoverchar{415.39}{计}\iseecoverchar{439.51}{）}%
         \iseeat{186.41}{305.33}{文献综述和\kern0pt 开题报告}}%
        \iseeformlatin\iseeformsize{15.96}%
        \renewcommand{\iseecovery}{536.35}%
        \iseecoverrow{姓名与学号}{\StudentName\ \StudentID}%
        \iseecoverrow{指导教师}{\Supervisor}%
        \iseecoverrow{年级与专业}{\Grade\Major}%
        \iseecoverrow{所在学院}{\College}}%
    \clearpage}

\newcommand{\iseescoregrid}{%
    \@for\iseex:=181.82,266.93,344.83,420.55,488.38\do{%
        \iseeformrule{\iseex}{611.71}{0.48}{63.84}}%
    \@for\iseey:=548.35,580.03,611.71\do{%
        \iseeformrule{181.82}{\iseey}{307.04}{0.48}}}
\newcommand{\iseescorecolumn}[3]{%
    \iseeat{#1}{559.99}{#2}%
    \iseeat{#1}{575.59}{占（#3\%）}}
