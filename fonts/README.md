# User TrueType fonts for AFP printing on IBM i

The Unicode page of PRTAFPTST has rows for two fonts that do not come with IBM i:

- **Noto Emoji**: monochrome outline emoji from Google, SIL Open Font Licence 1.1;
- **GNU Unifont** with **Unifont Upper**: a bitmap-style font for almost every script of the Basic Multilingual Plane and beyond, GPL-2+ with the font embedding exception.

When the fonts are not installed, those rows say "(not installed)". This folder holds the two scripts that make them usable. The fonts themselves are not part of this repository; download them from their projects.

## What IBM i needs

- **Static TrueType outlines (glyf).** IBM i renders no variable fonts, no CFF outlines and no colour layers. A TrueType font holds at most 65,535 glyphs, so no single font covers all of Unicode; Unifont plus Unifont Upper is the widest pair.
- **A resource access table** `IBM_DataObjectFont.rat` in the folder of the fonts. IBM i finds TrueType fonts by name through this table, one table per folder; it is normally written by the IBM AFP Resource Installer. The folders searched are:
  - the folders in the environment variable `QIBM_FONT_RESOURCES_PATH`, separated by colons;
  - `/QIBM/UserData/OS400/Fonts/TTFonts`;
  - `/QIBM/ProdData/OS400/Fonts/TTFonts`, where the WT fonts of option 43 live.

## Steps

1. On a PC with Python 3 and `pip install fonttools`, convert the downloaded fonts:
   ```
   python3 mkfonts.py NotoEmoji-VariableFont_wght.ttf unifont-15.1.05.otf unifont_upper-15.1.05.otf out
   ```
   This writes `NotoEmoji-Regular.ttf` (static, weight 400), `unifont.ttf` and `unifont_upper.ttf` (CFF converted to glyf).
2. Write the resource access table in the same folder. `>` links a font to an extension font, so `FONTNAME('Unifont')` also finds the glyphs of Unifont Upper on printers that follow links:
   ```
   cd out
   python3 ../mkrat.py IBM_DataObjectFont.rat "Noto Emoji=NotoEmoji-Regular.ttf" "Unifont=unifont.ttf>Unifont Upper" "Unifont Upper=unifont_upper.ttf"
   ```
   The table format was reproduced from the table IBM ships in `/QIBM/ProdData/OS400/Fonts/TTFonts`.
3. Copy the three fonts and the table, in binary, to a folder on the IFS, for example `/home/me/fonts`.
4. Use them for your own job only: no system change, enough for `CPYSPLF ... WSCST(*PDF)` and for `OVRPRTF TOSTMF` previews in that job.
   ```
   ADDENVVAR ENVVAR(QIBM_FONT_RESOURCES_PATH) VALUE('/home/me/fonts') LEVEL(*JOB) REPLACE(*YES)
   PRTAFPTST OUTQ(*JOB) SECTIONS(*UNICODE) PDF('/home/me/unicode.pdf')
   ```
5. Or use them for real printers, system-wide. A printer converts in the writer job, which does not see a variable at job level. Copy the files to `/QIBM/UserData/OS400/Fonts/TTFonts` and give `*PUBLIC` data authority `*R`; this needs the authority to change that folder. Keep only one `IBM_DataObjectFont.rat` there and list every font of the folder in it. Restart a writer that does not pick the fonts up.

## What they do

- **Host Print Transform** prints Noto Emoji and Unifont and follows the link from Unifont to Unifont Upper.
- **The IBM i PDF (Transform Services)** embeds both fonts but does not follow the link, so the glyphs of Unifont Upper are boxes there.
- **In both:**
  - flags print as two letters, because the font's ligatures are not applied;
  - emoji sequences (skin tones, families) are not composed;
  - single emoji are fine.
