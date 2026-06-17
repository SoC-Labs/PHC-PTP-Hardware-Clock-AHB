"""Cocotb testbench for phc (APB top-level) integration.

Tests the full PHC module through the APB interface — clock core
and register block working together.
"""

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

CLK_PERIOD_NS = 4  # 250 MHz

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


# ── Helpers ──────────────────────────────────────────────────────────────────

async def setup(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_PERIOD_NS, units="ns").start())
    dut.psel.value    = 0
    dut.penable.value = 0
    dut.pwrite.value  = 0
    dut.paddr.value   = 0
    dut.pwdata.value  = 0
    # Servo source 0
    dut.hw_capture_0_i.value = 0
    dut.hw_set_time_0_i.value = 0
    dut.hw_set_seconds_0_i.value = 0
    dut.hw_set_nanoseconds_0_i.value = 0
    dut.hw_adj_valid_0_i.value = 0
    dut.hw_adj_ns_incr_frac_0_i.value = 0
    # Servo source 1
    dut.hw_capture_1_i.value = 0
    dut.hw_set_time_1_i.value = 0
    dut.hw_set_seconds_1_i.value = 0
    dut.hw_set_nanoseconds_1_i.value = 0
    dut.hw_adj_valid_1_i.value = 0
    dut.hw_adj_ns_incr_frac_1_i.value = 0
    # Servo status
    dut.servo_locked_i.value = 0
    dut.servo_phase_step_active_i.value = 0
    # Ethernet PTP
    dut.eth_rx_capture.value = 0
    dut.eth_tx_capture.value = 0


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


async def enable_clock(dut):
    """Enable the PTP clock via CTRL register."""
    await apb_write(dut, OFF_CTRL, 0x1)


async def set_time(dut, sec, ns):
    """Set time via registers then issue SET_TIME pulse."""
    await apb_write(dut, OFF_SET_SECONDS_LO, sec & 0xFFFF_FFFF)
    await apb_write(dut, OFF_SET_SECONDS_HI, (sec >> 32) & 0xFFFF)
    await apb_write(dut, OFF_SET_NANOSECONDS, ns)
    await apb_write(dut, OFF_CTRL, 0x3)  # EN + SET_TIME


async def capture_time(dut):
    """Issue CAPTURE pulse and read back captured time."""
    await apb_write(dut, OFF_CTRL, 0x5)  # EN + CAPTURE
    sec_lo = await apb_read(dut, OFF_CAP_SECONDS_LO)
    sec_hi = await apb_read(dut, OFF_CAP_SECONDS_HI)
    ns     = await apb_read(dut, OFF_CAP_NANOSECONDS)
    return ((sec_hi << 32) | sec_lo, ns)


# ══════════════════════════════════════════════════════════════════════════════
# Integration Tests
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_top_01_enable_starts_clock(dut):
    """TOP-01: Writing EN=1 starts the timestamp counter."""
    await setup(dut)
    await do_reset(dut)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 10)

    sec, ns = await capture_time(dut)
    assert ns > 0, "Nanoseconds should have advanced"


@cocotb.test()
async def test_top_02_time_advances(dut):
    """TOP-02: Nanoseconds advance after enabling."""
    await setup(dut)
    await do_reset(dut)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 20)

    _, ns1 = await capture_time(dut)
    await ClockCycles(dut.clk, 20)
    _, ns2 = await capture_time(dut)

    assert ns2 > ns1, f"Time should advance: ns1={ns1}, ns2={ns2}"


@cocotb.test()
async def test_top_03_set_and_read_time(dut):
    """TOP-03: Set time via registers, capture, and read back."""
    await setup(dut)
    await do_reset(dut)

    await set_time(dut, 1000, 500_000_000)
    await ClockCycles(dut.clk, 5)

    sec, ns = await capture_time(dut)
    assert sec == 1000, f"Expected sec=1000, got {sec}"
    # ns should be close to 500_000_000 + a few increments
    assert 500_000_000 <= ns <= 500_001_000, f"Expected ns ~500000000, got {ns}"


@cocotb.test()
async def test_top_04_pps_fires_on_rollover(dut):
    """TOP-04: PPS output asserts on second boundary."""
    await setup(dut)
    await do_reset(dut)

    # Set time close to rollover
    await set_time(dut, 0, NS_PER_SECOND - 20)
    await ClockCycles(dut.clk, 5)

    # Watch for PPS
    pps_seen = False
    for _ in range(20):
        await RisingEdge(dut.clk)
        if int(dut.pps_out.value) == 1:
            pps_seen = True
            break

    assert pps_seen, "PPS should fire on second rollover"


@cocotb.test()
async def test_top_05_pps_irq_integration(dut):
    """TOP-05: PPS IRQ fires when enabled and second rolls over."""
    await setup(dut)
    await do_reset(dut)

    # Enable PPS IRQ
    await apb_write(dut, OFF_INT_EN, 0x1)

    # Set time near rollover
    await set_time(dut, 0, NS_PER_SECOND - 20)
    await ClockCycles(dut.clk, 15)

    assert int(dut.pps_irq.value) == 1, "PPS IRQ should fire"

    # Read STATUS to clear sticky
    await apb_read(dut, OFF_STATUS)
    await ClockCycles(dut.clk, 2)
    assert int(dut.pps_irq.value) == 0, "PPS IRQ should clear after STATUS read"


@cocotb.test()
async def test_top_06_alarm_integration(dut):
    """TOP-06: Alarm fires when clock reaches programmed time."""
    await setup(dut)
    await do_reset(dut)

    # Set alarm for second=0, ns=200
    await apb_write(dut, OFF_ALARM_SECONDS_LO, 0)
    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0)
    await apb_write(dut, OFF_ALARM_NANOSECONDS, 200)
    await apb_write(dut, OFF_ALARM_CTRL, 0x1)  # ARM

    await enable_clock(dut)

    # Wait for clock to reach ns=200 (200/4 = 50 cycles)
    await ClockCycles(dut.clk, 80)

    assert int(dut.alarm_irq.value) == 0, "Alarm IRQ should be gated (INT_EN=0)"

    # Check alarm_hit via STATUS
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 4) == 4, "STATUS[2] (alarm_hit) should be set"


@cocotb.test()
async def test_top_07_alarm_irq_integration(dut):
    """TOP-07: Alarm IRQ fires when enabled and alarm matches."""
    await setup(dut)
    await do_reset(dut)

    # Enable alarm IRQ
    await apb_write(dut, OFF_INT_EN, 0x2)

    # Set alarm
    await apb_write(dut, OFF_ALARM_SECONDS_LO, 0)
    await apb_write(dut, OFF_ALARM_SECONDS_HI, 0)
    await apb_write(dut, OFF_ALARM_NANOSECONDS, 100)
    await apb_write(dut, OFF_ALARM_CTRL, 0x1)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 60)

    assert int(dut.alarm_irq.value) == 1, "Alarm IRQ should fire"


@cocotb.test()
async def test_top_08_increment_adjustment(dut):
    """TOP-08: Changing NS_INCR affects counter rate."""
    await setup(dut)
    await do_reset(dut)

    # Start with default increment (4 ns)
    await enable_clock(dut)
    await ClockCycles(dut.clk, 50)
    _, ns1 = await capture_time(dut)

    # Change to 8 ns per cycle
    await apb_write(dut, OFF_NS_INCR, 8)
    start_ns = ns1
    await ClockCycles(dut.clk, 50)
    _, ns2 = await capture_time(dut)

    delta = ns2 - start_ns
    # 50 cycles at 8 ns = 400 ns expected
    assert delta >= 300, f"Expected faster rate, delta={delta}"


@cocotb.test()
async def test_top_09_fractional_integration(dut):
    """TOP-09: Fractional increment produces sub-ns carry over time."""
    await setup(dut)
    await do_reset(dut)

    # Set ns_incr=0, ns_incr_frac=0x80000000 (1 ns carry every 2 cycles)
    await apb_write(dut, OFF_NS_INCR, 0)
    await apb_write(dut, OFF_NS_INCR_FRAC, 0x8000_0000)
    await enable_clock(dut)

    await ClockCycles(dut.clk, 20)
    _, ns = await capture_time(dut)

    # ~10 carries expected
    assert ns >= 8, f"Expected ns >= 8 from fractional carry, got {ns}"


@cocotb.test()
async def test_top_10_capture_while_running(dut):
    """TOP-10: Capture produces consistent snapshot of running clock."""
    await setup(dut)
    await do_reset(dut)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 30)

    sec1, ns1 = await capture_time(dut)
    await ClockCycles(dut.clk, 50)
    sec2, ns2 = await capture_time(dut)

    # Second capture should be later
    if sec2 == sec1:
        assert ns2 > ns1, "Nanoseconds should advance between captures"
    else:
        assert sec2 > sec1


@cocotb.test()
async def test_top_11_disable_stops_clock(dut):
    """TOP-11: Writing EN=0 stops counter advancement."""
    await setup(dut)
    await do_reset(dut)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 20)

    # Disable
    await apb_write(dut, OFF_CTRL, 0x0)
    await ClockCycles(dut.clk, 5)

    # Capture with EN=0 (only CAPTURE bit set)
    await apb_write(dut, OFF_CTRL, 0x4)  # CAPTURE only, EN stays 0
    ns1 = await apb_read(dut, OFF_CAP_NANOSECONDS)
    await ClockCycles(dut.clk, 20)
    await apb_write(dut, OFF_CTRL, 0x4)  # CAPTURE again
    ns2 = await apb_read(dut, OFF_CAP_NANOSECONDS)

    assert ns2 == ns1, f"Clock should be stopped: ns1={ns1}, ns2={ns2}"


@cocotb.test()
async def test_top_12_reset_during_operation(dut):
    """TOP-12: Reset returns all state to defaults while clock was running."""
    await setup(dut)
    await do_reset(dut)

    await enable_clock(dut)
    await ClockCycles(dut.clk, 20)

    await do_reset(dut)

    assert await apb_read(dut, OFF_NS_INCR) == 4
    val = await apb_read(dut, OFF_CTRL)
    assert (val & 1) == 0, "EN should be 0 after reset"


@cocotb.test()
async def test_top_13_hw_capture_integration(dut):
    """TOP-13: HW capture latches running time into Region 2 registers."""
    await setup(dut)
    await do_reset(dut)

    # Set and enable clock
    await set_time(dut, 500, 100_000_000)
    await ClockCycles(dut.clk, 10)

    # Pulse hw_capture
    dut.hw_capture_0_i.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture_0_i.value = 0
    await ClockCycles(dut.clk, 2)

    # Read back HW capture registers
    sec_lo = await apb_read(dut, OFF_HW_CAP_SECONDS_LO)
    sec_hi = await apb_read(dut, OFF_HW_CAP_SECONDS_HI)
    ns     = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)

    sec = (sec_hi << 32) | sec_lo
    assert sec == 500, f"Expected HW cap sec=500, got {sec}"
    assert 100_000_000 <= ns <= 100_001_000, f"Expected HW cap ns ~100000000, got {ns}"


@cocotb.test()
async def test_top_14_hw_capture_independent_of_sw_capture(dut):
    """TOP-14: HW and SW captures are independent through APB registers."""
    await setup(dut)
    await do_reset(dut)

    await set_time(dut, 10, 200_000_000)
    await ClockCycles(dut.clk, 5)

    # SW capture
    sw_sec, sw_ns = await capture_time(dut)

    # Advance clock
    await ClockCycles(dut.clk, 30)

    # HW capture
    dut.hw_capture_0_i.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture_0_i.value = 0
    await ClockCycles(dut.clk, 2)

    hw_ns = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)

    # HW capture should be later than SW capture
    assert hw_ns > sw_ns, f"HW cap ns ({hw_ns}) should be later than SW cap ns ({sw_ns})"

    # SW capture values should be unchanged
    sec_lo = await apb_read(dut, OFF_CAP_SECONDS_LO)
    ns     = await apb_read(dut, OFF_CAP_NANOSECONDS)
    assert ns == sw_ns, f"SW cap ns should be unchanged: expected {sw_ns}, got {ns}"


@cocotb.test()
async def test_top_15_hw_capture_sub_ns_frac(dut):
    """TOP-15: HW capture includes sub-nanosecond fractional value."""
    await setup(dut)
    await do_reset(dut)

    # Use fractional increment to build up sub_ns
    await apb_write(dut, OFF_NS_INCR, 0)
    await apb_write(dut, OFF_NS_INCR_FRAC, 0x4000_0000)
    await enable_clock(dut)
    await ClockCycles(dut.clk, 10)

    # HW capture
    dut.hw_capture_0_i.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture_0_i.value = 0
    await ClockCycles(dut.clk, 2)

    frac = await apb_read(dut, OFF_HW_CAP_NS_FRAC)
    assert frac != 0, f"HW cap sub-ns frac should be non-zero, got {frac}"


@cocotb.test()
async def test_top_17_status_running_tracks_core(dut):
    """TOP-17 (bug R5): STATUS[0] reflects the clock core's true run-state,
    not the latched CTRL.enable request.

    End-to-end through core+regs: before EN the counter is not advancing so
    STATUS[0]=0; after EN the counter advances and STATUS[0]=1. (The old bug
    sourced STATUS[0] from ctrl_enable_r, so a gated core would falsely report
    running and an enable request would self-fulfill.)
    """
    await setup(dut)
    await do_reset(dut)

    # Out of reset: EN=0, counter not advancing → STATUS[0] must be 0.
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 0, "STATUS[0] (running) should be 0 before enable"

    # Enable and let the counter advance → STATUS[0] must be 1.
    await enable_clock(dut)
    await ClockCycles(dut.clk, 10)
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 1, "STATUS[0] (running) should be 1 once the core advances"

    # Sanity: the counter really is advancing (running is not a stuck constant).
    _, ns1 = await capture_time(dut)
    await ClockCycles(dut.clk, 20)
    _, ns2 = await capture_time(dut)
    assert ns2 > ns1, "core should be advancing while STATUS.running=1"

    # Disable: counter stops advancing → STATUS[0] returns to 0 (R5: it tracks
    # the real run-state, it no longer mirrors a still-latched enable request).
    await apb_write(dut, OFF_CTRL, 0x0)
    await ClockCycles(dut.clk, 4)
    val = await apb_read(dut, OFF_STATUS)
    assert (val & 1) == 0, "STATUS[0] (running) should be 0 after disable"


@cocotb.test()
async def test_top_16_hw_capture_holds_until_next_pulse(dut):
    """TOP-16: HW capture registers hold until next hw_capture pulse."""
    await setup(dut)
    await do_reset(dut)

    await set_time(dut, 1, 0)
    await ClockCycles(dut.clk, 5)

    # First HW capture
    dut.hw_capture_0_i.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture_0_i.value = 0
    await ClockCycles(dut.clk, 2)

    ns1 = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)

    # Run clock for a while without pulsing hw_capture
    await ClockCycles(dut.clk, 50)

    ns2 = await apb_read(dut, OFF_HW_CAP_NANOSECONDS)
    assert ns2 == ns1, f"HW cap should hold: expected {ns1}, got {ns2}"
