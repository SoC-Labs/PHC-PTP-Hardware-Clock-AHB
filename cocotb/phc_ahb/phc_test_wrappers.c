/*-----------------------------------------------------------------------------
 * PHC Test Wrappers — Export Inline Functions for ctypes
 *
 * When building the PHC driver as a host-native .so for cocotb testing,
 * the static inline functions in phc.h are not exported. This file
 * provides non-inline wrapper functions that ctypes can call.
 *
 * Also contains _Static_assert checks to verify struct layout matches
 * between host gcc and arm-none-eabi-gcc.
 *
 * Build: gcc -shared -fPIC -DHAL_TEST_MODE -O0 -include hal_io.h \
 *        -I../../src/sw phc_test_wrappers.c ../../src/sw/phc.c -o libphc_driver.so
 *---------------------------------------------------------------------------*/

#include "phc.h"
#include <stddef.h>

/* ── Struct Layout Assertions ────���──────────────────────────────────────── */

_Static_assert(sizeof(PHC_APB_REGS_TypeDef) == 0x0AC,
               "PHC_APB_REGS_TypeDef size mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, CTRL) == 0x000,
               "CTRL offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, STATUS) == 0x004,
               "STATUS offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, NS_INCR) == 0x008,
               "NS_INCR offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, NS_INCR_FRAC) == 0x00C,
               "NS_INCR_FRAC offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, SET_SECONDS_LO) == 0x010,
               "SET_SECONDS_LO offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, SET_NANOSECONDS) == 0x018,
               "SET_NANOSECONDS offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, INT_EN) == 0x01C,
               "INT_EN offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, CAP_SECONDS_LO) == 0x020,
               "CAP_SECONDS_LO offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, ALARM_CTRL) == 0x03C,
               "ALARM_CTRL offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, HW_CAP_SECONDS_LO) == 0x040,
               "HW_CAP_SECONDS_LO offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, ETH_RX_CAP_SECONDS_LO) == 0x060,
               "ETH_RX_CAP_SECONDS_LO offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, ETH_TX_CAP_SECONDS_LO) == 0x080,
               "ETH_TX_CAP_SECONDS_LO offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, SERVO_CTRL) == 0x0A0,
               "SERVO_CTRL offset mismatch");
_Static_assert(offsetof(PHC_APB_REGS_TypeDef, SERVO_STATUS) == 0x0A8,
               "SERVO_STATUS offset mismatch");

_Static_assert(sizeof(phc_t) == sizeof(void *),
               "phc_t handle size unexpected");
_Static_assert(sizeof(phc_timestamp_t) == 4 * sizeof(uint32_t),
               "phc_timestamp_t size mismatch");

/* ── 64-bit safe init wrapper ───────────────────────────────────────────
 *
 * phc_init() takes uint32_t base which truncates on 64-bit hosts.
 * This wrapper takes a proper pointer so ctypes can pass 64-bit addresses.
 * ----------------------------------------------------------------------- */

void phc_init_host(phc_t *phc, void *base_ptr)
{
    phc->regs = (PHC_APB_REGS_TypeDef *)base_ptr;
}

/* ── Exported Wrappers for static inline Functions ──────────────────────── */

void phc_enable_wrap(phc_t *phc)
{
    phc_enable(phc);
}

void phc_disable_wrap(phc_t *phc)
{
    phc_disable(phc);
}

uint32_t phc_is_running_wrap(phc_t *phc)
{
    return phc_is_running(phc);
}

void phc_capture_wrap(phc_t *phc)
{
    phc_capture(phc);
}

void phc_arm_alarm_wrap(phc_t *phc)
{
    phc_arm_alarm(phc);
}

void phc_disarm_alarm_wrap(phc_t *phc)
{
    phc_disarm_alarm(phc);
}

uint32_t phc_alarm_hit_wrap(phc_t *phc)
{
    return phc_alarm_hit(phc);
}

void phc_enable_pps_irq_wrap(phc_t *phc)
{
    phc_enable_pps_irq(phc);
}

void phc_enable_alarm_irq_wrap(phc_t *phc)
{
    phc_enable_alarm_irq(phc);
}

uint32_t phc_read_pps_wrap(phc_t *phc)
{
    return phc_read_pps(phc);
}

void phc_set_servo_source_wrap(phc_t *phc, uint32_t src)
{
    phc_set_servo_source(phc, src);
}

void phc_set_sync_interval_wrap(phc_t *phc, uint32_t interval_ns)
{
    phc_set_sync_interval(phc, interval_ns);
}
