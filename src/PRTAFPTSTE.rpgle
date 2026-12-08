     H*PARMS DFTACTGRP(*NO) ACTGRP(*NEW) DBGVIEW(*SOURCE)
      *=================================================================
      *  PRTAFPTSTE - AFP / DDS print quality test: the print engine
      *-----------------------------------------------------------------
      *  Part of PRTAFPTST (https://github.com/cesco030/PRTAFPTST),
      *  MIT licence. Started by the command PRTAFPTST (program
      *  PRTAFPTSTR); not meant to be called by itself.
      *
      *  Produces an *AFPDS spooled file (printer file PRTAFPTSTP) with:
      *   - FGID font palette (FONT): fixed pitch, typographic,
      *     scalable outlines with *POINTSIZE height/width
      *   - AFP resources: FNTCHRSET (raster + scalable CZ6200), CDEFNT
      *   - AFP Font Collection (5733-B45): installed options, outline
      *     fonts of QFNT18 next to the FGID they replace
      *   - attributes: UNDERLINE, HIGHLIGHT, EDTCDE, CHRSIZ, TXTRTT,
      *     COLOR (named, RGB, CMYK, CIELAB, HIGHLIGHT), point sizes
      *   - graphics: LINE (widths/colours), 18 cm ruler in 1 mm,
      *     resolution gratings, nested/coloured BOX, grid table,
      *     grey scale and colour patches
      *   - bar codes: CODE128 (1D) + QR Code (2D)
      *   - HPT NOTE (PCL, e.g. *HPCOLORLJ): only the named colours
      *     BLK..YLW print in colour (PTOCA PT1); *RGB/*CMYK/*CIELAB/
      *     *HIGHLIGHT (PT3 extended colour) print black. JPEG/TIFF ok.
      *   - IFS images (AFPRSC): b/w TIFF G4 logo, colour JPEG logo,
      *     colour test chart (folder given by the caller)
      *   - Unicode page: UTF-16 CCSID 1200 with FONTNAME (WT Sans, ME,
      *     SC, TW, J, K, IN, SEA) and UNISCRIPT for Arabic/Hindi/Thai
      *   - optional: CODE39, EAN13, DATAMATRIX, PDF417, QR ECC H, ITF
      *
      *  Parameters: output queue name, extra bar codes 'Y'/'N', options
      *  (data structure prtAfpOpt_t in PRTAFPTSTH.rpgleinc).
      *  Character data of the test pages is in CCSID 1144 (Latin-1
      *  with euro): build with TGTCCSID(1144), see build.sh.
      *=================================================================
       ctl-opt dftactgrp(*no) actgrp(*new)
               option(*srcstmt:*nodebugio:*nounref)
               datedit(*ymd-) decedit('0.')
               ccsid(*ucs2 : 1200);

       dcl-f PRTAFPTSTP printer usropn;

      /copy 'PRTAFPTSTH.rpgleinc'

       dcl-pr qcmdexc extpgm('QCMDEXC');
         cmd char(512) const;
         cmdLen packed(15:5) const;
       end-pr;

       dcl-ds pgmSts psds qualified;
         pgmName char(10) pos(1);
         jobName char(10) pos(244);
         jobUser char(10) pos(254);
         jobNbr  char(6)  pos(264);
       end-ds;

       // ---- layout constants (cm) -----------------------------------
       dcl-c MAX_Y 27.700;
       // content limit (footer at 28.2)
       dcl-c TOP_Y 4.300;
       // content start below the header
       dcl-c ROW_H 0.520;
       // palette row height

       // euro sign in CCSID 1144 (the IFS source is cp850, no euro)
       dcl-c EURO x'9F';

       dcl-s y        packed(7:3);
       dcl-s pageNo   int(10) inz(0);
       dcl-s subject  varchar(200);
       dcl-s outq     char(10) inz('*DFT');
       dcl-s extra    char(1)  inz('N');
       dcl-s cmd      varchar(512);
       dcl-s ts       timestamp;
       // sample text: letters, digits, accented letters, symbols, euro
       // (bytes of CCSID 1144, converted for each kind of font: cvt())
       dcl-s sample   varchar(48) ccsid(*hex);
       // code page of the FGID / TrueType text rows: the code page the
       // print transforms use for CHRID(*DEV), system value QCHRID
       // (Transform Services ignores the CHRID of the printer file)
       dcl-s sysCp    int(10) inz(1144);
       // fixed-layout pages: no extra space before sections
       dcl-s fixedPage ind inz(*off);
       // IFS folder of the test images (given by PRTAFPTSTR)
       dcl-s imgDir   varchar(128);
       // effective options (default = everything, like the plain call)
       dcl-ds opt likeds(prtAfpOpt_t) inz;
       // called by PRTAFPTSTR (3 parameters)
       dcl-s fromPanel ind inz(*off);
       // user TrueType fonts found (see fonts/README.md)
       dcl-s haveNoto    ind inz(*off);
       dcl-s haveUnifont ind inz(*off);
       dcl-s trayI       int(10);

       // ---- code page conversion (iconv) ------------------------------
       dcl-ds iconv_t qualified template;
         rtnValue int(10);
         cd       int(10) dim(12);
       end-ds;
       dcl-pr iconvOpen likeds(iconv_t) extproc('iconv_open');
         toCode   pointer value options(*string);
         fromCode pointer value options(*string);
       end-pr;
       dcl-pr iconv uns(10) extproc('iconv');
         cd      likeds(iconv_t) value;
         inBuf   pointer;
         inLeft  uns(10);
         outBuf  pointer;
         outLeft uns(10);
       end-pr;
       dcl-pr iconvClose int(10) extproc('iconv_close');
         cd likeds(iconv_t) value;
       end-pr;

       dcl-pi *n;
         pOutq  char(10) options(*nopass);
         pExtra char(1)  options(*nopass);
         pOpt   likeds(prtAfpOpt_t) options(*nopass);
       end-pi;

       // ---- parameters ----------------------------------------------
       opt.outqLib = '*LIBL';
       opt.secPal  = 'Y';
       opt.secRes  = 'Y';
       opt.secAttr = 'Y';
       opt.secGraf = 'Y';
       opt.secImg  = 'Y';
       opt.secUni  = 'Y';
       opt.secFcol = 'Y';
       opt.copies  = 1;
       opt.hold    = ' ';
       opt.duplex  = ' ';
       if %parms() >= 1;
         if pOutq <> *blanks;
           outq = pOutq;
         endif;
       endif;
       if %parms() >= 2;
         if pExtra = 'Y' or pExtra = 'y';
           extra = 'Y';
         endif;
       endif;
       if %parms() >= 3;
         fromPanel = *on;
         opt = pOpt;
         if opt.outqLib = *blanks;
           opt.outqLib = '*LIBL';
         endif;
       endif;
       opt.rc  = '0';
       opt.msg = *blanks;
       ts = %timestamp();
       sample = 'AaBbCcGgQq 0123456789 àèéìòù ' + EURO + '£$@#&% ÀÉ';
       if opt.sampleTxt <> *blanks;
         sample = %trimr(opt.sampleTxt);
       endif;
       haveNoto    = fontInstalled('NotoEmoji-Regular.ttf');
       haveUnifont = fontInstalled('unifont.ttf')
                     and fontInstalled('unifont_upper.ttf');
       // code page of the system character identifier (QCHRID), found
       // by PRTAFPTSTR
       if opt.sysCp > 0;
         sysCp = opt.sysCp;
       endif;
       imgDir = %trim(opt.imgDir);
       // no image folder: no images page
       if imgDir = '';
         opt.secImg = 'N';
       endif;

       // ---- printer file override (queue, copies, hold, duplex) ------
       cmd = 'OVRPRTF FILE(PRTAFPTSTP)';
       if outq <> '*DFT' and outq <> '*JOB';
         cmd += ' OUTQ(' + %trim(opt.outqLib) + '/' + %trim(outq) + ')';
       endif;
       if opt.copies >= 1 and opt.copies <= 255;
         cmd += ' COPIES(' + %char(opt.copies) + ')';
       endif;
       if opt.hold = 'Y';
         cmd += ' HOLD(*YES)';
       elseif opt.hold = 'N';
         cmd += ' HOLD(*NO)';
       endif;
       if opt.duplex <> *blanks;
         cmd += ' DUPLEX(' + %trim(opt.duplex) + ')';
       endif;
       if opt.drawer <> *blanks;
         cmd += ' DRAWER(' + %trim(opt.drawer) + ')';
       endif;
       if opt.outBin > 0;
         cmd += ' OUTBIN(' + %char(opt.outBin) + ')';
       endif;
       // no print text of the job over the footer
       cmd += ' PRTTXT(*BLANK) OVRSCOPE(*ACTGRPDFN)';
       monitor;
         qcmdexc(cmd : %len(cmd));
       on-error;
         fail('Override failed: check output queue ' + %trim(outq));
         if fromPanel;
           pOpt = opt;
         endif;
         *inlr = *on;
         return;
       endmon;

       monitor;
         open PRTAFPTSTP;
       on-error;
         fail('Cannot open PRTAFPTSTP (invalid queue or printer file)');
         if fromPanel;
           pOpt = opt;
         endif;
         *inlr = *on;
         return;
       endmon;

       // =============== pages 1..n : font palette ======================
       if opt.secPal = 'Y' or opt.secRes = 'Y';
         startPage('Font palette - FONT keyword (FGID) and AFP resources');
         if opt.secPal = 'Y';
           fontPalette();
         endif;
         if opt.secRes = 'Y';
           afpResources();
         endif;
         endPage();
       endif;

       // =============== text attributes / colours / point sizes ========
       if opt.secAttr = 'Y';
         startPage('Text attributes: UNDERLINE HIGHLIGHT EDTCDE CHRSIZ ' +
                   'TXTRTT COLOR + point sizes');
         attributesPage();
         endPage();
       endif;

       // =============== graphics and bar codes =========================
       if opt.secGraf = 'Y';
         startPage('Graphics: LINE, ruler, resolution, BOX, greys, ' +
                   'colours + 1D/2D bar codes');
         graphicsPage();
         endPage();
       endif;

       // =============== IFS images (AFPRSC) ============================
       if opt.secImg = 'Y';
         startPage('IFS images with AFPRSC: b/w TIFF G4 logo, colour ' +
                   'JPEG logo, test chart');
         imagesPage();
         endPage();
       endif;

       // =============== Unicode / international (UTF-16) ===============
       if opt.secUni = 'Y';
         startPage('Unicode / international: UTF-16 CCSID 1200, ' +
                   'TrueType fonts Option 43, UNISCRIPT');
         unicodePage();
         endPage();
       endif;

       // =============== extra bar codes (optional) =====================
       if extra = 'Y';
         startPage('Extra bar codes: CODE39 EAN13 DATAMATRIX ' +
                   'PDF417 QR(H) ITF');
         extraBarcodes();
         endPage();
       endif;

       // =============== AFP Font Collection (5733-B45) ================
       if opt.secFcol = 'Y';
         startPage('AFP Font Collection for IBM i (5733-B45): ' +
                   'outline fonts');
         fontCollectionPage();
         endPage();
       endif;

       // =============== paper trays (optional) ========================
       if opt.secTray = 'Y';
         for trayI = 1 to opt.trayNbr;
           trayPage(trayI);
         endfor;
       endif;

       close PRTAFPTSTP;
       if fromPanel;
         opt.msg = 'Spooled file created: ' + %char(pageNo) + ' pages';
         pOpt = opt;
       endif;
       *inlr = *on;
       return;

      *=================================================================
      * Failure: message to the caller (panel) or DSPLY
      *=================================================================
       dcl-proc fail;
         dcl-pi *n;
           text varchar(78) const;
         end-pi;
         dcl-s lkShort char(52);

         opt.rc  = 'E';
         opt.msg = text;
         if not fromPanel;
           lkShort = text;
           dsply lkShort;
         endif;
       end-proc;

      *=================================================================
      * Page header
      *=================================================================
       dcl-proc startPage;
         dcl-pi *n;
           subj varchar(200) const;
         end-pi;

         pageNo += 1;
         subject = subj;
         HTITLE = 'PRTAFPTST - AFP / DDS print quality test';
         HSUB1  = subj;
         HSUB2  = 'Job ' + %trim(pgmSts.jobNbr) + '/'
                + %trim(pgmSts.jobUser) + '/' + %trim(pgmSts.jobName)
                + '  -  PRTF PRTAFPTSTP  DEVTYPE(*AFPDS)  UOM(*CM)  A4';
         HPAGE  = 'Page ' + %char(pageNo);
         HPRT   = 'OUTQ: ' + %trim(outq);
         HDATE  = %char(%date(ts) : *iso) + '  '
                + %char(%time(ts) : *hms);
         write HDR;
         y = TOP_Y;
         fixedPage = *off;
       end-proc;

      *=================================================================
      * Page footer + ENDPAGE
      *=================================================================
       dcl-proc endPage;
         FTXT = 'PRTAFPTST page ' + %char(pageNo)
              + ' - if this line is readable the bottom margin is OK'
              + ' - print at 100% (no fit-to-page)';
         write FTR;
       end-proc;

      *=================================================================
      * Page break when the remaining space is not enough
      *=================================================================
       dcl-proc need;
         dcl-pi *n;
           h packed(7:3) const;
         end-pi;

         if y + h > MAX_Y;
           endPage();
           startPage(subject);
         endif;
       end-proc;

      *=================================================================
      * Section title (with rule) at the current position
      *=================================================================
       dcl-proc section;
         dcl-pi *n;
           title varchar(200) const;
           descr varchar(200) const;
         end-pi;

         // space before the section (not at the top of the page)
         if not fixedPage and y > TOP_Y + 0.010;
           y += 0.250;
         endif;
         need(1.150 + ROW_H);
         STXT = title;
         SDSC = descr;
         SY   = y + 0.400;
         SLY  = y + 0.550;
         SDY  = y + 0.920;
         write SECT;
         y += 1.150;
       end-proc;

      *=================================================================
      * Palette row: FGID with *POINTSIZE (height / width)
      *=================================================================
       dcl-proc fontRow;
         dcl-pi *n;
           fgid char(10) const;
           ps   packed(4:1) const;
           pw   packed(4:1) const;
           name varchar(80) const;
           prop varchar(14) const;
         end-pi;

         need(ROW_H);
         FLBL = %trim(fgid) + '  ' + name;
         if pw <> ps;
           FLBL = %trimr(FLBL) + ' ' + %char(ps) + '/' + %char(pw) + 'pt';
         else;
           FLBL = %trimr(FLBL) + ' ' + %char(ps) + 'pt';
         endif;
         FPRP = prop;
         FSMP = cvt(sample : sysCp);
         FFNT = %trim(fgid);
         FPS  = ps;
         FPW  = pw;
         FY   = y + 0.370;
         FLY  = y + 0.495;
         write FROW;
         y += ROW_H;
       end-proc;

      *=================================================================
      * Palette row: FGID without *POINTSIZE (the FGID sets the size)
      *=================================================================
       dcl-proc fixedRow;
         dcl-pi *n;
           fgid char(10) const;
           name varchar(80) const;
           prop varchar(14) const;
           // other sample text (CCSID 1144), e.g. for OCR fonts
           txt  varchar(48) ccsid(*hex) const options(*nopass);
         end-pi;

         need(ROW_H);
         NLBL = %trim(fgid) + '  ' + name;
         NPRP = prop;
         if %parms() >= 4;
           NSMP = cvt(txt : sysCp);
         else;
           NSMP = cvt(sample : sysCp);
         endif;
         NFNT = %trim(fgid);
         NY   = y + 0.370;
         NLY  = y + 0.495;
         write NROW;
         y += ROW_H;
       end-proc;

      *=================================================================
      * FNTCHRSET row (character set + code page)
      *=================================================================
       dcl-proc charsetRow;
         dcl-pi *n;
           chs  char(8) const;
           cdp  char(8) const;
           ps   packed(4:1) const;
           pw   packed(4:1) const;
           name varchar(80) const;
           prop varchar(14) const;
           // other sample text (bytes of the code page cdp as they are)
           txt  varchar(48) ccsid(*hex) const options(*nopass);
         end-pi;
         dcl-s h packed(7:3);

         // taller row for large sizes (1 pt = 0.03528 cm)
         h = ps * 0.03528 * 1.25 + 0.160;
         if h < ROW_H;
           h = ROW_H;
         endif;
         need(h);
         CLBL = %trim(chs) + '  ' + name;
         CPRP = prop;
         if %parms() >= 7;
           CSMP = txt;
         elseif ps > 12;
           CSMP = cvt('AaBbGg 0123 àèé ' + EURO + '£' : 1144);
         else;
           CSMP = cvt(sample : 1144);
         endif;
         CCS  = chs;
         CCP  = cdp;
         CPS  = ps;
         CPW  = pw;
         CY   = y + h - 0.160;
         CLY  = y + h - 0.030;
         write CROW;
         y += h;
       end-proc;

      *=================================================================
      * CDEFNT row (coded font)
      *=================================================================
       dcl-proc codedRow;
         dcl-pi *n;
           cf   char(8) const;
           name varchar(80) const;
           prop varchar(14) const;
         end-pi;

         need(ROW_H);
         DLBL = %trim(cf) + '  ' + name;
         DPRP = prop;
         // the coded fonts X0... bring their own code page (T1D0BASE)
         DSMP = sample;
         DCF  = cf;
         DY   = y + 0.370;
         DLY  = y + 0.495;
         write DROW;
         y += ROW_H;
       end-proc;

      *=================================================================
      * TrueType row (FONTNAME): the sample is sent as UTF-16
      *=================================================================
       dcl-proc ttRow;
         dcl-pi *n;
           fnt  varchar(32) const;
           ps   packed(4:1) const;
           prop varchar(14) const;
         end-pi;

         need(ROW_H);
         TLBL = fnt + ' ' + %char(ps) + 'pt';
         TPRP = prop;
         TSMP = cvtUcs2(sample);
         TFNT = fnt;
         TPS  = ps;
         TY   = y + 0.370;
         TLY  = y + 0.495;
         write TROW;
         y += ROW_H;
       end-proc;

      *=================================================================
      * Font palette. The FGID tables are from IBM "Font global
      * identifiers"; the 3rd column states the font properties:
      *   mono = monospaced (fixed pitch), prop = proportional;
      *   serif / sans (sans serif) / script / OCR / blackletter
      *=================================================================
       dcl-proc fontPalette;

         section('A) Monospaced 10 cpi - FONT(fgid), the FGID sets the size' :
                 'Columns: FGID + name / properties / sample. 10 cpi = ' +
                 'about 12 pt. HPT maps every FGID to a printer PCL font');
         fixedRow('11'   : 'Courier 10'          : 'mono serif');
         fixedRow('46'   : 'Courier Bold 10'     : 'mono serif');
         fixedRow('18'   : 'Courier Italic 10'   : 'mono serif');
         fixedRow('12'   : 'Prestige 10'         : 'mono serif');
         fixedRow('20'   : 'Pica 10'             : 'mono serif');
         fixedRow('41'   : 'Roman Text 10'       : 'mono serif');
         fixedRow('42'   : 'Serif 10'            : 'mono serif');
         fixedRow('43'   : 'Serif Italic 10'     : 'mono serif');
         fixedRow('40'   : 'Gothic 10'           : 'mono sans');
         fixedRow('39'   : 'Gothic Bold 10'      : 'mono sans');
         fixedRow('36'   : 'Letter Gothic 10'    : 'mono sans');
         fixedRow('5'    : 'Orator 10'           : 'mono caps');
         fixedRow('38'   : 'Orator Bold 10'      : 'mono caps');
         fixedRow('3'    : 'OCR-B 10'            : 'mono OCR');
         fixedRow('19'   : 'OCR-A 10'            : 'mono OCR');

         section('B) Monospaced 12 cpi - FONT(fgid)' :
                 '12 cpi = about 10 pt: the classic business-report size');
         fixedRow('85'   : 'Courier 12'          : 'mono serif');
         fixedRow('92'   : 'Courier Italic 12'   : 'mono serif');
         fixedRow('86'   : 'Prestige 12'         : 'mono serif');
         fixedRow('111'  : 'Prestige Bold 12'    : 'mono serif');
         fixedRow('112'  : 'Prestige Italic 12'  : 'mono serif');
         fixedRow('70'   : 'Serif 12'            : 'mono serif');
         fixedRow('72'   : 'Serif Bold 12'       : 'mono serif');
         fixedRow('71'   : 'Serif Italic 12'     : 'mono serif');
         fixedRow('87'   : 'Letter Gothic 12'    : 'mono sans');
         fixedRow('110'  : 'Letter Gothic Bold 12' : 'mono sans');
         fixedRow('109'  : 'Letter Gothic Ital. 12' : 'mono sans');
         fixedRow('66'   : 'Gothic 12'           : 'mono sans');
         fixedRow('69'   : 'Gothic Bold 12'      : 'mono sans');
         fixedRow('68'   : 'Gothic Italic 12'    : 'mono sans');
         fixedRow('84'   : 'Script 12'           : 'mono script');

         section('C) Monospaced 15-20 cpi (condensed) - FONT(fgid)' :
                 '15 cpi = about 8 pt, 17 cpi = about 7 pt, ' +
                 '20 cpi = about 6 pt: wide reports on A4');
         fixedRow('223'  : 'Courier 15'          : 'mono serif');
         fixedRow('221'  : 'Prestige 15'         : 'mono serif');
         fixedRow('229'  : 'Serif 15'            : 'mono serif');
         fixedRow('222'  : 'Gothic 15'           : 'mono sans');
         fixedRow('230'  : 'Gothic 15 (2)'       : 'mono sans');
         fixedRow('252'  : 'Courier 17'          : 'mono serif');
         fixedRow('253'  : 'Courier Bold 17'     : 'mono serif');
         fixedRow('256'  : 'Prestige 17'         : 'mono serif');
         fixedRow('281'  : 'Gothic Text 20'      : 'mono sans');
         fixedRow('283'  : 'Letter Gothic 20'    : 'mono sans');

         section('D) Proportional PSM (mixed pitch) - FONT(fgid)' :
                 'Typewriter-era proportional fonts, size about 10-12 pt ' +
                 'fixed by the FGID');
         fixedRow('160'  : 'Essay'               : 'prop serif');
         fixedRow('162'  : 'Essay Italic'        : 'prop serif');
         fixedRow('163'  : 'Essay Bold'          : 'prop serif');
         fixedRow('164'  : 'Prestige PSM'        : 'prop serif');
         fixedRow('186'  : 'Press Roman'         : 'prop serif');
         fixedRow('174'  : 'Gothic PSM'          : 'prop sans');

         section('E) Typographic fonts in registered sizes - FONT(fgid ' +
                 '(*POINTSIZE))' :
                 'Real typefaces on IPDS printers with those fonts; HPT and ' +
                 'PDF substitute the nearest resident font');
         fontRow('1051'  : 10.0 : 10.0 : 'Sonoran Serif'      : 'prop serif');
         fontRow('5687'  : 10.0 : 10.0 : 'Times Roman'        : 'prop serif');
         fontRow('5707'  : 12.0 : 12.0 : 'Times Roman Bold'   : 'prop serif');
         fontRow('5815'  : 10.0 : 10.0 : 'Times Roman Italic' : 'prop serif');
         fontRow('6199'  : 10.0 : 10.0 : 'Palatino'           : 'prop serif');
         fontRow('8503'  : 10.0 : 10.0 : 'Baskerville'        : 'prop serif');
         fontRow('4919'  : 10.0 : 10.0 : 'Goudy'              : 'prop serif');
         fontRow('16951' : 10.0 : 10.0 : 'Century Schoolbook' : 'prop serif');
         fontRow('34103' : 10.0 : 10.0 : 'Helvetica'          : 'prop sans');
         fontRow('34123' : 10.0 : 10.0 : 'Helvetica Bold'     : 'prop sans');
         fontRow('33335' : 10.0 : 10.0 : 'Optima'             : 'prop sans');
         fontRow('33591' : 10.0 : 10.0 : 'Futura'             : 'prop sans');
         fontRow('37431' : 12.0 : 12.0 : 'Old English'        :
                 'blackletter');
         fontRow('41783' : 12.0 : 12.0 : 'Coronet Cursive'    : 'prop script');

         section('F) Scalable outline fonts - FONT(fgid (*POINTSIZE h w))' :
                 'Any size; different h/w = condensed/expanded. The most ' +
                 'portable choice for HP (HPT) and PDF');
         fontRow('416'   : 11.0 : 11.0 : 'Courier'             : 'mono serif');
         fontRow('420'   : 11.0 : 11.0 : 'Courier Bold'        : 'mono serif');
         fontRow('424'   : 11.0 : 11.0 : 'Courier Italic'      : 'mono serif');
         fontRow('428'   : 11.0 : 11.0 : 'Courier Bold Italic' : 'mono serif');
         fontRow('432'   : 11.0 : 11.0 : 'Prestige'            : 'mono serif');
         fontRow('318'   : 11.0 : 11.0 : 'Prestige Bold'       : 'mono serif');
         fontRow('319'   : 11.0 : 11.0 : 'Prestige Italic'     : 'mono serif');
         fontRow('304'   : 10.0 : 10.0 : 'Gothic Text'         : 'mono sans');
         fontRow('400'   : 10.0 : 10.0 : 'Gothic'              : 'mono sans');
         fontRow('404'   : 10.0 : 10.0 : 'Letter Gothic Bold'  : 'mono sans');
         fontRow('305'   : 10.0 : 10.0 : 'OCR-A'               : 'mono OCR');
         fontRow('306'   : 10.0 : 10.0 : 'OCR-B'               : 'mono OCR');
         fontRow('2304'  : 11.0 : 11.0 : 'Helvetica'           : 'prop sans');
         fontRow('2305'  : 11.0 : 11.0 : 'Helvetica Bold'      : 'prop sans');
         fontRow('2306'  : 11.0 : 11.0 : 'Helvetica Italic'    : 'prop sans');
         fontRow('2307'  : 11.0 : 11.0 : 'Helvetica Bold Ital.' : 'prop sans');
         fontRow('2304'  : 11.0 :  7.0 : 'Helvetica condensed' : 'prop sans');
         fontRow('2304'  :  8.0 : 11.0 : 'Helvetica expanded'  : 'prop sans');
         fontRow('2308'  : 11.0 : 11.0 : 'Times New Roman'     : 'prop serif');
         fontRow('2309'  : 11.0 : 11.0 : 'Times NR Bold'       : 'prop serif');
         fontRow('2310'  : 11.0 : 11.0 : 'Times NR Italic'     : 'prop serif');
         fontRow('2311'  : 11.0 : 11.0 : 'Times NR Bold Italic' : 'prop serif');

         section('G) TrueType fonts - FONTNAME(''name'' (*POINTSIZE n))' :
                 'IBM i Option 43 WorldType fonts: full Unicode text ' +
                 '(UTF-16). Duo = monospaced Latin');
         ttRow('WT Sans'      : 11.0 : 'prop sans');
         ttRow('WT Serif'     : 11.0 : 'prop serif');
         ttRow('WT SansDuo'   : 11.0 : 'mono sans');
         ttRow('WT SerifDuo'  : 11.0 : 'mono serif');
         ttRow('WT Sans ME'   : 11.0 : 'prop sans');
         ttRow('WT Serif ME'  : 11.0 : 'prop serif');
         if haveUnifont;
           ttRow('Unifont'    : 11.0 : 'mono bitmap');
         endif;
       end-proc;

      *=================================================================
      * Host AFP resources: FNTCHRSET (QFNTCPL) and CDEFNT
      *=================================================================
       dcl-proc afpResources;

         section('H) FNTCHRSET - raster character sets + code page T1001144' :
                 'Host fonts QFNTCPL (5770SS1 option 8) with the Italian ' +
                 'euro code page (CCSID 1144); sent with the print data');
         charsetRow('C0S0CR10' : 'T1001144' : 10.0 : 10.0 :
                    'Courier 10' : 'mono serif');
         charsetRow('C0S0CB10' : 'T1001144' : 10.0 : 10.0 :
                    'Courier Bold 10' : 'mono serif');
         charsetRow('C0S0CI10' : 'T1001144' : 10.0 : 10.0 :
                    'Courier Italic 10' : 'mono serif');
         charsetRow('C0S0PR10' : 'T1001144' : 10.0 : 10.0 :
                    'Prestige 10' : 'mono serif');
         charsetRow('C0S0PR12' : 'T1001144' : 10.0 : 10.0 :
                    'Prestige 12' : 'mono serif');
         charsetRow('C0D0ST10' : 'T1001144' : 10.0 : 10.0 :
                    'Serif 10' : 'mono serif');
         charsetRow('C0D0RT10' : 'T1001144' : 10.0 : 10.0 :
                    'Roman 10' : 'mono serif');
         charsetRow('C0D0GT10' : 'T1001144' : 10.0 : 10.0 :
                    'Gothic 10' : 'mono sans');
         charsetRow('C0D0GT15' : 'T1001144' : 10.0 : 10.0 :
                    'Gothic Text 15' : 'mono sans');
         charsetRow('C0S0LR12' : 'T1001144' : 10.0 : 10.0 :
                    'Letter Gothic 12' : 'mono sans');
         charsetRow('C0S0LB12' : 'T1001144' : 10.0 : 10.0 :
                    'Letter Gothic Bold 12' : 'mono sans');
         charsetRow('C0S0OR10' : 'T1001144' : 10.0 : 10.0 :
                    'Orator 10' : 'mono caps');
         charsetRow('C0S0SR12' : 'T1001144' : 10.0 : 10.0 :
                    'Script 12' : 'mono script');
         charsetRow('C0D0GP12' : 'T1001144' : 10.0 : 10.0 :
                    'Gothic proportional' : 'prop sans');
         charsetRow('C0S0ESTR' : 'T1001144' : 10.0 : 10.0 :
                    'Essay' : 'prop serif');
         charsetRow('C0S0EBTR' : 'T1001144' : 10.0 : 10.0 :
                    'Essay Bold' : 'prop serif');
         charsetRow('C0S0EITR' : 'T1001144' : 10.0 : 10.0 :
                    'Essay Italic' : 'prop serif');
         charsetRow('C0S0DOTR' : 'T1001144' : 10.0 : 10.0 :
                    'Book' : 'prop serif');
         charsetRow('C0S0BRTR' : 'T1001144' : 10.0 : 10.0 :
                    'Book Bold' : 'prop serif');

         section('I) FNTCHRSET CZ6200 - the only scalable set in QFNTCPL' :
                 'Gothic Text outline, also supported by Host Print ' +
                 'Transform, including width different from height');
         charsetRow('CZ6200' : 'T1001144' :  8.0 :  8.0 : '8 pt' :
                    'mono sans');
         charsetRow('CZ6200' : 'T1001144' : 12.0 : 12.0 : '12 pt' :
                    'mono sans');
         charsetRow('CZ6200' : 'T1001144' : 18.0 : 18.0 : '18 pt' :
                    'mono sans');
         charsetRow('CZ6200' : 'T1001144' : 24.0 : 14.4 :
                    '24 pt / width 14.4' : 'mono sans');

         section('J) CDEFNT - coded fonts (QFNTCPL, prefix X0)' :
                 'A coded font = character set + its own code page ' +
                 '(T1D0BASE, not 1144): accents and euro may differ');
         codedRow('X0CR10'  : 'Courier 10'        : 'mono serif');
         codedRow('X0CB10'  : 'Courier Bold 10'   : 'mono serif');
         codedRow('X0CI10'  : 'Courier Italic 10' : 'mono serif');
         codedRow('X0PR10'  : 'Prestige 10'       : 'mono serif');
         codedRow('X0ST10'  : 'Serif 10'          : 'mono serif');
         codedRow('X0GT10'  : 'Gothic 10'         : 'mono sans');
         codedRow('X0GB12'  : 'Gothic Bold 12'    : 'mono sans');
         codedRow('X0GT15'  : 'Gothic Text 15'    : 'mono sans');
         codedRow('X0LR12'  : 'Letter Gothic 12'  : 'mono sans');
         codedRow('X0OR10'  : 'Orator 10'         : 'mono caps');
         codedRow('X0SR12'  : 'Script 12'         : 'mono script');
         codedRow('X0GP12'  : 'Gothic proportional' : 'prop sans');
         codedRow('X0ESTR'  : 'Essay'             : 'prop serif');
         codedRow('X0DOTR'  : 'Book'              : 'prop serif');
       end-proc;

      *=================================================================
      * AFP Font Collection for IBM i (5733-B45), supplied by IBM at no
      * charge: which options are installed, then the outline fonts of
      * option 1 (library QFNT18, FNTCHRSET CZ....) under the FGID they
      * replace. FONT(fgid) rows show what the printer or transform
      * makes of the FGID; FNTCHRSET rows name the outline itself.
      *=================================================================
       dcl-proc fontCollectionPage;
         dcl-s ocr   varchar(48) ccsid(*hex);
         dcl-s have  ind;

         // OCR fonts: their own code pages (T1000892/T1000893) and
         // glyph sets; letters, digits and a few invariant symbols
         ocr = 'ABCDEFGHIJKLM abcdefgh 0123456789 +-/.';

         section('Installed options of 5733-B45 (font libraries)' :
                 'Checked in QSYS when the page is printed. The print ' +
                 'writers and transforms search these libraries by default');
         libRow('QFNTB45' : '*BASE' :
                'AFP Font Collection V3.1 for IBM i');
         have = libRow('QFNT18' : 'Option 1' :
                       'Outline fonts: Latin, Cyrillic, Greek, Arabic, ' +
                       'Thai... (FNTCHRSET CZ...)');
         libRow('QFNT68' : 'Options 2-5' :
                'Outline fonts: Japanese, Korean, Simplified and ' +
                'Traditional Chinese');
         libRow('QFNT16' : 'Option 6' : 'Raster fonts, 300 pel');
         libRow('QFNT17' : 'Option 7' : 'Raster fonts, 240 pel');
         libRow('QFNT67' : 'Options 8-11' :
                'Raster fonts: Japanese, Korean, Simplified and ' +
                'Traditional Chinese');

         if not have;
           need(4 * ROW_H);
           y += 0.300;
           putText(y + 0.370 : 1.200 : '2305' : 9.0 :
                   'Option 1 (library QFNT18) is not installed: ' +
                   'no outline font to show.');
           y += ROW_H;
           putText(y + 0.370 : 1.200 : '2304' : 8.0 :
                   'IBM supplies 5733-B45 at no charge. Install its ' +
                   '*BASE and option 1, then print this page again:');
           y += ROW_H;
           putText(y + 0.370 : 1.200 : '2304' : 8.0 :
                   'it shows each FGID font next to the outline font ' +
                   'of the same typeface.');
           y += ROW_H;
           fcNotes();
           return;
         endif;

         section('K) Monospaced: FONT(fgid), then the outline of QFNT18' :
                 'Same size: 10 cpi = 12 pt, 12 cpi = 10 pt. Code page ' +
                 'T1001144 (Latin-1 with euro), the OCR fonts their own');
         fixedRow('11'   : 'Courier 10'          : 'mono serif');
         charsetRow('CZ4200' : 'T1001144' : 12.0 : 12.0 :
                    'Courier 12 pt' : 'outline');
         fixedRow('46'   : 'Courier Bold 10'     : 'mono serif');
         charsetRow('CZ4400' : 'T1001144' : 12.0 : 12.0 :
                    'Courier Bold 12 pt' : 'outline');
         fixedRow('12'   : 'Prestige 10'         : 'mono serif');
         charsetRow('CZ7200' : 'T1001144' : 12.0 : 12.0 :
                    'Prestige 12 pt' : 'outline');
         fixedRow('111'  : 'Prestige Bold 12'    : 'mono serif');
         charsetRow('CZ7400' : 'T1001144' : 10.0 : 10.0 :
                    'Prestige Bold 10 pt' : 'outline');
         fixedRow('112'  : 'Prestige Italic 12'  : 'mono serif');
         charsetRow('CZ7300' : 'T1001144' : 10.0 : 10.0 :
                    'Prestige Italic 10 pt' : 'outline');
         fixedRow('87'   : 'Letter Gothic 12'    : 'mono sans');
         charsetRow('CZ5200' : 'T1001144' : 10.0 : 10.0 :
                    'Letter Gothic 10 pt' : 'outline');
         fixedRow('110'  : 'Letter Gothic Bold 12' : 'mono sans');
         charsetRow('CZ5400' : 'T1001144' : 10.0 : 10.0 :
                    'Letter Gothic Bold 10 pt' : 'outline');
         fixedRow('19'   : 'OCR-A 10'            : 'mono OCR' : ocr);
         charsetRow('CZ920A' : 'T1000892' : 12.0 : 12.0 :
                    'OCR-A 12 pt' : 'outline OCR' : ocr);
         fixedRow('3'    : 'OCR-B 10'            : 'mono OCR' : ocr);
         charsetRow('CZ920B' : 'T1000893' : 12.0 : 12.0 :
                    'OCR-B 12 pt' : 'outline OCR' : ocr);

         section('L) Proportional: FONT(fgid), then the outline of QFNT18' :
                 'Helvetica and Times New Roman as outlines, Boldface ' +
                 '(PSM) and Bookmaster');
         fontRow('2304'  : 11.0 : 11.0 : 'Helvetica'      : 'prop sans');
         charsetRow('CZH200' : 'T1001144' : 11.0 : 11.0 :
                    'Helvetica 11 pt' : 'outline');
         fontRow('2305'  : 11.0 : 11.0 : 'Helvetica Bold' : 'prop sans');
         charsetRow('CZH400' : 'T1001144' : 11.0 : 11.0 :
                    'Helvetica Bold 11 pt' : 'outline');
         fontRow('2308'  : 11.0 : 11.0 : 'Times New Roman' : 'prop serif');
         charsetRow('CZN200' : 'T1001144' : 11.0 : 11.0 :
                    'Times New Roman 11 pt' : 'outline');
         fontRow('2310'  : 11.0 : 11.0 : 'Times NR Italic' : 'prop serif');
         charsetRow('CZN300' : 'T1001144' : 11.0 : 11.0 :
                    'Times NR Italic 11 pt' : 'outline');
         fixedRow('159'  : 'Boldface (PSM)'      : 'prop serif');
         charsetRow('CZ8400' : 'T1001144' : 12.0 : 12.0 :
                    'Boldface 12 pt' : 'outline');
         charsetRow('CZB200' : 'T1001144' : 11.0 : 11.0 :
                    'Bookmaster 11 pt' : 'outline');
         charsetRow('CZB300' : 'T1001144' : 11.0 : 11.0 :
                    'Bookmaster Italic 11 pt' : 'outline');
         fcNotes();
       end-proc;

      *=================================================================
      * One row of the 5733-B45 table: library, option, installed?
      *=================================================================
       dcl-proc libRow;
         dcl-pi *n ind;
           lib   varchar(10) const;
           optn  varchar(14) const;
           descr varchar(90) const;
         end-pi;
         dcl-pr access int(10) extproc('access');
           path pointer value options(*string);
           amode int(10) value;
         end-pr;
         dcl-s found ind;

         found = (access('/QSYS.LIB/' + lib + '.LIB' : 0) = 0);
         need(ROW_H);
         putText(y + 0.370 : 1.200 : '2305' : 8.0 : lib);
         putText(y + 0.370 : 3.000 : '2304' : 8.0 : optn);
         putText(y + 0.370 : 5.200 : '2304' : 8.0 : descr);
         if found;
           putText(y + 0.370 : 16.200 : '2305' : 8.0 : 'installed');
         else;
           putText(y + 0.370 : 16.200 : '2304' : 8.0 : 'not installed');
         endif;
         y += ROW_H;
         return found;
       end-proc;

      *=================================================================
      * Notes of the 5733-B45 page
      *=================================================================
       dcl-proc fcNotes;
         dcl-s i int(10);
         dcl-s n varchar(130) dim(6);

         n(1) = 'FONT(fgid) names a typeface by number only: each ' +
                'printer or transform picks its own font for it.';
         n(2) = 'FNTCHRSET(CZ...) names the outline itself; the print ' +
                'writer or transform loads it from QFNT18.';
         n(3) = 'PDF (Transform Services): FONT(fgid) becomes a standard ' +
                'PDF font (Courier, Helvetica, Times), not embedded,';
         n(4) = '  also with 5733-B45 installed; a named FNTCHRSET is ' +
                'put into the PDF, so the typeface is kept.';
         n(5) = 'IPDS printers (PSF) may support only raster or only ' +
                'outline fonts: see the printer documentation.';
         n(6) = '5733-B45 is supplied by IBM at no charge; QFNTCPL ' +
                '(OS option 8) only has 240-pel raster fonts.';
         section('Notes' : 'What the two kinds of row show');
         for i = 1 to %elem(n);
           need(0.420);
           putText(y + 0.330 : 1.200 : '2304' : 8.0 : n(i));
           y += 0.420;
         endfor;
       end-proc;

      *=================================================================
      * Is a user TrueType font installed? Looks for the font file in
      * the folders of QIBM_FONT_RESOURCES_PATH (job/system environment
      * variable, colon separated) and in /QIBM/UserData/OS400/Fonts/
      * TTFonts - the same folders the print transforms search.
      *=================================================================
       dcl-proc fontInstalled;
         dcl-pi *n ind;
           file varchar(64) const;
         end-pi;
         dcl-pr getenv pointer extproc('getenv');
           name pointer value options(*string);
         end-pr;
         dcl-pr access int(10) extproc('access');
           path pointer value options(*string);
           amode int(10) value;
         end-pr;
         dcl-s p     pointer;
         dcl-s path  varchar(1024);
         dcl-s dir   varchar(1024);
         dcl-s i     int(10);

         path = '';
         p = getenv('QIBM_FONT_RESOURCES_PATH');
         if p <> *null;
           path = %str(p) + ':';
         endif;
         path += '/QIBM/UserData/OS400/Fonts/TTFonts:';
         dow %len(path) > 0;
           i = %scan(':' : path);
           dir = %trim(%subst(path : 1 : i - 1));
           if i >= %len(path);
             path = '';
           else;
             path = %subst(path : i + 1);
           endif;
           if dir <> '' and access(dir + '/' + file : 4) = 0;
             return *on;
           endif;
         enddo;
         return *off;
       end-proc;

      *=================================================================
      * Text attributes / colours / point sizes page (fixed layout)
      *=================================================================
       dcl-proc attributesPage;
         dcl-s i  int(10);
         dcl-s sz packed(4:1) dim(8);
         dcl-s yh packed(7:3);
         dcl-s yt packed(7:3);

         // ---- attributes section -------------------------------------
         fixedPage = *on;
         y = 4.300;
         section('Text attributes - UNDERLINE / HIGHLIGHT / EDTCDE' :
                 'Number with EDTCDE(J) (separators from the job decimal ' +
                 'format) and date with EDTCDE(Y)');
         A1NOR = 'Normal 11 pt';
         A1UND = 'Underlined UNDERLINE';
         A1HIG = 'Emphasised HIGHLIGHT';
         A1UHB = 'Bold + UNDERLINE + HIGHLIGHT';
         A1EDJ = -1234567.89;
         A1DTE = %dec(%char(%date(ts) : *eur0) : 8 : 0);
         write ATTR1;

         // ---- CHRSIZ -------------------------------------------------
         y = 7.400;
         section('CHRSIZ - character expansion (IPDS printers only)' :
                 'Font 011 Courier 10 scaled by integer factors; with HPT ' +
                 'the keyword may be ignored');
         A2C12 = 'CHRSIZ 1x2';
         A2C21 = 'CHRSIZ 2x1';
         A2C22 = 'CHRSIZ 2x2';
         A2C33 = '3x3 AB';
         A2C44 = '4x4';
         write ATTR2;

         // ---- TXTRTT + COLOR -----------------------------------------
         y = 12.100;
         section('TXTRTT text rotation (left) - COLOR (right)' :
                 'Red cross = POSITION point (baseline start) of the ' +
                 'rotated text. With HPT only BLK..YLW print in colour');
         A3R0   = 'TXTRTT 0';
         A3R90  = 'TXTRTT 90';
         A3R180 = 'TXTRTT 180';
         A3R270 = 'TXTRTT 270';
         write ATTR3;

         A4N1 = 'BLK';
         A4N2 = 'BLU';
         A4N3 = 'BRN';
         A4N4 = 'GRN';
         A4N5 = 'PNK';
         A4N6 = 'RED';
         A4N7 = 'TRQ';
         A4N8 = 'YLW';
         A4R1 = 'RGB red';
         A4R2 = 'RGB green';
         A4R3 = 'RGB blue';
         A4R4 = 'RGB grey 50';
         A4C1 = 'CMYK C';
         A4C2 = 'CMYK M';
         A4C3 = 'CMYK Y';
         A4C4 = 'CMYK K';
         A4L1 = 'CIELAB red';
         A4L2 = 'CIELAB green';
         A4H1 = 'HIGHL 1 100%';
         A4H2 = 'HIGHL 1 40%';
         write ATTR4;

         // ---- point size ladder Helvetica / Times NR -----------------
         y = 18.500;
         section('Point sizes - FONT(2304) and FONT(2308) with *POINTSIZE' :
                 'Checks sharpness of small sizes and outline quality ' +
                 'of large sizes');
         sz(1) = 6;
         sz(2) = 8;
         sz(3) = 10;
         sz(4) = 12;
         sz(5) = 14;
         sz(6) = 18;
         sz(7) = 24;
         sz(8) = 30;
         yt = 19.500;
         for i = 1 to %elem(sz);
           yh = sz(i) * 0.03528 * 1.25;
           yt += yh;
           PY  = yt;
           PPS = sz(i);
           PTXT = cvt(%char(sz(i)) + ' pt AaGg' + EURO + 'à' : sysCp);

           PX   = 1.200;
           PFNT = '2304';
           write PROW;

           PX   = 10.600;
           PFNT = '2308';
           write PROW;
         endfor;
       end-proc;

      *=================================================================
      * Graphics + bar code page
      *=================================================================
       dcl-proc graphicsPage;
         dcl-s i   int(10);
         dcl-s n   int(10);
         dcl-s g   int(10);
         dcl-s x   packed(7:3);
         dcl-s len packed(7:3);
         dcl-s pitch packed(7:3);
         dcl-s gx  packed(7:3);
         dcl-s wd  packed(5:3) dim(5);

         // ---- LINE ---------------------------------------------------
         fixedPage = *on;
         y = 4.300;
         section('LINE - widths and directions' :
                 'Horizontal: NARROW MEDIUM WIDE 0.05 0.10 0.20 cm');
         write LSPEC;
         // horizontal lines with numeric width
         drawH(7.400 : 1.200 : 8.000 : 0.050);
         drawH(8.000 : 1.200 : 8.000 : 0.100);
         drawH(8.600 : 1.200 : 8.000 : 0.200);
         putLabel(5.650 : 9.500 : '*NARROW 0.022 cm');
         putLabel(6.250 : 9.500 : '*MEDIUM 0.042 cm');
         putLabel(6.850 : 9.500 : '*WIDE 0.064 cm');
         putLabel(7.450 : 9.500 : '0.050 cm');
         putLabel(8.050 : 9.500 : '0.100 cm');
         putLabel(8.650 : 9.500 : '0.200 cm');
         // vertical lines with numeric width
         drawV(5.200 : 14.400 : 3.600 : 0.050);
         drawV(5.200 : 15.200 : 3.600 : 0.100);
         drawV(5.200 : 16.000 : 3.600 : 0.200);
         putLabel(9.250 : 11.900 : 'N');
         putLabel(9.250 : 12.700 : 'M');
         putLabel(9.250 : 13.500 : 'W');
         putLabel(9.250 : 14.250 : '.05');
         putLabel(9.250 : 15.100 : '.10');
         putLabel(9.250 : 15.900 : '.20');
         putLabel(9.250 : 16.600 : 'RGB');
         putLabel(9.250 : 17.250 : 'RED');
         putLabel(9.250 : 17.850 : 'BLU');
         putLabel(9.250 : 18.550 : 'HL');

         // ---- 18 cm ruler + resolution -------------------------------
         y = 9.600;
         section('18 cm ruler (1 mm ticks) and resolution test' :
                 'Measure with a real ruler: 18.0 cm = 100% scale. ' +
                 'Hairlines and gratings check the dpi');
         drawH(11.600 : 1.200 : 18.000 : 0.022);
         for i = 0 to 180;
           x = 1.200 + i * 0.100;
           if %rem(i : 10) = 0;
             len = 0.500;
             putLabel(10.950 : x - 0.060 : %char(%div(i : 10)));
           elseif %rem(i : 5) = 0;
             len = 0.350;
           else;
             len = 0.200;
           endif;
           drawV(11.600 - len : x : len : 0.022);
         endfor;

         // hairlines
         wd(1) = 0.005;
         wd(2) = 0.010;
         wd(3) = 0.015;
         wd(4) = 0.020;
         wd(5) = 0.030;
         for i = 1 to 5;
           drawH(12.000 + i * 0.300 : 1.200 : 4.000 : wd(i));
           putLabel(12.050 + i * 0.300 : 5.400 :
                 'hairline ' + %char(wd(i)) + ' cm');
         endfor;

         // gratings: pitch 1.0 / 0.6 / 0.4 mm (lines 0.022 cm)
         for g = 1 to 3;
           select;
             when g = 1;
               pitch = 0.100;
             when g = 2;
               pitch = 0.060;
             other;
               pitch = 0.040;
           endsl;
           gx = 9.600 + (g - 1) * 3.300;
           n = %int(3.000 / pitch);
           for i = 0 to n;
             drawV(12.200 : gx + i * pitch : 1.100 : 0.022);
           endfor;
           putLabel(13.650 : gx : 'grating pitch ' +
                 %char(pitch * 10) + ' mm');
         endfor;

         // ---- BOX + grid ---------------------------------------------
         y = 14.000;
         section('BOX - widths, colours and document-style grid' :
                 'Nested boxes NARROW MEDIUM WIDE 0.10 0.20 cm; colour ' +
                 'boxes *RGB (PSF/PDF only) and RED/GRN/BLU (HPT too); ' +
                 'edited table');
         write BOXES;
         THCOD = 'Code';
         THDES = 'Description';
         THQTA = 'Qty';
         THIMP = 'Amount';
         T1COD = 'ART-0001';
         T1DES = 'Test bumper';
         T1QTA = 5;
         T1IMP = 125.50;
         T2COD = 'ART-0002';
         T2DES = cvt('Side panel àèéìòù' : sysCp);
         T2QTA = 120;
         T2IMP = 1234567.89;
         T3COD = 'ART-0003';
         T3DES = cvt('Item with ' + EURO + ' and £' : sysCp);
         T3QTA = 999;
         T3IMP = 0.01;
         T4COD = 'TOTAL';
         T4DES = '';
         T4QTA = 1124;
         T4IMP = 1234693.40;
         write TABLE;

         // ---- grey scale + colours -----------------------------------
         y = 20.000;
         section('Grey scale (0-100% coverage) and colour patches' :
                 'Rows 1 and 3: extended colour (*RGB/*CMYK...) PSF/IPDS ' +
                 'and PDF only - black with HPT (PCL). Rows 2 and 4: HPT too');
         // row 2: the same grey scale as a JPEG image
         image('prtafptst_gray.jpg' : '*JFIF' :
               21.700 : 1.200 : 17.500 : 0.450 : 0 : '*ST');
         WG01 = '0%';
         WG02 = '10%';
         WG03 = '20%';
         WG04 = '30%';
         WG05 = '40%';
         WG06 = '50%';
         WG07 = '60%';
         WG08 = '70%';
         WG09 = '80%';
         WG10 = '90%';
         WG11 = '100%';
         CP01 = 'RGB R';
         CP02 = 'RGB G';
         CP03 = 'RGB B';
         CP04 = 'CMYK C';
         CP05 = 'CMYK M';
         CP06 = 'CMYK Y';
         CP07 = 'CMYK K';
         CP08 = 'CIELAB';
         CP09 = 'HIGHL 100';
         CP10 = 'HIGHL 50';
         NC01 = 'BLK';
         NC02 = 'BLU';
         NC03 = 'BRN';
         NC04 = 'GRN';
         NC05 = 'PNK';
         NC06 = 'RED';
         NC07 = 'TRQ';
         NC08 = 'YLW';
         WR1 = 'LINE *RGB';
         WR2 = 'JPEG';
         WR3 = 'extended';
         WR4 = 'named HPT';
         write WEDGE;

         // ---- bar codes ----------------------------------------------
         y = 24.300;
         section('BARCODE - 1D CODE128 and 2D QR Code' :
                 'Check that they scan with a reader / smartphone');
         B1LBL = 'CODE128 h 1.2 cm - module 0.010 in - HRI';
         B1DTA = 'PRTAFPTST-' + %char(%date(ts) : *ymd0) + '-'
               + %trim(pgmSts.jobNbr);
         write BC1D;

         B2LBL = 'QR Code - ECC level M - module 0.025 in';
         B2LB2 = 'content: program, job and date/time';
         B2DTA = 'PRTAFPTST PRINT TEST - JOB ' + %trim(pgmSts.jobNbr)
               + '/' + %trim(pgmSts.jobUser) + '/'
               + %trim(pgmSts.jobName)
               + ' - ' + %char(ts : *iso)
               + ' - OUTQ ' + %trim(outq);
         write BC2D;
       end-proc;

      *=================================================================
      * Images page (AFPRSC) - files in the image folder
      *=================================================================
       dcl-proc imagesPage;

         fixedPage = *on;
         y = 4.300;
         section('Black/white logo (TIFF G4) and colour logo (JPEG)' :
                 'Area 8 x 4 cm, mapping *ST (scale to fit); ' +
                 'files in ' + imgDir);
         image('prtafptst_logo_bw.tif' : '*TIFF' :
               5.800 : 1.200 : 8.000 : 4.000 : 0 : '*ST');
         image('prtafptst_logo_color.jpg' : '*JFIF' :
               5.800 : 10.600 : 8.000 : 4.000 : 0 : '*ST');
         putLabel(10.250 : 1.200 : 'prtafptst_logo_bw.tif - *TIFF G4 300 dpi');
         putLabel(10.250 : 10.600 : 'prtafptst_logo_color.jpg - *JFIF 300 dpi');

         y = 10.800;
         section('Scaling, rotation (*ROTATION) and fine detail' :
                 'Colour logo 4 x 2 cm at 0 and 90 degrees; b/w logo ' +
                 'reduced to 3 x 1.5 and 1.5 x 0.75 cm');
         image('prtafptst_logo_color.jpg' : '*JFIF' :
               12.300 : 1.200 : 4.000 : 2.000 : 0 : '*ST');
         image('prtafptst_logo_color.jpg' : '*JFIF' :
               12.300 : 8.000 : 4.000 : 2.000 : 90 : '*ST');
         image('prtafptst_logo_bw.tif' : '*TIFF' :
               12.300 : 10.800 : 3.000 : 1.500 : 0 : '*ST');
         image('prtafptst_logo_bw.tif' : '*TIFF' :
               12.300 : 14.600 : 1.500 : 0.750 : 0 : '*ST');
         putLabel(16.700 : 1.200 : '4 x 2 cm rot. 0');
         putLabel(16.700 : 5.600 : 'rot. 90 (origin 8.0 cm)');
         putLabel(14.200 : 10.800 : '3 x 1.5 cm');
         putLabel(13.450 : 14.600 : '1.5 x 0.75 cm');

         y = 17.000;
         section('Colour test chart (JPEG 2400 x 1056 px, 300 dpi)' :
                 'Colour bars, hue and grey ramps, skin tones, Siemens ' +
                 'star, text 4-12 pt');
         image('prtafptst_chart.jpg' : '*JFIF' :
               18.400 : 1.200 : 18.000 : 7.920 : 0 : '*ST');
       end-proc;

       dcl-proc image;
         dcl-pi *n;
           name varchar(64) const;
           otyp varchar(10) const;
           py   packed(7:3) const;
           px   packed(7:3) const;
           pw   packed(7:3) const;
           ph   packed(7:3) const;
           rot  int(10) const;
           map  varchar(3) const;
         end-pi;

         IMNAM = name;
         IMTYP = otyp;
         IMY   = py;
         IMX   = px;
         IMW   = pw;
         IMH   = ph;
         IMROT = rot;
         IMPTH = imgDir;
         IMMAP = map;
         write IMG;
         // thin frame around the area (non-rotated images only)
         if rot = 0;
           GBY1 = py;
           GBX1 = px;
           GBY2 = py + ph;
           GBX2 = px + pw;
           GBW  = 0.010;
           write GBOX;
         endif;
       end-proc;

      *=================================================================
      * Extra bar code page
      *=================================================================
       dcl-proc extraBarcodes;

         fixedPage = *on;
         y = 4.300;
         section('Extra bar codes' :
                 'If the printer does not support a symbology the ' +
                 'writer logs an IPDS/HPT error in the job log');
         X1LBL = 'CODE3OF9 h 1.0 cm - ratio 2.5 - *AST';
         X1DTA = 'PRTAFPTST-' + %trim(pgmSts.jobNbr);
         write BCX1;

         X2LBL = 'EAN13 (check digit computed)';
         X2DTA = 800123456789;
         write BCX2;

         X3LBL = 'DATAMATRIX ECC200 - module 0.020 in';
         X3DTA = 'PRTAFPTST DATAMATRIX ' + %char(ts : *iso);
         write BCX3;

         X4LBL = 'PDF417 4 columns - security level 2';
         X4DTA = 'PRTAFPTST PDF417 ' + %char(ts : *iso);
         write BCX4;

         X5LBL = 'QR Code - ECC level H - module 0.020 in';
         X5DTA = 'PRTAFPTST QR ECC H - JOB ' + %trim(pgmSts.jobNbr)
               + ' - ' + %char(ts : *iso);
         write BCX5;

         X6LBL = 'INTERLEAVED 2 OF 5 - 14 digits';
         X6DTA = 12345678901231;
         write BCX6;
       end-proc;

      *=================================================================
      * Unicode page: UTF-16 (CCSID 1200) with TrueType fonts (FONTNAME)
      * Texts generated by tools/gen_uni.py as hex literals u'...'
      *=================================================================
       dcl-proc unicodePage;

         section('Latin, Greek, Cyrillic - WT Sans / WT Serif (WGL4 set)' :
                 'UTF-16 G fields need TrueType fonts (FONTNAME): ' +
                 'FONT(fgid) is not allowed on G fields (CPD7554)');
         putUni('P' : 'English' : 'WT Sans' : 12.0 :
              u'00540068006500200071007500690063006B002000620072'
              + u'006F0077006E00200066006F00780020006A0075006D0070'
              + u'0073');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'006F00760065007200200074006800650020006C0061007A'
              + u'007900200064006F0067');
         putUni('P' : 'Italian' : 'WT Sans' : 12.0 :
              u'0050006500720063006800E900200070006900F900200063'
              + u'006F007300EC003F002000C000E0002000C800E8002000C9'
              + u'00E9002000CC00EC');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'00D200F2002000D900F9002020AC');
         putUni('P' : 'German / French' : 'WT Sans' : 12.0 :
              u'0047007200F600DF0065002000C4007000660065006C0020'
              + u'00DC00620075006E0067002000DF00200152007500760072'
              + u'0065002000C70061');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'004E006F00EB006C');
         putUni('P' : 'Polish' : 'WT Sans' : 12.0 :
              u'005A0061017C00F301420107002000670119015B006C0105'
              + u'0020006A0061017A014400200104010601180141014300D3'
              + u'015A0179017B');
         putUni('P' : 'Czech' : 'WT Serif' : 12.0 :
              u'0050015900ED006C006901610020017E006C00750165006F'
              + u'0075010D006B00FD0020006B016F0148002000FA0070011B'
              + u'006C');
         putUni('P' : '' : 'WT Serif' : 12.0 :
              u'010F00E100620065006C0073006B00E9002000F300640079');
         putUni('P' : 'Greek' : 'WT Sans' : 12.0 :
              u'039A03B103BB03B703BC03AD03C103B1002003BA03CC03C3'
              + u'03BC03B5002003910392039303940395002003B103B203B3'
              + u'03B403B5');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'03A903A303A603A8');
         putUni('P' : 'Russian' : 'WT Sans' : 12.0 :
              u'0421044A04350448044C0020043604350020043504490451'
              + u'0020044D0442043804450020043C044F0433043A04380445');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'044404400430043D0446044304370441043A043804450020'
              + u'04310443043B043E043A');
         putUni('P' : 'Ukrainian / Serbian' : 'WT Serif' : 12.0 :
              u'049004910020040404540020040604560020040704570020'
              + u'040E045E0020040204520020040904590020040A045A0020'
              + u'040F045F');
         putUni('P' : 'WGL4 symbols' : 'WT Sans' : 12.0 :
              u'20AC00A300A520B920BD002000A900AE2122002000B000B1'
              + u'00D700F7226022642265221E221A22110020219021912192'
              + u'2193');
         putUni('P' : '' : 'WT Sans' : 12.0 :
              u'263A2665266626632660266A');
         section('Arabic and Hebrew - WT Sans ME, without and with UNISCRIPT' :
                 'UNISCRIPT joins + orders RTL on HP/IPDS only (the IBM ' +
                 'PDF transform ignores it); pre-shaped text works ' +
                 'everywhere');
         putUni('P' : 'Arabic, no UNISCRIPT' : 'WT Sans ME' : 14.0 :
              u'06450631062D062806270020062806270644063906270644'
              + u'064500200032003000320036');
         putUni('U' : 'Arabic with UNISCRIPT *' : 'WT Sans ME' : 14.0 :
              u'06450631062D062806270020062806270644063906270644'
              + u'064500200032003000320036');
         putUni('R' : 'Arabic UNISCRIPT right-aligned' : 'WT Sans ME' : 14.0 :
              u'063106420645002006270644063706440628002000310032'
              + u'003300340035');
         putUni('U' : 'Hebrew with UNISCRIPT *' : 'WT Sans ME' : 14.0 :
              u'05E905DC05D505DD002005E205D505DC05DD002000320030'
              + u'00320036');
         putUni('P' : 'Arabic pre-shaped' : 'WT Sans ME' : 14.0 :
              u'00320030003200360020FEE2FEDFFE8EFECCFEDFFE8EFE91'
              + u'0020FE8EFE92FEA3FEAEFEE3');
         putUni('P' : 'Arabic pre-shaped' : 'WT Sans ME' : 14.0 :
              u'003100320033003400350020FE90FEE0FEC4FEDFFE8D0020'
              + u'FEE2FED7FEAD');
         putUni('P' : 'Hebrew pre-ordered' : 'WT Sans ME' : 14.0 :
              u'0032003000320036002005DD05DC05D505E2002005DD05D5'
              + u'05DC05E9');
         section('Chinese, Japanese, Korean - WT Sans SC / TW / J / K' :
                 'CJK fonts are 30-40 MB: check print time and output ' +
                 'size');
         putUni('P' : 'Simplified Chinese' : 'WT Sans SC' : 14.0 :
              u'7B804F534E2D6587FF1A4F60597DFF0C4E16754CFF016253'
              + u'53706D4B8BD5');
         putUni('P' : 'Traditional Chinese' : 'WT Sans TW' : 14.0 :
              u'7E419AD44E2D6587FF1A4F60597DFF0C4E16754CFF015217'
              + u'53706E2C8A66');
         putUni('P' : 'Japanese' : 'WT Sans J' : 14.0 :
              u'65E5672C8A9EFF1A30533093306B3061306F4E16754C0020'
              + u'30AB30BF30AB30CA');
         putUni('P' : 'Korean' : 'WT Sans K' : 14.0 :
              u'D55CAD6DC5B4003A0020C548B155D558C138C6940020C138'
              + u'ACC40020C778C1C4');
         section('Complex scripts - UNISCRIPT (ICU, option 39)' :
                 'Devanagari and Thai need shaping; combining characters ' +
                 'are composed');
         putUni('P' : 'Hindi, no UNISCRIPT' : 'WT Sans IN' : 14.0 :
              u'0939093F0928094D09260940003A00200928092E0938094D'
              + u'092409470020092609410928093F092F093E');
         putUni('U' : 'Hindi with UNISCRIPT *' : 'WT Sans IN' : 14.0 :
              u'0939093F0928094D09260940003A00200928092E0938094D'
              + u'092409470020092609410928093F092F093E');
         putUni('U' : 'Thai with UNISCRIPT *' : 'WT Sans SEA' : 14.0 :
              u'0E200E320E290E320E440E170E22003A00200E2A0E270E31'
              + u'0E2A0E140E350E0A0E320E270E420E250E01');
         putUni('U' : 'Combining U+0301 U+0308 *' : 'WT Sans' : 14.0 :
              u'006503010020006103080020006E03030020006303270020'
              + u'006F0302002000280063006F006D0070006F007300650064'
              + u'0029');
         section('Emoji and flags - outside the BMP (UTF-16 surrogate pairs)' :
                 'IBM fonts have no emoji (boxes); Noto Emoji is a user ' +
                 'font (fonts/README.md). A flag = 2 regional letters');
         putUni('P' : 'Emoji (WT Sans)' : 'WT Sans' : 14.0 :
              u'D83DDE000020D83DDE030020D83DDE0D0020D83DDC4D0020'
              + u'D83CDF890020276400202B5000202705');
         if not haveNoto;
           putMissing('Emoji (Noto Emoji)' : 'Noto Emoji');
         else;
           putUni('P' : 'Emoji (Noto Emoji)' : 'Noto Emoji' : 14.0 :
                u'D83DDE000020D83DDE030020D83DDE0D0020D83DDC4D0020'
                + u'D83CDF890020276400202B5000202705');
         endif;
         if not haveNoto;
           putMissing('More emoji (Noto Emoji)' : 'Noto Emoji');
         else;
           putUni('P' : 'More emoji (Noto Emoji)' : 'Noto Emoji' : 14.0 :
                u'D83DDE97002027080020D83CDFE00020D83DDCE60020D83D'
                + u'DCDE0020D83DDCB6002026A00020D83DDD27002026150020'
                + u'D83CDF55');
         endif;
         if not haveNoto;
           putMissing('Flags, plain (Noto Emoji)' : 'Noto Emoji');
         else;
           putUni('P' : 'Flags, plain (Noto Emoji)' : 'Noto Emoji' : 14.0 :
                u'D83CDDEED83CDDF90020D83CDDE8D83CDDFF0020D83CDDE9'
                + u'D83CDDEA0020D83CDDFAD83CDDF80020D83CDDE8D83CDDF3');
         endif;
         if not haveNoto;
           putMissing('Flags, UNISCRIPT (Noto)' : 'Noto Emoji');
         else;
           putUni('U' : 'Flags, UNISCRIPT (Noto) *' : 'Noto Emoji' : 14.0 :
                u'D83CDDEED83CDDF90020D83CDDE8D83CDDFF0020D83CDDE9'
                + u'D83CDDEA0020D83CDDFAD83CDDF80020D83CDDE8D83CDDF3');
         endif;
         putUni('P' : 'BMP symbols (WT Sans SC)' : 'WT Sans SC' : 14.0 :
              u'26052606260E270826002602267B27132717246024612462');
         if not haveNoto;
           putMissing('BMP symbols (Noto Emoji)' : 'Noto Emoji');
         else;
           putUni('P' : 'BMP symbols (Noto Emoji)' : 'Noto Emoji' : 14.0 :
                u'26052606260E270826002602267B27132717246024612462');
         endif;
         section('One font for all scripts - Unifont + Unifont Upper (linked)' :
                 'GNU Unifont: user font (fonts/README.md), monospaced ' +
                 'bitmap style; Unifont Upper adds emoji and rare scripts');
         if not haveUnifont;
           putMissing('Latin / Greek / Cyrillic' : 'Unifont');
         else;
           putUni('P' : 'Latin / Greek / Cyrillic' : 'Unifont' : 12.0 :
                u'0047007200F600DF0065002000E000E800E9002020AC0020'
                + u'039A03B103BB03B703BC03AD03C103B100200421044A0435'
                + u'0448044C');
         endif;
         if not haveUnifont;
           putMissing('Arabic / Hebrew' : 'Unifont');
         else;
           putUni('U' : 'Arabic / Hebrew *' : 'Unifont' : 12.0 :
                u'06450631062D062806270020062806270644063906270644'
                + u'0645002005E905DC05D505DD');
         endif;
         if not haveUnifont;
           putMissing('Chinese / Japanese / Korean' : 'Unifont');
         else;
           putUni('P' : 'Chinese / Japanese / Korean' : 'Unifont' : 12.0 :
                u'4F60597D4E16754C002030533093306B3061306F0020C548'
                + u'B155D558C138C694');
         endif;
         if not haveUnifont;
           putMissing('Hindi / Thai' : 'Unifont');
         else;
           putUni('U' : 'Hindi / Thai *' : 'Unifont' : 12.0 :
                u'0928092E0938094D092409470020092609410928093F092F'
                + u'093E00200E2A0E270E310E2A0E140E35');
         endif;
         if not haveUnifont;
           putMissing('Emoji via linked Upper' : 'Unifont');
         else;
           putUni('P' : 'Emoji via linked Upper' : 'Unifont' : 12.0 :
                u'D83DDE000020D83DDE030020D83DDE0D0020D83DDC4D0020'
                + u'D83CDF890020D83DDE97002027080020D83CDFE0');
         endif;
         if not haveUnifont;
           putMissing('Box drawing / maths' : 'Unifont');
         else;
           putUni('P' : 'Box drawing / maths' : 'Unifont' : 12.0 :
                u'250C2500252C25002510002025020020255E255025610020'
                + u'2514250025342500251800202211222B221A221E22482260');
         endif;
       end-proc;

      *=================================================================
      * User font not installed: one note row in WT Sans
      *=================================================================
       dcl-proc putMissing;
         dcl-pi *n;
           lbl varchar(40) const;
           fnt varchar(32) const;
         end-pi;
         putUni('P' : lbl : 'WT Sans' : 9.0 :
                %ucs2('(' + fnt + ' not installed)'));
       end-proc;

      *=================================================================
      * UTF-16 row: P plain, U with UNISCRIPT, R UNISCRIPT right-aligned
      *=================================================================
       dcl-proc putUni;
         dcl-pi *n;
           kind  char(1) const;
           lbl   varchar(40) const;
           fnt   varchar(32) const;
           ps    packed(4:1) const;
           txt   varucs2(30) ccsid(1200) const;
         end-pi;
         dcl-s h packed(7:3);

         // row height: size x 1.6 (ideographs, marks above/below)
         h = ps * 0.03528 * 1.60 + 0.120;
         need(h);
         select;
           when kind = 'U';
             VLBL = lbl;
             VTXT = txt;
             VFNT = fnt;
             VPS  = ps;
             VY   = y + h - 0.200;
             write UROWU;
           when kind = 'R';
             WLBL = lbl;
             WTXT = txt;
             WFNT = fnt;
             WPS  = ps;
             WY   = y + h - 0.200;
             write UROWR;
           other;
             ULBL = lbl;
             UTXT = txt;
             UFNT = fnt;
             UPS  = ps;
             UY   = y + h - 0.200;
             write UROW;
         endsl;
         y += h;
       end-proc;
      *=================================================================
      * Graphics helpers
      *=================================================================
       dcl-proc drawH;
         dcl-pi *n;
           py packed(7:3) const;
           px packed(7:3) const;
           pl packed(7:3) const;
           pw packed(7:3) const;
         end-pi;
         HLY = py;
         HLX = px;
         HLL = pl;
         HLW = pw;
         write HLINE;
       end-proc;

       dcl-proc drawV;
         dcl-pi *n;
           py packed(7:3) const;
           px packed(7:3) const;
           pl packed(7:3) const;
           pw packed(7:3) const;
         end-pi;
         VLY = py;
         VLX = px;
         VLL = pl;
         VLW = pw;
         write VLINE;
       end-proc;

       dcl-proc putLabel;
         dcl-pi *n;
           py packed(7:3) const;
           px packed(7:3) const;
           txt varchar(80) const;
         end-pi;
         LY = py;
         LX = px;
         LTXT = txt;
         write LBL;
       end-proc;

      *=================================================================
      * Text in CCSID 1144 converted to another EBCDIC CCSID
      *=================================================================
       dcl-proc cvt;
         dcl-pi *n varchar(400) ccsid(*hex);
           text  varchar(400) ccsid(*hex) const;
           toCcsid int(10) const;
         end-pi;
         dcl-ds cd   likeds(iconv_t);
         dcl-s inBuf  char(400);
         dcl-s outBuf char(800);
         dcl-s pIn    pointer;
         dcl-s pOut   pointer;
         dcl-s inLeft  uns(10);
         dcl-s outLeft uns(10);

         if toCcsid = 1144 or %len(text) = 0;
           return text;
         endif;
         cd = iconvOpen(ccsidCode(toCcsid) : ccsidCode(1144));
         if cd.rtnValue = -1;
           return text;
         endif;
         inBuf  = text;
         pIn    = %addr(inBuf);
         pOut   = %addr(outBuf);
         inLeft  = %len(text);
         outLeft = %size(outBuf);
         iconv(cd : pIn : inLeft : pOut : outLeft);
         iconvClose(cd);
         return %subst(outBuf : 1 : %size(outBuf) - outLeft);
       end-proc;

      *=================================================================
      * Text in CCSID 1144 converted to UCS-2 (TrueType G fields)
      *=================================================================
       dcl-proc cvtUcs2;
         dcl-pi *n varucs2(200);
           text  varchar(200) ccsid(*hex) const;
         end-pi;
         dcl-ds cd   likeds(iconv_t);
         dcl-ds out qualified;
           b char(400);
           u ucs2(200) pos(1);
         end-ds;
         dcl-s inBuf  char(200);
         dcl-s pIn    pointer;
         dcl-s pOut   pointer;
         dcl-s inLeft  uns(10);
         dcl-s outLeft uns(10);

         if %len(text) = 0;
           return %ucs2('');
         endif;
         cd = iconvOpen(ccsidCode(1200) : ccsidCode(1144));
         if cd.rtnValue = -1;
           return %ucs2('?');
         endif;
         inBuf  = text;
         pIn    = %addr(inBuf);
         pOut   = %addr(out.b);
         inLeft  = %len(text);
         outLeft = %size(out.b);
         iconv(cd : pIn : inLeft : pOut : outLeft);
         iconvClose(cd);
         return %subst(out.u : 1 : %div(%size(out.b) - outLeft : 2));
       end-proc;

      *=================================================================
      * iconv_open code of a CCSID: IBMCCSID + 5 digits + 19 zeros
      *=================================================================
       dcl-proc ccsidCode;
         dcl-pi *n varchar(32);
           ccsid int(10) const;
         end-pi;
         return 'IBMCCSID' + %subst(%editc(%dec(ccsid : 10 : 0) : 'X') : 6 : 5)
              + '0000000' + '000000000000';
       end-proc;

      *=================================================================
      * Paper tray page: record TRAYD (DDS DRAWER(&TDW)) is the first
      * record of the page, so the page is fed from that drawer
      *=================================================================
       dcl-proc trayPage;
         dcl-pi *n;
           n int(10) const;
         end-pi;
         dcl-s d    varchar(4);
         dcl-s yy   packed(7:3);
         dcl-s oth  varchar(60);

         d = %trim(opt.trayDrw(n));
         // 4 digits with leading zeros ('0002'), or *E1: blank-padded
         // numbers ('   2', '2   ') are ignored (tried on IBM i 7.5)
         if d = '*E1';
           TDW = '*E1';
         else;
           TDW = %editc(%dec(%int(d) : 4 : 0) : 'X');
         endif;
         if opt.trayObn(n) > 0;
           // record-level DDS OUTBIN: the output bin of this page only
           TBW = TDW;
           TBO = opt.trayObn(n);
           TBDUM = ' ';
           write TRAYB;
         else;
           TDDUM = ' ';
           write TRAYD;
         endif;
         startPage('Paper trays: DRAWER(' + d + ') set by the '
                 + 'record-level DDS keyword DRAWER');
         fixedPage = *on;

         putText(6.200 : 1.200 : '2305' : 40.0 : 'DRAWER(' + d + ')');
         putText(7.200 : 1.200 : '2304' : 11.0 :
                 'Write on this sheet the tray it came out of. '
               + 'The page asks for drawer ' + d + '.');
         if opt.drawer <> *blanks;
           oth = 'DRAWER(' + %trim(opt.drawer) + '), set on the file';
         else;
           oth = 'the drawer of the printer file: DRAWER(1) unless changed';
         endif;
         putText(7.750 : 1.200 : '2304' : 9.0 :
                 'The other pages of this spooled file use ' + oth + '.');

         y = 8.600;
         section('What this printer gets' :
                 'Host Print Transform turns the drawer into the PCL '
               + 'paper source command of its table (WSCST)');
         putText(10.000 : 1.200 : '2304' : 10.0 : %trim(opt.trayDev));
         putText(10.600 : 1.200 : '2305' : 12.0 : %trim(opt.trayCode(n)));
         if opt.trayBinX(n) <> *blanks;
           putText(11.200 : 1.200 : '2304' : 9.0 : %trim(opt.trayBinX(n)));
         else;
           putText(11.200 : 1.200 : '2304' : 9.0 : %trim(opt.trayBin));
         endif;

         y = 12.200;
         section('The IBM tables for HP printers (RTVWSCST, IBM i 7.5)' :
                 'PCL paper source ESC&l<n>H sent for each drawer; '
               + '- = no entry in the table');
         yy = 13.600;
         putText(yy : 1.200 : '416' : 9.0 :
                 'MFRTYPMDL                  DRAWER 1  DRAWER 2  '
               + 'DRAWER 3  DRAWER 4  *E1');
         yy += 0.500;
         putText(yy : 1.200 : '416' : 9.0 :
                 '*HPCOLORLJ *HP5 *HP6       &l1H      &l4H      '
               + '&l5H      -         &l6H');
         yy += 0.450;
         putText(yy : 1.200 : '416' : 9.0 :
                 '*HP1100                    &l1H      &l4H      '
               + '&l5H      -         &l6H');
         yy += 0.450;
         putText(yy : 1.200 : '416' : 9.0 :
                 '*HP4000 *HP5000 *HP8000    &l4H      &l1H      '
               + '&l5H      &l8H      &l6H');
         yy += 0.450;
         putText(yy : 1.200 : '416' : 9.0 :
                 '*HP5SI                     &l8H      &l1H      '
               + '&l4H      &l5H      &l6H');
         yy += 0.450;
         putText(yy : 1.200 : '416' : 9.0 :
                 '*HP4                       &l1H      &l4H      '
               + '-         -         &l3H');
         yy += 0.550;
         putText(yy : 1.200 : '2306' : 8.0 :
                 '*HP4000/5000/8000 also map drawers 101-140 to &l20H'
               + '-&l59H (high-capacity trays). *E1 adds &l1O '
               + '(landscape).');

         y = 17.500;
         section('PCL paper source values (generic HP table)' :
                 'The value can differ between manufacturers and '
               + 'even between models: check the printer manual');
         yy = 18.900;
         putText(yy : 1.200 : '2304' : 9.0 :
                 '0 = current tray     1 = Tray 2 (main cassette)     '
               + '2 = manual feed     3 = manual envelope');
         yy += 0.500;
         putText(yy : 1.200 : '2304' : 9.0 :
                 '4 = Tray 3 / multipurpose     5 = optional lower '
               + 'cassette     6 = envelope feeder');
         yy += 0.500;
         putText(yy : 1.200 : '2304' : 9.0 :
                 '7 = automatic selection     8 = Tray 1     '
               + '20 and up = high-capacity trays');

         y = 20.900;
         section('Notes' : 'How to change what a drawer selects');
         yy = 22.300;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'No drawer given: printer files have DRAWER(1), so Host '
               + 'Print Transform sends the DRAWER 1 entry -');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'never 7 (automatic). For other codes: RTVWSCST, edit '
               + ':DWRSLT / :ADDDRWTBLE, CRTWSCST,');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'then MFRTYPMDL(*WSCST) WSCST(lib/name) on the printer '
               + 'device or remote output queue.');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'Printer menus (tray mapping, use requested tray) can '
               + 'change what a code selects.');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'IPDS printers driven by PSF get the drawer number as the '
               + 'media source. A PDF has no trays.');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'The page size command (ESC&l26A for A4) is sent only when '
               + 'the page size matches an entry of the table;');
         yy += 0.450;
         putText(yy : 1.200 : '2304' : 9.0 :
                 'the output bin comes from OUTBIN of the printer file '
               + '(*DEVD sends ESC&l0G, automatic) or of the record.');
         endPage();
       end-proc;

      *=================================================================
      * Text line with font, point size and position (record TTXT)
      *=================================================================
       dcl-proc putText;
         dcl-pi *n;
           py   packed(7:3) const;
           px   packed(7:3) const;
           fnt  varchar(10) const;
           ps   packed(4:1) const;
           text varchar(130) const;
         end-pi;
         TTY = py;
         TTX = px;
         TTF = fnt;
         TTP = ps;
         TTTXT = text;
         write TTXT;
       end-proc;
