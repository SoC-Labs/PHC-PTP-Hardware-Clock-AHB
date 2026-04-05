///////////////////////////////////////////////////////////////////////////////
// phc_pkg.sv
///////////////////////////////////////////////////////////////////////////////
// Package containing all UVM testbench components for PHC verification.
///////////////////////////////////////////////////////////////////////////////

`ifndef GUARD_PHC_PKG_SV
`define GUARD_PHC_PKG_SV

package phc_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // ---------------------------------------------------------------
  // PHC register map constants
  // ---------------------------------------------------------------
  // Region 0: Configuration and Status
  parameter REG_CTRL            = 12'h000;
  parameter REG_STATUS          = 12'h004;
  parameter REG_NS_INCR         = 12'h008;
  parameter REG_NS_INCR_FRAC    = 12'h00C;
  parameter REG_SET_SECONDS_LO  = 12'h010;
  parameter REG_SET_SECONDS_HI  = 12'h014;
  parameter REG_SET_NANOSECONDS = 12'h018;
  parameter REG_INT_EN          = 12'h01C;

  // Region 1: Capture and Alarm
  parameter REG_CAP_SECONDS_LO   = 12'h020;
  parameter REG_CAP_SECONDS_HI   = 12'h024;
  parameter REG_CAP_NANOSECONDS  = 12'h028;
  parameter REG_CAP_NS_FRAC      = 12'h02C;
  parameter REG_ALARM_SECONDS_LO = 12'h030;
  parameter REG_ALARM_SECONDS_HI = 12'h034;
  parameter REG_ALARM_NANOSECONDS = 12'h038;
  parameter REG_ALARM_CTRL       = 12'h03C;

  // Region 2: Hardware Capture Registers
  parameter REG_HW_CAP_SECONDS_LO   = 12'h040;
  parameter REG_HW_CAP_SECONDS_HI   = 12'h044;
  parameter REG_HW_CAP_NANOSECONDS  = 12'h048;
  parameter REG_HW_CAP_NS_FRAC      = 12'h04C;

  // Region 3: Ethernet PTP RX Capture Registers
  parameter REG_ETH_RX_CAP_SECONDS_LO   = 12'h060;
  parameter REG_ETH_RX_CAP_SECONDS_HI   = 12'h064;
  parameter REG_ETH_RX_CAP_NANOSECONDS  = 12'h068;
  parameter REG_ETH_RX_CAP_NS_FRAC      = 12'h06C;

  // Region 4: Ethernet PTP TX Capture Registers
  parameter REG_ETH_TX_CAP_SECONDS_LO   = 12'h080;
  parameter REG_ETH_TX_CAP_SECONDS_HI   = 12'h084;
  parameter REG_ETH_TX_CAP_NANOSECONDS  = 12'h088;
  parameter REG_ETH_TX_CAP_NS_FRAC      = 12'h08C;

  // Region 5: Servo Configuration Registers
  parameter REG_SERVO_CTRL       = 12'h0A0;
  parameter REG_SYNC_INTERVAL    = 12'h0A4;
  parameter REG_SERVO_STATUS     = 12'h0A8;

  // CTRL register bit positions
  parameter CTRL_EN       = 0;
  parameter CTRL_SET_TIME = 1;
  parameter CTRL_CAPTURE  = 2;

  // STATUS register bit positions
  parameter STATUS_RUNNING   = 0;
  parameter STATUS_PPS       = 1;
  parameter STATUS_ALARM_HIT = 2;

  // INT_EN register bit positions
  parameter INT_EN_PPS   = 0;
  parameter INT_EN_ALARM = 1;

  // ALARM_CTRL register bit positions
  parameter ALARM_ARM         = 0;
  parameter ALARM_AUTO_DISARM = 1;

  // SERVO_CTRL register bit positions
  parameter SERVO_SRC_SEL    = 0;
  parameter SERVO_HA1588_EN  = 1;

  // SERVO_STATUS register bit positions
  parameter SERVO_STATUS_LOCKED     = 0;
  parameter SERVO_STATUS_PHASE_STEP = 1;

  // Hardware constants
  parameter NS_PER_SECOND          = 999_999_999;
  parameter DEFAULT_NS_INCR        = 4;   // 4 ns for 250 MHz
  parameter DEFAULT_SYNC_INTERVAL  = 999_999_999;  // ~1 Hz

  // ---------------------------------------------------------------
  // APB master agent
  // ---------------------------------------------------------------
  `include "apb_master_transaction.sv"
  `include "apb_master_driver.sv"
  `include "apb_master_monitor.sv"
  `include "apb_master_sequencer.sv"
  `include "apb_master_agent.sv"

  // ---------------------------------------------------------------
  // Environment
  // ---------------------------------------------------------------
  `include "phc_scoreboard.sv"
  `include "phc_env.sv"

  // ---------------------------------------------------------------
  // Sequences
  // ---------------------------------------------------------------
  `include "apb_write_sequence.sv"
  `include "apb_read_sequence.sv"
  `include "phc_init_sequence.sv"
  `include "phc_set_time_sequence.sv"
  `include "phc_capture_time_sequence.sv"
  `include "phc_hw_capture_read_sequence.sv"
  `include "phc_eth_capture_read_sequence.sv"
  `include "phc_servo_read_sequence.sv"

  // ---------------------------------------------------------------
  // Tests
  // ---------------------------------------------------------------
  `include "phc_base_test.sv"
  `include "phc_register_test.sv"
  `include "phc_clock_test.sv"
  `include "phc_alarm_test.sv"
  `include "phc_hw_capture_test.sv"
  `include "phc_eth_capture_test.sv"
  `include "phc_servo_config_test.sv"
  `include "phc_servo_mux_test.sv"

endpackage

`endif // GUARD_PHC_PKG_SV
