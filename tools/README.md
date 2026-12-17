# 仿真帧检查

安装 Pillow 后，从仓库根目录运行。工具接受 PPM 和 PNG，读取 PPM 时同时在源文件旁生成 PNG。JSON 默认输出到终端，`--json-out` 可另存报告。

```sh
python -m pip install Pillow
python tools/frame_output_check.py sim/frame_output/home_left.ppm sim/frame_output/terminal.ppm --compare --json-out sim/frame_output/frame_summary.json
```

JSON 包含文件路径、格式、尺寸、生成的 PNG 路径、非黑像素比例、常见颜色和区域统计。`--compare` 按输入顺序比较相邻帧，报告像素变化比例与探点变化。

内置坐标针对 800×480 MCU Home 页面。标题区为 `(250,20)–(550,80)`，左右磁贴区域为 `(40,130)–(320,390)` 和 `(470,130)–(750,390)`。标题探点为 `(400,40)`，左右磁贴中心探点为 `(100,320)` 和 `(600,320)`，左右焦点边框探点为 `(60,140)` 和 `(500,140)`。其他尺寸仍可统计，区域名称按图像实际布局解读。

先看 JSON，再用图像复核。文件名只代表测试预期，如果 `terminal.ppm` 或 `state.ppm` 与 Home 帧的探点和像素差异接近，应记录捕获内容仍类似 Home。显示结论与 `scene`、`requested_page`、`swap_count` 等控制状态分别核实。
