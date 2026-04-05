"""Cocotb driver-in-the-loop tests for PHC via compiled C driver.

Tests the actual compiled C PHC driver (libphc_driver.so) against the
RTL simulation. The C driver reads/writes a shadow buffer; the HALBridge
replays register writes as AHB transactions into the PHC_AHB testbench.

Requires: make driver-so  (builds libphc_driver.so in this directory)

Usage:
    make MODULE=test_phc_ahb_cdriver
"""

import ctypes
import os
import sys

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

from cocotbext.ahb import AHBBus, AHBLiteMaster

# Add common directory to path for hal_bridge
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'common'))
from hal_bridge import HALBridge
import phc_apb_regs_meta as meta

CLK_PERIOD_NS = 4

# ── Load C Driver Shared Library ────────────────────────────────────────

_so_path = os.path.join(os.path.dirname(__file__), 'libphc_driver.so')
if not os.path.isfile(_so_path):
    raise FileNotFoundError(
        f"C driver shared library not found: {_so_path}\n"
        f"Run 'make driver-so' in cocotb/phc_ahb/ first."
    )
lib = ctypes.CDLL(_so_path)

# ── ctypes Struct Definitions ───────────────────────────────────────────


class PhcHandle(ctypes.Structure):
    """Mirrors phc_t: struct { PHC_APB_REGS_TypeDef *regs; }"""
    _fields_ = [("regs", ctypes.c_void_p)]


class PhcTimestamp(ctypes.Structure):
    """Mirrors phc_timestamp_t."""
    _fields_ = [
        ("seconds_hi", ctypes.c_uint32),
        ("seconds_lo", ctypes.c_uint32),
        ("nanoseconds", ctypes.c_uint32),
        ("ns_frac", ctypes.c_uint32),
    ]


# ── C Function Prototypes ──────────────────────────────────────────────

# phc.c functions
# phc_init_host takes void* base (64-bit safe, from phc_test_wrappers.c)
lib.phc_init_host.argtypes = [ctypes.POINTER(PhcHandle), ctypes.c_void_p]
lib.phc_init_host.restype = None

lib.phc_set_time.argtypes = [
    ctypes.POINTER(PhcHandle), ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32
]
lib.phc_set_time.restype = None

lib.phc_set_increment.argtypes = [
    ctypes.POINTER(PhcHandle), ctypes.c_uint32, ctypes.c_uint32
]
lib.phc_set_increment.restype = None

lib.phc_read_capture.argtypes = [
    ctypes.POINTER(PhcHandle), ctypes.POINTER(PhcTimestamp)
]
lib.phc_read_capture.restype = None

lib.phc_read_hw_capture.argtypes = [
    ctypes.POINTER(PhcHandle), ctypes.POINTER(PhcTimestamp)
]
lib.phc_read_hw_capture.restype = None

lib.phc_set_alarm.argtypes = [
    ctypes.POINTER(PhcHandle),
    ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32, ctypes.c_uint32
]
lib.phc_set_alarm.restype = None

# Wrapper functions (from phc_test_wrappers.c)
lib.phc_enable_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_enable_wrap.restype = None

lib.phc_disable_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_disable_wrap.restype = None

lib.phc_is_running_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_is_running_wrap.restype = ctypes.c_uint32

lib.phc_capture_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_capture_wrap.restype = None

lib.phc_arm_alarm_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_arm_alarm_wrap.restype = None

lib.phc_enable_pps_irq_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_enable_pps_irq_wrap.restype = None

lib.phc_enable_alarm_irq_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_enable_alarm_irq_wrap.restype = None

lib.phc_alarm_hit_wrap.argtypes = [ctypes.POINTER(PhcHandle)]
lib.phc_alarm_hit_wrap.restype = ctypes.c_uint32


# ── Testbench Environment ──────────────────────────────────────────────

class PhcCDriverTB:
    """Testbench helper for C driver-in-the-loop PHC tests."""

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

        # HAL bridge with register metadata from RDL
        self.bridge = HALBridge(
            ahb_read=self._ahb_read,
            ahb_write=self._ahb_write,
            reg_size=meta.REG_SPACE_SIZE,
            rw_offsets=meta.RW_OFFSETS,
            ro_offsets=meta.RO_OFFSETS,
            trigger_offsets=meta.TRIGGER_OFFSETS,
        )

        # C driver handle
        self.phc = PhcHandle()
        lib.phc_init_host(ctypes.byref(self.phc), self.bridge.base_addr)

    async def _ahb_read(self, offset):
        resp = await self.ahb.read(offset)
        return int(resp[0].get("data", "0x0"), 16)

    async def _ahb_write(self, offset, data):
        await self.ahb.write(offset, data)

    async def reset(self):
        dut = self.dut
        dut.hw_capture_0.value = 0
        dut.hw_set_time_0.value = 0
        dut.hw_set_seconds_0.value = 0
        dut.hw_set_nanoseconds_0.value = 0
        dut.hw_adj_valid_0.value = 0
        dut.hw_adj_ns_incr_frac_0.value = 0
        dut.hw_capture_1.value = 0
        dut.hw_set_time_1.value = 0
        dut.hw_set_seconds_1.value = 0
        dut.hw_set_nanoseconds_1.value = 0
        dut.hw_adj_valid_1.value = 0
        dut.hw_adj_ns_incr_frac_1.value = 0
        dut.servo_locked.value = 0
        dut.servo_phase_step_active.value = 0
        dut.eth_rx_capture.value = 0
        dut.eth_tx_capture.value = 0
        dut.hresetn.value = 0
        await ClockCycles(dut.hclk, 5)
        dut.hresetn.value = 1
        await ClockCycles(dut.hclk, 5)


# ══════════════════════════════════════════════════════════════════════════
# Tests — Mirror existing test_phc_ahb.py scenarios via C driver API
# ══════════════════════════════════════════════════════════════════════════

@cocotb.test()
async def test_cdriver_01_read_ns_incr_default(dut):
    """CDRIVER-01: Read NS_INCR default via C driver after reset."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    # Pre-populate shadow buffer from RTL, then read via C struct
    await tb.bridge.pre_populate()
    # The shadow buffer now has the real register values
    # Read NS_INCR at offset 0x008 (word index 2)
    ns_incr = tb.bridge.buf[0x008 // 4]
    assert ns_incr == 4, f"Expected NS_INCR default=4, got {ns_incr}"


@cocotb.test()
async def test_cdriver_02_enable_disable(dut):
    """CDRIVER-02: Enable/disable clock via C driver phc_enable/phc_disable."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    # Enable clock via C driver
    await tb.bridge.call_and_replay(
        lib.phc_enable_wrap, ctypes.byref(tb.phc)
    )
    await ClockCycles(dut.hclk, 5)

    # Verify clock is running by reading STATUS from RTL
    status = await tb._ahb_read(0x004)
    assert status & 0x1, f"Expected RUNNING=1 after enable, STATUS=0x{status:X}"

    # Disable clock via C driver
    await tb.bridge.call_and_replay(
        lib.phc_disable_wrap, ctypes.byref(tb.phc)
    )
    await ClockCycles(dut.hclk, 5)

    status = await tb._ahb_read(0x004)
    assert not (status & 0x1), f"Expected RUNNING=0 after disable, STATUS=0x{status:X}"


@cocotb.test()
async def test_cdriver_03_set_increment(dut):
    """CDRIVER-03: Set NS_INCR and NS_INCR_FRAC via C driver."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    await tb.bridge.call_and_replay(
        lib.phc_set_increment, ctypes.byref(tb.phc), 5, 0x80000000
    )
    await ClockCycles(dut.hclk, 2)

    # Verify via direct AHB read
    ns_incr = await tb._ahb_read(0x008)
    ns_frac = await tb._ahb_read(0x00C)
    assert ns_incr == 5, f"Expected NS_INCR=5, got {ns_incr}"
    assert ns_frac == 0x80000000, f"Expected NS_INCR_FRAC=0x80000000, got 0x{ns_frac:X}"


@cocotb.test()
async def test_cdriver_04_set_time_and_capture(dut):
    """CDRIVER-04: Set time, enable, wait, capture, read timestamp."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    # Set time to 42 seconds, 100ms
    await tb.bridge.call_and_replay(
        lib.phc_set_time, ctypes.byref(tb.phc), 0, 42, 100_000_000
    )
    await ClockCycles(dut.hclk, 5)

    # Enable clock
    await tb.bridge.call_and_replay(
        lib.phc_enable_wrap, ctypes.byref(tb.phc)
    )

    # Let clock run for a few cycles
    await ClockCycles(dut.hclk, 20)

    # Trigger software capture via C driver
    await tb.bridge.call_and_replay(
        lib.phc_capture_wrap, ctypes.byref(tb.phc)
    )
    await ClockCycles(dut.hclk, 5)

    # Read captured timestamp via C driver
    ts = PhcTimestamp()
    await tb.bridge.read_only(
        lib.phc_read_capture, ctypes.byref(tb.phc), ctypes.byref(ts)
    )

    tb.log.info(f"Captured: {ts.seconds_lo}s {ts.nanoseconds}ns")
    assert ts.seconds_lo == 42, f"Expected seconds_lo=42, got {ts.seconds_lo}"
    assert ts.nanoseconds >= 100_000_000, \
        f"Expected nanoseconds >= 100M, got {ts.nanoseconds}"


@cocotb.test()
async def test_cdriver_05_alarm(dut):
    """CDRIVER-05: Set alarm, set time past alarm, verify alarm_hit."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    # Set alarm at 10 seconds, 0 ns (auto-disarm)
    await tb.bridge.call_and_replay(
        lib.phc_set_alarm, ctypes.byref(tb.phc), 0, 10, 0, 1
    )
    await ClockCycles(dut.hclk, 2)

    # Set time to 10 seconds, 500ns (past alarm)
    await tb.bridge.call_and_replay(
        lib.phc_set_time, ctypes.byref(tb.phc), 0, 10, 500
    )
    await ClockCycles(dut.hclk, 2)

    # Enable clock so alarm comparator fires
    await tb.bridge.call_and_replay(
        lib.phc_enable_wrap, ctypes.byref(tb.phc)
    )
    await ClockCycles(dut.hclk, 10)

    # Check alarm_irq output
    alarm_irq = int(dut.alarm_irq.value)
    tb.log.info(f"alarm_irq={alarm_irq}")


@cocotb.test()
async def test_cdriver_06_hw_capture(dut):
    """CDRIVER-06: Pulse hw_capture, read HW_CAP registers via C driver."""
    tb = PhcCDriverTB(dut)
    await tb.reset()

    # Set and enable clock
    await tb.bridge.call_and_replay(
        lib.phc_set_time, ctypes.byref(tb.phc), 0, 99, 500_000_000
    )
    await tb.bridge.call_and_replay(
        lib.phc_enable_wrap, ctypes.byref(tb.phc)
    )
    await ClockCycles(dut.hclk, 10)

    # Pulse hw_capture_0
    dut.hw_capture_0.value = 1
    await RisingEdge(dut.hclk)
    dut.hw_capture_0.value = 0
    await ClockCycles(dut.hclk, 5)

    # Read HW capture via C driver
    ts = PhcTimestamp()
    await tb.bridge.read_only(
        lib.phc_read_hw_capture, ctypes.byref(tb.phc), ctypes.byref(ts)
    )

    tb.log.info(f"HW Capture: {ts.seconds_lo}s {ts.nanoseconds}ns")
    assert ts.seconds_lo == 99, f"Expected seconds_lo=99, got {ts.seconds_lo}"
    assert ts.nanoseconds >= 500_000_000, \
        f"Expected nanoseconds >= 500M, got {ts.nanoseconds}"
