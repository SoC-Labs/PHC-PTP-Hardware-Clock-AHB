/*-----------------------------------------------------------------------------
 * Auto-generated from SystemRDL — do not edit
 *
 * Source addrmap: phc_apb_regs
 * Generator:     scripts/rdl2c.py
 *-----------------------------------------------------------------------------*/

#ifndef PHC_APB_REGS_GENERATED_H
#define PHC_APB_REGS_GENERATED_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* CMSIS-style access qualifiers */
#ifndef __IO
#define __IO volatile
#endif
#ifndef __I
#define __I  volatile const
#endif
#ifndef __O
#define __O  volatile
#endif

/* ========================================================================= */
/* Register Offsets
 * ========================================================================= */

#define PHC_APB_REGS_CTRL_OFFSET  0x000U
#define PHC_APB_REGS_STATUS_OFFSET  0x004U
#define PHC_APB_REGS_NS_INCR_OFFSET  0x008U
#define PHC_APB_REGS_NS_INCR_FRAC_OFFSET  0x00CU
#define PHC_APB_REGS_SET_SECONDS_LO_OFFSET  0x010U
#define PHC_APB_REGS_SET_SECONDS_HI_OFFSET  0x014U
#define PHC_APB_REGS_SET_NANOSECONDS_OFFSET  0x018U
#define PHC_APB_REGS_INT_EN_OFFSET  0x01CU
#define PHC_APB_REGS_CAP_SECONDS_LO_OFFSET  0x020U
#define PHC_APB_REGS_CAP_SECONDS_HI_OFFSET  0x024U
#define PHC_APB_REGS_CAP_NANOSECONDS_OFFSET  0x028U
#define PHC_APB_REGS_CAP_NS_FRAC_OFFSET  0x02CU
#define PHC_APB_REGS_ALARM_SECONDS_LO_OFFSET  0x030U
#define PHC_APB_REGS_ALARM_SECONDS_HI_OFFSET  0x034U
#define PHC_APB_REGS_ALARM_NANOSECONDS_OFFSET  0x038U
#define PHC_APB_REGS_ALARM_CTRL_OFFSET  0x03CU
#define PHC_APB_REGS_HW_CAP_SECONDS_LO_OFFSET  0x040U
#define PHC_APB_REGS_HW_CAP_SECONDS_HI_OFFSET  0x044U
#define PHC_APB_REGS_HW_CAP_NANOSECONDS_OFFSET  0x048U
#define PHC_APB_REGS_HW_CAP_NS_FRAC_OFFSET  0x04CU
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_LO_OFFSET  0x060U
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_HI_OFFSET  0x064U
#define PHC_APB_REGS_ETH_RX_CAP_NANOSECONDS_OFFSET  0x068U
#define PHC_APB_REGS_ETH_RX_CAP_NS_FRAC_OFFSET  0x06CU
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_LO_OFFSET  0x080U
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_HI_OFFSET  0x084U
#define PHC_APB_REGS_ETH_TX_CAP_NANOSECONDS_OFFSET  0x088U
#define PHC_APB_REGS_ETH_TX_CAP_NS_FRAC_OFFSET  0x08CU
#define PHC_APB_REGS_SERVO_CTRL_OFFSET  0x0A0U
#define PHC_APB_REGS_SYNC_INTERVAL_OFFSET  0x0A4U
#define PHC_APB_REGS_SERVO_STATUS_OFFSET  0x0A8U

/* ───────────────────────────────────────────────────────────────────────── */
/* CTRL (0x000) — Clock control register.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_CTRL_EN_Pos    0U
#define PHC_APB_REGS_CTRL_EN_Msk    (0x1UL)

#define PHC_APB_REGS_CTRL_SET_TIME_Pos    1U
#define PHC_APB_REGS_CTRL_SET_TIME_Msk    (0x2UL)

#define PHC_APB_REGS_CTRL_CAPTURE_Pos    2U
#define PHC_APB_REGS_CTRL_CAPTURE_Msk    (0x4UL)

/* ───────────────────────────────────────────────────────────────────────── */
/* STATUS (0x004) — Clock status register (read-only). PPS bit is clear-on-read.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_STATUS_RUNNING_Pos    0U
#define PHC_APB_REGS_STATUS_RUNNING_Msk    (0x1UL)

#define PHC_APB_REGS_STATUS_PPS_Pos    1U
#define PHC_APB_REGS_STATUS_PPS_Msk    (0x2UL)

#define PHC_APB_REGS_STATUS_ALARM_HIT_Pos    2U
#define PHC_APB_REGS_STATUS_ALARM_HIT_Msk    (0x4UL)

/* ───────────────────────────────────────────────────────────────────────── */
/* NS_INCR (0x008) — Nanosecond increment per clock cycle (integer part).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_NS_INCR_NS_INCR_Pos    0U
#define PHC_APB_REGS_NS_INCR_NS_INCR_Msk    (0xFFUL)
#define PHC_APB_REGS_NS_INCR_NS_INCR_Wid    8U
#define PHC_APB_REGS_NS_INCR_NS_INCR_Rst    0x4U

/* ───────────────────────────────────────────────────────────────────────── */
/* NS_INCR_FRAC (0x00C) — Sub-nanosecond fractional increment per clock cycle.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_NS_INCR_FRAC_NS_INCR_FRAC_Pos    0U
#define PHC_APB_REGS_NS_INCR_FRAC_NS_INCR_FRAC_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_NS_INCR_FRAC_NS_INCR_FRAC_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* SET_SECONDS_LO (0x010) — Seconds value to load — lower 32 bits.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SET_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_SET_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_SET_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* SET_SECONDS_HI (0x014) — Seconds value to load — upper 16 bits.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SET_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_SET_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_SET_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* SET_NANOSECONDS (0x018) — Nanoseconds value to load (0–999,999,999).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SET_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_SET_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_SET_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* INT_EN (0x01C) — Interrupt enable register.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_INT_EN_PPS_IRQ_EN_Pos    0U
#define PHC_APB_REGS_INT_EN_PPS_IRQ_EN_Msk    (0x1UL)

#define PHC_APB_REGS_INT_EN_ALARM_IRQ_EN_Pos    1U
#define PHC_APB_REGS_INT_EN_ALARM_IRQ_EN_Msk    (0x2UL)

/* ───────────────────────────────────────────────────────────────────────── */
/* CAP_SECONDS_LO (0x020) — Software-captured seconds — lower 32 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_CAP_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_CAP_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_CAP_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* CAP_SECONDS_HI (0x024) — Software-captured seconds — upper 16 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_CAP_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_CAP_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_CAP_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* CAP_NANOSECONDS (0x028) — Software-captured nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_CAP_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_CAP_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_CAP_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* CAP_NS_FRAC (0x02C) — Software-captured sub-nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_CAP_NS_FRAC_NS_FRAC_Pos    0U
#define PHC_APB_REGS_CAP_NS_FRAC_NS_FRAC_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_CAP_NS_FRAC_NS_FRAC_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ALARM_SECONDS_LO (0x030) — Alarm target seconds — lower 32 bits.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ALARM_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_ALARM_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_ALARM_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ALARM_SECONDS_HI (0x034) — Alarm target seconds — upper 16 bits.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ALARM_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_ALARM_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_ALARM_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* ALARM_NANOSECONDS (0x038) — Alarm target nanoseconds (0–999,999,999).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ALARM_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_ALARM_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_ALARM_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* ALARM_CTRL (0x03C) — Alarm control register.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ALARM_CTRL_ARM_Pos    0U
#define PHC_APB_REGS_ALARM_CTRL_ARM_Msk    (0x1UL)

#define PHC_APB_REGS_ALARM_CTRL_AUTO_DISARM_Pos    1U
#define PHC_APB_REGS_ALARM_CTRL_AUTO_DISARM_Msk    (0x2UL)

/* ───────────────────────────────────────────────────────────────────────── */
/* HW_CAP_SECONDS_LO (0x040) — Hardware-captured seconds — lower 32 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_HW_CAP_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_HW_CAP_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_HW_CAP_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* HW_CAP_SECONDS_HI (0x044) — Hardware-captured seconds — upper 16 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_HW_CAP_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_HW_CAP_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_HW_CAP_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* HW_CAP_NANOSECONDS (0x048) — Hardware-captured nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_HW_CAP_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_HW_CAP_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_HW_CAP_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* HW_CAP_NS_FRAC (0x04C) — Hardware-captured sub-nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_HW_CAP_NS_FRAC_NS_FRAC_Pos    0U
#define PHC_APB_REGS_HW_CAP_NS_FRAC_NS_FRAC_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_HW_CAP_NS_FRAC_NS_FRAC_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_RX_CAP_SECONDS_LO (0x060) — Ethernet RX PTP captured seconds — lower 32 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_RX_CAP_SECONDS_HI (0x064) — Ethernet RX PTP captured seconds — upper 16 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_ETH_RX_CAP_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_RX_CAP_NANOSECONDS (0x068) — Ethernet RX PTP captured nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_RX_CAP_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_ETH_RX_CAP_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_ETH_RX_CAP_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_RX_CAP_NS_FRAC (0x06C) — Ethernet RX PTP captured sub-nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_RX_CAP_NS_FRAC_NS_FRAC_Pos    0U
#define PHC_APB_REGS_ETH_RX_CAP_NS_FRAC_NS_FRAC_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_ETH_RX_CAP_NS_FRAC_NS_FRAC_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_TX_CAP_SECONDS_LO (0x080) — Ethernet TX PTP captured seconds — lower 32 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_LO_SECONDS_LO_Pos    0U
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_LO_SECONDS_LO_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_LO_SECONDS_LO_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_TX_CAP_SECONDS_HI (0x084) — Ethernet TX PTP captured seconds — upper 16 bits (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_HI_SECONDS_HI_Pos    0U
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_HI_SECONDS_HI_Msk    (0xFFFFUL)
#define PHC_APB_REGS_ETH_TX_CAP_SECONDS_HI_SECONDS_HI_Wid    16U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_TX_CAP_NANOSECONDS (0x088) — Ethernet TX PTP captured nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_TX_CAP_NANOSECONDS_NANOSECONDS_Pos    0U
#define PHC_APB_REGS_ETH_TX_CAP_NANOSECONDS_NANOSECONDS_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_ETH_TX_CAP_NANOSECONDS_NANOSECONDS_Wid    30U

/* ───────────────────────────────────────────────────────────────────────── */
/* ETH_TX_CAP_NS_FRAC (0x08C) — Ethernet TX PTP captured sub-nanoseconds (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_ETH_TX_CAP_NS_FRAC_NS_FRAC_Pos    0U
#define PHC_APB_REGS_ETH_TX_CAP_NS_FRAC_NS_FRAC_Msk    (0xFFFFFFFFUL)
#define PHC_APB_REGS_ETH_TX_CAP_NS_FRAC_NS_FRAC_Wid    32U

/* ───────────────────────────────────────────────────────────────────────── */
/* SERVO_CTRL (0x0A0) — Servo source selection and HA1588 enable.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SERVO_CTRL_SRC_SEL_Pos    0U
#define PHC_APB_REGS_SERVO_CTRL_SRC_SEL_Msk    (0x1UL)

#define PHC_APB_REGS_SERVO_CTRL_HA1588_SERVO_EN_Pos    1U
#define PHC_APB_REGS_SERVO_CTRL_HA1588_SERVO_EN_Msk    (0x2UL)

/* ───────────────────────────────────────────────────────────────────────── */
/* SYNC_INTERVAL (0x0A4) — PTP sync interval in nanoseconds.
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SYNC_INTERVAL_SYNC_INTERVAL_Pos    0U
#define PHC_APB_REGS_SYNC_INTERVAL_SYNC_INTERVAL_Msk    (0x3FFFFFFFUL)
#define PHC_APB_REGS_SYNC_INTERVAL_SYNC_INTERVAL_Wid    30U
#define PHC_APB_REGS_SYNC_INTERVAL_SYNC_INTERVAL_Rst    0x3B9AC9FFU

/* ───────────────────────────────────────────────────────────────────────── */
/* SERVO_STATUS (0x0A8) — Servo status (read-only).
 * ───────────────────────────────────────────────────────────────────────── */

#define PHC_APB_REGS_SERVO_STATUS_LOCKED_Pos    0U
#define PHC_APB_REGS_SERVO_STATUS_LOCKED_Msk    (0x1UL)

#define PHC_APB_REGS_SERVO_STATUS_PHASE_STEP_ACTIVE_Pos    1U
#define PHC_APB_REGS_SERVO_STATUS_PHASE_STEP_ACTIVE_Msk    (0x2UL)

/* ========================================================================= */
/* Register Struct
 * ========================================================================= */

typedef struct {
    __IO uint32_t CTRL;  /* 0x000 */
    __I  uint32_t STATUS;  /* 0x004 */
    __IO uint32_t NS_INCR;  /* 0x008 */
    __IO uint32_t NS_INCR_FRAC;  /* 0x00C */
    __IO uint32_t SET_SECONDS_LO;  /* 0x010 */
    __IO uint32_t SET_SECONDS_HI;  /* 0x014 */
    __IO uint32_t SET_NANOSECONDS;  /* 0x018 */
    __IO uint32_t INT_EN;  /* 0x01C */
    __I  uint32_t CAP_SECONDS_LO;  /* 0x020 */
    __I  uint32_t CAP_SECONDS_HI;  /* 0x024 */
    __I  uint32_t CAP_NANOSECONDS;  /* 0x028 */
    __I  uint32_t CAP_NS_FRAC;  /* 0x02C */
    __IO uint32_t ALARM_SECONDS_LO;  /* 0x030 */
    __IO uint32_t ALARM_SECONDS_HI;  /* 0x034 */
    __IO uint32_t ALARM_NANOSECONDS;  /* 0x038 */
    __IO uint32_t ALARM_CTRL;  /* 0x03C */
    __I  uint32_t HW_CAP_SECONDS_LO;  /* 0x040 */
    __I  uint32_t HW_CAP_SECONDS_HI;  /* 0x044 */
    __I  uint32_t HW_CAP_NANOSECONDS;  /* 0x048 */
    __I  uint32_t HW_CAP_NS_FRAC;  /* 0x04C */
         uint32_t RESERVED_050[4];
    __I  uint32_t ETH_RX_CAP_SECONDS_LO;  /* 0x060 */
    __I  uint32_t ETH_RX_CAP_SECONDS_HI;  /* 0x064 */
    __I  uint32_t ETH_RX_CAP_NANOSECONDS;  /* 0x068 */
    __I  uint32_t ETH_RX_CAP_NS_FRAC;  /* 0x06C */
         uint32_t RESERVED_070[4];
    __I  uint32_t ETH_TX_CAP_SECONDS_LO;  /* 0x080 */
    __I  uint32_t ETH_TX_CAP_SECONDS_HI;  /* 0x084 */
    __I  uint32_t ETH_TX_CAP_NANOSECONDS;  /* 0x088 */
    __I  uint32_t ETH_TX_CAP_NS_FRAC;  /* 0x08C */
         uint32_t RESERVED_090[4];
    __IO uint32_t SERVO_CTRL;  /* 0x0A0 */
    __IO uint32_t SYNC_INTERVAL;  /* 0x0A4 */
    __I  uint32_t SERVO_STATUS;  /* 0x0A8 */
} PHC_APB_REGS_TypeDef;

#ifdef __cplusplus
}
#endif

#endif /* PHC_APB_REGS_GENERATED_H */
