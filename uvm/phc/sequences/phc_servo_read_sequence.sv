///////////////////////////////////////////////////////////////////////////////
// phc_servo_read_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to read servo configuration registers from Region 5.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_SERVO_READ_SEQUENCE_SV
`define GUARD_PHC_SERVO_READ_SEQUENCE_SV

class phc_servo_read_sequence extends uvm_sequence #(apb_master_transaction);

  // Read results (available after body() completes)
  bit        servo_src_sel;
  bit        ha1588_servo_en;
  bit [29:0] sync_interval;
  bit        servo_locked;
  bit        servo_phase_step_active;

  `uvm_object_utils(phc_servo_read_sequence)

  function new(string name = "phc_servo_read_sequence");
    super.new(name);
  endfunction

  virtual task body();
    apb_read_sequence rd_seq;

    // Read SERVO_CTRL
    rd_seq = apb_read_sequence::type_id::create("rd_servo_ctrl");
    rd_seq.addr = REG_SERVO_CTRL;
    rd_seq.start(m_sequencer);
    servo_src_sel   = rd_seq.rdata[SERVO_SRC_SEL];
    ha1588_servo_en = rd_seq.rdata[SERVO_HA1588_EN];

    // Read SYNC_INTERVAL
    rd_seq = apb_read_sequence::type_id::create("rd_sync_interval");
    rd_seq.addr = REG_SYNC_INTERVAL;
    rd_seq.start(m_sequencer);
    sync_interval = rd_seq.rdata[29:0];

    // Read SERVO_STATUS
    rd_seq = apb_read_sequence::type_id::create("rd_servo_status");
    rd_seq.addr = REG_SERVO_STATUS;
    rd_seq.start(m_sequencer);
    servo_locked             = rd_seq.rdata[SERVO_STATUS_LOCKED];
    servo_phase_step_active  = rd_seq.rdata[SERVO_STATUS_PHASE_STEP];

    `uvm_info("SEQ", $sformatf("Servo: src_sel=%0b, ha1588_en=%0b, interval=%0d, locked=%0b, phase_step=%0b",
      servo_src_sel, ha1588_servo_en, sync_interval, servo_locked, servo_phase_step_active), UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_SERVO_READ_SEQUENCE_SV
