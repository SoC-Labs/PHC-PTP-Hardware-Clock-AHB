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

    // Hardware capture input
    input  logic                    hw_capture,

    // Ethernet PTP capture inputs
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,

    // IRQ outputs
    output logic                    pps_irq,
    output logic                    alarm_irq,

    // PPS output
    output logic                    pps_out
);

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
        .hw_capture      (hw_capture),
        .eth_rx_capture  (eth_rx_capture),
        .eth_tx_capture  (eth_tx_capture),
        .pps_irq         (pps_irq),
        .alarm_irq       (alarm_irq),
        .pps_out         (pps_out)
    );

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
