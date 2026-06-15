//-----------------------------------------------------------------------------
// SoCLabs PTP Hardware Clock — AHB Wrapper (PHC_AHB)
// - Wraps the phc top-level and adds a cmsdk_ahb_to_apb bridge so that
//   the APB configuration/status registers are accessible via an AHB
//   slave port.
// - Exposes two hardware servo source ports for the source selection mux.
//
// Interfaces:
//   ahbs_*    — AHB slave for configuration registers (via AHB-to-APB bridge)
//   hw_*_0_*  — Hardware servo source 0 (e.g. TideLink PTP)
//   hw_*_1_*  — Hardware servo source 1 (e.g. HA1588 servo)
//
// A joint work commissioned on behalf of SoC Labs, under Arm Academic Access license.
//
// Contributors
//
// David Mapstone (d.a.mapstone@soton.ac.uk)
//
// Copyright 2026, SoC Labs (www.soclabs.org)
//-----------------------------------------------------------------------------

module PHC_AHB #(
    parameter SYS_DATA_W = 32,
    parameter APB_ADDR_W = 12,
    parameter [7:0] DEFAULT_NS_INCR = 8'd4      // 4 ns for 250 MHz
)(
    // --------------------------------------------------------------------------
    // Clock and Reset
    // --------------------------------------------------------------------------
    input  wire                     hclk,
    input  wire                     hresetn,

    // --------------------------------------------------------------------------
    // AHB Slave Interface — Configuration registers (via AHB-to-APB bridge)
    // --------------------------------------------------------------------------
    input  wire                     ahbs_hsel,
    input  wire                     ahbs_hready,
    input  wire               [1:0] ahbs_htrans,
    input  wire               [2:0] ahbs_hsize,
    input  wire                     ahbs_hwrite,
    input  wire    [APB_ADDR_W-1:0] ahbs_haddr,
    input  wire    [SYS_DATA_W-1:0] ahbs_hwdata,
    output wire                     ahbs_hreadyout,
    output wire                     ahbs_hresp,
    output wire    [SYS_DATA_W-1:0] ahbs_hrdata,

    // --------------------------------------------------------------------------
    // Hardware Servo Source 0 — Capture and Adjustment
    // (e.g. TideLink PTP autonomous servo)
    // --------------------------------------------------------------------------
    input  wire                     hw_capture_0,
    output wire             [47:0]  hw_cap_seconds_0_o,
    output wire             [29:0]  hw_cap_nanoseconds_0_o,
    output wire   [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds_0_o,
    input  wire                     hw_set_time_0,
    input  wire             [47:0]  hw_set_seconds_0,
    input  wire             [29:0]  hw_set_nanoseconds_0,
    input  wire                     hw_adj_valid_0,
    input  wire   [SYS_DATA_W-1:0]  hw_adj_ns_incr_frac_0,

    // --------------------------------------------------------------------------
    // Hardware Servo Source 1 — Capture and Adjustment
    // (e.g. HA1588 hardware servo)
    // --------------------------------------------------------------------------
    input  wire                     hw_capture_1,
    output wire             [47:0]  hw_cap_seconds_1_o,
    output wire             [29:0]  hw_cap_nanoseconds_1_o,
    output wire   [SYS_DATA_W-1:0]  hw_cap_sub_nanoseconds_1_o,
    input  wire                     hw_set_time_1,
    input  wire             [47:0]  hw_set_seconds_1,
    input  wire             [29:0]  hw_set_nanoseconds_1,
    input  wire                     hw_adj_valid_1,
    input  wire   [SYS_DATA_W-1:0]  hw_adj_ns_incr_frac_1,

    // --------------------------------------------------------------------------
    // Servo Status Inputs (from external servo)
    // --------------------------------------------------------------------------
    input  wire                     servo_locked,
    input  wire                     servo_phase_step_active,

    // --------------------------------------------------------------------------
    // Ethernet PTP Capture Inputs (from PTP event detector in Ethernet subsystem)
    // --------------------------------------------------------------------------
    input  wire                     eth_rx_capture,
    input  wire                     eth_tx_capture,

    // --------------------------------------------------------------------------
    // Interrupt Outputs
    // --------------------------------------------------------------------------
    output wire                     pps_irq,
    output wire                     alarm_irq,

    // --------------------------------------------------------------------------
    // PPS Output
    // --------------------------------------------------------------------------
    output wire                     pps_out,

    // --------------------------------------------------------------------------
    // Live time outputs (combinational from the clock-core accumulator).
    // External hardware servos (e.g. HA1588 in an ethernet subsystem)
    // consume these to compute the error term before driving hw_set/adj_*.
    // --------------------------------------------------------------------------
    output wire             [47:0]  seconds_o,
    output wire             [29:0]  nanoseconds_o,
    output wire   [SYS_DATA_W-1:0]  sub_nanoseconds_o,

    // --------------------------------------------------------------------------
    // Servo configuration outputs (SERVO_CTRL/SYNC_INTERVAL -> external servo)
    // --------------------------------------------------------------------------
    output wire                     ha1588_servo_en_o,
    output wire             [29:0]  sync_interval_o
);

    // --------------------------------------------------------------------------
    // Internal APB bus wires (bridge → phc APB slave)
    // --------------------------------------------------------------------------
    wire [APB_ADDR_W-1:0] apb_paddr;
    wire                  apb_psel;
    wire                  apb_penable;
    wire                  apb_pwrite;
    wire [SYS_DATA_W-1:0] apb_pwdata;
    wire [SYS_DATA_W-1:0] apb_prdata;
    wire                  apb_pready;
    wire                  apb_pslverr;

    // --------------------------------------------------------------------------
    // AHB-to-APB Bridge (CMSDK)
    // --------------------------------------------------------------------------
    cmsdk_ahb_to_apb #(
        .ADDRWIDTH      (APB_ADDR_W),
        .REGISTER_RDATA (1),
        .REGISTER_WDATA (0)
    ) u_ahb_to_apb (
        // AHB Slave side
        .HCLK      (hclk),
        .HRESETn   (hresetn),
        .PCLKEN    (1'b1),

        .HSEL      (ahbs_hsel),
        .HADDR     (ahbs_haddr),
        .HTRANS    (ahbs_htrans),
        .HSIZE     (ahbs_hsize),
        .HPROT     (4'b0011),
        .HWRITE    (ahbs_hwrite),
        .HREADY    (ahbs_hready),
        .HWDATA    (ahbs_hwdata),

        .HREADYOUT (ahbs_hreadyout),
        .HRDATA    (ahbs_hrdata),
        .HRESP     (ahbs_hresp),

        // APB Master side
        .PADDR     (apb_paddr),
        .PSEL      (apb_psel),
        .PENABLE   (apb_penable),
        .PWRITE    (apb_pwrite),
        .PSTRB     (),
        .PPROT     (),
        .PWDATA    (apb_pwdata),
        .APBACTIVE (),

        .PRDATA    (apb_prdata),
        .PREADY    (apb_pready),
        .PSLVERR   (apb_pslverr)
    );

    // --------------------------------------------------------------------------
    // PHC Instance
    // --------------------------------------------------------------------------
    phc #(
        .SYS_DATA_W      (SYS_DATA_W),
        .APB_ADDR_W      (APB_ADDR_W),
        .DEFAULT_NS_INCR (DEFAULT_NS_INCR)
    ) u_phc (
        .clk             (hclk),
        .resetn          (hresetn),

        // APB Slave — from bridge
        .psel            (apb_psel),
        .penable         (apb_penable),
        .pwrite          (apb_pwrite),
        .paddr           (apb_paddr),
        .pwdata          (apb_pwdata),
        .prdata          (apb_prdata),
        .pready          (apb_pready),
        .pslverr         (apb_pslverr),

        // Hardware servo source 0
        .hw_capture_0_i             (hw_capture_0),
        .hw_cap_seconds_0_o         (hw_cap_seconds_0_o),
        .hw_cap_nanoseconds_0_o     (hw_cap_nanoseconds_0_o),
        .hw_cap_sub_nanoseconds_0_o (hw_cap_sub_nanoseconds_0_o),
        .hw_set_time_0_i            (hw_set_time_0),
        .hw_set_seconds_0_i         (hw_set_seconds_0),
        .hw_set_nanoseconds_0_i     (hw_set_nanoseconds_0),
        .hw_adj_valid_0_i           (hw_adj_valid_0),
        .hw_adj_ns_incr_frac_0_i    (hw_adj_ns_incr_frac_0),

        // Hardware servo source 1
        .hw_capture_1_i             (hw_capture_1),
        .hw_cap_seconds_1_o         (hw_cap_seconds_1_o),
        .hw_cap_nanoseconds_1_o     (hw_cap_nanoseconds_1_o),
        .hw_cap_sub_nanoseconds_1_o (hw_cap_sub_nanoseconds_1_o),
        .hw_set_time_1_i            (hw_set_time_1),
        .hw_set_seconds_1_i         (hw_set_seconds_1),
        .hw_set_nanoseconds_1_i     (hw_set_nanoseconds_1),
        .hw_adj_valid_1_i           (hw_adj_valid_1),
        .hw_adj_ns_incr_frac_1_i    (hw_adj_ns_incr_frac_1),

        // Servo status
        .servo_locked_i             (servo_locked),
        .servo_phase_step_active_i  (servo_phase_step_active),

        // Ethernet PTP capture
        .eth_rx_capture  (eth_rx_capture),
        .eth_tx_capture  (eth_tx_capture),

        // Interrupts
        .pps_irq         (pps_irq),
        .alarm_irq       (alarm_irq),

        // PPS output
        .pps_out         (pps_out),

        // Live time outputs
        .seconds_o           (seconds_o),
        .nanoseconds_o       (nanoseconds_o),
        .sub_nanoseconds_o   (sub_nanoseconds_o),

        // Servo configuration outputs
        .ha1588_servo_en_o   (ha1588_servo_en_o),
        .sync_interval_o     (sync_interval_o)
    );

endmodule
