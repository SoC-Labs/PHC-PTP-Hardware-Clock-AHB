///////////////////////////////////////////////////////////////////////////////
// phc_servo_config_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests PHC servo configuration registers (Region 5):
//   1. SERVO_CTRL default values and read-write
//   2. SYNC_INTERVAL default value and read-write
//   3. SERVO_STATUS reflects sideband inputs (read-only)
//   4. SERVO_STATUS is read-only (writes have no effect)
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_SERVO_CONFIG_TEST_SV
`define GUARD_PHC_SERVO_CONFIG_TEST_SV

class phc_servo_config_test extends phc_base_test;

  `uvm_component_utils(phc_servo_config_test)

  function new(string name = "phc_servo_config_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    apb_write_sequence        wr_seq;
    apb_read_sequence         rd_seq;
    phc_servo_read_sequence   servo_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Servo Configuration Test ===", UVM_LOW)

    // Initialize sideband signals
    vif.servo_locked             = 1'b0;
    vif.servo_phase_step_active  = 1'b0;

    // ---------------------------------------------------------------
    // Test 1: SERVO_CTRL defaults and read-write
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: SERVO_CTRL defaults and RW", UVM_LOW)

    // Read default — should be 0
    rd_seq = apb_read_sequence::type_id::create("rd_servo_ctrl_def");
    rd_seq.addr = REG_SERVO_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'h0)
      `uvm_error("TEST", $sformatf("SERVO_CTRL default should be 0, got 0x%08h", rd_seq.rdata))

    // Write SRC_SEL=1, HA1588_EN=1
    wr_seq = apb_write_sequence::type_id::create("wr_servo_ctrl");
    wr_seq.addr = REG_SERVO_CTRL;
    wr_seq.data = 32'h3;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_servo_ctrl_rw");
    rd_seq.addr = REG_SERVO_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'h3)
      `uvm_error("TEST", $sformatf("SERVO_CTRL write/readback mismatch: expected 0x3, got 0x%08h", rd_seq.rdata))

    // Write back to 0
    wr_seq = apb_write_sequence::type_id::create("wr_servo_ctrl_clr");
    wr_seq.addr = REG_SERVO_CTRL;
    wr_seq.data = 32'h0;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_servo_ctrl_clr");
    rd_seq.addr = REG_SERVO_CTRL;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata !== 32'h0)
      `uvm_error("TEST", "SERVO_CTRL failed to clear back to 0")

    `uvm_info("TEST", "Test 1: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 2: SYNC_INTERVAL default and read-write
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: SYNC_INTERVAL default and RW", UVM_LOW)

    rd_seq = apb_read_sequence::type_id::create("rd_sync_int_def");
    rd_seq.addr = REG_SYNC_INTERVAL;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[29:0] !== 30'd999_999_999)
      `uvm_error("TEST", $sformatf("SYNC_INTERVAL default should be 999999999, got %0d", rd_seq.rdata[29:0]))

    // Write a different value
    wr_seq = apb_write_sequence::type_id::create("wr_sync_int");
    wr_seq.addr = REG_SYNC_INTERVAL;
    wr_seq.data = 32'd500_000_000;
    wr_seq.start(env.apb_agt.sequencer);

    rd_seq = apb_read_sequence::type_id::create("rd_sync_int_rw");
    rd_seq.addr = REG_SYNC_INTERVAL;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[29:0] !== 30'd500_000_000)
      `uvm_error("TEST", $sformatf("SYNC_INTERVAL write/readback mismatch: expected 500000000, got %0d", rd_seq.rdata[29:0]))

    `uvm_info("TEST", "Test 2: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 3: SERVO_STATUS reflects sideband inputs
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: SERVO_STATUS reflects sideband inputs", UVM_LOW)

    // Both low
    vif.servo_locked             = 1'b0;
    vif.servo_phase_step_active  = 1'b0;
    repeat (3) @(posedge vif.clk);

    rd_seq = apb_read_sequence::type_id::create("rd_status_00");
    rd_seq.addr = REG_SERVO_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[1:0] !== 2'b00)
      `uvm_error("TEST", $sformatf("SERVO_STATUS should be 0x0, got 0x%08h", rd_seq.rdata))

    // Assert locked
    vif.servo_locked = 1'b1;
    repeat (3) @(posedge vif.clk);

    rd_seq = apb_read_sequence::type_id::create("rd_status_01");
    rd_seq.addr = REG_SERVO_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[SERVO_STATUS_LOCKED] !== 1'b1)
      `uvm_error("TEST", "SERVO_STATUS LOCKED bit should be 1")
    if (rd_seq.rdata[SERVO_STATUS_PHASE_STEP] !== 1'b0)
      `uvm_error("TEST", "SERVO_STATUS PHASE_STEP bit should be 0")

    // Assert phase_step_active
    vif.servo_phase_step_active = 1'b1;
    repeat (3) @(posedge vif.clk);

    rd_seq = apb_read_sequence::type_id::create("rd_status_11");
    rd_seq.addr = REG_SERVO_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    if (rd_seq.rdata[1:0] !== 2'b11)
      `uvm_error("TEST", $sformatf("SERVO_STATUS should be 0x3, got 0x%08h", rd_seq.rdata))

    `uvm_info("TEST", "Test 3: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 4: SERVO_STATUS is read-only
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 4: SERVO_STATUS is read-only", UVM_LOW)

    // Clear sideband inputs
    vif.servo_locked             = 1'b0;
    vif.servo_phase_step_active  = 1'b0;
    repeat (3) @(posedge vif.clk);

    rd_seq = apb_read_sequence::type_id::create("rd_status_before");
    rd_seq.addr = REG_SERVO_STATUS;
    rd_seq.start(env.apb_agt.sequencer);
    begin
      bit [31:0] before_val = rd_seq.rdata;

      // Attempt to write
      wr_seq = apb_write_sequence::type_id::create("wr_servo_status");
      wr_seq.addr = REG_SERVO_STATUS;
      wr_seq.data = 32'hFFFF_FFFF;
      wr_seq.start(env.apb_agt.sequencer);

      rd_seq = apb_read_sequence::type_id::create("rd_status_after");
      rd_seq.addr = REG_SERVO_STATUS;
      rd_seq.start(env.apb_agt.sequencer);

      if (rd_seq.rdata !== before_val)
        `uvm_error("TEST", $sformatf("SERVO_STATUS should be read-only: before=0x%08h, after=0x%08h",
          before_val, rd_seq.rdata))
    end

    `uvm_info("TEST", "Test 4: PASSED", UVM_LOW)

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_SERVO_CONFIG_TEST_SV
