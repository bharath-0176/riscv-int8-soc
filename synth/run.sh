#!/bin/bash
set -eu
mkdir -p reports build
for top in controller soc; do
  yosys -p "read_verilog -sv rtl/*.sv; synth -top $top -flatten -noabc; check -assert; stat; write_verilog build/$top.v" > "build/$top.log"
  cp "build/$top.log" "reports/$top.log"
  tail -25 "reports/$top.log"
done
