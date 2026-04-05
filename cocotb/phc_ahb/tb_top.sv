// Cocotb wrapper for PHC_AHB (AHB wrapper with AHB-to-APB bridge)
module tb_top #(
    parameter SYS_DATA_W = 32,
    parameter APB_ADDR_W = 12,
    parameter [7:0] DEFAULT_NS_INCR = 8'd4
)(
    input  logic                    hclk,
    input  logic                    hresetn,

    // AHB Slave — Config registers via bridge (prefix "ahbs")
    input  logic                    ahbs_hsel,
    input  logic              [1:0] ahbs_htrans,
    input  logic              [2:0] ahbs_hsize,
    input  logic                    ahbs_hwrite,
    input  logic   [APB_ADDR_W-1:0] ahbs_haddr,
    input  logic   [SYS_DATA_W-1:0] ahbs_hwdata,
    output logic                    ahbs_hready,
    output logic                    ahbs_hresp,
    output logic   [SYS_DATA_W-1:0] ahbs_hrdata,

    // Hardware capture input
    input  logic                    hw_capture,

    // Ethernet PTP capture inputs
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,

    // Interrupt outputs
    output logic                    pps_irq,
    output logic                    alarm_irq,

    // PPS output
    output logic                    pps_out
);

    // Single-slave loopback for AHB slave
    wire ahbs_hreadyout;
    assign ahbs_hready = ahbs_hreadyout;

    PHC_AHB #(
        .SYS_DATA_W      (SYS_DATA_W),
        .APB_ADDR_W      (APB_ADDR_W),
        .DEFAULT_NS_INCR (DEFAULT_NS_INCR)
    ) u_dut (
        .hclk               (hclk),
        .hresetn             (hresetn),

        // AHB Slave
        .ahbs_hsel           (ahbs_hsel),
        .ahbs_hready         (ahbs_hready),
        .ahbs_htrans         (ahbs_htrans),
        .ahbs_hsize          (ahbs_hsize),
        .ahbs_hwrite         (ahbs_hwrite),
        .ahbs_haddr          (ahbs_haddr),
        .ahbs_hwdata         (ahbs_hwdata),
        .ahbs_hreadyout      (ahbs_hreadyout),
        .ahbs_hresp          (ahbs_hresp),
        .ahbs_hrdata         (ahbs_hrdata),

        // Hardware capture
        .hw_capture          (hw_capture),

        // Ethernet PTP capture
        .eth_rx_capture      (eth_rx_capture),
        .eth_tx_capture      (eth_tx_capture),

        // Interrupts
        .pps_irq             (pps_irq),
        .alarm_irq           (alarm_irq),

        // PPS
        .pps_out             (pps_out)
    );

    // Waveform dump
    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
