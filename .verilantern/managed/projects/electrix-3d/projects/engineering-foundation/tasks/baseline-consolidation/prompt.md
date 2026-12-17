# Task 02 — Git 基线稳定与用户成果保护

来源：GitHub Issue #4（`[Engineering Foundation] Task 02–03 — Baseline Consolidation & VeriLantern Integration`）

## 目标
1. 再次核对 `origin/main` 与本地工作区，不做已被主线包含分支的重复 merge。
2. 在独立 worktree 基于最新 `origin/main` 建立候选分支；先对原工作区全部 8 个已修改跟踪文件与 2 个未跟踪脚本执行仓库外本地备份并校验 SHA-256，确认原工作区零改动。
3. 按最新用户决策暂停旧 Scene Controller 论文实验，将原未提交实验增量归档保留在本地备份，不强制纳入主线（经验证的 no-op 基线整合）。
4. 冻结可复现候选起点并运行至少一个快速、有明确 PASS/FAIL 的现有数字 IC / 3D 渲染冒烟目标，记录接入前真实证据。
