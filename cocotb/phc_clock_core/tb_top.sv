// Cocotb wrapper for phc_clock_core standalone testing
module tb_top #(
    parameter SYS_DATA_W = 32
)(
    input  logic                    clk,
    input  logic                    resetn,

    // Control
    input  logic                    enable,
    input  logic                    set_time,
    input  logic                    capture,
    input  logic                    hw_capture,

    // Increment configuration
    input  logic              [7:0] ns_incr,
    input  logic [SYS_DATA_W-1:0]   ns_incr_frac,

    // Time set values
    input  logic             [47:0] set_seconds,
    input  logic             [29:0] set_nanoseconds,

    // Hardware servo adjustment
    input  logic                    hw_set_time,
    input  logic             [47:0] hw_set_seconds,
    input  logic             [29:0] hw_set_nanoseconds,
    input  logic                    hw_adj_valid,
    input  logic [SYS_DATA_W-1:0]   hw_adj_ns_incr_frac,

    // Current time outputs
    output logic             [47:0] seconds,
    output logic             [29:0] nanoseconds,
    output logic [SYS_DATA_W-1:0]   sub_nanoseconds,

    // Captured time outputs
    output logic             [47:0] cap_seconds,
    output logic             [29:0] cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   cap_sub_nanoseconds,

    // Hardware-captured time outputs
    output logic             [47:0] hw_cap_seconds,
    output logic             [29:0] hw_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   hw_cap_sub_nanoseconds,

    // Ethernet PTP capture
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,

    // Ethernet RX captured time outputs
    output logic             [47:0] eth_rx_cap_seconds,
    output logic             [29:0] eth_rx_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   eth_rx_cap_sub_nanoseconds,

    // Ethernet TX captured time outputs
    output logic             [47:0] eth_tx_cap_seconds,
    output logic             [29:0] eth_tx_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   eth_tx_cap_sub_nanoseconds,

    // PPS output
    output logic                    pps
);

    phc_clock_core #(
        .SYS_DATA_W (SYS_DATA_W)
    ) u_dut (
        .clk                (clk),
        .resetn             (resetn),
        .enable             (enable),
        .set_time           (set_time),
        .capture            (capture),
        .hw_capture         (hw_capture),
        .ns_incr            (ns_incr),
        .ns_incr_frac       (ns_incr_frac),
        .set_seconds        (set_seconds),
        .set_nanoseconds    (set_nanoseconds),
        .hw_set_time        (hw_set_time),
        .hw_set_seconds     (hw_set_seconds),
        .hw_set_nanoseconds (hw_set_nanoseconds),
        .hw_adj_valid       (hw_adj_valid),
        .hw_adj_ns_incr_frac(hw_adj_ns_incr_frac),
        .seconds            (seconds),
        .nanoseconds        (nanoseconds),
        .sub_nanoseconds    (sub_nanoseconds),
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
        .pps                (pps)
    );

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_top);
    end

endmodule
