# Use the stock PDK constraints with tighter optimization targets only in PnR.
# Post-route STA independently uses the unmodified OpenLane base SDC.
source $::env(SCRIPTS_DIR)/base.sdc
set_max_fanout 4 [current_design]
set_max_transition 0.36 [current_design]
