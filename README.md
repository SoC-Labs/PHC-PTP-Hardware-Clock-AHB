# PTP Hardware Clock AHB

IEEE 1588 Precision Time Protocol (PTP) hardware clock IP with AHB/APB register
interface. Maintains a 48-bit seconds + 30-bit nanoseconds + 32-bit fractional
sub-nanosecond timestamp counter with configurable increment, designed for clock
frequencies of 200-250 MHz.

A joint work commissioned on behalf of SoC Labs, under Arm Academic Access license.

## Features

- **Timestamp counter**: 48-bit seconds + 30-bit nanoseconds + 32-bit sub-nanosecond accumulator
- **Configurable increment**: Integer (`ns_incr`) and fractional (`ns_incr_frac`) per-cycle increment
- **Pulse-per-second (PPS)**: One-cycle pulse output on second rollover
- **Software capture**: Atomic snapshot of current time triggered via APB/AHB register write
- **Hardware capture**: Independent atomic snapshot triggered by external `hw_capture` signal (e.g. TideLink PTP)
- **Ethernet PTP capture**: Two additional capture banks (`eth_rx_capture`, `eth_tx_capture`) for IEEE 1588 PTP frame timestamping from an Ethernet MAC subsystem
- **Hardware servo source mux**: Two-source selection mux controlled by `SERVO_CTRL` register — source 0 (e.g. TideLink PTP) or source 1 (e.g. HA1588 servo). Each source provides capture, time-set, and fractional increment adjustment interfaces
- **Servo configuration registers**: `SERVO_CTRL` (source select, enable), `SYNC_INTERVAL` (configurable sync period), and `SERVO_STATUS` (locked, phase-step active) for external servo integration
- **Alarm**: Programmable alarm with auto-disarm, triggers when time >= threshold
- **Interrupts**: PPS and alarm IRQs, individually gatable via `INT_EN` register
- **Bus interfaces**: APB slave (direct) or AHB slave (via CMSDK `cmsdk_ahb_to_apb` bridge)

## Module Hierarchy

| Module            | Description                                         |
|-------------------|-----------------------------------------------------|
| `PHC_AHB`         | AHB wrapper (includes AHB-to-APB bridge), exposes two hardware servo source ports |
| `phc`             | APB top-level (clock core + register interface + servo source mux) |
| `phc_clock_core`  | Timestamp counter core with SW/HW/ETH capture banks |
| `phc_apb_regs`    | APB register interface with alarm, IRQ, and servo config logic |

## Register Map

### Region 0 (0x000-0x01C): Configuration and Status

| Offset | Name             | Access | Description                                          |
|--------|------------------|--------|------------------------------------------------------|
| 0x000  | CTRL             | RW     | [0]=EN, [1]=SET_TIME (W1S), [2]=CAPTURE (W1S)       |
| 0x004  | STATUS           | RO     | [0]=running, [1]=pps_sticky, [2]=alarm_hit           |
| 0x008  | NS_INCR          | RW     | Nanosecond increment per cycle [7:0]                 |
| 0x00C  | NS_INCR_FRAC     | RW     | Sub-nanosecond fractional increment [31:0]           |
| 0x010  | SET_SECONDS_LO   | RW     | Seconds to load [31:0]                               |
| 0x014  | SET_SECONDS_HI   | RW     | Seconds to load [47:32]                              |
| 0x018  | SET_NANOSECONDS  | RW     | Nanoseconds to load [29:0]                           |
| 0x01C  | INT_EN           | RW     | [0]=PPS IRQ en, [1]=ALARM IRQ en                     |

### Region 1 (0x020-0x03C): Software Capture and Alarm

| Offset | Name              | Access | Description                                         |
|--------|-------------------|--------|-----------------------------------------------------|
| 0x020  | CAP_SECONDS_LO    | RO     | Captured seconds [31:0]                             |
| 0x024  | CAP_SECONDS_HI    | RO     | Captured seconds [47:32]                            |
| 0x028  | CAP_NANOSECONDS   | RO     | Captured nanoseconds [29:0]                         |
| 0x02C  | CAP_NS_FRAC       | RO     | Captured sub-nanoseconds [31:0]                     |
| 0x030  | ALARM_SECONDS_LO  | RW     | Alarm seconds [31:0]                                |
| 0x034  | ALARM_SECONDS_HI  | RW     | Alarm seconds [47:32]                               |
| 0x038  | ALARM_NANOSECONDS | RW     | Alarm nanoseconds [29:0]                            |
| 0x03C  | ALARM_CTRL        | RW     | [0]=ARM, [1]=AUTO_DISARM                            |

### Region 2 (0x040-0x04C): Hardware Capture

| Offset | Name                 | Access | Description                                      |
|--------|----------------------|--------|--------------------------------------------------|
| 0x040  | HW_CAP_SECONDS_LO    | RO     | HW-captured seconds [31:0]                      |
| 0x044  | HW_CAP_SECONDS_HI    | RO     | HW-captured seconds [47:32]                     |
| 0x048  | HW_CAP_NANOSECONDS   | RO     | HW-captured nanoseconds [29:0]                  |
| 0x04C  | HW_CAP_NS_FRAC       | RO     | HW-captured sub-nanoseconds [31:0]              |

### Region 3 (0x060-0x06C): Ethernet PTP RX Capture

| Offset | Name                      | Access | Description                                 |
|--------|---------------------------|--------|---------------------------------------------|
| 0x060  | ETH_RX_CAP_SECONDS_LO     | RO     | Ethernet RX captured seconds [31:0]        |
| 0x064  | ETH_RX_CAP_SECONDS_HI     | RO     | Ethernet RX captured seconds [47:32]       |
| 0x068  | ETH_RX_CAP_NANOSECONDS    | RO     | Ethernet RX captured nanoseconds [29:0]    |
| 0x06C  | ETH_RX_CAP_NS_FRAC        | RO     | Ethernet RX captured sub-nanoseconds [31:0]|

### Region 4 (0x080-0x08C): Ethernet PTP TX Capture

| Offset | Name                      | Access | Description                                 |
|--------|---------------------------|--------|---------------------------------------------|
| 0x080  | ETH_TX_CAP_SECONDS_LO     | RO     | Ethernet TX captured seconds [31:0]        |
| 0x084  | ETH_TX_CAP_SECONDS_HI     | RO     | Ethernet TX captured seconds [47:32]       |
| 0x088  | ETH_TX_CAP_NANOSECONDS    | RO     | Ethernet TX captured nanoseconds [29:0]    |
| 0x08C  | ETH_TX_CAP_NS_FRAC        | RO     | Ethernet TX captured sub-nanoseconds [31:0]|

### Region 5 (0x0A0-0x0A8): Servo Configuration

| Offset | Name             | Access | Description                                          |
|--------|------------------|--------|------------------------------------------------------|
| 0x0A0  | SERVO_CTRL       | RW     | [0]=SRC_SEL (0=source 0/external, 1=source 1/ha1588), [1]=HA1588_SERVO_EN |
| 0x0A4  | SYNC_INTERVAL    | RW     | Sync interval in nanoseconds [29:0] (default 999,999,999 ~ 1 Hz) |
| 0x0A8  | SERVO_STATUS     | RO     | [0]=LOCKED, [1]=PHASE_STEP_ACTIVE                    |

The servo source mux in `phc` selects between two hardware servo sources based on
`SERVO_CTRL[0]` (SRC_SEL). Each source provides capture, time-set, and fractional
increment adjustment interfaces. `SERVO_CTRL[1]` (HA1588_SERVO_EN) and `SYNC_INTERVAL`
are configuration outputs intended for an external HA1588-style servo. `SERVO_STATUS`
reflects status inputs from the selected servo (lock and phase-step state).

## Parameters

| Parameter         | Default | Description                            |
|-------------------|---------|----------------------------------------|
| `SYS_DATA_W`     | 32      | System data width                      |
| `APB_ADDR_W`     | 12      | APB address width                      |
| `DEFAULT_NS_INCR` | 4      | Default ns increment (4 ns for 250 MHz)|

## Verification

The design is verified at four hierarchy levels using both cocotb and UVM:

| Level | Environment      | Tests | Description                            |
|-------|------------------|-------|----------------------------------------|
| 1     | `phc_clock_core` | 21    | Timestamp counter unit tests           |
| 2     | `phc_apb_regs`   | 46    | APB register interface unit tests      |
| 3     | `phc`            | 20    | Integration tests (core + regs + servo)|
| 4     | `PHC_AHB`        | 12    | AHB wrapper tests (via bridge)         |

See [cocotb/VERIFICATION_PLAN.md](cocotb/VERIFICATION_PLAN.md) for the full test list.

### Running cocotb tests

```bash
cd cocotb
make regression     # Run all test suites
make coverage       # Run with coverage merge
```

### Running UVM tests

```bash
cd uvm/phc
make run_all        # Run all UVM tests
make coverage       # Generate coverage report
```

## Directory Structure

```
src/rtl/            RTL source files
cocotb/             Cocotb testbenches and verification plan
uvm/phc/            UVM/SystemVerilog testbench
flist/              File lists for EDA tools
formal/             Formal verification scripts (X-propagation)
lint/               Static lint flow (Cadence HAL)
syn/asic/           ASIC synthesis flows (Design Compiler, RTL Architect)
```

## License

Arm Academic Access License. See individual source files for details.
