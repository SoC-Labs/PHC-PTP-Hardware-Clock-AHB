# VC Formal X-propagation script for phc (top-level)
# Verifies that no X-state can propagate to any external output
# (APB slave, IRQs, PPS, servo capture outputs) from valid reset.
#
# Full hierarchy including all submodules.
# Updated for two-source servo mux.

# ── Analyze design ──────────────────────────────────────────────────────────
set PHC_HOME [file normalize [file dirname [info script]]/../..]

analyze -format sverilog \
    ${PHC_HOME}/src/rtl/phc_clock_core.sv \
    ${PHC_HOME}/src/rtl/phc_apb_regs.sv \
    ${PHC_HOME}/src/rtl/phc.sv

# ── Elaborate ───────────────────────────────────────────────────────────────
elaborate -top phc \
    -parameter SYS_DATA_W 32 \
    -parameter APB_ADDR_W 12

# ── Clock and reset ─────────────────────────────────────────────────────────
clock clk
reset -expression {!resetn}

# ── X-propagation checks ───────────────────────────────────────────────────
set_xprop_check -effort high

# Assume APB inputs are valid
assume -name psel_valid    {psel    !== 1'bx}
assume -name penable_valid {penable !== 1'bx}
assume -name pwrite_valid  {pwrite  !== 1'bx}

# Assume servo source 0 inputs are valid
assume -name hw_capture_0_valid       {hw_capture_0_i       !== 1'bx}
assume -name hw_set_time_0_valid      {hw_set_time_0_i      !== 1'bx}
assume -name hw_adj_valid_0_valid     {hw_adj_valid_0_i     !== 1'bx}

# Assume servo source 1 inputs are valid
assume -name hw_capture_1_valid       {hw_capture_1_i       !== 1'bx}
assume -name hw_set_time_1_valid      {hw_set_time_1_i      !== 1'bx}
assume -name hw_adj_valid_1_valid     {hw_adj_valid_1_i     !== 1'bx}

# Assume servo status inputs are valid
assume -name servo_locked_valid       {servo_locked_i             !== 1'bx}
assume -name servo_phase_step_valid   {servo_phase_step_active_i  !== 1'bx}

# ── Run ─────────────────────────────────────────────────────────────────────
check_xprop -type {hold reset_value} -time_limit 900

# ── Report ──────────────────────────────────────────────────────────────────
report_xprop -verbose -file xprop_results.rpt
report_xprop -summary -file xprop_summary.rpt

exit
