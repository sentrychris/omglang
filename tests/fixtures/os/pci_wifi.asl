/* The table for pci_wire.c when the card is a part of the computer, at 14.3, as in notebooks
 * with a 9461: how strongly it may send there. The numbers are made up, and no two are the
 * same, so that one sees where each goes. QEMU calls that place SA3. iasl pci_wifi.asl, then
 * -acpitable file=pci_wifi.aml
 */
DefinitionBlock ("", "SSDT", 2, "OMG", "WIFI", 1)
{
    External (\_SB.PCI0.SA3, DeviceObj)
    Scope (\_SB.PCI0.SA3)
    {
        Method (WRDS)
        {
            Return (Package ()
            {
                1,
                Package ()
                {
                    7, 1,
                    116, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110,
                    115, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100
                }
            })
        }
        Method (WGDS)
        {
            Return (Package ()
            {
                1,
                Package ()
                {
                    7,
                    120, 1, 2,  112, 3, 4,
                    136, 5, 6,  128, 7, 8,
                    144, 9, 10, 152, 11, 12
                }
            })
        }
    }
}
