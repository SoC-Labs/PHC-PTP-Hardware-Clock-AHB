
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

@cocotb.test()
async def test_debug_hw_adj(dut):
    cocotb.start_soon(Clock(dut.clk, 4, units="ns").start())
    dut.enable.value = 0
    dut.set_time.value = 0
    dut.capture.value = 0
    dut.hw_capture.value = 0
    dut.eth_rx_capture.value = 0
    dut.eth_tx_capture.value = 0
    dut.ns_incr.value = 0
    dut.ns_incr_frac.value = 0
    dut.set_seconds.value = 0
    dut.set_nanoseconds.value = 0
    dut.hw_set_time.value = 0
    dut.hw_set_seconds.value = 0
    dut.hw_set_nanoseconds.value = 0
    dut.hw_adj_valid.value = 0
    dut.hw_adj_ns_incr_frac.value = 0

    dut.resetn.value = 0
    await ClockCycles(dut.clk, 5)
    dut.resetn.value = 1
    await ClockCycles(dut.clk, 2)

    dut.enable.value = 1
    await ClockCycles(dut.clk, 2)

    # Pulse hw_adj_valid
    dut.hw_adj_valid.value = 1
    dut.hw_adj_ns_incr_frac.value = 0x40000000
    await RisingEdge(dut.clk)
    dut.hw_adj_valid.value = 0

    for i in range(8):
        await RisingEdge(dut.clk)
        sub = int(dut.sub_nanoseconds.value)
        dut._log.info(f"Cycle +{i+1}: sub_ns=0x{sub:08x}")

    sub = int(dut.sub_nanoseconds.value)
    assert sub != 0, f"sub_ns should be non-zero, got 0x{sub:08x}"
