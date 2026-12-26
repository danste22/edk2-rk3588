/** @file
  UART9 @ 0xFEBC0000, 115200, 24 MHz, CONFIG_SYS_NS16550_MEM32,
  uart9m0 (GPIO2_C2/C4). BMC console only — do not touch UART2:
  its RX is unused and would inject noise (Esc) into ConIn.

  Do not include RK3588.h: its UART_* macros are bitfields, not offsets.

  SPDX-License-Identifier: BSD-2-Clause-Patent
**/

#include <Uefi.h>
#include <Library/IoLib.h>
#include <Library/PcdLib.h>
#include <Library/SerialPortLib.h>
#include <Protocol/SerialIo.h>

#define CRU_MMIO      0xFD7C0000ULL
#define BUS_IOC_MMIO  0xFD5F8000ULL

#define DW_RBR  0x00
#define DW_THR  0x00
#define DW_DLL  0x00
#define DW_DLH  0x04
#define DW_IEL  0x04
#define DW_FCR  0x08
#define DW_LCR  0x0C
#define DW_MCR  0x10
#define DW_LSR  0x14
#define DW_USR  0x7C

#define DW_FCR_DEF     0x07
#define DW_LCR_DLAB    0x80
#define DW_LCR_8N1     0x03
#define DW_MCR_DTRRTS  0x03
#define DW_LSR_DR      0x01
#define DW_LSR_TEMT    0x40
#define DW_USR_BUSY    0x01
#define DW_USR_TFNF    0x02
#define DW_USR_TFE     0x04

#define CLK_UART_SEL_XIN24M  2U

#define CRU_HIWORD_UPDATE(mask, val)  (((UINT32)(mask) << 16) | (UINT32)(val))

STATIC
UINT64
Uart9Base (
  VOID
  )
{
  return PcdGet64 (PcdSerialRegisterBase);
}

STATIC
VOID
UartSetupPinsAndClocks (
  VOID
  )
{
  // UART9 M0: GPIO2_C2 TX / GPIO2_C4 RX, function 10.
  MmioWrite32 (BUS_IOC_MMIO + 0x50, CRU_HIWORD_UPDATE (0x0F00, 0x0A00));
  MmioWrite32 (BUS_IOC_MMIO + 0x54, CRU_HIWORD_UPDATE (0x000F, 0x000A));

  // UART9 = clksel_con[59]. Bits [1:0] = 2 → 24 MHz (CLK_UART_SEL_XIN24M).
  MmioWrite32 (CRU_MMIO + 0x3EC, CRU_HIWORD_UPDATE (0x3, CLK_UART_SEL_XIN24M));

  // Ungate PCLK/SCLK UART9 (GATE_CON13-14).
  MmioWrite32 (CRU_MMIO + 0x834, CRU_HIWORD_UPDATE (1U << 0, 0));
  MmioWrite32 (CRU_MMIO + 0x838, CRU_HIWORD_UPDATE (1U << 5, 0));
}

STATIC
VOID
UartInit (
  IN UINT64  Base
  )
{
  UINT32  Divisor;
  UINT32  Clk;
  UINT32  Baud;
  UINT32  Loop;

  Clk  = PcdGet32 (PcdUartClkInHz);
  Baud = (UINT32)PcdGet64 (PcdUartDefaultBaudRate);
  if ((Clk == 0) || (Baud == 0)) {
    Clk  = 24000000;
    Baud = 115200;
  }

  Divisor = (Clk + (8 * Baud)) / (16 * Baud);

  Loop = 0;
  while (Loop++ < 100000) {
    if ((MmioRead32 (Base + DW_USR) & DW_USR_BUSY) == 0) {
      break;
    }
  }

  while ((MmioRead32 (Base + DW_LSR) & DW_LSR_TEMT) == 0) {
  }

  MmioWrite32 (Base + DW_IEL, 0x00);
  MmioWrite32 (Base + DW_MCR, DW_MCR_DTRRTS);
  MmioWrite32 (Base + DW_FCR, DW_FCR_DEF);
  MmioWrite32 (Base + DW_LCR, DW_LCR_DLAB | DW_LCR_8N1);
  MmioWrite32 (Base + DW_DLL, Divisor & 0xff);
  MmioWrite32 (Base + DW_DLH, (Divisor >> 8) & 0xff);
  MmioWrite32 (Base + DW_LCR, DW_LCR_8N1);

  // FIFO reset can leave a bogus byte (often Esc) in RBR.
  while ((MmioRead32 (Base + DW_LSR) & DW_LSR_DR) != 0) {
    (VOID)MmioRead32 (Base + DW_RBR);
  }
}

STATIC
VOID
UartWriteChar (
  IN UINT64  Base,
  IN UINT8   Char
  )
{
  UINT32  Loop;
  UINT32  Delay;

  Delay = PcdGet32 (PcdSerialPortSendDelay);
  Loop  = 0;
  while (Loop < Delay) {
    if ((MmioRead32 (Base + DW_USR) & DW_USR_TFNF) == DW_USR_TFNF) {
      break;
    }

    Loop++;
  }

  MmioWrite32 (Base + DW_THR, Char);

  Loop = 0;
  while (Loop < Delay) {
    if ((MmioRead32 (Base + DW_USR) & DW_USR_TFE) == DW_USR_TFE) {
      break;
    }

    Loop++;
  }
}

RETURN_STATUS
EFIAPI
SerialPortInitialize (
  VOID
  )
{
  UartSetupPinsAndClocks ();
  UartInit (Uart9Base ());

  return RETURN_SUCCESS;
}

UINTN
EFIAPI
SerialPortWrite (
  IN UINT8  *Buffer,
  IN UINTN  NumberOfBytes
  )
{
  UINTN  Count;

  if (Buffer == NULL) {
    return 0;
  }

  for (Count = 0; Count < NumberOfBytes; Count++) {
    UartWriteChar (Uart9Base (), Buffer[Count]);
  }

  return NumberOfBytes;
}

UINTN
EFIAPI
SerialPortRead (
  OUT UINT8  *Buffer,
  IN  UINTN  NumberOfBytes
  )
{
  UINTN  Result;

  if (Buffer == NULL) {
    return 0;
  }

  Result = 0;
  while (NumberOfBytes--) {
    while (!SerialPortPoll ()) {
    }

    *Buffer++ = (UINT8)MmioRead32 (Uart9Base () + DW_RBR);
    Result++;
  }

  return Result;
}

BOOLEAN
EFIAPI
SerialPortPoll (
  VOID
  )
{
  return (BOOLEAN)((MmioRead32 (Uart9Base () + DW_LSR) & DW_LSR_DR) == DW_LSR_DR);
}

RETURN_STATUS
EFIAPI
SerialPortSetAttributes (
  IN OUT UINT64              *BaudRate,
  IN OUT UINT32              *ReceiveFifoDepth,
  IN OUT UINT32              *Timeout,
  IN OUT EFI_PARITY_TYPE     *Parity,
  IN OUT UINT8               *DataBits,
  IN OUT EFI_STOP_BITS_TYPE  *StopBits
  )
{
  return RETURN_UNSUPPORTED;
}

RETURN_STATUS
EFIAPI
SerialPortSetControl (
  IN UINT32  Control
  )
{
  return RETURN_UNSUPPORTED;
}

RETURN_STATUS
EFIAPI
SerialPortGetControl (
  OUT UINT32  *Control
  )
{
  if (SerialPortPoll ()) {
    *Control = EFI_SERIAL_OUTPUT_BUFFER_EMPTY;
  } else {
    *Control = EFI_SERIAL_INPUT_BUFFER_EMPTY | EFI_SERIAL_OUTPUT_BUFFER_EMPTY;
  }

  return EFI_SUCCESS;
}
