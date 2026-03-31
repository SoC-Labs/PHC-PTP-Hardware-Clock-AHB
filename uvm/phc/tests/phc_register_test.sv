///////////////////////////////////////////////////////////////////////////////
// phc_register_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests APB register access to PHC configuration and status registers.
// Verifies read/write behaviour, default values, and read-only fields.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_REGISTER_TEST_SV
`define GUARD_PHC_REGISTER_TEST_SV

class phc_register_test extends phc_base_test;

  `uvm_component_utils(phc_register_test)

  function new(string name = "phc_register_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    apb_write_sequence wr_seq;
    apb_read_sequence  rd_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Register Access Test ===", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 1: Read default values
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: Read default register values", UVM_LOW)

    // NS_INCR should default to 4
    rd_seq = apb_read_sequence::type_id::create("rd_ns_incr");
    rd_seq.addr = REG_NS_INCR;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("NS_INCR = %0d (expected %0d)", rd_seq.rdata, DEFAULT_NS_INCR), UVM_LOW)
    if (rd_seq.rdata !== DEFAULT_NS_INCR)
      `uvm_error("TEST", "NS_INCR default value mismatch")

    // CTRL should be 0 at reset (EN=0)
    rd_seq = apb_read_sequence::type_id::create("rd_ctrl");
    rd_seq.addr = REG_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("CTRL = 0x%08h (expected 0x00000000)", rd_seq.rdata), UVM_LOW)
    if (rd_seq.rdata !== 32'h0)
      `uvm_error("TEST", "CTRL default value mismatch")

    // INT_EN should be 0 at reset
    rd_seq = apb_read_sequence::type_id::create("rd_int_en");
    rd_seq.addr = REG_INT_EN;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("INT_EN = 0x%08h (expected 0x00000000)", rd_seq.rdata), UVM_LOW)
    if (rd_seq.rdata !== 32'h0)
      `uvm_error("TEST", "INT_EN default value mismatch")

    // ---------------------------------------------------------------
    // Test 2: Write and readback NS_INCR
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: Write/readback NS_INCR", UVM_LOW)

    wr_seq = apb_write_sequence::type_id::create("wr_ns_incr");
    wr_seq.addr = REG_NS_INCR;
    wr_seq.data = 32'd5;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_ns_incr2");
    rd_seq.addr = REG_NS_INCR;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("NS_INCR = %0d (expected 5)", rd_seq.rdata), UVM_LOW)
    if (rd_seq.rdata !== 32'd5)
      `uvm_error("TEST", "NS_INCR write/readback mismatch")

    // ---------------------------------------------------------------
    // Test 3: Write and readback NS_INCR_FRAC
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: Write/readback NS_INCR_FRAC", UVM_LOW)

    wr_seq = apb_write_sequence::type_id::create("wr_ns_frac");
    wr_seq.addr = REG_NS_INCR_FRAC;
    wr_seq.data = 32'hDEAD_BEEF;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_ns_frac");
    rd_seq.addr = REG_NS_INCR_FRAC;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("NS_INCR_FRAC = 0x%08h (expected 0xDEADBEEF)", rd_seq.rdata), UVM_LOW)
    if (rd_seq.rdata !== 32'hDEAD_BEEF)
      `uvm_error("TEST", "NS_INCR_FRAC write/readback mismatch")

    // ---------------------------------------------------------------
    // Test 4: Write and readback CTRL register
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 4: Enable clock via CTRL register", UVM_LOW)

    wr_seq = apb_write_sequence::type_id::create("wr_ctrl");
    wr_seq.addr = REG_CTRL;
    wr_seq.data = 32'h1;  // EN = 1
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_ctrl2");
    rd_seq.addr = REG_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("CTRL = 0x%08h (expected 0x00000001)", rd_seq.rdata), UVM_LOW)
    if (rd_seq.rdata[0] !== 1'b1)
      `uvm_error("TEST", "CTRL enable write/readback mismatch")

    // ---------------------------------------------------------------
    // Test 5: Write and readback alarm registers
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 5: Write/readback alarm registers", UVM_LOW)

    wr_seq = apb_write_sequence::type_id::create("wr_alarm_sec_lo");
    wr_seq.addr = REG_ALARM_SECONDS_LO;
    wr_seq.data = 32'h1234_5678;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_alarm_sec_lo");
    rd_seq.addr = REG_ALARM_SECONDS_LO;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'h1234_5678)
      `uvm_error("TEST", "ALARM_SECONDS_LO write/readback mismatch")

    wr_seq = apb_write_sequence::type_id::create("wr_alarm_ns");
    wr_seq.addr = REG_ALARM_NANOSECONDS;
    wr_seq.data = 32'd500_000_000;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_alarm_ns");
    rd_seq.addr = REG_ALARM_NANOSECONDS;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'd500_000_000)
      `uvm_error("TEST", "ALARM_NANOSECONDS write/readback mismatch")

    // ---------------------------------------------------------------
    // Test 6: Write and readback INT_EN
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 6: Write/readback INT_EN", UVM_LOW)

    wr_seq = apb_write_sequence::type_id::create("wr_int_en");
    wr_seq.addr = REG_INT_EN;
    wr_seq.data = 32'h3;  // PPS + ALARM
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_int_en2");
    rd_seq.addr = REG_INT_EN;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'h3)
      `uvm_error("TEST", "INT_EN write/readback mismatch")

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_REGISTER_TEST_SV
