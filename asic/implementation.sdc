# Use the stock PDK constraints with tighter optimization targets only in PnR.
# Post-route STA independently uses the unmodified OpenLane base SDC.
source $::env(SCRIPTS_DIR)/base.sdc
set_max_fanout 4 [current_design]
set_max_transition 0.36 [current_design]
# Reserve margin for late clock arrival on input paths in the slow corner.
# Preserve the 8 ns maximum input delay. Sign-off uses base.sdc independently.
set_input_delay -min 2.5 -clock $clocks $all_inputs_wo_clk_rst
