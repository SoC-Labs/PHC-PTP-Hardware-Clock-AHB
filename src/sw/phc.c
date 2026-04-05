/*-----------------------------------------------------------------------------
 * SoCLabs PTP Hardware Clock (PHC) Driver — Implementation
 *
 * Bare-metal driver for the PHC IP. Targets ARM Cortex-M0.
 *
 * A joint work commissioned on behalf of SoC Labs, under Arm Academic
 * Access license.
 *
 * Contributors
 *   David Mapstone (d.a.mapstone@soton.ac.uk)
 *
 * Copyright 2026, SoC Labs (www.soclabs.org)
 *---------------------------------------------------------------------------*/

#include "phc.h"

/* ── Initialisation ─────────────────────────────────────────────────────── */

void phc_init(phc_t *phc, uint32_t base)
{
    phc->regs = (PHC_APB_REGS_TypeDef *)base;
}

/* ── Time Set ───────────────────────────────────────────────────────────── */

void phc_set_time(phc_t *phc, uint32_t sec_hi, uint32_t sec_lo, uint32_t ns)
{
    /* Load staging registers first, then trigger the atomic set */
    phc->regs->SET_SECONDS_LO  = sec_lo;
    phc->regs->SET_SECONDS_HI  = sec_hi;
    phc->regs->SET_NANOSECONDS = ns;
    phc->regs->CTRL |= PHC_CTRL_SET_TIME_Msk;
}

/* ── Increment Configuration ────────────────────────────────────────────── */

void phc_set_increment(phc_t *phc, uint32_t ns_incr, uint32_t ns_frac)
{
    phc->regs->NS_INCR      = ns_incr;
    phc->regs->NS_INCR_FRAC = ns_frac;
}

/* ── Capture Reads ──────────────────────────────────────────────────────── */

void phc_read_capture(phc_t *phc, phc_timestamp_t *ts)
{
    ts->seconds_lo  = phc->regs->CAP_SECONDS_LO;
    ts->seconds_hi  = phc->regs->CAP_SECONDS_HI;
    ts->nanoseconds = phc->regs->CAP_NANOSECONDS;
    ts->ns_frac     = phc->regs->CAP_NS_FRAC;
}

void phc_read_hw_capture(phc_t *phc, phc_timestamp_t *ts)
{
    ts->seconds_lo  = phc->regs->HW_CAP_SECONDS_LO;
    ts->seconds_hi  = phc->regs->HW_CAP_SECONDS_HI;
    ts->nanoseconds = phc->regs->HW_CAP_NANOSECONDS;
    ts->ns_frac     = phc->regs->HW_CAP_NS_FRAC;
}

void phc_read_eth_rx_capture(phc_t *phc, phc_timestamp_t *ts)
{
    ts->seconds_lo  = phc->regs->ETH_RX_CAP_SECONDS_LO;
    ts->seconds_hi  = phc->regs->ETH_RX_CAP_SECONDS_HI;
    ts->nanoseconds = phc->regs->ETH_RX_CAP_NANOSECONDS;
    ts->ns_frac     = phc->regs->ETH_RX_CAP_NS_FRAC;
}

void phc_read_eth_tx_capture(phc_t *phc, phc_timestamp_t *ts)
{
    ts->seconds_lo  = phc->regs->ETH_TX_CAP_SECONDS_LO;
    ts->seconds_hi  = phc->regs->ETH_TX_CAP_SECONDS_HI;
    ts->nanoseconds = phc->regs->ETH_TX_CAP_NANOSECONDS;
    ts->ns_frac     = phc->regs->ETH_TX_CAP_NS_FRAC;
}

/* ── Alarm ──────────────────────────────────────────────────────────────── */

void phc_set_alarm(phc_t *phc, uint32_t sec_hi, uint32_t sec_lo,
                    uint32_t ns, uint32_t auto_disarm)
{
    phc->regs->ALARM_SECONDS_LO  = sec_lo;
    phc->regs->ALARM_SECONDS_HI  = sec_hi;
    phc->regs->ALARM_NANOSECONDS = ns;
    phc->regs->ALARM_CTRL = PHC_ALARM_CTRL_ARM_Msk
                           | (auto_disarm ? PHC_ALARM_CTRL_AUTO_DISARM_Msk : 0U);
}

/* ── Weak IRQ Handler Stubs ─────────────────────────────────────────────── */

__attribute__((weak)) void PHC_PPS_IRQHandler(void)
{
    /* Default: no-op. Override in application code. */
}

__attribute__((weak)) void PHC_Alarm_IRQHandler(void)
{
    /* Default: no-op. Override in application code. */
}
