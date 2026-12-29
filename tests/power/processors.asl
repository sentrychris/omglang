/*
 * tests/power/processors.asl: four processors, of which one is not there, as tables of
 * notebooks have them. How deeply they can sleep stands in another table (depths.asl), which
 * the firmware loads out of memory only when the system has said that it knows the instruction
 * MWAIT. Then the first processor says that something about it has changed.
 *
 *     iasl -oa processors.asl
 */
DefinitionBlock ("processors.aml", "DSDT", 2, "OMG", "PROCS", 1)
{
    Name (DONE, Zero)
    Name (WHO, Buffer (16) {})
    Scope (\_SB)
    {
        OperationRegion (TABL, SystemMemory, 0x71FC0000, 0x200)
        Name (HNDL, Zero)
        Method (GCAP, 1, Serialized)
        {
            // Bits 3 and 4: MWAIT for C1, C2 and C3.
            If (((Arg0 & 0x18) == 0x10) && !DONE)
            {
                DONE = One
                Load (TABL, HNDL)
                Notify (\_SB.PR00, 0x81)
            }
        }
        Device (PR00)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, Zero)
            Method (_OSC, 4, Serialized)
            {
                CreateDWordField (Arg3, Zero, STS0)
                CreateDWordField (Arg3, 4, CAP0)
                WHO = Arg0
                If (Arg0 != ToUUID ("4077a616-290c-47be-9ebd-d87058713953") || Arg1 != One || Arg2 != 2)
                {
                    STS0 = 6
                    Return (Arg3)
                }
                GCAP (CAP0)
                Return (Arg3)
            }
        }
        Device (PR01)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, One)
        }
        Device (PR02)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 2)
            Method (_STA) { Return (Zero) }
        }
        Device (PR03)
        {
            Name (_HID, "ACPI0007")
            Name (_UID, 3)
        }
    }
}
