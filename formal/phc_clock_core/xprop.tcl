# VC Formal X-propagation script for phc_clock_core
# Verifies that no X-state can propagate to any external output
# from valid reset.

# ── Analyze design ──────────────────────────────────────────────────────────
set PHC_HOME [file normalize [file dirname [info script]]/../..]

analyze -format sverilog \
    ${PHC_HOME}/src/rtl/phc_clock_core.sv

# ── Elaborate ───────────────────────────────────────────────────────────────
elaborate -top phc_clock_core \
    -parameter SYS_DATA_W 32

# ── Clock and reset ─────────────────────────────────────────────────────────
clock clk
reset -expression {!resetn}

# ── X-propagation checks ───────────────────────────────────────────────────
set_xprop_check -effort high

# Assume control inputs are valid
assume -name enable_valid   {enable   !== 1'bx}
assume -name set_time_valid {set_time !== 1'bx}
assume -name capture_valid  {capture  !== 1'bx}

# ── Run ─────────────────────────────────────────────────────────────────────
check_xprop -type {hold reset_value} -time_limit 900

# ── Report ──────────────────────────────────────────────────────────────────
report_xprop -verbose -file xprop_results.rpt
report_xprop -summary -file xprop_summary.rpt

exit
