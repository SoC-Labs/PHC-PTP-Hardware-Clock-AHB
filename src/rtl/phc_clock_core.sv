//-----------------------------------------------------------------------------
// SoCLabs PTP Hardware Clock — Clock Core
// - IEEE 1588 PTP timestamp counter with configurable increment.
// - Maintains a 48-bit seconds + 30-bit nanoseconds + 32-bit sub-nanosecond
//   timestamp that increments every clock cycle.
// - Supports atomic time set and capture operations.
// - Generates a pulse-per-second (PPS) output on second rollovers.
//
// Designed for clock frequencies of 200–250 MHz (4–5 ns period).
//
// A joint work commissioned on behalf of SoC Labs, under Arm Academic Access license.
//
// Contributors
//
// David Mapstone (d.a.mapstone@soton.ac.uk)
//
// Copyright 2026, SoC Labs (www.soclabs.org)
//-----------------------------------------------------------------------------

module phc_clock_core #(
    parameter SYS_DATA_W = 32
)(
    // Clock and Reset
    input  logic                    clk,
    input  logic                    resetn,

    // Control
    input  logic                    enable,
    input  logic                    set_time,       // Pulse: load set values into counters
    input  logic                    capture,        // Pulse: latch current time into capture regs
    input  logic                    hw_capture,     // Pulse: latch current time into hw capture regs

    // Increment configuration (per clock cycle)
    input  logic              [7:0] ns_incr,        // Integer nanosecond increment (default: 4 for 250 MHz)
    input  logic [SYS_DATA_W-1:0]   ns_incr_frac,   // Fractional sub-nanosecond increment

    // Time set values
    input  logic             [47:0] set_seconds,
    input  logic             [29:0] set_nanoseconds,

    // Hardware-driven time adjustment (from autonomous servo, e.g. TideLink PTP)
    input  logic                    hw_set_time,        // Pulse: load hw_set values into counters
    input  logic             [47:0] hw_set_seconds,
    input  logic             [29:0] hw_set_nanoseconds,
    input  logic                    hw_adj_valid,       // Pulse: latch new fractional increment
    input  logic [SYS_DATA_W-1:0]   hw_adj_ns_incr_frac,

    // Current time outputs
    output logic             [47:0] seconds,
    output logic             [29:0] nanoseconds,
    output logic [SYS_DATA_W-1:0]   sub_nanoseconds,

    // Captured time outputs (latched on capture pulse)
    output logic             [47:0] cap_seconds,
    output logic             [29:0] cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   cap_sub_nanoseconds,

    // Hardware-captured time outputs (latched on hw_capture pulse)
    output logic             [47:0] hw_cap_seconds,
    output logic             [29:0] hw_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   hw_cap_sub_nanoseconds,

    // Ethernet PTP capture (from PTP frame detector)
    input  logic                    eth_rx_capture, // Pulse: latch on PTP RX event
    input  logic                    eth_tx_capture, // Pulse: latch on PTP TX event

    // Ethernet RX captured time outputs
    output logic             [47:0] eth_rx_cap_seconds,
    output logic             [29:0] eth_rx_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   eth_rx_cap_sub_nanoseconds,

    // Ethernet TX captured time outputs
    output logic             [47:0] eth_tx_cap_seconds,
    output logic             [29:0] eth_tx_cap_nanoseconds,
    output logic [SYS_DATA_W-1:0]   eth_tx_cap_sub_nanoseconds,

    // Pulse-per-second output (one cycle pulse on second rollover)
    output logic                    pps,

    // Run-state output (bug R5): asserts when the timestamp counter is actually
    // advancing — i.e. the `enable`-gated counter branch is the one executing,
    // not merely that the enable *request* is set. Lets firmware distinguish a
    // truly-running clock from a gated/stalled core (a set_time/hw_set_time
    // phase-step cycle holds the counter and reports running=0 for that cycle).
    output logic                    running
);

    // -------------------------------------------------------------------------
    // Constants
    // -------------------------------------------------------------------------
    localparam logic [29:0] NS_PER_SECOND = 30'd999_999_999;

    // -------------------------------------------------------------------------
    // Active NS_INCR_FRAC — last-writer-wins between APB and hardware servo
    // -------------------------------------------------------------------------
    // When hw_adj_valid pulses, the hardware value is latched and held until
    // the next APB write changes ns_incr_frac. This ensures the servo's
    // frequency adjustment persists across clock cycles.
    logic [SYS_DATA_W-1:0] ns_incr_frac_active;
    logic [SYS_DATA_W-1:0] ns_incr_frac_prev;   // Detect APB changes
    logic                   hw_frac_owner;        // 1 = hardware owns frac

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            ns_incr_frac_active <= {SYS_DATA_W{1'b0}};
            ns_incr_frac_prev   <= {SYS_DATA_W{1'b0}};
            hw_frac_owner        <= 1'b0;
        end else begin
            ns_incr_frac_prev <= ns_incr_frac;

            if (hw_adj_valid) begin
                // Hardware servo takes ownership
                ns_incr_frac_active <= hw_adj_ns_incr_frac;
                hw_frac_owner        <= 1'b1;
            end else if (ns_incr_frac != ns_incr_frac_prev) begin
                // APB write detected (value changed) — APB reclaims ownership
                ns_incr_frac_active <= ns_incr_frac;
                hw_frac_owner        <= 1'b0;
            end else if (!hw_frac_owner) begin
                // APB is owner, track its value
                ns_incr_frac_active <= ns_incr_frac;
            end
            // else: hw_frac_owner=1, no hw_adj_valid, no APB change → hold
        end
    end

    // -------------------------------------------------------------------------
    // Timestamp counter
    // -------------------------------------------------------------------------
    // sub_ns accumulator with carry / borrow into nanoseconds.
    //
    // Bug fix (signed frac trim): ns_incr_frac_active is a SIGNED Q32 delta
    // around the nominal integer rate ns_incr. The hardware servo drives a
    // negative frac to SLOW the clock (hw_adj_ns_incr_frac = accum - correction,
    // which goes negative when correction > 0). Previously this addend was
    // zero-extended into the sub-ns sum, so a small negative trim (e.g.
    // 0xFFFF_FF00 = -256) was mis-read as +4.29e9 — it overflowed bit 32 almost
    // every cycle, carrying +1 ns/cycle and running the clock ~2^32 too FAST
    // instead of slightly slow (the "+2^32 blow-up" that blocked negative-trim
    // lock). Fix: sign-extend the frac and accumulate with signed borrow. The
    // sub-ns accumulator stays in [0, 2^32); a negative trim now UNDERFLOWS,
    // borrowing 1 ns (sub_ns_borrow) and DECREASING the rate.
    logic signed [SYS_DATA_W+1:0] sub_ns_sum;    // 34-bit signed: captures carry and borrow
    logic [30:0]          ns_sum;        // 31 bits to detect >= 1e9
    logic                 sub_ns_carry;  // sum >= 2^32  -> +1 ns
    logic                 sub_ns_borrow; // sum <  0     -> -1 ns
    logic                 second_rollover;

    // {sub_nanoseconds} in [0, 2^32); frac sign-extended into [-2^31, 2^31).
    // => sum in (-2^31, 2^32 + 2^31): at most one carry and at most one borrow.
    // Bit [SYS_DATA_W+1] is the sign bit (borrow); bit [SYS_DATA_W] set on a
    // non-negative sum means the value reached 2^32 (carry).
    assign sub_ns_sum    = $signed({2'b0, sub_nanoseconds})
                         + $signed({{2{ns_incr_frac_active[SYS_DATA_W-1]}}, ns_incr_frac_active});
    assign sub_ns_borrow = sub_ns_sum[SYS_DATA_W+1];                      // sum <  0  -> -1 ns
    assign sub_ns_carry  = ~sub_ns_sum[SYS_DATA_W+1] & sub_ns_sum[SYS_DATA_W]; // sum >= 2^32 -> +1 ns

    // Full nanosecond addition: current + integer increment + fractional carry
    //                           - fractional borrow.
    // ns_incr is the nominal integer rate (>= 1), so (ns_incr + carry - borrow)
    // is always >= 0 and ns_sum never underflows below the current nanoseconds.
    assign ns_sum        = {1'b0, nanoseconds} + {23'b0, ns_incr}
                         + {30'b0, sub_ns_carry} - {30'b0, sub_ns_borrow};
    assign second_rollover = (ns_sum > {1'b0, NS_PER_SECOND});

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            seconds         <= 48'b0;
            nanoseconds     <= 30'b0;
            sub_nanoseconds <= {SYS_DATA_W{1'b0}};
            pps             <= 1'b0;
            running         <= 1'b0;
        end else if (set_time) begin
            // APB-driven phase step
            seconds         <= set_seconds;
            nanoseconds     <= set_nanoseconds;
            sub_nanoseconds <= {SYS_DATA_W{1'b0}};
            pps             <= 1'b0;
            running         <= 1'b0;     // counter held during phase step
        end else if (hw_set_time) begin
            // Hardware servo phase step
            seconds         <= hw_set_seconds;
            nanoseconds     <= hw_set_nanoseconds;
            sub_nanoseconds <= {SYS_DATA_W{1'b0}};
            pps             <= 1'b0;
            running         <= 1'b0;     // counter held during phase step
        end else if (enable) begin
            // Sub-nanosecond accumulator
            sub_nanoseconds <= sub_ns_sum[SYS_DATA_W-1:0];
            running         <= 1'b1;     // counter is actually advancing

            if (second_rollover) begin
                // Subtract 1e9 and increment seconds
                nanoseconds <= ns_sum[29:0] - NS_PER_SECOND - 30'd1;
                seconds     <= seconds + 48'd1;
                pps         <= 1'b1;
            end else begin
                nanoseconds <= ns_sum[29:0];
                pps         <= 1'b0;
            end
        end else begin
            pps     <= 1'b0;
            running <= 1'b0;             // disabled / gated → not running
        end
    end

    // -------------------------------------------------------------------------
    // Time capture registers (atomic snapshot, software-triggered)
    // -------------------------------------------------------------------------
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            cap_seconds         <= 48'b0;
            cap_nanoseconds     <= 30'b0;
            cap_sub_nanoseconds <= {SYS_DATA_W{1'b0}};
        end else if (capture) begin
            cap_seconds         <= seconds;
            cap_nanoseconds     <= nanoseconds;
            cap_sub_nanoseconds <= sub_nanoseconds;
        end
    end

    // -------------------------------------------------------------------------
    // Hardware capture registers (atomic snapshot, hardware-triggered)
    // Independent of the software capture registers above.
    // -------------------------------------------------------------------------
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            hw_cap_seconds         <= 48'b0;
            hw_cap_nanoseconds     <= 30'b0;
            hw_cap_sub_nanoseconds <= {SYS_DATA_W{1'b0}};
        end else if (hw_capture) begin
            hw_cap_seconds         <= seconds;
            hw_cap_nanoseconds     <= nanoseconds;
            hw_cap_sub_nanoseconds <= sub_nanoseconds;
        end
    end

    // -------------------------------------------------------------------------
    // Ethernet PTP RX capture registers (atomic snapshot)
    // Latched when the PTP event detector identifies a PTP frame on MII RX.
    // -------------------------------------------------------------------------
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            eth_rx_cap_seconds         <= 48'b0;
            eth_rx_cap_nanoseconds     <= 30'b0;
            eth_rx_cap_sub_nanoseconds <= {SYS_DATA_W{1'b0}};
        end else if (eth_rx_capture) begin
            eth_rx_cap_seconds         <= seconds;
            eth_rx_cap_nanoseconds     <= nanoseconds;
            eth_rx_cap_sub_nanoseconds <= sub_nanoseconds;
        end
    end

    // -------------------------------------------------------------------------
    // Ethernet PTP TX capture registers (atomic snapshot)
    // Latched when the PTP event detector identifies a PTP frame on MII TX.
    // -------------------------------------------------------------------------
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            eth_tx_cap_seconds         <= 48'b0;
            eth_tx_cap_nanoseconds     <= 30'b0;
            eth_tx_cap_sub_nanoseconds <= {SYS_DATA_W{1'b0}};
        end else if (eth_tx_capture) begin
            eth_tx_cap_seconds         <= seconds;
            eth_tx_cap_nanoseconds     <= nanoseconds;
            eth_tx_cap_sub_nanoseconds <= sub_nanoseconds;
        end
    end

endmodule
