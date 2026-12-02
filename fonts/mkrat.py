"""Build an IBM i / AFP Resource Access Table (IBM_DataObjectFont.rat) for TrueType fonts.
Format reverse-engineered from the IBM-shipped /QIBM/ProdData/OS400/Fonts/TTFonts RAT
(created by InfoPrint AFP Resource Installer) and checked byte-for-byte against it.
usage: mkrat.py out.rat "Font Name=file.ttf[>Linked Name]" ...   (run in the font dir)"""
import sys, hashlib, os

HEADER = bytes.fromhex(  # 58-byte header of the IBM RAT; bytes 0-3 = total length
    '00001f81000102 07e1020e0e153202 070001'.replace(' ', '') +
    '0049006e0066006f005000720069006e00740020004100520049002000200020' +
    '01010214 00000000'.replace(' ', ''))
assert len(HEADER) == 58, len(HEADER)
TT_OID = bytes.fromhex('06072b120004010133').ljust(16, b'\0')

def b128(n):
    out = [n & 0x7f]; n >>= 7
    while n:
        out.append(0x80 | (n & 0x7f)); n >>= 7
    return bytes(reversed(out))

def trip(tid, data):
    return bytes([len(data) + 2, tid]) + data

def rg(name, fname, data, link=None):
    oid = bytes.fromhex('2b1200040105') + b128(int.from_bytes(hashlib.md5(data).digest(), 'big')) \
        + b128(len(data))
    body = (b'\x00\x10' + bytes([0x58 if link else 0x18, 0]) + TT_OID
            + trip(0x01, name.encode('utf-16-be'))
            + trip(0x04, fname.encode('utf-16-be'))
            + trip(0x08, bytes([0x06, len(oid) + 3]) + oid + b'\0\0\0')
            + trip(0x1a, b'')
            + trip(0x24, link.encode('utf-16-be') if link else b'')
            + trip(0x30, b'\x04\x09'))
    return (len(body) + 2).to_bytes(2, 'big') + body

def build(entries):
    groups = b''.join(rg(n, f, open(f, 'rb').read(), l)
                      for n, f, l in sorted(entries, key=lambda e: e[0].encode('utf-16-be')))
    total = len(HEADER) + len(groups)
    return total.to_bytes(4, 'big') + HEADER[4:] + groups

if __name__ == '__main__':
    out, specs = sys.argv[1], sys.argv[2:]
    ents = []
    for s in specs:
        n, rest = s.split('=', 1)
        f, l = (rest.split('>', 1) + [None])[:2]
        ents.append((n, f, l))
    r = build(ents)
    open(out, 'wb').write(r)
    print(out, len(r), 'bytes,', len(ents), 'fonts')
