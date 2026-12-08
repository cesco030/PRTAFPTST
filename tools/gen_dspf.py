# Generates the display file PRTAFPTSTD (DDS) with exact columns.
# usage: python3 gen_dspf.py ../src/PRTAFPTSTD.dds
import sys
out = []

def L(cond='', c17='', name='', ln='', typ='', dec='', use='', row='', col='', kw=''):
    s = (' ' * 5 + 'A' + cond.ljust(10) + c17.ljust(1) + ' ' + name.ljust(10) + ' '
         + ln.rjust(5) + typ.ljust(1) + dec.rjust(2) + use.ljust(1)
         + str(row).rjust(3) + str(col).rjust(3) + kw)
    s = s.rstrip()
    assert len(s) <= 80, (len(s), s)
    out.append(s)

def wrap(k):
    if len(k) <= 36:
        return [k]
    i = k.rfind(' ', 0, 35)
    assert i > 0, k
    return [k[:i] + ' +'] + wrap(k[i + 1:])

def KW(k, cond=''):
    # cond: '60' -> col 9-10, 'N60' -> N in col 8
    if cond:
        cond = (' N' + cond[1:]) if cond.startswith('N') else ('  ' + cond)
    for w in wrap(k):
        L(cond=cond, kw=w)

def C(t=''):
    out.append(('     A*' + t).rstrip())

def R(name, *kws):
    ks = []
    for k in kws:
        ks += wrap(k)
    L(c17='R', name=name, kw=ks[0] if ks else '')
    for k in ks[1:]:
        L(kw=k)

def H(module, area):
    """help specification: F1 on this area shows a module of PRTAFPTST"""
    L(c17='H', kw='HLPPNLGRP(%s PRTAFPTST)' % module)
    if area == '*RCD':
        L(kw='HLPARA(*RCD)')
    else:
        L(kw='HLPARA(%s)' % area)

def T(row, col, text, *kws):
    """constant text; longer than 34 chars -> adjacent constants"""
    if len(text) > 34:
        cut = text.rfind(' ', 0, 34)
        T(row, col, text[:cut], *kws)
        T(row, col + cut + 1, text[cut + 1:], *kws)
        return
    L(row=row, col=col, kw="'" + text.replace("'", "''") + "'")
    for k in kws:
        if isinstance(k, tuple):
            KW(k[1], cond=k[0])
        else:
            KW(k)

def F(name, ln, typ, dec, use, row, col, *kws):
    L(name=name, ln=str(ln), typ=typ, dec=dec, use=use, row=row, col=col)
    for k in kws:
        if isinstance(k, tuple):
            KW(k[1], cond=k[0])
        else:
            KW(k)

BLU = 'COLOR(BLU)'
HI = 'DSPATR(HI)'
ERR = 'DSPATR(RI PC)'

out.append("     A*PARMS RSTDSP(*YES) DFRWRT(*YES)")
C('---------------------------------------------------------------------')
C(' PRTAFPTSTD - panel of the AFP print test (program PRTAFPTSTR)')
C(' F1 help: help modules in panel group PRTAFPTST')
C('---------------------------------------------------------------------')
L(kw='DSPSIZ(24 80 *DS3)')
L(kw='PRINT')
L(kw='INDARA')
L(kw='ALTHELP(CA01)')
L(kw='HELP')
L(kw="HLPTITLE('PRTAFPTST help')")

# ------------------------------------------------------------------ MAIN
C()
C(' MAIN - print parameters')
R('MAIN', "CA03(03 'Exit')", "CF04(04 'Queue list')",
  "CA05(05 'Reset')", "CF06(06 'Print')",
  "CF10(10 'Colour notes')", "CA12(12 'Cancel')")
H('PNLOUTQ', '05 002 06 079')
H('PNLPRT', '07 002 09 079')
H('PNLSECT', '10 002 19 044')
H('PNLCOPY', '11 046 11 079')
H('PNLHOLD', '12 046 12 079')
H('PNLDUPLX', '13 046 13 079')
H('PNLOBIN', '14 046 14 079')
H('PNLPDF', '15 046 15 079')
H('PNLDRW', '16 046 16 079')
H('PNLTRYL', '17 046 17 079')
H('PNLTRYB', '18 046 18 079')
H('PNLSAMP', '20 002 20 079')
H('PNLIMG', '21 002 21 079')
H('PNLPDFP', '22 002 22 079')
H('PNLMAIN', '*RCD')
T(1, 2, 'PRTAFPTST', BLU)
T(1, 24, 'AFP / DDS print quality test', HI)
L(row=1, col=62, kw='DATE')
KW('EDTCDE(Y)')
L(row=1, col=72, kw='TIME')
L(row=2, col=2, kw='USER')
L(row=2, col=62, kw='SYSNAME')
T(4, 2, 'Type choices, press Enter to check,')
T(4, 38, 'F6=Print.')
T(5, 2, 'Output queue  . . . . . . . .')
F('OUTQ', 10, 'A', '', 'B', 5, 33, ('31', ERR))
T(5, 46, 'Name, *JOB, F4=List', BLU)
T(6, 2, '  Library . . . . . . . . . .')
F('OUTQL', 10, 'A', '', 'B', 6, 33, ('32', ERR))
T(6, 46, 'Name, *LIBL', BLU)
T(7, 2, 'Printer . . . . . . . . . . :')
F('DEVINF', 46, 'A', '', 'O', 7, 33, ('50', 'COLOR(PNK)'), ('51', 'COLOR(WHT)'))
T(8, 2, 'Queue . . . . . . . . . . . :')
F('OQINF', 46, 'A', '', 'O', 8, 33)
T(9, 2, 'Drawers (paper source)  . . :')
F('TRYINF', 46, 'A', '', 'O', 9, 33)

T(10, 2, 'Sections to print (Y/N)', HI)
T(10, 46, 'Print options', HI)
secs = [('SPAL', 'FGID font palette . . . .'),
        ('SRES', 'FNTCHRSET / CDEFNT  . . .'),
        ('SATT', 'Attributes, colours, sizes'),
        ('SGRA', 'Graphics, 1D/2D bar codes'),
        ('SIMG', 'IFS images (AFPRSC) . . .'),
        ('SXBC', 'Extra bar codes . . . . .'),
        ('SUNI', 'Unicode / international .'),
        ('STRY', 'Paper tray pages  . . . .'),
        ('SFNT', 'Font Collection 5733-B45 ')]
for i, (n, t) in enumerate(secs):
    T(11 + i, 4, t)
    F(n, 1, 'A', '', 'B', 11 + i, 32, ('33', ERR))
T(11, 48, 'Copies  . . . . . .')
F('COPIES', 2, 'Y', '0', 'B', 11, 70, 'EDTCDE(Z)', ('34', ERR))
T(12, 48, 'Hold spooled file .')
F('HOLD', 1, 'A', '', 'B', 12, 70, ('35', ERR))
T(13, 48, 'Duplex  . . . . . .')
F('DUPLEX', 7, 'A', '', 'B', 13, 70, ('36', ERR))
T(14, 48, 'Output bin  . . . .')
F('OBIN', 5, 'A', '', 'B', 14, 70, ('42', ERR))
T(15, 48, 'Also create PDF . .')
F('PDF', 1, 'A', '', 'B', 15, 70, ('37', ERR))
T(16, 48, 'Drawer, all pages .')
F('DRWALL', 4, 'A', '', 'B', 16, 70, ('40', ERR))
T(17, 48, 'Tray drawers')
F('TRAYLS', 18, 'A', '', 'B', 17, 62, ('41', ERR))
T(18, 48, 'Tray out bins')
F('TRAYOB', 18, 'A', '', 'B', 18, 62, ('43', ERR))

T(20, 2, 'Font sample text  . .')
F('SAMPLE', 48, 'A', '', 'B', 20, 26, 'CHECK(LC)')
T(21, 2, 'IFS image folder  . .')
F('IMGDIR', 54, 'A', '', 'B', 21, 26, 'CHECK(LC)', ('38', ERR))
T(22, 2, 'IFS PDF file  . . . .')
F('PDFPTH', 54, 'A', '', 'B', 22, 26, 'CHECK(LC)', ('39', ERR))

F('MSG', 78, 'A', '', 'O', 23, 2, ('60', 'COLOR(RED)'), ('N60', 'COLOR(WHT)'))
T(24, 2, 'F1=Help  F3=Exit  F4=List', BLU)
T(24, 29, 'F5=Reset  F6=Print', BLU)
T(24, 49, 'F10=Colour notes  F12=Cancel', BLU)

# ------------------------------------------------------------ OUTQ list
C()
C(' OQSFL / OQCTL - output queue list window (F4)')
R('OQSFL', 'SFL')
F('OQOPT', 1, 'A', '', 'B', 4, 2)
F('OQNAM', 10, 'A', '', 'O', 4, 5)
F('OQLIB', 10, 'A', '', 'O', 4, 16)
F('OQNF', 7, 'Y', '0', 'O', 4, 27, 'EDTCDE(Z)')
F('OQTXT', 26, 'A', '', 'O', 4, 35)
R('OQCTL', 'SFLCTL(OQSFL)', 'SFLSIZ(0999)', 'SFLPAG(0010)',
  'WINDOW(3 8 16 62)', "CA12(12 'Cancel')", 'OVERLAY')
KW('SFLDSP', cond='71')
KW('SFLDSPCTL')
KW('SFLCLR', cond='72')
KW('SFLEND(*MORE)', cond='73')
H('PNLOQLST', '01 001 14 060')
T(1, 2, 'Select output queue', HI)
T(1, 38, 'Enter=Select  F12=Cancel', BLU)
T(2, 2, 'Starts with:')
F('OQPOS', 10, 'A', '', 'B', 2, 15)
T(2, 27, '1=Select', BLU)
F('OQMSG', 24, 'A', '', 'O', 2, 37, 'COLOR(WHT)')
T(3, 2, 'Op Queue      Library', HI)
T(3, 27, '  Files Description', HI)



# ------------------------------------------------------------ INFO window
C()
C(' INFO - notes on colours and HP printers (Host Print Transform)')
R('INFO', 'WINDOW(2 4 19 70)', "CA03(03 'Exit')", "CA12(12 'Cancel')")
H('PNLINFO', '*RCD')
T(1, 2, 'Colours and HP printers (PCL / HPT)', HI)
lines = [
    'HP LAN printers (*HPCOLORLJ etc.) receive PCL',
    'through Host Print Transform (HPT).',
    'HPT prints in colour ONLY the named colours:',
    '  BLK BLU BRN GRN PNK RED TRQ YLW',
    'also inside BOX/LINE (*COLOR name).',
    '*RGB, *CMYK, *CIELAB and *HIGHLIGHT (extended',
    'colour) print BLACK: the RGB grey scale too.',
    'For greys, shades and logos use JPEG or TIFF',
    'images with AFPRSC (supported by HPT 7.2+).',
    'CHRSIZ is not supported by HPT.',
    'IPDS printers (AFP *YES, PSF) and IBM i PDF',
    '(Transform Services) support all colours.',
    'The Printer line on the panel shows the mode:',
    'HPT (pink) or IPDS/PSF (white).',
]
for i, t in enumerate(lines):
    # split long constants in two pieces
    if len(t) <= 34:
        T(3 + i, 3, t)
    else:
        cut = t.rfind(' ', 0, 34)
        T(3 + i, 3, t[:cut])
        T(3 + i, 3 + cut + 1, t[cut + 1:])
T(18, 2, 'Enter=Return  F12=Cancel', BLU)

# ------------------------------------------------------------ WAIT window
C()
C(' WAIT - processing message')
R('WAIT', 'WINDOW(10 18 3 44)', 'FRCDTA')
T(2, 3, 'Creating spooled file...', HI)

open(sys.argv[1], 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
print(len(out), 'lines')
