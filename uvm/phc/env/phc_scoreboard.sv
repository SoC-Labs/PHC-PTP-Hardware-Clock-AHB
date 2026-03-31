///////////////////////////////////////////////////////////////////////////////
// phc_scoreboard.sv
///////////////////////////////////////////////////////////////////////////////
// UVM scoreboard for PHC verification.
//
// Tracks APB register operations and checks for expected behavior.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_SCOREBOARD_SV
`define GUARD_PHC_SCOREBOARD_SV

class phc_scoreboard extends uvm_scoreboard;

  `uvm_component_utils(phc_scoreboard)

  // Analysis export
  uvm_analysis_imp #(apb_master_transaction, phc_scoreboard) apb_export;

  // Counters
  int unsigned apb_write_count;
  int unsigned apb_read_count;

  function new(string name = "phc_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    apb_write_count = 0;
    apb_read_count  = 0;
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    apb_export = new("apb_export", this);
  endfunction

  // ---------------------------------------------------------------
  // APB transactions
  // ---------------------------------------------------------------
  virtual function void write(apb_master_transaction tr);
    if (tr.write) begin
      apb_write_count++;
      `uvm_info("SB_APB", $sformatf("APB WRITE addr=0x%03h data=0x%08h",
        tr.addr, tr.wdata), UVM_HIGH)
    end else begin
      apb_read_count++;
      `uvm_info("SB_APB", $sformatf("APB READ addr=0x%03h data=0x%08h",
        tr.addr, tr.rdata), UVM_HIGH)
    end
  endfunction

  // ---------------------------------------------------------------
  // Report
  // ---------------------------------------------------------------
  virtual function void report_phase(uvm_phase phase);
    `uvm_info("SB_REPORT", $sformatf(
      "\n---------- PHC Scoreboard Summary ----------\n  APB writes: %0d\n  APB reads:  %0d\n---------------------------------------------",
      apb_write_count, apb_read_count), UVM_LOW)
  endfunction

endclass

`endif // GUARD_PHC_SCOREBOARD_SV
