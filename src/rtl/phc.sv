//-----------------------------------------------------------------------------
// SoCLabs PTP Hardware Clock — Top-Level (APB)
// - Wraps the PTP clock core and APB register interface.
// - Provides a single APB slave port for configuration and time access.
// - Generates PPS and alarm interrupt outputs.
//
// Designed for clock frequencies of 200–250 MHz.
//
// A joint work commissioned on behalf of SoC Labs, under Arm Academic Access license.
//
// Contributors
//
// David Mapstone (d.a.mapstone@soton.ac.uk)
//
// Copyright 2026, SoC Labs (www.soclabs.org)
//-----------------------------------------------------------------------------

module phc #(
    parameter SYS_DATA_W = 32,
    parameter APB_ADDR_W = 12,
    parameter [7:0] DEFAULT_NS_INCR = 8'd4      // 4 ns for 250 MHz
)(
    // --------------------------------------------------------------------------
    // Clock and Reset
    // --------------------------------------------------------------------------
    input  logic                    clk,
    input  logic                    resetn,

    // --------------------------------------------------------------------------
    // APB Slave Interface (Configuration and Status Registers)
    // --------------------------------------------------------------------------
    input  logic                    psel,
    input  logic                    penable,
    input  logic                    pwrite,
    input  logic   [APB_ADDR_W-1:0] paddr,
    input  logic   [SYS_DATA_W-1:0] pwdata,
    output wire    [SYS_DATA_W-1:0] prdata,
    output wire                     pready,
    output wire                     pslverr,

    // --------------------------------------------------------------------------
    // Interrupt Outputs
    // --------------------------------------------------------------------------
    output wire                     pps_irq,
    output wire                     alarm_irq,

    // --------------------------------------------------------------------------
    // Hardware Capture Input (from external source, e.g. TideLink PTP)
    // --------------------------------------------------------------------------
    input  wire                     hw_capture,

    // --------------------------------------------------------------------------
    // Hardware Capture Outputs (direct wire to autonomous servo)
    // --------------------------------------------------------------------------
    output wire             [47:0]  hw_cap_seconds_o,
    output wire             [29:0]  hw_cap_nanoseconds_o,
    output wire   [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds_o,

    // --------------------------------------------------------------------------
    // Hardware Servo Adjustment Inputs (from autonomous servo)
    // --------------------------------------------------------------------------
    input  wire                     hw_set_time_i,
    input  wire             [47:0]  hw_set_seconds_i,
    input  wire             [29:0]  hw_set_nanoseconds_i,
    input  wire                     hw_adj_valid_i,
    input  wire   [SYS_DATA_W-1:0]  hw_adj_ns_incr_frac_i,

    // --------------------------------------------------------------------------
    // Ethernet PTP Capture Inputs (from PTP event detector in Ethernet subsystem)
    // --------------------------------------------------------------------------
    input  wire                     eth_rx_capture,
    input  wire                     eth_tx_capture,

    // --------------------------------------------------------------------------
    // PPS Output (directly from clock core)
    // --------------------------------------------------------------------------
    output wire                     pps_out
);

    // --------------------------------------------------------------------------
    // Internal Wiring
    // --------------------------------------------------------------------------

    // Control signals (APB regs → clock core)
    logic                   ctrl_enable;
    logic                   ctrl_set_time;
    logic                   ctrl_capture;
    logic             [7:0] ns_incr;
    logic [SYS_DATA_W-1:0]  ns_incr_frac;
    logic            [47:0] set_seconds;
    logic            [29:0] set_nanoseconds;

    // Current time (clock core → APB regs)
    logic            [47:0] seconds;
    logic            [29:0] nanoseconds;
    logic [SYS_DATA_W-1:0]  sub_nanoseconds;

    // Captured time (clock core → APB regs)
    logic            [47:0] cap_seconds;
    logic            [29:0] cap_nanoseconds;
    logic [SYS_DATA_W-1:0]  cap_sub_nanoseconds;

    // Hardware-captured time (clock core → APB regs)
    logic            [47:0] hw_cap_seconds;
    logic            [29:0] hw_cap_nanoseconds;
    logic [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds;

    // Ethernet PTP RX captured time (clock core → APB regs)
    logic            [47:0] eth_rx_cap_seconds;
    logic            [29:0] eth_rx_cap_nanoseconds;
    logic [SYS_DATA_W-1:0]  eth_rx_cap_sub_nanoseconds;

    // Ethernet PTP TX captured time (clock core → APB regs)
    logic            [47:0] eth_tx_cap_seconds;
    logic            [29:0] eth_tx_cap_nanoseconds;
    logic [SYS_DATA_W-1:0]  eth_tx_cap_sub_nanoseconds;

    // PPS (clock core → APB regs and output)
    logic                   pps;

    // Alarm (APB regs output)
    logic                   alarm_hit;

    assign pps_out = pps;

    // Hardware capture direct outputs (bypass APB for low-latency servo access)
    assign hw_cap_seconds_o         = hw_cap_seconds;
    assign hw_cap_nanoseconds_o     = hw_cap_nanoseconds;
    assign hw_cap_sub_nanoseconds_o = hw_cap_sub_nanoseconds;

    // --------------------------------------------------------------------------
    // PTP Clock Core Instance
    // --------------------------------------------------------------------------
    phc_clock_core #(
        .SYS_DATA_W (SYS_DATA_W)
    ) u_clock_core (
        .clk                (clk),
        .resetn             (resetn),

        // Control
        .enable             (ctrl_enable),
        .set_time           (ctrl_set_time),
        .capture            (ctrl_capture),
        .hw_capture         (hw_capture),

        // Increment configuration
        .ns_incr            (ns_incr),
        .ns_incr_frac       (ns_incr_frac),

        // Time set
        .set_seconds        (set_seconds),
        .set_nanoseconds    (set_nanoseconds),

        // Hardware servo adjustment
        .hw_set_time        (hw_set_time_i),
        .hw_set_seconds     (hw_set_seconds_i),
        .hw_set_nanoseconds (hw_set_nanoseconds_i),
        .hw_adj_valid       (hw_adj_valid_i),
        .hw_adj_ns_incr_frac(hw_adj_ns_incr_frac_i),

        // Current time
        .seconds            (seconds),
        .nanoseconds        (nanoseconds),
        .sub_nanoseconds    (sub_nanoseconds),

        // Captured time
        .cap_seconds        (cap_seconds),
        .cap_nanoseconds    (cap_nanoseconds),
        .cap_sub_nanoseconds(cap_sub_nanoseconds),

        // Hardware-captured time
        .hw_cap_seconds        (hw_cap_seconds),
        .hw_cap_nanoseconds    (hw_cap_nanoseconds),
        .hw_cap_sub_nanoseconds(hw_cap_sub_nanoseconds),

        // Ethernet PTP capture
        .eth_rx_capture            (eth_rx_capture),
        .eth_tx_capture            (eth_tx_capture),
        .eth_rx_cap_seconds        (eth_rx_cap_seconds),
        .eth_rx_cap_nanoseconds    (eth_rx_cap_nanoseconds),
        .eth_rx_cap_sub_nanoseconds(eth_rx_cap_sub_nanoseconds),
        .eth_tx_cap_seconds        (eth_tx_cap_seconds),
        .eth_tx_cap_nanoseconds    (eth_tx_cap_nanoseconds),
        .eth_tx_cap_sub_nanoseconds(eth_tx_cap_sub_nanoseconds),

        // PPS
        .pps                (pps)
    );

    // --------------------------------------------------------------------------
    // APB Register Interface Instance
    // --------------------------------------------------------------------------
    phc_apb_regs #(
        .SYS_DATA_W      (SYS_DATA_W),
        .APB_ADDR_W      (APB_ADDR_W),
        .DEFAULT_NS_INCR (DEFAULT_NS_INCR)
    ) u_apb_regs (
        .clk                (clk),
        .resetn             (resetn),

        // APB slave
        .psel               (psel),
        .penable            (penable),
        .pwrite             (pwrite),
        .paddr              (paddr),
        .pwdata             (pwdata),
        .prdata             (prdata),
        .pready             (pready),
        .pslverr            (pslverr),

        // Hardware capture input
        .hw_capture         (hw_capture),

        // Control outputs → clock core
        .ctrl_enable        (ctrl_enable),
        .ctrl_set_time      (ctrl_set_time),
        .ctrl_capture       (ctrl_capture),
        .ns_incr            (ns_incr),
        .ns_incr_frac       (ns_incr_frac),
        .set_seconds        (set_seconds),
        .set_nanoseconds    (set_nanoseconds),

        // Current time ← clock core
        .seconds            (seconds),
        .nanoseconds        (nanoseconds),
        .sub_nanoseconds    (sub_nanoseconds),

        // Captured time ← clock core
        .cap_seconds        (cap_seconds),
        .cap_nanoseconds    (cap_nanoseconds),
        .cap_sub_nanoseconds(cap_sub_nanoseconds),

        // Hardware-captured time ← clock core
        .hw_cap_seconds        (hw_cap_seconds),
        .hw_cap_nanoseconds    (hw_cap_nanoseconds),
        .hw_cap_sub_nanoseconds(hw_cap_sub_nanoseconds),

        // Ethernet PTP capture
        .eth_rx_capture            (eth_rx_capture),
        .eth_tx_capture            (eth_tx_capture),
        .eth_rx_cap_seconds        (eth_rx_cap_seconds),
        .eth_rx_cap_nanoseconds    (eth_rx_cap_nanoseconds),
        .eth_rx_cap_sub_nanoseconds(eth_rx_cap_sub_nanoseconds),
        .eth_tx_cap_seconds        (eth_tx_cap_seconds),
        .eth_tx_cap_nanoseconds    (eth_tx_cap_nanoseconds),
        .eth_tx_cap_sub_nanoseconds(eth_tx_cap_sub_nanoseconds),

        // PPS ← clock core
        .pps                (pps),

        // Alarm
        .alarm_hit          (alarm_hit),

        // IRQs
        .pps_irq            (pps_irq),
        .alarm_irq          (alarm_irq)
    );

endmodule
