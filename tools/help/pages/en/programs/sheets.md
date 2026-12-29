# Spreadsheet

For tables that work things out: a budget, marks, hours, what a trip costs.

It opens and saves the files of Microsoft Excel since 2007 (`.xlsx`) and of LibreOffice
(`.ods`), and tables as plain text (`.csv`). "Save as PDF..." in the menu "File" makes pages
that look the same on every computer.

## Formulas

What begins with `=` is a formula. It shows what it comes to, and works that out again when a
cell changes that it uses.

- `=B2*C2`: what is in `B2` times what is in `C2`
- `=SUM(B2:B9)`: all numbers from `B2` to `B9` added up. `Alt+=` writes this for you
- `=IF(D2>100, "much", "little")`: one of two things
- `=Prices!B2`: a cell of the sheet "Prices"

You need not type the names of cells: click the cells while you write the formula, or drag over
several. When you type the first letters of a function, a list shows those that fit. "Function..."
in the menu "Insert" has all of them and searches them by what they do. Their names are the
English ones in every language.

Where people write `1,5` for one and a half, a `;` stands between the parts of a function:
`=ROUND(B2; 2)`.

A formula that is copied to another place uses other cells there: one row further down it takes
those one row further down. A `$` keeps it from that: `$B$1` is `B1` everywhere. `F4` puts it there.

What a cell says when it cannot be worked out:

- `#DIV/0!`: something is divided by nothing
- `#NAME?`: there is no function or name like that
- `#REF!`: the cell that is meant was deleted
- `#VALUE!`: a text stands where a number is needed
- `#N/A`: what is looked for is not there
- `#SPILL!`: the result needs several cells, and one of them is not empty

## Keys

- `Enter`, `Tab`: write it down and go on, down or to the side; with `Shift` the other way
- `F2`: changes what is in the cell; `Escape` leaves it as it was
- `Alt+Enter`: a new line in the cell
- `Ctrl+Enter`: writes the same into all selected cells
- `Ctrl` with an arrow key: to the end of the table; with `Shift` everything up to there is selected
- `Ctrl+Space`, `Shift+Space`: the whole column, the whole row; `Ctrl+A` the table
- `Ctrl+D`, `Ctrl+R`: copies the first cell down, or to the side
- `Ctrl+Shift+V`: pastes only the values
- `Ctrl+Z`, `Ctrl+Y`: takes back what you did last, and does it again
- `Ctrl+F`, `F3`: finds, and finds the next one; `Ctrl+H` replaces
- `Ctrl+G`: goes to a cell, such as `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: the next sheet, the one before
- `Ctrl+1`: everything about how cells look
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: bold, italic, underlined
- `Ctrl++`, `Ctrl+-`: adds cells, removes cells
- `Ctrl+;`: the date of today
- `F6`: from the table to the tools, the line for formulas and the sheets, and back

## With the mouse

Drag over cells to select them. What they add up to is at the bottom of the window. Drag the small
square at the corner of the selected cells to go on with them: `1` and `2` become 3, 4, 5, a
formula is copied, a date goes on day by day. Drag the edge of what is selected to move it.

Drag the line between two letters at the top to make a column wider. Two clicks there make it as
wide as it needs to be.

## Sorting and filters

The menu "Data" sorts a table by the column that you are in, or with "Sort..." by up to three of
them. "Filter" puts a button on each column. Its list says which rows are shown, and the others are
only hidden: "Show all rows" brings them back. In the first row `Alt+Down` opens that list. In other
cells it offers the texts that are in the column already.

"Keep rows and columns in sight" in the menu "View" holds what is above and beside the cell that you
are in, so that the names of the columns stay when you go down.

## Looks that depend on values

Cells can get a colour from what is in them: red for all that is below zero, or green for the ten
largest. Select the cells and choose "New..." under "Looks that depend on values" in the menu
"Format". There you say when it holds and what the cells look like then. When a value changes, its
colour does too. The same menu also has these:

- "Colours from the smallest to the largest": small values get one colour, large ones another, and
  the rest what lies between
- "Bars as long as the value": a bar in each cell
- "Small pictures": an arrow, a light or a flag that says how large the value is

With a formula it can depend on another cell. For the cells `A2` to `D9`, `=$C2>100` colours a
whole row when its cell in the column `C` is more than 100. The formula is the one for the first
cell, and the others use the cells beside them, as when it is copied.

"All on this sheet..." lists them, to change or remove them. When two of them hold for a cell, the
upper one counts first; "Move up" and "Move down" change their order.

## Printing

"Page..." in the menu "File" has the paper, what stands above and below each page, and rows that come
back on every page. "So many pages" there makes a wide table small enough for one. A sheet can also be
[printed](print.md) in parts: select cells first, and choose "Only the selected cells".

## Files of other programs

Other programs can do things that this one cannot, such as charts. When a file has some of them, a
line above the table names them. They are still in the file until you save it.

When something would be lost, the window says what before it saves. Save it under another name then,
and the first file stays as it is. A `.csv` file keeps only one sheet and only what the cells show,
no formulas and no colours.

When a `.csv` file looks wrong, choose "How the file is written..." in the menu "File". There you say
what stands between the columns, and which letters it uses.

## Safe to open

A table may come from anybody. Macros in it are never run, a formula cannot start programs or fetch
anything from the internet, and a formula in a `.csv` file stays a text. A link opens only after a
question that shows its address.

## After a crash

What you have not saved is kept every few seconds. If the program or the computer stops, the table is
there again the next time you open the spreadsheet. Save it then if you want to keep it.

## What it cannot do yet

It draws no charts, shows no pictures, and has no pivot tables. Rules for what may be typed are not
known. Tables from before 2007 (`.xls`) and those with a password cannot be opened.
