///////////////////////////////////////////////////////////////////////////////
// phc_capture_time_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to capture the current PTP clock time:
//   1. Issue CAPTURE pulse via CTRL register (preserving EN bit)
//   2. Read back captured seconds and nanoseconds
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_CAPTURE_TIME_SEQUENCE_SV
`define GUARD_PHC_CAPTURE_TIME_SEQUENCE_SV

class phc_capture_time_sequence extends uvm_sequence #(apb_master_transaction);

  // Captured results (available after body() completes)
  bit [47:0] cap_seconds;
  bit [29:0] cap_nanoseconds;
  bit [31:0] cap_sub_nanoseconds;

  `uvm_object_utils(phc_capture_time_sequence)

  function new(string name = "phc_capture_time_sequence");
    super.new(name);
  endfunction

  virtual task body();
    apb_write_sequence wr_seq;
    apb_read_sequence  rd_seq;

    // Issue CAPTURE (EN + CAPTURE = 0x5)
    wr_seq = apb_write_sequence::type_id::create("wr_ctrl_cap");
    wr_seq.addr = REG_CTRL;
    wr_seq.data = 32'h5;  // EN=1, CAPTURE=1
    wr_seq.start(m_sequencer);

    // Read captured seconds low
    rd_seq = apb_read_sequence::type_id::create("rd_cap_sec_lo");
    rd_seq.addr = REG_CAP_SECONDS_LO;
    rd_seq.start(m_sequencer);
    cap_seconds[31:0] = rd_seq.rdata;

    // Read captured seconds high
    rd_seq = apb_read_sequence::type_id::create("rd_cap_sec_hi");
    rd_seq.addr = REG_CAP_SECONDS_HI;
    rd_seq.start(m_sequencer);
    cap_seconds[47:32] = rd_seq.rdata[15:0];

    // Read captured nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_cap_ns");
    rd_seq.addr = REG_CAP_NANOSECONDS;
    rd_seq.start(m_sequencer);
    cap_nanoseconds = rd_seq.rdata[29:0];

    // Read captured sub-nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_cap_sub_ns");
    rd_seq.addr = REG_CAP_NS_FRAC;
    rd_seq.start(m_sequencer);
    cap_sub_nanoseconds = rd_seq.rdata;

    `uvm_info("SEQ", $sformatf("Captured time: %0d.%09d (sub_ns=0x%08h)",
      cap_seconds, cap_nanoseconds, cap_sub_nanoseconds), UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_CAPTURE_TIME_SEQUENCE_SV
