# Generates the printer file PRTAFPTSTP (DDS) with exact column layout.
# usage: python3 gen_dds.py ../src/PRTAFPTSTP.dds
import sys

out = []

def L(cond='', c17='', name='', ln='', typ='', dec='', use='', kw=''):
    s = (' ' * 5 + 'A' + cond.ljust(10) + c17.ljust(1) + ' ' + name.ljust(10) + ' '
         + ln.rjust(5) + typ.ljust(1) + dec.rjust(2) + use.ljust(1) + ' ' * 6 + kw)
    s = s.rstrip()
    assert len(s) <= 80, (len(s), s)
    out.append(s)

def C(text=''):
    s = ('     A*' + text).rstrip()
    assert len(s) <= 80, s
    out.append(s)

def wrap(k):
    if len(k) <= 36:
        return [k]
    i = k.rfind(' ', 0, 35)
    assert i > 0, k
    return [k[:i] + ' +'] + wrap(k[i+1:])

def expand(kws):
    r = []
    for k in kws:
        r += wrap(k)
    return r

def KW(*kws, cond=''):
    for k in kws:
        assert len(k) <= 36, (len(k), k)
        L(cond=cond, kw=k)

def R(name, *kws):
    kws = expand(kws)
    L(c17='R', name=name, kw=kws[0] if kws else '')
    for k in kws[1:]:
        KW(k)

def F(name, ln, typ, dec='', use='', kws=()):
    kws = expand(list(kws))
    L(name=name, ln=str(ln), typ=typ, dec=dec, use=use, kw=kws[0] if kws else '')
    for k in kws[1:]:
        KW(k)

def P53(name):  # 5S 3P position/length P-field
    F(name, 5, 'S', '3', 'P')

def pos(y, x):
    return f'POSITION({y} {x})'

def H(ps):   # Helvetica roman
    return f'FONT(2304 (*POINTSIZE {ps}))'

def HB(ps):
    return f'FONT(2305 (*POINTSIZE {ps}))'

def HI(ps):
    return f'FONT(2306 (*POINTSIZE {ps}))'

# --------------------------------------------------------------------------
out.append('     A*PARMS DEVTYPE(*AFPDS) UOM(*CM) PAGESIZE(29.7 21.0 *UOM)')
out.append('     A*PARMS PAGRTT(0) FONT(011) HOLD(*NO) SAVE(*NO)')
out.append("     A*PARMS USRDTA(PRTAFPTST) TEXT('PRTAFPTST - AFP print test pages')")
C('-----------------------------------------------------------------------')
C(' PRTAFPTSTP - AFP print test pages (PRTAFPTST)')
C('   All records use POSITION (UOM *CM, A4 sheet 21 x 29.7).')
C('   DDS rules followed (IBM i 7.5 DDS for printer files):')
C('   - records with BOX/LINE/ENDPAGE: no constants, POSITION fields')
C('   - BARCODE never with FONT/CHRSIZ on the same field')
C('   - CHRSIZ and TXTRTT on separate fields/records')
C('   - position P-field: 5S 3P; FONT id 10A P; pointsize 4S 1P')
C('   - FNTCHRSET/CDEFNT names 8A P (search *LIBL + font libraries)')
C('-----------------------------------------------------------------------')

# ---------------- HDR: page header --------------------------------------
C()
C(' HDR - page header (box, coloured rule, titles)')
R('HDR',
  'BOX(1.000 1.000 3.400 20.000 *MEDIUM)',
  'LINE(1.000 15.000 2.400 *VRT +',
  '*NARROW)',
  'LINE(3.600 1.000 19.000 *HRZ 0.080 +',
  '(*COLOR *RGB 0 40 90))')
F('HTITLE', 50, 'A', kws=[pos('1.900', '1.400'), HB(16)])
F('HSUB1', 80, 'A', kws=[pos('2.500', '1.400'), H(8)])
F('HSUB2', 80, 'A', kws=[pos('3.000', '1.400'), H(8)])
F('HPAGE', 12, 'A', kws=[pos('1.900', '15.400'), HB(12)])
F('HPRT', 26, 'A', kws=[pos('2.500', '15.400'), H(8)])
F('HDATE', 26, 'A', kws=[pos('3.000', '15.400'), H(8)])

# ---------------- FTR: footer + page eject ------------------------------
C()
C(' FTR - page footer + page eject (ENDPAGE)')
R('FTR', 'ENDPAGE',
  'LINE(28.200 1.000 19.000 *HRZ +',
  '*NARROW)')
F('FTXT', 120, 'A', kws=[pos('28.650', '1.000'), HI(7)])

# ---------------- SECT: section heading ---------------------------------
C()
C(' SECT - section title (position set by the program)')
R('SECT', 'LINE(&SLY 1.000 19.000 *HRZ +', '*NARROW)')
F('STXT', 70, 'A', kws=['POSITION(&SY 1.000)', HB(11)])
F('SDSC', 120, 'A', kws=['POSITION(&SDY 1.000)', HI(7)])
P53('SY'); P53('SLY'); P53('SDY')

# ---------------- FROW: FGID + point size -------------------------------
C()
C(' FROW - palette row: variable FGID with *POINTSIZE h/w')
R('FROW', 'LINE(&FLY 1.200 18.000 *HRZ 0.015 +',
  '(*COLOR *RGB 60 60 60))')
F('FLBL', 40, 'A', kws=['POSITION(&FY 1.200)', H(7)])
F('FPRP', 14, 'A', kws=['POSITION(&FY 5.450)', HI(6)])
F('FSMP', 48, 'A', kws=['POSITION(&FY 7.000)',
                         'FONT(&FFNT +',
                         '(*POINTSIZE &FPS &FPW))'])
F('FFNT', 10, 'A', use='P')
F('FPS', 4, 'S', '1', 'P')
F('FPW', 4, 'S', '1', 'P')
P53('FY'); P53('FLY')

# ---------------- NROW: FGID without point size -------------------------
C()
C(' NROW - palette row: fixed-pitch FGID (no *POINTSIZE)')
R('NROW', 'LINE(&NLY 1.200 18.000 *HRZ 0.015 +',
  '(*COLOR *RGB 60 60 60))')
F('NLBL', 40, 'A', kws=['POSITION(&NY 1.200)', H(7)])
F('NPRP', 14, 'A', kws=['POSITION(&NY 5.450)', HI(6)])
F('NSMP', 48, 'A', kws=['POSITION(&NY 7.000)', 'FONT(&NFNT)'])
F('NFNT', 10, 'A', use='P')
P53('NY'); P53('NLY')

# ---------------- CROW: FNTCHRSET ---------------------------------------
C()
C(' CROW - font character set + code page (FNTCHRSET)')
R('CROW', 'LINE(&CLY 1.200 18.000 *HRZ 0.015 +',
  '(*COLOR *RGB 60 60 60))')
F('CLBL', 40, 'A', kws=['POSITION(&CY 1.200)', H(7)])
F('CPRP', 14, 'A', kws=['POSITION(&CY 5.450)', HI(6)])
F('CSMP', 48, 'A', kws=['POSITION(&CY 7.000)',
                         'FNTCHRSET(&CCS &CCP +',
                         '(*POINTSIZE &CPS &CPW))'])
F('CCS', 8, 'A', use='P')
F('CCP', 8, 'A', use='P')
F('CPS', 4, 'S', '1', 'P')
F('CPW', 4, 'S', '1', 'P')
P53('CY'); P53('CLY')

# ---------------- DROW: CDEFNT ------------------------------------------
C()
C(' DROW - coded font (CDEFNT)')
R('DROW', 'LINE(&DLY 1.200 18.000 *HRZ 0.015 +',
  '(*COLOR *RGB 60 60 60))')
F('DLBL', 40, 'A', kws=['POSITION(&DY 1.200)', H(7)])
F('DPRP', 14, 'A', kws=['POSITION(&DY 5.450)', HI(6)])
F('DSMP', 48, 'A', kws=['POSITION(&DY 7.000)', 'CDEFNT(&DCF)'])
F('DCF', 8, 'A', use='P')
P53('DY'); P53('DLY')

# ---------------- TROW: TrueType font (FONTNAME) -------------------------
C()
C(' TROW - palette row: TrueType font by name (FONTNAME), UTF-16 sample')
R('TROW', 'LINE(&TLY 1.200 18.000 *HRZ 0.015 +',
  '(*COLOR *RGB 60 60 60))')
F('TLBL', 40, 'A', kws=['POSITION(&TY 1.200)', H(7)])
F('TPRP', 14, 'A', kws=['POSITION(&TY 5.450)', HI(6)])
F('TSMP', 48, 'G', kws=['POSITION(&TY 7.000)',
                        'FONTNAME(&TFNT (*POINTSIZE &TPS))',
                        'CCSID(1200 *NOCONVERT)'])
F('TFNT', 32, 'A', use='P')
F('TPS', 4, 'S', '1', 'P')
P53('TY'); P53('TLY')

# ---------------- PROW: point-size ladder -------------------------------
C()
C(' PROW - point size ladder (variable font, size and position)')
R('PROW')
F('PTXT', 14, 'A', kws=['POSITION(&PY &PX)',
                         'FONT(&PFNT (*POINTSIZE &PPS))'])
F('PFNT', 10, 'A', use='P')
F('PPS', 4, 'S', '1', 'P')
P53('PY'); P53('PX')

# ---------------- LBL: generic small label ------------------------------
C()
C(' LBL - generic 7 pt label')
R('LBL')
F('LTXT', 40, 'A', kws=['POSITION(&LY &LX)', H(7)])
P53('LY'); P53('LX')

# ---------------- TRAYD / TTXT: paper tray pages -----------------------
C()
C(' TRAYD - written first on a tray page: DRAWER(&TDW) selects the drawer')
C('         of that page (4A: 0001-0255 with leading zeros, or *E1)')
R('TRAYD', 'DRAWER(&TDW)')
F('TDDUM', 1, 'A', kws=['POSITION(1.000 1.000)', H(6)])
F('TDW', 4, 'A', use='P')
C()
C(' TRAYB - as TRAYD, with the record-level OUTBIN(&TBO): drawer and output')
C('         bin of that page (OUTBIN 1-65535, 5S 0)')
R('TRAYB', 'DRAWER(&TBW)', 'OUTBIN(&TBO)')
F('TBDUM', 1, 'A', kws=['POSITION(1.000 1.000)', H(6)])
F('TBW', 4, 'A', use='P')
F('TBO', 5, 'S', '0', 'P')
C()
C(' TTXT - text line with variable font, size and position')
R('TTXT')
F('TTTXT', 130, 'A', kws=['POSITION(&TTY &TTX)',
                          'FONT(&TTF (*POINTSIZE &TTP))'])
F('TTF', 10, 'A', use='P')
F('TTP', 4, 'S', '1', 'P')
P53('TTY'); P53('TTX')

# ---------------- HLINE / VLINE: generic lines --------------------------
C()
C(' HLINE / VLINE - generic lines (variable position/length/width)')
R('HLINE', 'LINE(&HLY &HLX &HLL *HRZ &HLW)')
P53('HLY'); P53('HLX'); P53('HLL'); P53('HLW')
R('VLINE', 'LINE(&VLY &VLX &VLL *VRT &VLW)')
P53('VLY'); P53('VLX'); P53('VLL'); P53('VLW')

# ---------------- ATTR1: underline/highlight/edit codes -----------------
C()
C(' ATTR1 - UNDERLINE, HIGHLIGHT, EDTCDE')
R('ATTR1')
F('A1NOR', 26, 'A', kws=[pos('5.900', '1.200'), H(11)])
F('A1UND', 26, 'A', kws=[pos('5.900', '7.400'), H(11), 'UNDERLINE'])
F('A1HIG', 26, 'A', kws=[pos('5.900', '13.600'), H(11), 'HIGHLIGHT'])
F('A1UHB', 30, 'A', kws=[pos('6.800', '1.200'), HB(11),
                          'UNDERLINE', 'HIGHLIGHT'])
F('A1EDJ', 15, 'S', '2', kws=[pos('6.800', '9.000'),
                               'FONT(416 (*POINTSIZE 10))', 'EDTCDE(J)'])
F('A1DTE', 8, 'S', '0', kws=[pos('6.800', '15.200'),
                              'FONT(416 (*POINTSIZE 10))', 'EDTCDE(Y)'])

# ---------------- ATTR2: CHRSIZ ------------------------------------------
C()
C(' ATTR2 - CHRSIZ (character expansion, IPDS only) font 011')
R('ATTR2')
F('A2C12', 10, 'A', kws=[pos('8.900', '1.200'), 'FONT(11)', 'CHRSIZ(1 2)'])
F('A2C21', 10, 'A', kws=[pos('8.900', '4.400'), 'FONT(11)', 'CHRSIZ(2 1)'])
F('A2C22', 10, 'A', kws=[pos('8.900', '10.400'), 'FONT(11)', 'CHRSIZ(2 2)'])
F('A2C33', 6, 'A', kws=[pos('10.100', '1.200'), 'FONT(11)', 'CHRSIZ(3 3)'])
F('A2C44', 4, 'A', kws=[pos('10.100', '7.000'), 'FONT(11)', 'CHRSIZ(4 4)'])

# ---------------- ATTR3: TXTRTT ------------------------------------------
C()
C(' ATTR3 - text rotation TXTRTT 0/90/180/270 around a cross')
R('ATTR3',
  'BOX(13.300 1.200 18.100 9.200 +',
  '*NARROW)',
  'LINE(15.700 1.200 8.000 *HRZ 0.010)',
  'LINE(13.300 5.200 4.800 *VRT 0.010)',
  # red crosses on the POSITION point of each rotated field
  'LINE(15.550 5.230 0.240 *HRZ 0.010 (*COLOR RED))',
  'LINE(15.430 5.350 0.240 *VRT 0.010 (*COLOR RED))',
  'LINE(15.850 5.580 0.240 *HRZ 0.010 (*COLOR RED))',
  'LINE(15.730 5.700 0.240 *VRT 0.010 (*COLOR RED))',
  'LINE(15.850 4.930 0.240 *HRZ 0.010 (*COLOR RED))',
  'LINE(15.730 5.050 0.240 *VRT 0.010 (*COLOR RED))',
  'LINE(15.550 4.580 0.240 *HRZ 0.010 (*COLOR RED))',
  'LINE(15.430 4.700 0.240 *VRT 0.010 (*COLOR RED))')
F('A3R0', 10, 'A', kws=[pos('15.550', '5.350'), HB(9), 'TXTRTT(0)'])
F('A3R90', 10, 'A', kws=[pos('15.850', '5.700'), HB(9), 'TXTRTT(90)'])
F('A3R180', 10, 'A', kws=[pos('15.850', '5.050'), HB(9), 'TXTRTT(180)'])
F('A3R270', 10, 'A', kws=[pos('15.550', '4.700'), HB(9), 'TXTRTT(270)'])

# ---------------- ATTR4: COLOR -------------------------------------------
C()
C(' ATTR4 - COLOR: named, *RGB, *CMYK, *CIELAB, *HIGHLIGHT')
R('ATTR4')
names = ['BLK', 'BLU', 'BRN', 'GRN', 'PNK', 'RED', 'TRQ', 'YLW']
for i, n in enumerate(names):
    x = 10.000 + i * 1.150
    F(f'A4N{i+1}', 3, 'A', kws=[pos('14.000', f'{x:.3f}'), HB(12), f'COLOR({n})'])
rows = [
    ('14.900', [('A4R1', 'COLOR(*RGB 100 0 0)'), ('A4R2', 'COLOR(*RGB 0 70 0)'),
                ('A4R3', 'COLOR(*RGB 0 0 100)'), ('A4R4', 'COLOR(*RGB 50 50 50)')]),
    ('15.800', [('A4C1', 'COLOR(*CMYK 100 0 0 0)'), ('A4C2', 'COLOR(*CMYK 0 100 0 0)'),
                ('A4C3', 'COLOR(*CMYK 0 0 100 0)'), ('A4C4', 'COLOR(*CMYK 0 0 0 100)')]),
    ('16.700', [('A4L1', 'COLOR(*CIELAB 50.00 60 40)'), ('A4L2', 'COLOR(*CIELAB 60.00 -50 50)'),
                ('A4H1', 'COLOR(*HIGHLIGHT 1 100)'), ('A4H2', 'COLOR(*HIGHLIGHT 1 40)')]),
]
for y, flds in rows:
    for i, (n, kw) in enumerate(flds):
        x = 9.800 + i * 2.400
        F(n, 12, 'A', kws=[pos(y, f'{x:.3f}'), HB(9), kw])

# ---------------- LSPEC: special line widths + colored lines -----------
C()
C(' LSPEC - *NARROW/*MEDIUM/*WIDE widths and coloured lines')
R('LSPEC',
  'LINE(5.600 1.200 8.000 *HRZ *NARROW)',
  'LINE(6.200 1.200 8.000 *HRZ *MEDIUM)',
  'LINE(6.800 1.200 8.000 *HRZ *WIDE)',
  'LINE(5.200 12.000 3.600 *VRT +',
  '*NARROW)',
  'LINE(5.200 12.800 3.600 *VRT +',
  '*MEDIUM)',
  'LINE(5.200 13.600 3.600 *VRT *WIDE)',
  'LINE(5.200 16.800 3.600 *VRT 0.100 +',
  '(*COLOR *RGB 100 0 0))',
  'LINE(5.200 17.400 3.600 *VRT 0.100 +',
  '(*COLOR RED))',
  'LINE(5.200 18.000 3.600 *VRT 0.100 +',
  '(*COLOR BLU))',
  'LINE(5.200 18.600 3.600 *VRT 0.100 +',
  '(*COLOR *HIGHLIGHT 1 50))')

# ---------------- BOXES: nested + colored -------------------------------
C()
C(' BOXES - nested boxes with different widths and coloured boxes')
R('BOXES',
  'BOX(15.200 1.200 19.600 7.200 +',
  '*NARROW)',
  'BOX(15.600 1.600 19.200 6.800 +',
  '*MEDIUM)',
  'BOX(16.000 2.000 18.800 6.400 *WIDE)',
  'BOX(16.400 2.400 18.400 6.000 0.100)',
  'BOX(16.800 2.800 18.000 5.600 0.200)',
  'BOX(15.200 7.500 16.500 8.600 *WIDE +',
  '(*COLOR *RGB 100 0 0))',
  'BOX(16.750 7.500 18.050 8.600 *WIDE +',
  '(*COLOR *RGB 0 70 0))',
  'BOX(18.300 7.500 19.600 8.600 *WIDE +',
  '(*COLOR *RGB 0 0 100))',
  'BOX(15.200 8.900 16.500 10.000 +',
  '*WIDE (*COLOR RED))',
  'BOX(16.750 8.900 18.050 10.000 +',
  '*WIDE (*COLOR GRN))',
  'BOX(18.300 8.900 19.600 10.000 +',
  '*WIDE (*COLOR BLU))')

# ---------------- TABLE: grid with text ---------------------------------
C()
C(' TABLE - document-style grid with text and edited numbers')
R('TABLE',
  'BOX(15.200 10.200 19.600 19.200 +',
  '*MEDIUM)',
  'LINE(15.900 10.200 9.000 *HRZ +',
  '*MEDIUM)',
  'LINE(16.825 10.200 9.000 *HRZ +',
  '*NARROW)',
  'LINE(17.750 10.200 9.000 *HRZ +',
  '*NARROW)',
  'LINE(18.675 10.200 9.000 *HRZ +',
  '*NARROW)',
  'LINE(15.200 12.400 4.400 *VRT +',
  '*NARROW)',
  'LINE(15.200 15.600 4.400 *VRT +',
  '*NARROW)',
  'LINE(15.200 16.800 4.400 *VRT +',
  '*NARROW)')
F('THCOD', 10, 'A', kws=[pos('15.700', '10.400'), HB(9)])
F('THDES', 16, 'A', kws=[pos('15.700', '12.600'), HB(9)])
F('THQTA', 6, 'A', kws=[pos('15.700', '15.750'), HB(9)])
F('THIMP', 10, 'A', kws=[pos('15.700', '16.950'), HB(9)])
for r, y in enumerate(['16.500', '17.425', '18.350', '19.275']):
    n = r + 1
    F(f'T{n}COD', 10, 'A', kws=[pos(y, '10.400'), H(9)])
    F(f'T{n}DES', 20, 'A', kws=[pos(y, '12.600'), H(9)])
    F(f'T{n}QTA', 5, 'S', '0', kws=[pos(y, '15.750'),
                                   'FONT(416 (*POINTSIZE 9))', 'EDTCDE(3)'])
    F(f'T{n}IMP', 9, 'S', '2', kws=[pos(y, '16.900'),
                                   'FONT(416 (*POINTSIZE 8))', 'EDTCDE(2)'])

# ---------------- WEDGE: gray scale + color patches ----------------------
C()
C(' WEDGE - grey scale and colour patches (LINE 0.45 cm wide)')
C('   row 1: *RGB greys (PT3 extended colour: PSF/IPDS and PDF, NOT HPT)')
C('   row 2: same greys as a JPEG image (record IMG, HPT too)')
C('   row 3: *RGB/*CMYK/*CIELAB/*HIGHLIGHT colours (PT3: NOT HPT)')
C('   row 4: 8 named colours BLK..YLW (PT1: work with HPT too)')
kws = []
for i in range(11):
    k = 100 - i * 10        # 0% coverage => white ; RGB value = 100-coverage
    x = 1.200 + i * 1.600
    kws += [f'LINE(21.050 {x:.3f} 1.500 *HRZ 0.450 +', f'(*COLOR *RGB {k} {k} {k}))']
cols = ['*RGB 100 0 0', '*RGB 0 100 0', '*RGB 0 0 100',
        '*CMYK 100 0 0 0', '*CMYK 0 100 0 0', '*CMYK 0 0 100 0',
        '*CMYK 0 0 0 100', '*CIELAB 50.00 60 40',
        '*HIGHLIGHT 1 100', '*HIGHLIGHT 1 50']
for i, c in enumerate(cols):
    x = 1.200 + i * 1.600
    kws += [f'LINE(22.600 {x:.3f} 1.500 *HRZ 0.450 +', f'(*COLOR {c}))']
named = ['BLK', 'BLU', 'BRN', 'GRN', 'PNK', 'RED', 'TRQ', 'YLW']
for i, c in enumerate(named):
    x = 1.200 + i * 1.600
    kws += [f'LINE(23.450 {x:.3f} 1.500 *HRZ 0.450 +', f'(*COLOR {c}))']
kws += ['BOX(20.950 1.050 21.600 18.750 +', '*NARROW)']
R('WEDGE', *kws)
for i in range(11):
    x = 1.200 + i * 1.600
    F(f'WG{i+1:02d}', 9, 'A', kws=[pos('22.400', f'{x:.3f}'), H(6)])
for i in range(10):
    x = 1.200 + i * 1.600
    F(f'CP{i+1:02d}', 9, 'A', kws=[pos('23.300', f'{x:.3f}'), H(6)])
for i in range(8):
    x = 1.200 + i * 1.600
    F(f'NC{i+1:02d}', 9, 'A', kws=[pos('24.150', f'{x:.3f}'), H(6)])
F('WR1', 10, 'A', kws=[pos('21.400', '18.850'), H(6)])
F('WR2', 10, 'A', kws=[pos('22.100', '18.850'), H(6)])
F('WR3', 10, 'A', kws=[pos('22.950', '18.850'), H(6)])
F('WR4', 10, 'A', kws=[pos('23.800', '18.850'), H(6)])

# ---------------- Bar codes (base) ---------------------------------------
C()
C(' BC1D - 1D bar code: CODE128 h 1.2 cm, module 0.010 in, HRI')
R('BC1D')
F('B1LBL', 40, 'A', kws=[pos('25.550', '1.200'), H(7)])
F('B1DTA', 24, 'A', kws=[pos('25.800', '1.200'),
                         'BARCODE(CODE128 (1.20 *UOM) +',
                         '*HRZ *HRI X\'02\' (*WIDTH 0.010))'])
C()
C(' BC2D - 2D bar code: QR Code, ECC M, automatic version')
R('BC2D')
F('B2LBL', 40, 'A', kws=[pos('25.850', '10.200'), H(7)])
F('B2LB2', 40, 'A', kws=[pos('26.250', '10.200'), H(7)])
F('B2DTA', 120, 'A', kws=[pos('25.550', '16.200'),
                          'BARCODE(QRCODE 1 *HRZ X\'02\' +',
                          '(*WIDTH 0.025) +',
                          '(*QRCODE 0 1 *CONVERT(1) *TRIM))'])

# ---------------- Extra bar codes (optional page) ------------------------
C()
C(' BCX1..BCX6 - extra bar codes (parameter EXTRA = Y)')
R('BCX1')
F('X1LBL', 40, 'A', kws=[pos('5.800', '1.200'), H(7)])
F('X1DTA', 20, 'A', kws=[pos('6.100', '1.200'),
                         'BARCODE(CODE3OF9 (1.00 *UOM) +',
                         '*HRI *AST X\'01\' (*WIDTH 0.010) +',
                         '(*RATIO 2.50))'])
R('BCX2')
F('X2LBL', 40, 'A', kws=[pos('5.800', '11.000'), H(7)])
F('X2DTA', 12, 'S', '0', kws=[pos('6.100', '11.000'),
                              'BARCODE(EAN13 (1.50 *UOM) +',
                              '*HRI X\'00\' (*WIDTH 0.013))'])
R('BCX3')
F('X3LBL', 40, 'A', kws=[pos('9.400', '1.200'), H(7)])
F('X3DTA', 60, 'A', kws=[pos('9.800', '1.200'),
                         'BARCODE(DATAMATRIX +',
                         '(*WIDTH 0.020) +',
                         '(*DATAMATRIX *DFT *DFT *TRIM))'])
R('BCX4')
F('X4LBL', 40, 'A', kws=[pos('9.400', '7.000'), H(7)])
F('X4DTA', 60, 'A', kws=[pos('9.800', '7.000'),
                         'BARCODE(PDF417 X\'00\' +',
                         '(*WIDTH 0.010) +',
                         '(*PDF417 4 *MIN 2 *TRIM))'])
R('BCX5')
F('X5LBL', 40, 'A', kws=[pos('9.400', '14.600'), H(7)])
F('X5DTA', 120, 'A', kws=[pos('9.800', '14.600'),
                          'BARCODE(QRCODE 1 *HRZ X\'02\' +',
                          '(*WIDTH 0.020) +',
                          '(*QRCODE 0 3 *CONVERT(1) *TRIM))'])
R('BCX6')
F('X6LBL', 40, 'A', kws=[pos('14.600', '1.200'), H(7)])
F('X6DTA', 14, 'S', '0', kws=[pos('14.900', '1.200'),
                              'BARCODE(INTERL2OF5 (1.20 *UOM) +',
                              '*HRI X\'01\' (*WIDTH 0.013) +',
                              '(*RATIO 2.50))'])


# ---------------- IMG: image from IFS (AFPRSC) ----------------------------
C()
C(' IMG - IFS image (AFPRSC *JFIF / *TIFF) with variable size,')
C('       rotation, folder and mapping')
R('IMG', 'AFPRSC(&IMNAM &IMTYP &IMY &IMX (*SIZE &IMW &IMH) (*ROTATION &IMROT) (*PATH &IMPTH) (*MAPOPT &IMMAP))')
F('IMNAM', 64, 'A', use='P')
F('IMTYP', 10, 'A', use='P')
P53('IMY'); P53('IMX'); P53('IMW'); P53('IMH')
F('IMROT', 3, 'S', '0', 'P')
F('IMPTH', 128, 'A', use='P')
F('IMMAP', 3, 'A', use='P')

# ---------------- GBOX: generic box ---------------------------------------
C()
C(' GBOX - generic box (variable corners and width)')
R('GBOX', 'BOX(&GBY1 &GBX1 &GBY2 &GBX2 &GBW)')
P53('GBY1'); P53('GBX1'); P53('GBY2'); P53('GBX2'); P53('GBW')

# ---------------- Unicode UTF-16 rows (TrueType FONTNAME) -----------------
C()
C(' UROW/UROWU/UROWR - UTF-16 text (CCSID 1200) with TrueType fonts')
C('   UROW  = plain layout; UROWU = UNISCRIPT (ICU: shaping, bidi);')
C('   UROWR = UNISCRIPT + right alignment for RTL text (*ALTIPOS)')
R('UROW')
F('ULBL', 40, 'A', kws=['POSITION(&UY 1.200)', H(7)])
F('UTXT', 30, 'G', kws=['POSITION(&UY 5.000)',
                        'FONTNAME(&UFNT (*POINTSIZE &UPS))',
                        'CCSID(1200 *NOCONVERT)'])
F('UFNT', 32, 'A', use='P')
F('UPS', 4, 'S', '1', 'P')
P53('UY')
R('UROWU')
F('VLBL', 40, 'A', kws=['POSITION(&VY 1.200)', H(7)])
F('VTXT', 30, 'G', kws=['POSITION(&VY 5.000)',
                        'FONTNAME(&VFNT (*POINTSIZE &VPS))',
                        'CCSID(1200 *NOCONVERT)',
                        'UNISCRIPT(*NORMALIZE)'])
F('VFNT', 32, 'A', use='P')
F('VPS', 4, 'S', '1', 'P')
P53('VY')
R('UROWR')
F('WLBL', 40, 'A', kws=['POSITION(&WY 1.200)', H(7)])
F('WTXT', 30, 'G', kws=['POSITION(&WY 5.000)',
                        'FONTNAME(&WFNT (*POINTSIZE &WPS))',
                        'CCSID(1200 *NOCONVERT)',
                        'UNISCRIPT((*PARDIR *CALC) (*ALTIPOS 19.000))'])
F('WFNT', 32, 'A', use='P')
F('WPS', 4, 'S', '1', 'P')
P53('WY')

src = '\n'.join(out) + '\n'
open(sys.argv[1], 'w', encoding='utf-8', newline='\n').write(src)
print(len(out), 'lines')
