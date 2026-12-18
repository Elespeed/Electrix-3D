# Issue #6: [GPU Rearchitecture] Task 01 — Open-source GPU Baseline Selection & SoC/BRAM Feasibility

## 背景与最新用户决策

Engineering Foundation 阶段已收尾（#5）。现在开始 Electrix-3D 的新研发阶段：
- 项目名称及 GitHub 仓库继续使用 `Electrix-3D`（不另建仓库）。
- 原 Painter / Scene Controller 专用场景架构不再作为新图形核心的开发基底，也不要求保留兼容运行路径；不再进行原论文实验。后续可以整体替换旧图形实现，但本 Issue 不删除旧代码、不改写 Git 历史、不合入 main。
- 目标是面向低模 3D 游戏及通用画面渲染的固定功能 GPU：真正的逐像素 Z-Buffer、透视/正交投影、三角形光栅化、纹理、通用绘制命令，摆脱专用场景/模型格式的限制。不以现代可编程 GPU 或完整 OpenGL 兼容为初期目标。
- 硬件目标 XC7A200T（484 封装为用户描述，精确料号/板卡以现有约束和实机为准）；现阶段保留已经可运行的龙芯 OpenLA500 / LoongArch32R SoC，用标准 AXI/MMIO 及独立显存接口解耦 GPU，后续可迁移 RISC-V（如 LiteX + VexRiscv）。不在本 Task 更换 CPU 或工具链。

## Project / Task
- 根 Project：`electrix-3d`
- 新子 Project（建议名）：`gpu-rearchitecture`
- Task 01：`upstream-gpu-selection`
- 根据仓库最新 AGENTS.md 和已接入的 VeriLantern 实际方式建档、同步状态、保存证据和 handoff；不另造 Task 系统，不重新安装旧 Skills。核实当前 main SHA、工作树及工程配置后开独立候选分支，继承已有模型分配和通信规则。

## 1. 开源候选调查与选型（核心）
主调查：
- https://github.com/londey/pico-gs （MIT；RTL、Rust bit-accurate digital twin、集成 golden images/Verilator）
- https://github.com/ToNi3141/RasterIX （GPL-3.0-or-later；Verilog 固定功能像素流水线、软件光栅器、单元测试；许可证兼容性是硬门槛）

辅助候选，仅在有明确价值时深入：
- https://github.com/vortexgpgpu/vortex （Apache-2.0；RASTER、OM、C++ 参考模型，现代架构参考，不默认全量移植）
- https://github.com/pongsagon/tt_um_pongsagon_tinygpu_v2 （Apache-2.0；轻量化）
- https://github.com/raster-gpu/raster-i （分块渲染参考，核实实际许可、Chisel/HLS 依赖）

逐一核查实际 commit SHA、LICENSE（含子模块、测试向量与模型资产独立许可）、构建说明、实际 RTL 路径、功能实装/未完成项、参考模型独立性、测试运行条件。不把 README 宣称当作已验证事实。对比：
- 整体 adopt/fork 上游 GPU 与择模块复用、从头实现三种策略；优先选择可复用且已验证的成熟基底，而不是强调自研比例。
- 顶点/裁剪/投影、三角形 setup、深度插值与精度、深度缓冲读改写/同址冲突、纹理/颜色、命令接口、显存布局；标注软件完成 vs RTL 完成。
- 上游 FPGA 专用 BRAM/DSP/SDRAM 等依赖、Xilinx Artix-7 移植风险、跨平台仿真和工程组织。
- 现成的黄金参考模型、定点规则、独立对照、模块/帧级测试、可复用资产/用例；记录真实路径及调用命令。
- 提供有依据的优劣与预计适配工作量（高/中/低，解释理由），选择主基底及备选。不强行锁定 pico-gs，不承诺未经验证的复用率或 token 节省百分比。

## 2. 原生验证与最小 PoC
- 在隔离目录固定上游 SHA，先选择最有希望的 1–2 个候选执行其原生最小构建/测试：优先深度测试/光栅化模块及一项帧级 golden 对比；保存工具版本、执行命令、输入参数、日志、输出 CRC/像素比较（如适用）、PASS/FAIL/BLOCKED。
- 若上游工具/依赖不可用，明确阻塞和可复现步骤，再评估另一候选；不得伪造结果，不做 GPU 全量移植、不跑旧论文实验、不无目的跑全套回归。
- 如工具可用且成本可控，对首选做针对 XC7A200T 的独立关键模块综合/最小适配 PoC（单独记录上游与移植差异）；无法做则提供资源估算和明确待验证事项，不把估算写成 Vivado 实测。
- 不复制不兼容许可证代码，不把整个第三方源码、下载缓存、巨大日志/生成物无条件提交入主仓库；提供可复现获取方法与锁定版本、必要的许可归属。

## 3. SoC 解耦与 BRAM 审计
基于当前 main 源码、板卡约束及可用实现报告，区分 simulation 与实际 FPGA：
- 核实 CPU 的指令集/工具链、BaseRAM/ExtRAM 的实际外部容量及访问路径、是否有 DDR、CPU cache/boot ROM/片内 RAM 实际 BRAM 占用、现有 GPU BRAM 占用；已有旧报告的 85/365 不能作新架构实测，优先按层次读取 Vivado utilization。
- 以 Artix-7 200T 的 365 BRAM36 为基准，分别预算 320x240、400x300、640x480 的双页 RGB332/RGB565、单页 16/24-bit Z、CPU、纹理/顶点/索引缓冲、FIFO/缓存及映射碎片和安全余量。明确逻辑容量下限与实际物理映射的差别；提供保守候选配置，不能假定整块 BRAM 都归 GPU。
- 分析保留旧 CPU/SoC 外壳并替换 GPU 的接入边界，以及未来 LiteX/RISC-V 的适配层；提出无 CPU 独立仿真接口、CPU-neutral 命令/驱动接口、BRAM/外部 SRAM/DDR 显存后端的边界及带宽瓶颈。
- 只给出架构提案，不在本 Task 实现完整新 GPU、不迁移 CPU、不要求保留 Scene Controller、SketchBook/GRU、SK3D 等旧架构（有价值的板级基础设施可择优复用）。

## 4. 交付与验收
在 VeriLantern 本 Task 产物中保存简洁、可追溯的：
1. 上游候选比较、许可证/依赖/固定版本清单、主候选/备选与选型理由。
2. 原生复现报告及实际执行证据；没有验证成功的项明确 BLOCKED/FAIL，禁止用设计文档替代测试。至少争取一个主候选的可复现模块/帧级验证，失败则提交阻塞和下一步，不标记为通过。
3. 当前 SoC 及 BRAM 分层审计、目标配置的资源/带宽预算（实测与估算分开）。
4. 新 GPU & SoC 边界架构草案，以及后续 Project/Task DAG：独立 GPU 基底适配 → 标准接口/独立帧级验证 → 现有龙芯 SoC 集成 → 新 CPU/DDR 平台迁移（最后两项不同时开展）。
5. 提交候选分支（允许本次 Task 范围内自主 commit/push 候选分支和回复本 Issue），报告实际 SHA、变更范围、测试结果、未解决风险、VeriLantern Task 状态及下一步建议，交由主规划 Agent 审核。禁止 force-push、删除旧分支、直接更新 main 或无关仓库；本阶段只下发选型任务，最终基底和大规模重构待审核后下发。

成本要求：优先复用现有验证、fast/balanced；仅对关键选型证据做必要实验。记录真实工具/模型等级及用量（可获取时），遵循 AGENTS.md；不要为了形式创建多余的回归矩阵。