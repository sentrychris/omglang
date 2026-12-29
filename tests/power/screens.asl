/*
 * tests/power/screens.asl: a notebook with Intel's graphics, whose tables leave the light of
 * the screen to a driver. They pass on what the keys say, but only when the driver has told
 * them in the memory that both share which screens there are. Made up, after the pattern of
 * notebooks since 2012. lights.omg presses the keys with \KEY.
 *
 *     iasl -oa screens.asl
 */
DefinitionBlock ("screens.aml", "SSDT", 2, "OMG", "SCREENS", 1)
{
    Name (NEW8, 0)
    Name (FRST, 0)                      // the first screen, as _ADR has seen it
    Name (LIST, 0)
    OperationRegion (IGDM, SystemMemory, 0x7F000000, 0x200)
    Field (IGDM, AnyAcc, NoLock, Preserve) { Offset (0x120), DIDL, 32, DDL2, 32 }

    Device (\_SB.PCI0)
    {
        Name (_HID, EisaId ("PNP0A08"))
        Method (_INI) { If (_OSI ("Windows 2012")) { NEW8 = 1 } }
        Device (GFX0)
        {
            Name (_ADR, 0x00020000)
            Method (_DOD) { LIST = DIDL Return (Package () { 0x10400 }) }
            Device (DD01)
            {
                Method (_ADR, 0, Serialized) { FRST = LIST Return (1) }
            }
            Device (DD1F)
            {
                Method (_ADR, 0, Serialized) { Return (FRST & 0xFFFF) }
                Name (_BCL, Package () { 80, 50, 0, 50, 80, 100 })
                Method (_BCM, 1) { }    // nobody has come who would do that
            }
        }
        Device (CARD) { Name (_ADR, 0x001C0000) }
    }
    Method (\KEY, 1)
    {
        If (NEW8 && ((FRST & 0x0F0F) == 0x0400)) { Notify (\_SB.PCI0.GFX0.DD1F, Arg0) }
    }
    Method (\OTHR) { Notify (\_SB.PCI0.CARD, 0x86) }
}
