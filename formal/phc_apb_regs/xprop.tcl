# VC Formal X-propagation script for phc_apb_regs
# Verifies that no X-state can propagate to any external output
# from valid reset.

# ── Analyze design ──────────────────────────────────────────────────────────
set PHC_HOME [file normalize [file dirname [info script]]/../..]

analyze -format sverilog \
    ${PHC_HOME}/src/rtl/phc_apb_regs.sv

# ── Elaborate ───────────────────────────────────────────────────────────────
elaborate -top phc_apb_regs \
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

# ── Run ─────────────────────────────────────────────────────────────────────
check_xprop -type {hold reset_value} -time_limit 900

# ── Report ──────────────────────────────────────────────────────────────────
report_xprop -verbose -file xprop_results.rpt
report_xprop -summary -file xprop_summary.rpt

exit
