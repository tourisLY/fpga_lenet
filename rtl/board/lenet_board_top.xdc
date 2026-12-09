# -----------------------------------------------------------------------------
# lenet_board_top.xdc
# AXU3EGB / xazu3eg-sfvc784-1-i
# 第一版最小约束：时钟、key、led、UART
# -----------------------------------------------------------------------------

# 200MHz 差分系统时钟
set_property PACKAGE_PIN AE5 [get_ports sys_clk_p]
set_property PACKAGE_PIN AF5 [get_ports sys_clk_n]
set_property IOSTANDARD DIFF_SSTL12 [get_ports sys_clk_p]
set_property IOSTANDARD DIFF_SSTL12 [get_ports sys_clk_n]

create_clock -period 5.000 -name sys_clk_p -waveform {0.000 2.500} [get_ports sys_clk_p]

# LED，低有效还是高有效以板子为准；当前 RTL 里按 active-high 写
set_property PACKAGE_PIN AE12 [get_ports led]
set_property IOSTANDARD LVCMOS33 [get_ports led]

# KEY，低有效
set_property PACKAGE_PIN AF12 [get_ports key]
set_property IOSTANDARD LVCMOS33 [get_ports key]
set_property PULLTYPE PULLUP [get_ports key]

# PL UART，接板载 CP2102 的 PL 通道
# uart_tx : FPGA -> CP2102 RX
# uart_rx : CP2102 TX -> FPGA
set_property PACKAGE_PIN AH12 [get_ports uart_tx]
set_property PACKAGE_PIN AH11 [get_ports uart_rx]
set_property IOSTANDARD LVCMOS33 [get_ports uart_tx]
set_property IOSTANDARD LVCMOS33 [get_ports uart_rx]
set_property PULLTYPE PULLUP [get_ports uart_rx]

# 第一版 key/UART 都是低速异步信号，先按 false path 处理
set_false_path -from [get_ports key]
set_false_path -from [get_ports uart_rx]
set_false_path -to   [get_ports uart_tx]
