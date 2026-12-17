# Task 02 基线冻结与接入前冒烟证据

- **基线提交（`origin/main`）**：`8893c704a26d689c3c78ec207cf7d96a77e4bd4b`
- **候选分支**：`engineering-foundation/task02-03-baseline-verilantern`（独立 worktree）
- **整合结论**：经验证的 **no-op**（远端 `onemesh`/`research` 已被 `origin/main` 包含；旧 Scene Controller 专项实验已按用户决策暂停，其未提交增量保留在本地仓库外归档备份，不纳入主线）。
- **用户成果本地备份清单（10 项，均已逐文件核对源/备份 SHA-256 一致，原工作区零改动）**：
  - `doc/存档/阶段成果.md`（4,648 B，SHA-256 前缀 `AEBCAD787F2E...`）
  - `doc/面向龙芯FPGA云平台的帧级3D场景卸载架构.md`（30,397 B，SHA-256 前缀 `70619B233454...`）
  - `experiments/3d_scene/scripts/run_scene_matrix.py`（6,363 B，SHA-256 前缀 `0150F024E967...`）
  - `experiments/3d_scene/scripts/parse_rt3d_tb.py`（2,462 B，SHA-256 前缀 `F77C40FBB84E...`）
  - `experiments/3d_scene/scripts/summarize_tb.py`（2,879 B，SHA-256 前缀 `6538C6C0B723...`）
  - `sdk/software/examples/rt_3d/obj/axi_ram.coe`（75,665 B，SHA-256 前缀 `85C022623946...`）
  - `sdk/software/examples/rt_3d/obj/rom.vlog`（100,801 B，SHA-256 前缀 `51685C6FF8E5...`）
  - `sdk/software/examples/rt_3d/obj/rt_3d.elf`（326,228 B，SHA-256 前缀 `3EDBDE1589BB...`）
  - `sdk/software/examples/rt_3d/obj/rt_3d.s`（3,220,680 B，SHA-256 前缀 `F0CC0ADF4811...`）
  - `sim/test/sketch_soc/rt_3d_soc_tb.sv`（16,056 B，SHA-256 前缀 `7C5F6E5F570F...`）
- **接入前真实冒烟结果（Verilator 5.048 2026-04-26 rev v5.048，源码 SHA `8893c704a26d689c3c78ec207cf7d96a77e4bd4b`）**：
  1. `make -C fpga/verilator TB=scene_cmd_fifo_tb run-batch` → **PASS**（exit_code=0，约 1.5s，`[SCENE_FIFO] PASS depth=32 empty/full/overflow/lock/complete/error`）。
  2. `make -C fpga/verilator TB=sketch_book_tb run-batch` → **PASS**（exit_code=0，约 77s，`[DVI_MON][CRC] named=sketch_book_mixed_render frame=48 crc=6550304d width=800 height=600`，`Gouraud triangle: 7556 non-black pixels`，`[sketch_book_tb] PASS BRAM GRU multi-frame CTRL/reset clipping render`）。
