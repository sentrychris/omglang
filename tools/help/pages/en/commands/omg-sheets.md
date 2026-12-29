# omg-sheets

Opens the [spreadsheet](../programs/sheets.md), or turns one kind of table into another.

    omg-sheets [FILE]
    omg-sheets FILE --to NEW [--sheet NAME] [--anyway]

With `--to` no window opens. The end of `NEW` says what it becomes: `.xlsx`, `.ods`, `.csv` or
`.pdf`. Formulas are worked out first.

    omg-sheets prices.xlsx --to prices.csv --sheet March --anyway

- `-t NEW`, `--to NEW`: writes the table to this file
- `-s NAME`, `--sheet NAME`: only this sheet, for `.csv` and `.pdf`
- `--anyway`: writes it although the new file cannot keep everything

Without `--anyway` it names what would be lost, writes nothing, and ends with 1. That also happens
when a file cannot be read or written.
