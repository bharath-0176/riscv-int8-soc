N ?= 4
.PHONY: test trace
test:
	mkdir -p build
	python3 sim/vectors.py $(N) > build/vectors.txt
	iverilog -g2012 -Wall -s tb -Ptb.N=$(N) -o build/test rtl/*.sv sim/tb.sv
	vvp build/test $(FLAGS)
trace: FLAGS = +trace
trace: test
.PHONY: controller check
controller:
	mkdir -p build
	iverilog -g2012 -Wall -s controller_tb -Pcontroller_tb.N=$(N) -o build/controller rtl/*.sv sim/controller_tb.sv
	vvp build/controller
check:
	$(MAKE) test controller N=2
	$(MAKE) test controller N=4

.PHONY: soc
soc:
	mkdir -p build
	sh scripts/reference.sh > build/reference.txt
	iverilog -g2012 -Wall -s soc_tb -o build/soc rtl/*.sv sim/soc_tb.sv
	vvp build/soc
check: soc
.PHONY: bench synth
bench: soc
	python3 sim/programs.py
	iverilog -g2012 -s bench -o build/bench rtl/*.sv sim/bench.sv
	vvp build/bench
synth:
	bash synth/run.sh
check: bench
.PHONY: isa
isa:
	mkdir -p build
	python3 sim/isa.py
	iverilog -g2012 -s isa_tb -o build/isa rtl/*.sv sim/isa_tb.sv
	vvp build/isa
check: isa
.PHONY: activity
activity:
	mkdir -p build
	iverilog -g2012 -s activity -o build/activity rtl/pe.sv sim/activity.sv
	vvp build/activity
check: activity
.PHONY: netlist
netlist:
	python3 sim/programs.py
	iverilog -g2012 -s netlist_tb -o build/netcheck build/soc.v sim/netlist_tb.sv
	vvp build/netcheck
