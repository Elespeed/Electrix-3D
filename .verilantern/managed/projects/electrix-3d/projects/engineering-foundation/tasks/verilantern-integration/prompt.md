# Task 03 — 接入最新版 VeriLantern 与 Skills 替换

来源：GitHub Issue #4（`[Engineering Foundation] Task 02–03 — Baseline Consolidation & VeriLantern Integration`）

## 目标
1. 核对并固定官方 `Elespeed/VeriLantern` 最新受信任版本（`73c96c7b8bdb413d1440f47ea667b7c86c0ccc41`），按官方机制安装 `vl` CLI 与激活官方 Skills。
2. 替换原 `skill/` 下旧通用仿真/调试 Skills，将有独立工程价值的 `frame_output_check.py` 迁移至 `tools/`，更新文档引用后移除旧 `skill/` 副本。
3. 通过真实 `vl` CLI 初始化仓库 `.verilantern/` 托管记录、外部 Workspace、根 Project `electrix-3d`、子 Project `engineering-foundation` 及后续规划入口 `frame-verification`、`advanced-3d-renderer`。
4. 建立根目录 `README.md`、`AGENTS.md`、`verilantern.toml` 与 `.verilantern/capabilities.yaml`。
5. 通过真实 `vl` 命令校验接入健康度，并在同一冒烟目标上执行接入后真实 VL 仿真验证，输出新窗口最小交接指令。
