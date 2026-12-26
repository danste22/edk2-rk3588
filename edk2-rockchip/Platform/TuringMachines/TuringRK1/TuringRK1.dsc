## @file
#
#  Copyright (c) 2014-2018, Linaro Limited. All rights reserved.
#  Copyright (c) 2023-2024, Mario Bălănică <mariobalanica02@gmail.com>
#
#  SPDX-License-Identifier: BSD-2-Clause-Patent
#
##

################################################################################
#
# Defines Section - statements that will be processed to create a Makefile.
#
################################################################################
[Defines]
  PLATFORM_NAME                  = TuringRK1
  PLATFORM_VENDOR                = TuringMachines
  PLATFORM_GUID                  = c8e4a91b-3d5f-4a72-9e16-b7c0d4f8253a
  PLATFORM_VERSION               = 0.2
  DSC_SPECIFICATION              = 0x00010019
  OUTPUT_DIRECTORY               = Build/$(PLATFORM_NAME)
  VENDOR_DIRECTORY               = Platform/$(PLATFORM_VENDOR)
  PLATFORM_DIRECTORY             = $(VENDOR_DIRECTORY)/$(PLATFORM_NAME)
  SUPPORTED_ARCHITECTURES        = AARCH64
  BUILD_TARGETS                  = DEBUG|RELEASE
  SKUID_IDENTIFIER               = DEFAULT
  FLASH_DEFINITION               = Silicon/Rockchip/RK3588/RK3588.fdf
  RK_PLATFORM_FVMAIN_MODULES     = $(PLATFORM_DIRECTORY)/$(PLATFORM_NAME).Modules.fdf.inc

  #
  # HYM8563 RTC support
  # I2C location configured by PCDs below.
  #
  DEFINE RK_RTC8563_ENABLE = TRUE

  # No status LED, SPI NOR, microSD, SATA, or HDMI on this SoM.
  DEFINE RK_STATUS_LED_ENABLE = FALSE
  DEFINE RK_NOR_FLASH_ENABLE = FALSE
  DEFINE RK_SD_ENABLE = FALSE
  DEFINE RK_AHCI_ENABLE = FALSE
  DEFINE RK_DW_HDMI_QP_ENABLE = FALSE

  #
  # RK3588-based platform
  #
!include Silicon/Rockchip/RK3588/RK3588Platform.dsc.inc

################################################################################
#
# Library Class section - list of all Library Classes needed by this Platform.
#
################################################################################

[LibraryClasses.common.SEC]
  SerialPortLib|$(PLATFORM_DIRECTORY)/Library/Dw8250DualSerialPortLib/Dw8250DualSerialPortLib.inf

[LibraryClasses.common]
  RockchipPlatformLib|$(PLATFORM_DIRECTORY)/Library/RockchipPlatformLib/RockchipPlatformLib.inf
  SerialPortLib|$(PLATFORM_DIRECTORY)/Library/Dw8250DualSerialPortLib/Dw8250DualSerialPortLib.inf

################################################################################
#
# Pcd Section - list of all EDK II PCD Entries defined by this Platform.
#
################################################################################

[PcdsFixedAtBuild.common]
  # SMBIOS platform config
  gRockchipTokenSpaceGuid.PcdPlatformName|"Turing RK1"
  gRockchipTokenSpaceGuid.PcdPlatformVendorName|"Turing Machines"
  gRockchipTokenSpaceGuid.PcdFamilyName|"Turing RK1"
  gRockchipTokenSpaceGuid.PcdProductUrl|"https://turingpi.com/product/turing-rk1/"
  gRockchipTokenSpaceGuid.PcdDeviceTreeName|"rk3588-turing-rk1"

  # UART9 console at 115200 (BMC UART; SoC default is UART2 @ 1.5M).
  # Do not apply NVRAM DebugSerialPortBaudRate (defaults to 1500000).
  gEfiMdeModulePkgTokenSpaceGuid.PcdSerialRegisterBase|0xFEBC0000
  gRK3588TokenSpaceGuid.PcdApplyDebugSerialPortBaudRate|FALSE

  # I2C
  gRockchipTokenSpaceGuid.PcdI2cSlaveAddresses|{ 0x42, 0x43, 0x51 }
  gRockchipTokenSpaceGuid.PcdI2cSlaveBuses|{ 0x0, 0x0, 0x6 }
  gRockchipTokenSpaceGuid.PcdI2cSlaveBusesRuntimeSupport|{ FALSE, FALSE, TRUE }
  gRockchipTokenSpaceGuid.PcdRk860xRegulatorAddresses|{ 0x42, 0x43 }
  gRockchipTokenSpaceGuid.PcdRk860xRegulatorBuses|{ 0x0, 0x0 }
  gRockchipTokenSpaceGuid.PcdRk860xRegulatorTags|{ $(SCMI_CLK_CPUB01), $(SCMI_CLK_CPUB23) }
  gPcf8563RealTimeClockLibTokenSpaceGuid.PcdI2cSlaveAddress|0x51
  gRockchipTokenSpaceGuid.PcdRtc8563Bus|0x6

  #
  # PCIe/SATA/USB Combo PIPE PHY support flags and default values
  # pcie2x1l1 (PCIe 2.0 x1, PCIE_SEGMENT_PCIE20L1) is fed by Combo PHY 2
  # (combphy2_psu in the DTS). PCIe 3.0 x4 uses its own dedicated PHY and is
  # enabled by default (PcdPcie30Supported, aggregation mode).
  #
  gRK3588TokenSpaceGuid.PcdComboPhy0Switchable|FALSE
  gRK3588TokenSpaceGuid.PcdComboPhy1Switchable|FALSE
  gRK3588TokenSpaceGuid.PcdComboPhy2Switchable|FALSE
  gRK3588TokenSpaceGuid.PcdComboPhy2ModeDefault|$(COMBO_PHY_MODE_PCIE)

  #
  # USB/DP Combo PHY support flags and default values
  # USB0 is USB2-only; all four USBDP0 lanes go to DisplayPort.
  #
  gRK3588TokenSpaceGuid.PcdUsbDpPhy0Supported|TRUE
  gRK3588TokenSpaceGuid.PcdUsbDpPhy1Supported|TRUE
  gRK3588TokenSpaceGuid.PcdDp0LaneMux|{ 0x0, 0x1, 0x2, 0x3 }

  #
  # GMAC
  #
  gRK3588TokenSpaceGuid.PcdGmac1Supported|TRUE
  gRK3588TokenSpaceGuid.PcdGmac1TxDelay|0x43

  #
  # On-board fan output
  #
  gRK3588TokenSpaceGuid.PcdHasOnBoardFanOutput|TRUE

  #
  # Display support flags and default values
  #
  gRK3588TokenSpaceGuid.PcdDisplayConnectors|{CODE({
    VOP_OUTPUT_IF_DP0
  })}
  # HDMI/DP is optional (one Turing Pi 2 slot). Serial is the console.
  gRK3588TokenSpaceGuid.PcdDisplayForceOutputDefault|FALSE

[PcdsPatchableInModule]
  gEfiMdePkgTokenSpaceGuid.PcdUartDefaultBaudRate|115200

################################################################################
#
# Components Section - list of all EDK II Modules needed by this Platform.
#
################################################################################
[Components.common]
  # ACPI Support
  $(PLATFORM_DIRECTORY)/AcpiTables/AcpiTables.inf

  # Device Tree Support
  $(PLATFORM_DIRECTORY)/DeviceTree/Vendor.inf
  $(PLATFORM_DIRECTORY)/DeviceTree/Mainline.inf

  # Splash screen logo
  $(VENDOR_DIRECTORY)/Drivers/LogoDxe/LogoDxe.inf
