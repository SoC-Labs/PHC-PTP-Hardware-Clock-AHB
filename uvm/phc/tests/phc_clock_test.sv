///////////////////////////////////////////////////////////////////////////////
// phc_clock_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests PTP clock operation:
//   1. Enable clock and verify time advances
//   2. Set time and read it back via capture
//   3. Verify PPS fires on second rollover
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_CLOCK_TEST_SV
`define GUARD_PHC_CLOCK_TEST_SV

class phc_clock_test extends phc_base_test;

  `uvm_component_utils(phc_clock_test)

  function new(string name = "phc_clock_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    phc_init_sequence         init_seq;
    phc_set_time_sequence     set_seq;
    phc_capture_time_sequence cap_seq;
    apb_read_sequence         rd_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Clock Operation Test ===", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 1: Enable clock and verify time advances
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: Enable clock and check time advances", UVM_LOW)

    init_seq = phc_init_sequence::type_id::create("init_seq");
    init_seq.start(env.apb_agt.sequencer);

    // Wait for some clock cycles
    repeat (50) @(posedge vif.clk);

    // Capture current time
    cap_seq = phc_capture_time_sequence::type_id::create("cap_seq1");
    cap_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("Time after 50 cycles: %0d.%09d ns",
      cap_seq.cap_seconds, cap_seq.cap_nanoseconds), UVM_LOW)

    if (cap_seq.cap_nanoseconds == 0)
      `uvm_error("TEST", "Nanoseconds did not advance after enabling clock")

    // ---------------------------------------------------------------
    // Test 2: Set time and read back
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: Set time and read back via capture", UVM_LOW)

    set_seq = phc_set_time_sequence::type_id::create("set_seq");
    set_seq.seconds     = 48'd1000;
    set_seq.nanoseconds = 30'd500_000_000;
    set_seq.start(env.apb_agt.sequencer);

    // Small delay for set_time pulse to take effect
    repeat (5) @(posedge vif.clk);

    cap_seq = phc_capture_time_sequence::type_id::create("cap_seq2");
    cap_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("Captured time: %0d.%09d",
      cap_seq.cap_seconds, cap_seq.cap_nanoseconds), UVM_LOW)

    if (cap_seq.cap_seconds !== 48'd1000)
      `uvm_error("TEST", $sformatf("Expected seconds=1000, got %0d", cap_seq.cap_seconds))

    if (cap_seq.cap_nanoseconds < 500_000_000 || cap_seq.cap_nanoseconds > 500_001_000)
      `uvm_error("TEST", $sformatf("Expected nanoseconds ~500000000, got %0d", cap_seq.cap_nanoseconds))

    // ---------------------------------------------------------------
    // Test 3: Verify time continues advancing
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: Verify time continues advancing", UVM_LOW)

    repeat (100) @(posedge vif.clk);

    cap_seq = phc_capture_time_sequence::type_id::create("cap_seq3");
    cap_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("Time after 100 more cycles: %0d.%09d",
      cap_seq.cap_seconds, cap_seq.cap_nanoseconds), UVM_LOW)

    if (cap_seq.cap_nanoseconds <= 500_000_000)
      `uvm_error("TEST", "Time did not advance after 100 cycles")

    // ---------------------------------------------------------------
    // Test 4: PPS fires on second rollover
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 4: PPS fires on second rollover", UVM_LOW)

    // Set time close to second boundary
    set_seq = phc_set_time_sequence::type_id::create("set_seq_pps");
    set_seq.seconds     = 48'd5;
    set_seq.nanoseconds = NS_PER_SECOND - 30'd100;
    set_seq.start(env.apb_agt.sequencer);

    // Wait for PPS to fire (100ns / 4ns = 25 cycles + margin)
    repeat (50) @(posedge vif.clk);

    // Read STATUS to check PPS sticky bit
    rd_seq = apb_read_sequence::type_id::create("rd_status_pps");
    rd_seq.addr = REG_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("STATUS = 0x%08h (PPS bit[1]=%0b)",
      rd_seq.rdata, rd_seq.rdata[STATUS_PPS]), UVM_LOW)

    if (!rd_seq.rdata[STATUS_PPS])
      `uvm_error("TEST", "PPS sticky bit not set after second rollover")

    // Verify seconds incremented
    cap_seq = phc_capture_time_sequence::type_id::create("cap_seq_pps");
    cap_seq.start(env.apb_agt.sequencer);
    if (cap_seq.cap_seconds !== 48'd6)
      `uvm_error("TEST", $sformatf("Expected seconds=6 after rollover, got %0d", cap_seq.cap_seconds))

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_CLOCK_TEST_SV
