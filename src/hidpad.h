// Reads a DualSense straight from Windows HID (Proton passes Sony pads through).
#pragma once
#include <windows.h>
#include <setupapi.h>
#include <hidsdi.h>
#include "dualsense.h"
class HidPad {
    HANDLE h = INVALID_HANDLE_VALUE; OVERLAPPED ov = {}; BYTE buf[128]; DWORD len = 0; bool pending = false, bt = false, got = false; ds::State st = {};
    void take(DWORD n) { if (ds::parse(buf, n, bt, &st)) got = true; }
public:
    void close() { if (h != INVALID_HANDLE_VALUE) { CancelIo(h); if (pending) { DWORD n; GetOverlappedResult(h, &ov, &n, TRUE); } CloseHandle(h); } h = INVALID_HANDLE_VALUE; pending = got = false; st = {}; }
    bool open(void (*log)(const char*, ...)) {
        GUID g; HidD_GetHidGuid(&g);
        HDEVINFO set = SetupDiGetClassDevsA(&g, 0, 0, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE); if (set == INVALID_HANDLE_VALUE) return false;
        SP_DEVICE_INTERFACE_DATA d = {}; d.cbSize = sizeof d;
        for (DWORD i = 0; h == INVALID_HANDLE_VALUE && SetupDiEnumDeviceInterfaces(set, 0, &g, i, &d); i++) {
            union { SP_DEVICE_INTERFACE_DETAIL_DATA_A x; char raw[1024]; } u; u.x.cbSize = sizeof u.x;
            if (!SetupDiGetDeviceInterfaceDetailA(set, &d, &u.x, sizeof u, 0, 0)) continue;
            HANDLE f = CreateFileA(u.x.DevicePath, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, 0);
            if (f == INVALID_HANDLE_VALUE) f = CreateFileA(u.x.DevicePath, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, 0);
            if (f == INVALID_HANDLE_VALUE) continue;
            HIDD_ATTRIBUTES a = {}; a.Size = sizeof a; PHIDP_PREPARSED_DATA pp; HIDP_CAPS c = {};
            if (HidD_GetAttributes(f, &a) && a.VendorID == 0x054C && (a.ProductID == 0x0CE6 || a.ProductID == 0x0DF2) && HidD_GetPreparsedData(f, &pp)) {
                HidP_GetCaps(pp, &c); HidD_FreePreparsedData(pp);
                if (c.UsagePage == 1 && (c.Usage == 5 || c.Usage == 4) && c.InputReportByteLength && c.InputReportByteLength <= sizeof buf) {
                    h = f; len = c.InputReportByteLength; bt = len != 64;
                    if (bt) { BYTE cal[64] = {5}; HidD_GetFeature(h, cal, 41); } // asks a Bluetooth pad for full reports
                    log("DualSense opened directly (%s, %lu-byte reports)", bt ? "Bluetooth" : "USB", len);
                }
            }
            if (h != f) CloseHandle(f);
        }
        SetupDiDestroyDeviceInfoList(set);
        if (h == INVALID_HANDLE_VALUE) return false;
        if (!ov.hEvent) ov.hEvent = CreateEventA(0, TRUE, FALSE, 0);
        return true;
    }
    bool isOpen() const { return h != INVALID_HANDLE_VALUE; }
    // Drains queued reports and returns the newest state; false once the pad has gone away.
    bool poll(ds::State* out) {
        for (int i = 0; i < 64; i++) {
            DWORD n = 0;
            if (!pending) {
                ResetEvent(ov.hEvent); HANDLE e = ov.hEvent; ov = {}; ov.hEvent = e;
                if (ReadFile(h, buf, len, 0, &ov) || GetLastError() == ERROR_IO_PENDING) pending = true; else { close(); return false; }
            }
            if (GetOverlappedResult(h, &ov, &n, FALSE)) { pending = false; take(n); }
            else if (GetLastError() == ERROR_IO_INCOMPLETE) break;
            else { pending = false; close(); return false; }
        }
        *out = st; return true;
    }
    bool live() const { return got; }
};
