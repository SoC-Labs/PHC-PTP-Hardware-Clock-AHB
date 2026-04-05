"""Cocotb testbench for PHC_AHB (AHB wrapper with AHB-to-APB bridge).

Tests register access through the cmsdk_ahb_to_apb bridge using
cocotbext-ahb AHBLiteMaster.
"""

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

from cocotbext.ahb import AHBBus, AHBLiteMaster

CLK_PERIOD_NS = 4

# Register offsets
OFF_CTRL            = 0x000
OFF_STATUS          = 0x004
OFF_NS_INCR         = 0x008
OFF_NS_INCR_FRAC    = 0x00C
OFF_SET_SECONDS_LO  = 0x010
OFF_SET_SECONDS_HI  = 0x014
OFF_SET_NANOSECONDS = 0x018
OFF_INT_EN          = 0x01C
OFF_CAP_SECONDS_LO  = 0x020
OFF_CAP_SECONDS_HI  = 0x024
OFF_CAP_NANOSECONDS = 0x028
OFF_CAP_NS_FRAC     = 0x02C
OFF_ALARM_SECONDS_LO = 0x030
OFF_ALARM_SECONDS_HI = 0x034
OFF_ALARM_NANOSECONDS = 0x038
OFF_ALARM_CTRL       = 0x03C
OFF_HW_CAP_SECONDS_LO  = 0x040
OFF_HW_CAP_SECONDS_HI  = 0x044
OFF_HW_CAP_NANOSECONDS = 0x048
OFF_HW_CAP_NS_FRAC     = 0x04C

NS_PER_SECOND = 999_999_999


class PhcAhbTB:
    """Reusable testbench for PHC_AHB."""

    def __init__(self, dut):
        self.dut = dut
        self.log = dut._log

        cocotb.start_soon(
            Clock(dut.hclk, CLK_PERIOD_NS, units="ns").start()
        )

        ahbs_bus = AHBBus.from_prefix(dut, "ahbs")
        self.ahb = AHBLiteMaster(
            ahbs_bus, dut.hclk, dut.hresetn, timeout=200
        )

    async def reset(self):
        self.dut.hw_capture_0.value = 0
        self.dut.hw_set_time_0.value = 0
        self.dut.hw_set_seconds_0.value = 0
        self.dut.hw_set_nanoseconds_0.value = 0
        self.dut.hw_adj_valid_0.value = 0
        self.dut.hw_adj_ns_incr_frac_0.value = 0
        self.dut.hw_capture_1.value = 0
        self.dut.hw_set_time_1.value = 0
        self.dut.hw_set_seconds_1.value = 0
        self.dut.hw_set_nanoseconds_1.value = 0
        self.dut.hw_adj_valid_1.value = 0
        self.dut.hw_adj_ns_incr_frac_1.value = 0
        self.dut.servo_locked.value = 0
        self.dut.servo_phase_step_active.value = 0
        self.dut.eth_rx_capture.value = 0
        self.dut.eth_tx_capture.value = 0
        self.dut.hresetn.value = 0
        await ClockCycles(self.dut.hclk, 5)
        self.dut.hresetn.value = 1
        await ClockCycles(self.dut.hclk, 5)

    async def read(self, offset):
        resp = await self.ahb.read(offset)
        return int(resp[0].get("data", "0x0"), 16)

    async def write(self, offset, data):
        await self.ahb.write(offset, data)


# ══════════════════════════════════════════════════════════════════════════════
# Tests
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_ahb_01_read_ns_incr_default(dut):
    """AHB-01: Read NS_INCR default value via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    val = await tb.read(OFF_NS_INCR)
    assert val == 4, f"Expected NS_INCR=4, got {val}"


@cocotb.test()
async def test_ahb_02_write_read_ns_incr(dut):
    """AHB-02: Write then read NS_INCR via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    await tb.write(OFF_NS_INCR, 5)
    val = await tb.read(OFF_NS_INCR)
    assert val == 5, f"Expected 5, got {val}"


@cocotb.test()
async def test_ahb_03_enable_clock(dut):
    """AHB-03: Enable clock via AHB CTRL write."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    await tb.write(OFF_CTRL, 0x1)  # EN=1
    await ClockCycles(dut.hclk, 20)

    # Capture and read back — time should have advanced
    await tb.write(OFF_CTRL, 0x5)  # EN + CAPTURE
    ns = await tb.read(OFF_CAP_NANOSECONDS)
    assert ns > 0, f"Nanoseconds should have advanced, got {ns}"


@cocotb.test()
async def test_ahb_04_set_capture_read_time(dut):
    """AHB-04: Full set-capture-read flow via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Set time
    await tb.write(OFF_SET_SECONDS_LO, 42)
    await tb.write(OFF_SET_SECONDS_HI, 0)
    await tb.write(OFF_SET_NANOSECONDS, 100_000_000)
    await tb.write(OFF_CTRL, 0x3)  # EN + SET_TIME

    await ClockCycles(dut.hclk, 10)

    # Capture
    await tb.write(OFF_CTRL, 0x5)  # EN + CAPTURE

    sec_lo = await tb.read(OFF_CAP_SECONDS_LO)
    ns     = await tb.read(OFF_CAP_NANOSECONDS)

    assert sec_lo == 42, f"Expected sec=42, got {sec_lo}"
    assert 100_000_000 <= ns <= 100_001_000, f"Expected ns ~100000000, got {ns}"


@cocotb.test()
async def test_ahb_05_alarm_flow(dut):
    """AHB-05: Configure and trigger alarm via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Enable alarm IRQ
    await tb.write(OFF_INT_EN, 0x2)

    # Set alarm target
    await tb.write(OFF_ALARM_SECONDS_LO, 0)
    await tb.write(OFF_ALARM_SECONDS_HI, 0)
    await tb.write(OFF_ALARM_NANOSECONDS, 200)
    await tb.write(OFF_ALARM_CTRL, 0x1)  # ARM

    # Enable clock
    await tb.write(OFF_CTRL, 0x1)
    await ClockCycles(dut.hclk, 80)

    assert int(dut.alarm_irq.value) == 1, "Alarm IRQ should fire"


@cocotb.test()
async def test_ahb_06_pps_irq(dut):
    """AHB-06: PPS IRQ via AHB register access."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Enable PPS IRQ
    await tb.write(OFF_INT_EN, 0x1)

    # Set time near rollover
    await tb.write(OFF_SET_SECONDS_LO, 0)
    await tb.write(OFF_SET_SECONDS_HI, 0)
    await tb.write(OFF_SET_NANOSECONDS, NS_PER_SECOND - 20)
    await tb.write(OFF_CTRL, 0x3)  # EN + SET_TIME

    await ClockCycles(dut.hclk, 20)

    assert int(dut.pps_irq.value) == 1, "PPS IRQ should fire"


@cocotb.test()
async def test_ahb_07_hw_capture_flow(dut):
    """AHB-07: HW capture latches time readable via AHB Region 2."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Set and enable clock
    await tb.write(OFF_SET_SECONDS_LO, 77)
    await tb.write(OFF_SET_SECONDS_HI, 0)
    await tb.write(OFF_SET_NANOSECONDS, 300_000_000)
    await tb.write(OFF_CTRL, 0x3)  # EN + SET_TIME

    await ClockCycles(dut.hclk, 10)

    # Pulse hw_capture
    dut.hw_capture_0.value = 1
    await RisingEdge(dut.hclk)
    dut.hw_capture_0.value = 0
    await ClockCycles(dut.hclk, 3)

    sec_lo = await tb.read(OFF_HW_CAP_SECONDS_LO)
    ns     = await tb.read(OFF_HW_CAP_NANOSECONDS)

    assert sec_lo == 77, f"Expected HW cap sec=77, got {sec_lo}"
    assert 300_000_000 <= ns <= 300_001_000, f"Expected HW cap ns ~300000000, got {ns}"


@cocotb.test()
async def test_ahb_08_hw_capture_independent(dut):
    """AHB-08: HW and SW captures are independent via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Set time and enable
    await tb.write(OFF_SET_SECONDS_LO, 5)
    await tb.write(OFF_SET_SECONDS_HI, 0)
    await tb.write(OFF_SET_NANOSECONDS, 100_000_000)
    await tb.write(OFF_CTRL, 0x3)  # EN + SET_TIME

    await ClockCycles(dut.hclk, 5)

    # SW capture
    await tb.write(OFF_CTRL, 0x5)  # EN + CAPTURE
    sw_ns = await tb.read(OFF_CAP_NANOSECONDS)

    # Advance
    await ClockCycles(dut.hclk, 30)

    # HW capture
    dut.hw_capture_0.value = 1
    await RisingEdge(dut.hclk)
    dut.hw_capture_0.value = 0
    await ClockCycles(dut.hclk, 3)

    hw_ns = await tb.read(OFF_HW_CAP_NANOSECONDS)

    assert hw_ns > sw_ns, f"HW cap ns ({hw_ns}) should be later than SW cap ns ({sw_ns})"

    # SW capture should be unchanged
    sw_ns_check = await tb.read(OFF_CAP_NANOSECONDS)
    assert sw_ns_check == sw_ns, f"SW cap should be unchanged: {sw_ns} vs {sw_ns_check}"


@cocotb.test()
async def test_ahb_09_hw_capture_sub_ns(dut):
    """AHB-09: HW capture sub-nanosecond fractional register via AHB."""
    tb = PhcAhbTB(dut)
    await tb.reset()

    # Use fractional increment
    await tb.write(OFF_NS_INCR, 0)
    await tb.write(OFF_NS_INCR_FRAC, 0x4000_0000)
    await tb.write(OFF_CTRL, 0x1)  # EN

    await ClockCycles(dut.hclk, 10)

    # HW capture
    dut.hw_capture_0.value = 1
    await RisingEdge(dut.hclk)
    dut.hw_capture_0.value = 0
    await ClockCycles(dut.hclk, 3)

    frac = await tb.read(OFF_HW_CAP_NS_FRAC)
    assert frac != 0, f"HW cap sub-ns frac should be non-zero, got {frac}"
