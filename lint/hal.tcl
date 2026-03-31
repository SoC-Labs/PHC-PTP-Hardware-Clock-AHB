// HAL rule configuration for PHC lint flow
//
// Waive rules that conflict with AHB/AMBA/APB naming conventions or are
// style-only and not relevant to design correctness.

// ── Naming convention waivers ─────────────────────────────────────
// AHB/APB signal names (hclk, hresetn, hsel, psel, etc.) are
// defined by the AMBA spec and cannot follow HAL's default suffixes.
-nocheck INPTNM
-nocheck OUTPNM
-nocheck CLKSNM
-nocheck RSTNAM
-nocheck MODLNM
-nocheck RGOPNM
-nocheck IDLENG
// Uppercase variable names — CMSDK IP uses ALL-CAPS ports (HCLK, HADDR, etc.)
-nocheck LCVARN

// ── Style waivers ─────────────────────────────────────────────────
// Numeric literals in port widths (e.g. [31:0]) are standard practice
-nocheck STYVAL
// Line length — 120 chars is acceptable for modern editors
-nocheck MAXLEN
// Per-port and per-signal comments are overkill for clear code
-nocheck COMIOP
-nocheck COMDEC
-nocheck COMEND
// Always-block comments — not required for well-structured code
-nocheck COMBLK
// Parameter base/width — defaults are fine for simple integer params
-nocheck PRMVAL
-nocheck PRMBSE
// Compiler directives (`ifdef/`endif) — used in CMSDK IP, acceptable
-nocheck CDWARN
-nocheck COMDIR
// Block labels — meaningful code structure over mandatory labelling
-nocheck NOBLKN
// Missing begin/end in single-statement if/always — acceptable style
-nocheck NBGEND
// Empty default case statements — intentional no-op for completeness
-nocheck EMPSTM
// Numeric suffix in identifiers (e.g. _r, _lo, _hi) — by design
-nocheck NUMSUF
// Separate line for each signal declaration — acceptable grouping
-nocheck SEPLIN

// ── Structural waivers ───────────────────────────────────────────
// Tied outputs are by design:
//   - pready=1, pslverr=0 (zero-wait-state APB slave)
-nocheck TIELOG
// Feedthrough paths are intentional:
//   - pwdata→register, register→prdata (APB regs)
-nocheck FDTHRU
// Mixed sync/async is expected with async active-low reset (resetn/hresetn)
-nocheck SYNASN
// Combinational paths crossing hierarchy — expected in a hierarchical
// design where combinational logic feeds registered logic across module
// boundaries (e.g. clock_core ↔ apb_regs)
-nocheck CBPAHI
// Combinational outputs at top level — APB protocols are comb by design
-nocheck TPOUNR
// Combinational (async) output ports — same reason
-nocheck SYNPRT
// Large operand arithmetic — inherent to 48-bit seconds + 30-bit ns counters
-nocheck LRGOPR
// Potential overflow — intentional wrapping for sub-nanosecond accumulator
-nocheck POIASG
// Multiple non-blocking assigns — set/clear pattern for self-clearing regs
-nocheck MULNBA
// Parameters in port expressions — localparam addresses
-nocheck PRMEXP
-nocheck IPRTEX
// Typedef not in package — module-local typedefs are acceptable
-nocheck TDOPKG
// Lowercase type names — SV convention for types
-nocheck UCCONN
// Clock/reset renamed across CMSDK hierarchy (hclk→HCLK, hresetn→HRESETn)
-nocheck DIFCLK
-nocheck DIFRST
// FF without synchronous reset — async reset is sufficient
-nocheck FFWNSR
// Unused port bits — APB paddr upper/lower bits only [5:2] decoded
-nocheck USEPRT
// Unconnected output naming — debug signals don't need _nc suffix
-nocheck UCOPNM
// Unconnected output ports — bridge outputs not used
-nocheck UNCONO
// Unread local registers — debug signal aliases for testbench visibility
-nocheck URDREG
// Glue logic at top level — expected for wiring
-nocheck ATLGLC
// CMSDK-specific warnings that leak through
-nocheck OLDALW
-nocheck LOGNEG
-nocheck LOGAND
-nocheck BOUINC
-nocheck MEMRNM
-nocheck MICAWS
-nocheck BBXSIG
