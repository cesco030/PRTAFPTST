/* ================================================================ */
/* PRTAFPTST - AFP / DDS print quality test                         */
/* Command processing program PRTAFPTSTR, help PRTAFPTST *PNLGRP.   */
/* https://github.com/cesco030/PRTAFPTST - MIT licence              */
/*                                                                  */
/* PRTAFPTST              opens the panel (interactive job)         */
/* PRTAFPTST OUTQ(...)    prints at once, also in batch             */
/* ================================================================ */
             CMD        PROMPT('AFP/DDS print quality test')

             PARM       KWD(OUTQ) TYPE(OUTQ) DFT(*PANEL) +
                          SNGVAL((*PANEL) (*JOB)) +
                          PROMPT('Output queue')

             PARM       KWD(SECTIONS) TYPE(*CHAR) LEN(10) RSTD(*YES) +
                          DFT(*STD) VALUES(*PALETTE *RESOURCES +
                          *ATTR *GRAPHICS *IMAGES *UNICODE +
                          *BARCODES *TRAYS *FONTCOL) +
                          SNGVAL((*STD) (*ALL)) +
                          MAX(9) PROMPT('Sections to print')

             PARM       KWD(COPIES) TYPE(*INT2) DFT(1) RANGE(1 99) +
                          PROMPT('Copies')

             PARM       KWD(HOLD) TYPE(*CHAR) LEN(4) RSTD(*YES) +
                          DFT(*NO) VALUES(*NO *YES) +
                          PROMPT('Hold spooled file')

             PARM       KWD(DUPLEX) TYPE(*CHAR) LEN(7) RSTD(*YES) +
                          DFT(*NO) VALUES(*NO *YES *TUMBLE) +
                          PROMPT('Print on both sides')

             PARM       KWD(PDF) TYPE(*CHAR) LEN(128) DFT(*NONE) +
                          SPCVAL((*NONE)) CASE(*MIXED) +
                          PROMPT('PDF file to create')

             PARM       KWD(SAMPLE) TYPE(*CHAR) LEN(48) DFT(*DFT) +
                          SPCVAL((*DFT)) CASE(*MIXED) +
                          PROMPT('Sample text of the palette')

             PARM       KWD(IMGDIR) TYPE(*CHAR) LEN(128) DFT(*DFT) +
                          SPCVAL((*DFT)) CASE(*MIXED) +
                          PROMPT('IFS folder of the images')

             PARM       KWD(DRAWER) TYPE(*INT2) DFT(*DFT) RANGE(1 255) +
                          SPCVAL((*DFT 0) (*E1 -1)) +
                          PROMPT('Drawer for all pages')

             PARM       KWD(TRAYS) TYPE(*INT2) DFT(*STD) RANGE(1 255) +
                          SPCVAL((*E1 -1)) SNGVAL((*STD -2)) MAX(8) +
                          PROMPT('Drawers of the tray pages')

             PARM       KWD(OUTBIN) TYPE(*INT4) DFT(*DEVD) +
                          RANGE(1 65535) SPCVAL((*DEVD 0)) +
                          PROMPT('Output bin')

             PARM       KWD(TRAYBINS) TYPE(*INT4) DFT(*FILE) +
                          RANGE(1 65535) SNGVAL((*FILE 0)) MAX(8) +
                          PROMPT('Output bins of the tray pages')

 OUTQ:       QUAL       TYPE(*NAME) LEN(10)
             QUAL       TYPE(*NAME) LEN(10) DFT(*LIBL) +
                          SPCVAL((*LIBL) (*CURLIB)) PROMPT('Library')
