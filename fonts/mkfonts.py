# Builds TrueType fonts IBM i can print: static Noto Emoji, Unifont + Unifont Upper in glyf
# outlines (IBM i renders static TrueType outlines only: no variable font, no CFF, no colour).
# usage: python3 mkfonts.py NotoEmoji-VariableFont_wght.ttf unifont.otf unifont_upper.otf <out dir>
# needs: pip install fonttools
import sys, os
from fontTools.ttLib import TTFont, newTable
from fontTools.varLib import instancer
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen

SRC_EMOJI, SRC_UNI, SRC_UPPER, OUT = sys.argv[1:5]

def set_names(f, family, full, ps):
    n = f['name']
    for rec in list(n.names):
        if rec.nameID in (1, 3, 4, 6, 16, 17, 21, 22, 25):
            n.removeNames(nameID=rec.nameID)
    n.setName(family, 1, 3, 1, 0x409); n.setName('Regular', 2, 3, 1, 0x409)
    n.setName(full, 3, 3, 1, 0x409); n.setName(full, 4, 3, 1, 0x409)
    n.setName(ps, 6, 3, 1, 0x409)
    n.setName(family, 1, 1, 0, 0); n.setName('Regular', 2, 1, 0, 0)
    n.setName(full, 4, 1, 0, 0); n.setName(ps, 6, 1, 0, 0)

# ---- Noto Emoji: variable -> static Regular (wght 400)
f = TTFont(SRC_EMOJI)
f = instancer.instantiateVariableFont(f, {'wght': 400}, updateFontNames=False)
set_names(f, 'Noto Emoji', 'Noto Emoji', 'NotoEmoji-Regular')
f['OS/2'].fsType = 0
f.save(os.path.join(OUT, 'NotoEmoji-Regular.ttf'))
print('emoji ok', f['maxp'].numGlyphs)

# ---- Unifont: CFF (cubic) -> glyf (quadratic)
def otf2ttf(src, dst, family, ps):
    f = TTFont(src)
    gs = f.getGlyphSet()
    glyf = newTable('glyf'); glyf.glyphOrder = f.getGlyphOrder(); glyf.glyphs = {}
    for name in f.getGlyphOrder():
        pen = TTGlyphPen(gs)
        gs[name].draw(Cu2QuPen(pen, 1.0, reverse_direction=True))
        glyf[name] = pen.glyph()
    f['glyf'] = glyf; f['loca'] = newTable('loca')
    del f['CFF ']
    if 'VORG' in f: del f['VORG']
    maxp = f['maxp']; maxp.tableVersion = 0x00010000
    for a in ('maxZones','maxTwilightPoints','maxStorage','maxFunctionDefs','maxInstructionDefs',
              'maxStackElements','maxSizeOfInstructions','maxComponentElements'):
        setattr(maxp, a, 0)
    maxp.maxZones = 1; maxp.maxComponentDepth = 0
    f['head'].glyphDataFormat = 0
    f['post'].formatType = 3.0
    f.sfntVersion = '\x00\x01\x00\x00'
    set_names(f, family, family, ps)
    f['OS/2'].fsType = 0
    f.save(dst)
    print(dst, os.path.getsize(dst), f['maxp'].numGlyphs)

otf2ttf(SRC_UNI, os.path.join(OUT, 'unifont.ttf'), 'Unifont', 'Unifont')
otf2ttf(SRC_UPPER, os.path.join(OUT, 'unifont_upper.ttf'), 'Unifont Upper', 'UnifontUpper')
