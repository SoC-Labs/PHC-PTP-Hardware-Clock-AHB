///////////////////////////////////////////////////////////////////////////////
// phc_hw_capture_read_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to read hardware-captured PTP clock time from Region 2:
//   1. Read back HW-captured seconds, nanoseconds, and sub-nanoseconds
//
// Note: The hw_capture pulse is driven externally (not via APB), so this
// sequence only reads back the latched values.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_HW_CAPTURE_READ_SEQUENCE_SV
`define GUARD_PHC_HW_CAPTURE_READ_SEQUENCE_SV

class phc_hw_capture_read_sequence extends uvm_sequence #(apb_master_transaction);

  // Captured results (available after body() completes)
  bit [47:0] hw_cap_seconds;
  bit [29:0] hw_cap_nanoseconds;
  bit [31:0] hw_cap_sub_nanoseconds;

  `uvm_object_utils(phc_hw_capture_read_sequence)

  function new(string name = "phc_hw_capture_read_sequence");
    super.new(name);
  endfunction

  virtual task body();
    apb_read_sequence rd_seq;

    // Read HW captured seconds low
    rd_seq = apb_read_sequence::type_id::create("rd_hw_cap_sec_lo");
    rd_seq.addr = REG_HW_CAP_SECONDS_LO;
    rd_seq.start(m_sequencer);
    hw_cap_seconds[31:0] = rd_seq.rdata;

    // Read HW captured seconds high
    rd_seq = apb_read_sequence::type_id::create("rd_hw_cap_sec_hi");
    rd_seq.addr = REG_HW_CAP_SECONDS_HI;
    rd_seq.start(m_sequencer);
    hw_cap_seconds[47:32] = rd_seq.rdata[15:0];

    // Read HW captured nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_hw_cap_ns");
    rd_seq.addr = REG_HW_CAP_NANOSECONDS;
    rd_seq.start(m_sequencer);
    hw_cap_nanoseconds = rd_seq.rdata[29:0];

    // Read HW captured sub-nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_hw_cap_sub_ns");
    rd_seq.addr = REG_HW_CAP_NS_FRAC;
    rd_seq.start(m_sequencer);
    hw_cap_sub_nanoseconds = rd_seq.rdata;

    `uvm_info("SEQ", $sformatf("HW Captured time: %0d.%09d (sub_ns=0x%08h)",
      hw_cap_seconds, hw_cap_nanoseconds, hw_cap_sub_nanoseconds), UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_HW_CAPTURE_READ_SEQUENCE_SV
