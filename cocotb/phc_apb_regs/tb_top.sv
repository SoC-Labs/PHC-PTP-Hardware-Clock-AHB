// Cocotb wrapper for phc_apb_regs standalone testing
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

    // Hardware capture input
    input  logic                    hw_capture,

    // Clock core sideband stimulus
    input  logic             [47:0] seconds,
    input  logic             [29:0] nanoseconds,
    input  logic [SYS_DATA_W-1:0]   sub_nanoseconds,
    input  logic                    running,
    input  logic             [47:0] cap_seconds,
    input  logic             [29:0] cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   cap_sub_nanoseconds,
    input  logic             [47:0] hw_cap_seconds,
    input  logic             [29:0] hw_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   hw_cap_sub_nanoseconds,

    // Ethernet PTP capture inputs
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,
    input  logic             [47:0] eth_rx_cap_seconds,
    input  logic             [29:0] eth_rx_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   eth_rx_cap_sub_nanoseconds,
    input  logic             [47:0] eth_tx_cap_seconds,
    input  logic             [29:0] eth_tx_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   eth_tx_cap_sub_nanoseconds,

    input  logic                    pps,

    // Servo status sideband
    input  logic                    servo_locked,
    input  logic                    servo_phase_step_active,

    // Outputs
    output logic                    ctrl_enable,
    output logic                    ctrl_set_time,
    output logic                    ctrl_capture,
    output logic              [7:0] ns_incr,
    output logic [SYS_DATA_W-1:0]   ns_incr_frac,
    output logic             [47:0] set_seconds,
    output logic             [29:0] set_nanoseconds,
    output logic                    alarm_hit,
    output logic                    pps_irq,
    output logic                    alarm_irq,

    // Servo configuration outputs
    output logic                    servo_src_sel,
    output logic                    ha1588_servo_en,
    output logic             [29:0] sync_interval
);

    phc_apb_regs #(
        .SYS_DATA_W      (SYS_DATA_W),
        .APB_ADDR_W      (APB_ADDR_W),
        .DEFAULT_NS_INCR (DEFAULT_NS_INCR)
    ) u_dut (
        .clk                (clk),
        .resetn             (resetn),
        .psel               (psel),
        .penable            (penable),
        .pwrite             (pwrite),
        .paddr              (paddr),
        .pwdata             (pwdata),
        .prdata             (prdata),
        .pready             (pready),
        .pslverr            (pslverr),
        .hw_capture         (hw_capture),
        .ctrl_enable        (ctrl_enable),
        .ctrl_set_time      (ctrl_set_time),
        .ctrl_capture       (ctrl_capture),
        .ns_incr            (ns_incr),
        .ns_incr_frac       (ns_incr_frac),
        .set_seconds        (set_seconds),
        .set_nanoseconds    (set_nanoseconds),
        .seconds            (seconds),
        .nanoseconds        (nanoseconds),
        .sub_nanoseconds    (sub_nanoseconds),
        .running            (running),
        .cap_seconds        (cap_seconds),
        .cap_nanoseconds    (cap_nanoseconds),
        .cap_sub_nanoseconds(cap_sub_nanoseconds),
        .hw_cap_seconds        (hw_cap_seconds),
        .hw_cap_nanoseconds    (hw_cap_nanoseconds),
        .hw_cap_sub_nanoseconds(hw_cap_sub_nanoseconds),
        .eth_rx_capture            (eth_rx_capture),
        .eth_tx_capture            (eth_tx_capture),
        .eth_rx_cap_seconds        (eth_rx_cap_seconds),
        .eth_rx_cap_nanoseconds    (eth_rx_cap_nanoseconds),
        .eth_rx_cap_sub_nanoseconds(eth_rx_cap_sub_nanoseconds),
        .eth_tx_cap_seconds        (eth_tx_cap_seconds),
        .eth_tx_cap_nanoseconds    (eth_tx_cap_nanoseconds),
        .eth_tx_cap_sub_nanoseconds(eth_tx_cap_sub_nanoseconds),
        .pps                (pps),
        .alarm_hit          (alarm_hit),
        .pps_irq            (pps_irq),
        .alarm_irq          (alarm_irq),
        .servo_src_sel          (servo_src_sel),
        .ha1588_servo_en        (ha1588_servo_en),
        .sync_interval          (sync_interval),
        .servo_locked           (servo_locked),
        .servo_phase_step_active(servo_phase_step_active)
    );

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
