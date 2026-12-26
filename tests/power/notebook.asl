/*
 * tests/power/notebook.asl: a notebook that nobody has built, wired the way real ones are:
 * a controller behind two ports that knows the batteries, the cable and the lid, a second
 * battery that can be taken out, registers of a PCI device behind a bridge, and events that
 * come from the controller or directly. tests/power/pretend.omg is the hardware to it.
 *
 *     iasl -oa notebook.asl
 */
DefinitionBlock ("notebook.aml", "DSDT", 2, "OMG", "NOTEBOOK", 1)
{
    Name (READ, 0)              // the registers of the controller can be used

    Scope (\_SB)
    {
        Device (PCI0)
        {
            Name (_HID, EisaId ("PNP0A08"))
            Name (_CID, EisaId ("PNP0A03"))
            Name (_BBN, 0)

            // A device behind a bridge, whose bus number only the bridge knows.
            Device (RP01)
            {
                Name (_ADR, 0x001C0002)
                Device (CARD)
                {
                    Name (_ADR, 0x00000001)
                    OperationRegion (CFG, PCI_Config, 0, 0x100)
                    Field (CFG, DWordAcc, NoLock, Preserve) { VEND, 16, DEVI, 16, Offset (0x40), LAMP, 8 }
                }
            }

            Device (LPCB)
            {
                Name (_ADR, 0x001F0000)

                Device (EC0)
                {
                    Name (_HID, EisaId ("PNP0C09"))
                    Name (_GPE, 0x16)
                    Name (_GLK, 1)
                    Name (_CRS, ResourceTemplate ()
                    {
                        IO (Decode16, 0x62, 0x62, 0, 1)
                        IO (Decode16, 0x66, 0x66, 0, 1)
                    })
                    Method (_REG, 2) { If (Arg0 == 3) { \READ = Arg1 } }

                    OperationRegion (ERAM, EmbeddedControl, 0, 0xFF)
                    Field (ERAM, ByteAcc, Lock, Preserve)
                    {
                        Offset (0x10),
                        CABL, 1, LIDO, 1, BAT0, 1, BAT1, 1,
                        Offset (0x20),      // the battery that HIID chooses
                        HIID, 8,
                        Offset (0x22),
                        STAT, 8, UNIT, 8, DSGN, 16, FULL, 16, LEFT, 16, RATE, 16, VOLT, 16, DVLT, 16, CYCL, 16,
                        Offset (0x40),
                        MODL, 64, SERI, 16, MAKR, 64
                    }
                    Mutex (BATM, 7)

                    // Something has happened: the controller says what with a number.
                    Method (_Q20) { Notify (\_SB.AC, 0x80)  Notify (\_SB.BAT0, 0x80) }
                    Method (_Q21) { Notify (\_SB.BAT0, 0x80) }
                    Method (_Q22) { Notify (\_SB.BAT1, 0x81) }
                    Method (_Q2A) { Notify (\_SB.LID0, 0x80) }
                    Method (_Q2F) { Notify (\_SB.PWRB, 0x80) }

                    // A text of the controller ends at a zero or where it ends.
                    Method (INFO, 1, Serialized)
                    {
                        Name (PKG, Package () { 0, Ones, Ones, 1, Ones, 0, 0, 1, 1, "", "", "LION", "" })
                        Acquire (BATM, 0xFFFF)
                        HIID = Arg0
                        PKG [0] = UNIT
                        If (UNIT) { PKG [1] = DSGN  PKG [2] = FULL }
                        Else { PKG [1] = DSGN * 10  PKG [2] = FULL * 10 }
                        PKG [4] = DVLT
                        PKG [5] = DerefOf (PKG [2]) / 20
                        PKG [9] = ToString (MODL)
                        PKG [10] = ToDecimalString (SERI)
                        PKG [12] = ToString (MAKR)
                        Release (BATM)
                        Return (PKG)
                    }
                    Method (NOW, 1, Serialized)
                    {
                        Name (PKG, Package () { 0, 0, 0, 0 })
                        Acquire (BATM, 0xFFFF)
                        HIID = Arg0
                        PKG [0] = STAT
                        If (UNIT) { PKG [1] = RATE  PKG [2] = LEFT }
                        Else { PKG [1] = RATE * 10  PKG [2] = LEFT * 10 }
                        PKG [3] = VOLT
                        Release (BATM)
                        Return (PKG)
                    }
                }
            }
        }

        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 0)
            Method (_STA) { If (\READ && ^^PCI0.LPCB.EC0.BAT0) { Return (0x1F) }  Return (0x0F) }
            Method (_BIF) { Return (^^PCI0.LPCB.EC0.INFO (0)) }
            Method (_BST) { Return (^^PCI0.LPCB.EC0.NOW (0)) }
        }
        // The second one says it the newer way, with how often it has been charged.
        Device (BAT1)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 1)
            Method (_STA) { If (\READ && ^^PCI0.LPCB.EC0.BAT1) { Return (0x1F) }  Return (0x0F) }
            Method (_BIX, 0, Serialized)
            {
                Local0 = ^^PCI0.LPCB.EC0.INFO (1)
                Name (PKG, Package (20) { 0 })
                For (Local1 = 0, Local1 < 7, Local1++) { PKG [Local1 + 1] = DerefOf (Local0 [Local1]) }
                PKG [8] = ^^PCI0.LPCB.EC0.CYCL
                For (Local1 = 9, Local1 < 14, Local1++) { PKG [Local1] = 1 }
                For (Local1 = 7, Local1 < 13, Local1++) { PKG [Local1 + 7] = DerefOf (Local0 [Local1]) }
                Return (PKG)
            }
            // As some do, it says that something has changed whenever somebody asks.
            Method (_BST) { Notify (BAT1, 0x80)  Return (^^PCI0.LPCB.EC0.NOW (1)) }
        }
        Device (AC)
        {
            Name (_HID, "ACPI0003")
            Name (_PCL, Package () { \_SB })
            Method (_PSR) { Return (^^PCI0.LPCB.EC0.CABL) }
        }
        Device (LID0)
        {
            Name (_HID, EisaId ("PNP0C0D"))
            Name (_PRW, Package () { 0x17, 4 })
            Method (_LID) { Return (^^PCI0.LPCB.EC0.LIDO) }
        }
        Device (PWRB) { Name (_HID, EisaId ("PNP0C0C")) }
        Device (SLPB) { Name (_HID, EisaId ("PNP0C0E")) }
        // Not in this model: whoever asks it what it is gets an answer all the same.
        Device (BAT2)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Method (_STA) { Return (0) }
            Method (_BST) { Return (Package () { 0, 0, 0, 0 }) }
        }
        // Can wake the computer, and asks for that all the time.
        Device (USB0) { Name (_ADR, 0x00140000)  Name (_PRW, Package () { 0x0D, 4 }) }
    }

    Scope (\_GPE)
    {
        Method (_L17) { Notify (\_SB.LID0, 0x80) }
        Method (_E05) { \_SB.PCI0.RP01.CARD.LAMP = \_SB.PCI0.RP01.CARD.DEVI + 1  Notify (\_SB.SLPB, 0x80) }
        Method (_L0D) { Notify (\_SB.USB0, 2) }
    }
}
