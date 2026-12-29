/*
 * tests/power/older.asl: two processors as tables before ACPI 6 have them, which are told by
 * _PDC what the system understands.
 *
 *     iasl -oa older.asl
 */
DefinitionBlock ("older.aml", "DSDT", 1, "OMG", "OLDER", 1)
{
    Name (CAPS, Zero)
    Scope (\_PR)
    {
        Processor (CPU0, 1, 0x1810, 6)
        {
            Method (_PDC, 1, Serialized)
            {
                CreateDWordField (Arg0, Zero, REV)
                CreateDWordField (Arg0, 4, SIZE)
                CreateDWordField (Arg0, 8, CAP0)
                If (REV == 1 && SIZE == 1) { CAPS = CAP0 }
            }
            Method (_CST)
            {
                If (CAPS & 0x200)
                {
                    Return (Package ()
                    {
                        2,
                        Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x00, 1) }, 1, 3, 1000 },
                        Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x10, 1) }, 3, 57, 300 }
                    })
                }
                Return (Package () { 1, Package () { ResourceTemplate () { Register (SystemIO, 8, 0, 0x1814) }, 2, 57, 300 } })
            }
        }
        Processor (CPU1, 2, 0x1810, 6) {}
    }
}
