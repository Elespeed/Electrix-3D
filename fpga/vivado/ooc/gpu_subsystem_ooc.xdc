# OOC 综合把核心域和像素域建模为独立时钟，域间通过同步器和异步 FIFO 传递。
# 系统集成若使用同源分频时钟，由系统约束声明实际时钟关系。
create_clock -name core_clk -period 20.000 [get_ports core_clk]
create_clock -name pixel_clk -period 40.000 [get_ports pixel_clk]
set_clock_groups -asynchronous -group [get_clocks core_clk] -group [get_clocks pixel_clk]
