# Task 04 — Foundation Closeout & Main Integration

来源：GitHub Issue #5（`[Engineering Foundation] Task 04 — Foundation Closeout & Main Integration`）

## 目标
1. 复核原用户工作区与仓库外备份完整，不将暂停的论文实验、私有文档或原始日志纳入公开仓库。
2. 通过官方 VeriLantern CLI 诚实收尾 `baseline-audit`、`baseline-consolidation`、`verilantern-integration` 与本任务 `foundation-closeout` 的生命周期与审核记录（避免历史任务以 `draft` 被下一窗口误重复领取，不伪造 `engine_executed` 或绕过门禁）。
3. 确认 `verilantern.toml` 与旧 Make 入口兼容，对至少一个仍使用旧 `base_soc.f` 的未迁移 SoC filelist 执行低开销 lint 检查，并执行轻量烟测及说明 `reporter = "exit_code"` 的自检/`$fatal` 判定依据。
4. 明确 `README.md` 与 `advanced-3d-renderer` 研发方向，输出新窗口最小交接包。
5. 严格遵守安全集成门禁：仅在获得主规划 Agent 最终审核确认、用户本地会话显式授权及 VL 受信任策略授权后，方可执行非强制 `--ff-only` 集成至 `main`；未获显式授权时停止于候选分支并如实报告。
