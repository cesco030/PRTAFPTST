# Generates the RPG procedure unicodePage() with UTF-16 hex literals u'....'
# (non-Latin text travels as hex, so the RPG source stays plain).
# The output was pasted into src/PRTAFPTSTE.rpgle (procedures unicodePage, putMissing, putUni).
# usage: python3 gen_uni.py out.rpgle   (needs: pip install arabic-reshaper python-bidi)
import sys

MAXCU = 30            # UTXT/VTXT/WTXT are 30G = 30 UTF-16 code units

import arabic_reshaper
from bidi.algorithm import get_display


def preshape(t):
    """Arabic/Hebrew shaped at generation time: Arabic presentation forms
    (U+FB50-FEFF, lam-alef ligatures) in visual left-to-right order, so any
    renderer prints it correctly without UNISCRIPT (PDF Transform Services)"""
    return get_display(arabic_reshaper.reshape(t))


# (kind, label, font, pointsize, text)   kind: P plain, U uniscript, R right/RTL
SECTIONS = [
    ('Latin, Greek, Cyrillic - WT Sans / WT Serif (WGL4 set)',
     'UTF-16 G fields need TrueType fonts (FONTNAME): FONT(fgid) is not allowed on G fields (CPD7554)',
     [('P', 'English', 'WT Sans', 12, 'The quick brown fox jumps over the lazy dog'),
      ('P', 'Italian', 'WT Sans', 12, 'Perché più così? Àà Èè Éé Ìì Òò Ùù €'),
      ('P', 'German / French', 'WT Sans', 12, 'Größe Äpfel Übung ß Œuvre Ça Noël'),
      ('P', 'Polish', 'WT Sans', 12, 'Zażółć gęślą jaźń ĄĆĘŁŃÓŚŹŻ'),
      ('P', 'Czech', 'WT Serif', 12, 'Příliš žluťoučký kůň úpěl ďábelské ódy'),
      ('P', 'Greek', 'WT Sans', 12, 'Καλημέρα κόσμε ΑΒΓΔΕ αβγδε ΩΣΦΨ'),
      ('P', 'Russian', 'WT Sans', 12, 'Съешь же ещё этих мягких французских булок'),
      ('P', 'Ukrainian / Serbian', 'WT Serif', 12, 'Ґґ Єє Іі Її Ўў Ђђ Љљ Њњ Џџ'),
      ('P', 'WGL4 symbols', 'WT Sans', 12, '€£¥₹₽ ©®™ °±×÷≠≤≥∞√∑ ←↑→↓ ☺♥♦♣♠♪')]),
    ('Arabic and Hebrew - WT Sans ME, without and with UNISCRIPT',
     'UNISCRIPT joins + orders RTL on HP/IPDS only (the IBM PDF transform ignores it); pre-shaped text works everywhere',
     [('P', 'Arabic, no UNISCRIPT', 'WT Sans ME', 14, 'مرحبا بالعالم 2026'),
      ('U', 'Arabic with UNISCRIPT', 'WT Sans ME', 14, 'مرحبا بالعالم 2026'),
      ('R', 'Arabic UNISCRIPT right-aligned', 'WT Sans ME', 14, 'رقم الطلب 12345'),
      ('U', 'Hebrew with UNISCRIPT', 'WT Sans ME', 14, 'שלום עולם 2026'),
      ('P', 'Arabic pre-shaped', 'WT Sans ME', 14, preshape('مرحبا بالعالم 2026')),
      ('P', 'Arabic pre-shaped', 'WT Sans ME', 14, preshape('رقم الطلب 12345')),
      ('P', 'Hebrew pre-ordered', 'WT Sans ME', 14, preshape('שלום עולם 2026'))]),
    ('Chinese, Japanese, Korean - WT Sans SC / TW / J / K',
     'CJK fonts are 30-40 MB: check print time and output size',
     [('P', 'Simplified Chinese', 'WT Sans SC', 14, '简体中文：你好，世界！打印测试'),
      ('P', 'Traditional Chinese', 'WT Sans TW', 14, '繁體中文：你好，世界！列印測試'),
      ('P', 'Japanese', 'WT Sans J', 14, '日本語：こんにちは世界 カタカナ'),
      ('P', 'Korean', 'WT Sans K', 14, '한국어: 안녕하세요 세계 인쇄')]),
    ('Complex scripts - UNISCRIPT (ICU, option 39)',
     'Devanagari and Thai need shaping; combining characters are composed',
     [('P', 'Hindi, no UNISCRIPT', 'WT Sans IN', 14, 'हिन्दी: नमस्ते दुनिया'),
      ('U', 'Hindi with UNISCRIPT', 'WT Sans IN', 14, 'हिन्दी: नमस्ते दुनिया'),
      ('U', 'Thai with UNISCRIPT', 'WT Sans SEA', 14, 'ภาษาไทย: สวัสดีชาวโลก'),
      ('U', 'Combining U+0301 U+0308', 'WT Sans', 14,
       'é ä ñ ç ô (composed)')]),
    ('Emoji and flags - outside the BMP (UTF-16 surrogate pairs)',
     'IBM fonts have no emoji (boxes); Noto Emoji is a user font (fonts/README.txt). A flag = 2 regional letters',
     [('P', 'Emoji (WT Sans)', 'WT Sans', 14, '😀 😃 😍 👍 🎉 ❤ ⭐ ✅'),
      ('P', 'Emoji (Noto Emoji)', 'Noto Emoji', 14, '😀 😃 😍 👍 🎉 ❤ ⭐ ✅', 'noto'),
      ('P', 'More emoji (Noto Emoji)', 'Noto Emoji', 14, '🚗 ✈ 🏠 📦 📞 💶 ⚠ 🔧 ☕ 🍕', 'noto'),
      ('P', 'Flags, plain (Noto Emoji)', 'Noto Emoji', 14, '🇮🇹 🇨🇿 🇩🇪 🇺🇸 🇨🇳', 'noto'),
      ('U', 'Flags, UNISCRIPT (Noto)', 'Noto Emoji', 14, '🇮🇹 🇨🇿 🇩🇪 🇺🇸 🇨🇳', 'noto'),
      ('P', 'BMP symbols (WT Sans SC)', 'WT Sans SC', 14, '★☆☎✈☀☂♻✓✗①②③'),
      ('P', 'BMP symbols (Noto Emoji)', 'Noto Emoji', 14, '★☆☎✈☀☂♻✓✗①②③', 'noto')]),
    ('One font for all scripts - Unifont + Unifont Upper (linked)',
     'GNU Unifont: user font (fonts/README.txt), monospaced bitmap style; Unifont Upper adds emoji and rare scripts',
     [('P', 'Latin / Greek / Cyrillic', 'Unifont', 12, 'Größe àèé € Καλημέρα Съешь', 'uni'),
      ('U', 'Arabic / Hebrew', 'Unifont', 12, 'مرحبا بالعالم שלום', 'uni'),
      ('P', 'Chinese / Japanese / Korean', 'Unifont', 12, '你好世界 こんにちは 안녕하세요', 'uni'),
      ('U', 'Hindi / Thai', 'Unifont', 12, 'नमस्ते दुनिया สวัสดี', 'uni'),
      ('P', 'Emoji via linked Upper', 'Unifont', 12, '😀 😃 😍 👍 🎉 🚗 ✈ 🏠', 'uni'),
      ('P', 'Box drawing / maths', 'Unifont', 12, '┌─┬─┐ │ ╞═╡ └─┴─┘ ∑∫√∞≈≠', 'uni')]),
]


def units(s):
    return len(s.encode('utf-16-be')) // 2


def split(s):
    """split into chunks of <= MAXCU code units, preferring spaces, never
    inside a surrogate pair"""
    out = []
    while units(s) > MAXCU:
        cut = 0
        acc = 0
        last_space = -1
        for i, ch in enumerate(s):
            u = units(ch)
            if acc + u > MAXCU:
                break
            acc += u
            cut = i + 1
            if ch == ' ':
                last_space = i
        if last_space > 0 and last_space > cut // 2:
            cut = last_space
        out.append(s[:cut].rstrip())
        s = s[cut:].lstrip()
    out.append(s)
    return out


def ulit(s, indent):
    """RPG UCS-2 hex literal(s) concatenated, lines <= 80 cols"""
    h = s.encode('utf-16-be').hex().upper()
    parts = [h[i:i + 48] for i in range(0, len(h), 48)]
    lines = []
    for i, p in enumerate(parts):
        lead = ' ' * indent + ('' if i == 0 else '+ ')
        lines.append(f"{lead}u'{p}'")
    return lines


def rpgstr(t):
    return t.replace("'", "''")


code = []
code.append("      *=================================================================")
code.append("      * Unicode page: UTF-16 (CCSID 1200) with TrueType fonts (FONTNAME)")
code.append("      * Texts generated by gen_uni.py as hex literals u'...'")
code.append("      *=================================================================")
code.append("       dcl-proc unicodePage;")
code.append("")
first = True
for title, descr, rows in SECTIONS:
    assert len(title) <= 70, title
    code.append(f"         section('{rpgstr(title)}' :")
    pieces = []
    d = descr
    while len(d) > 55:
        c = d.rfind(' ', 0, 55)
        pieces.append(d[:c + 1])
        d = d[c + 1:]
    pieces.append(d)
    for i, p in enumerate(pieces):
        end = ');' if i == len(pieces) - 1 else ' +'
        code.append(f"                 '{rpgstr(p)}'{end}")
    for row in rows:
        kind, label, font, ps, text = row[:5]
        need = row[5] if len(row) > 5 else ''
        ind = '         '
        if need:
            flag = {'noto': 'haveNoto', 'uni': 'haveUnifont'}[need]
            code.append(f"         if not {flag};")
            code.append(f"           putMissing('{rpgstr(label)}' : '{font}');")
            code.append("         else;")
            ind = '           '
        chunks = split(text)
        for n, ch in enumerate(chunks):
            lab = label if n == 0 else ''
            if n == 0 and kind == 'U':
                lab += ' *'
            assert units(ch) <= MAXCU
            code.append(f"{ind}putUni('{kind}' : '{rpgstr(lab)}' : '{font}' : {ps}.0 :")
            code += ulit(ch, len(ind) + 5)
            code[-1] += ');'
        if need:
            code.append("         endif;")
    first = False
code.append("       end-proc;")
code.append("")
code.append("      *=================================================================")
code.append("      * User font not installed: one note row in WT Sans")
code.append("      *=================================================================")
code.append("       dcl-proc putMissing;")
code.append("         dcl-pi *n;")
code.append("           lbl varchar(40) const;")
code.append("           fnt varchar(32) const;")
code.append("         end-pi;")
code.append("         putUni('P' : lbl : 'WT Sans' : 9.0 :")
code.append("                %ucs2('(' + fnt + ' not installed)'));")
code.append("       end-proc;")
code.append("")
code.append("      *=================================================================")
code.append("      * UTF-16 row: P plain, U with UNISCRIPT, R UNISCRIPT right-aligned")
code.append("      *=================================================================")
code.append("       dcl-proc putUni;")
code.append("         dcl-pi *n;")
code.append("           kind  char(1) const;")
code.append("           lbl   varchar(40) const;")
code.append("           fnt   varchar(32) const;")
code.append("           ps    packed(4:1) const;")
code.append("           txt   varucs2(30) ccsid(1200) const;")
code.append("         end-pi;")
code.append("         dcl-s h packed(7:3);")
code.append("")
code.append("         // row height: size x 1.6 (ideographs, marks above/below)")
code.append("         h = ps * 0.03528 * 1.60 + 0.120;")
code.append("         need(h);")
code.append("         select;")
code.append("           when kind = 'U';")
code.append("             VLBL = lbl;")
code.append("             VTXT = txt;")
code.append("             VFNT = fnt;")
code.append("             VPS  = ps;")
code.append("             VY   = y + h - 0.200;")
code.append("             write UROWU;")
code.append("           when kind = 'R';")
code.append("             WLBL = lbl;")
code.append("             WTXT = txt;")
code.append("             WFNT = fnt;")
code.append("             WPS  = ps;")
code.append("             WY   = y + h - 0.200;")
code.append("             write UROWR;")
code.append("           other;")
code.append("             ULBL = lbl;")
code.append("             UTXT = txt;")
code.append("             UFNT = fnt;")
code.append("             UPS  = ps;")
code.append("             UY   = y + h - 0.200;")
code.append("             write UROW;")
code.append("         endsl;")
code.append("         y += h;")
code.append("       end-proc;")

for l in code:
    assert len(l) <= 80, (len(l), l)
open(sys.argv[1], 'w', encoding='utf-8').write('\n'.join(code) + '\n')
print(len(code), 'lines')
