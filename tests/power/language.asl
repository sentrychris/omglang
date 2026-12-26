// tests/power/language.asl
//
// The language of the tables: every kind of value, operation and way through a program.
// language.expected is what acpiexec 20230628 says to this, the reference interpreter:
//
//     iasl -oa language.asl
//     acpiexec -b "execute \MAIN" language.aml | sed -n 's/^ACPI Debug:  //p' > language.expected

DefinitionBlock ("language.aml", "DSDT", 2, "OMG", "LANGUAGE", 1)
{
    // The bytes of something, as a text: acpiexec shows them on lines of their own.
    Method (SHOW, 1) { Debug = ToHexString (Arg0) }

    // --- names ------------------------------------------------------------------------

    Name (TOP, 0x11)
    Scope (\_SB)
    {
        Name (TOP, 0x22)
        Device (DEVA)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (NEAR, 0x33)
            Method (LOOK, 0) { Return (TOP) }           // the one in \_SB
            Method (ROOT, 0) { Return (\TOP) }
            Method (UPPR, 0) { Return (^^TOP) }           // from inside a method: \_SB
            Device (DEVB)
            {
                Name (_ADR, 0)
                Method (FARR, 0) { Return (NEAR) }       // found further up
            }
        }
    }

    Method (NAMS)
    {
        Debug = "names"
        Debug = \_SB.DEVA.LOOK ()
        Debug = \_SB.DEVA.ROOT ()
        Debug = \_SB.DEVA.UPPR ()
        Debug = \_SB.DEVA.DEVB.FARR ()
        Debug = \_SB.DEVA._HID
        Debug = CondRefOf (\_SB.DEVA.NEAR, Local0)
        Debug = DerefOf (Local0)
        Debug = CondRefOf (\_SB.GONE)
        Debug = ObjectType (\_SB.DEVA)
        Debug = ObjectType (\_SB.DEVA.LOOK)
        Name (HERE, 5)                                  // is gone when the method ends
        HERE++
        Debug = HERE
    }

    // --- numbers ----------------------------------------------------------------------

    Method (NUMS)
    {
        Debug = "numbers"
        Local0 = 0xFFFFFFFFFFFFFFFF
        Debug = Local0 + 2
        Debug = 1 - 2
        Debug = Local0 * 3
        Debug = Local0 / 10
        Debug = Local0 % 10
        Debug = 0x8000000000000000 >> 63
        Debug = Local0 >> 4
        Debug = 1 << 63
        Debug = 1 << 64
        Debug = ~0x0F
        Debug = 0xF0 & 0x3C
        Debug = 0xF0 | 0x3C
        Debug = 0xF0 ^ 0x3C
        NAnd (0xF0, 0x3C, Local1)
        Debug = Local1
        NOr (0xF0, 0x3C, Local1)
        Debug = Local1
        Debug = FindSetLeftBit (0x8000000000000000)
        Debug = FindSetRightBit (0x8000000000000000)
        Debug = FindSetLeftBit (0)
        Debug = FromBCD (0x1234)
        Debug = ToBCD (1234)
        Divide (1000, 7, Local1, Local2)
        Debug = Local1
        Debug = Local2
        Local0 = 9
        Local0++
        Debug = Local0
        Local0--
        Local0--
        Debug = Local0
        Debug = 0x8000000000000000 > 1                  // they have no sign
        Debug = 3 < 3
        Debug = 3 <= 3
        Debug = 3 != 4
        Debug = 1 && 0
        Debug = 1 || 0
        Debug = !5
        Debug = One
        Debug = Ones
        Debug = Zero
    }

    // --- texts and bytes --------------------------------------------------------------

    Name (BUF, Buffer (8) { 1, 2, 3, 4 })
    Name (TXT, "battery")

    Method (TXTS)
    {
        Debug = "texts and bytes"
        Debug = Concatenate ("ab", "cd")
        Debug = Concatenate ("n = ", 0x1234)
        SHOW (Concatenate (0x12, 0x34))
        SHOW (Concatenate (Buffer () { 1, 2 }, Buffer () { 3 }))
        Debug = Concatenate ("bytes ", Buffer () { 0xAB, 1 })
        Debug = SizeOf (TXT)
        Debug = SizeOf (BUF)
        Debug = Mid ("0123456789", 3, 4)
        Debug = Mid ("0123456789", 8, 40)
        SHOW (Mid (BUF, 1, 3))
        Debug = ToInteger ("0x1F")
        Debug = ToInteger ("31")
        Debug = ToInteger (Buffer () { 0x78, 0x56, 0x34, 0x12 })
        Debug = ToHexString (0xBEEF)
        Debug = ToHexString (Buffer () { 0xBE, 0xEF })
        Debug = ToDecimalString (1000)
        Debug = ToDecimalString (Buffer () { 10, 200 })
        SHOW (ToBuffer ("ok"))
        SHOW (ToBuffer (0x0102))
        Debug = ToString (Buffer () { 0x6F, 0x6D, 0x67, 0, 0x21 })
        Debug = ToString (Buffer () { 0x6F, 0x6D, 0x67, 0x21 }, 2)
        Debug = "abc" < "abd"
        Debug = "abc" == "abc"
        Debug = "b" > "abc"
        Debug = Buffer () { 1, 2 } == Buffer () { 1, 2 }
        Debug = "10" + 5                                // a text as a number: hexadecimal
        SHOW (Unicode ("hi"))
        SHOW (ToUUID ("dcdc4d2f-4b8e-4d5b-9f63-5cbd5c3aef3a"))

        // One byte, written through a reference, and a number that takes the kind of
        // what is there already.
        Local0 = Buffer (4) { 1, 2, 3, 4 }
        Local0 [2] = 0xEE
        SHOW (Local0)
        Debug = DerefOf (Local0 [2])
        TXT = 0x55
        Debug = TXT
        TXT = "battery"
        BUF = 0x99
        SHOW (BUF)
        BUF = Buffer (8) { 1, 2, 3, 4 }
        Local1 = "hello"
        Local1 [0] = 0x4A
        Debug = Local1
        CopyObject (7, Local1)
        Debug = Local1
    }

    // --- packages ---------------------------------------------------------------------

    Name (PKG, Package () { 1, "two", Buffer () { 3 }, Package () { 4, 5 }, \TOP })
    Name (EMPT, Package (4) { 1 })

    Method (PKGS)
    {
        Debug = "packages"
        Debug = SizeOf (PKG)
        Debug = DerefOf (PKG [1])
        Debug = DerefOf (DerefOf (PKG [3]) [1])
        PKG [0] = 0x100
        Debug = DerefOf (PKG [0])
        DerefOf (PKG [3]) [0] = 0x44
        Debug = DerefOf (DerefOf (PKG [3]) [0])
        Local0 = PKG                                    // a copy
        Local0 [0] = 0x200
        Debug = DerefOf (PKG [0])
        Debug = DerefOf (Local0 [0])
        Debug = ObjectType (EMPT [1])
        Debug = SizeOf (EMPT)
        Local1 = Package (3) { 10, 20, 30 }
        Debug = Match (Local1, MEQ, 20, MTR, 0, 0)
        Debug = Match (Local1, MGT, 15, MLT, 25, 0)
        Debug = Match (Local1, MEQ, 99, MTR, 0, 0)
    }

    // --- references -------------------------------------------------------------------

    Method (SETS, 1) { Arg0 = 0x77 }
    Method (ONLY, 1) { Arg0 = 0x78  Return (Arg0) }

    Method (REFS)
    {
        Debug = "references"
        Name (THIS, 1)
        SETS (RefOf (THIS))
        Debug = THIS
        ONLY (THIS)
        Debug = THIS
        Local0 = 1
        Local1 = RefOf (Local0)
        Debug = DerefOf (Local1)
        Local0 = 2
        Debug = DerefOf (Local1)
        Debug = ObjectType (Local1)
    }

    // --- ways through a program -------------------------------------------------------

    Method (WHIL, 1)
    {
        Local0 = 0
        Local1 = 0
        While (Local0 < Arg0)
        {
            Local0++
            If (Local0 == 3) { Continue }
            If (Local0 == 8) { Break }
            Local1 += Local0
        }
        Return (Local1)
    }

    Method (PICK, 1)
    {
        Switch (ToInteger (Arg0))
        {
            Case (1) { Return ("one") }
            Case (Package () { 2, 3 }) { Return ("two or three") }
            Default { Return ("many") }
        }
    }

    Method (DEEP, 1)
    {
        If (Arg0 == 0) { Return (0) }
        Return (Arg0 + DEEP (Arg0 - 1))
    }

    Method (SEVN, 7) { Return (Arg0 + Arg1 + Arg2 + Arg3 + Arg4 + Arg5 + Arg6) }

    Method (ELSI, 1)
    {
        If (Arg0 > 10) { Return ("large") }
        ElseIf (Arg0 > 5) { Return ("middle") }
        Else { Return ("small") }
    }

    Method (WAYS)
    {
        Debug = "ways through a program"
        Debug = WHIL (5)
        Debug = WHIL (50)
        Debug = PICK (1)
        Debug = PICK (3)
        Debug = PICK (9)
        Debug = DEEP (100)
        Debug = SEVN (1, 2, 3, 4, 5, 6, 7)
        Debug = ELSI (11)
        Debug = ELSI (6)
        Debug = ELSI (1)
        Local0 = 0
        While (One)
        {
            While (One)
            {
                Local0++
                Break
            }
            If (Local0 > 4) { Break }
        }
        Debug = Local0
    }

    // --- pieces of bytes --------------------------------------------------------------

    Method (BITS)
    {
        Debug = "pieces of bytes"
        Local0 = Buffer (16) {}
        CreateDWordField (Local0, 0, DW00)
        CreateWordField (Local0, 3, WD03)
        CreateByteField (Local0, 5, BY05)
        CreateBitField (Local0, 63, BT63)
        CreateField (Local0, 70, 11, FL70)
        CreateQWordField (Local0, 8, QW08)
        DW00 = 0x11223344
        WD03 = 0xAABB
        BY05 = 0x1FF
        BT63 = 1
        FL70 = 0x555
        SHOW (Local0)
        Debug = DW00
        Debug = WD03
        Debug = BY05
        Debug = BT63
        SHOW (FL70)
        Debug = QW08
        CreateField (Local0, 4, 100, WIDE)
        SHOW (WIDE)
        WIDE = 0
        SHOW (Local0)
    }

    // --- registers --------------------------------------------------------------------

    OperationRegion (MEM, SystemMemory, 0x00100000, 0x100)
    Field (MEM, AnyAcc, NoLock, Preserve)
    {
        A000, 1, A001, 3, , 4, A008, 8, A016, 16, A032, 32,
        Offset (0x10), WIDX, 64, Offset (0x20), LONG, 128
    }
    Field (MEM, ByteAcc, NoLock, WriteAsOnes) { Offset (0x30), ONEA, 2, ONEB, 2 }
    Field (MEM, ByteAcc, NoLock, WriteAsZeros) { Offset (0x31), ZERA, 2, ZERB, 2 }
    Field (MEM, ByteAcc, NoLock, Preserve) { Offset (0x30), RAWA, 8, RAWB, 8, Offset (0x40), IDX, 8, DAT, 8 }
    IndexField (IDX, DAT, ByteAcc, NoLock, Preserve) { Offset (0x07), IN07, 8, Offset (0x09), IN09, 4 }
    BankField (MEM, IDX, 3, ByteAcc, NoLock, Preserve) { Offset (0x50), BK50, 8 }

    Method (REGS)
    {
        Debug = "registers"
        A000 = 1
        A001 = 5
        A008 = 0x12
        A016 = 0x3456
        A032 = 0x789ABCDE
        Debug = A000
        Debug = A001
        Debug = A008
        Debug = A016
        Debug = A032
        WIDX = 0x0123456789ABCDEF
        Debug = WIDX
        LONG = "sixteen letters."
        SHOW (LONG)
        ONEA = 0
        ZERB = 3
        Debug = RAWA
        Debug = RAWB
        IN07 = 0x5A
        Debug = IDX
        Debug = DAT
        IN09 = 0x0C
        Debug = IDX
        BK50 = 0x66
        Debug = IDX
        Debug = BK50
    }

    // --- one after the other ----------------------------------------------------------

    Mutex (MTXA, 1)
    Mutex (MTXB, 2)
    Event (EVNT)

    Method (SERI, 0, Serialized) { Name (SOME, 3)  Return (SOME) }

    Method (LCKS)
    {
        Debug = "one after the other"
        Debug = Acquire (MTXA, 0xFFFF)
        Debug = Acquire (MTXB, 100)
        Debug = Acquire (MTXB, 0)
        Release (MTXB)
        Release (MTXB)
        Release (MTXA)
        Signal (EVNT)
        Debug = Wait (EVNT, 0)
        Debug = Wait (EVNT, 0)
        Signal (EVNT)
        Reset (EVNT)
        Debug = Wait (EVNT, 0)
        Debug = SERI ()
        Debug = SERI ()
        Stall (10)
        Sleep (1)
        Debug = Timer > 0
    }

    // --- the system asks --------------------------------------------------------------

    Method (OSIS)
    {
        Debug = "the system"
        Debug = _OSI ("Windows 2015")
        Debug = _OSI ("Windows 1999")
        Debug = _REV
        Debug = SizeOf (_OS)
    }

    // --- resources --------------------------------------------------------------------

    Method (RESO)
    {
        Debug = "resources"
        Name (RBUF, ResourceTemplate ()
        {
            IO (Decode16, 0x0062, 0x0062, 0, 1, IO62)
            IO (Decode16, 0x0066, 0x0066, 0, 1)
            IRQNoFlags () { 1 }
            Memory32Fixed (ReadWrite, 0xFED00000, 0x400, HPET)
        })
        CreateDWordField (RBUF, HPET._BAS, BASE)
        Debug = BASE
        BASE = 0xFED01000
        SHOW (RBUF)
        SHOW (ConcatenateResTemplate (ResourceTemplate () { IRQNoFlags () { 2 } }, ResourceTemplate () { IRQNoFlags () { 3 } }))
    }

    Method (MAIN)
    {
        NAMS ()
        NUMS ()
        TXTS ()
        PKGS ()
        REFS ()
        WAYS ()
        BITS ()
        REGS ()
        LCKS ()
        OSIS ()
        RESO ()
        Debug = "the end"
        Return (0)
    }
}
