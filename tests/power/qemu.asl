/*
 * tests/power/qemu.asl: makes a notebook of a virtual computer (-M pc -acpitable
 * file=qemu.aml -serial ... -serial null -serial null). QEMU has no battery and no lid to be
 * asked. But each serial port has a byte for whoever wants to keep one, and these are wired
 * to that:
 *
 *   COM2, port 0x2FF    how full the battery is, in per cent
 *   COM3, port 0x3EF    1: the lid is closed, 2: there is no cable, 4 and 8: somebody has
 *                       pressed the key for a darker screen, or for a brighter one, which is
 *                       noticed when the battery is looked at
 *   COM1, port 0x3FF    how bright the screen is, one of five levels
 *   COM4, port 0x2EF    how often it was at the least of them, if there is this port
 *
 * And its first processor says that it can sleep deeply. QEMU's own cannot, but the kernel
 * believes it with the option idle=any.
 *
 * What says that something has moved is QEMU's event for a card that is plugged in: into
 * slot 4 or 6 for the lid (device_add ...,addr=4), and slot 5 for the cable. Each slot
 * can say it once.
 *
 *     iasl -oa qemu.asl
 */
DefinitionBlock ("qemu.aml", "SSDT", 2, "OMG", "QEMU", 1)
{
    External (\_SB.PCI0, DeviceObj)
    External (\_SB.PCI0.S10, DeviceObj)
    External (\_SB.PCI0.S20, DeviceObj)
    External (\_SB.PCI0.S28, DeviceObj)
    External (\_SB.PCI0.S30, DeviceObj)
    External (\_SB.CPUS.C000, ProcessorObj)

    Scope (\_SB.CPUS.C000)
    {
        Name (_CST, Package ()
        {
            3,
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x01, 1) }, 1, 1, 1000 },
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x20, 3) }, 2, 127, 200 },
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x60, 3) }, 3, 1048, 60 }
        })
    }

    Scope (\_SB)
    {
        OperationRegion (COM2, SystemIO, 0x2FF, 1)
        Field (COM2, ByteAcc, NoLock, Preserve) { CENT, 8 }
        OperationRegion (COM3, SystemIO, 0x3EF, 1)
        Field (COM3, ByteAcc, NoLock, Preserve) { SHUT, 1, NOAC, 1, KEYS, 2 }
        OperationRegion (COM1, SystemIO, 0x3FF, 1)
        Field (COM1, ByteAcc, NoLock, Preserve) { LEVL, 8 }
        OperationRegion (COM4, SystemIO, 0x2EF, 1)
        Field (COM4, ByteAcc, NoLock, Preserve) { DARK, 8 }
        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 40000, 1, 11100, 2000, 400, 1, 1, "OMG-50", "1", "LION", "QEMU" })
            Name (NOW, Package () { 0, 0, 0, 11900 })
            Method (_BST, 0, Serialized)
            {
                If (KEYS)
                {
                    Local0 = KEYS
                    KEYS = 0
                    Notify (\_SB.PCI0.S10.LCD, 0x88 - Local0)
                }
                NOW [0] = NOAC
                NOW [1] = NOAC * 8000
                NOW [2] = CENT * 400
                Return (NOW)
            }
        }
    }
    // The graphics card
    Scope (\_SB.PCI0.S10)
    {
        Method (_DOD) { Return (Package () { 0x10110 }) }
        Device (LCD)
        {
            Name (_ADR, 0x0110)
            Name (_BCL, Package () { 100, 50, 10, 30, 50, 70, 100 })
            Method (_BCM, 1)
            {
                LEVL = Arg0
                If (Arg0 == 10) { DARK++ }
            }
            Method (_BQC) { Return (LEVL) }
        }
    }
    Scope (\_SB.PCI0.S20)
    {
        Name (_HID, EisaId ("PNP0C0D"))
        Method (_LID) { Return (SHUT ^ 1) }
    }
    Scope (\_SB.PCI0.S30)
    {
        Name (_HID, EisaId ("PNP0C0D"))
        Method (_LID) { Return (SHUT ^ 1) }
    }
    Scope (\_SB.PCI0.S28)
    {
        Name (_HID, "ACPI0003")
        Method (_PSR) { Return (NOAC ^ 1) }
    }
}
