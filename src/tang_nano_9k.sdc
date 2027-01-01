create_clock -name sys_clk -period 37.037 [get_ports {sys_clk}]
set_false_path -from [get_ports {sys_rst_n}]