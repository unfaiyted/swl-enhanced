// The installed game's own files, for the tests that feed them to the client's code. For test/findperf.cpp
#pragma once
struct Rdb { std::string dir; std::vector<char> d; unsigned n = 0;
    static unsigned U(const char* p) { unsigned v; memcpy(&v, p, 4); return v; }
    bool open(const char* exe) { dir = exe; dir = dir.substr(0, dir.find_last_of("/\\") + 1) + "RDB/"; FILE* f = fopen((dir + "le.idx").c_str(), "rb"); if (!f) return false; fseek(f, 0, SEEK_END); d.resize(ftell(f)); rewind(f); bool ok = fread(d.data(), 1, d.size(), f) == d.size(); fclose(f); if (!ok || d.size() < 28) return false; n = U(&d[24]); return d.size() >= 28 + 36ull * n; }
    template <class F> int each(unsigned type, F got) { // every file of a kind that is there. got: false ends it
        int k = 0; char open = -1; FILE* f = 0; std::string b; for (unsigned i = 0; i < n; i++) { if (U(&d[28 + 8 * i]) != type) continue; const char* r = &d[28 + 8 * n + 28 * i]; if ((unsigned char)*r == 255) continue; if (!f || *r != open) { if (f) fclose(f); char name[20]; snprintf(name, sizeof name, "%02u.rdbdata", (unsigned char)*r); f = fopen((dir + name).c_str(), "rb"); open = *r; if (!f) continue; }
            b.resize(U(r + 8)); if (fseek(f, U(r + 4), SEEK_SET) || fread(&b[0], 1, b.size(), f) != b.size()) continue; k++; if (!got(b)) break; } if (f) fclose(f); return k; }
};
