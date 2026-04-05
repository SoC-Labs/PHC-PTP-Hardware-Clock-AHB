/*-----------------------------------------------------------------------------
 * SoCLabs PTP Hardware Clock (PHC) Driver — Header
 *
 * CMSIS-style bare-metal driver for the PHC IP. Register structs and bit
 * definitions are auto-generated from SystemRDL via phc_apb_regs.generated.h.
 *
 * Target: ARM Cortex-M0 (word-aligned access only, no OS)
 *
 * A joint work commissioned on behalf of SoC Labs, under Arm Academic
 * Access license.
 *
 * Contributors
 *   David Mapstone (d.a.mapstone@soton.ac.uk)
 *
 * Copyright 2026, SoC Labs (www.soclabs.org)
 *---------------------------------------------------------------------------*/

#ifndef PHC_H
#define PHC_H

#include "phc_apb_regs.generated.h"  /* PHC_APB_REGS_TypeDef + bit defs */

#ifdef __cplusplus
extern "C" {
#endif

/* ── Convenience aliases for generated bit definitions ──────────────────── */

#define PHC_CTRL_EN_Pos          PHC_APB_REGS_CTRL_EN_Pos
#define PHC_CTRL_EN_Msk          PHC_APB_REGS_CTRL_EN_Msk
#define PHC_CTRL_SET_TIME_Pos    PHC_APB_REGS_CTRL_SET_TIME_Pos
#define PHC_CTRL_SET_TIME_Msk    PHC_APB_REGS_CTRL_SET_TIME_Msk
#define PHC_CTRL_CAPTURE_Pos     PHC_APB_REGS_CTRL_CAPTURE_Pos
#define PHC_CTRL_CAPTURE_Msk     PHC_APB_REGS_CTRL_CAPTURE_Msk

#define PHC_STATUS_RUNNING_Pos   PHC_APB_REGS_STATUS_RUNNING_Pos
#define PHC_STATUS_RUNNING_Msk   PHC_APB_REGS_STATUS_RUNNING_Msk
#define PHC_STATUS_PPS_Pos       PHC_APB_REGS_STATUS_PPS_Pos
#define PHC_STATUS_PPS_Msk       PHC_APB_REGS_STATUS_PPS_Msk
#define PHC_STATUS_ALARM_HIT_Pos PHC_APB_REGS_STATUS_ALARM_HIT_Pos
#define PHC_STATUS_ALARM_HIT_Msk PHC_APB_REGS_STATUS_ALARM_HIT_Msk

#define PHC_INT_EN_PPS_Pos       PHC_APB_REGS_INT_EN_PPS_IRQ_EN_Pos
#define PHC_INT_EN_PPS_Msk       PHC_APB_REGS_INT_EN_PPS_IRQ_EN_Msk
#define PHC_INT_EN_ALARM_Pos     PHC_APB_REGS_INT_EN_ALARM_IRQ_EN_Pos
#define PHC_INT_EN_ALARM_Msk     PHC_APB_REGS_INT_EN_ALARM_IRQ_EN_Msk

#define PHC_ALARM_CTRL_ARM_Pos        PHC_APB_REGS_ALARM_CTRL_ARM_Pos
#define PHC_ALARM_CTRL_ARM_Msk        PHC_APB_REGS_ALARM_CTRL_ARM_Msk
#define PHC_ALARM_CTRL_AUTO_DISARM_Pos PHC_APB_REGS_ALARM_CTRL_AUTO_DISARM_Pos
#define PHC_ALARM_CTRL_AUTO_DISARM_Msk PHC_APB_REGS_ALARM_CTRL_AUTO_DISARM_Msk

/* ── Timestamp struct ───────────────────────────────────────────────────── */

typedef struct {
    uint32_t seconds_hi;   /* Upper 16 bits of 48-bit seconds  */
    uint32_t seconds_lo;   /* Lower 32 bits of 48-bit seconds  */
    uint32_t nanoseconds;  /* 30-bit nanoseconds (0-999999999) */
    uint32_t ns_frac;      /* 32-bit sub-nanosecond fraction   */
} phc_timestamp_t;

/* ── Driver handle ──────────────────────────────────────────────────────── */

typedef struct {
    PHC_APB_REGS_TypeDef *regs;  /* Register base pointer */
} phc_t;

/* ── Initialisation ─────────────────────────────────────────────────────── */

/**
 * Initialise a PHC driver handle.
 *
 * @param phc   Pointer to caller-allocated phc_t.
 * @param base  Physical base address of the PHC APB slave.
 */
void phc_init(phc_t *phc, uint32_t base);

/* ── Clock Control ──────────────────────────────────────────────────────── */

/** Enable the clock counter. */
static inline void phc_enable(phc_t *phc)
{
    phc->regs->CTRL |= PHC_CTRL_EN_Msk;
}

/** Disable the clock counter (freezes time). */
static inline void phc_disable(phc_t *phc)
{
    phc->regs->CTRL &= ~PHC_CTRL_EN_Msk;
}

/** Return non-zero if the clock is running. */
static inline uint32_t phc_is_running(phc_t *phc)
{
    return phc->regs->STATUS & PHC_STATUS_RUNNING_Msk;
}

/* ── Time Set ───────────────────────────────────────────────────────────── */

/**
 * Atomically load a new time into the clock counter.
 *
 * @param phc     Driver handle.
 * @param sec_hi  Upper 16 bits of seconds.
 * @param sec_lo  Lower 32 bits of seconds.
 * @param ns      Nanoseconds (0-999999999).
 */
void phc_set_time(phc_t *phc, uint32_t sec_hi, uint32_t sec_lo, uint32_t ns);

/* ── Increment Configuration ────────────────────────────────────────────── */

/**
 * Set the per-cycle nanosecond increment.
 *
 * @param phc       Driver handle.
 * @param ns_incr   Integer nanoseconds per cycle (e.g. 4 for 250 MHz).
 * @param ns_frac   Fractional sub-nanosecond increment (32-bit).
 */
void phc_set_increment(phc_t *phc, uint32_t ns_incr, uint32_t ns_frac);

/* ── Software Capture ───────────────────────────────────────────────────── */

/** Trigger a software time capture into CAP_* registers. */
static inline void phc_capture(phc_t *phc)
{
    phc->regs->CTRL |= PHC_CTRL_CAPTURE_Msk;
}

/**
 * Read the software-captured timestamp.
 *
 * @param phc  Driver handle.
 * @param ts   Output timestamp struct.
 */
void phc_read_capture(phc_t *phc, phc_timestamp_t *ts);

/* ── Hardware Capture (TideLink PTP) ────────────────────────────────────── */

/**
 * Read the hardware-captured timestamp (from hw_capture input).
 *
 * @param phc  Driver handle.
 * @param ts   Output timestamp struct.
 */
void phc_read_hw_capture(phc_t *phc, phc_timestamp_t *ts);

/* ── Ethernet PTP Captures ──────────────────────────────────────────────── */

/** Read the Ethernet RX PTP captured timestamp. */
void phc_read_eth_rx_capture(phc_t *phc, phc_timestamp_t *ts);

/** Read the Ethernet TX PTP captured timestamp. */
void phc_read_eth_tx_capture(phc_t *phc, phc_timestamp_t *ts);

/* ── Alarm ──────────────────────────────────────────────────────────────── */

/**
 * Configure and arm the alarm.
 *
 * @param phc          Driver handle.
 * @param sec_hi       Alarm seconds upper 16 bits.
 * @param sec_lo       Alarm seconds lower 32 bits.
 * @param ns           Alarm nanoseconds.
 * @param auto_disarm  If non-zero, alarm auto-disarms after firing.
 */
void phc_set_alarm(phc_t *phc, uint32_t sec_hi, uint32_t sec_lo,
                    uint32_t ns, uint32_t auto_disarm);

/** Arm the alarm comparator. */
static inline void phc_arm_alarm(phc_t *phc)
{
    phc->regs->ALARM_CTRL |= PHC_ALARM_CTRL_ARM_Msk;
}

/** Disarm the alarm comparator. */
static inline void phc_disarm_alarm(phc_t *phc)
{
    phc->regs->ALARM_CTRL &= ~PHC_ALARM_CTRL_ARM_Msk;
}

/** Return non-zero if the alarm has fired. */
static inline uint32_t phc_alarm_hit(phc_t *phc)
{
    return phc->regs->STATUS & PHC_STATUS_ALARM_HIT_Msk;
}

/* ── Interrupts ─────────────────────────────────────────────────────────── */

/** Enable the PPS interrupt. */
static inline void phc_enable_pps_irq(phc_t *phc)
{
    phc->regs->INT_EN |= PHC_INT_EN_PPS_Msk;
}

/** Enable the alarm interrupt. */
static inline void phc_enable_alarm_irq(phc_t *phc)
{
    phc->regs->INT_EN |= PHC_INT_EN_ALARM_Msk;
}

/** Read and clear the PPS sticky flag (clear-on-read). */
static inline uint32_t phc_read_pps(phc_t *phc)
{
    return phc->regs->STATUS & PHC_STATUS_PPS_Msk;
}

/* ── Servo Configuration ────────────────────────────────────────────────── */

/** Select servo source (0 = TideLink PTP, 1 = HA1588). */
static inline void phc_set_servo_source(phc_t *phc, uint32_t src)
{
    phc->regs->SERVO_CTRL = (phc->regs->SERVO_CTRL & ~0x1U) | (src & 0x1U);
}

/** Set the sync interval in nanoseconds. */
static inline void phc_set_sync_interval(phc_t *phc, uint32_t interval_ns)
{
    phc->regs->SYNC_INTERVAL = interval_ns;
}

/* ── IRQ Handler Stubs (weak, user-overridable) ─────────────────────────── */

void PHC_PPS_IRQHandler(void);
void PHC_Alarm_IRQHandler(void);

#ifdef __cplusplus
}
#endif

#endif /* PHC_H */
