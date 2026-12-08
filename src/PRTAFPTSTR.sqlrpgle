     H*PARMS DFTACTGRP(*NO) ACTGRP(*NEW) DBGVIEW(*SOURCE)
      *=================================================================
      *  PRTAFPTSTR - command processing program of PRTAFPTST
      *-----------------------------------------------------------------
      *  Part of PRTAFPTST (https://github.com/cesco030/PRTAFPTST),
      *  MIT licence.
      *
      *  OUTQ(*PANEL): 5250 panel (display file PRTAFPTSTD) where the
      *    user chooses
      *   - output queue (F4 = filtered list) and sees the printer
      *     type (MFRTYPMDL, AFP/IPDS or Host Print Transform)
      *   - test sections, copies, HOLD, duplex
      *   - sample text for the font palette, IFS image folder
      *   - optional PDF on the IFS (CPYSPLF WSCST(*PDF))
      *   - paper trays: drawer of all pages, tray test pages, and the
      *     PCL paper source the printer's Host Print Transform table
      *     sends for each drawer (RTVWSCST into QTEMP)
      *    Enter = check data and printer, F6 = print.
      *  OUTQ(*JOB) or OUTQ(lib/name): prints at once with the values
      *    of the command (interactive or batch) and ends with a
      *    completion message, or with escape message CPF9898.
      *
      *  The test images travel in table PRTAFPTSTI of the library of
      *  this program; IMGDIR(*DFT) writes them to /tmp/prtafptst-<user>
      *  before printing. The library of this program is added to the
      *  library list for the run when it is not there.
      *=================================================================
       ctl-opt dftactgrp(*no) actgrp(*new)
               option(*srcstmt:*nodebugio:*nounref)
               ccsid(*char : *jobrun);

       dcl-f PRTAFPTSTD workstn indds(scr) sfile(OQSFL:sfRrn) usropn;

      /copy 'PRTAFPTSTH.rpgleinc'

       dcl-ds sectList_t qualified template;
         count int(5);
         item  char(10) dim(9);
       end-ds;
       dcl-ds trayList_t qualified template;
         count int(5);
         item  int(5) dim(8);
       end-ds;
       dcl-ds binList_t qualified template;
         count int(5);
         item  int(10) dim(8);
       end-ds;

       dcl-pi *n;
         pOutq   char(20) options(*nopass);
         pSect   likeds(sectList_t) options(*nopass);
         pCopies int(5) options(*nopass);
         pHold   char(4) options(*nopass);
         pDuplex char(7) options(*nopass);
         pPdf    char(128) options(*nopass);
         pSample char(48) options(*nopass);
         pImgDir char(128) options(*nopass);
         pDrawer int(5) options(*nopass);
         pTrays  likeds(trayList_t) options(*nopass);
         pOutBin int(10) options(*nopass);
         pTrayOb likeds(binList_t) options(*nopass);
       end-pi;

       dcl-ds scr qualified;
         kExit   ind pos(3);
         kPrompt ind pos(4);
         kReset  ind pos(5);
         kPrint  ind pos(6);
         kNotes  ind pos(10);
         kCancel ind pos(12);
         eOutq   ind pos(31);
         eOutql  ind pos(32);
         eSect   ind pos(33);
         eCopies ind pos(34);
         eHold   ind pos(35);
         eDuplex ind pos(36);
         ePdf    ind pos(37);
         eImgDir ind pos(38);
         ePdfPth ind pos(39);
         eDrw    ind pos(40);
         eTrays  ind pos(41);
         eOutBin ind pos(42);
         eTrayOb ind pos(43);
         devWarn ind pos(50);
         devOk   ind pos(51);
         msgErr  ind pos(60);
         sflDsp  ind pos(71);
         sflClr  ind pos(72);
         sflEnd  ind pos(73);
       end-ds;

       dcl-ds pgmSts psds qualified;
         pgmName char(10) pos(1);
         pgmLib  char(10) pos(81);
         curUser char(10) pos(358);
       end-ds;

       dcl-pr qcmdexc extpgm('QCMDEXC');
         cmd char(1000) const;
         cmdLen packed(15:5) const;
       end-pr;

       // print engine (same library as this program)
       dcl-s enginePgm char(21);
       dcl-pr runEngine extpgm(enginePgm);
         eOutq  char(10) const;
         eExtra char(1) const;
         eOpt   likeds(prtAfpOpt_t);
       end-pr;

       // Retrieve Device Description, format DEVD1100 (printers)
       dcl-pr qdcrdevd extpgm('QDCRDEVD');
         rcv char(2000) options(*varsize);
         rcvLen int(10) const;
         fmt char(8) const;
         dev char(10) const;
         err likeds(apiErr);
       end-pr;
       dcl-ds apiErr qualified;
         bytesProv int(10) inz(%size(apiErr));
         bytesAvl  int(10) inz(0);
         msgId     char(7);
         rsv       char(1);
         msgDta    char(80);
       end-ds;
       dcl-ds devd qualified;
         bytesRet int(10) pos(1);
         bytesAvl int(10) pos(5);
         devType  char(10) pos(163);
         afp      char(10) pos(183);
         wscst    char(10) pos(323);
         xform    char(10) pos(563);
         mfrTyp   char(20) pos(573);
         filler   char(1) pos(2000);
       end-ds;

       // Send Program Message
       dcl-pr qmhsndpm extpgm('QMHSNDPM');
         msgId   char(7) const;
         msgF    char(20) const;
         msgDta  char(256) const;
         msgLen  int(10) const;
         msgTyp  char(10) const;
         stkEnt  char(10) const;
         stkCnt  int(10) const;
         msgKey  char(4);
         err     likeds(apiErr);
       end-pr;

       // IFS: create a directory, set the mode of a file
       dcl-pr mkdir int(10) extproc('mkdir');
         path pointer value options(*string);
         mode uns(10) value;
       end-pr;
       dcl-pr chmod int(10) extproc('chmod');
         path pointer value options(*string);
         mode uns(10) value;
       end-pr;

       // ---- work variables (prefix lk: no name clash with the DSPF)
       dcl-s sfRrn    packed(4:0);
       dcl-s lkMsg    varchar(78);
       dcl-s lkLib    char(10);
       dcl-s lkName   char(10);
       dcl-s lkPos    varchar(11);
       dcl-s lkTxt    varchar(50);
       dcl-s lkHpt    varchar(10);
       dcl-s lkMfr    varchar(20);
       dcl-s lkNf     int(10);
       dcl-s lkFound  int(10);
       dcl-s lkPath   varchar(128);
       dcl-s lkDir    varchar(128);
       dcl-s lkStart  timestamp;
       dcl-s lkJob    varchar(28);
       dcl-s lkNbr    int(10);
       dcl-s lkPages  int(10);
       dcl-s lkOq     varchar(21);
       dcl-s lkUser   char(10);
       dcl-s lkUserL  varchar(10);
       dcl-s lkCmd    varchar(1000);
       dcl-s lkExit   ind inz(*off);
       dcl-s lkNullI  int(5);
       dcl-s lkPanel  ind inz(*on);
       dcl-s lkAddLib ind inz(*off);
       dcl-s lkJobTyp varchar(3);
       dcl-s lkKey    char(4);
       dcl-s lkOk     ind;
       // parameters passed (%parms() in a subprocedure is its own)
       dcl-s lkParms  int(10) inz(0);
       dcl-ds lkOpt   likeds(prtAfpOpt_t) inz;
       // drawers of the tray test pages (parsed from TRAYLS)
       dcl-s lkTrayN  int(10);
       dcl-s lkTrayD  varchar(4) dim(8);
       // Host Print Transform table of the printer of the queue
       dcl-ds hpt qualified;
         key    varchar(40);
         kind   char(1);
         dev    varchar(100);
         ok     ind;
         nCodes int(10);
         // drawers: '1' '2' '*E1' 'n'; output bins: 'B0' 'Bn';
         // page size of the pages (A4 portrait): 'A4'
         dKey   varchar(10) dim(150);
         dCode  varchar(30) dim(150);
       end-ds;
       dcl-c UPPERS 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
       dcl-c LOWERS 'abcdefghijklmnopqrstuvwxyz';

       // ================================================================
       enginePgm = %trim(pgmSts.pgmLib) + '/PRTAFPTSTE';
       lkUser = pgmSts.curUser;
       lkUserL = %xlate(UPPERS : LOWERS : %trim(lkUser));
       lkParms = %parms();
       if lkParms >= 1;
         if %subst(pOutq : 1 : 10) <> '*PANEL';
           lkPanel = *off;
         endif;
       endif;

       // the library of this program: in the library list for the run
       // (display file, printer file, help panel group)
       lkCmd = 'ADDLIBLE LIB(' + %trim(pgmSts.pgmLib) + ') POSITION(*LAST)';
       monitor;
         qcmdexc(lkCmd : %len(lkCmd));
         lkAddLib = *on;
       on-error;
         // already in the library list
       endmon;

       setDefaults();

       if lkPanel;
         runPanel();
       else;
         runBatch();
       endif;

       if lkAddLib;
         lkCmd = 'RMVLIBLE LIB(' + %trim(pgmSts.pgmLib) + ')';
         monitor;
           qcmdexc(lkCmd : %len(lkCmd));
         on-error;
         endmon;
       endif;
       *inlr = *on;
       return;

      *=================================================================
      * Panel: needs an interactive job
      *=================================================================
       dcl-proc runPanel;
         lkJobTyp = '';
         exec sql
           select coalesce(job_type, '')
             into :lkJobTyp
             from table(qsys2.active_job_info(job_name_filter => '*',
                                              detailed_info => 'NONE')) j
            fetch first 1 row only;
         if lkJobTyp <> 'INT';
           sendMsg('CPF9898' : '*ESCAPE' : 'PRTAFPTST OUTQ(*PANEL) needs '
                 + 'an interactive job: give an output queue or *JOB');
           return;
         endif;

         open PRTAFPTSTD;
         dow not lkExit;
           showDevInfo();
           exfmt MAIN;
           clearErrors();

           select;
             when scr.kExit or scr.kCancel;
               lkExit = *on;
             when scr.kReset;
               setDefaults();
               MSG = 'Default values restored';
             when scr.kNotes;
               exfmt INFO;
               if scr.kExit;
                 lkExit = *on;
               endif;
             when scr.kPrompt;
               pickOutq();
             when scr.kPrint;
               if validate();
                 doPrint();
               endif;
             other;
               if validate();
                 MSG = 'Data OK: press F6 to print';
                 // the queue may have changed: read its printer again
                 showDevInfo();
                 if hpt.kind = 'H' and hpt.ok;
                   MSG = 'Data OK, F6 prints. PCL: ' + sizeBinText();
                 endif;
               endif;
           endsl;
         enddo;
         close PRTAFPTSTD;
       end-proc;

      *=================================================================
      * No panel: check, print, completion or escape message
      *=================================================================
       dcl-proc runBatch;
         clearErrors();
         lkOk = validate();
         if lkOk;
           doPrint();
           lkOk = not scr.msgErr;
         endif;
         if lkOk;
           sendMsg('CPF9897' : '*COMP' : %trim(MSG));
         else;
           sendMsg('CPF9898' : '*ESCAPE' : %trim(MSG));
         endif;
       end-proc;

      *=================================================================
      * Message to the caller of the command
      *=================================================================
       dcl-proc sendMsg;
         dcl-pi *n;
           id   char(7) const;
           typ  char(10) const;
           text varchar(256) const;
         end-pi;
         apiErr.bytesProv = 0;
         qmhsndpm(id : 'QCPFMSG   *LIBL' : text : %len(text) : typ
                 : '*PGMBDY' : 1 : lkKey : apiErr);
         apiErr.bytesProv = %size(apiErr);
       end-proc;

      *=================================================================
      * Default values: built in, then the values of the command
      *=================================================================
       dcl-proc setDefaults;
         dcl-s i int(10);
         dcl-s s char(10);

         OUTQ   = '*JOB';
         OUTQL  = '*LIBL';
         SPAL   = 'Y';
         SRES   = 'Y';
         SATT   = 'Y';
         SGRA   = 'Y';
         SIMG   = 'Y';
         SXBC   = 'N';
         SUNI   = 'Y';
         SFNT   = 'N';
         COPIES = 1;
         HOLD   = 'N';
         DUPLEX = '*NO';
         PDF    = 'N';
         SAMPLE = *blanks;
         IMGDIR = '*DFT';
         STRY   = 'N';
         TRAYLS = '1 2 3';
         DRWALL = '*DFT';
         OBIN   = '*DEVD';
         TRAYOB = '*FILE';
         if ifsExists('/home/' + lkUserL);
           PDFPTH = '/home/' + lkUserL + '/prtafptst.pdf';
         else;
           PDFPTH = '/tmp/prtafptst-' + lkUserL + '.pdf';
         endif;
         MSG    = *blanks;

         // ---- values of the command
         if lkParms < 1;
           return;
         endif;
         if %subst(pOutq : 1 : 10) <> '*PANEL'
           and %subst(pOutq : 1 : 10) <> '*JOB';
           OUTQ  = %subst(pOutq : 1 : 10);
           OUTQL = %subst(pOutq : 11 : 10);
         endif;
         if lkParms >= 2 and pSect.count > 0;
           s = pSect.item(1);
           if s = '*STD';
             // the built-in defaults
           elseif s = '*ALL';
             SXBC = 'Y';
             SFNT = 'Y';
           else;
             SPAL = 'N';
             SRES = 'N';
             SATT = 'N';
             SGRA = 'N';
             SIMG = 'N';
             SUNI = 'N';
             for i = 1 to pSect.count;
               select;
                 when pSect.item(i) = '*PALETTE';
                   SPAL = 'Y';
                 when pSect.item(i) = '*RESOURCES';
                   SRES = 'Y';
                 when pSect.item(i) = '*ATTR';
                   SATT = 'Y';
                 when pSect.item(i) = '*GRAPHICS';
                   SGRA = 'Y';
                 when pSect.item(i) = '*IMAGES';
                   SIMG = 'Y';
                 when pSect.item(i) = '*UNICODE';
                   SUNI = 'Y';
                 when pSect.item(i) = '*BARCODES';
                   SXBC = 'Y';
                 when pSect.item(i) = '*TRAYS';
                   STRY = 'Y';
                 when pSect.item(i) = '*FONTCOL';
                   SFNT = 'Y';
               endsl;
             endfor;
           endif;
         endif;
         if lkParms >= 3;
           COPIES = pCopies;
         endif;
         if lkParms >= 4 and pHold = '*YES';
           HOLD = 'Y';
         endif;
         if lkParms >= 5;
           DUPLEX = pDuplex;
         endif;
         if lkParms >= 6 and pPdf <> '*NONE' and pPdf <> *blanks;
           PDF    = 'Y';
           PDFPTH = pPdf;
         endif;
         if lkParms >= 7 and pSample <> '*DFT';
           SAMPLE = pSample;
         endif;
         if lkParms >= 8 and pImgDir <> *blanks;
           IMGDIR = pImgDir;
         endif;
         if lkParms >= 9;
           if pDrawer = -1;
             DRWALL = '*E1';
           elseif pDrawer > 0;
             DRWALL = %char(pDrawer);
           endif;
         endif;
         if lkParms >= 10 and pTrays.count > 0 and pTrays.item(1) <> -2;
           // drawers given: the tray pages are wanted
           STRY = 'Y';
           TRAYLS = '';
           for i = 1 to pTrays.count;
             if pTrays.item(i) = -1;
               s = '*E1';
             else;
               s = %char(pTrays.item(i));
             endif;
             if i = 1;
               TRAYLS = s;
             else;
               TRAYLS = %trimr(TRAYLS) + ' ' + s;
             endif;
           endfor;
         endif;
         if lkParms >= 11 and pOutBin > 0;
           OBIN = %char(pOutBin);
         endif;
         if lkParms >= 12 and pTrayOb.count > 0 and pTrayOb.item(1) > 0;
           TRAYOB = '';
           for i = 1 to pTrayOb.count;
             TRAYOB = %trim(%trimr(TRAYOB) + ' ' + %char(pTrayOb.item(i)));
           endfor;
         endif;
       end-proc;

      *=================================================================
      * Reset the error indicators
      *=================================================================
       dcl-proc clearErrors;
         scr.eOutq   = *off;
         scr.eOutql  = *off;
         scr.eSect   = *off;
         scr.eCopies = *off;
         scr.eHold   = *off;
         scr.eDuplex = *off;
         scr.ePdf    = *off;
         scr.eImgDir = *off;
         scr.ePdfPth = *off;
         scr.eDrw    = *off;
         scr.eTrays  = *off;
         scr.eOutBin = *off;
         scr.eTrayOb = *off;
         scr.msgErr  = *off;
         MSG = *blanks;
       end-proc;

      *=================================================================
      * Error: message in red
      *=================================================================
       dcl-proc setError;
         dcl-pi *n;
           text varchar(78) const;
         end-pi;
         if not scr.msgErr;
           MSG = text;
         endif;
         scr.msgErr = *on;
       end-proc;

      *=================================================================
      * Y/N -> Y/N ; anything else -> '?'
      *=================================================================
       dcl-proc yesNo;
         dcl-pi *n char(1);
           lkVal char(1) const;
         end-pi;
         if lkVal = 'Y' or lkVal = 'y';
           return 'Y';
         elseif lkVal = 'N' or lkVal = 'n';
           return 'N';
         endif;
         return '?';
       end-proc;

      *=================================================================
      * Data validation (panel and command)
      *=================================================================
       dcl-proc validate;
         dcl-pi *n ind end-pi;
         dcl-s lkSecs int(10);

         // ---- output queue
         if OUTQ = *blanks;
           OUTQ = '*JOB';
         endif;
         if OUTQL = *blanks;
           OUTQL = '*LIBL';
         endif;
         if OUTQ <> '*JOB';
           lkName = OUTQ;
           lkLib  = OUTQL;
           lkFound = 0;
           exec sql
             select count(*) into :lkFound
               from table(qsys2.object_statistics(:lkLib, '*OUTQ',
                                                  :lkName)) x;
           if lkFound = 0;
             scr.eOutq = *on;
             setError('Output queue ' + %trim(OUTQL) + '/'
                      + %trim(OUTQ) + ' not found');
           endif;
         endif;

         // ---- sections
         lkSecs = 0;
         if yesNo(SPAL) = '?' or yesNo(SRES) = '?' or yesNo(SATT) = '?'
           or yesNo(SGRA) = '?' or yesNo(SIMG) = '?' or yesNo(SXBC) = '?'
           or yesNo(SUNI) = '?' or yesNo(STRY) = '?'
           or yesNo(SFNT) = '?';
           scr.eSect = *on;
           setError('Sections: type Y or N');
         else;
           if yesNo(SPAL) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SRES) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SATT) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SGRA) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SIMG) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SXBC) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SUNI) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(STRY) = 'Y';
             lkSecs += 1;
           endif;
           if yesNo(SFNT) = 'Y';
             lkSecs += 1;
           endif;
           if lkSecs = 0;
             scr.eSect = *on;
             setError('Select at least one section to print');
           endif;
         endif;

         // ---- print options
         if COPIES < 1 or COPIES > 99;
           scr.eCopies = *on;
           setError('Copies: value from 1 to 99');
         endif;
         if yesNo(HOLD) = '?';
           scr.eHold = *on;
           setError('Hold: type Y or N');
         endif;
         DUPLEX = %xlate(LOWERS : UPPERS : DUPLEX);
         if DUPLEX = 'NO' or DUPLEX = 'YES' or DUPLEX = 'TUMBLE';
           DUPLEX = '*' + DUPLEX;
         endif;
         if DUPLEX <> '*NO' and DUPLEX <> '*YES' and DUPLEX <> '*TUMBLE';
           scr.eDuplex = *on;
           setError('Duplex: *NO, *YES or *TUMBLE');
         endif;
         if yesNo(PDF) = '?';
           scr.ePdf = *on;
           setError('Create PDF: type Y or N');
         endif;

         // ---- paper trays
         DRWALL = %xlate(LOWERS : UPPERS : DRWALL);
         if DRWALL = *blanks;
           DRWALL = '*DFT';
         endif;
         if DRWALL = 'E1';
           DRWALL = '*E1';
         endif;
         if DRWALL <> '*DFT' and DRWALL <> '*E1'
           and drawerNbr(%trim(DRWALL)) = 0;
           scr.eDrw = *on;
           setError('Drawer: *DFT, 1-255 or *E1');
         endif;
         OBIN = %xlate(LOWERS : UPPERS : OBIN);
         if OBIN = *blanks or OBIN = 'DEVD';
           OBIN = '*DEVD';
         endif;
         if OBIN <> '*DEVD' and outBinNbr() = 0;
           scr.eOutBin = *on;
           setError('Output bin: *DEVD or 1-65535');
         endif;
         if yesNo(STRY) = 'Y' and not parseTrays();
           scr.eTrays = *on;
           setError('Tray pages: up to 8 drawers 1-255 or *E1, '
                  + 'separated by blanks');
         endif;
         TRAYOB = %xlate(LOWERS : UPPERS : TRAYOB);
         if TRAYOB = *blanks or TRAYOB = 'FILE';
           TRAYOB = '*FILE';
         endif;
         if yesNo(STRY) = 'Y' and not parseTrayBins();
           scr.eTrayOb = *on;
           setError('Tray out bins: *FILE or up to 8 numbers 1-65535, '
                  + 'one for each tray page');
         endif;

         // ---- image folder (only when images are requested)
         if IMGDIR = *blanks;
           IMGDIR = '*DFT';
         endif;
         if yesNo(SIMG) = 'Y' and IMGDIR <> '*DFT';
           lkDir = %trim(IMGDIR);
           if not ifsExists(lkDir);
             scr.eImgDir = *on;
             setError('Image folder not found on the IFS');
           endif;
         endif;

         // ---- PDF file (only when requested)
         if yesNo(PDF) = 'Y';
           lkPath = %trim(PDFPTH);
           if %len(lkPath) < 5
             or %xlate(UPPERS : LOWERS
                       : %subst(lkPath : %len(lkPath) - 3 : 4)) <> '.pdf'
             or %subst(lkPath : 1 : 1) <> '/';
             scr.ePdfPth = *on;
             setError('PDF file: absolute path ending in .pdf');
           else;
             lkDir = %subst(lkPath : 1 : %scanr('/' : lkPath) - 1);
             if lkDir = '';
               lkDir = '/';
             endif;
             if not ifsExists(lkDir);
               scr.ePdfPth = *on;
               setError('PDF file folder not found on the IFS');
             endif;
           endif;
         endif;

         return not scr.msgErr;
       end-proc;

      *=================================================================
      * Does an IFS object exist
      *=================================================================
       dcl-proc ifsExists;
         dcl-pi *n ind;
           lkObj varchar(128) const;
         end-pi;
         dcl-s lkIfsPath varchar(128);
         dcl-s lkIfsCnt  int(10);

         lkIfsPath = lkObj;
         // no trailing slash (except the root)
         if %len(lkIfsPath) > 1
           and %subst(lkIfsPath : %len(lkIfsPath) : 1) = '/';
           lkIfsPath = %subst(lkIfsPath : 1 : %len(lkIfsPath) - 1);
         endif;
         lkIfsCnt = 0;
         exec sql
           select count(*) into :lkIfsCnt
             from table(qsys2.ifs_object_statistics(
                    start_path_name => :lkIfsPath,
                    subtree_directories => 'NO')) x
            where x.path_name = :lkIfsPath;
         return lkIfsCnt > 0;
       end-proc;

      *=================================================================
      * IMGDIR(*DFT): the images of table PRTAFPTSTI written to
      * /tmp/prtafptst-<user>; returns the folder ('' = failed)
      *=================================================================
       dcl-proc prepImages;
         dcl-pi *n varchar(128) end-pi;
         dcl-s dir   varchar(128);
         dcl-s file  varchar(160);
         dcl-s nm    varchar(64);
         dcl-s stmt  varchar(200);
         dcl-s n     int(10) inz(0);
         dcl-s data  sqltype(blob : 1000000) static;

         if IMGDIR <> '*DFT';
           return %trim(IMGDIR);
         endif;
         dir = '/tmp/prtafptst-' + lkUserL;
         mkdir(dir : 493);
         chmod(dir : 493);
         stmt = 'select name, data from ' + %trim(pgmSts.pgmLib)
              + '.PRTAFPTSTI order by name';
         exec sql prepare sImg from :stmt;
         exec sql declare cImg cursor for sImg;
         exec sql open cImg;
         if sqlcode < 0;
           return '';
         endif;
         dow 1 = 1;
           exec sql fetch cImg into :nm, :data;
           if sqlcode <> 0;
             leave;
           endif;
           file = dir + '/' + nm;
           exec sql
             call qsys2.ifs_write_binary(path_name => :file,
                                         line => :data,
                                         overwrite => 'REPLACE',
                                         end_of_line => 'NONE');
           if sqlcode < 0;
             leave;
           endif;
           // readable by the writer job too
           chmod(file : 420);
           n += 1;
         enddo;
         exec sql close cImg;
         if n = 0;
           return '';
         endif;
         return dir;
       end-proc;

      *=================================================================
      * Queue and printer information (Printer / Queue lines)
      *=================================================================
       dcl-proc showDevInfo;
         scr.devWarn = *off;
         scr.devOk   = *off;
         DEVINF = *blanks;
         OQINF  = *blanks;
         TRYINF = *blanks;
         clear hpt;

         if OUTQ = '*JOB' or OUTQ = *blanks;
           DEVINF = 'Output queue of the job (see WRKJOB)';
           return;
         endif;

         // ---- queue data (library resolved through the *LIBL)
         lkName = OUTQ;
         lkLib  = OUTQL;
         if lkLib = '*LIBL' or lkLib = '*CURLIB';
           exec sql
             select x.objlib into :lkLib
               from table(qsys2.object_statistics(:lkLib, '*OUTQ',
                                                  :lkName)) x
              fetch first 1 row only;
           if sqlcode <> 0;
             OQINF = 'Queue not found in the library list';
             return;
           endif;
         endif;
         lkNf   = 0;
         lkTxt  = '';
         lkHpt  = '';
         lkMfr  = '';
         exec sql
           select q.number_of_files,
                  coalesce(q.text_description, ''),
                  coalesce(q.host_print_transform, ''),
                  coalesce(q.manufacturer_type_and_model, ''),
                  q.output_queue_library_name
             into :lkNf, :lkTxt, :lkHpt, :lkMfr, :lkLib
             from qsys2.output_queue_info q
            where q.output_queue_name = :lkName
              and q.output_queue_library_name = :lkLib
            fetch first 1 row only;
         if sqlcode <> 0;
           OQINF = 'Queue not found';
           return;
         endif;
         OQINF = %trim(lkLib) + ' - ' + %char(lkNf) + ' spool - '
               + lkTxt;

         // ---- printer device with the same name as the queue
         apiErr.bytesAvl = 0;
         devd = *blanks;
         monitor;
           qdcrdevd(devd : %size(devd) : 'DEVD1100' : lkName : apiErr);
         on-error;
           apiErr.bytesAvl = 1;
         endmon;

         if apiErr.bytesAvl = 0 and devd.bytesAvl > 0;
           if devd.xform = '*YES';
             loadHpt(%trim(devd.mfrTyp) : 'Device ' + %trim(lkName));
           elseif devd.afp = '*YES';
             hpt.kind = 'I';
             hpt.dev = 'Device ' + %trim(lkName) + ': IPDS (PSF)';
             TRYINF = 'Drawer n = media source n of the printer';
           endif;
           if devd.afp = '*YES';
             DEVINF = %trim(devd.devType) + ' '
                    + %trim(devd.mfrTyp)
                    + ' - IPDS/PSF: all colours';
             scr.devOk = *on;
           elseif devd.xform = '*YES';
             DEVINF = %trim(devd.mfrTyp)
                    + ' - HPT (PCL): named colours only';
             scr.devWarn = *on;
           else;
             DEVINF = %trim(devd.devType)
                    + ' - SCS, no AFP no HPT: cannot print AFPDS';
             scr.devWarn = *on;
           endif;
         elseif lkHpt = '*YES';
           DEVINF = 'Remote queue ' + lkMfr
                  + ' - HPT: named colours only';
           scr.devWarn = *on;
           loadHpt(lkMfr : 'Remote queue ' + %trim(lkName));
         elseif lkHpt <> '';
           DEVINF = 'Remote queue without transform (HPT *NO)';
         else;
           DEVINF = 'No printer device with this name';
         endif;
       end-proc;

      *=================================================================
      * F4 - output queue list in a window ("starts with" filter)
      *=================================================================
       dcl-proc pickOutq;
         dcl-s lkDone ind inz(*off);
         dcl-s lkI    packed(4:0);

         OQPOS = *blanks;
         if OUTQ <> '*JOB';
           OQPOS = OUTQ;
         endif;

         dow not lkDone;
           // ---- load the subfile
           scr.sflClr = *on;
           write OQCTL;
           scr.sflClr = *off;
           sfRrn = 0;
           lkPos = %trim(%xlate(LOWERS : UPPERS : OQPOS)) + '%';
           exec sql
             declare cOq cursor for
               select q.output_queue_name, q.output_queue_library_name,
                      q.number_of_files,
                      coalesce(q.text_description, '')
                 from qsys2.output_queue_info q
                where q.output_queue_name like :lkPos
                order by q.output_queue_name, q.output_queue_library_name
                fetch first 999 rows only;
           exec sql open cOq;
           dow sfRrn < 999;
             exec sql
               fetch cOq into :lkName, :lkLib, :lkNf, :lkTxt;
             if sqlcode <> 0;
               leave;
             endif;
             sfRrn += 1;
             OQOPT = ' ';
             OQNAM = lkName;
             OQLIB = lkLib;
             OQNF  = lkNf;
             OQTXT = lkTxt;
             write OQSFL;
           enddo;
           exec sql close cOq;

           scr.sflDsp = (sfRrn > 0);
           scr.sflEnd = *on;
           if sfRrn = 0;
             OQMSG = 'No queue found';
           else;
             OQMSG = %char(sfRrn) + ' queues found';
           endif;
           exfmt OQCTL;

           if scr.kCancel;
             lkDone = *on;
           elseif scr.sflDsp;
             // ---- find the row selected with 1
             for lkI = 1 to sfRrn;
               chain lkI OQSFL;
               if %found() and OQOPT = '1';
                 OUTQ  = OQNAM;
                 OUTQL = OQLIB;
                 lkDone = *on;
                 leave;
               endif;
             endfor;
             // no selection: Enter = filter again with the new "starts with"
           endif;
         enddo;
         scr.kCancel = *off;
         MSG = *blanks;
       end-proc;

      *=================================================================
      * F6 / command - create the spooled file (+ optional PDF)
      *=================================================================
       dcl-proc doPrint;
         dcl-s lkWantPdf  ind;
         dcl-s lkWantHold ind;
         // the engine's own text is in CCSID 1144: convert the sample
         dcl-s lkSample   char(48) ccsid(1144);
         dcl-s lkSysCp    int(10);

         lkWantPdf  = (yesNo(PDF) = 'Y');
         lkWantHold = (yesNo(HOLD) = 'Y');

         clear lkOpt;
         lkOpt.outqLib   = OUTQL;
         lkOpt.secPal    = yesNo(SPAL);
         lkOpt.secRes    = yesNo(SRES);
         lkOpt.secAttr   = yesNo(SATT);
         lkOpt.secGraf   = yesNo(SGRA);
         lkOpt.secImg    = yesNo(SIMG);
         lkOpt.secUni    = yesNo(SUNI);
         lkOpt.secFcol   = yesNo(SFNT);
         lkOpt.copies    = COPIES;
         if DRWALL <> '*DFT';
           lkOpt.drawer  = DRWALL;
         endif;
         lkOpt.outBin    = outBinNbr();
         lkOpt.secTray   = yesNo(STRY);
         if lkOpt.secTray = 'Y';
           parseTrays();
           parseTrayBins();
           lkOpt.trayNbr = lkTrayN;
           fillTrayCodes();
         endif;
         lkOpt.duplex    = DUPLEX;
         lkSample        = SAMPLE;
         lkOpt.sampleTxt = lkSample;
         // code page the print transforms use for FGID text: QCHRID
         lkSysCp = 0;
         exec sql
           select int(substr(current_character_value, 11, 10))
             into :lkSysCp
             from qsys2.system_value_info
            where system_value_name = 'QCHRID';
         lkOpt.sysCp = lkSysCp;
         // for the PDF the spooled file stays held until it is copied
         if lkWantHold or lkWantPdf;
           lkOpt.hold = 'Y';
         else;
           lkOpt.hold = 'N';
         endif;

         if lkPanel;
           write WAIT;
         endif;
         if lkOpt.secImg = 'Y';
           lkOpt.imgDir = prepImages();
           if lkOpt.imgDir = *blanks;
             setError('The test images could not be written to /tmp');
             return;
           endif;
         endif;
         lkStart = %timestamp() - %seconds(2);

         monitor;
           runEngine(OUTQ : yesNo(SXBC) : lkOpt);
         on-error;
           lkOpt.rc  = 'E';
           lkOpt.msg = 'Error calling ' + %trim(enginePgm);
         endmon;
         if lkOpt.rc = 'E';
           setError(%trim(lkOpt.msg));
           return;
         endif;

         // ---- spooled file just created (owner = current user)
         lkJob = '';
         lkNbr = 0;
         lkPages = 0;
         exec sql
           select s.qualified_job_name, s.spooled_file_number,
                  s.total_pages,
                  s.output_queue_library || '/' || s.output_queue
             into :lkJob, :lkNbr, :lkPages :lkNullI, :lkOq
             from table(qsys2.spooled_file_info(
                    user_name => :lkUser,
                    starting_timestamp => :lkStart)) s
            where s.spooled_file_name = 'PRTAFPTSTP'
              and s.user_data = 'PRTAFPTST'
            order by s.creation_timestamp desc, s.spooled_file_number desc
            fetch first 1 row only;
         if sqlcode <> 0 or lkNbr = 0;
           MSG = %trim(lkOpt.msg) + ' (spooled file not found)';
           if lkWantPdf;
             setError(%trim(lkOpt.msg) + ' - spooled file not found, '
                    + 'no PDF');
           endif;
           return;
         endif;
         if lkNullI < 0;
           lkPages = 0;
         endif;
         lkMsg = 'Spooled file PRTAFPTSTP nbr ' + %char(lkNbr) + ' ('
               + %char(lkPages) + ' pages) on ' + lkOq;

         // ---- PDF with Transform Services, then release if requested
         if lkWantPdf;
           lkCmd = 'CPYSPLF FILE(PRTAFPTSTP) TOFILE(*TOSTMF) JOB('
                 + lkJob + ') SPLNBR(' + %char(lkNbr) + ') TOSTMF('''
                 + %trim(PDFPTH) + ''') WSCST(*PDF) STMFOPT(*REPLACE)';
           monitor;
             qcmdexc(lkCmd : %len(lkCmd));
             lkMsg += ' - PDF created';
           on-error;
             lkMsg += ' - PDF NOT created (file open?)';
             scr.msgErr = *on;
           endmon;
           if not lkWantHold;
             lkCmd = 'RLSSPLF FILE(PRTAFPTSTP) JOB(' + lkJob
                   + ') SPLNBR(' + %char(lkNbr) + ')';
             monitor;
               qcmdexc(lkCmd : %len(lkCmd));
             on-error;
               lkMsg += ' - spooled file held';
             endmon;
           endif;
         elseif lkWantHold;
           lkMsg += ' - held';
         endif;
         MSG = lkMsg;
       end-proc;

      *=================================================================
      * Drawer number of a token: 1-255, -1 for *E1, 0 = not valid
      *=================================================================
       dcl-proc drawerNbr;
         dcl-pi *n int(10);
           tok varchar(10) const;
         end-pi;
         dcl-s n int(10);
         if tok = '*E1' or tok = 'E1';
           return -1;
         endif;
         if %len(tok) = 0 or %len(tok) > 3
           or %check('0123456789' : tok) > 0;
           return 0;
         endif;
         n = %int(tok);
         if n < 1 or n > 255;
           return 0;
         endif;
         return n;
       end-proc;

      *=================================================================
      * TRAYOB -> lkOpt.trayObn (output bin of each tray page, 0 = the
      * bin of the file); *off = not valid
      *=================================================================
       dcl-proc parseTrayBins;
         dcl-pi *n ind end-pi;
         dcl-s txt varchar(20);
         dcl-s tok varchar(10);
         dcl-s p   int(10);
         dcl-s k   int(10);
         dcl-s v   int(10);

         lkOpt.trayObn(*) = 0;
         txt = %trim(%xlate(LOWERS : UPPERS : TRAYOB));
         if txt = '*FILE' or txt = '';
           return *on;
         endif;
         txt += ' ';
         dow %len(%trim(txt)) > 0;
           txt = %triml(txt);
           p = %scan(' ' : txt);
           tok = %subst(txt : 1 : p - 1);
           txt = %subst(txt : p);
           if k = 8 or %check('0123456789' : tok) > 0 or %len(tok) > 5;
             return *off;
           endif;
           v = %int(tok);
           if v < 1 or v > 65535;
             return *off;
           endif;
           k += 1;
           lkOpt.trayObn(k) = v;
         enddo;
         return *on;
       end-proc;

      *=================================================================
      * TRAYLS -> lkTrayN / lkTrayD (and the options); *off = not valid
      *=================================================================
       dcl-proc parseTrays;
         dcl-pi *n ind end-pi;
         dcl-s txt varchar(20);
         dcl-s tok varchar(10);
         dcl-s p   int(10);
         dcl-s n   int(10);

         lkTrayN = 0;
         txt = %trim(%xlate(LOWERS : UPPERS : TRAYLS)) + ' ';
         dow %len(%trim(txt)) > 0;
           txt = %triml(txt);
           p = %scan(' ' : txt);
           tok = %subst(txt : 1 : p - 1);
           txt = %subst(txt : p);
           n = drawerNbr(tok);
           if n = 0 or lkTrayN = 8;
             return *off;
           endif;
           lkTrayN += 1;
           if n = -1;
             lkTrayD(lkTrayN) = '*E1';
           else;
             lkTrayD(lkTrayN) = %char(n);
           endif;
           lkOpt.trayDrw(lkTrayN) = lkTrayD(lkTrayN);
         enddo;
         return lkTrayN > 0;
       end-proc;

      *=================================================================
      * The Host Print Transform table of a printer: RTVWSCST into
      * QTEMP, then the paper source of each drawer (:DWRSLT DRAWER1,
      * DRAWER2, ENVELOPE, :ADDDRWTBLE NUMBER=n)
      *=================================================================
       dcl-proc loadHpt;
         dcl-pi *n;
           mfr varchar(20) const;
           who varchar(40) const;
         end-pi;
         dcl-s line  varchar(100);
         dcl-s tag   char(1);
         dcl-s key   varchar(10);
         dcl-s p     int(10);
         dcl-s q     int(10);
         dcl-s stmt  varchar(200);
         dcl-s pw    int(10);
         dcl-s pl    int(10);

         hpt.kind = 'H';
         hpt.dev  = who + ': Host Print Transform ' + mfr;
         hpt.ok   = *off;
         hpt.nCodes = 0;
         if mfr = '*WSCST';
           hpt.dev = who + ': Host Print Transform, own WSCST object';
           TRYINF = 'Own WSCST: see its :DWRSLT and :ADDDRWTBLE tags';
           return;
         endif;
         lkCmd = 'CRTSRCPF FILE(QTEMP/PRTAFPWSC) RCDLEN(112)';
         monitor;
           qcmdexc(lkCmd : %len(lkCmd));
         on-error;
         endmon;
         lkCmd = 'RMVM FILE(QTEMP/PRTAFPWSC) MBR(W)';
         monitor;
           qcmdexc(lkCmd : %len(lkCmd));
         on-error;
         endmon;
         lkCmd = 'RTVWSCST DEVTYPE(*TRANSFORM) MFRTYPMDL(' + mfr
               + ') SRCFILE(QTEMP/PRTAFPWSC) SRCMBR(W)';
         monitor;
           qcmdexc(lkCmd : %len(lkCmd));
         on-error;
           TRYINF = 'Table ' + mfr + ' could not be read (RTVWSCST)';
           return;
         endmon;
         stmt = 'CREATE OR REPLACE ALIAS QTEMP.PRTAFPWSA FOR '
              + 'QTEMP.PRTAFPWSC (W)';
         exec sql execute immediate :stmt;
         stmt = 'SELECT TRIM(SRCDTA) FROM QTEMP.PRTAFPWSA ORDER BY SRCSEQ';
         exec sql prepare sWsc from :stmt;
         exec sql declare cWsc cursor for sWsc;
         exec sql open cWsc;
         if sqlcode < 0;
           TRYINF = 'Table ' + mfr + ' could not be read (SQL)';
           return;
         endif;
         tag = ' ';
         key = '';
         dow hpt.nCodes < 150;
           exec sql fetch cWsc into :line;
           if sqlcode <> 0;
             leave;
           endif;
           if %subst(line + ' ' : 1 : 1) = ':';
             tag = ' ';
             if %scan(':DWRSLT' : line) = 1;
               tag = 'D';
             elseif %scan(':ADDDRWTBLE' : line) = 1;
               tag = 'A';
             elseif %scan(':OUTBINTBLE' : line) = 1;
               tag = 'B';
             elseif %scan(':PAGSIZE' : line) = 1
               and %scan(':PAGSIZXFM' : line) = 0;
               tag = 'P';
               pw = 0;
               pl = 0;
             endif;
             key = '';
           elseif tag = 'D' and %scan('DRAWER=' : line) = 1;
             key = %trim(%subst(line : 8));
             if key = 'DRAWER1';
               key = '1';
             elseif key = 'DRAWER2';
               key = '2';
             elseif key = 'ENVELOPE';
               key = '*E1';
             endif;
           elseif tag = 'A' and %scan('NUMBER=' : line) = 1;
             key = %trim(%subst(line : 8));
           elseif tag = 'B' and %scan('NUMBER=' : line) = 1;
             key = 'B' + %trim(%subst(line : 8));
           elseif tag = 'P' and %scan('PAGWTH=' : line) = 1;
             pw = numOf(%subst(line : 8));
           elseif tag = 'P' and %scan('PAGLEN=' : line) = 1;
             pl = numOf(%subst(line : 8));
             // the pages are A4 portrait: 21.0 x 29.7 cm = 11906 x 16838
             // in 1/1440 inch; the IBM tables say 11952 x 16848
             if %abs(pw - 11906) <= 150 and %abs(pl - 16838) <= 150;
               key = 'A4';
             endif;
           elseif tag <> ' ' and key <> '' and %scan('DATA' : line) = 1;
             p = %scan('''' : line);
             q = 0;
             if p > 0;
               q = %scan('''' : line : p + 1);
             endif;
             if q > p + 1;
               hpt.nCodes += 1;
               hpt.dKey(hpt.nCodes) = key;
               hpt.dCode(hpt.nCodes) =
                 pclText(%subst(line : p + 1 : q - p - 1));
             endif;
             key = '';
           endif;
         enddo;
         exec sql close cWsc;
         hpt.ok = *on;
         // 46 columns: PCL ESC&l..: 1=4H 2=1H 3=5H 4=8H *E1=6h1O
         TRYINF = 'PCL ESC&l..: 1=' + shortPcl(hptCode('1'))
                + ' 2=' + shortPcl(hptCode('2'))
                + ' 3=' + shortPcl(hptCode('3'))
                + ' 4=' + shortPcl(hptCode('4'))
                + ' *E1=' + shortPcl(hptCode('*E1'));
       end-proc;

      *=================================================================
      * &l4H -> 4H (the drawer line shows the common &l once)
      *=================================================================
       dcl-proc shortPcl;
         dcl-pi *n varchar(30);
           c varchar(30) const;
         end-pi;
         if %len(c) > 2 and %subst(c : 1 : 2) = '&l';
           return %subst(c : 3);
         endif;
         return c;
       end-proc;

      *=================================================================
      * Hex data of a WSCST tag -> readable PCL (1B = ESC, no 'ESC'
      * prefix: &l4H)
      *=================================================================
       dcl-proc pclText;
         dcl-pi *n varchar(30);
           hex varchar(80) const;
         end-pi;
         dcl-c HEXD '0123456789ABCDEF';
         // only invariant characters: digits, letters, &
         dcl-c DIGS '0123456789';
         dcl-s res varchar(30);
         dcl-s i   int(10);
         dcl-s v   int(10);
         dcl-s h   varchar(80);

         h = %xlate(LOWERS : UPPERS : hex);
         res = '';
         for i = 1 by 2 to %len(h) - 1;
           v = (%scan(%subst(h : i : 1) : HEXD) - 1) * 16
             + %scan(%subst(h : i + 1 : 1) : HEXD) - 1;
           select;
             when v = 27;
               // ESC: left out, the & that follows marks the command
             when v >= 48 and v <= 57;
               res += %subst(DIGS : v - 47 : 1);
             when v = 38;
               res += '&';
             when v >= 65 and v <= 90;
               res += %subst(UPPERS : v - 64 : 1);
             when v >= 97 and v <= 122;
               res += %subst(LOWERS : v - 96 : 1);
             other;
               res += '.';
           endsl;
           if %len(res) >= 28;
             leave;
           endif;
         endfor;
         return res;
       end-proc;

      *=================================================================
      * Code the table sends for a drawer ('-' when it has no entry)
      *=================================================================
       dcl-proc hptCode;
         dcl-pi *n varchar(30);
           key varchar(10) const;
         end-pi;
         dcl-s i int(10);
         for i = 1 to hpt.nCodes;
           if hpt.dKey(i) = key;
             return hpt.dCode(i);
           endif;
         endfor;
         return '-';
       end-proc;

      *=================================================================
      * OBIN of the panel as a number: 0 = *DEVD or not valid
      *=================================================================
       dcl-proc outBinNbr;
         dcl-pi *n int(10) end-pi;
         dcl-s t varchar(5);
         dcl-s v int(10);
         t = %trim(OBIN);
         if t = '' or t = '*DEVD' or %check('0123456789' : t) > 0;
           return 0;
         endif;
         v = %int(t);
         if v < 1 or v > 65535;
           return 0;
         endif;
         return v;
       end-proc;

      *=================================================================
      * Number at the start of a WSCST value (' 8390' -> 8390)
      *=================================================================
       dcl-proc numOf;
         dcl-pi *n int(10);
           t varchar(100) const;
         end-pi;
         dcl-s s varchar(100);
         dcl-s e int(10);
         s = %trim(t);
         e = %check('0123456789' : s);
         if e = 1 or s = '';
           return 0;
         endif;
         if e > 0;
           s = %subst(s : 1 : e - 1);
         endif;
         if %len(s) > 9;
           return 0;
         endif;
         return %int(s);
       end-proc;

      *=================================================================
      * Page size and output bin commands of the table, as text:
      * page A4 = ESC&l26A, output bin *DEVD = ESC&l0G (auto)
      *=================================================================
       dcl-proc sizeBinText;
         dcl-pi *n varchar(100) end-pi;
         dcl-s a  varchar(30);
         dcl-s b  varchar(30);
         dcl-s r  varchar(100);
         a = hptCode('A4');
         if a = '-';
           r = 'page A4 = none';
         else;
           r = 'page A4 = ESC' + a;
         endif;
         b = hptCode('B' + %char(outBinNbr()));
         r += ', output bin ' + %trim(OBIN) + ' = ';
         if b = '-';
           r += 'none';
         else;
           r += 'ESC' + b;
           if b = '&l0G';
             r += ' (auto)';
           endif;
         endif;
         return r;
       end-proc;

      *=================================================================
      * The text on each tray page: who prints and what it gets
      *=================================================================
       dcl-proc fillTrayCodes;
         dcl-s i  int(10);
         dcl-s c  varchar(30);
         dcl-s n  varchar(4);

         lkOpt.trayDev = 'Output queue of the job: the printer is not '
                       + 'known here (choose an output queue)';
         if OUTQ <> '*JOB' and OUTQ <> *blanks;
           showDevInfo();
           lkOpt.trayDev = 'Output queue ' + %trim(OUTQL) + '/'
                         + %trim(OUTQ) + ': ' + %trim(DEVINF);
           if hpt.dev <> '';
             lkOpt.trayDev = hpt.dev;
           endif;
         endif;
         if hpt.kind = 'H' and hpt.ok;
           lkOpt.trayBin = 'All pages: ' + sizeBinText();
         elseif hpt.kind = 'I';
           lkOpt.trayBin = 'Output bin ' + %trim(OBIN)
                         + ': bin of the printer (IPDS)';
         else;
           lkOpt.trayBin = 'Output bin ' + %trim(OBIN) + ' (OUTBIN of '
                         + 'the printer file); A4 page size';
         endif;
         for i = 1 to lkTrayN;
           n = lkTrayD(i);
           lkOpt.trayBinX(i) = '';
           if lkOpt.trayObn(i) > 0;
             lkOpt.trayBinX(i) = binPageText(lkOpt.trayObn(i));
           elseif lkOpt.trayObn(1) > 0 and hpt.kind = 'H' and hpt.ok;
             // other tray pages have their own bin: not "All pages"
             lkOpt.trayBinX(i) = 'This page (bin of the file): '
                               + sizeBinText();
           endif;
           if hpt.kind = 'H' and hpt.ok;
             c = hptCode(n);
             if c = '-';
               lkOpt.trayCode(i) = 'DRAWER(' + n + '): no entry in the '
                                 + 'table - no paper source is sent';
             else;
               lkOpt.trayCode(i) = 'DRAWER(' + n + ') -> PCL ESC' + c
                                 + '  ' + pclMeaning(c);
             endif;
           elseif hpt.kind = 'H';
             lkOpt.trayCode(i) = 'DRAWER(' + n + '): ' + %trim(TRYINF);
           elseif hpt.kind = 'I';
             lkOpt.trayCode(i) = 'DRAWER(' + n + ') -> IPDS media source '
                               + n + ' (numbered by the printer)';
           else;
             lkOpt.trayCode(i) = 'DRAWER(' + n + ') - see the tables '
                               + 'below';
           endif;
         endfor;
       end-proc;

      *=================================================================
      * Text of a tray page with its own output bin (DDS OUTBIN)
      *=================================================================
       dcl-proc binPageText;
         dcl-pi *n varchar(100);
           b int(10) const;
         end-pi;
         dcl-s c varchar(30);
         dcl-s r varchar(100);
         r = 'This page: OUTBIN(' + %char(b) + ') of the record '
           + '(DDS keyword OUTBIN)';
         if hpt.kind = 'H' and hpt.ok;
           c = hptCode('B' + %char(b));
           if c = '-';
             r += ': no table entry, nothing is sent';
           else;
             r += ' -> PCL ESC' + c;
           endif;
         elseif hpt.kind = 'I';
           r += ' -> IPDS output bin ' + %char(b);
         endif;
         return r;
       end-proc;

      *=================================================================
      * Generic HP meaning of a PCL paper source (&l<n>H...)
      *=================================================================
       dcl-proc pclMeaning;
         dcl-pi *n varchar(40);
           c varchar(30) const;
         end-pi;
         dcl-s p int(10);
         dcl-s v varchar(4);
         p = %scan('H' : c);
         if p = 0;
           // combined command, as for *E1: &l6h1O = source 6, landscape
           p = %scan('h' : c);
           if p >= 4 and %len(c) > p and %subst(c : p + 1) = '1O';
             if %subst(c : 3 : p - 3) = '6';
               return '(HP: envelope feeder, landscape)';
             endif;
             return '(HP: paper source ' + %subst(c : 3 : p - 3)
                  + ', landscape)';
           endif;
         endif;
         if %len(c) < 4 or %subst(c : 1 : 2) <> '&l' or p < 4;
           return '';
         endif;
         v = %subst(c : 3 : p - 3);
         select;
           when v = '0';
             return '(HP: current tray)';
           when v = '1';
             return '(HP: Tray 2, main cassette)';
           when v = '2';
             return '(HP: manual feed)';
           when v = '3';
             return '(HP: manual envelope feed)';
           when v = '4';
             return '(HP: Tray 3 / multipurpose)';
           when v = '5';
             return '(HP: optional lower cassette)';
           when v = '6';
             return '(HP: envelope feeder)';
           when v = '7';
             return '(HP: automatic selection)';
           when v = '8';
             return '(HP: Tray 1)';
         endsl;
         return '(HP: high-capacity or model-specific tray)';
       end-proc;
