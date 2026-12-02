# build.sh - builds PRTAFPTST from these sources into a library.
# Run it with QShell from this folder:
#     QSH CMD('cd /path/to/PRTAFPTST/src && sh build.sh MYLIB')
# (QShell, not the PASE shell: the QShell builtin "liblist" puts the library in the library
# list of the job, so that the compiles find the display and printer files.)
# The library must exist.  The objects are replaced; the source file PRTAFPTSRC that the
# build makes in the library is deleted at the end (KEEPSRC=1 keeps it).
# The character data of the test pages is in CCSID 1144 (Latin-1 with euro): the programs
# are compiled with TGTCCSID(1144) on every system.
# TGTRLS=V7R4M0 sh build.sh MYLIB compiles the programs for an earlier release (default *CURRENT).
B=$(echo "$1" | tr 'a-z' 'A-Z')
if test -z "$B"; then echo "usage: sh build.sh <library>"; exit 1; fi
S=$(pwd)
F=PRTAFPTSRC
R=${TGTRLS:-*CURRENT}
bad=0
cl() {   # run a CL command, print it and its messages
  echo "> $1"
  system "$1" < /dev/null > /tmp/prtafptst-build.$$ 2>&1; r=$?
  grep -E "^[A-Z]{3}[0-9A-F]{4}" /tmp/prtafptst-build.$$ | grep -v -E "^CPC|^CPI|^CPD000D" | head -8
  rm -f /tmp/prtafptst-build.$$
  if test $r -ne 0; then echo "  FAILED (messages: job log; compile listing: spooled files of this job)"; bad=$((bad+1)); fi
  return $r
}
for f in PRTAFPTSTE.rpgle PRTAFPTSTR.sqlrpgle PRTAFPTSTH.rpgleinc PRTAFPTSTP.dds \
         PRTAFPTSTD.dds PRTAFPTST.cmd PRTAFPTST.pnlgrp; do
  test -f $f || { echo "NO SOURCE $f"; exit 1; }
  setccsid 1208 $f
done
echo "=== PRTAFPTST build into $B, $(date)"
cl "CHKOBJ OBJ(QSYS/$B) OBJTYPE(*LIB)" || exit 1
# QShell builtin: the library list of this job, inherited by the commands below
liblist -a $B > /dev/null 2>&1

# ---- DDS, command and help through a source file
system "DLTF FILE($B/$F)" < /dev/null > /dev/null 2>&1
cl "CRTSRCPF FILE($B/$F) RCDLEN(112) CCSID(1144) TEXT('PRTAFPTST build sources')" || exit 1
if ! system "CHKOBJ OBJ(*LIBL/$F) OBJTYPE(*FILE)" < /dev/null > /dev/null 2>&1; then
  echo "library $B is not in the library list of this job: run build.sh with QShell (see above)"
  exit 1
fi
for m in PRTAFPTSTP:PRTAFPTSTP.dds PRTAFPTSTD:PRTAFPTSTD.dds PRTAFPTST:PRTAFPTST.cmd \
         PRTAFPTSTG:PRTAFPTST.pnlgrp; do
  mb=${m%%:*}; fl=${m#*:}
  cl "CPYFRMSTMF FROMSTMF('$S/$fl') TOMBR('/QSYS.LIB/$B.LIB/$F.FILE/$mb.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" \
    || echo "COPY FAILED $fl"
done

cl "CRTPRTF FILE($B/PRTAFPTSTP) SRCFILE($B/$F) SRCMBR(PRTAFPTSTP) DEVTYPE(*AFPDS) UOM(*CM) PAGESIZE(29.7 21.0 *UOM) PAGRTT(0) FONT(011) HOLD(*NO) SAVE(*NO) USRDTA(PRTAFPTST) TEXT('PRTAFPTST - AFP print test pages') REPLACE(*YES)" \
  || echo "NOT CREATED PRTAFPTSTP"
cl "CRTDSPF FILE($B/PRTAFPTSTD) SRCFILE($B/$F) SRCMBR(PRTAFPTSTD) RSTDSP(*YES) DFRWRT(*YES) TEXT('PRTAFPTST - panel') REPLACE(*YES)" \
  || echo "NOT CREATED PRTAFPTSTD"
cl "CRTPNLGRP PNLGRP($B/PRTAFPTST) SRCFILE($B/$F) SRCMBR(PRTAFPTSTG) REPLACE(*YES) TEXT('PRTAFPTST - help')" \
  || echo "NOT CREATED PRTAFPTST *PNLGRP"

# ---- programs
cl "CRTBNDRPG PGM($B/PRTAFPTSTE) SRCSTMF('$S/PRTAFPTSTE.rpgle') INCDIR('$S') TGTCCSID(1144) TGTRLS($R) DBGVIEW(*SOURCE) TEXT('PRTAFPTST - print engine') REPLACE(*YES)" \
  || echo "NOT CREATED PRTAFPTSTE"
cl "CRTSQLRPGI OBJ($B/PRTAFPTSTR) SRCSTMF('$S/PRTAFPTSTR.sqlrpgle') INCDIR('$S') COMMIT(*NONE) TGTRLS($R) DBGVIEW(*SOURCE) CVTCCSID(1144) COMPILEOPT('TGTCCSID(1144)') TEXT('PRTAFPTST - command processing program') REPLACE(*YES)" \
  || echo "NOT CREATED PRTAFPTSTR"

# ---- the test images in a table (the package needs no IFS files)
cl "RUNSQL SQL('CREATE OR REPLACE TABLE $B.PRTAFPTSTI (NAME VARCHAR(64) NOT NULL PRIMARY KEY, DATA BLOB(1M) NOT NULL) ON REPLACE DELETE ROWS') COMMIT(*NONE) NAMING(*SQL)" \
  || echo "NOT CREATED PRTAFPTSTI"
cl "RUNSQL SQL('LABEL ON TABLE $B.PRTAFPTSTI IS ''PRTAFPTST - test images''') COMMIT(*NONE) NAMING(*SQL)"
for i in prtafptst_logo_bw.tif prtafptst_logo_color.jpg prtafptst_chart.jpg prtafptst_gray.jpg; do
  cl "RUNSQL SQL('INSERT INTO $B.PRTAFPTSTI SELECT ''$i'', LINE FROM TABLE(QSYS2.IFS_READ_BINARY(PATH_NAME => ''$S/img/$i'', END_OF_LINE => ''NONE'', MAXIMUM_LINE_LENGTH => 1000000))') COMMIT(*NONE) NAMING(*SQL)" \
    || echo "NOT COPIED $i"
done

# ---- command last: it points to the program and the help through *LIBL
cl "CRTCMD CMD($B/PRTAFPTST) PGM(*LIBL/PRTAFPTSTR) SRCFILE($B/$F) SRCMBR(PRTAFPTST) HLPPNLGRP(*LIBL/PRTAFPTST) HLPID(PRTAFPTST) TEXT('AFP/DDS print quality test') REPLACE(*YES)" \
  || echo "NOT CREATED PRTAFPTST *CMD"

test "$KEEPSRC" = "1" || system "DLTF FILE($B/$F)" < /dev/null > /dev/null 2>&1
n=0
for o in PRTAFPTST:CMD PRTAFPTST:PNLGRP PRTAFPTSTR:PGM PRTAFPTSTE:PGM PRTAFPTSTP:FILE \
         PRTAFPTSTD:FILE PRTAFPTSTI:FILE; do
  if system "CHKOBJ OBJ($B/${o%%:*}) OBJTYPE(*${o#*:})" < /dev/null > /dev/null 2>&1; then n=$((n+1)); else echo "missing ${o%%:*} *${o#*:}"; fi
done
echo "=== $n of 7 objects in $B, $bad failed commands"
if test $n -eq 7 && test $bad -eq 0; then echo "PRTAFPTST built"; exit 0; fi
exit 1
