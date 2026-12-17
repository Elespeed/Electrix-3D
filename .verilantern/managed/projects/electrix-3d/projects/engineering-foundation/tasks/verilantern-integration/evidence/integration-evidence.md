# Task 03 VeriLantern 接入与验证证据

- **上游版本固定**：`Elespeed/VeriLantern` `main` `73c96c7b8bdb413d1440f47ea667b7c86c0ccc41`（安装包 `verilantern 0.1.0`，`vl` / `verilantern` CLI 在 Windows 与 WSL 均已就绪；官方 Skills 直接按上游仓库路径激活，未在 Electrix-3D 复制残缺副本）。
- **旧 Skills 替换映射**：
  - `skill/frame-output-check/scripts/frame_output_check.py` → 迁移至 `tools/frame_output_check.py`（配套文档 `tools/README.md`，保留 800×480 MCU Home 探点/区域与文件名判读说明）。
  - `skill/verilator-batch-debug/`、`skill/modelsim-batch-debug/`、`skill/frame-output-check/`（共 16 个文件）→ 已清理；通用仿真/调试/工程管理能力统一由官方 `verilantern`、`verilantern-engineering`、`verilantern-ic`、`verilantern-debug`、`verilantern-software` 替代。
  - `fpga/verilator/scripts/` 与 `fpga/verilator/filelist/` 共用冒烟清单已更新，既有 `make -C fpga/verilator TB=<tb> run-batch` 入口保持兼容。
- **官方 CLI 核验结果**（外部 Workspace 与仓库 `.verilantern/` 隔离）：
  - `vl status --write`：healthy，4 个托管项目（`electrix-3d`、`engineering-foundation`、`frame-verification`、`advanced-3d-renderer`），3 个托管任务（`baseline-audit`、`baseline-consolidation`、`verilantern-integration`），无过期派生索引。
  - `vl doctor`：`healthy: true`，`status: ready`，`integrity_issues: []`，`policy.healthy: true`。
  - `vl project schedule engineering-foundation`：3 层 DAG 依赖校验通过（`baseline-audit` → `baseline-consolidation` → `verilantern-integration`）。
  - `vl task context engineering-foundation verilantern-integration --format text`：正常输出脱敏最小上下文包。
  - `vl policy show`：`healthy: true`，`main_integration: false`，`force_push: false`，`allow_issue_comments_as_auth: false`。
  - `vl capability rebuild` / `vl capability list`：5 项能力地图校验通过，无缺失或无效路径。
- **接入后真实 VL 冒烟结果**（Verilator 5.048 2026-04-26 rev v5.048）：
  1. `vl run scene_cmd_fifo_smoke --config verilantern.toml`（`run_id=20261217T150156-7ee1a03b63`）→ **`status=pass`**（`build=0.869s exit_code=0`，`sim=0.007s exit_code=0`，与接入前 `scene_cmd_fifo_tb` PASS 一致）。
  2. `vl run sketch_book_smoke --config verilantern.toml`（`run_id=20261217T150157-bafd91d100`）→ **`status=pass`**（`build=6.285s exit_code=0`，`sim exit_code=0`，生成 `sketch_book_mixed_render.ppm` 并经 `tools/frame_output_check.py` 实测解析 800×600、`non_black_ratio=0.015833`、`[255,0,0]=7564`，与接入前 `sketch_book_tb` PASS 一致）。
  3. `sketch_soc_smoke`：候选工作树未构建 `sdk/axi_ram.mif`，仅通过 Verilator lint，端到端运行标记为 `unknown`（已在 `README.md` 注明固件构建前置条件）。
- **未绑定/跨环境说明**：
  - 当前 3 个托管任务在运行时 Workspace 中保持 `unbound`（历史/本批记录不伪造 `engine_executed` 或引擎审核回执）。
  - Windows `git worktree` 创建的 `.git` 文件含 Windows 路径，WSL 中涉及 Git 根校验的 `vl policy show` 会提示需 Git 工作树根目录；Windows `vl` 可完整执行 `doctor`/`policy`/`schedule`/`context`，WSL `vl` 用于直接驱动 Verilator 5.048 仿真。
