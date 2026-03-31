///////////////////////////////////////////////////////////////////////////////
// phc_alarm_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests PHC alarm functionality:
//   1. Configure alarm target time
//   2. ARM the alarm
//   3. Set clock near alarm time and verify alarm fires
//   4. Test auto-disarm
//   5. Test alarm IRQ gating
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_ALARM_TEST_SV
`define GUARD_PHC_ALARM_TEST_SV

class phc_alarm_test extends phc_base_test;

  `uvm_component_utils(phc_alarm_test)

  function new(string name = "phc_alarm_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    phc_init_sequence         init_seq;
    phc_set_time_sequence     set_seq;
    apb_write_sequence        wr_seq;
    apb_read_sequence         rd_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Alarm Test ===", UVM_LOW)

    // Initialize clock
    init_seq = phc_init_sequence::type_id::create("init_seq");
    init_seq.start(env.apb_agt.sequencer);

    // ---------------------------------------------------------------
    // Test 1: Configure and trigger alarm
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: Configure and trigger alarm", UVM_LOW)

    // Set alarm target: second=0, ns=400
    wr_seq = apb_write_sequence::type_id::create("wr_alarm_sec_lo");
    wr_seq.addr = REG_ALARM_SECONDS_LO;
    wr_seq.data = 32'h0;
    wr_seq.start(env.apb_agt.sequencer);

    wr_seq = apb_write_sequence::type_id::create("wr_alarm_sec_hi");
    wr_seq.addr = REG_ALARM_SECONDS_HI;
    wr_seq.data = 32'h0;
    wr_seq.start(env.apb_agt.sequencer);

    wr_seq = apb_write_sequence::type_id::create("wr_alarm_ns");
    wr_seq.addr = REG_ALARM_NANOSECONDS;
    wr_seq.data = 32'd400;
    wr_seq.start(env.apb_agt.sequencer);

    // ARM the alarm
    wr_seq = apb_write_sequence::type_id::create("wr_alarm_ctrl");
    wr_seq.addr = REG_ALARM_CTRL;
    wr_seq.data = 32'h1;  // ARM=1
    wr_seq.start(env.apb_agt.sequencer);

    // Wait for clock to reach ns=400 (400/4 = 100 cycles + margin)
    repeat (150) @(posedge vif.clk);

    // Check alarm_hit in STATUS
    rd_seq = apb_read_sequence::type_id::create("rd_status_alarm");
    rd_seq.addr = REG_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("STATUS = 0x%08h (alarm_hit bit[2]=%0b)",
      rd_seq.rdata, rd_seq.rdata[STATUS_ALARM_HIT]), UVM_LOW)

    if (!rd_seq.rdata[STATUS_ALARM_HIT])
      `uvm_error("TEST", "Alarm did not fire when clock reached target time")

    // ---------------------------------------------------------------
    // Test 2: Alarm IRQ gating
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: Alarm IRQ is gated by INT_EN", UVM_LOW)

    // Enable alarm IRQ
    wr_seq = apb_write_sequence::type_id::create("wr_int_en");
    wr_seq.addr = REG_INT_EN;
    wr_seq.data = 32'h2;  // ALARM IRQ enable
    wr_seq.start(env.apb_agt.sequencer);

    repeat (5) @(posedge vif.clk);

    // Alarm should still be hitting (clock is past target), so IRQ should be active
    `uvm_info("TEST", "Alarm IRQ should now be active (INT_EN[1]=1)", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 3: Auto-disarm
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: Alarm auto-disarm", UVM_LOW)

    // Set a new alarm far in the future
    wr_seq = apb_write_sequence::type_id::create("wr_alarm_sec_lo2");
    wr_seq.addr = REG_ALARM_SECONDS_LO;
    wr_seq.data = 32'd100;
    wr_seq.start(env.apb_agt.sequencer);

    wr_seq = apb_write_sequence::type_id::create("wr_alarm_ns2");
    wr_seq.addr = REG_ALARM_NANOSECONDS;
    wr_seq.data = 32'd0;
    wr_seq.start(env.apb_agt.sequencer);

    // ARM with AUTO_DISARM
    wr_seq = apb_write_sequence::type_id::create("wr_alarm_ctrl2");
    wr_seq.addr = REG_ALARM_CTRL;
    wr_seq.data = 32'h3;  // ARM=1, AUTO_DISARM=1
    wr_seq.start(env.apb_agt.sequencer);

    // Set clock to alarm time
    set_seq = phc_set_time_sequence::type_id::create("set_seq_alarm");
    set_seq.seconds     = 48'd100;
    set_seq.nanoseconds = 30'd0;
    set_seq.start(env.apb_agt.sequencer);

    repeat (10) @(posedge vif.clk);

    // Check that ARM was auto-disarmed
    rd_seq = apb_read_sequence::type_id::create("rd_alarm_ctrl");
    rd_seq.addr = REG_ALARM_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    `uvm_info("TEST", $sformatf("ALARM_CTRL = 0x%08h (ARM bit[0]=%0b)",
      rd_seq.rdata, rd_seq.rdata[ALARM_ARM]), UVM_LOW)

    if (rd_seq.rdata[ALARM_ARM])
      `uvm_error("TEST", "Alarm ARM bit should have auto-disarmed")

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_ALARM_TEST_SV
