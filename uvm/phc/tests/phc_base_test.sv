///////////////////////////////////////////////////////////////////////////////
// phc_base_test.sv
///////////////////////////////////////////////////////////////////////////////
// Base test for the PHC UVM testbench.
// Sets up default configuration and waits for reset deassertion.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_BASE_TEST_SV
`define GUARD_PHC_BASE_TEST_SV

class phc_base_test extends uvm_test;

  `uvm_component_utils(phc_base_test)

  phc_env env;

  // Virtual interface for clock/reset access
  virtual apb_master_if vif;

  function new(string name = "phc_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    `uvm_info("build_phase", "Building base test...", UVM_LOW)

    // Get virtual interface for clock/reset access
    if (!uvm_config_db#(virtual apb_master_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Virtual interface not set for base test")

    // Create environment
    env = phc_env::type_id::create("env", this);

    `uvm_info("build_phase", "Build complete.", UVM_LOW)
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_root root = uvm_root::get();
    `uvm_info("end_of_elaboration_phase", "Printing topology...", UVM_LOW)
    root.print_topology();
  endfunction

  // Wait for reset deassertion before starting main phase
  virtual task reset_phase(uvm_phase phase);
    phase.raise_objection(this);
    `uvm_info("reset_phase", "Waiting for reset deassertion...", UVM_LOW)

    // Initialize all sideband signals to avoid X-propagation
    vif.hw_capture_0          = 1'b0;
    vif.hw_set_time_0         = 1'b0;
    vif.hw_set_seconds_0      = 48'b0;
    vif.hw_set_nanoseconds_0  = 30'b0;
    vif.hw_adj_valid_0        = 1'b0;
    vif.hw_adj_ns_incr_frac_0 = 32'b0;
    vif.hw_capture_1          = 1'b0;
    vif.hw_set_time_1         = 1'b0;
    vif.hw_set_seconds_1      = 48'b0;
    vif.hw_set_nanoseconds_1  = 30'b0;
    vif.hw_adj_valid_1        = 1'b0;
    vif.hw_adj_ns_incr_frac_1 = 32'b0;
    vif.servo_locked          = 1'b0;
    vif.servo_phase_step_active = 1'b0;
    vif.eth_rx_capture        = 1'b0;
    vif.eth_tx_capture        = 1'b0;

    @(posedge vif.rst_n);
    repeat (5) @(posedge vif.clk);
    `uvm_info("reset_phase", "Reset complete.", UVM_LOW)
    phase.drop_objection(this);
  endtask

  function void final_phase(uvm_phase phase);
    uvm_report_server svr;
    super.final_phase(phase);

    svr = uvm_report_server::get_server();

    if (svr.get_severity_count(UVM_FATAL) +
        svr.get_severity_count(UVM_ERROR) > 0)
      `uvm_info("final_phase", "\n========== TEST FAILED ==========\n", UVM_NONE)
    else
      `uvm_info("final_phase", "\n========== TEST PASSED ==========\n", UVM_NONE)
  endfunction

endclass

`endif // GUARD_PHC_BASE_TEST_SV
