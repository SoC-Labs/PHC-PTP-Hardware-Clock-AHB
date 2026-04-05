///////////////////////////////////////////////////////////////////////////////
// phc_eth_capture_test.sv
///////////////////////////////////////////////////////////////////////////////
// Tests PHC Ethernet PTP capture functionality:
//   1. ETH RX capture latches running time into Region 3 registers
//   2. ETH TX capture latches running time into Region 4 registers
//   3. ETH captures are independent of SW and HW captures
//   4. ETH capture registers are read-only
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_ETH_CAPTURE_TEST_SV
`define GUARD_PHC_ETH_CAPTURE_TEST_SV

class phc_eth_capture_test extends phc_base_test;

  `uvm_component_utils(phc_eth_capture_test)

  function new(string name = "phc_eth_capture_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual task main_phase(uvm_phase phase);
    phc_init_sequence              init_seq;
    phc_set_time_sequence          set_seq;
    phc_eth_capture_read_sequence  eth_rx_seq;
    phc_eth_capture_read_sequence  eth_tx_seq;
    phc_capture_time_sequence      sw_cap_seq;
    apb_read_sequence              rd_seq;
    apb_write_sequence             wr_seq;

    phase.raise_objection(this);

    `uvm_info("TEST", "=== PHC Ethernet Capture Test ===", UVM_LOW)

    // Initialize: deassert sideband signals
    vif.eth_rx_capture = 1'b0;
    vif.eth_tx_capture = 1'b0;

    // Initialize clock
    init_seq = phc_init_sequence::type_id::create("init_seq");
    init_seq.start(env.apb_agt.sequencer);

    // Set a known time
    set_seq = phc_set_time_sequence::type_id::create("set_seq");
    set_seq.seconds     = 48'd1000;
    set_seq.nanoseconds = 30'd200_000_000;
    set_seq.start(env.apb_agt.sequencer);

    // Wait for time to advance
    repeat (20) @(posedge vif.clk);

    // ---------------------------------------------------------------
    // Test 1: ETH RX capture latches running time
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 1: ETH RX capture latches running time", UVM_LOW)

    @(posedge vif.clk);
    vif.eth_rx_capture = 1'b1;
    @(posedge vif.clk);
    vif.eth_rx_capture = 1'b0;
    repeat (3) @(posedge vif.clk);

    eth_rx_seq = phc_eth_capture_read_sequence::type_id::create("eth_rx_seq1");
    eth_rx_seq.read_tx = 0;
    eth_rx_seq.start(env.apb_agt.sequencer);

    if (eth_rx_seq.eth_cap_seconds !== 48'd1000)
      `uvm_error("TEST", $sformatf("Expected ETH RX cap seconds=1000, got %0d", eth_rx_seq.eth_cap_seconds))

    if (eth_rx_seq.eth_cap_nanoseconds < 200_000_000 || eth_rx_seq.eth_cap_nanoseconds > 200_001_000)
      `uvm_error("TEST", $sformatf("Expected ETH RX cap ns ~200000000, got %0d", eth_rx_seq.eth_cap_nanoseconds))

    `uvm_info("TEST", "Test 1: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 2: ETH TX capture latches running time
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 2: ETH TX capture latches running time", UVM_LOW)

    repeat (30) @(posedge vif.clk);

    @(posedge vif.clk);
    vif.eth_tx_capture = 1'b1;
    @(posedge vif.clk);
    vif.eth_tx_capture = 1'b0;
    repeat (3) @(posedge vif.clk);

    eth_tx_seq = phc_eth_capture_read_sequence::type_id::create("eth_tx_seq1");
    eth_tx_seq.read_tx = 1;
    eth_tx_seq.start(env.apb_agt.sequencer);

    if (eth_tx_seq.eth_cap_seconds !== 48'd1000)
      `uvm_error("TEST", $sformatf("Expected ETH TX cap seconds=1000, got %0d", eth_tx_seq.eth_cap_seconds))

    // TX capture should be later than RX capture
    if (eth_tx_seq.eth_cap_nanoseconds <= eth_rx_seq.eth_cap_nanoseconds)
      `uvm_error("TEST", $sformatf("ETH TX ns (%0d) should be later than ETH RX ns (%0d)",
        eth_tx_seq.eth_cap_nanoseconds, eth_rx_seq.eth_cap_nanoseconds))

    `uvm_info("TEST", "Test 2: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 3: ETH captures independent of SW capture
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 3: ETH captures independent of SW capture", UVM_LOW)

    // Do a SW capture
    sw_cap_seq = phc_capture_time_sequence::type_id::create("sw_cap_seq");
    sw_cap_seq.start(env.apb_agt.sequencer);

    // Re-read ETH RX — should be unchanged
    rd_seq = apb_read_sequence::type_id::create("rd_eth_rx_ns");
    rd_seq.addr = REG_ETH_RX_CAP_NANOSECONDS;
    rd_seq.start(env.apb_agt.sequencer);

    if (rd_seq.rdata[29:0] !== eth_rx_seq.eth_cap_nanoseconds)
      `uvm_error("TEST", "ETH RX capture changed after SW capture pulse")

    `uvm_info("TEST", "Test 3: PASSED", UVM_LOW)

    // ---------------------------------------------------------------
    // Test 4: ETH capture registers are read-only
    // ---------------------------------------------------------------
    `uvm_info("TEST", "Test 4: ETH capture registers are read-only", UVM_LOW)

    rd_seq = apb_read_sequence::type_id::create("rd_eth_rx_before");
    rd_seq.addr = REG_ETH_RX_CAP_SECONDS_LO;
    rd_seq.start(env.apb_agt.sequencer);
    begin
      bit [31:0] before_val = rd_seq.rdata;

      wr_seq = apb_write_sequence::type_id::create("wr_eth_rx_cap");
      wr_seq.addr = REG_ETH_RX_CAP_SECONDS_LO;
      wr_seq.data = 32'hFFFF_FFFF;
      wr_seq.start(env.apb_agt.sequencer);

      rd_seq = apb_read_sequence::type_id::create("rd_eth_rx_after");
      rd_seq.addr = REG_ETH_RX_CAP_SECONDS_LO;
      rd_seq.start(env.apb_agt.sequencer);

      if (rd_seq.rdata !== before_val)
        `uvm_error("TEST", $sformatf("ETH_RX_CAP_SECONDS_LO should be read-only: before=0x%08h, after=0x%08h",
          before_val, rd_seq.rdata))
    end

    `uvm_info("TEST", "Test 4: PASSED", UVM_LOW)

    repeat (10) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask

endclass

`endif // GUARD_PHC_ETH_CAPTURE_TEST_SV
