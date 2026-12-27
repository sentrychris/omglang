/* The table for i2c_pad.c: a touchpad on the second I2C bus of QEMU's board q35, as notebooks
 * have it. QEMU calls the PCI device 15.1 SA9. iasl i2c_pad.asl, then -acpitable
 * file=i2c_pad.aml
 */
DefinitionBlock ("", "SSDT", 2, "OMG", "PAD", 1)
{
    External (\_SB.PCI0, DeviceObj)
    External (\_SB.PCI0.SA9, DeviceObj)
    Scope (\_SB.PCI0)
    {
        Scope (SA9)
        {
            Method (SSCN) { Return (Package () { 0x0258, 0x02BC, 0x1E }) }
            Method (FMCN) { Return (Package () { 0x78, 0xE6, 0x1E }) }
            Device (ETPD)
            {
                Name (_HID, "ELAN1200")
                Name (_CID, "PNP0C50")
                Name (_UID, One)
                Method (_DSM, 4)
                {
                    If (Arg0 == ToUUID ("3cdff6f7-4267-4555-ad05-b30a3d8938de"))
                    {
                        If (Arg2 == Zero) { If (Arg1 == One) { Return (Buffer () { 0x03 }) } Else { Return (Buffer () { 0 }) } }
                        If (Arg2 == One) { Return (One) }
                    }
                    Return (Buffer () { 0 })
                }
                Method (_STA) { Return (0x0F) }
                Method (_CRS, 0, Serialized)
                {
                    Name (SBFI, ResourceTemplate ()
                    {
                        I2cSerialBusV2 (0x0015, ControllerInitiated, 0x00061A80, AddressingMode7Bit, "\\_SB.PCI0.SA9", 0x00, ResourceConsumer, , Exclusive, )
                        Interrupt (ResourceConsumer, Level, ActiveHigh, Exclusive, ,, ) { 10 }
                    })
                    Return (SBFI)
                }
            }
        }
    }
}
