/*-----------------------------------------------------------------------------
 * HAL I/O — Test-Mode Macro Override
 *
 * When building C drivers as a host-native shared library for cocotb
 * driver-in-the-loop testing, this header redefines the CMSIS-style
 * access qualifiers to remove volatile. This allows the driver to
 * read/write a plain RAM shadow buffer that Python manages.
 *
 * Usage: compile with  -DHAL_TEST_MODE -include hal_io.h
 * The -include ensures this header is processed before any generated
 * header that defines __IO/__I/__O.
 *
 * On bare-metal (no HAL_TEST_MODE): this header is never included,
 * and the generated headers define __IO as volatile as usual.
 * Zero overhead, zero changes to driver source.
 *---------------------------------------------------------------------------*/

#ifndef HAL_IO_H
#define HAL_IO_H

#ifdef HAL_TEST_MODE

/* Override CMSIS qualifiers: remove volatile so the shadow buffer
   behaves as plain memory for the host-compiled driver .so */
#define __IO  /* non-volatile */
#define __I   /* non-volatile (read-only semantic kept by const in struct) */
#define __O   /* non-volatile */

#endif /* HAL_TEST_MODE */

#endif /* HAL_IO_H */
