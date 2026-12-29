/*
 * The tables of computers whose makers have written down how strongly a wireless card may
 * send, for tests/wifi/limits.omg. Nobody has such a computer. iasl -oa limits.asl
 *
 * The first is made like that of a real notebook: one table with room for the numbers, and
 * the numbers in the memory of the firmware, from where a method fetches them each time.
 */
DefinitionBlock ("limits.aml", "DSDT", 2, "OMG", "WIRELESS", 1)
{
    OperationRegion (FIRM, SystemMemory, 0x72107000, 0x10)
    Field (FIRM, AnyAcc, Lock, Preserve)
    {
        ALLO, 8,        // whether there are limits
        LOW, 8,         // for 2.4 GHz
        HIGH, 8,        // for 5 GHz
        MORE, 8         // for the antenna in some countries
    }

    Scope (\_SB)
    {
        Device (PC00)
        {
            Name (_HID, EisaId ("PNP0A08"))
            Name (_CID, EisaId ("PNP0A03"))
            Name (_BBN, 0)

            // Inside the processor, as in notebooks with a 9461.
            Device (CNVW)
            {
                Name (_ADR, 0x00140003)
                Name (WRDY, Package ()
                {
                    1,
                    Package ()
                    {
                        7, 0x80,
                        0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80,
                        0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80
                    }
                })
                Method (WRDS, 0, Serialized)
                {
                    DerefOf (WRDY [1]) [1] = ALLO
                    DerefOf (WRDY [1]) [2] = LOW
                    Local0 = 3
                    While (Local0 < 7)
                    {
                        DerefOf (WRDY [1]) [Local0] = HIGH
                        Local0++
                    }
                    Return (WRDY)
                }
                Name (WGDY, Package ()
                {
                    2,
                    Package ()
                    {
                        7,
                        0x78, 0, 0,  0x70, 0, 0,  0x70, 0, 0,
                        0x88, 0, 0,  0x80, 0, 0,  0x80, 0, 0,
                        0x90, 1, 2,  0x98, 3, 4,  0x98, 3, 4
                    }
                })
                Method (WGDS, 0, Serialized)
                {
                    DerefOf (WGDY [1]) [2] = MORE
                    Return (WGDY)
                }
            }

            // Behind a bridge: the bus is the one that the bridge has for it. The first package
            // is about something else, and another form of the numbers.
            Device (RP05)
            {
                Name (_ADR, 0x001C0000)
                Device (PXSX)
                {
                    Name (_ADR, Zero)
                    Method (WRDS)
                    {
                        Return (Package ()
                        {
                            0,
                            Package () { 0x10, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 },
                            Package () { 7, 1, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109 }
                        })
                    }
                }
            }

            // Nothing about Wi-Fi, a method that fails, and one that answers something else.
            Device (LAN0)
            {
                Name (_ADR, 0x001F0006)
            }
            Device (WL01)
            {
                Name (_ADR, 0x00010000)
                Method (WRDS)
                {
                    Local0 = Package () { 1 }
                    Return (DerefOf (Local0 [5]))
                }
                Method (WGDS)
                {
                    Return (Package () { 2, Package () { 7, "much", Package () { 1 } } })
                }
            }
            Device (WL02)
            {
                Name (_ADR, 0x00020000)
                Name (WRDS, "none")
            }
        }
    }
}
