## 前置与决策
承接 [Issue #6](https://github.com/Elespeed/Electrix-3D/issues/6) 的选型及[收口回执](https://github.com/Elespeed/Electrix-3D/issues/6#issuecomment-7835994212)。主规划 Agent 已复核远端差异：Task 01 原内容 SHA `9e9dec57c4ee2ba396fcf07428c7b7c55be0a572`；收口 SHA `b9d4caa46437b64828466835167220e663c4a021`（新增/更新四个交付/审核证据文件）；main `b14fed9c46fa411a16c1b7d689973288e4b24e86`，候选相对 main ahead=2/behind=0。最新审核为 `approve_with_limitations`，无开放阻塞 finding。**批准以选型候选收口版本为 Task 02 起点，正式开展独立 GPU 核心移植。** Task 01 VL 仍为 pending_acceptance，delivery receipt 为 incomplete，原因是文档任务缺托管源码范围及 engine-executed 收集回执。此为规划层选型批准，不冒充引擎验收，不重新执行 Task 01 或绕过 VL 门禁。

- 根 Project：`electrix-3d`，子 Project：`gpu-rearchitecture`，Task：`gpu-core-port`。
- 继承已固定的 VeriLantern 及 AGENTS.md，核对当前本地/远端 SHA、保护原工作区，从上述收口候选后代新建独立工作树/候选分支（建议 `gpu-rearchitecture/task02-gpu-core-port`），不从旧 main 分叉丢失选型记录。
- 在正式 VL 机制中登记 Task 01 的规划批准、真实依赖与 Task 02 执行范围；若文档任务无法合法流转，保留 pending_acceptance 和历史依赖说明，采用官方支持的外部验收/手动调度方式；如仍阻塞，报告并停止，不伪造回执或手改派生状态。
- 固定上游：`londey/pico-gs@07eaf6c4d1b221e5bf7efba1b6778a90ddd1932f`（MIT）。择模块复用而非整仓 fork。精简自研光栅+Z 仅为备选；重大路线变更先报告。
- 目标 FPGA `xc7a200tfbg676-1`（Vivado 2020.2）；320×240 双 RGB332 页 + 单 Z16 是后续 SoC 的规划点，非本期整机实测。CPU 负责几何变换/裁剪/投影，初期 GPU 处理屏幕空间的通用三角形与属性。

## 1. Gate A：上游正确性基线恢复
- 在隔离区固定上游 SHA，保留原始日志、输入及已知 FAIL/BLOCKED；先恢复 C++20 `std::format` 可用的编译器与标准库（实际编译 probe；优先局部环境/可复现构建，不必要时不做全局安装），或最小且有说明的 harness 兼容修改，保持测试行为等价。
- 执行 `test-depth-test` 与 `test-textured-cube`，核对原始 golden。对解码后的有效像素进行比较（不将 PNG 编码元数据差别误判为像素错误）；输出可复现命令、环境、输入、CRC/像素 diff 和 PASS/FAIL/BLOCKED。若原生测试不支持 Z dump，以独立小场景参考补足。不得用 DUT 输出重写 golden 来认证 DUT。Rust twin 若启用先核查依赖/许可；可采用独立 Python/C++ 参考，不强制安装全部工具链。
- 定位 `test-rasterizer` 15a（Hi-Z rejection，0 expected / 41 actual）的问题，区分 TB 时序、仿真器差异、RTL；修复后保留原场景和必要的正反向回归。若仅 Hi-Z（Hierarchical Z，层次深度）优化无法收敛，允许明确禁用该优化的逐像素 Z 正确性基线；须验证禁用后遮挡结果正确、报告原 FAIL 及性能影响，不能宣称 Hi-Z 已通过。若逐像素 Z 基本正确性仍有根本阻塞，停在检查点并提供备选评估。

## 2. Gate B：独立 GPU 核心移植（小步可回归）
- 先制定目录和清晰的 module/filelist/构建入口，保留逐文件上游 SHA、版权及 MIT 许可、修改记录；不复制 RasterIX GPL 代码、未审计子模块/素材、ECP5 板级 SPI/PLL/SDRAM 控制器或巨大缓存、原始日志。第三方依赖闭包逐项核实。上游原版与移植 patch 可辨识，不把第三方 RTL 写成自研。
- 复用候选的 rasterizer、early_z、zbuf_tile_cache、color_tile_cache、pixel_pipeline、color_combiner、dither、stipple、texture 及必要 package/依赖。按“光栅产生片元 → 逐像素 Z test/write → opaque color → texture”推进；不要求首步同时启用所有附加效果。
- 替换 `zbuf_tag_bram.sv` 和 `color_tile_tag_bram.sv` 的 ECP5 `PDPW16KD`，选可综合推断模板或受控 Xilinx wrapper，优先保留跨平台行为模型。一致性测试：读延迟、使能、读写同址、碰撞/旁路、初始化和清屏、cache miss/驱逐/脏回写、连续同地址 Z 更新、完成可见性；不能仅让综合通过便认为功能正确。
- 独立无 CPU 顶层/测试包装，固定屏幕空间三角形、定点/透视属性、深度比较约定和基本绘制状态，记录 ready/valid、完成语义及内存请求契约；模拟显存响应/反压，保留未来统一 VRAM backend 的可适配边界。使用最小可复现命令驱动，不以旧 Scene Controller/GRU/SK3D 作为新 RTL 依赖。
- **任务界限**：完整 AXI/MMIO 命令接口、真实板级 BRAM 后端、翻页/scanout/中断归 Task 03；龙芯 SoC 集成归 Task 04；RISC-V 和 DDR 迁移归 Task 05。本任务仅需具备可独立运行的像素核心及必要仿真内存模型，不替换现有 SoC、不删旧 RTL、不恢复旧论文实验。

## 3. Gate C：独立验证与 Artix-7 综合
- 按 AGENTS.md / VL 采用真实可调用验证目标与受控执行、结构化证据收集（源文件 scope 与构建入口正确绑定）；优先复用上游 TB，新增必要定向测试，不做无目的重复大回归。
- 至少验证：遮挡的前后面、绘制顺序互换（避开等深歧义并另测等深规则）、相交/深度变化、深度边界、清屏/无效 tile、连续同址及 cache 驱逐、反压、透视纹理。对独立参考结果逐像素颜色和深度对照，明确填充边界、舍入、RGB 格式、量化与比较规则，记录差异位置；正确性用例要求按冻结的规则通过，若采用独立数学模型容差须先定义并解释，不能仅凭目视。
- 原先 4 个 PASS 单测及光栅器关键回归按影响范围重跑；完整原生深度/纹理帧回归应有实际证据，且移植后的独立核心也须产生至少一项真实深度帧及纹理帧比较。上游与移植的证据分别记录。
- Vivado 2020.2 对实际移植后的可运行核心 OOC（Out-of-Context，模块独立综合）：明确 top、器件、源码/filelist、时钟及约束（以 50 MHz 为初始目标，并区分系统时钟/实际 GPU 目标）；提供层级 LUT/FF/RAMB36/RAMB18/DSP 资源与综合时序估算，明确 OOC 不代表整机布局布线收敛。分别核实两个 tag RAM 已解除器件原语失败；若资源或时序不能满足目标，记录路径和可行改进，不冒称通过。无需全量板级实现。
- 关键缺陷及结果写入证据；若 PASS 证据不足或环境仍 BLOCKED，不虚构完成。复杂问题设有限诊断检查点，不进行无限重试；重大风险先提交最小复现和设计取舍。

## 4. 验收交付
1. 可构建的独立 GPU RTL、清晰的上游来源/许可清单、可复现 filelist/工具链/验证入口、最小接口与定点契约；
2. 上游与移植后测试独立证据（真实 PASS/FAIL/BLOCKED、原因、命令、工具、输入、色彩/Z 对比、必要 checksum）及 15a 或显式禁用 Hi-Z 的说明；
3. tag RAM 定向验证及整个独立像素核心 OOC 资源/时序报告，和 Task 03 需继承的接口及假设；
4. 通过真实 VL CLI 记录任务状态、受控验证收集、独立审核、交付回执（如有门禁阻塞明确原因），提交实际 SHA、候选分支、变更范围、模型/用量可获取时记录、已知风险及后续建议。先开发/自测，后独立关键审核，避免每个小修改都重复审核。按当前模型策略分配低风险调查、常规开发及关键架构/审核工作。

允许本任务范围内自主 commit、非强制 push 新候选分支、回复本 Issue；不直接推送 main、force-push、删除旧分支/工作区、改变仓库级授权或提前启动 Task 03。新候选交主规划 Agent 复核。前序 Task 01 的技术批准不意味着 VL 形式验收或任何 main integration 已获授权。
