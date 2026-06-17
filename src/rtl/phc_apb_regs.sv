//-----------------------------------------------------------------------------
// SoCLabs PTP Hardware Clock — APB Register Interface
// - APB slave register block for configuration, status, time capture,
//   and alarm control for the PTP hardware clock.
//
// A joint work commissioned on behalf of SoC Labs, under Arm Academic Access license.
//
// Contributors
//
// David Mapstone (d.a.mapstone@soton.ac.uk)
//
// Copyright 2026, SoC Labs (www.soclabs.org)
//-----------------------------------------------------------------------------

module phc_apb_regs #(
    parameter SYS_DATA_W = 32,
    parameter APB_ADDR_W = 12,
    parameter [7:0] DEFAULT_NS_INCR = 8'd4      // 4 ns for 250 MHz
)(
    // Clock and Reset
    input  logic                    clk,
    input  logic                    resetn,

    // APB Slave Interface
    input  logic                    psel,
    input  logic                    penable,
    input  logic                    pwrite,
    // hal lint_off USEPRT
    input  logic   [APB_ADDR_W-1:0] paddr,       // Only paddr[5:2] decoded
    // hal lint_on USEPRT
    input  logic   [SYS_DATA_W-1:0] pwdata,
    output logic   [SYS_DATA_W-1:0] prdata,
    output logic                    pready,
    output logic                    pslverr,

    // Hardware capture input (directly from external source, e.g. TideLink PTP)
    input  logic                    hw_capture,

    // Clock core control outputs
    output logic                    ctrl_enable,
    output logic                    ctrl_set_time,   // Self-clearing pulse
    output logic                    ctrl_capture,    // Self-clearing pulse

    // Increment configuration outputs (to clock core)
    output logic              [7:0] ns_incr,
    output logic [SYS_DATA_W-1:0]   ns_incr_frac,

    // Time set outputs (to clock core)
    output logic             [47:0] set_seconds,
    output logic             [29:0] set_nanoseconds,

    // Current time inputs (from clock core)
    input  logic             [47:0] seconds,
    input  logic             [29:0] nanoseconds,
    input  logic [SYS_DATA_W-1:0]   sub_nanoseconds,

    // Run-state input (from clock core, bug R5): true run state of the counter,
    // not the latched CTRL.enable request. Sourced into STATUS[0].
    input  logic                    running,

    // Captured time inputs (from clock core)
    input  logic             [47:0] cap_seconds,
    input  logic             [29:0] cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   cap_sub_nanoseconds,

    // Hardware-captured time inputs (from clock core, hw_capture bank)
    input  logic             [47:0] hw_cap_seconds,
    input  logic             [29:0] hw_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   hw_cap_sub_nanoseconds,

    // Ethernet PTP capture inputs (directly from external source)
    input  logic                    eth_rx_capture,
    input  logic                    eth_tx_capture,

    // Ethernet PTP RX captured time inputs (from clock core)
    input  logic             [47:0] eth_rx_cap_seconds,
    input  logic             [29:0] eth_rx_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   eth_rx_cap_sub_nanoseconds,

    // Ethernet PTP TX captured time inputs (from clock core)
    input  logic             [47:0] eth_tx_cap_seconds,
    input  logic             [29:0] eth_tx_cap_nanoseconds,
    input  logic [SYS_DATA_W-1:0]   eth_tx_cap_sub_nanoseconds,

    // PPS input (from clock core)
    input  logic                    pps,

    // Alarm match output
    output logic                    alarm_hit,

    // IRQ outputs
    output logic                    pps_irq,
    output logic                    alarm_irq,

    // Servo configuration outputs (to servo mux and ha1588_servo)
    output logic                    servo_src_sel,       // 0=external, 1=ha1588
    output logic                    ha1588_servo_en,     // Enable ha1588 servo
    output logic             [29:0] sync_interval,       // Sync interval in nanoseconds

    // Servo status inputs (from ha1588_servo)
    input  logic                    servo_locked,
    input  logic                    servo_phase_step_active
);

    // -------------------------------------------------------------------------
    // APB Register Map
    // -------------------------------------------------------------------------
    // Region 0 (paddr[5]=0): Core Configuration
    //   0x000: CTRL             (RW) - [0]=EN, [1]=SET_TIME (W1S, self-clr), [2]=CAPTURE (W1S, self-clr)
    //   0x004: STATUS           (RO) - [0]=running, [1]=pps, [2]=alarm_hit
    //   0x008: NS_INCR          (RW) - Nanosecond increment per cycle [7:0]
    //   0x00C: NS_INCR_FRAC     (RW) - Sub-nanosecond fractional increment [31:0]
    //   0x010: SET_SECONDS_LO   (RW) - Seconds to load [31:0]
    //   0x014: SET_SECONDS_HI   (RW) - Seconds to load [47:32]
    //   0x018: SET_NANOSECONDS  (RW) - Nanoseconds to load [29:0]
    //   0x01C: INT_EN           (RW) - [0]=PPS IRQ en, [1]=ALARM IRQ en
    //
    // Region 1 (paddr[5]=1): Capture and Alarm
    //   0x020: CAP_SECONDS_LO   (RO) - Captured seconds [31:0]
    //   0x024: CAP_SECONDS_HI   (RO) - Captured seconds [47:32]
    //   0x028: CAP_NANOSECONDS  (RO) - Captured nanoseconds [29:0]
    //   0x02C: CAP_NS_FRAC      (RO) - Captured sub-nanoseconds [31:0]
    //   0x030: ALARM_SECONDS_LO (RW) - Alarm seconds [31:0]
    //   0x034: ALARM_SECONDS_HI (RW) - Alarm seconds [47:32]
    //   0x038: ALARM_NANOSECONDS(RW) - Alarm nanoseconds [29:0]
    //   0x03C: ALARM_CTRL       (RW) - [0]=ARM, [1]=AUTO_DISARM
    //
    // Region 2 (paddr[7:5]=010): Hardware Capture Registers
    //   0x040: HW_CAP_SECONDS_LO   (RO) - HW-captured seconds [31:0]
    //   0x044: HW_CAP_SECONDS_HI   (RO) - HW-captured seconds [47:32]
    //   0x048: HW_CAP_NANOSECONDS  (RO) - HW-captured nanoseconds [29:0]
    //   0x04C: HW_CAP_NS_FRAC      (RO) - HW-captured sub-nanoseconds [31:0]
    //
    // Region 3 (paddr[7:5]=011): Ethernet PTP RX Capture Registers
    //   0x060: ETH_RX_CAP_SECONDS_LO   (RO) - ETH RX captured seconds [31:0]
    //   0x064: ETH_RX_CAP_SECONDS_HI   (RO) - ETH RX captured seconds [47:32]
    //   0x068: ETH_RX_CAP_NANOSECONDS  (RO) - ETH RX captured nanoseconds [29:0]
    //   0x06C: ETH_RX_CAP_NS_FRAC      (RO) - ETH RX captured sub-nanoseconds [31:0]
    //
    // Region 4 (paddr[7:5]=100): Ethernet PTP TX Capture Registers
    //   0x080: ETH_TX_CAP_SECONDS_LO   (RO) - ETH TX captured seconds [31:0]
    //   0x084: ETH_TX_CAP_SECONDS_HI   (RO) - ETH TX captured seconds [47:32]
    //   0x088: ETH_TX_CAP_NANOSECONDS  (RO) - ETH TX captured nanoseconds [29:0]
    //   0x08C: ETH_TX_CAP_NS_FRAC      (RO) - ETH TX captured sub-nanoseconds [31:0]
    //
    // Region 5 (paddr[7:5]=101): Servo Configuration
    //   0x0A0: SERVO_CTRL       (RW) - [0]=SRC_SEL (0=external,1=ha1588), [1]=HA1588_SERVO_EN
    //   0x0A4: SYNC_INTERVAL    (RW) - Sync interval in nanoseconds [29:0] (default ~1Hz)
    //   0x0A8: SERVO_STATUS     (RO) - [0]=LOCKED, [1]=PHASE_STEP_ACTIVE
    // -------------------------------------------------------------------------

    // APB decode — 3-bit region select (backward compatible: regions 0-2 unchanged)
    wire [2:0] apb_region = paddr[7:5];
    wire apb_write  = psel && penable && pwrite;
    wire apb_read   = psel && penable && !pwrite;

    // ── Region 0: Configuration Registers ───────────────────────────────────

    // CTRL register (0x000)
    logic ctrl_enable_r;
    logic ctrl_set_time_r;
    logic ctrl_capture_r;

    assign ctrl_enable  = ctrl_enable_r;
    assign ctrl_set_time = ctrl_set_time_r;
    assign ctrl_capture  = ctrl_capture_r;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            ctrl_enable_r   <= 1'b0;
            ctrl_set_time_r <= 1'b0;
            ctrl_capture_r  <= 1'b0;
        end else begin
            // Self-clearing pulses: assert for one cycle only
            ctrl_set_time_r <= 1'b0;
            ctrl_capture_r  <= 1'b0;

            if (apb_write && (apb_region == 3'b000) && paddr[4:2] == 3'h0) begin
                ctrl_enable_r <= pwdata[0];
                if (pwdata[1]) ctrl_set_time_r <= 1'b1;
                if (pwdata[2]) ctrl_capture_r  <= 1'b1;
            end
        end
    end

    // NS_INCR register (0x008)
    logic [7:0] ns_incr_r;
    assign ns_incr = ns_incr_r;

    // NS_INCR_FRAC register (0x00C)
    logic [SYS_DATA_W-1:0] ns_incr_frac_r;
    assign ns_incr_frac = ns_incr_frac_r;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            ns_incr_r      <= DEFAULT_NS_INCR;
            ns_incr_frac_r <= {SYS_DATA_W{1'b0}};
        end else if (apb_write && (apb_region == 3'b000)) begin
            case (paddr[4:2])
                3'h2: ns_incr_r      <= pwdata[7:0];
                3'h3: ns_incr_frac_r <= pwdata;
                default: ;
            endcase
        end
    end

    // SET_SECONDS / SET_NANOSECONDS registers (0x010–0x018)
    logic [SYS_DATA_W-1:0] set_seconds_lo_r;
    logic [15:0]            set_seconds_hi_r;
    logic [29:0]            set_nanoseconds_r;

    assign set_seconds     = {set_seconds_hi_r, set_seconds_lo_r};
    assign set_nanoseconds = set_nanoseconds_r;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            set_seconds_lo_r  <= {SYS_DATA_W{1'b0}};
            set_seconds_hi_r  <= 16'b0;
            set_nanoseconds_r <= 30'b0;
        end else if (apb_write && (apb_region == 3'b000)) begin
            case (paddr[4:2])
                3'h4: set_seconds_lo_r  <= pwdata;
                3'h5: set_seconds_hi_r  <= pwdata[15:0];
                3'h6: set_nanoseconds_r <= pwdata[29:0];
                default: ;
            endcase
        end
    end

    // INT_EN register (0x01C)
    logic int_en_pps;
    logic int_en_alarm;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            int_en_pps   <= 1'b0;
            int_en_alarm <= 1'b0;
        end else if (apb_write && (apb_region == 3'b000) && paddr[4:2] == 3'h7) begin
            int_en_pps   <= pwdata[0];
            int_en_alarm <= pwdata[1];
        end
    end

    // ── Region 1: Alarm Registers ───────────────────────────────────────────

    logic [SYS_DATA_W-1:0] alarm_seconds_lo_r;
    logic [15:0]            alarm_seconds_hi_r;
    logic [29:0]            alarm_nanoseconds_r;
    logic                   alarm_arm_r;
    logic                   alarm_auto_disarm_r;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            alarm_seconds_lo_r  <= {SYS_DATA_W{1'b0}};
            alarm_seconds_hi_r  <= 16'b0;
            alarm_nanoseconds_r <= 30'b0;
            alarm_arm_r         <= 1'b0;
            alarm_auto_disarm_r <= 1'b0;
        end else begin
            // Auto-disarm on alarm hit
            if (alarm_hit && alarm_auto_disarm_r)
                alarm_arm_r <= 1'b0;

            if (apb_write && (apb_region == 3'b001)) begin
                case (paddr[4:2])
                    3'h4: alarm_seconds_lo_r  <= pwdata;
                    3'h5: alarm_seconds_hi_r  <= pwdata[15:0];
                    3'h6: alarm_nanoseconds_r <= pwdata[29:0];
                    3'h7: begin
                        alarm_arm_r         <= pwdata[0];
                        alarm_auto_disarm_r <= pwdata[1];
                    end
                    default: ;
                endcase
            end
        end
    end

    // ── Region 5: Servo Configuration Registers ───────────────────────────

    logic servo_src_sel_r;
    logic ha1588_servo_en_r;
    logic [29:0] sync_interval_r;

    assign servo_src_sel   = servo_src_sel_r;
    assign ha1588_servo_en = ha1588_servo_en_r;
    assign sync_interval   = sync_interval_r;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            servo_src_sel_r   <= 1'b0;
            ha1588_servo_en_r <= 1'b0;
            sync_interval_r   <= 30'd999_999_999;
        end else if (apb_write && (apb_region == 3'b101)) begin
            case (paddr[4:2])
                3'h0: begin
                    servo_src_sel_r   <= pwdata[0];
                    ha1588_servo_en_r <= pwdata[1];
                end
                3'h1: sync_interval_r <= pwdata[29:0];
                default: ;
            endcase
        end
    end

    // ── Alarm comparison ────────────────────────────────────────────────────

    wire [47:0] alarm_seconds = {alarm_seconds_hi_r, alarm_seconds_lo_r};

    assign alarm_hit = alarm_arm_r &&
                       (seconds == alarm_seconds) &&
                       (nanoseconds >= alarm_nanoseconds_r);

    // ── PPS sticky status ───────────────────────────────────────────────────

    logic pps_sticky;

    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            pps_sticky <= 1'b0;
        end else if (pps) begin
            pps_sticky <= 1'b1;
        end else if (apb_read && paddr[7:5] == 3'b000 && paddr[4:2] == 3'h1) begin
            // Clear on read of STATUS register
            pps_sticky <= 1'b0;
        end
    end

    // ── Alarm IRQ pending (Bug R1 fix) ──────────────────────────────────────
    // alarm_hit is a held LEVEL (~1 second wide). Driving the NVIC line straight
    // off it (alarm_irq = alarm_hit & en) means an ISR cannot clear the IRQ
    // without disarming (ARM=0): clearing NVIC-pending immediately re-pends from
    // the level, tail-chaining the ISR for ~1 s (a software live-lock). Latch
    // the alarm_hit RISING EDGE into a pending bit and let the ISR W1C-ack it by
    // writing STATUS[2] (the alarm_hit status bit). The NVIC line then deasserts
    // on ack; the next armed match re-arms on its own new edge. AUTO_DISARM is
    // unaffected (it drops alarm_arm_r, which also clears the pending bit here).
    logic alarm_hit_q;
    logic alarm_irq_pending_r;
    always_ff @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            alarm_hit_q         <= 1'b0;
            alarm_irq_pending_r <= 1'b0;
        end else begin
            alarm_hit_q <= alarm_hit;
            if (alarm_hit & ~alarm_hit_q)
                alarm_irq_pending_r <= 1'b1;                  // latch the rising edge
            else if (apb_write && (apb_region == 3'b000) &&
                     paddr[4:2] == 3'h1 && pwdata[2])
                alarm_irq_pending_r <= 1'b0;                  // W1C ack via STATUS[2]
            if (!alarm_arm_r)
                alarm_irq_pending_r <= 1'b0;                  // disarm clears pending
        end
    end

    // ── IRQ outputs ─────────────────────────────────────────────────────────

    assign pps_irq   = pps_sticky & int_en_pps;
    assign alarm_irq = alarm_irq_pending_r & int_en_alarm;

    // ── APB Read Mux ────────────────────────────────────────────────────────

    always_comb begin
        prdata = '0;
        case (apb_region)
            3'b000: begin // Region 0: Configuration
                case (paddr[4:2])
                    3'h0:    prdata = {{(SYS_DATA_W-3){1'b0}}, 1'b0, 1'b0, ctrl_enable_r};
                    3'h1:    prdata = {{(SYS_DATA_W-3){1'b0}}, alarm_hit, pps_sticky, running}; // STATUS[0]=running (R5: true core run-state, not CTRL.enable request)
                    3'h2:    prdata = {{(SYS_DATA_W-8){1'b0}}, ns_incr_r};
                    3'h3:    prdata = ns_incr_frac_r;
                    3'h4:    prdata = set_seconds_lo_r;
                    3'h5:    prdata = {{(SYS_DATA_W-16){1'b0}}, set_seconds_hi_r};
                    3'h6:    prdata = {{(SYS_DATA_W-30){1'b0}}, set_nanoseconds_r};
                    3'h7:    prdata = {{(SYS_DATA_W-2){1'b0}}, int_en_alarm, int_en_pps};
                    default: ;
                endcase
            end
            3'b001: begin // Region 1: Software Capture and Alarm
                case (paddr[4:2])
                    3'h0:    prdata = cap_seconds[31:0];
                    3'h1:    prdata = {{(SYS_DATA_W-16){1'b0}}, cap_seconds[47:32]};
                    3'h2:    prdata = {{(SYS_DATA_W-30){1'b0}}, cap_nanoseconds};
                    3'h3:    prdata = cap_sub_nanoseconds;
                    3'h4:    prdata = alarm_seconds_lo_r;
                    3'h5:    prdata = {{(SYS_DATA_W-16){1'b0}}, alarm_seconds_hi_r};
                    3'h6:    prdata = {{(SYS_DATA_W-30){1'b0}}, alarm_nanoseconds_r};
                    3'h7:    prdata = {{(SYS_DATA_W-2){1'b0}}, alarm_auto_disarm_r, alarm_arm_r};
                    default: ;
                endcase
            end
            3'b010: begin // Region 2: Hardware Capture Registers
                case (paddr[4:2])
                    3'h0:    prdata = hw_cap_seconds[31:0];
                    3'h1:    prdata = {{(SYS_DATA_W-16){1'b0}}, hw_cap_seconds[47:32]};
                    3'h2:    prdata = {{(SYS_DATA_W-30){1'b0}}, hw_cap_nanoseconds};
                    3'h3:    prdata = hw_cap_sub_nanoseconds;
                    default: ;
                endcase
            end
            3'b011: begin // Region 3: Ethernet PTP RX Capture Registers
                case (paddr[4:2])
                    3'h0:    prdata = eth_rx_cap_seconds[31:0];
                    3'h1:    prdata = {{(SYS_DATA_W-16){1'b0}}, eth_rx_cap_seconds[47:32]};
                    3'h2:    prdata = {{(SYS_DATA_W-30){1'b0}}, eth_rx_cap_nanoseconds};
                    3'h3:    prdata = eth_rx_cap_sub_nanoseconds;
                    default: ;
                endcase
            end
            3'b100: begin // Region 4: Ethernet PTP TX Capture Registers
                case (paddr[4:2])
                    3'h0:    prdata = eth_tx_cap_seconds[31:0];
                    3'h1:    prdata = {{(SYS_DATA_W-16){1'b0}}, eth_tx_cap_seconds[47:32]};
                    3'h2:    prdata = {{(SYS_DATA_W-30){1'b0}}, eth_tx_cap_nanoseconds};
                    3'h3:    prdata = eth_tx_cap_sub_nanoseconds;
                    default: ;
                endcase
            end
            3'b101: begin // Region 5: Servo Configuration
                case (paddr[4:2])
                    3'h0:    prdata = {{(SYS_DATA_W-2){1'b0}}, ha1588_servo_en_r, servo_src_sel_r};
                    3'h1:    prdata = {{(SYS_DATA_W-30){1'b0}}, sync_interval_r};
                    3'h2:    prdata = {{(SYS_DATA_W-2){1'b0}}, servo_phase_step_active, servo_locked};
                    default: ;
                endcase
            end
            default: ;
        endcase
    end

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

endmodule
