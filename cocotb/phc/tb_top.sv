// Cocotb wrapper for phc (APB top-level) integration testing
module tb_top #(
    parameter SYS_DATA_W = 32,
    parameter APB_ADDR_W = 12,
    parameter [7:0] DEFAULT_NS_INCR = 8'd4
)(
    input  logic                    clk,
    input  logic                    resetn,

    // APB interface
    input  logic                    psel,
    input  logic                    penable,
    input  logic                    pwrite,
    input  logic   [APB_ADDR_W-1:0] paddr,
    input  logic   [SYS_DATA_W-1:0] pwdata,
    output logic   [SYS_DATA_W-1:0] prdata,
    output logic                    pready,
    output logic                    pslverr,

    // Hardware servo source 0
    input  logic                    hw_capture_0_i,
    input  logic                    hw_set_time_0_i,
    input  logic             [47:0] hw_set_seconds_0_i,
    input  logic             [29:0] hw_set_nanoseconds_0_i,
    input  logic                    hw_adj_valid_0_i,
    input  logic [SYS_DATA_W-1:0]   hw_adj_ns_incr_frac_0_i,

    // Hardware servo source 1
    input  logic                    hw_capture_1_i,
    input  logic                    hw_set_time_1_i,
    input  logic             [47:0] hw_set_seconds_1_i,
    input  logic             [29:0] hw_set_nanoseconds_1_i,
    input  logic                    hw_adj_valid_1_i,
    input  logic [SYS_DATA_W-1:0]   hw_adj_ns_incr_frac_1_i,

    // Servo status inputs
    input  logic                    servo_locked_i,
    input  logic                    servo_phase_step_active_i,

    // Ethernet PTP capture inputs
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,

    // IRQ outputs
    output logic                    pps_irq,
    output logic                    alarm_irq,

    // PPS output
    output logic                    pps_out
);

    // HW capture outputs (exposed for cocotb observation)
    wire [47:0]          hw_cap_seconds_0_o;
    wire [29:0]          hw_cap_nanoseconds_0_o;
    wire [SYS_DATA_W-1:0] hw_cap_sub_nanoseconds_0_o;
    wire [47:0]          hw_cap_seconds_1_o;
    wire [29:0]          hw_cap_nanoseconds_1_o;
    wire [SYS_DATA_W-1:0] hw_cap_sub_nanoseconds_1_o;

    phc #(
        .SYS_DATA_W      (SYS_DATA_W),
        .APB_ADDR_W      (APB_ADDR_W),
        .DEFAULT_NS_INCR (DEFAULT_NS_INCR)
    ) u_dut (
        .clk             (clk),
        .resetn          (resetn),
        .psel            (psel),
        .penable         (penable),
        .pwrite          (pwrite),
        .paddr           (paddr),
        .pwdata          (pwdata),
        .prdata          (prdata),
        .pready          (pready),
        .pslverr         (pslverr),

        // Servo source 0
        .hw_capture_0_i             (hw_capture_0_i),
        .hw_cap_seconds_0_o         (hw_cap_seconds_0_o),
        .hw_cap_nanoseconds_0_o     (hw_cap_nanoseconds_0_o),
        .hw_cap_sub_nanoseconds_0_o (hw_cap_sub_nanoseconds_0_o),
        .hw_set_time_0_i            (hw_set_time_0_i),
        .hw_set_seconds_0_i         (hw_set_seconds_0_i),
        .hw_set_nanoseconds_0_i     (hw_set_nanoseconds_0_i),
        .hw_adj_valid_0_i           (hw_adj_valid_0_i),
        .hw_adj_ns_incr_frac_0_i    (hw_adj_ns_incr_frac_0_i),

        // Servo source 1
        .hw_capture_1_i             (hw_capture_1_i),
        .hw_cap_seconds_1_o         (hw_cap_seconds_1_o),
        .hw_cap_nanoseconds_1_o     (hw_cap_nanoseconds_1_o),
        .hw_cap_sub_nanoseconds_1_o (hw_cap_sub_nanoseconds_1_o),
        .hw_set_time_1_i            (hw_set_time_1_i),
        .hw_set_seconds_1_i         (hw_set_seconds_1_i),
        .hw_set_nanoseconds_1_i     (hw_set_nanoseconds_1_i),
        .hw_adj_valid_1_i           (hw_adj_valid_1_i),
        .hw_adj_ns_incr_frac_1_i    (hw_adj_ns_incr_frac_1_i),

        // Servo status
        .servo_locked_i             (servo_locked_i),
        .servo_phase_step_active_i  (servo_phase_step_active_i),

        // Ethernet PTP capture
        .eth_rx_capture  (eth_rx_capture),
        .eth_tx_capture  (eth_tx_capture),

        // IRQs and PPS
        .pps_irq         (pps_irq),
        .alarm_irq       (alarm_irq),
        .pps_out         (pps_out)
    );

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
