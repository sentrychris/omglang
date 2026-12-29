/*
 * tests/power/depths.asl: how deeply the processors of processors.asl can sleep. The numbers
 * are made up in the manner of an Intel of the 11th generation: C1E, C6 and C10. The last two
 * are for a system that would use a port of the chipset, and one that says nonsense.
 *
 *     iasl -oa depths.asl
 */
DefinitionBlock ("depths.aml", "SSDT", 2, "OMG", "DEPTHS", 1)
{
    External (\_SB.PR00, DeviceObj)
    Scope (\_SB.PR00)
    {
        Name (MORE, One)
        Name (ALL, Package ()
        {
            5,
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x01, 1) }, 1, 1, 1000 },
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x20, 3) }, 2, 127, 200 },
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x60, 3) }, 3, 1048, 60 },
            Package () { ResourceTemplate () { Register (SystemIO, 8, 0, 0x1816, 3) }, 3, 1034, 50 },
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x31, 3) }, 3, 5, 50 }
        })
        Name (LESS, Package ()
        {
            1,
            Package () { ResourceTemplate () { Register (FFixedHW, 1, 2, 0x00, 1) }, 1, 1, 1000 }
        })
        Method (_CST) { If (MORE) { Return (ALL) } Return (LESS) }
    }
}
