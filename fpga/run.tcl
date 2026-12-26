# Run from project root using vivado -mode batch -source fpga/run.tcl
read_verilog -sv [glob rtl/*.sv]
synth_design -top controller -part xc7a100tcsg324-1 -mode out_of_context
create_clock -period 10.0 [get_ports clk]
opt_design
place_design
route_design
report_utilization -file reports/fpga_utilization.txt
report_timing_summary -file reports/fpga_timing.txt
write_checkpoint -force build/controller.dcp
