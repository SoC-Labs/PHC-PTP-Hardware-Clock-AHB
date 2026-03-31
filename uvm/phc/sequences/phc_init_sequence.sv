///////////////////////////////////////////////////////////////////////////////
// phc_init_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to initialize PHC:
//   1. Set nanosecond increment (optional)
//   2. Enable the clock (CTRL.EN = 1)
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_INIT_SEQUENCE_SV
`define GUARD_PHC_INIT_SEQUENCE_SV

class phc_init_sequence extends uvm_sequence #(apb_master_transaction);

  bit [7:0]  ns_incr      = DEFAULT_NS_INCR;
  bit [31:0] ns_incr_frac = 32'h0;

  `uvm_object_utils(phc_init_sequence)

  function new(string name = "phc_init_sequence");
    super.new(name);
  endfunction

  virtual task body();
    apb_write_sequence wr_seq;

    `uvm_info("SEQ", $sformatf("Initializing PHC: ns_incr=%0d ns_incr_frac=0x%08h",
      ns_incr, ns_incr_frac), UVM_LOW)

    // Set nanosecond increment
    wr_seq = apb_write_sequence::type_id::create("wr_ns_incr");
    wr_seq.addr = REG_NS_INCR;
    wr_seq.data = {24'h0, ns_incr};
    wr_seq.start(m_sequencer);

    // Set fractional increment
    wr_seq = apb_write_sequence::type_id::create("wr_ns_incr_frac");
    wr_seq.addr = REG_NS_INCR_FRAC;
    wr_seq.data = ns_incr_frac;
    wr_seq.start(m_sequencer);

    // Enable the clock (CTRL.EN = 1)
    wr_seq = apb_write_sequence::type_id::create("wr_ctrl_en");
    wr_seq.addr = REG_CTRL;
    wr_seq.data = 32'h1;  // EN = 1
    wr_seq.start(m_sequencer);

    `uvm_info("SEQ", "PHC initialization complete.", UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_INIT_SEQUENCE_SV
