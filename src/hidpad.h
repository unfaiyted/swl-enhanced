// Reads a DualSense straight from Windows HID (Proton passes Sony pads through).
#pragma once
#include <windows.h>
#include <setupapi.h>
#include <hidsdi.h>
#include "dualsense.h"
class HidPad {
    HANDLE h = INVALID_HANDLE_VALUE; OVERLAPPED ov = {}; BYTE buf[128]; DWORD len = 0; bool pending = false, bt = false, got = false; ds::State st = {}; ds::Silence still;
    OVERLAPPED wo = {}; BYTE out[1024]; DWORD outLen = 0; bool writing = false, writable = false, newer = false; BYTE count = 0; // rumble, the only thing we ever send
    static void again(OVERLAPPED& o) { HANDLE e = o.hEvent; o = {}; o.hEvent = e; ResetEvent(e); }
    void take(DWORD n) { if (ds::parse(buf, n, bt, &st)) { got = true; still.heard(buf, bt, GetTickCount()); } }
public:
    void close() { if (h != INVALID_HANDLE_VALUE) { CancelIo(h); DWORD n; if (pending) GetOverlappedResult(h, &ov, &n, TRUE); if (writing) GetOverlappedResult(h, &wo, &n, TRUE); CloseHandle(h); } h = INVALID_HANDLE_VALUE; pending = got = writing = writable = false; st = {}; still = {}; }
    bool open(void (*log)(const char*, ...)) {
        GUID g; HidD_GetHidGuid(&g);
        HDEVINFO set = SetupDiGetClassDevsA(&g, 0, 0, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE); if (set == INVALID_HANDLE_VALUE) return false;
        SP_DEVICE_INTERFACE_DATA d = {}; d.cbSize = sizeof d;
        for (DWORD i = 0; h == INVALID_HANDLE_VALUE && SetupDiEnumDeviceInterfaces(set, 0, &g, i, &d); i++) {
            union { SP_DEVICE_INTERFACE_DETAIL_DATA_A x; char raw[1024]; } u; u.x.cbSize = sizeof u.x;
            if (!SetupDiGetDeviceInterfaceDetailA(set, &d, &u.x, sizeof u, 0, 0)) continue;
            HANDLE f = CreateFileA(u.x.DevicePath, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, 0); bool both = f != INVALID_HANDLE_VALUE;
            if (!both) f = CreateFileA(u.x.DevicePath, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, 0);
            if (f == INVALID_HANDLE_VALUE) continue;
            HIDD_ATTRIBUTES a = {}; a.Size = sizeof a; PHIDP_PREPARSED_DATA pp; HIDP_CAPS c = {};
            if (HidD_GetAttributes(f, &a) && a.VendorID == 0x054C && (a.ProductID == 0x0CE6 || a.ProductID == 0x0DF2) && HidD_GetPreparsedData(f, &pp)) {
                HidP_GetCaps(pp, &c); HidD_FreePreparsedData(pp);
                if (c.UsagePage == 1 && (c.Usage == 5 || c.Usage == 4) && c.InputReportByteLength && c.InputReportByteLength <= sizeof buf) {
                    h = f; len = c.InputReportByteLength; bt = len != 64; outLen = c.OutputReportByteLength; writable = both && outLen >= (bt ? 1u : (DWORD)ds::USB_OUT) && outLen <= sizeof out;
                    if (bt) { BYTE cal[64] = {5}; HidD_GetFeature(h, cal, 41); } // asks a Bluetooth pad for full reports
                    BYTE v[1024] = {ds::VERSION}; DWORD vl = c.FeatureReportByteLength; if (vl < ds::VERSION_LEN) vl = ds::VERSION_LEN; unsigned ver = writable && vl <= sizeof v && HidD_GetFeature(h, v, vl) ? ds::version(v) : 0; newer = ds::newer(ver, a.ProductID == 0x0DF2); // read once, as every driver does; unknown: the older way, which all know
                    log("DualSense opened directly (%s, %lu-byte reports%s), firmware %x.%02x, motors the %s way", bt ? "Bluetooth" : "USB", len, writable ? "" : ", no rumble", ver >> 8, ver & 255, newer ? "newer" : "older");
                }
            }
            if (h != f) CloseHandle(f);
        }
        SetupDiDestroyDeviceInfoList(set);
        if (h == INVALID_HANDLE_VALUE) return false;
        if (!ov.hEvent) ov.hEvent = CreateEventA(0, TRUE, FALSE, 0); if (!wo.hEvent) wo.hEvent = CreateEventA(0, TRUE, FALSE, 0);
        return true;
    }
    bool isOpen() const { return h != INVALID_HANDLE_VALUE; }
    // Drains queued reports and returns the newest state; false once the pad has gone away.
    bool poll(ds::State* out) {
        for (int i = 0; i < 64; i++) {
            DWORD n = 0;
            if (!pending) {
                again(ov);
                if (ReadFile(h, buf, len, 0, &ov) || GetLastError() == ERROR_IO_PENDING) pending = true; else { close(); return false; }
            }
            if (GetOverlappedResult(h, &ov, &n, FALSE)) { pending = false; take(n); }
            else if (GetLastError() == ERROR_IO_INCOMPLETE) break;
            else { pending = false; close(); return false; }
        }
        *out = quiet() ? ds::State{} : st; return true; // after all that was waiting has been read, so a pause of our own is not taken for one of the controller
    }
    bool live() const { return got; }
    bool quiet() const { return still.is(GetTickCount()); }
    bool canRumble() const { return isOpen() && writable; }
    // Never waits. 1: on its way, 0: the last one is not through yet, -1: refused.
    int rumble(BYTE low, BYTE high) {
        DWORD n = 0; if (!canRumble()) return -1; if (writing) { if (GetOverlappedResult(h, &wo, &n, FALSE)) writing = false; else if (GetLastError() == ERROR_IO_INCOMPLETE) return 0; else { writing = false; return -1; } }
        ZeroMemory(out, sizeof out); DWORD size = ds::rumble(out, bt, count++, low, high, newer); if (size < outLen) size = outLen; // Windows wants the length of the longest report
        again(wo); if (WriteFile(h, out, size, 0, &wo) || GetLastError() == ERROR_IO_PENDING) { writing = true; return 1; } return -1;
    }
    void finish(DWORD ms) { if (isOpen() && writing) WaitForSingleObject(wo.hEvent, ms); } // before closing, so that a stop is not cancelled
};
