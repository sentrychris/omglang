/*
 * tests/power/batteries.asl: batteries that say everything that batteries of real computers
 * have been seen to say, right and wrong. batteries.expected is what Linux 6.8 makes of them
 * in /sys/class/power_supply, started in QEMU with -acpitable file=batteries.aml.
 *
 *     iasl -oa -f batteries.asl          (it finds what is wrong on purpose)
 */
DefinitionBlock ("batteries.aml", "SSDT", 2, "OMG", "BATTERY", 1)
{
    Scope (\_SB)
    {
        Device (AC) { Name (_HID, "ACPI0003")  Method (_PSR) { Return (1) } }

        // in use
        Device (B000)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 0)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // being charged
        Device (B001)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 1)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 2, 25000, 30000, 12100 })
        }

        // full
        Device (B002)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 2)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 0, 0, 42000, 12500 })
        }

        // full by what it was made for
        Device (B003)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 3)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 60000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 0, 0, 50000, 12500 })
        }

        // neither the one nor the other
        Device (B004)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 4)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 0, 0, 30000, 12100 })
        }

        // nearly empty
        Device (B005)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 5)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 5, 9000, 900, 10100 })
        }

        // kept from being charged further
        Device (B006)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 6)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 8, 0, 33600, 12100 })
        }

        // in use, but nothing flows and the cable is in
        Device (B007)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 7)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0, 30000, 12100 })
        }

        // charging and used at once
        Device (B008)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 8)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 3, 100, 30000, 12100 })
        }

        // in hours of ampere
        Device (B009)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 9)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 1, 4500, 4000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 800, 3000, 11900 })
        }

        // a current below zero, in 16 bits
        Device (B010)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 10)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 1, 4500, 4000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xfc7c, 3000, 11900 })
        }

        // the same with watts
        Device (B011)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 11)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xfc7c, 30000, 11900 })
        }

        // a current below zero, in 32 bits
        Device (B012)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 12)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 1, 4500, 4000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xFFFFFC7C, 3000, 11900 })
        }

        // nobody knows how much flows
        Device (B013)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 13)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xFFFFFFFF, 30000, 11900 })
        }

        // nobody knows what is left
        Device (B014)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 14)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 0xFFFFFFFF, 11900 })
        }

        // nobody knows the voltage
        Device (B015)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 15)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 0xFFFFFFFF })
        }

        // nobody knows what it holds now
        Device (B016)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 16)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 0xFFFFFFFF, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // nobody knows what it was made for
        Device (B017)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 17)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 0xFFFFFFFF, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // nobody knows anything of it
        Device (B018)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 18)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 0xFFFFFFFF, 0xFFFFFFFF, 1, 0xFFFFFFFF, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF })
        }

        // it says it holds nothing
        Device (B019)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 19)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 0, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // and it was made for nothing
        Device (B020)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 20)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 0, 0, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // more in it than it holds
        Device (B021)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 21)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 45000, 11900 })
        }

        // more in it than it was made for
        Device (B022)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 22)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 55000, 11900 })
        }

        // only per cent
        Device (B023)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 23)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 100, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 0xFFFFFFFF, 63, 11900 })
        }

        // per cent, and full
        Device (B024)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 24)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 100, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 0, 0xFFFFFFFF, 100, 11900 })
        }

        // empty
        Device (B025)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 25)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 0, 9900 })
        }

        // rounding up
        Device (B026)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 26)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 300, 300, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 2, 11900 })
        }

        // rounding down
        Device (B027)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 27)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 1000, 1000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 994, 11900 })
        }

        // nickel
        Device (B028)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 28)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "NiMH", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // small letters
        Device (B029)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 29)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "nicd", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // with a dash and more behind it
        Device (B030)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 30)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "Li-ion C", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // lithium polymer
        Device (B031)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 31)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LiP", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // something new
        Device (B032)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 32)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "Air", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // texts as bytes, with more after their end
        Device (B033)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 33)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, Buffer () { 0x41, 0x42, 0x00, 0x43 }, Buffer (4) { 0x31, 0x32 }, "LION", Buffer () { 0x58, 0x59, 0x5A } })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // numbers instead of texts
        Device (B034)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 34)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, 0x1234, 4711, "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // no texts
        Device (B035)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 35)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "", "", "", "" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // the newer way
        Device (B036)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 36)
            Name (_STA, 0x1F)
            Name (_BIX, Package () { 0, 0, 50000, 42000, 1, 11100, 2100, 420, 77, 0x17318, 0xFFFFFFFF, 0xFFFFFFFF, 1000, 500, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // the newer way, second version
        Device (B037)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 37)
            Name (_STA, 0x1F)
            Name (_BIX, Package () { 1, 0, 50000, 42000, 1, 11100, 2100, 420, 77, 0x17318, 0xFFFFFFFF, 0xFFFFFFFF, 1000, 500, 1, 1, "OMG-50", "  123", "LION", "Pretend", 0 })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // never charged
        Device (B038)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 38)
            Name (_STA, 0x1F)
            Name (_BIX, Package () { 0, 0, 50000, 42000, 1, 11100, 2100, 420, 0, 0x17318, 0xFFFFFFFF, 0xFFFFFFFF, 1000, 500, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // nobody has counted
        Device (B039)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 39)
            Name (_STA, 0x1F)
            Name (_BIX, Package () { 0, 0, 50000, 42000, 1, 11100, 2100, 420, 0xFFFFFFFF, 0x17318, 0xFFFFFFFF, 0xFFFFFFFF, 1000, 500, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // none in its place
        Device (B040)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 40)
            Name (_STA, 0x0F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // no _STA
        Device (B041)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 41)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // a package that is too short
        Device (B042)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 42)
            Name (_STA, 0x1F)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1 })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }

        // no such device
        Device (B043)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 43)
            Name (_STA, 0)
            Name (_BIF, Package () { 0, 50000, 42000, 1, 11100, 2100, 420, 1, 1, "OMG-50", "  123", "LION", "Pretend" })
            Name (_BST, Package () { 1, 9000, 30000, 11900 })
        }
    }
}
