///////////////////////////////////////////////////////////////////////////////
// phc_set_time_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to set the PTP clock time:
//   1. Write seconds (low + high)
//   2. Write nanoseconds
//   3. Issue SET_TIME pulse via CTRL register (preserving EN bit)
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_SET_TIME_SEQUENCE_SV
`define GUARD_PHC_SET_TIME_SEQUENCE_SV

class phc_set_time_sequence extends uvm_sequence #(apb_master_transaction);

  bit [47:0] seconds     = 48'h0;
  bit [29:0] nanoseconds = 30'h0;

  `uvm_object_utils(phc_set_time_sequence)

  function new(string name = "phc_set_time_sequence");
    super.new(name);
  endfunction

  virtual task body();
    apb_write_sequence wr_seq;

    `uvm_info("SEQ", $sformatf("Setting time: %0d.%09d", seconds, nanoseconds), UVM_LOW)

    // Write seconds low
    wr_seq = apb_write_sequence::type_id::create("wr_sec_lo");
    wr_seq.addr = REG_SET_SECONDS_LO;
    wr_seq.data = seconds[31:0];
    wr_seq.start(m_sequencer);

    // Write seconds high
    wr_seq = apb_write_sequence::type_id::create("wr_sec_hi");
    wr_seq.addr = REG_SET_SECONDS_HI;
    wr_seq.data = {16'h0, seconds[47:32]};
    wr_seq.start(m_sequencer);

    // Write nanoseconds
    wr_seq = apb_write_sequence::type_id::create("wr_ns");
    wr_seq.addr = REG_SET_NANOSECONDS;
    wr_seq.data = {2'b0, nanoseconds};
    wr_seq.start(m_sequencer);

    // Issue SET_TIME (EN + SET_TIME = 0x3)
    wr_seq = apb_write_sequence::type_id::create("wr_ctrl_set");
    wr_seq.addr = REG_CTRL;
    wr_seq.data = 32'h3;  // EN=1, SET_TIME=1
    wr_seq.start(m_sequencer);

    `uvm_info("SEQ", "Time set complete.", UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_SET_TIME_SEQUENCE_SV
