///////////////////////////////////////////////////////////////////////////////
// apb_master_if.sv
///////////////////////////////////////////////////////////////////////////////
// SystemVerilog interface for APB master bus signals.
// The UVM agent drives the master side; the DUT responds as a slave.
///////////////////////////////////////////////////////////////////////////////

interface apb_master_if (
  input logic clk,
  input logic rst_n
);

  // DUT sideband signals — Servo source 0 (directly controlled by tests)
  logic        hw_capture_0;
  logic        hw_set_time_0;
  logic [47:0] hw_set_seconds_0;
  logic [29:0] hw_set_nanoseconds_0;
  logic        hw_adj_valid_0;
  logic [31:0] hw_adj_ns_incr_frac_0;

  // DUT sideband signals — Servo source 1 (directly controlled by tests)
  logic        hw_capture_1;
  logic        hw_set_time_1;
  logic [47:0] hw_set_seconds_1;
  logic [29:0] hw_set_nanoseconds_1;
  logic        hw_adj_valid_1;
  logic [31:0] hw_adj_ns_incr_frac_1;

  // DUT sideband signals — Servo status and Ethernet capture
  logic        servo_locked;
  logic        servo_phase_step_active;
  logic        eth_rx_capture;
  logic        eth_tx_capture;

  // APB signals (agent drives psel/penable/pwrite/paddr/pwdata)
  logic        psel;
  logic        penable;
  logic        pwrite;
  logic [11:0] paddr;
  logic [31:0] pwdata;
  logic [31:0] prdata;
  logic        pready;
  logic        pslverr;

  // Driver clocking block (master drives psel, penable, pwrite, paddr, pwdata)
  clocking drv_cb @(posedge clk);
    default input #1step output #0;
    output psel, penable, pwrite, paddr, pwdata;
    input  prdata, pready, pslverr;
  endclocking

  // Monitor clocking block
  clocking mon_cb @(posedge clk);
    default input #1step;
    input psel, penable, pwrite, paddr, pwdata, prdata, pready, pslverr;
  endclocking

  // Modports
  modport driver  (clocking drv_cb, input clk, input rst_n);
  modport monitor (clocking mon_cb, input clk, input rst_n);

endinterface
