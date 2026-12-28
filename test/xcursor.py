# What the X server shows as its pointer: "<ms since 1970> <width>x<height> <pixels one can see>", a line whenever it changes. Runs beside the stand-in game on the invisible display.
import ctypes as c, time
x, f = c.CDLL('libX11.so.6'), c.CDLL('libXfixes.so.3')
class Image(c.Structure): _fields_ = [('x', c.c_short), ('y', c.c_short), ('w', c.c_ushort), ('h', c.c_ushort), ('xhot', c.c_ushort), ('yhot', c.c_ushort), ('serial', c.c_ulong), ('px', c.POINTER(c.c_ulong)), ('atom', c.c_ulong), ('name', c.c_char_p)]
x.XOpenDisplay.restype = c.c_void_p; f.XFixesGetCursorImage.restype = c.POINTER(Image); f.XFixesGetCursorImage.argtypes = [c.c_void_p]; x.XFree.argtypes = [c.c_void_p]
d = x.XOpenDisplay(None); a, b = c.c_int(), c.c_int(); f.XFixesQueryExtension.argtypes = [c.c_void_p, c.c_void_p, c.c_void_p]; f.XFixesQueryExtension(d, c.byref(a), c.byref(b)); was = None
while True:
    p = f.XFixesGetCursorImage(d)
    if p:
        i = p.contents; now = (i.w, i.h, sum(1 for k in range(i.w * i.h) if i.px[k] >> 24 & 255)); x.XFree(p)
        if now != was: was = now; print(int(time.time() * 1000), f'{now[0]}x{now[1]}', now[2], flush=True)
    time.sleep(.01)
