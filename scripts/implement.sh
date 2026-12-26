#!/bin/bash
set -euo pipefail
mkdir -p reports build
python3 sim/programs.py
iverilog -g2012 -s demo_tb -o build/demo rtl/*.sv fpga/demo.sv sim/demo_tb.sv
vvp build/demo
yowasp-yosys -p 'read_verilog -sv rtl/*.sv fpga/demo.sv; synth_ecp5 -top demo -json build/demo.json; check -assert; stat' >reports/ecp5.log
yowasp-nextpnr-ecp5 --25k --package CABGA381 --json build/demo.json --textcfg build/demo.config --freq 25 --seed 1 --lpf-allow-unconstrained >reports/route.log 2>&1
yowasp-ecppack build/demo.config build/demo.bit
yowasp-yosys -p 'read_verilog -sv rtl/*.sv; synth -top soc -flatten -noabc; dfflibmap -liberty build/sky.lib; abc -liberty build/sky.lib; clean; stat -liberty build/sky.lib; write_verilog -noattr -noexpr build/sky.v' > reports/sky.log
yowasp-yosys -p 'read_liberty -ignore_miss_func build/sky.lib; write_verilog -noattr build/models.v' >reports/models.log
iverilog -g2012 -s netlist_tb -o build/skycheck build/models.v build/sky.v sim/netlist_tb.sv
vvp build/skycheck | tee reports/skytest.txt
