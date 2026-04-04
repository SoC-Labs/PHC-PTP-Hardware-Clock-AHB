///////////////////////////////////////////////////////////////////////////////
// phc_hw_capture_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests PHC hardware capture functionality:
//   1. Pulse hw_capture and verify Region 2 registers hold latched time
//   2. Verify HW capture is independent of SW capture
//   3. Verify HW capture registers are read-only
//   4. Verify HW capture holds until next hw_capture pulse
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_HW_CAPTURE_TEST_SV
`define GUARD_PHC_HW_CAPTURE_TEST_SV

class phc_hw_capture_test extends phc_base_test;

  `uvm_component_utils(phc_hw_capture_test)

  function new(string name = "phc_hw_capture_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    phc_init_sequence              init_seq;
    phc_set_time_sequence          set_seq;
    phc_capture_time_sequence      sw_cap_seq;
    phc_hw_capture_read_sequence   hw_cap_seq;
    apb_read_sequence              rd_seq;
    apb_write_sequence             wr_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Hardware Capture Test ===", UVM_LOW)

    // Initialize clock
    init_seq = phc_init_sequence::type_id::create("init_seq");
    init_seq.start(env.apb_agt.sequencer);

    // ---------------------------------------------------------------
    // Test 1: HW capture latches running time into Region 2
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: HW capture latches running time", UVM_LOW)

    // Set a known time
    set_seq = phc_set_time_sequence::type_id::create("set_seq");
    set_seq.seconds     = 48'd500;
    set_seq.nanoseconds = 30'd100_000_000;
    set_seq.start(env.apb_agt.sequencer);

    // Wait for time to advance
    repeat (20) @(posedge vif.clk);

    // Pulse hw_capture via the testbench signal
    @(posedge vif.clk);
    test_top.dut_hw_capture = 1'b1;
    @(posedge vif.clk);
    test_top.dut_hw_capture = 1'b0;
    repeat (3) @(posedge vif.clk);

    // Read back HW capture registers
    hw_cap_seq = phc_hw_capture_read_sequence::type_id::create("hw_cap_seq1");
    hw_cap_seq.start(env.apb_agt.sequencer);

    if (hw_cap_seq.hw_cap_seconds !== 48'd500)
      `uvm_error("TEST", $sformatf("Expected HW cap seconds=500, got %0d", hw_cap_seq.hw_cap_seconds))

    if (hw_cap_seq.hw_cap_nanoseconds < 100_000_000 || hw_cap_seq.hw_cap_nanoseconds > 100_001_000)
      `uvm_error("TEST", $sformatf("Expected HW cap ns ~100000000, got %0d", hw_cap_seq.hw_cap_nanoseconds))

    `uvm_info("TEST", "Test 1: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 2: HW capture is independent of SW capture
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: HW and SW captures are independent", UVM_LOW)

    // SW capture now
    sw_cap_seq = phc_capture_time_sequence::type_id::create("sw_cap_seq");
    sw_cap_seq.start(env.apb_agt.sequencer);

    // Advance clock
    repeat (50) @(posedge vif.clk);

    // HW capture at a later time
    @(posedge vif.clk);
    test_top.dut_hw_capture = 1'b1;
    @(posedge vif.clk);
    test_top.dut_hw_capture = 1'b0;
    repeat (3) @(posedge vif.clk);

    hw_cap_seq = phc_hw_capture_read_sequence::type_id::create("hw_cap_seq2");
    hw_cap_seq.start(env.apb_agt.sequencer);

    // HW capture should be later than SW capture
    if (hw_cap_seq.hw_cap_nanoseconds <= sw_cap_seq.cap_nanoseconds)
      `uvm_error("TEST", $sformatf("HW cap ns (%0d) should be later than SW cap ns (%0d)",
        hw_cap_seq.hw_cap_nanoseconds, sw_cap_seq.cap_nanoseconds))

    // Verify SW capture is unchanged by re-reading
    rd_seq = apb_read_sequence::type_id::create("rd_sw_cap_ns");
    rd_seq.addr = REG_CAP_NANOSECONDS;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[29:0] !== sw_cap_seq.cap_nanoseconds)
      `uvm_error("TEST", "SW capture registers changed after HW capture pulse")

    `uvm_info("TEST", "Test 2: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 3: HW capture registers are read-only
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: HW capture registers are read-only", UVM_LOW)

    // Read current HW cap value
    rd_seq = apb_read_sequence::type_id::create("rd_hw_before");
    rd_seq.addr = REG_HW_CAP_SECONDS_LO;
    rd_seq.start(env.apb_agt.sequencer);
    begin
      bit [31:0] before_val = rd_seq.rdata;

      // Attempt to write
      wr_seq = apb_write_sequence::type_id::create("wr_hw_cap");
      wr_seq.addr = REG_HW_CAP_SECONDS_LO;
      wr_seq.data = 32'hFFFF_FFFF;
      wr_seq.start(env.apb_agt.sequencer);

      // Re-read — should be unchanged
      rd_seq = apb_read_sequence::type_id::create("rd_hw_after");
      rd_seq.addr = REG_HW_CAP_SECONDS_LO;
      rd_seq.start(env.apb_agt.sequencer);

      if (rd_seq.rdata !== before_val)
        `uvm_error("TEST", $sformatf("HW_CAP_SECONDS_LO should be read-only: before=0x%08h, after=0x%08h",
          before_val, rd_seq.rdata))
    end

    `uvm_info("TEST", "Test 3: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 4: HW capture holds until next pulse
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 4: HW capture holds until next pulse", UVM_LOW)

    rd_seq = apb_read_sequence::type_id::create("rd_hw_ns_hold1");
    rd_seq.addr = REG_HW_CAP_NANOSECONDS;
    rd_seq.start(env.apb_agt.sequencer);
    begin
      bit [29:0] ns_before = rd_seq.rdata[29:0];

      // Run clock without pulsing hw_capture
      repeat (100) @(posedge vif.clk);

      rd_seq = apb_read_sequence::type_id::create("rd_hw_ns_hold2");
      rd_seq.addr = REG_HW_CAP_NANOSECONDS;
      rd_seq.start(env.apb_agt.sequencer);

      if (rd_seq.rdata[29:0] !== ns_before)
        `uvm_error("TEST", $sformatf("HW cap ns should hold: expected %0d, got %0d",
          ns_before, rd_seq.rdata[29:0]))
    end

    `uvm_info("TEST", "Test 4: PASSED", UVM_LOW)

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_HW_CAPTURE_TEST_SV
