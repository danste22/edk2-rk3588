/** @file
 *
 *  [DSDT] Serial devices (UART).
 *
 *  Turing RK1: the console is UART9 (0xFEBC0000, SPI 340 -> GSI 372) instead
 *  of the SoC default UART2. Keep in sync with PcdSerialRegisterBase in
 *  TuringRK1.dsc, Spcr.aslc and Dbg2.aslc.
 *
 *  Copyright (c) 2021, ARM Limited. All rights reserved.
 *  Copyright (c) 2020, Pete Batard <pete@akeo.ie>
 *  Copyright (c) 2018, Andrey Warkentin <andrey.warkentin@gmail.com>
 *  Copyright (c) Microsoft Corporation. All rights reserved.
 *
 *  SPDX-License-Identifier: BSD-2-Clause-Patent
 *
 **/

#include "AcpiTables.h"

Device(UAR9) {
  Name (_HID, "HISI0031")
  Name (_UID, 9)
  Name (_CRS, ResourceTemplate() {
    Memory32Fixed(ReadWrite, 0xfebc0000, 0x1000)
    Interrupt(ResourceConsumer, Level, ActiveHigh, Exclusive) { 372 }
  })

  Name (_DSD, Package () {
    ToUUID("daffd814-6eba-4d8c-8a91-bc9bbf4aa301"),
    Package () {
      Package () { "reg-shift", 2 },
      Package () { "reg-io-width", 4 },
      Package () { "clock-frequency", 24000000 },
    }
  })

  Method (_STA, 0, NotSerialized) {
    Return(0x0F)
  }
}
