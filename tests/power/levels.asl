/*
 * tests/power/levels.asl: an older notebook, whose tables set the light of the screen themselves,
 * in eight levels that are in no order.
 *
 *     iasl -oa levels.asl
 */
DefinitionBlock ("levels.aml", "SSDT", 2, "OMG", "LEVELS", 1)
{
    Name (\LEVL, 70)
    Device (\_SB.PCI0)
    {
        Name (_HID, EisaId ("PNP0A08"))
        Method (_INI) { If (_OSI ("Windows 2009")) { } }
        Device (VGA)
        {
            Name (_ADR, 0x00010000)
            Method (_DOD) { Return (Package () { 0x10110 }) }
            Device (LCD)
            {
                Name (_ADR, 0x0110)
                Name (_BCL, Package () { 100, 40, 100, 85, 70, 55, 40, 25, 10, 5 })
                Method (_BCM, 1) { LEVL = Arg0 }
                Method (_BQC) { Return (LEVL) }
            }
        }
    }
    Method (\KEY, 1) { Notify (\_SB.PCI0.VGA.LCD, Arg0) }
}
