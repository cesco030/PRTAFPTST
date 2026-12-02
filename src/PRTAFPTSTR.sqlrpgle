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
         item  char(10) dim(7);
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
         COPIES = 1;
         HOLD   = 'N';
         DUPLEX = '*NO';
         PDF    = 'N';
         SAMPLE = *blanks;
         IMGDIR = '*DFT';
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
           or yesNo(SUNI) = '?';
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
         lkOpt.copies    = COPIES;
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
