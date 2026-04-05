///////////////////////////////////////////////////////////////////////////////
// phc_eth_capture_read_sequence.sv
///////////////////////////////////////////////////////////////////////////////
// APB sequence to read Ethernet PTP captured time from Region 3 (RX) and
// Region 4 (TX).
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_ETH_CAPTURE_READ_SEQUENCE_SV
`define GUARD_PHC_ETH_CAPTURE_READ_SEQUENCE_SV

class phc_eth_capture_read_sequence extends uvm_sequence #(apb_master_transaction);

  // Select which bank to read: 0 = RX, 1 = TX
  bit read_tx;

  // Captured results (available after body() completes)
  bit [47:0] eth_cap_seconds;
  bit [29:0] eth_cap_nanoseconds;
  bit [31:0] eth_cap_sub_nanoseconds;

  `uvm_object_utils(phc_eth_capture_read_sequence)

  function new(string name = "phc_eth_capture_read_sequence");
    super.new(name);
    read_tx = 0;
  endfunction

  virtual task body();
    apb_read_sequence rd_seq;
    bit [11:0] base_addr;

    base_addr = read_tx ? 12'h080 : 12'h060;

    // Read captured seconds low
    rd_seq = apb_read_sequence::type_id::create("rd_eth_cap_sec_lo");
    rd_seq.addr = base_addr + 12'h000;
    rd_seq.start(m_sequencer);
    eth_cap_seconds[31:0] = rd_seq.rdata;

    // Read captured seconds high
    rd_seq = apb_read_sequence::type_id::create("rd_eth_cap_sec_hi");
    rd_seq.addr = base_addr + 12'h004;
    rd_seq.start(m_sequencer);
    eth_cap_seconds[47:32] = rd_seq.rdata[15:0];

    // Read captured nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_eth_cap_ns");
    rd_seq.addr = base_addr + 12'h008;
    rd_seq.start(m_sequencer);
    eth_cap_nanoseconds = rd_seq.rdata[29:0];

    // Read captured sub-nanoseconds
    rd_seq = apb_read_sequence::type_id::create("rd_eth_cap_sub_ns");
    rd_seq.addr = base_addr + 12'h00C;
    rd_seq.start(m_sequencer);
    eth_cap_sub_nanoseconds = rd_seq.rdata;

    `uvm_info("SEQ", $sformatf("ETH %s Captured time: %0d.%09d (sub_ns=0x%08h)",
      read_tx ? "TX" : "RX",
      eth_cap_seconds, eth_cap_nanoseconds, eth_cap_sub_nanoseconds), UVM_LOW)
  endtask

endclass

`endif // GUARD_PHC_ETH_CAPTURE_READ_SEQUENCE_SV
