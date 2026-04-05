# PHC (PTP Hardware Clock) Verification Plan

## Overview

This document describes the cocotb-based verification plan for the PTP Hardware
Clock IP.  The design is verified at four levels of hierarchy:

| Environment       | DUT              | Description                                    |
|-------------------|------------------|------------------------------------------------|
| `phc_clock_core`  | `phc_clock_core` | Timestamp counter unit tests                   |
| `phc_apb_regs`    | `phc_apb_regs`   | APB register interface unit tests              |
| `phc`             | `phc`            | Integration tests (clock core + APB regs)      |
| `phc_ahb`         | `PHC_AHB`        | AHB wrapper tests (via cmsdk_ahb_to_apb bridge)|

---

## 1. phc_clock_core (Unit Tests)

Tests the timestamp counter in isolation with direct signal driving.

| ID      | Test Name                        | Description                                                        |
|---------|----------------------------------|--------------------------------------------------------------------|
| CLK-01  | `test_reset_values`              | All outputs are zero after reset                                   |
| CLK-02  | `test_counter_increments`        | Nanoseconds increment by `ns_incr` each enabled cycle              |
| CLK-03  | `test_disabled_no_increment`     | Counter does not advance when `enable=0`                           |
| CLK-04  | `test_second_rollover`           | Seconds increment and ns wraps at 1,000,000,000                    |
| CLK-05  | `test_pps_pulse`                 | PPS asserts for exactly one cycle on second rollover               |
| CLK-06  | `test_pps_deasserts`             | PPS is low when no rollover occurs                                 |
| CLK-07  | `test_set_time`                  | `set_time` pulse loads seconds and nanoseconds                     |
| CLK-08  | `test_set_time_clears_sub_ns`    | `set_time` resets sub-nanosecond accumulator to zero               |
| CLK-09  | `test_capture_snapshot`          | `capture` pulse latches current time into capture registers        |
| CLK-10  | `test_capture_holds`             | Captured time does not change until next capture pulse             |
| CLK-11  | `test_fractional_increment`      | Sub-nanosecond accumulator carries into nanoseconds                |
| CLK-12  | `test_increment_change`          | Changing `ns_incr` mid-operation takes effect immediately          |
| CLK-13  | `test_hw_capture_snapshot`       | `hw_capture` pulse latches current time into hw capture registers  |
| CLK-14  | `test_hw_capture_holds`          | HW-captured time does not change until next `hw_capture` pulse     |
| CLK-15  | `test_hw_capture_independent_of_sw_capture` | HW capture and SW capture are independent registers     |
| CLK-16  | `test_hw_capture_sub_nanoseconds`| HW capture latches sub-nanosecond accumulator                      |
| CLK-17  | `test_eth_rx_capture_snapshot`   | `eth_rx_capture` latches current time into ETH RX capture registers |
| CLK-18  | `test_eth_tx_capture_snapshot`   | `eth_tx_capture` latches current time into ETH TX capture registers |
| CLK-19  | `test_eth_captures_hold`         | ETH capture registers hold until next pulse                        |
| CLK-20  | `test_eth_captures_independent`  | ETH RX, ETH TX, HW, and SW captures are all independent           |
| CLK-21  | `test_eth_rx_capture_sub_nanoseconds` | ETH RX capture latches sub-nanosecond accumulator             |

---

## 2. phc_apb_regs (Unit Tests)

Tests the APB register block in isolation with sideband inputs driven directly.

| ID      | Test Name                        | Description                                                        |
|---------|----------------------------------|--------------------------------------------------------------------|
| APB-01  | `test_ctrl_enable_rw`            | CTRL[0] (EN) is read-write, defaults to 0                         |
| APB-02  | `test_ctrl_set_time_self_clr`    | CTRL[1] (SET_TIME) pulses for one cycle then self-clears           |
| APB-03  | `test_ctrl_capture_self_clr`     | CTRL[2] (CAPTURE) pulses for one cycle then self-clears            |
| APB-04  | `test_status_reflects_inputs`    | STATUS register reflects running, pps, alarm_hit                   |
| APB-05  | `test_ns_incr_default`           | NS_INCR defaults to DEFAULT_NS_INCR parameter (4)                 |
| APB-06  | `test_ns_incr_rw`               | NS_INCR is read-write                                              |
| APB-07  | `test_ns_incr_frac_rw`          | NS_INCR_FRAC is read-write, defaults to 0                         |
| APB-08  | `test_set_seconds_lo_rw`        | SET_SECONDS_LO is read-write                                       |
| APB-09  | `test_set_seconds_hi_rw`        | SET_SECONDS_HI is read-write                                       |
| APB-10  | `test_set_nanoseconds_rw`       | SET_NANOSECONDS is read-write                                      |
| APB-11  | `test_int_en_rw`                | INT_EN register is read-write                                      |
| APB-12  | `test_cap_seconds_lo_ro`        | CAP_SECONDS_LO reflects sideband input                             |
| APB-13  | `test_cap_seconds_hi_ro`        | CAP_SECONDS_HI reflects sideband input                             |
| APB-14  | `test_cap_nanoseconds_ro`       | CAP_NANOSECONDS reflects sideband input                            |
| APB-15  | `test_cap_ns_frac_ro`           | CAP_NS_FRAC reflects sideband input                                |
| APB-16  | `test_alarm_seconds_lo_rw`      | ALARM_SECONDS_LO is read-write                                     |
| APB-17  | `test_alarm_seconds_hi_rw`      | ALARM_SECONDS_HI is read-write                                     |
| APB-18  | `test_alarm_nanoseconds_rw`     | ALARM_NANOSECONDS is read-write                                    |
| APB-19  | `test_alarm_ctrl_rw`            | ALARM_CTRL is read-write                                           |
| APB-20  | `test_alarm_hit_fires`          | alarm_hit asserts when armed and time matches                      |
| APB-21  | `test_alarm_auto_disarm`        | Alarm auto-disarms after hit when AUTO_DISARM=1                    |
| APB-22  | `test_pps_irq_gated`           | pps_irq only asserts when INT_EN[0]=1                              |
| APB-23  | `test_alarm_irq_gated`         | alarm_irq only asserts when INT_EN[1]=1                            |
| APB-24  | `test_pps_sticky_clear_on_read` | PPS sticky bit clears on STATUS read                               |
| APB-25  | `test_reset_clears_all`         | All registers return to default after reset                        |
| APB-26  | `test_hw_cap_seconds_lo_ro`     | HW_CAP_SECONDS_LO reflects sideband input                         |
| APB-27  | `test_hw_cap_seconds_hi_ro`     | HW_CAP_SECONDS_HI reflects sideband input                         |
| APB-28  | `test_hw_cap_nanoseconds_ro`    | HW_CAP_NANOSECONDS reflects sideband input                        |
| APB-29  | `test_hw_cap_ns_frac_ro`        | HW_CAP_NS_FRAC reflects sideband input                            |
| APB-30  | `test_hw_cap_regs_read_only`    | HW capture registers are read-only (writes have no effect)         |
| APB-31  | `test_eth_rx_cap_seconds_lo`    | ETH_RX_CAP_SECONDS_LO reflects sideband input                     |
| APB-32  | `test_eth_rx_cap_seconds_hi`    | ETH_RX_CAP_SECONDS_HI reflects sideband input                     |
| APB-33  | `test_eth_rx_cap_nanoseconds`   | ETH_RX_CAP_NANOSECONDS reflects sideband input                    |
| APB-34  | `test_eth_rx_cap_ns_frac`       | ETH_RX_CAP_NS_FRAC reflects sideband input                        |
| APB-35  | `test_eth_rx_cap_read_only`     | ETH RX capture registers are read-only                             |
| APB-36  | `test_eth_tx_cap_seconds_lo`    | ETH_TX_CAP_SECONDS_LO reflects sideband input                     |
| APB-37  | `test_eth_tx_cap_seconds_hi`    | ETH_TX_CAP_SECONDS_HI reflects sideband input                     |
| APB-38  | `test_eth_tx_cap_nanoseconds`   | ETH_TX_CAP_NANOSECONDS reflects sideband input                    |
| APB-39  | `test_eth_tx_cap_ns_frac`       | ETH_TX_CAP_NS_FRAC reflects sideband input                        |
| APB-40  | `test_eth_tx_cap_read_only`     | ETH TX capture registers are read-only                             |
| APB-41  | `test_servo_ctrl_src_sel_rw`    | SERVO_CTRL[0] (SRC_SEL) is read-write, defaults to 0              |
| APB-42  | `test_servo_ctrl_ha1588_en_rw`  | SERVO_CTRL[1] (HA1588_SERVO_EN) is read-write, defaults to 0      |
| APB-43  | `test_sync_interval_rw`         | SYNC_INTERVAL is read-write, defaults to 999,999,999              |
| APB-44  | `test_servo_status_locked_ro`   | SERVO_STATUS[0] (LOCKED) reflects sideband input                   |
| APB-45  | `test_servo_status_phase_step_ro` | SERVO_STATUS[1] (PHASE_STEP_ACTIVE) reflects sideband input      |
| APB-46  | `test_servo_status_read_only`   | SERVO_STATUS register is read-only (writes have no effect)         |

---

## 3. phc (Integration Tests)

Tests the full PHC module through the APB interface.

| ID      | Test Name                        | Description                                                        |
|---------|----------------------------------|--------------------------------------------------------------------|
| TOP-01  | `test_enable_starts_clock`       | Writing EN=1 starts the timestamp counter                          |
| TOP-02  | `test_time_advances`             | Nanoseconds advance after enabling                                 |
| TOP-03  | `test_set_and_read_time`         | Set time via registers, capture, and read back                     |
| TOP-04  | `test_pps_fires_on_rollover`     | PPS output asserts on second boundary                              |
| TOP-05  | `test_pps_irq_integration`       | PPS IRQ fires when enabled and second rolls over                   |
| TOP-06  | `test_alarm_integration`         | Alarm fires when clock reaches programmed time                     |
| TOP-07  | `test_alarm_irq_integration`     | Alarm IRQ fires when enabled and alarm matches                     |
| TOP-08  | `test_increment_adjustment`      | Changing NS_INCR affects counter rate                              |
| TOP-09  | `test_fractional_integration`    | Fractional increment produces sub-ns carry over time               |
| TOP-10  | `test_capture_while_running`     | Capture produces consistent snapshot of running clock              |
| TOP-11  | `test_disable_stops_clock`       | Writing EN=0 stops counter advancement                             |
| TOP-12  | `test_reset_during_operation`    | Reset returns all state to defaults while clock was running        |
| TOP-13  | `test_hw_capture_integration`    | HW capture latches running time into Region 2 registers            |
| TOP-14  | `test_hw_capture_independent_of_sw_capture` | HW and SW captures are independent through APB registers |
| TOP-15  | `test_hw_capture_sub_ns_frac`    | HW capture includes sub-nanosecond fractional value                |
| TOP-16  | `test_hw_capture_holds_until_next_pulse` | HW capture registers hold until next hw_capture pulse     |
| TOP-17  | `test_eth_rx_capture_integration`| ETH RX capture latches running time into Region 3 registers        |
| TOP-18  | `test_eth_tx_capture_integration`| ETH TX capture latches running time into Region 4 registers        |
| TOP-19  | `test_servo_ctrl_integration`    | SERVO_CTRL register controls servo source mux routing              |
| TOP-20  | `test_servo_status_integration`  | SERVO_STATUS reflects external servo locked/phase_step inputs      |

---

## 4. phc_ahb (AHB Wrapper Tests)

Tests register access through the cmsdk_ahb_to_apb bridge.

| ID      | Test Name                        | Description                                                        |
|---------|----------------------------------|--------------------------------------------------------------------|
| AHB-01  | `test_ahb_read_ns_incr_default`  | Read NS_INCR default value via AHB                                 |
| AHB-02  | `test_ahb_write_read_ns_incr`    | Write then read NS_INCR via AHB                                    |
| AHB-03  | `test_ahb_enable_clock`          | Enable clock via AHB CTRL write                                    |
| AHB-04  | `test_ahb_set_capture_read_time` | Full set-capture-read flow via AHB                                 |
| AHB-05  | `test_ahb_alarm_flow`            | Configure and trigger alarm via AHB                                |
| AHB-06  | `test_ahb_pps_irq`              | PPS IRQ via AHB register access                                    |
| AHB-07  | `test_ahb_hw_capture_flow`       | HW capture latches time readable via AHB Region 2                  |
| AHB-08  | `test_ahb_hw_capture_independent`| HW and SW captures are independent via AHB                         |
| AHB-09  | `test_ahb_hw_capture_sub_ns`     | HW capture sub-nanosecond fractional register via AHB              |
| AHB-10  | `test_ahb_servo_ctrl_rw`         | SERVO_CTRL read-write via AHB                                      |
| AHB-11  | `test_ahb_sync_interval_rw`     | SYNC_INTERVAL read-write via AHB                                   |
| AHB-12  | `test_ahb_servo_status_ro`      | SERVO_STATUS read-only via AHB                                     |

---

## 5. phc — Servo Source Selection Tests

Tests the two-source hardware servo mux and SERVO_CTRL register.

| ID      | Test Name                          | Description                                                        |
|---------|------------------------------------|--------------------------------------------------------------------|
| SERVO-01| `test_servo_ctrl_rw`               | SERVO_CTRL at 0x0A0 is read-write, defaults to 0                  |
| SERVO-02| `test_sync_interval_rw`            | SYNC_INTERVAL at 0x0A4 is read-write, defaults to 999,999,999     |
| SERVO-03| `test_servo_status_ro`             | SERVO_STATUS at 0x0A8 reflects sideband inputs                    |
| SERVO-04| `test_servo_status_read_only`      | SERVO_STATUS writes have no effect                                 |
| SERVO-05| `test_servo_src_sel_default`       | Default SRC_SEL=0 routes source 0 to clock core                   |
| SERVO-06| `test_servo_src_sel_source_1`      | SRC_SEL=1 routes source 1 to clock core                           |
| SERVO-07| `test_servo_mux_capture_routing`   | hw_capture muxed correctly per SRC_SEL                             |
| SERVO-08| `test_servo_mux_set_time_routing`  | hw_set_time muxed correctly per SRC_SEL                            |
| SERVO-09| `test_servo_mux_adj_valid_routing` | hw_adj_valid muxed correctly per SRC_SEL                           |
| SERVO-10| `test_servo_hw_cap_both_sources`   | Both source 0 and source 1 see same hw_cap outputs                |

---

## 6. Cross-IP Integration Tests (in ethernet-mac-ahb repo)

These tests are located in `ethernet-mac-ahb/cocotb/ethmac_phc_sync/` and verify
the end-to-end PTP synchronisation path from Ethernet MAC to PHC.

| ID      | Test Name                        | Description                                                        |
|---------|----------------------------------|--------------------------------------------------------------------|
| SYNC-01 | `test_rx_event_captures_phc_time`| PTP RX frame triggers PHC ETH_RX_CAP time capture                 |
| SYNC-02 | `test_non_ptp_no_capture`        | Non-PTP frame does not update ETH_RX_CAP registers                |
| SYNC-03 | `test_tidelink_and_eth_independent` | TideLink HW_CAP and Ethernet ETH_RX_CAP are independent       |
| SYNC-04 | `test_desync_and_recovery`       | Intentionally desync PHC, correct via PTP offset, verify convergence |

---

## 7. HA1588 Servo Tests (in ethernet-mac-ahb repo)

These tests verify the ha1588_servo module standalone and within the subsystem.

| ID      | Test Name                          | Description                                                        |
|---------|------------------------------------|--------------------------------------------------------------------|
| HA-SRV-01| `test_reset_values`               | All outputs zero after reset                                       |
| HA-SRV-02| `test_disabled_no_activity`       | No activity when enable=0                                          |
| HA-SRV-03| `test_periodic_sync_fires`        | Sync timer fires at configured interval                            |
| HA-SRV-04| `test_cdc_handshake`              | CDC handshake correctly captures ha1588 time across clock domains  |
| HA-SRV-05| `test_phase_step_large_offset`    | Phase step when seconds differ                                     |
| HA-SRV-06| `test_phase_step_ns_threshold`    | Phase step when ns offset > threshold                              |
| HA-SRV-07| `test_freq_adj_small_offset`      | Frequency adjustment for small offsets                             |
| HA-SRV-08| `test_convergence`                | Offset decreases over multiple cycles                              |
| HA-SRV-09| `test_lock_counter`               | Lock asserts after 4 consecutive small offsets                     |
| HA-SRV-10| `test_lock_reset_on_phase_step`   | Lock counter resets on phase step                                  |
