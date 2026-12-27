/*
 * tests/touchpad/notebook.asl: touchpads in the tables of a notebook that nobody has built.
 * One is wired as in those of 2021 to 2023: on Intel's Serial IO, which is a PCI device, with
 * a name that depends on what the firmware has found. Others are there to be left out, or
 * are on a bus that is no PCI device.
 *
 *     iasl -oa notebook.asl
 */
DefinitionBlock ("notebook.aml", "DSDT", 2, "OMG", "TOUCHPAD", 1)
{
    // What the firmware has found and leaves in memory.
    OperationRegion (NVS, SystemMemory, 0x72134000, 0x10)
    Field (NVS, AnyAcc, NoLock, Preserve) { TPIF, 8, TPDI, 8, HIGH, 16, LOWW, 16, HOLD, 16 }

    Name (LOGG, Zero)           // 1: the power was switched on, 2: the bus, 4: the touchpad

    Scope (\_SB)
    {
        Device (PC00)
        {
            Name (_HID, EisaId ("PNP0A08"))
            Name (_CID, EisaId ("PNP0A03"))
            Name (_BBN, Zero)
            Name (_CRS, ResourceTemplate ()
            {
                WordBusNumber (ResourceProducer, MinFixed, MaxFixed, PosDecode, 0, 0, 0xFF, 0, 0x100)
                DWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, Cacheable, ReadWrite, 0, 0xA0000, 0xBFFFF, 0, 0x20000)
                DWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, NonCacheable, ReadWrite, 0, 0x80800000, 0xBFFFFFFF, 0, 0x3F800000)
                QWordMemory (ResourceProducer, PosDecode, MinFixed, MaxFixed, NonCacheable, ReadWrite, 0, 0x4000000000, 0x7FFFFFFFFF, 0, 0x4000000000)
            })
            PowerResource (PWR, 0, 0)
            {
                Method (_STA) { Return (LOGG & One) }
                Method (_ON) { LOGG |= One }
                Method (_OFF) { LOGG &= 0xFE }
            }

            Device (I2C1)
            {
                Method (_ADR) { Return (0x00150001) }
                Method (_PS0) { LOGG |= 2 }
                Method (FMCN) { Return (Package () { HIGH, LOWW, HOLD }) }
                Method (SSCN) { Return (Package () { 600, 700, 30 }) }

                Device (ETPD)
                {
                    Name (NAMS, Package () { "ELAN1200", "ELAN1300" })
                    Method (_HID) { If (TPDI & 4) { Return (DerefOf (NAMS [TPDI & 1])) } Return ("ELAN1010") }
                    Name (_CID, "PNP0C50")
                    Name (_PR0, Package () { PWR })
                    Method (_PS0) { LOGG |= 4 }
                    Method (_STA) { If (TPIF != One) { Return (Zero) } Return (0x0F) }
                    Method (_DSM, 4)
                    {
                        If (Arg0 == ToUUID ("3cdff6f7-4267-4555-ad05-b30a3d8938de"))
                        {
                            If (Arg2 == Zero) { Return (Buffer () { 0x03 }) }
                            If (Arg2 == One) { Return (One) }
                        }
                        Return (Buffer () { 0 })
                    }
                    Method (_CRS, 0, Serialized)
                    {
                        Name (R, ResourceTemplate ()
                        {
                            I2cSerialBusV2 (0x0015, ControllerInitiated, 400000, AddressingMode7Bit, "\\_SB.PC00.I2C1", 0, ResourceConsumer, , Exclusive, )
                            Interrupt (ResourceConsumer, Level, ActiveLow, Exclusive) { 0x39 }
                        })
                        Return (R)
                    }
                }

                // For another version of the mainboard.
                Device (TPD0)
                {
                    Name (_HID, "SYNA2393")
                    Name (_CID, "PNP0C50")
                    Name (_STA, Zero)
                    Name (_CRS, ResourceTemplate ()
                    {
                        I2cSerialBusV2 (0x0020, ControllerInitiated, 400000, AddressingMode7Bit, "\\_SB.PC00.I2C1", 0, ResourceConsumer, , Exclusive, )
                    })
                }
            }
        }

        // As with processors of AMD: the controller has its registers at a fixed place. This
        // touchpad does not say which register has its description.
        Device (I2CB)
        {
            Name (_HID, "AMDI0010")
            Name (_CRS, ResourceTemplate ()
            {
                Interrupt (ResourceConsumer, Edge, ActiveHigh, Exclusive) { 11 }
                Memory32Fixed (ReadWrite, 0xFEDC3000, 0x1000)
            })
            Device (TPAD)
            {
                Name (_HID, "MSFT0001")
                Name (_CID, "PNP0C50")
                Name (_CRS, ResourceTemplate ()
                {
                    GpioInt (Level, ActiveLow, ExclusiveAndWake, PullUp, 0, "\\_SB.GPIO") { 9 }
                    I2cSerialBusV2 (0x002C, ControllerInitiated, 100000, AddressingMode7Bit, "\\_SB.I2CB", 0, ResourceConsumer, , Exclusive, )
                })
            }

            // These say nothing that anybody can use.
            Device (ODD1) { Name (_HID, "ODDD0001") Name (_CID, "PNP0C50") }
            Device (ODD2) { Name (_HID, "ODDD0002") Name (_CID, "PNP0C50") Name (_CRS, Buffer () { 0x8E, 0x50, 0x00, 0x01, 0x00, 0x01, 0x79, 0x00 }) }
            Device (ODD3) { Name (_HID, "ODDD0003") Name (_CID, "PNP0C50") Method (_CRS) { Return (NOTH) } }
        }
        External (NOTH)
    }

    Method (SEEN) { Return (LOGG) }
}
