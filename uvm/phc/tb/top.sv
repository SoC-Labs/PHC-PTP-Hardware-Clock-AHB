///////////////////////////////////////////////////////////////////////////////
// top.sv
///////////////////////////////////////////////////////////////////////////////
// Top-level UVM testbench for PHC verification.
//
// Instantiates the DUT (phc) with:
//   - Custom APB master interface for register access
//   - Direct observation of PPS and alarm IRQ outputs
///////////////////////////////////////////////////////////////////////////////

`timescale 1ns/1ps

`include "uvm_pkg.sv"

// APB master interface (must be outside module)
`include "apb_master_if.sv"

// Testbench package (must be outside module)
`include "phc_pkg.sv"

module test_top;

  // ---------------------------------------------------------------
  // Clock and reset
  // ---------------------------------------------------------------
  parameter CLK_PERIOD = 4; // 250 MHz

  bit clk;
  logic rst_n;

  initial begin
    clk = 1'b0;
    forever #(CLK_PERIOD/2) clk = ~clk;
  end

  initial begin
    rst_n = 1'b0;
    repeat (10) @(posedge clk);
    rst_n = 1'b1;
  end

  // ---------------------------------------------------------------
  // Package imports
  // ---------------------------------------------------------------
  import uvm_pkg::*;
  import phc_pkg::*;

  // ---------------------------------------------------------------
  // Interface instances
  // ---------------------------------------------------------------

  // APB master interface
  apb_master_if apb_if(.clk(clk), .rst_n(rst_n));

  // ---------------------------------------------------------------
  // DUT instantiation
  // ---------------------------------------------------------------

  // DUT outputs
  wire        dut_pps_irq;
  wire        dut_alarm_irq;
  wire        dut_pps_out;

  phc #(
    .SYS_DATA_W      (32),
    .APB_ADDR_W      (12),
    .DEFAULT_NS_INCR (8'd4)
  ) u_dut (
    .clk             (clk),
    .resetn          (rst_n),

    // APB Slave (registers) - driven by APB master agent
    .psel            (apb_if.psel),
    .penable         (apb_if.penable),
    .pwrite          (apb_if.pwrite),
    .paddr           (apb_if.paddr),
    .pwdata          (apb_if.pwdata),
    .prdata          (apb_if.prdata),
    .pready          (apb_if.pready),
    .pslverr         (apb_if.pslverr),

    // Hardware capture
    .hw_capture      (apb_if.hw_capture),

    // Hardware capture outputs (not used in standalone UVM)
    .hw_cap_seconds_o        (),
    .hw_cap_nanoseconds_o    (),
    .hw_cap_sub_nanoseconds_o(),

    // Hardware servo adjustment (tied off — not exercised in standalone PHC UVM)
    .hw_set_time_i       (1'b0),
    .hw_set_seconds_i    (48'b0),
    .hw_set_nanoseconds_i(30'b0),
    .hw_adj_valid_i      (1'b0),
    .hw_adj_ns_incr_frac_i(32'b0),

    // Ethernet PTP capture (tied off — not exercised in standalone PHC UVM)
    .eth_rx_capture  (1'b0),
    .eth_tx_capture  (1'b0),

    // Interrupts
    .pps_irq         (dut_pps_irq),
    .alarm_irq       (dut_alarm_irq),

    // PPS
    .pps_out         (dut_pps_out)
  );

  // ---------------------------------------------------------------
  // Waveform dumping
  // ---------------------------------------------------------------
`ifdef WAVES_FSDB
  initial begin
    $fsdbDumpfile("test_top");
    $fsdbDumpvars;
  end
`elsif WAVES_VCD
  initial begin
    $dumpfile("test_top.vcd");
    $dumpvars(0, test_top);
  end
`elsif WAVES
  initial begin
    $vcdpluson;
  end
`endif

  // ---------------------------------------------------------------
  // UVM configuration and test launch
  // ---------------------------------------------------------------
  initial begin
    // Set APB interface for driver and monitor
    uvm_config_db#(virtual apb_master_if.driver)::set(uvm_root::get(),
      "uvm_test_top.env.apb_agt.driver", "vif", apb_if.driver);
    uvm_config_db#(virtual apb_master_if.monitor)::set(uvm_root::get(),
      "uvm_test_top.env.apb_agt.monitor", "vif", apb_if.monitor);

    // Plain virtual interface for clock/reset access in tests
    uvm_config_db#(virtual apb_master_if)::set(uvm_root::get(),
      "uvm_test_top", "vif", apb_if);

    run_test();
  end

endmodule
