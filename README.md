# PRTAFPTST - AFP / DDS print quality test for IBM i

> **Download:** the newest package is on the [latest release page](https://github.com/cesco030/PRTAFPTST/releases/latest). It is one save file, `prtafptst-<version>-objects.savf`. To use it, see [Installing](#installing).
> **Example output:** the full PDF of all 10 pages (`SECTIONS(*ALL)`), exactly as the IBM i PDF transform made it on PUB400.COM. [View it](samples/prtafptst-sample.pdf) or [download it](https://github.com/cesco030/PRTAFPTST/raw/main/samples/prtafptst-sample.pdf) (7 MB, because the TrueType fonts are embedded). Every page is also shown as a picture [below](#all-the-pages).
> **The pages through Host Print Transform:** the 11 pages of `SECTIONS(*ALL)` of version 1.3.0 as Host Print Transform rasterised them on PUB400.COM, a multipage TIFF at 300 dpi, black and white (CCITT G4). [Download it](https://github.com/cesco030/PRTAFPTST/raw/main/samples/prtafptst-hpt.tif) (0.4 MB; GitHub does not preview TIFF, open it with an image viewer). Compare it with the PDF: Host Print Transform draws each FGID with its own fonts (real OCR-A and OCR-B shapes, for example) and sends PCL printers the same kind of 300 dpi page rasters. This TIFF has no colour at all; a colour HP printer gets the eight named colours (see [Things the pages showed](#things-the-pages-showed)). Made with `OVRPRTF FILE(PRTAFPTSTP) TOSTMF('/home/me/prtafptst-hpt.tif') WSCST(QSYS/QWPTIFFG4) OVRSCOPE(*JOB)`, then `PRTAFPTST OUTQ(*JOB) SECTIONS(*ALL)`.

PRTAFPTST prints a set of test pages from one externally described printer file (`DEVTYPE(*AFPDS)`, DDS keywords only, no PDF library and no third-party code). Use it to see what your printers, the print transforms and the IBM i PDF conversion really do with:

- fonts
- text attributes
- colours
- lines and boxes
- bar codes
- images
- Unicode text

You get a reference sheet for designing DDS forms such as invoices, labels and reports. You also get a quick check whenever a printer, a printer driver or a PTF level changes.

![The 10 test pages](docs/img/pages-overview.png)

*The 10 pages of `PRTAFPTST SECTIONS(*ALL)`, converted to PDF on PUB400.COM with `CPYSPLF ... WSCST(*PDF)`. They are rendered here without Asian fonts, so the Chinese, Japanese and Korean rows of page 9 are empty; see [Things the pages showed](#things-the-pages-showed).*

## What is printed

| Section (`SECTIONS`) | Pages | What it tests |
|---|---|---|
| `*PALETTE` | 1-3 | `FONT(fgid)`: fixed pitch 10/12/15/17 cpi, proportional, typographic and scalable outline FGIDs with `*POINTSIZE` height/width. TrueType fonts of option 43 with `FONTNAME` (WT Sans/Serif/Duo/ME). Every row shows the FGID, its name, its properties and your sample text. |
| `*RESOURCES` | 3-4 | `FNTCHRSET` raster sets and the outline set CZ6200 with an explicit code page. `CDEFNT` coded fonts of QFNTCPL. |
| `*ATTR` | 5 | `UNDERLINE`, `HIGHLIGHT`, `EDTCDE`, `CHRSIZ`, `TXTRTT` 0/90/180/270, `COLOR` (named, `*RGB`, `*CMYK`, `*CIELAB`, `*HIGHLIGHT`), point sizes 6-30. |
| `*GRAPHICS` | 6 | `LINE` widths and colours, an 18 cm ruler in mm, resolution gratings, nested and coloured `BOX`, a grid table like a document, grey scale and colour patches, `BARCODE` CODE128 and QR Code. |
| `*IMAGES` | 7 | `AFPRSC`: a b/w TIFF G4 logo, a colour JPEG logo (scaled, rotated, tiny) and a 300 dpi colour test chart. The images come with the tool. |
| `*UNICODE` | 8-9 | UTF-16 fields (CCSID 1200) with `FONTNAME`: Latin, Greek, Cyrillic, Arabic and Hebrew with and without `UNISCRIPT`, Chinese, Japanese, Korean, Hindi, Thai, combining marks, emoji, plus optional user fonts. |
| `*BARCODES` | 10 | CODE39, EAN13, DATAMATRIX, PDF417, QR Code level H, interleaved 2 of 5. |
| `*FONTCOL` | 11-12 | The AFP Font Collection for IBM i (5733-B45, supplied by IBM at no charge): which of its options are installed, then each FGID font next to the outline font of option 1 (library QFNT18) with the same typeface: Courier, Prestige, Letter Gothic, OCR-A, OCR-B, Helvetica, Times New Roman, Boldface, Bookmaster. Without option 1 it is one page that says so. See [The AFP Font Collection page](#the-afp-font-collection-page). Not part of `*STD`. |
| `*TRAYS` | one per drawer | Paper trays: one page for each drawer of `TRAYS`, set with the record-level DDS keyword `DRAWER`. Each page says which PCL paper source command the printer of the queue gets for it. See [Paper trays](#paper-trays). Not part of `*STD` or `*ALL`. |

Every page has a header with the job, the output queue and the time, and a footer line that tells you whether the bottom margin survived. Print at 100 %, not "fit to page".

### All the pages

The pages of the sample PDF at 100 dpi; click one for the full size.

| | | | | |
|---|---|---|---|---|
| **1** FGID palette: fixed pitch | **2** FGID palette: proportional, typographic, outline | **3** TrueType, FNTCHRSET | **4** CZ6200, CDEFNT | **5** Attributes, colours, sizes |
| <a href="docs/img/page-01.png"><img src="docs/img/page-01.png" width="150" alt="page 1"></a> | <a href="docs/img/page-02.png"><img src="docs/img/page-02.png" width="150" alt="page 2"></a> | <a href="docs/img/page-03.png"><img src="docs/img/page-03.png" width="150" alt="page 3"></a> | <a href="docs/img/page-04.png"><img src="docs/img/page-04.png" width="150" alt="page 4"></a> | <a href="docs/img/page-05.png"><img src="docs/img/page-05.png" width="150" alt="page 5"></a> |
| **6** Graphics, bar codes | **7** Images (AFPRSC) | **8** Unicode: Latin, Greek, Cyrillic, Arabic, Hebrew | **9** Unicode: CJK, Indic, Thai, emoji | **10** Extra bar codes |
| <a href="docs/img/page-06.png"><img src="docs/img/page-06.png" width="150" alt="page 6"></a> | <a href="docs/img/page-07.png"><img src="docs/img/page-07.png" width="150" alt="page 7"></a> | <a href="docs/img/page-08.png"><img src="docs/img/page-08.png" width="150" alt="page 8"></a> | <a href="docs/img/page-09.png"><img src="docs/img/page-09.png" width="150" alt="page 9"></a> | <a href="docs/img/page-10.png"><img src="docs/img/page-10.png" width="150" alt="page 10"></a> |

*Page 9: the Chinese, Japanese and Korean rows are empty in these pictures, because they were rendered without Asian fonts; a PDF viewer with its Asian font pack shows them.*

## Use cases

- **Pick or set up a printer.** Print the pages on each printer and compare. An IPDS printer driven by PSF (`AFP(*YES)`) gets the AFP data itself. A PCL printer gets pages that Host Print Transform rasterised, and only eight named colours survive there. The panel shows which of the two a queue leads to before you print.
- **Design DDS forms.** Before you lay out an invoice, a picking list or a label, check:
  - which FGID really looks like what;
  - how big 8 pt is;
  - whether a 0.010 cm line still shows;
  - how a box in `*CMYK` colour comes out.

  The DDS source of the pages (`src/PRTAFPTSTP.dds`) is a working example for every keyword it uses.
- **Check the PDF you send to customers.** `CPYSPLF WSCST(*PDF)` (Transform Services) is not a printer, and the pages show the difference:
  - fonts are substituted or embedded;
  - `UNISCRIPT` and `CHRSIZ` are ignored;
  - the file grows with the TrueType fonts it embeds.
- **Unicode and international text.** See which scripts the WT fonts of option 43 cover on your system. The pages show that right-to-left text and Indic scripts need `UNISCRIPT` on a printer, and how pre-shaped Arabic gets through to the PDF.
- **Bar codes.** Scan every symbology with your readers before you put one on a label.
- **Paper trays.** Print one page per drawer and write on each sheet the tray it came out of. The pages and the panel show which PCL paper source command Host Print Transform sends for each drawer, so you know which `DRAWER` value to put in your DDS for the letterhead tray or the envelope feeder.
- **After a change.** Print a reference set before and after a new printer, a new driver (`MFRTYPMDL`, WSCST), new PTFs or an OS upgrade, and compare.
- **Without paper.** Preview what Host Print Transform would send to an HP printer: `OVRPRTF FILE(PRTAFPTSTP) TOSTMF('/home/me/hp.tif') WSCST(QSYS/QWPTIFFPB)` before `PRTAFPTST OUTQ(*JOB)` writes a 300 dpi TIFF instead of PCL.

## How it looks

| The panel (`PRTAFPTST`) | The command prompt (`PRTAFPTST` + F4) |
|---|---|
| ![Panel](docs/img/panel-main.png) | ![Command prompt](docs/img/cmd-prompt.png) |
| **F4 on the output queue** | **F1 help on every field** |
| ![Output queue list](docs/img/panel-outq-list.png) | ![Help](docs/img/panel-help.png) |

*5250 displays on PUB400.COM. The panel is shown after Enter with the output queue of the job; for a printer queue it also shows the printer, the PCL paper source command of each drawer and, after Enter, the page size and output bin commands. On the panel, F10 shows notes on colours and HP printers.*

## Using it

```
PRTAFPTST
```
This shows the panel, which needs an interactive job:
- choose the output queue (F4 lists them);
- type Y or N for each section;
- set copies, hold and duplex;
- choose an output bin, a drawer for all pages, and the drawers and output bins of the tray pages;
- choose a PDF file if you want one.

Enter checks the values and shows the kind of printer behind the queue. For a printer with Host Print Transform it also shows the PCL paper source command of each drawer, and the page size and output bin commands the pages will get. F6 prints.

```
PRTAFPTST OUTQ(*JOB) PDF('/home/me/afptest.pdf')
SBMJOB CMD(PRTAFPTST OUTQ(PRT01) SECTIONS(*ATTR *GRAPHICS) COPIES(2))
PRTAFPTST OUTQ(PRT01) SECTIONS(*TRAYS) TRAYS(1 2 3 4 *E1)
```
With an output queue (or `*JOB`) the pages are printed at once, also in batch. The command ends with a completion message such as `Spooled file PRTAFPTSTP nbr 12 (9 pages) on QGPL/QPRINT - PDF created`, or with escape message CPF9898.

| Parameter | Values |
|---|---|
| `OUTQ` | `*PANEL` (default), `*JOB`, or *library*/*queue* |
| `SECTIONS` | `*STD` (default: all but `*BARCODES` and `*TRAYS`, 9 pages), `*ALL` (all but `*TRAYS`, 11 pages, 12 with 5733-B45 option 1), or a list of `*PALETTE *RESOURCES *ATTR *GRAPHICS *IMAGES *UNICODE *BARCODES *TRAYS *FONTCOL` |
| `COPIES` | 1-99 |
| `HOLD` | `*NO`, `*YES` |
| `DUPLEX` | `*NO`, `*YES`, `*TUMBLE` |
| `PDF` | `*NONE` or an IFS path ending in `.pdf` (made with `CPYSPLF ... WSCST(*PDF)`) |
| `SAMPLE` | `*DFT` or up to 48 characters printed in every palette row |
| `DRAWER` | `*DFT` (the drawer of the printer file, `DRAWER(1)`), 1-255 or `*E1` (envelope): the drawer of every page except the tray pages |
| `TRAYS` | `*STD` (drawers 1 2 3) or up to 8 drawers, 1-255 or `*E1`: one tray page for each. Giving drawers prints the tray pages even when `SECTIONS` does not name `*TRAYS` |
| `OUTBIN` | `*DEVD` (default) or 1-65535: the output bin of the printer file |
| `TRAYBINS` | `*FILE` (default) or up to 8 output bins, 1-65535: the output bin of each tray page, in the order of `TRAYS`, set with the record-level DDS keyword `OUTBIN` |
| `IMGDIR` | `*DFT` (the images that come with the tool are written to `/tmp/prtafptst-<user>`) or a folder with your own `prtafptst_logo_bw.tif`, `prtafptst_logo_color.jpg`, `prtafptst_chart.jpg`, `prtafptst_gray.jpg` |

The spooled file is `PRTAFPTSTP` with user data `PRTAFPTST`. Leave `/tmp/prtafptst-<user>` in place while a spooled file with images waits on a queue. The images are read when the page is printed or converted, not when it is spooled.

## Paper trays

`SECTIONS(*TRAYS)` prints one page for each drawer of `TRAYS`. Each page is written with its own `DRAWER` keyword on the record (DDS `DRAWER(&field)`), so one spooled file takes paper from several trays. The page shows:

- the drawer it asks for, in big letters, and room to write the tray it came out of;
- the printer of the queue and the PCL command Host Print Transform sends for that drawer, read from the printer's own table (`RTVWSCST`), with the page size and output bin commands of all pages;
- the IBM tables of the HP printer types and the meaning of the PCL paper source values.

<a href="docs/img/page-trays.png"><img src="docs/img/page-trays.png" width="300" alt="Tray page"></a>

*The DRAWER(2) page for a remote output queue with `MFRTYPMDL(*HP4000)`, printed with `OUTBIN(3)`. Click for the full size.*

How the drawer reaches the paper:

- **IPDS printer driven by PSF** (`AFP(*YES)`): the drawer number is the media source of the printer; the printer decides which tray that is.
- **PCL printer through Host Print Transform**: the drawer becomes the PCL command `ESC&l<n>H` of the paper source table in the printer's WSCST. The tables IBM supplies differ by printer type:

  | `MFRTYPMDL` | Drawer 1 | Drawer 2 | Drawer 3 | Drawer 4 | `*E1` |
  |---|---|---|---|---|---|
  | `*HPCOLORLJ` `*HP5` `*HP6` | `&l1H` | `&l4H` | `&l5H` | - | `&l6H` |
  | `*HP1100` | `&l1H` | `&l4H` | `&l5H` | - | `&l6H` |
  | `*HP4000` `*HP5000` `*HP8000` | `&l4H` | `&l1H` | `&l5H` | `&l8H` | `&l6H` |
  | `*HP5SI` | `&l8H` | `&l1H` | `&l4H` | `&l5H` | `&l6H` |
  | `*HP4` | `&l1H` | `&l4H` | - | - | `&l3H` |

  *Read with `RTVWSCST` on IBM i 7.5. `*HPCOLORLJ` uses table QWPHPCOLOR, `*HP4000` QWPHPLSRE.*

  "-" means no entry: no paper source command is sent and the page comes from the tray in use. `*E1` also sends `&l1O` (landscape). `*HP4000`, `*HP5000` and `*HP8000` also map drawers 101-140 to `&l20H`-`&l59H` (high-capacity trays). Generic HP meaning of the values: 0 current tray, 1 Tray 2 (main cassette), 2 manual feed, 3 manual envelope, 4 Tray 3 / multipurpose, 5 optional lower cassette, 6 envelope feeder, 7 automatic selection, 8 Tray 1, 20 and up high-capacity trays. The values differ between models, so check the printer manual.
- **PDF**: there are no trays.

What this means in practice:

- A printer file without `DRAWER` has `DRAWER(1)`, so Host Print Transform sends the drawer 1 entry of its table: `&l4H` (Tray 3 / multipurpose) on `*HP4000`, `&l1H` on `*HPCOLORLJ`. It never sends 7 (automatic selection), because no IBM table has it.
- Host Print Transform sends the paper source once at the start and then only on the pages where the drawer changes.
- `*HP4000` is the newest HP monochrome type of the list; `*HPCOLORLJ` is the only HP colour type, and through Host Print Transform it prints in colour only the eight named colours.
- To get other codes (7 for automatic selection, or your own tray numbers): `RTVWSCST DEVTYPE(*TRANSFORM) MFRTYPMDL(*HP4000) SRCMBR(MYHP) SRCFILE(MYLIB/QTXTSRC)`, change the `:DWRSLT` and `:ADDDRWTBLE` tags, `CRTWSCST`, then set `MFRTYPMDL(*WSCST) WSCST(MYLIB/MYHP)` on the printer device or the remote output queue.
- The printer's own menus (tray mapping, "use requested tray") can change what a code selects.
- The `DRAWER` field of a record must hold four digits with leading zeros (`0002`) or `*E1 `. A drawer number padded with blanks (`   2`, `2   `) is ignored.

### Page size and output bin

Host Print Transform sends two more commands that decide where the paper comes from and where it goes, both from the same table:

- **Page size**, `ESC&l<n>A`: the table has a list of sizes (`:PAGSIZE`, in 1/1440 inch) with their PCL code. On `*HP4000`, for example: A5 `&l25A`, A4 `&l26A`, A3 `&l27A`, B5 `&l45A`, B4 `&l46A`, Executive `&l1A`, Letter `&l2A`, Legal `&l3A`, Ledger `&l6A`. The command is sent only when the page size of the spooled file matches an entry: on PUB400 a page 1 mm larger than A4 still got `&l26A`, while 28 x 20 cm and a landscape A4 (`PAGESIZE(21.0 29.7)` or `PAGRTT(90)`) got no page size command at all, so the printer used its own default size. HP printers pick the tray by the page size before the paper source, so a missing size command matters most with automatic tray selection.
- **Output bin**, `ESC&l<n>G`: `OUTBIN` of the printer file. `*DEVD` sends the table's entry 0, `ESC&l0G` (automatic). A number sends its entry: on `*HP4000` and `*HPCOLORLJ` bin *n* is `&l<n>G` (0-10 and 0-2), on `*HP5SI` bin *n* is `&l<n+1>G`. A number without an entry sends nothing. The `OUTBIN` parameter of the printer file applies to all pages; the record-level DDS keyword `OUTBIN(n)` changes the output bin of one page, like `DRAWER` does for the paper source (it acts on a page boundary, and later records without it go back to the file's bin). `TRAYBINS` tries it on the tray pages.

`PRTAFPTST ... OUTBIN(2)` prints the pages to output bin 2, `PRTAFPTST OUTQ(PRT01) SECTIONS(*TRAYS) TRAYS(1 2) TRAYBINS(1 2)` sends the first tray page to bin 1 and the second to bin 2; the panel's message after Enter shows `PCL: page A4 = ESC&l26A, output bin 2 = ESC&l2G` for the chosen queue.

### Automatic tray selection (7) with your own table

No IBM table sends paper source 7. You can add it without changing what the existing drawer numbers do: retrieve the table, add entries for unused drawer numbers and point the printer at the new table. For example, drawers 201-209 sending paper source 1-9, so that `DRAWER(207)` means "the printer chooses":

```
RTVWSCST DEVTYPE(*TRANSFORM) MFRTYPMDL(*HPCOLORLJ) SRCMBR(HPCOLAUTO) SRCFILE(MYLIB/QTXTSRC)
```
Before `:EADDDRWTBL.` add, for n = 1 to 9:
```
    :ADDDRWTBLE
      NUMBER=  207
      DATA ='1B266C3748'X.
```
(`NUMBER=20n`, `DATA ='1B266C3n48'X`), then
```
CRTWSCST WSCST(MYLIB/HPCOLAUTO) SRCMBR(HPCOLAUTO) SRCFILE(MYLIB/QTXTSRC)
CHGOUTQ OUTQ(MYLIB/MYHPQ) MFRTYPMDL(*WSCST) WSCST(MYLIB/HPCOLAUTO)
```
A PCL capture with such a table and `TRAYS(1 207 2)` gave `&l1H`, `&l7H`, `&l4H`: drawer 207 sends automatic selection and drawers 1 and 2 keep the IBM codes.

To see the codes without a printer: `OVRPRTF FILE(PRTAFPTSTP) TOSTMF('/home/me/trays.pcl') WSCST(QSYS/QWPHPLSRE)`, run `PRTAFPTST OUTQ(*JOB) SECTIONS(*TRAYS)`, and look for `ESC&l` in the file (`H` paper source, `A` page size, `G` output bin).

## The AFP Font Collection page

`SECTIONS(*FONTCOL)` (also part of `*ALL`) shows what the free AFP Font Collection for IBM i (5733-B45) adds. A `FONT(fgid)` keyword names a typeface only by number, and every printer or transform picks its own font for it: Transform Services, for one, draws Prestige, Letter Gothic, Orator and OCR-A/B all with Courier. A `FNTCHRSET` keyword can name the outline font of the typeface itself, and option 1 of 5733-B45 has them in library QFNT18:

| FGID (`FONT`) | Outline (`FNTCHRSET`, QFNT18) |
|---|---|
| 11, 46, 18 Courier | CZ4200, CZ4400, CZ4300 |
| 12, 111, 112 Prestige | CZ7200, CZ7400, CZ7300 |
| 87, 110 Letter Gothic | CZ5200, CZ5400 |
| 19 OCR-A, 3 OCR-B | CZ920A (code page T1000892), CZ920B (T1000893) |
| 2304, 2305 Helvetica | CZH200, CZH400 |
| 2308, 2310 Times New Roman | CZN200, CZN300 |
| 159 Boldface | CZ8400 |

The page prints each FGID row and, under it, the outline row of the same typeface and size, so the difference shows at once.

![The AFP Font Collection page: FGID rows and QFNT18 outline rows](docs/img/page-fontcol.png)

*Sections K and L of the page on an IBM i 7.5 with 5733-B45 option 1, converted with `CPYSPLF ... WSCST(*PDF)`: the FGID rows (Prestige, Letter Gothic, OCR-A, OCR-B...) all come out in Courier, the outline rows below them in their own typeface.* On IBM i 7.5 with option 1 installed, Transform Services put every outline into the PDF as an embedded Type 1 font (Prestige, LetterGothic, OCR-A, OCR-B, Boldface...), while the FGID rows stayed standard PDF fonts (Courier, Helvetica, Times) that are not embedded. The first part of the page lists which options of 5733-B45 are installed (libraries QFNTB45, QFNT18, QFNT68, QFNT16, QFNT17, QFNT67); without option 1 the page says so and stops there.

## Requirements

- IBM i 7.4 or later, with an SQL PTF group (Db2 PTF group) recent enough for `QSYS2.IFS_WRITE_BINARY` and `QSYS2.IFS_READ_BINARY` (7.4 TR5 or later).
- For the TrueType and Unicode rows: option 43 of 5770-SS1 (Additional Fonts).
- For `UNISCRIPT`: option 39 (ICU).
- For the PDF: 5770-TS1 option 1 (Transform Services).
- For `FNTCHRSET` and `CDEFNT`: the font library QFNTCPL (5770-SS1 option 8, AFP compatibility fonts).
- For the outline rows of `*FONTCOL`: 5733-B45 (AFP Font Collection for IBM i) option 1, library QFNT18. IBM supplies it at no charge.

Without these the pages still print; the rows that need them show missing characters.

## Installing

1. Download `prtafptst-<version>-objects.savf` from the [release page](https://github.com/cesco030/PRTAFPTST/releases/latest).
2. Create a save file and copy the download into it in binary. Either way works:
   - FTP in binary mode: `put prtafptst-1.3.0-objects.savf MYLIB/PRTAFPTST`;
   - copy the file to the IFS, then run
     ```
     CRTSAVF FILE(QGPL/PRTAFPTST)
     CPYFRMSTMF FROMSTMF('/home/me/prtafptst-1.3.0-objects.savf') TOMBR('/QSYS.LIB/QGPL.LIB/PRTAFPTST.FILE') MBROPT(*REPLACE) CVTDTA(*NONE)
     ```
3. Restore the objects into a library of your choice:
   ```
   RSTOBJ OBJ(*ALL) SAVLIB(CESCO2) DEV(*SAVF) SAVF(QGPL/PRTAFPTST) RSTLIB(MYLIB)
   ```
   The package was built on PUB400.COM in library CESCO2, so `SAVLIB(CESCO2)` is needed whatever library you restore into.
4. Run it:
   ```
   ADDLIBLE MYLIB
   PRTAFPTST
   ```

The command finds its program and help through the library list. To call it as `MYLIB/PRTAFPTST` without the library in the list, run once:
```
CHGCMD CMD(MYLIB/PRTAFPTST) PGM(MYLIB/PRTAFPTSTR) HLPPNLGRP(MYLIB/PRTAFPTST)
```

The objects are:
- command `PRTAFPTST`;
- programs `PRTAFPTSTR` (panel, command processing) and `PRTAFPTSTE` (print engine);
- printer file `PRTAFPTSTP`;
- display file `PRTAFPTSTD`;
- table `PRTAFPTSTI` (the test images);
- panel group `PRTAFPTST` (help).

They come with `*PUBLIC *USE`. On a system without a user profile CESCO they belong to QDFTOWN after the restore; give them to the owner you like with `CHGOBJOWN`.

**Updating:** restore the new save file over the installed objects:
```
RSTOBJ OBJ(*ALL) SAVLIB(CESCO2) DEV(*SAVF) SAVF(QGPL/PRTAFPTST) RSTLIB(MYLIB) ALWOBJDIF(*OWNER *FILELVL)
```
The command ends with CPF3773 "7 objects restored. 0 not restored", after CPF3848 "7 security or data format changes occurred". That is expected: the objects keep the owner they had. (`ALWOBJDIF(*ALL)` would also need `MBROPT(*ALL)`.) If you changed the command with `CHGCMD` as above, do it again.

**Removing:** delete the seven objects and the folder `/tmp/prtafptst-<user>`.

## Building from the sources

You need the ILE RPG compiler and the SQL precompiler (5770-WDS, 5770-ST1). Put the folder `src` on the IFS, then:
```
QSH CMD('cd /home/me/PRTAFPTST/src && sh build.sh MYLIB')
```
`build.sh` must run in QShell, not the PASE shell, because it puts the library in the job's library list for the compiles.

It does the following:
- copies the DDS, the command and the help into a source file `MYLIB/PRTAFPTSRC`, which it deletes at the end (`KEEPSRC=1` keeps it);
- creates the seven objects;
- loads the four images of `src/img` into table `PRTAFPTSTI`;
- ends with `PRTAFPTST built`.

The programs are compiled with `TGTCCSID(1144)`, and the objects run on systems and jobs of any CCSID:
- the panel, the help, the messages and the labels of the pages use only characters that are the same in every EBCDIC code page;
- the accented letters, the euro and the pound of the sample text are converted at run time to the code page the print transforms use (the one of system value QCHRID);
- the text of the TrueType and Unicode rows is converted to UTF-16.

| Folder | What |
|---|---|
| `src` | RPG (`PRTAFPTSTE.rpgle` engine, `PRTAFPTSTR.sqlrpgle` panel and command), DDS of the printer and display files, command, help panel group, `build.sh`, the test images |
| `tools` | the Python scripts that generated the DDS of both files (`gen_dds.py`, `gen_dspf.py`), the images (`gen_img.py`) and the UTF-16 literals of the Unicode page (`gen_uni.py`) |
| `fonts` | how to add user TrueType fonts (emoji, GNU Unifont) and build the resource access table IBM i needs to find them: [fonts/README.md](fonts/README.md) |
| `samples` | the sample PDF |
| `docs/img` | the pictures of this page |

## Things the pages showed

What the pages show on IBM i 7.5 (PUB400.COM, Transform Services) and on HP printers through Host Print Transform:

- **Host Print Transform (PCL printers)** prints only the named colours `BLK BLU BRN GRN PNK RED TRQ YLW` in colour (PTOCA "set text colour"). `*RGB`, `*CMYK`, `*CIELAB` and `*HIGHLIGHT` print black, the grey scale too. JPEG and TIFF images keep their colours. `CHRSIZ` is ignored. Every page is sent as a 300 dpi raster, so the printer's own fonts are never used.
- **The IBM i PDF (Transform Services)**:
  - **Fonts:** FGID fonts become the base 14 PDF fonts and are not embedded, also when the AFP Font Collection (5733-B45) is installed; every monospaced FGID, Prestige, Gothic, Orator and OCR included, becomes Courier. Outline fonts named with `FNTCHRSET` (QFNT18) are embedded as Type 1 fonts with their own typeface. The WT TrueType fonts are embedded whole, which is why the sample PDF is about 7 MB. Chinese, Japanese and Korean go to Adobe Asian fonts that are not embedded, so the viewer needs its Asian font pack.
  - **Ignored keywords:** Transform Services ignores `UNISCRIPT`. Arabic, Hebrew and Hindi come out unshaped and left to right, although the same spooled file prints correctly through Host Print Transform. Pre-shaped Arabic and Hebrew (presentation forms, visual order) come out right in both.
  - **Code page of FGID text:** for FGID fonts Transform Services uses the code page of system value QCHRID, whatever the `CHRID` of the printer file says. PRTAFPTST converts its text to that code page, and the PDF of a system with code page 273 has no euro sign in the FGID rows.
- **Page size and output bin**: Host Print Transform sends the PCL page size only for page sizes in its table (landscape A4 got none), and the output bin of `OUTBIN` (`*DEVD` = automatic). See [Page size and output bin](#page-size-and-output-bin).
- **Paper trays**: Host Print Transform turns the drawer into the PCL paper source command of the printer type's table, and the IBM tables differ (drawer 1 is `&l4H` on `*HP4000` and `&l1H` on `*HPCOLORLJ`). See [Paper trays](#paper-trays).
- **Font names in the PDF**: Transform Services writes the two OCR outline fonts (CZ920A, CZ920B) with an empty font name, and calls both the embedded Courier outline (CZ4200) and the non-embedded Courier of the FGID rows "Courier". Some PDF viewers keep fonts by name and then draw FGID rows with the wrong font, for example OCR letters in the `FONT(19)` row. Look at the font list of the document (the FGID rows use a Courier that is "not embedded") or open the file in a second viewer before drawing conclusions.
- **Coded fonts** of QFNTCPL (`X0...`) bring their own base code page, so accented letters and the euro sign are missing there by design.

## Licence

MIT, see [LICENSE](LICENSE). As is, without warranty. The demo images are generated by `tools/gen_img.py` and are part of this project.
