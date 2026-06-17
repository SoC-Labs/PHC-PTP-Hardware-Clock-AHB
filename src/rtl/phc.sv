//-----------------------------------------------------------------------------
// SoCLabs PTP Hardware Clock — Top-Level (APB)
// - Wraps the PTP clock core and APB register interface.
// - Provides a single APB slave port for configuration and time access.
// - Generates PPS and alarm interrupt outputs.
// - Two-source hardware servo mux: selects between external servo source 0
//   (e.g. TideLink PTP) and source 1 (e.g. HA1588 servo), controlled by
//   the SERVO_CTRL register.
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
    // Hardware Servo Source 0 — Capture and Adjustment
    // (e.g. TideLink PTP autonomous servo)
    // --------------------------------------------------------------------------
    input  wire                     hw_capture_0_i,
    output wire             [47:0]  hw_cap_seconds_0_o,
    output wire             [29:0]  hw_cap_nanoseconds_0_o,
    output wire   [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds_0_o,
    input  wire                     hw_set_time_0_i,
    input  wire             [47:0]  hw_set_seconds_0_i,
    input  wire             [29:0]  hw_set_nanoseconds_0_i,
    input  wire                     hw_adj_valid_0_i,
    input  wire   [SYS_DATA_W-1:0]  hw_adj_ns_incr_frac_0_i,

    // --------------------------------------------------------------------------
    // Hardware Servo Source 1 — Capture and Adjustment
    // (e.g. HA1588 hardware servo)
    // --------------------------------------------------------------------------
    input  wire                     hw_capture_1_i,
    output wire             [47:0]  hw_cap_seconds_1_o,
    output wire             [29:0]  hw_cap_nanoseconds_1_o,
    output wire   [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds_1_o,
    input  wire                     hw_set_time_1_i,
    input  wire             [47:0]  hw_set_seconds_1_i,
    input  wire             [29:0]  hw_set_nanoseconds_1_i,
    input  wire                     hw_adj_valid_1_i,
    input  wire   [SYS_DATA_W-1:0]  hw_adj_ns_incr_frac_1_i,

    // --------------------------------------------------------------------------
    // Servo Status Inputs (directly from external servo, e.g. ha1588_servo)
    // --------------------------------------------------------------------------
    input  wire                     servo_locked_i,
    input  wire                     servo_phase_step_active_i,

    // --------------------------------------------------------------------------
    // Ethernet PTP Capture Inputs (from PTP event detector in Ethernet subsystem)
    // --------------------------------------------------------------------------
    input  wire                     eth_rx_capture,
    input  wire                     eth_tx_capture,

    // --------------------------------------------------------------------------
    // PPS Output (directly from clock core)
    // --------------------------------------------------------------------------
    output wire                     pps_out,

    // --------------------------------------------------------------------------
    // Live time outputs (combinational from the clock-core accumulator).
    // Used by external hardware servos (e.g. HA1588 in the ethernet
    // subsystem) that need PHC's current time as a reference to compute
    // an error term before driving the hw_set_*_1 / hw_adj_valid_1 ports.
    // --------------------------------------------------------------------------
    output wire             [47:0]  seconds_o,
    output wire             [29:0]  nanoseconds_o,
    output wire   [SYS_DATA_W-1:0]  sub_nanoseconds_o,

    // --------------------------------------------------------------------------
    // Servo configuration outputs (SERVO_CTRL/SYNC_INTERVAL registers ->
    // external hardware servo, e.g. HA1588 in the ethernet subsystem).
    // --------------------------------------------------------------------------
    output wire                     ha1588_servo_en_o,
    output wire             [29:0]  sync_interval_o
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

    // Run-state (clock core → APB regs, bug R5): true counter run state,
    // feeds STATUS[0] instead of the latched CTRL.enable request.
    logic                   running;

    // Captured time (clock core → APB regs)
    logic            [47:0] cap_seconds;
    logic            [29:0] cap_nanoseconds;
    logic [SYS_DATA_W-1:0]  cap_sub_nanoseconds;

    // Hardware-captured time (clock core → APB regs + both servo outputs)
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

    // Live time passthrough — external servos observe PHC's current time.
    assign seconds_o         = seconds;
    assign nanoseconds_o     = nanoseconds;
    assign sub_nanoseconds_o = sub_nanoseconds;

    // Servo-config passthrough — SERVO_CTRL.HA1588_SERVO_EN and SYNC_INTERVAL
    // (driven by u_apb_regs below) reach the external HA1588 servo.
    // Declared ahead of first use: a prior file in the sim flist leaves
    // `default_nettype none active, which forbids implicit-net creation.
    logic                   ha1588_servo_en;
    logic            [29:0] sync_interval;
    assign ha1588_servo_en_o = ha1588_servo_en;
    assign sync_interval_o   = sync_interval;

    // Hardware capture outputs — both sources see the same captured time
    assign hw_cap_seconds_0_o         = hw_cap_seconds;
    assign hw_cap_nanoseconds_0_o     = hw_cap_nanoseconds;
    assign hw_cap_sub_nanoseconds_0_o = hw_cap_sub_nanoseconds;
    assign hw_cap_seconds_1_o         = hw_cap_seconds;
    assign hw_cap_nanoseconds_1_o     = hw_cap_nanoseconds;
    assign hw_cap_sub_nanoseconds_1_o = hw_cap_sub_nanoseconds;

    // --------------------------------------------------------------------------
    // Servo Source Selection Mux
    // --------------------------------------------------------------------------

    // Configuration from APB registers
    logic                   servo_src_sel;
    // ha1588_servo_en and sync_interval (passed through to the external servo
    // via the register interface, not used internally) are declared earlier,
    // ahead of their passthrough assigns.

    // Muxed signals to clock core
    logic                   muxed_hw_capture;
    logic                   muxed_hw_set_time;
    logic            [47:0] muxed_hw_set_seconds;
    logic            [29:0] muxed_hw_set_nanoseconds;
    logic                   muxed_hw_adj_valid;
    logic [SYS_DATA_W-1:0]  muxed_hw_adj_ns_incr_frac;

    // Source selection mux: 0 = source 0 (e.g. TideLink), 1 = source 1 (e.g. HA1588)
    always_comb begin
        if (servo_src_sel) begin
            muxed_hw_capture          = hw_capture_1_i;
            muxed_hw_set_time         = hw_set_time_1_i;
            muxed_hw_set_seconds      = hw_set_seconds_1_i;
            muxed_hw_set_nanoseconds  = hw_set_nanoseconds_1_i;
            muxed_hw_adj_valid        = hw_adj_valid_1_i;
            muxed_hw_adj_ns_incr_frac = hw_adj_ns_incr_frac_1_i;
        end else begin
            muxed_hw_capture          = hw_capture_0_i;
            muxed_hw_set_time         = hw_set_time_0_i;
            muxed_hw_set_seconds      = hw_set_seconds_0_i;
            muxed_hw_set_nanoseconds  = hw_set_nanoseconds_0_i;
            muxed_hw_adj_valid        = hw_adj_valid_0_i;
            muxed_hw_adj_ns_incr_frac = hw_adj_ns_incr_frac_0_i;
        end
    end

    // --------------------------------------------------------------------------
    // ASIC sign-off bug 7: capture-trigger CDC into the PHC clk domain
    // --------------------------------------------------------------------------
    // The whole PHC runs on `clk` (= hclk), so the 109-bit hw_cap_* bus is
    // clk-coherent. The real CDC hazard is the *capture trigger*:
    //   - muxed_hw_capture ← hw_capture_1_i = rtc_time_one_pps (rtc_clk domain)
    //   - eth_rx_capture / eth_tx_capture    (MII mrx/mtx domains)
    // Each was fed straight into the hw_cap_* register enable in
    // phc_clock_core (`else if (hw_capture)` @ phc_clock_core.sv:196), so a
    // foreign-domain pulse clock-enabled a clk-domain 109-bit bank → enable
    // metastability and torn (off-by-one-second) snapshots across a counter
    // rollover. Bring each trigger into `clk` with a 2-FF synchronizer plus
    // a rising-edge detect, producing a clean single-clk capture pulse while
    // the time counter is stable. Triggers are reliably >= 1 clk wide here
    // (rtc <=100 MHz / MII 25 MHz into >=250 MHz hclk) so a level 2-FF +
    // edge-detect catches each event exactly once. NOTE: a coherent
    // "snapshot valid / clear-on-read" status bit for the eth path is a
    // documented follow-up (register-map/firmware contract change) — out of
    // scope for this CDC-safety fix.
    logic [2:0] hw_cap_cdc;
    logic [2:0] eth_rx_cap_cdc;
    logic [2:0] eth_tx_cap_cdc;
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            hw_cap_cdc     <= 3'b0;
            eth_rx_cap_cdc <= 3'b0;
            eth_tx_cap_cdc <= 3'b0;
        end else begin
            hw_cap_cdc     <= {hw_cap_cdc[1:0],     muxed_hw_capture};
            eth_rx_cap_cdc <= {eth_rx_cap_cdc[1:0], eth_rx_capture};
            eth_tx_cap_cdc <= {eth_tx_cap_cdc[1:0], eth_tx_capture};
        end
    end
    // bit0 = metastable sample, bit1 = resolved, bit2 = history for edge
    wire muxed_hw_capture_sync = hw_cap_cdc[1]     & ~hw_cap_cdc[2];
    wire eth_rx_capture_sync   = eth_rx_cap_cdc[1] & ~eth_rx_cap_cdc[2];
    wire eth_tx_capture_sync   = eth_tx_cap_cdc[1] & ~eth_tx_cap_cdc[2];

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
        .hw_capture         (muxed_hw_capture_sync),   // bug 7: clk-synced pulse

        // Increment configuration
        .ns_incr            (ns_incr),
        .ns_incr_frac       (ns_incr_frac),

        // Time set
        .set_seconds        (set_seconds),
        .set_nanoseconds    (set_nanoseconds),

        // Hardware servo adjustment (via source selection mux)
        .hw_set_time        (muxed_hw_set_time),
        .hw_set_seconds     (muxed_hw_set_seconds),
        .hw_set_nanoseconds (muxed_hw_set_nanoseconds),
        .hw_adj_valid       (muxed_hw_adj_valid),
        .hw_adj_ns_incr_frac(muxed_hw_adj_ns_incr_frac),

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
        .eth_rx_capture            (eth_rx_capture_sync),  // bug 7: clk-synced
        .eth_tx_capture            (eth_tx_capture_sync),  // bug 7: clk-synced
        .eth_rx_cap_seconds        (eth_rx_cap_seconds),
        .eth_rx_cap_nanoseconds    (eth_rx_cap_nanoseconds),
        .eth_rx_cap_sub_nanoseconds(eth_rx_cap_sub_nanoseconds),
        .eth_tx_cap_seconds        (eth_tx_cap_seconds),
        .eth_tx_cap_nanoseconds    (eth_tx_cap_nanoseconds),
        .eth_tx_cap_sub_nanoseconds(eth_tx_cap_sub_nanoseconds),

        // PPS
        .pps                (pps),

        // Run-state (bug R5)
        .running            (running)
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

        // Hardware capture input (clk-synced — bug 7; unused in apb_regs
        // today but kept consistent so no raw async trigger fans in here)
        .hw_capture         (muxed_hw_capture_sync),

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

        // Run-state ← clock core (bug R5)
        .running            (running),

        // Captured time ← clock core
        .cap_seconds        (cap_seconds),
        .cap_nanoseconds    (cap_nanoseconds),
        .cap_sub_nanoseconds(cap_sub_nanoseconds),

        // Hardware-captured time ← clock core
        .hw_cap_seconds        (hw_cap_seconds),
        .hw_cap_nanoseconds    (hw_cap_nanoseconds),
        .hw_cap_sub_nanoseconds(hw_cap_sub_nanoseconds),

        // Ethernet PTP capture (clk-synced — bug 7; unused in apb_regs today)
        .eth_rx_capture            (eth_rx_capture_sync),
        .eth_tx_capture            (eth_tx_capture_sync),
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
        .alarm_irq          (alarm_irq),

        // Servo configuration
        .servo_src_sel          (servo_src_sel),
        .ha1588_servo_en        (ha1588_servo_en),
        .sync_interval          (sync_interval),
        .servo_locked           (servo_locked_i),
        .servo_phase_step_active(servo_phase_step_active_i)
    );

endmodule
