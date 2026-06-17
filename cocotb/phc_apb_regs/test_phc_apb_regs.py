"""Cocotb testbench for phc_apb_regs standalone.

Tests the APB register interface in isolation — no clock core,
just the register block with sideband inputs driven directly.
"""

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

CLK_PERIOD_NS = 4

# Register offsets — Region 0
OFF_CTRL            = 0x000
OFF_STATUS          = 0x004
OFF_NS_INCR         = 0x008
OFF_NS_INCR_FRAC    = 0x00C
OFF_SET_SECONDS_LO  = 0x010
OFF_SET_SECONDS_HI  = 0x014
OFF_SET_NANOSECONDS = 0x018
OFF_INT_EN          = 0x01C

# Register offsets — Region 1
OFF_CAP_SECONDS_LO   = 0x020
OFF_CAP_SECONDS_HI   = 0x024
OFF_CAP_NANOSECONDS  = 0x028
OFF_CAP_NS_FRAC      = 0x02C
OFF_ALARM_SECONDS_LO = 0x030
OFF_ALARM_SECONDS_HI = 0x034
OFF_ALARM_NANOSECONDS = 0x038
OFF_ALARM_CTRL       = 0x03C

# Register offsets — Region 2
OFF_HW_CAP_SECONDS_LO   = 0x040
OFF_HW_CAP_SECONDS_HI   = 0x044
OFF_HW_CAP_NANOSECONDS  = 0x048
OFF_HW_CAP_NS_FRAC      = 0x04C

# Register offsets — Region 3 (Ethernet PTP RX Capture)
OFF_ETH_RX_CAP_SECONDS_LO   = 0x060
OFF_ETH_RX_CAP_SECONDS_HI   = 0x064
OFF_ETH_RX_CAP_NANOSECONDS  = 0x068
OFF_ETH_RX_CAP_NS_FRAC      = 0x06C

# Register offsets — Region 4 (Ethernet PTP TX Capture)
OFF_ETH_TX_CAP_SECONDS_LO   = 0x080
OFF_ETH_TX_CAP_SECONDS_HI   = 0x084
OFF_ETH_TX_CAP_NANOSECONDS  = 0x088
OFF_ETH_TX_CAP_NS_FRAC      = 0x08C

# Register offsets — Region 5 (Servo Configuration)
OFF_SERVO_CTRL     = 0x0A0
OFF_SYNC_INTERVAL  = 0x0A4
OFF_SERVO_STATUS   = 0x0A8


# ── Helpers ──────────────────────────────────────────────────────────────────

async def setup(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_PERIOD_NS, units="ns").start())
    dut.psel.value    = 0
    dut.penable.value = 0
    dut.pwrite.value  = 0
    dut.paddr.value   = 0
    dut.pwdata.value  = 0
    dut.seconds.value           = 0
    dut.nanoseconds.value       = 0
    dut.sub_nanoseconds.value   = 0
    dut.cap_seconds.value       = 0
    dut.cap_nanoseconds.value   = 0
    dut.cap_sub_nanoseconds.value = 0
    dut.hw_capture.value          = 0
    dut.hw_cap_seconds.value      = 0
    dut.hw_cap_nanoseconds.value  = 0
    dut.hw_cap_sub_nanoseconds.value = 0
    dut.eth_rx_capture.value      = 0
    dut.eth_tx_capture.value      = 0
    dut.eth_rx_cap_seconds.value  = 0
    dut.eth_rx_cap_nanoseconds.value = 0
    dut.eth_rx_cap_sub_nanoseconds.value = 0
    dut.eth_tx_cap_seconds.value  = 0
    dut.eth_tx_cap_nanoseconds.value = 0
    dut.eth_tx_cap_sub_nanoseconds.value = 0
    dut.pps.value               = 0
    dut.running.value           = 0
    dut.servo_locked.value      = 0
    dut.servo_phase_step_active.value = 0


async def do_reset(dut):
    dut.resetn.value = 0
    await ClockCycles(dut.clk, 5)
    dut.resetn.value = 1
    await ClockCycles(dut.clk, 2)


async def apb_write(dut, addr, data):
    await RisingEdge(dut.clk)
    dut.psel.value    = 1
    dut.penable.value = 0
    dut.pwrite.value  = 1
    dut.paddr.value   = addr & 0xFFF
    dut.pwdata.value  = data
    await RisingEdge(dut.clk)
    dut.penable.value = 1
    await RisingEdge(dut.clk)
    dut.psel.value    = 0
    dut.penable.value = 0
    dut.pwrite.value  = 0


async def apb_read(dut, addr):
    await RisingEdge(dut.clk)
    dut.psel.value    = 1
    dut.penable.value = 0
    dut.pwrite.value  = 0
    dut.paddr.value   = addr & 0xFFF
    await RisingEdge(dut.clk)
    dut.penable.value = 1
    await RisingEdge(dut.clk)
    rdata = int(dut.prdata.value)
    dut.psel.value    = 0
    dut.penable.value = 0
    return rdata


# ══════════════════════════════════════════════════════════════════════════════
# Region 0 Tests
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_apb_01_ctrl_enable_rw(dut):
    """APB-01: CTRL[0] (EN) is read-write, defaults to 0."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_CTRL)
    assert (val & 1) == 0, "EN should default to 0"

    await apb_write(dut, OFF_CTRL, 0x1)
    await RisingEdge(dut.clk)
    assert int(dut.ctrl_enable.value) == 1

    val = await apb_read(dut, OFF_CTRL)
    assert (val & 1) == 1


@cocotb.test()
async def test_apb_02_ctrl_set_time_self_clr(dut):
    """APB-02: CTRL[1] (SET_TIME) pulses for one cycle then self-clears."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_CTRL, 0x2)  # SET_TIME
    await ClockCycles(dut.clk, 2)
    # After the write, set_time should have pulsed and gone low
    assert int(dut.ctrl_set_time.value) == 0, "SET_TIME should self-clear"


@cocotb.test()
async def test_apb_03_ctrl_capture_self_clr(dut):
    """APB-03: CTRL[2] (CAPTURE) pulses for one cycle then self-clears."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_CTRL, 0x4)  # CAPTURE
    await ClockCycles(dut.clk, 2)
    assert int(dut.ctrl_capture.value) == 0, "CAPTURE should self-clear"


@cocotb.test()
async def test_apb_04_status_reflects_inputs(dut):
    """APB-04 (bug R5): STATUS[0] reflects the clock core's true run-state
    input, NOT the latched CTRL.enable request.

    Before the R5 fix STATUS[0] read back ctrl_enable_r, so firmware polling
    "did the clock start?" always saw its own enable request (self-fulfilling),
    and a gated/stalled core still reported running. STATUS[0] must now track
    the `running` sideband from the clock core.
    """
    await setup(dut)
    await do_reset(dut)

    # Enable request set, but core gated (running=0) → STATUS[0] must read 0.
    # (Under the old bug this would read 1, just mirroring the enable request.)
    await apb_write(dut, OFF_CTRL, 0x1)
    dut.running.value = 0
    await ClockCycles(dut.clk, 2)
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 0, \
        "STATUS[0] must report 0 when core not running, even with EN=1 (R5)"

    # Core now actually advancing → STATUS[0] reads 1.
    dut.running.value = 1
    await ClockCycles(dut.clk, 2)
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 1, "STATUS[0] should be 1 when core is running (R5)"

    # Core gated again with EN still latched → STATUS[0] drops to 0 (not self-held).
    dut.running.value = 0
    await ClockCycles(dut.clk, 2)
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 0, \
        "STATUS[0] must follow run-state low even with EN still set (R5)"


@cocotb.test()
async def test_apb_05_ns_incr_default(dut):
    """APB-05: NS_INCR defaults to DEFAULT_NS_INCR parameter (4)."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_NS_INCR)
    assert val == 4, f"Expected NS_INCR=4, got {val}"


@cocotb.test()
async def test_apb_06_ns_incr_rw(dut):
    """APB-06: NS_INCR is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_NS_INCR, 5)
    val = await apb_read(dut, OFF_NS_INCR)
    assert val == 5, f"Expected 5, got {val}"
    assert int(dut.ns_incr.value) == 5


@cocotb.test()
async def test_apb_07_ns_incr_frac_rw(dut):
    """APB-07: NS_INCR_FRAC is read-write, defaults to 0."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_NS_INCR_FRAC)
    assert val == 0

    await apb_write(dut, OFF_NS_INCR_FRAC, 0xDEAD_BEEF)
    val = await apb_read(dut, OFF_NS_INCR_FRAC)
    assert val == 0xDEAD_BEEF, f"Expected 0xDEADBEEF, got 0x{val:08X}"


@cocotb.test()
async def test_apb_08_set_seconds_lo_rw(dut):
    """APB-08: SET_SECONDS_LO is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_SET_SECONDS_LO, 0x1234_5678)
    val = await apb_read(dut, OFF_SET_SECONDS_LO)
    assert val == 0x1234_5678


@cocotb.test()
async def test_apb_09_set_seconds_hi_rw(dut):
    """APB-09: SET_SECONDS_HI is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_SET_SECONDS_HI, 0xABCD)
    val = await apb_read(dut, OFF_SET_SECONDS_HI)
    assert val == 0xABCD


@cocotb.test()
async def test_apb_10_set_nanoseconds_rw(dut):
    """APB-10: SET_NANOSECONDS is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_SET_NANOSECONDS, 999_999_999)
    val = await apb_read(dut, OFF_SET_NANOSECONDS)
    assert val == 999_999_999


@cocotb.test()
async def test_apb_11_int_en_rw(dut):
    """APB-11: INT_EN register is read-write."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_INT_EN)
    assert val == 0

    await apb_write(dut, OFF_INT_EN, 0x3)
    val = await apb_read(dut, OFF_INT_EN)
    assert val == 0x3


@cocotb.test()
async def test_apb_12_cap_seconds_lo_ro(dut):
    """APB-12: CAP_SECONDS_LO reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.cap_seconds.value = 0x0000_CAFE_BABE
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_CAP_SECONDS_LO)
    assert val == 0xCAFE_BABE, f"Expected 0xCAFEBABE, got 0x{val:08X}"


@cocotb.test()
async def test_apb_13_cap_seconds_hi_ro(dut):
    """APB-13: CAP_SECONDS_HI reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.cap_seconds.value = 0x0000_DEAD_0000_0000
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_CAP_SECONDS_HI)
    assert val == 0xDEAD, f"Expected 0xDEAD, got 0x{val:04X}"


@cocotb.test()
async def test_apb_14_cap_nanoseconds_ro(dut):
    """APB-14: CAP_NANOSECONDS reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.cap_nanoseconds.value = 123_456_789
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_CAP_NANOSECONDS)
    assert val == 123_456_789


@cocotb.test()
async def test_apb_15_cap_ns_frac_ro(dut):
    """APB-15: CAP_NS_FRAC reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.cap_sub_nanoseconds.value = 0xAAAA_BBBB
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_CAP_NS_FRAC)
    assert val == 0xAAAA_BBBB


@cocotb.test()
async def test_apb_16_alarm_seconds_lo_rw(dut):
    """APB-16: ALARM_SECONDS_LO is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_ALARM_SECONDS_LO, 0x1111_2222)
    val = await apb_read(dut, OFF_ALARM_SECONDS_LO)
    assert val == 0x1111_2222


@cocotb.test()
async def test_apb_17_alarm_seconds_hi_rw(dut):
    """APB-17: ALARM_SECONDS_HI is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0xBEEF)
    val = await apb_read(dut, OFF_ALARM_SECONDS_HI)
    assert val == 0xBEEF


@cocotb.test()
async def test_apb_18_alarm_nanoseconds_rw(dut):
    """APB-18: ALARM_NANOSECONDS is read-write."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_ALARM_NANOSECONDS, 500_000_000)
    val = await apb_read(dut, OFF_ALARM_NANOSECONDS)
    assert val == 500_000_000


@cocotb.test()
async def test_apb_19_alarm_ctrl_rw(dut):
    """APB-19: ALARM_CTRL is read-write."""
    await setup(dut)
    await do_reset(dut)

    # Set alarm target to non-zero so it doesn't match immediately
    await apb_write(dut, OFF_ALARM_SECONDS_LO, 0xFFFF_FFFF)
    await apb_write(dut, OFF_ALARM_CTRL, 0x3)  # ARM + AUTO_DISARM
    val = await apb_read(dut, OFF_ALARM_CTRL)
    assert val == 0x3


@cocotb.test()
async def test_apb_20_alarm_hit_fires(dut):
    """APB-20: alarm_hit asserts when armed and time matches."""
    await setup(dut)
    await do_reset(dut)

    # Set alarm target
    await apb_write(dut, OFF_ALARM_SECONDS_LO, 100)
    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0)
    await apb_write(dut, OFF_ALARM_NANOSECONDS, 500)
    await apb_write(dut, OFF_ALARM_CTRL, 0x1)  # ARM

    # Drive matching time
    dut.seconds.value     = 100
    dut.nanoseconds.value = 500
    await ClockCycles(dut.clk, 2)

    assert int(dut.alarm_hit.value) == 1


@cocotb.test()
async def test_apb_21_alarm_auto_disarm(dut):
    """APB-21: Alarm auto-disarms after hit when AUTO_DISARM=1."""
    await setup(dut)
    await do_reset(dut)

    await apb_write(dut, OFF_ALARM_SECONDS_LO, 50)
    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0)
    await apb_write(dut, OFF_ALARM_NANOSECONDS, 0)
    await apb_write(dut, OFF_ALARM_CTRL, 0x3)  # ARM + AUTO_DISARM

    dut.seconds.value     = 50
    dut.nanoseconds.value = 0
    await ClockCycles(dut.clk, 3)

    # After auto-disarm, ARM bit should be cleared
    val = await apb_read(dut, OFF_ALARM_CTRL)
    assert (val & 1) == 0, "ARM should have auto-disarmed"


@cocotb.test()
async def test_apb_22_pps_irq_gated(dut):
    """APB-22: pps_irq only asserts when INT_EN[0]=1."""
    await setup(dut)
    await do_reset(dut)

    # PPS with IRQ disabled
    dut.pps.value = 1
    await ClockCycles(dut.clk, 2)
    assert int(dut.pps_irq.value) == 0, "PPS IRQ should be gated"

    # Enable PPS IRQ
    await apb_write(dut, OFF_INT_EN, 0x1)
    await ClockCycles(dut.clk, 1)
    assert int(dut.pps_irq.value) == 1, "PPS IRQ should now fire"


@cocotb.test()
async def test_apb_23_alarm_irq_gated(dut):
    """APB-23: alarm_irq only asserts when INT_EN[1]=1."""
    await setup(dut)
    await do_reset(dut)

    # Set up alarm match
    await apb_write(dut, OFF_ALARM_SECONDS_LO, 10)
    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0)
    await apb_write(dut, OFF_ALARM_NANOSECONDS, 0)
    await apb_write(dut, OFF_ALARM_CTRL, 0x1)  # ARM

    dut.seconds.value     = 10
    dut.nanoseconds.value = 0
    await ClockCycles(dut.clk, 2)

    assert int(dut.alarm_irq.value) == 0, "Alarm IRQ should be gated"

    await apb_write(dut, OFF_INT_EN, 0x2)
    await ClockCycles(dut.clk, 1)
    assert int(dut.alarm_irq.value) == 1, "Alarm IRQ should now fire"


@cocotb.test()
async def test_apb_24_pps_sticky_clear_on_read(dut):
    """APB-24: PPS sticky bit clears on STATUS read."""
    await setup(dut)
    await do_reset(dut)

    # Pulse PPS
    dut.pps.value = 1
    await ClockCycles(dut.clk, 2)
    dut.pps.value = 0
    await ClockCycles(dut.clk, 1)

    # First STATUS read should show PPS sticky
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 2) == 2, f"PPS sticky should be set, got STATUS=0x{val:08X}"

    # Second STATUS read should be cleared
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 2) == 0, "PPS sticky should clear on read"


@cocotb.test()
async def test_apb_25_reset_clears_all(dut):
    """APB-25: All registers return to default after reset."""
    await setup(dut)
    await do_reset(dut)

    # Write non-default values
    await apb_write(dut, OFF_NS_INCR, 10)
    await apb_write(dut, OFF_INT_EN, 0x3)
    await apb_write(dut, OFF_CTRL, 0x1)

    # Reset
    await do_reset(dut)

    assert await apb_read(dut, OFF_NS_INCR) == 4
    assert await apb_read(dut, OFF_INT_EN) == 0
    val = await apb_read(dut, OFF_CTRL)
    assert (val & 1) == 0


# ══════════════════════════════════════════════════════════════════════════════
# Region 2 Tests — Hardware Capture Registers
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_apb_26_hw_cap_seconds_lo_ro(dut):
    """APB-26: HW_CAP_SECONDS_LO reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.hw_cap_seconds.value = 0x0000_ABCD_1234
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_HW_CAP_SECONDS_LO)
    assert val == 0xABCD_1234, f"Expected 0xABCD1234, got 0x{val:08X}"


@cocotb.test()
async def test_apb_27_hw_cap_seconds_hi_ro(dut):
    """APB-27: HW_CAP_SECONDS_HI reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.hw_cap_seconds.value = 0x0000_BEEF_0000_0000
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_HW_CAP_SECONDS_HI)
    assert val == 0xBEEF, f"Expected 0xBEEF, got 0x{val:04X}"


@cocotb.test()
async def test_apb_28_hw_cap_nanoseconds_ro(dut):
    """APB-28: HW_CAP_NANOSECONDS reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.hw_cap_nanoseconds.value = 456_789_012
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)
    assert val == 456_789_012


@cocotb.test()
async def test_apb_29_hw_cap_ns_frac_ro(dut):
    """APB-29: HW_CAP_NS_FRAC reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.hw_cap_sub_nanoseconds.value = 0x1234_5678
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_HW_CAP_NS_FRAC)
    assert val == 0x1234_5678


@cocotb.test()
async def test_apb_30_hw_cap_regs_read_only(dut):
    """APB-30: HW capture registers are read-only (writes have no effect)."""
    await setup(dut)
    await do_reset(dut)

    dut.hw_cap_seconds.value = 42
    dut.hw_cap_nanoseconds.value = 100
    dut.hw_cap_sub_nanoseconds.value = 200
    await ClockCycles(dut.clk, 1)

    # Attempt to write to each HW capture register
    await apb_write(dut, OFF_HW_CAP_SECONDS_LO, 0xFFFF_FFFF)
    await apb_write(dut, OFF_HW_CAP_SECONDS_HI, 0xFFFF)
    await apb_write(dut, OFF_HW_CAP_NANOSECONDS, 999_999_999)
    await apb_write(dut, OFF_HW_CAP_NS_FRAC, 0xFFFF_FFFF)

    # Values should still reflect sideband inputs, not written data
    val = await apb_read(dut, OFF_HW_CAP_SECONDS_LO)
    assert val == 42, f"HW_CAP_SECONDS_LO should be read-only, got 0x{val:08X}"

    val = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)
    assert val == 100

    val = await apb_read(dut, OFF_HW_CAP_NS_FRAC)
    assert val == 200


# ── Region 3: Ethernet PTP RX Capture Tests ────────────────────────────────


@cocotb.test()
async def test_apb_31_eth_rx_cap_seconds_lo(dut):
    """APB-31: ETH_RX_CAP_SECONDS_LO reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_rx_cap_seconds.value = 0x0000_DEAD_BEEF
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_RX_CAP_SECONDS_LO)
    assert val == 0xDEAD_BEEF


@cocotb.test()
async def test_apb_32_eth_rx_cap_seconds_hi(dut):
    """APB-32: ETH_RX_CAP_SECONDS_HI reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_rx_cap_seconds.value = 0xABCD_0000_0000
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_RX_CAP_SECONDS_HI)
    assert val == 0xABCD


@cocotb.test()
async def test_apb_33_eth_rx_cap_nanoseconds(dut):
    """APB-33: ETH_RX_CAP_NANOSECONDS reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_rx_cap_nanoseconds.value = 123_456_789
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_RX_CAP_NANOSECONDS)
    assert val == 123_456_789


@cocotb.test()
async def test_apb_34_eth_rx_cap_ns_frac(dut):
    """APB-34: ETH_RX_CAP_NS_FRAC reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_rx_cap_sub_nanoseconds.value = 0xCAFE_BABE
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_RX_CAP_NS_FRAC)
    assert val == 0xCAFE_BABE


@cocotb.test()
async def test_apb_35_eth_rx_cap_read_only(dut):
    """APB-35: ETH RX capture registers are read-only."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_rx_cap_seconds.value = 99
    dut.eth_rx_cap_nanoseconds.value = 500
    dut.eth_rx_cap_sub_nanoseconds.value = 700
    await ClockCycles(dut.clk, 1)

    await apb_write(dut, OFF_ETH_RX_CAP_SECONDS_LO, 0xFFFF_FFFF)
    await apb_write(dut, OFF_ETH_RX_CAP_NANOSECONDS, 999_999_999)
    await apb_write(dut, OFF_ETH_RX_CAP_NS_FRAC, 0xFFFF_FFFF)

    val = await apb_read(dut, OFF_ETH_RX_CAP_SECONDS_LO)
    assert val == 99, f"ETH_RX_CAP_SECONDS_LO should be read-only, got {val}"

    val = await apb_read(dut, OFF_ETH_RX_CAP_NANOSECONDS)
    assert val == 500

    val = await apb_read(dut, OFF_ETH_RX_CAP_NS_FRAC)
    assert val == 700


# ── Region 4: Ethernet PTP TX Capture Tests ────────────────────────────────


@cocotb.test()
async def test_apb_36_eth_tx_cap_seconds_lo(dut):
    """APB-36: ETH_TX_CAP_SECONDS_LO reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_tx_cap_seconds.value = 0x0000_1234_5678
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_TX_CAP_SECONDS_LO)
    assert val == 0x1234_5678


@cocotb.test()
async def test_apb_37_eth_tx_cap_seconds_hi(dut):
    """APB-37: ETH_TX_CAP_SECONDS_HI reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_tx_cap_seconds.value = 0xFEDC_0000_0000
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_TX_CAP_SECONDS_HI)
    assert val == 0xFEDC


@cocotb.test()
async def test_apb_38_eth_tx_cap_nanoseconds(dut):
    """APB-38: ETH_TX_CAP_NANOSECONDS reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_tx_cap_nanoseconds.value = 987_654_321
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_TX_CAP_NANOSECONDS)
    assert val == 987_654_321


@cocotb.test()
async def test_apb_39_eth_tx_cap_ns_frac(dut):
    """APB-39: ETH_TX_CAP_NS_FRAC reflects sideband input."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_tx_cap_sub_nanoseconds.value = 0xBAAD_F00D
    await ClockCycles(dut.clk, 1)

    val = await apb_read(dut, OFF_ETH_TX_CAP_NS_FRAC)
    assert val == 0xBAAD_F00D


@cocotb.test()
async def test_apb_40_eth_tx_cap_read_only(dut):
    """APB-40: ETH TX capture registers are read-only."""
    await setup(dut)
    await do_reset(dut)

    dut.eth_tx_cap_seconds.value = 55
    dut.eth_tx_cap_nanoseconds.value = 300
    dut.eth_tx_cap_sub_nanoseconds.value = 400
    await ClockCycles(dut.clk, 1)

    await apb_write(dut, OFF_ETH_TX_CAP_SECONDS_LO, 0xFFFF_FFFF)
    await apb_write(dut, OFF_ETH_TX_CAP_NANOSECONDS, 999_999_999)
    await apb_write(dut, OFF_ETH_TX_CAP_NS_FRAC, 0xFFFF_FFFF)

    val = await apb_read(dut, OFF_ETH_TX_CAP_SECONDS_LO)
    assert val == 55, f"ETH_TX_CAP_SECONDS_LO should be read-only, got {val}"

    val = await apb_read(dut, OFF_ETH_TX_CAP_NANOSECONDS)
    assert val == 300

    val = await apb_read(dut, OFF_ETH_TX_CAP_NS_FRAC)
    assert val == 400


# ══════════════════════════════════════════════════════════════════════════════
# Region 5 Tests — Servo Configuration
# ══════════════════════════════════════════════════════════════════════════════


@cocotb.test()
async def test_apb_41_servo_ctrl_rw(dut):
    """APB-41: SERVO_CTRL at 0x0A0 is read-write, defaults to 0."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_SERVO_CTRL)
    assert val == 0, f"SERVO_CTRL should default to 0, got 0x{val:08X}"

    await apb_write(dut, OFF_SERVO_CTRL, 0x3)  # SRC_SEL=1, HA1588_SERVO_EN=1
    val = await apb_read(dut, OFF_SERVO_CTRL)
    assert val == 0x3, f"Expected 0x3, got 0x{val:08X}"
    assert int(dut.servo_src_sel.value) == 1
    assert int(dut.ha1588_servo_en.value) == 1


@cocotb.test()
async def test_apb_42_sync_interval_rw(dut):
    """APB-42: SYNC_INTERVAL at 0x0A4 is read-write, defaults to 999,999,999."""
    await setup(dut)
    await do_reset(dut)

    val = await apb_read(dut, OFF_SYNC_INTERVAL)
    assert val == 999_999_999, f"Expected default 999999999, got {val}"

    await apb_write(dut, OFF_SYNC_INTERVAL, 125_000_000)
    val = await apb_read(dut, OFF_SYNC_INTERVAL)
    assert val == 125_000_000, f"Expected 125000000, got {val}"
    assert int(dut.sync_interval.value) == 125_000_000


@cocotb.test()
async def test_apb_43_servo_status_ro(dut):
    """APB-43: SERVO_STATUS at 0x0A8 reflects sideband inputs."""
    await setup(dut)
    await do_reset(dut)

    # Default: both 0
    val = await apb_read(dut, OFF_SERVO_STATUS)
    assert val == 0

    # Drive locked
    dut.servo_locked.value = 1
    await ClockCycles(dut.clk, 1)
    val = await apb_read(dut, OFF_SERVO_STATUS)
    assert (val & 1) == 1, "LOCKED bit should be set"

    # Drive phase_step_active
    dut.servo_phase_step_active.value = 1
    await ClockCycles(dut.clk, 1)
    val = await apb_read(dut, OFF_SERVO_STATUS)
    assert (val & 2) == 2, "PHASE_STEP_ACTIVE bit should be set"


@cocotb.test()
async def test_apb_44_servo_status_read_only(dut):
    """APB-44: SERVO_STATUS writes have no effect."""
    await setup(dut)
    await do_reset(dut)

    dut.servo_locked.value = 0
    dut.servo_phase_step_active.value = 0
    await ClockCycles(dut.clk, 1)

    # Attempt to write
    await apb_write(dut, OFF_SERVO_STATUS, 0x3)

    # Should still reflect sideband inputs (both 0)
    val = await apb_read(dut, OFF_SERVO_STATUS)
    assert val == 0, f"SERVO_STATUS should be read-only, got 0x{val:08X}"
