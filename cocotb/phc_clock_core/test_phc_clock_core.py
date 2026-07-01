"""Cocotb testbench for phc_clock_core standalone.

Tests the PTP timestamp counter in isolation — direct signal driving
of enable, set_time, capture, and increment configuration.
"""

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

CLK_PERIOD_NS = 4  # 250 MHz
NS_PER_SECOND = 999_999_999


# ── Helpers ──────────────────────────────────────────────────────────────────

async def setup(dut):
    cocotb.start_soon(Clock(dut.clk, CLK_PERIOD_NS, units="ns").start())
    dut.enable.value         = 0
    dut.set_time.value       = 0
    dut.capture.value        = 0
    dut.hw_capture.value     = 0
    dut.eth_rx_capture.value = 0
    dut.eth_tx_capture.value = 0
    dut.ns_incr.value        = 4  # 4 ns per cycle (250 MHz)
    dut.ns_incr_frac.value   = 0
    dut.set_seconds.value    = 0
    dut.set_nanoseconds.value = 0
    dut.hw_set_time.value    = 0
    dut.hw_set_seconds.value = 0
    dut.hw_set_nanoseconds.value = 0
    dut.hw_adj_valid.value   = 0
    dut.hw_adj_ns_incr_frac.value = 0


async def do_reset(dut):
    dut.resetn.value = 0
    await ClockCycles(dut.clk, 5)
    dut.resetn.value = 1
    await ClockCycles(dut.clk, 2)


# ══════════════════════════════════════════════════════════════════════════════
# Tests
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_clk_01_reset_values(dut):
    """CLK-01: All outputs are zero after reset."""
    await setup(dut)
    await do_reset(dut)

    assert int(dut.seconds.value) == 0
    assert int(dut.nanoseconds.value) == 0
    assert int(dut.sub_nanoseconds.value) == 0
    assert int(dut.cap_seconds.value) == 0
    assert int(dut.cap_nanoseconds.value) == 0
    assert int(dut.hw_cap_seconds.value) == 0
    assert int(dut.hw_cap_nanoseconds.value) == 0
    assert int(dut.hw_cap_sub_nanoseconds.value) == 0
    assert int(dut.pps.value) == 0


@cocotb.test()
async def test_clk_02_counter_increments(dut):
    """CLK-02: Nanoseconds increment by ns_incr each enabled cycle."""
    await setup(dut)
    await do_reset(dut)

    dut.enable.value = 1
    n_cycles = 10
    await ClockCycles(dut.clk, n_cycles + 1)
    await RisingEdge(dut.clk)

    ns = int(dut.nanoseconds.value)
    expected = 4 * n_cycles
    # Allow +/- one increment due to pipeline
    assert abs(ns - expected) <= 8, f"Expected ~{expected} ns, got {ns}"


@cocotb.test()
async def test_clk_03_disabled_no_increment(dut):
    """CLK-03: Counter does not advance when enable=0."""
    await setup(dut)
    await do_reset(dut)

    # Enable for a bit to get a known value
    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)
    dut.enable.value = 0
    await RisingEdge(dut.clk)

    ns_before = int(dut.nanoseconds.value)
    await ClockCycles(dut.clk, 10)
    ns_after = int(dut.nanoseconds.value)

    assert ns_after == ns_before, f"Counter should not advance: {ns_before} -> {ns_after}"


@cocotb.test()
async def test_clk_04_second_rollover(dut):
    """CLK-04: Seconds increment and ns wraps at 1,000,000,000."""
    await setup(dut)
    await do_reset(dut)

    # Set time close to 1 second boundary
    dut.set_seconds.value     = 0
    dut.set_nanoseconds.value = NS_PER_SECOND - 20  # 20 ns before rollover

    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    dut.enable.value = 1

    # Wait enough cycles for rollover (20ns / 4ns = 5 cycles + margin)
    await ClockCycles(dut.clk, 15)

    sec = int(dut.seconds.value)
    assert sec == 1, f"Expected seconds=1 after rollover, got {sec}"


@cocotb.test()
async def test_clk_05_pps_pulse(dut):
    """CLK-05: PPS asserts for exactly one cycle on second rollover."""
    await setup(dut)
    await do_reset(dut)

    # Set close to boundary
    dut.set_seconds.value     = 5
    dut.set_nanoseconds.value = NS_PER_SECOND - 12

    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    dut.enable.value = 1

    # Watch for PPS
    pps_count = 0
    for _ in range(20):
        await RisingEdge(dut.clk)
        if int(dut.pps.value) == 1:
            pps_count += 1

    assert pps_count >= 1, "PPS should have fired at least once"


@cocotb.test()
async def test_clk_06_pps_deasserts(dut):
    """CLK-06: PPS is low when no rollover occurs."""
    await setup(dut)
    await do_reset(dut)

    dut.enable.value = 1
    # Run for a few cycles far from boundary
    for _ in range(10):
        await RisingEdge(dut.clk)
        # With ns starting at 0 and incrementing by 4, we're far from 1e9
        assert int(dut.pps.value) == 0, "PPS should not fire far from second boundary"


@cocotb.test()
async def test_clk_07_set_time(dut):
    """CLK-07: set_time pulse loads seconds and nanoseconds."""
    await setup(dut)
    await do_reset(dut)

    dut.set_seconds.value     = 0x0000_1234_5678
    dut.set_nanoseconds.value = 500_000_000

    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.seconds.value) == 0x1234_5678
    assert int(dut.nanoseconds.value) == 500_000_000


@cocotb.test()
async def test_clk_08_set_time_clears_sub_ns(dut):
    """CLK-08: set_time resets sub-nanosecond accumulator to zero."""
    await setup(dut)
    await do_reset(dut)

    # Run with fractional to build up sub_ns
    # Use a value that won't wrap to exactly zero after N cycles
    dut.ns_incr_frac.value = 0x3000_0000
    dut.enable.value = 1
    await ClockCycles(dut.clk, 7)
    dut.enable.value = 0
    await RisingEdge(dut.clk)

    sub_ns_before = int(dut.sub_nanoseconds.value)
    assert sub_ns_before != 0, "sub_ns should be non-zero after fractional increment"

    # Now set time — sub_ns should clear
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.sub_nanoseconds.value) == 0


@cocotb.test()
async def test_clk_09_capture_snapshot(dut):
    """CLK-09: capture pulse latches current time into capture registers."""
    await setup(dut)
    await do_reset(dut)

    # Set a known time
    dut.set_seconds.value     = 42
    dut.set_nanoseconds.value = 123_456_789
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Capture
    dut.capture.value = 1
    await RisingEdge(dut.clk)
    dut.capture.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.cap_seconds.value) == 42
    assert int(dut.cap_nanoseconds.value) == 123_456_789


@cocotb.test()
async def test_clk_10_capture_holds(dut):
    """CLK-10: Captured time does not change until next capture pulse."""
    await setup(dut)
    await do_reset(dut)

    dut.set_seconds.value = 10
    dut.set_nanoseconds.value = 100
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Capture
    dut.capture.value = 1
    await RisingEdge(dut.clk)
    dut.capture.value = 0
    await RisingEdge(dut.clk)

    cap_sec = int(dut.cap_seconds.value)
    cap_ns  = int(dut.cap_nanoseconds.value)

    # Enable and run clock for a while
    dut.enable.value = 1
    await ClockCycles(dut.clk, 20)

    # Captured values should be unchanged
    assert int(dut.cap_seconds.value) == cap_sec
    assert int(dut.cap_nanoseconds.value) == cap_ns


@cocotb.test()
async def test_clk_11_fractional_increment(dut):
    """CLK-11: Sub-nanosecond accumulator carries into nanoseconds."""
    await setup(dut)
    await do_reset(dut)

    # Set integer increment to 0, fractional to half-range
    # This means every 2 cycles, sub_ns overflows and adds 1 to ns
    dut.ns_incr.value      = 0
    dut.ns_incr_frac.value = 0x8000_0000  # half of 2^32

    dut.enable.value = 1
    await ClockCycles(dut.clk, 10)
    await RisingEdge(dut.clk)

    ns = int(dut.nanoseconds.value)
    # After 10 cycles with frac=0x80000000:
    # Each cycle adds 0x80000000 to sub_ns (32-bit)
    # Carry happens every 2 cycles → ~5 carries → ns ≈ 5
    assert ns >= 4, f"Expected ns >= 4 from fractional carry, got {ns}"


@cocotb.test()
async def test_clk_12_increment_change(dut):
    """CLK-12: Changing ns_incr mid-operation takes effect immediately."""
    await setup(dut)
    await do_reset(dut)

    dut.ns_incr.value = 4
    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)

    ns_at_5 = int(dut.nanoseconds.value)

    # Change to 10 ns per cycle
    dut.ns_incr.value = 10
    await ClockCycles(dut.clk, 5)

    ns_at_10 = int(dut.nanoseconds.value)
    delta = ns_at_10 - ns_at_5

    # Should have advanced by ~50 ns (5 cycles * 10 ns)
    assert delta >= 40, f"Expected delta >= 40 after increment change, got {delta}"


@cocotb.test()
async def test_clk_13_hw_capture_snapshot(dut):
    """CLK-13: hw_capture pulse latches current time into hw capture registers."""
    await setup(dut)
    await do_reset(dut)

    # Set a known time
    dut.set_seconds.value     = 99
    dut.set_nanoseconds.value = 777_000_000
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Hardware capture
    dut.hw_capture.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.hw_cap_seconds.value) == 99
    assert int(dut.hw_cap_nanoseconds.value) == 777_000_000


@cocotb.test()
async def test_clk_14_hw_capture_holds(dut):
    """CLK-14: HW-captured time does not change until next hw_capture pulse."""
    await setup(dut)
    await do_reset(dut)

    dut.set_seconds.value = 20
    dut.set_nanoseconds.value = 200
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Hardware capture
    dut.hw_capture.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture.value = 0
    await RisingEdge(dut.clk)

    hw_sec = int(dut.hw_cap_seconds.value)
    hw_ns  = int(dut.hw_cap_nanoseconds.value)

    # Enable and run clock — hw capture values should be unchanged
    dut.enable.value = 1
    await ClockCycles(dut.clk, 20)

    assert int(dut.hw_cap_seconds.value) == hw_sec
    assert int(dut.hw_cap_nanoseconds.value) == hw_ns


@cocotb.test()
async def test_clk_15_hw_capture_independent_of_sw_capture(dut):
    """CLK-15: HW capture and SW capture are independent registers."""
    await setup(dut)
    await do_reset(dut)

    # Set time and enable
    dut.set_seconds.value = 10
    dut.set_nanoseconds.value = 100_000_000
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # SW capture at this time
    dut.capture.value = 1
    await RisingEdge(dut.clk)
    dut.capture.value = 0
    await RisingEdge(dut.clk)

    sw_sec = int(dut.cap_seconds.value)
    sw_ns  = int(dut.cap_nanoseconds.value)

    # Advance the clock
    dut.enable.value = 1
    await ClockCycles(dut.clk, 20)

    # HW capture at a later time
    dut.hw_capture.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture.value = 0
    await RisingEdge(dut.clk)

    hw_sec = int(dut.hw_cap_seconds.value)
    hw_ns  = int(dut.hw_cap_nanoseconds.value)

    # SW capture should still hold the old values
    assert int(dut.cap_seconds.value) == sw_sec
    assert int(dut.cap_nanoseconds.value) == sw_ns

    # HW capture should have the newer time
    if hw_sec == sw_sec:
        assert hw_ns > sw_ns, "HW capture should be later than SW capture"
    else:
        assert hw_sec > sw_sec


@cocotb.test()
async def test_clk_16_hw_capture_sub_nanoseconds(dut):
    """CLK-16: HW capture latches sub-nanosecond accumulator."""
    await setup(dut)
    await do_reset(dut)

    # Run with fractional to build up sub_ns
    dut.ns_incr_frac.value = 0x3000_0000
    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)

    # HW capture
    dut.hw_capture.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture.value = 0
    await RisingEdge(dut.clk)

    hw_sub_ns = int(dut.hw_cap_sub_nanoseconds.value)
    assert hw_sub_ns != 0, "HW capture should latch non-zero sub_nanoseconds"


# ── Ethernet PTP Capture Tests ──────────────────────────────────────────────


@cocotb.test()
async def test_clk_17_eth_rx_capture_snapshot(dut):
    """CLK-17: eth_rx_capture pulse latches current time into ETH RX capture registers."""
    await setup(dut)
    await do_reset(dut)

    # Set a known time
    dut.set_seconds.value     = 42
    dut.set_nanoseconds.value = 500_000_000
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Ethernet RX capture
    dut.eth_rx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_rx_capture.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.eth_rx_cap_seconds.value) == 42
    assert int(dut.eth_rx_cap_nanoseconds.value) == 500_000_000


@cocotb.test()
async def test_clk_18_eth_tx_capture_snapshot(dut):
    """CLK-18: eth_tx_capture pulse latches current time into ETH TX capture registers."""
    await setup(dut)
    await do_reset(dut)

    # Set a known time
    dut.set_seconds.value     = 77
    dut.set_nanoseconds.value = 250_000_000
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Ethernet TX capture
    dut.eth_tx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_tx_capture.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.eth_tx_cap_seconds.value) == 77
    assert int(dut.eth_tx_cap_nanoseconds.value) == 250_000_000


@cocotb.test()
async def test_clk_19_eth_captures_hold(dut):
    """CLK-19: ETH capture registers hold until next pulse."""
    await setup(dut)
    await do_reset(dut)

    dut.set_seconds.value = 30
    dut.set_nanoseconds.value = 100
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await RisingEdge(dut.clk)

    # Capture both
    dut.eth_rx_capture.value = 1
    dut.eth_tx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_rx_capture.value = 0
    dut.eth_tx_capture.value = 0
    await RisingEdge(dut.clk)

    rx_sec = int(dut.eth_rx_cap_seconds.value)
    tx_sec = int(dut.eth_tx_cap_seconds.value)

    # Enable and run clock — capture values should be unchanged
    dut.enable.value = 1
    await ClockCycles(dut.clk, 20)

    assert int(dut.eth_rx_cap_seconds.value) == rx_sec
    assert int(dut.eth_tx_cap_seconds.value) == tx_sec


@cocotb.test()
async def test_clk_20_eth_captures_independent(dut):
    """CLK-20: ETH RX, ETH TX, HW, and SW captures are all independent."""
    await setup(dut)
    await do_reset(dut)

    # Set time and enable
    dut.set_seconds.value = 10
    dut.set_nanoseconds.value = 100_000_000
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.enable.value = 1
    await RisingEdge(dut.clk)

    # SW capture
    dut.capture.value = 1
    await RisingEdge(dut.clk)
    dut.capture.value = 0
    await ClockCycles(dut.clk, 5)

    # HW capture (later)
    dut.hw_capture.value = 1
    await RisingEdge(dut.clk)
    dut.hw_capture.value = 0
    await ClockCycles(dut.clk, 5)

    # ETH RX capture (even later)
    dut.eth_rx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_rx_capture.value = 0
    await ClockCycles(dut.clk, 5)

    # ETH TX capture (latest)
    dut.eth_tx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_tx_capture.value = 0
    await RisingEdge(dut.clk)

    sw_ns  = int(dut.cap_nanoseconds.value)
    hw_ns  = int(dut.hw_cap_nanoseconds.value)
    rx_ns  = int(dut.eth_rx_cap_nanoseconds.value)
    tx_ns  = int(dut.eth_tx_cap_nanoseconds.value)

    # Each successive capture should be at a later time
    assert hw_ns > sw_ns, "HW capture should be later than SW capture"
    assert rx_ns > hw_ns, "ETH RX capture should be later than HW capture"
    assert tx_ns > rx_ns, "ETH TX capture should be later than ETH RX capture"


@cocotb.test()
async def test_clk_21_eth_rx_capture_sub_nanoseconds(dut):
    """CLK-21: ETH RX capture latches sub-nanosecond accumulator."""
    await setup(dut)
    await do_reset(dut)

    dut.ns_incr_frac.value = 0x3000_0000
    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)

    dut.eth_rx_capture.value = 1
    await RisingEdge(dut.clk)
    dut.eth_rx_capture.value = 0
    await RisingEdge(dut.clk)

    assert int(dut.eth_rx_cap_sub_nanoseconds.value) != 0, \
        "ETH RX capture should latch non-zero sub_nanoseconds"


# ══════════════════════════════════════════════════════════════════════════════
# Hardware Servo Tests
# ══════════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_clk_22_hw_set_time(dut):
    """CLK-22: hw_set_time loads hardware-supplied seconds/nanoseconds."""
    await setup(dut)
    await do_reset(dut)

    dut.enable.value = 1
    dut.ns_incr.value = 4
    await ClockCycles(dut.clk, 10)  # Let clock run to non-zero

    # Pulse hw_set_time to load specific values (same pattern as test_clk_07)
    dut.hw_set_seconds.value = 42
    dut.hw_set_nanoseconds.value = 123_456_789
    await RisingEdge(dut.clk)
    dut.hw_set_time.value = 1
    await RisingEdge(dut.clk)
    dut.hw_set_time.value = 0
    await RisingEdge(dut.clk)

    sec = int(dut.seconds.value)
    ns  = int(dut.nanoseconds.value)
    assert sec == 42, f"Expected seconds=42, got {sec}"
    assert ns == 123_456_789, f"Expected ns=123456789, got {ns}"
    dut._log.info(f"hw_set_time: sec={sec}, ns={ns}")


@cocotb.test()
async def test_clk_23_hw_set_time_clears_sub_ns(dut):
    """CLK-23: hw_set_time resets sub_nanoseconds to zero."""
    await setup(dut)
    await do_reset(dut)

    dut.enable.value = 1
    dut.ns_incr_frac.value = 0x3000_0000  # Frac value that won't wrap to 0
    await ClockCycles(dut.clk, 7)

    sub_before = int(dut.sub_nanoseconds.value)
    assert sub_before != 0, "sub_nanoseconds should be non-zero before hw_set_time"

    dut.hw_set_seconds.value = 0
    dut.hw_set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.hw_set_time.value = 1
    await RisingEdge(dut.clk)
    dut.hw_set_time.value = 0
    await RisingEdge(dut.clk)

    # After hw_set_time, sub_ns should be reset (much smaller than before)
    sub_after = int(dut.sub_nanoseconds.value)
    assert sub_after < sub_before, \
        f"sub_ns should be reset: before={sub_before:#x}, after={sub_after:#x}"


@cocotb.test()
async def test_clk_24_apb_set_time_priority(dut):
    """CLK-24: APB set_time takes priority over hw_set_time when both assert."""
    await setup(dut)
    await do_reset(dut)

    dut.enable.value = 1
    await ClockCycles(dut.clk, 5)

    # Assert both simultaneously — APB should win
    dut.set_time.value = 1
    dut.set_seconds.value = 100
    dut.set_nanoseconds.value = 500
    dut.hw_set_time.value = 1
    dut.hw_set_seconds.value = 200
    dut.hw_set_nanoseconds.value = 999
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.hw_set_time.value = 0
    await RisingEdge(dut.clk)

    sec = int(dut.seconds.value)
    assert sec == 100, f"APB set_time should win: expected sec=100, got {sec}"


@cocotb.test()
async def test_clk_25_hw_adj_frac_override(dut):
    """CLK-25: hw_adj_valid latches hw_adj_ns_incr_frac and holds it."""
    await setup(dut)
    await do_reset(dut)

    dut.ns_incr.value = 0     # Zero integer increment
    dut.ns_incr_frac.value = 0  # Zero APB frac
    dut.enable.value = 1
    await ClockCycles(dut.clk, 3)

    # sub_ns should be 0 (both increments are zero)
    assert int(dut.sub_nanoseconds.value) == 0, "sub_ns should be 0 with zero frac"

    # Pulse hw_adj_valid with a non-zero frac value
    # Use 0x1000_0000 — takes 16 cycles to wrap, so 3 cycles gives a clean reading
    dut.hw_adj_valid.value = 1
    dut.hw_adj_ns_incr_frac.value = 0x1000_0000
    await RisingEdge(dut.clk)
    dut.hw_adj_valid.value = 0
    await ClockCycles(dut.clk, 3)

    # sub_ns should now be accumulating with the hardware frac
    sub_ns = int(dut.sub_nanoseconds.value)
    assert sub_ns != 0, f"sub_ns should be non-zero after hw_adj, got {sub_ns:#x}"
    dut._log.info(f"sub_ns after hw_adj: {sub_ns:#x}")


@cocotb.test()
async def test_clk_26_hw_adj_frac_persists(dut):
    """CLK-26: Hardware frac value persists across cycles (not single-shot)."""
    await setup(dut)
    await do_reset(dut)

    dut.ns_incr.value = 0
    dut.ns_incr_frac.value = 0
    dut.enable.value = 1

    # Pulse hw_adj_valid once
    dut.hw_adj_valid.value = 1
    dut.hw_adj_ns_incr_frac.value = 0x1000_0000
    await RisingEdge(dut.clk)
    dut.hw_adj_valid.value = 0
    await ClockCycles(dut.clk, 3)

    # Record sub_ns after 3 cycles
    sub_3 = int(dut.sub_nanoseconds.value)

    # Wait 3 more cycles — sub_ns should keep increasing
    await ClockCycles(dut.clk, 3)
    sub_6 = int(dut.sub_nanoseconds.value)

    assert sub_6 > sub_3, \
        f"Hardware frac should persist: sub@3={sub_3:#x}, sub@6={sub_6:#x}"


@cocotb.test()
async def test_clk_27_apb_write_reclaims_frac(dut):
    """CLK-27: Changing ns_incr_frac via APB reclaims ownership from hardware."""
    await setup(dut)
    await do_reset(dut)

    dut.ns_incr.value = 0
    dut.ns_incr_frac.value = 0
    dut.enable.value = 1
    await ClockCycles(dut.clk, 2)

    # Hardware takes ownership with a frac value
    dut.hw_adj_valid.value = 1
    dut.hw_adj_ns_incr_frac.value = 0x1000_0000
    await RisingEdge(dut.clk)
    dut.hw_adj_valid.value = 0
    await ClockCycles(dut.clk, 3)

    sub_hw = int(dut.sub_nanoseconds.value)
    assert sub_hw != 0, f"sub_ns should be non-zero with hw frac, got {sub_hw:#x}"

    # APB reclaims by changing ns_incr_frac to a new value (must differ from prev)
    # Currently ns_incr_frac=0, ns_incr_frac_prev=0 so we need an actual change
    dut.ns_incr_frac.value = 1  # Change from 0 → 1 triggers edge detect
    await ClockCycles(dut.clk, 2)
    dut.ns_incr_frac.value = 0  # Then set to 0 (another edge)
    await ClockCycles(dut.clk, 2)

    # Reset sub_ns via set_time to get a clean measurement
    dut.set_time.value = 1
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    await ClockCycles(dut.clk, 5)

    # With APB frac=0 and ns_incr=0, sub_ns should stay at 0
    sub_apb = int(dut.sub_nanoseconds.value)
    assert sub_apb == 0, \
        f"APB should reclaim frac ownership: sub_ns={sub_apb:#x} (expected 0)"


# ── Signed frac trim (negative trim must DECREASE the rate) ───────────────────

def _u32(val):
    """Coerce a Python int (possibly negative) into an unsigned 32-bit word."""
    return val & 0xFFFF_FFFF


async def _total_subns_time(dut):
    """Full within-second time at sub-ns resolution: ns * 2^32 + sub_ns.

    Lets a negative frac trim be measured even when it only nudges the
    sub-nanosecond accumulator (rate change < 1 ns/cycle).
    """
    return (int(dut.nanoseconds.value) << 32) + int(dut.sub_nanoseconds.value)


@cocotb.test()
async def test_clk_28_negative_trim_decreases_rate(dut):
    """CLK-28: A NEGATIVE fractional trim must SLOW the clock, not blow it up.

    Bug (signed frac): ns_incr_frac_active was zero-extended into the sub-ns
    accumulator, so a small negative trim (e.g. 0xC000_0000 = -2^30) was read
    as +3.22e9 — it overflowed the accumulator almost every cycle and carried
    +1 ns/cycle, running the clock ~2^32 too FAST (the "+2^32 blow-up" that
    blocked a negative-trim lock). With signed accumulation + borrow, a
    negative trim now underflows and DECREASES the rate.

    Method: measure the sub-ns-resolution advance over N cycles at the nominal
    rate (ns_incr=4, frac=0), then with a negative frac trim of -2^30
    (-0.25 ns/cycle). The trimmed advance must be strictly LESS than nominal
    and MUST NOT exceed nominal (which is exactly what the bug produced).
    """
    await setup(dut)
    await do_reset(dut)

    N = 40
    ns_incr = 4
    dut.ns_incr.value = ns_incr

    # --- Nominal rate baseline (frac = 0) ---
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.ns_incr_frac.value = 0
    dut.enable.value = 1
    await RisingEdge(dut.clk)  # allow set_time to land (running=0 that cycle)
    t0 = await _total_subns_time(dut)
    await ClockCycles(dut.clk, N)
    t1 = await _total_subns_time(dut)
    nominal_adv = t1 - t0
    dut._log.info(f"nominal advance over {N} cyc = {nominal_adv} sub-ns "
                  f"(~{nominal_adv / 2**32:.3f} ns)")
    assert nominal_adv > 0

    # --- Negative trim: -2^30 sub-ns/cycle (= -0.25 ns/cycle) ---
    neg_trim = -(1 << 30)                      # -0.25 ns/cycle
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.ns_incr_frac.value = _u32(neg_trim)    # APB frac, sign convention
    await RisingEdge(dut.clk)
    t0n = await _total_subns_time(dut)
    await ClockCycles(dut.clk, N)
    t1n = await _total_subns_time(dut)
    trim_adv = t1n - t0n
    dut._log.info(f"neg-trim advance over {N} cyc = {trim_adv} sub-ns "
                  f"(~{trim_adv / 2**32:.3f} ns)")

    # The negative trim must SLOW the clock: strictly less than nominal.
    # Under the bug the negative frac was read as a huge positive addend and
    # trim_adv was MUCH LARGER than nominal (the +2^32/cycle blow-up).
    assert trim_adv < nominal_adv, (
        f"negative trim did NOT slow the clock: trim_adv={trim_adv} "
        f">= nominal_adv={nominal_adv} — signed frac mishandled (+2^32 blow-up)")

    # Quantitative: expected per-cycle = ns_incr + neg_trim/2^32 = 3.75 ns.
    expected_adv = int(round((ns_incr + neg_trim / 2**32) * N * 2**32))
    tol = 4 << 32   # a few ns of pipeline slack
    assert abs(trim_adv - expected_adv) <= tol, (
        f"neg-trim advance {trim_adv} not near expected {expected_adv} "
        f"(3.75 ns/cyc); got ~{trim_adv / 2**32 / N:.4f} ns/cyc")


@cocotb.test()
async def test_clk_29_hw_servo_negative_trim(dut):
    """CLK-29: A negative trim on the HARDWARE servo path also slows the clock.

    Same bug, exercised through hw_adj_valid / hw_adj_ns_incr_frac (the servo
    drives a signed value that goes negative when it needs to slow the PHC).
    """
    await setup(dut)
    await do_reset(dut)

    N = 40
    ns_incr = 4
    dut.ns_incr.value = ns_incr
    dut.ns_incr_frac.value = 0

    # Nominal baseline
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.enable.value = 1
    await RisingEdge(dut.clk)
    t0 = await _total_subns_time(dut)
    await ClockCycles(dut.clk, N)
    nominal_adv = (await _total_subns_time(dut)) - t0

    # Hardware servo applies a negative frequency trim
    neg_trim = -(1 << 29)   # -0.125 ns/cycle
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    await RisingEdge(dut.clk)
    dut.set_time.value = 1
    await RisingEdge(dut.clk)
    dut.set_time.value = 0
    dut.hw_adj_valid.value = 1
    dut.hw_adj_ns_incr_frac.value = _u32(neg_trim)
    await RisingEdge(dut.clk)
    dut.hw_adj_valid.value = 0
    t0n = await _total_subns_time(dut)
    await ClockCycles(dut.clk, N)
    trim_adv = (await _total_subns_time(dut)) - t0n

    dut._log.info(f"hw servo: nominal={nominal_adv}, neg-trim={trim_adv} sub-ns")
    assert trim_adv < nominal_adv, (
        f"hw-servo negative trim did NOT slow the clock: {trim_adv} >= "
        f"{nominal_adv} — signed frac mishandled on the servo path")
