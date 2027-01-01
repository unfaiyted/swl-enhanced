# Made-up cabs for test/release/directx.sh: cabs.py <out.cab> <file> [<name in it>] ...   Not compressed, as Microsoft's format allows, so every unpacker reads them
import struct, sys
out, a = sys.argv[1], sys.argv[2:]; files = [(open(f, 'rb').read(), n.encode()) for f, n in zip(a[::2], a[1::2])]
data = b''.join(d for d, _ in files); blocks = [data[i:i + 32768] for i in range(0, len(data), 32768)]
names, at = b'', 0
for d, n in files: names += struct.pack('<IIHHHH', len(d), at, 0, 0x3D21, 0, 0x20) + n + b'\0'; at += len(d)
first = 36 + 8 + len(names); body = b''.join(struct.pack('<IHH', 0, len(b), len(b)) + b for b in blocks)   # a checksum of 0: none
open(out, 'wb').write(struct.pack('<4sIIIIIBBHHHHH', b'MSCF', 0, first + len(body), 0, 44, 0, 3, 1, 1, len(files), 0, 1, 0) + struct.pack('<IHH', first, len(blocks), 0) + names + body)
