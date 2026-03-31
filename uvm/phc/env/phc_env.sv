///////////////////////////////////////////////////////////////////////////////
// phc_env.sv
///////////////////////////////////////////////////////////////////////////////
// Top-level UVM environment for PHC verification.
//
// Contains:
//   - Custom APB master agent for register access
//   - Scoreboard
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_ENV_SV
`define GUARD_PHC_ENV_SV

class phc_env extends uvm_env;

  `uvm_component_utils(phc_env)

  // Components
  apb_master_agent   apb_agt;
  phc_scoreboard     sb;

  function new(string name = "phc_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    `uvm_info("build_phase", "Building phc_env...", UVM_LOW)

    // Create components
    apb_agt = apb_master_agent::type_id::create("apb_agt", this);
    sb      = phc_scoreboard::type_id::create("sb", this);

    `uvm_info("build_phase", "Build complete.", UVM_LOW)
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Connect APB monitor -> scoreboard
    apb_agt.ap.connect(sb.apb_export);
  endfunction

endclass

`endif // GUARD_PHC_ENV_SV
