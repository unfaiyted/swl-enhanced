// Step 2 of the UI on Windows: the same as addicons.py, addfonts.py, addmapicons.py and addmaps.py, so that nobody has to install Python.
// Adds the fonts, icons, map signs and maps of the player's own game to the .swf files of bare.sh. The result is for this computer only.
// release/install.ps1 compiles this with Add-Type: only what C# 5 and .NET 4.5 know. Whoever changes one of the .py files changes this too; test/release/windows.ps1 compares the two.
using System; using System.Collections.Generic; using System.IO; using System.IO.Compression; using System.Security.Cryptography; using System.Text; using System.Text.RegularExpressions;

public static class SwlPadGame {
    public static List<string> Said = new List<string>();
    static readonly Encoding Latin = Encoding.GetEncoding(28591);

    // ---------- the parts of a .swf ----------
    class Tag { public int Kind; public byte[] D; }
    class Swf {
        public byte Version; public byte[] B;
        public Swf(string path) {
            byte[] d = File.ReadAllBytes(path); Version = d[3];
            if (d[0] != 'C') { B = Cut(d, 8, d.Length); return; }
            using (MemoryStream from = new MemoryStream(d, 10, d.Length - 10)) using (DeflateStream z = new DeflateStream(from, CompressionMode.Decompress)) using (MemoryStream to = new MemoryStream()) { z.CopyTo(to); B = to.ToArray(); }
        }
        public int Start { get { return (5 + 4 * (B[0] >> 3) + 7) / 8 + 4; } }
        public void Insert(string path, byte[] add) { // right after the header
            byte[] body = Join(Cut(B, 0, Start), add, Cut(B, Start, B.Length));
            File.WriteAllBytes(path, Join(new byte[] { (byte)'F', (byte)'W', (byte)'S', Version }, U32((uint)body.Length + 8), body));
        }
    }
    static int U16(byte[] b, int o) { return b[o] | b[o + 1] << 8; }
    static uint R32(byte[] b, int o) { return (uint)(b[o] | b[o + 1] << 8 | b[o + 2] << 16) | (uint)b[o + 3] << 24; }
    static byte[] W(params int[] v) { byte[] r = new byte[v.Length * 2]; for (int i = 0; i < v.Length; i++) { r[2 * i] = (byte)v[i]; r[2 * i + 1] = (byte)(v[i] >> 8); } return r; }
    static byte[] U32(uint v) { return new byte[] { (byte)v, (byte)(v >> 8), (byte)(v >> 16), (byte)(v >> 24) }; }
    static byte[] Cut(byte[] b, long from, long to) { // never beyond the end, as in Python
        from = Math.Min(from, b.Length); to = Math.Max(from, Math.Min(to, b.Length)); byte[] r = new byte[to - from]; Array.Copy(b, from, r, 0, r.Length); return r; }
    static byte[] Join(params byte[][] all) { return Join((IList<byte[]>)all); }
    static byte[] Join(IList<byte[]> all) { int n = 0; foreach (byte[] a in all) n += a.Length; byte[] r = new byte[n]; n = 0; foreach (byte[] a in all) { Buffer.BlockCopy(a, 0, r, n, a.Length); n += a.Length; } return r; }
    static byte[] Make(int kind, params byte[][] parts) { byte[] d = Join(parts); return Join(W(kind << 6 | 63), U32((uint)d.Length), d); }
    static byte[] Named(string s) { return Latin.GetBytes(s + "\0"); }
    static byte[] Zlib(byte[] d) {
        uint a = 1, b = 0; foreach (byte x in d) { a = (a + x) % 65521; b = (b + a) % 65521; }
        using (MemoryStream to = new MemoryStream()) {
            to.WriteByte(0x78); to.WriteByte(0xDA); using (DeflateStream z = new DeflateStream(to, CompressionLevel.Optimal, true)) z.Write(d, 0, d.Length);
            to.Write(new byte[] { (byte)(b >> 8), (byte)b, (byte)(a >> 8), (byte)a }, 0, 4); return to.ToArray(); }
    }
    static List<Tag> Tags(byte[] b, int o) {
        List<Tag> r = new List<Tag>();
        while (o < b.Length) {
            int h = U16(b, o); o += 2; Tag t = new Tag(); t.Kind = h >> 6; long l = h & 63;
            if (l == 63) { l = R32(b, o); o += 4; }
            t.D = Cut(b, o, o + l); r.Add(t); if (t.Kind == 0) break; o = (int)Math.Min(o + l, b.Length); }
        return r;
    }
    class Pair { public int Id; public string Name; }
    static List<Pair> Exports(byte[] d) {
        List<Pair> r = new List<Pair>(); int o = 2;
        for (int k = U16(d, 0); k > 0; k--) { Pair p = new Pair(); p.Id = U16(d, o); int e = End(d, o + 2); p.Name = Latin.GetString(d, o + 2, e - o - 2); r.Add(p); o = e + 1; }
        return r; }
    static int End(byte[] d, int o) { int e = Array.IndexOf(d, (byte)0, o); if (e < 0) throw new InvalidDataException("a name without an end"); return e; }
    class Bits { // reads
        byte[] b; int p; public Bits(byte[] from, int o) { b = from; p = o * 8; }
        public int U(int n) { int v = 0; for (; n > 0; n--, p++) v = v << 1 | b[p >> 3] >> (7 - (p & 7)) & 1; return v; }
        public int S(int n) { int v = U(n); return n > 0 && v >> (n - 1) != 0 ? v - (1 << n) : v; }
        public void Skip(int n) { p += n; if (n > 0 && p - 1 >> 3 >= b.Length) throw new InvalidDataException("cut off"); }
        public int End() { p = (p + 7) / 8 * 8; return p / 8; } }
    class Write { // writes
        List<byte> b = new List<byte>(); int n;
        public Write U(int v, int bits) { for (int i = bits - 1; i >= 0; i--, n++) { if (n % 8 == 0) b.Add(0); if ((v >> i & 1) != 0) b[n / 8] |= (byte)(128 >> n % 8); } return this; }
        public byte[] Out() { return b.ToArray(); } }

    // ---------- fonts (addfonts.py) ----------
    static void Fonts(string from, string swf) {
        List<Tag> src; { Swf f = new Swf(from); src = Tags(f.B, f.Start); }
        List<int> order = new List<int>(); Dictionary<int, string> names = new Dictionary<int, string>();
        foreach (Tag t in src) if (t.Kind == 56) foreach (Pair p in Exports(t.D)) { if (!names.ContainsKey(p.Id)) order.Add(p.Id); names[p.Id] = p.Name; }
        order.RemoveAll(delegate(int i) { return names[i] != "_StandardFont" && names[i] != "_Headline"; }); if (order.Count != 2) throw new InvalidDataException("the game's fonts are not where they are expected");
        List<byte[]> add = new List<byte[]>();
        foreach (Tag t in src) if (t.Kind == 75 || t.Kind == 73) { int k = order.IndexOf(U16(t.D, 0)); if (k >= 0) add.Add(Make(t.Kind, W(60001 + k), Cut(t.D, 2, t.D.Length))); }
        for (int k = 0; k < 2; k++) add.Add(Make(56, W(1, 60001 + k), Named(names[order[k]])));
        new Swf(swf).Insert(swf, Join(add));
    }

    // ---------- icons (addicons.py; what is wanted and why is explained there) ----------
    static readonly string[,] Want = { { "WalletController", @"T\d+" }, { "MainMenuWindow", @"T\d+|MailIcon" }, { "AgentSystem", @"T\d+" }, { "MissionJournalWindow", @"_Icon_(Mission|Modifier)_\w+|_Icon_(XP|Cash|Member)" },
        { "DialogueController", @"_Icon_Modifier_\w+" }, { "ChallengeJournal", @"_Icon_Mission_\w+" }, { "TargetInfo", @"MT_\w+" }, { "Achievement", @"NewNotification|checkmark|RewardIcon|FilthFilter" },
        { "CharacterSheet2D", @"Item(Background|Stroke)_(Plain|Chakra\d|Aegis2)|Sheet_\w+" }, { "DressingRoom", @"Slot_\d+" }, { "SkillHiveSimple", @"(Blades|Hammers|Fists|Blood|Chaos|Elementals|Shotguns|Pistols|AssaultRifles|CastTime|ReCastTime)Icon" }, { "InspectionController", @"Logo(Templar|Illuminati|Dragon)|Cloth_\w+" }, { "GroupSearch", @"(?!)" } };
    static List<object[]> Inside() { // file, our name, name to start from, then names or places by order
        List<object[]> r = new List<object[]>(); for (int i = 1; i < 8; i++) r.Add(new object[] { "CharacterSheet2D", "Sheet_Hint" + i, "Equipment", "icon_chakra_" + i, "m_Watermark" });
        r.Add(new object[] { "CharacterSheet2D", "Sheet_HintW", "Equipment", "icon_firstweapon", "m_Watermark" }); r.Add(new object[] { "CharacterSheet2D", "Sheet_Ground", "Equipment", 1 });
        r.Add(new object[] { "CharacterSheet2D", "Sheet_Level", "CharacterSheet2DContent", "m_NameBox", 1 });
        foreach (string n in new string[] { "Headgear1", "Headgear2", "Hats", "Neck", "Chest", "Back", "Leg", "Hands", "Feet", "Multislot" }) r.Add(new object[] { "InspectionController", "Cloth_" + n, "InspectionWindow", "m_ClothingIcon" + n }); return r; }
    static List<string[]> Parts() {
        List<string[]> r = new List<string[]>(); string[] t = { "Charisma", "Dexterity", "Intelligence", "Power", "Resilience", "Supernatural" };
        for (int i = 0; i < 6; i++) r.Add(new string[] { "AgentSystem", "Icon_Trait_" + (118 + i), "RosterIcon", "m_TraitCategories", "m_" + t[i] });
        for (int i = 1; i < 4; i++) r.Add(new string[] { "AgentSystem", "Icon_Stat_" + i, "RosterIcon", "m_Stat" + i, "" });
        r.Add(new string[] { "AgentSystem", "Icon_Clock", "MissionSlot", "m_DurationIcon" });
        string[] ours = { "Tank", "Damage", "Healer" }, theirs = { "Tank", "DPS", "Healer" }; for (int i = 0; i < 3; i++) { r.Add(new string[] { "GroupSearch", "Icon_Role_" + ours[i], theirs[i] + "IconEnabled" }); r.Add(new string[] { "GroupSearch", "Icon_Role_" + ours[i] + "_Off", theirs[i] + "IconDisabled" }); } return r; }
    static int ShapeVersion(int kind) { return kind == 2 ? 1 : kind == 22 ? 2 : kind == 32 ? 3 : kind == 83 ? 4 : 0; }
    static bool IsPicture(int kind) { return kind == 6 || kind == 20 || kind == 21 || kind == 35 || kind == 36 || kind == 90; }
    static int Matrix(byte[] b, int o) { Bits r = new Bits(b, o); for (int i = 0; i < 2; i++) if (r.U(1) != 0) r.Skip(2 * r.U(5)); r.Skip(2 * r.U(5)); return r.End(); }
    static int Rect(byte[] b, int o) { Bits r = new Bits(b, o); r.Skip(4 * r.U(5)); return r.End(); }
    static bool Unseen(byte[] b, int o) {
        Bits r = new Bits(b, o); int add = r.U(1), mul = r.U(1), n = r.U(4), m = 256, a = 0;
        if (mul != 0) for (int i = 0; i < 4; i++) m = r.S(n); if (add != 0) for (int i = 0; i < 4; i++) a = r.S(n); return m + a <= 0; }
    static int Colour(byte[] b, int o) { Bits r = new Bits(b, o); int k = r.U(1) + r.U(1); r.Skip(4 * k * r.U(4)); return r.End(); }
    static int One(byte[] b, int o, int v, List<int> found) {
        int t = b[o]; o++; int size = v > 2 ? 4 : 3;
        if (t == 0) return o + size;
        if (t == 0x10 || t == 0x12 || t == 0x13) { o = Matrix(b, o); return o + 1 + (b[o] & 15) * (size + 1) + (t == 0x13 ? 2 : 0); }
        if (t >= 0x40 && t <= 0x43) { found.Add(o); return Matrix(b, o + 2); }
        throw new InvalidDataException("fill " + t); }
    static int Fills(byte[] b, int o, int v, List<int> found) { int n = b[o]; o++; if (n == 255 && v > 1) { n = U16(b, o); o += 2; } for (; n > 0; n--) o = One(b, o, v, found); return o; }
    static int Lines(byte[] b, int o, int v, List<int> found) {
        int n = b[o]; o++; if (n == 255) { n = U16(b, o); o += 2; }
        for (; n > 0; n--) {
            o += 2; if (v < 4) { o += v > 2 ? 4 : 3; continue; }
            int f = b[o]; o += 2; if ((f >> 4 & 3) == 2) o += 2;
            if ((f & 8) != 0) o = One(b, o, v, found); else o += 4; }
        return o; }
    static List<int> Pictures(byte[] b, int v) {
        int o = Rect(b, 2); List<int> found = new List<int>(); if (v == 4) o = Rect(b, o) + 1;
        o = Lines(b, Fills(b, o, v, found), v, found); Bits r = new Bits(b, o); int f = r.U(4), l = r.U(4);
        for (;;) {
            if (r.U(1) != 0) {
                if (r.U(1) != 0) { int n = r.U(4) + 2; if (r.U(1) != 0) r.Skip(2 * n); else { r.U(1); r.Skip(n); } }
                else { int n = r.U(4) + 2; r.Skip(4 * n); }
                continue; }
            int k = r.U(5); if (k == 0) return found;
            if ((k & 1) != 0) r.Skip(2 * r.U(5)); if ((k & 2) != 0) r.Skip(f); if ((k & 4) != 0) r.Skip(f); if ((k & 8) != 0) r.Skip(l);
            if ((k & 16) != 0) { r = new Bits(b, Lines(b, Fills(b, r.End(), v, found), v, found)); f = r.U(4); l = r.U(4); } } }
    class Copy {
        public Dictionary<int, Tag> Defs = new Dictionary<int, Tag>(); public Dictionary<string, int> Names = new Dictionary<string, int>(); public Dictionary<int, int> New = new Dictionary<int, int>(); public List<byte[]> Out = new List<byte[]>(); public int Next;
        public Copy(Swf f, int first) {
            Next = first;
            foreach (Tag t in Tags(f.B, f.Start)) {
                int c = t.Kind; if (ShapeVersion(c) > 0 || IsPicture(c) || c == 39 || c == 46 || c == 84 || c == 11 || c == 33 || c == 37 || c == 7 || c == 34) Defs[U16(t.D, 0)] = t;
                else if (c == 56) foreach (Pair p in Exports(t.D)) Names[p.Name] = p.Id; } }
        static string NameAt(byte[] x, int o) { return Latin.GetString(x, o, End(x, o) - o); }
        public int Inside(int i, object where) {
            int n = 0;
            foreach (Tag t in Tags(Defs[i].D, 4)) {
                int c = t.Kind; byte[] x = t.D; if (c == 1) break; if ((c != 26 && c != 70) || (x[0] & 2) == 0) continue;
                int f = x[0], o = c == 26 ? 5 : 6; if ((f & 4) != 0) o = Matrix(x, o); if ((f & 8) != 0) o = Colour(x, o); if ((f & 16) != 0) o += 2;
                if (where is int ? n == (int)where : (f & 32) != 0 && NameAt(x, o) == (string)where) return U16(x, c == 26 ? 3 : 4);
                n++; }
            throw new KeyNotFoundException("no part " + where); }
        public int Nested(string[] way) { // the way begins at its third word
            int i = Names[way[2]];
            for (int k = 3; k < way.Length; k++) {
                bool got = false;
                foreach (Tag t in Tags(Defs[i].D, 4)) {
                    int c = t.Kind; byte[] x = t.D; if ((c != 26 && c != 70) || (x[0] & 2) == 0 || (c == 70 && (x[1] & 8) != 0)) continue;
                    int a = c == 26 ? 3 : 4, o = (x[0] & 4) != 0 ? Matrix(x, a + 2) : a + 2; if ((x[0] & 8) != 0) o = Colour(x, o); if ((x[0] & 16) != 0) o += 2;
                    if (((x[0] & 32) != 0 ? NameAt(x, o) : "") == way[k] && Defs[U16(x, a)].Kind == 39) { i = U16(x, a); got = true; break; } }
                if (!got) throw new KeyNotFoundException("no part " + way[k]); }
            return i; }
        public int Lighter(int i) {
            Write w = new Write().U(3, 2).U(11, 4); foreach (int v in new int[] { 40, 40, 40, 700, 170, 185, 205, 0 }) w.U(v, 11);
            int n = Next++; Out.Add(Make(39, W(n, 1), Make(26, new byte[] { 10, 1, 0 }, W(i), w.Out()), Make(1), Make(0))); return n; }
        public int Take(int i) {
            int n; if (New.TryGetValue(i, out n)) return n;
            Tag t = Defs[i]; byte[] d = t.D; int c = t.Kind;
            if (ShapeVersion(c) > 0) { d = (byte[])d.Clone(); foreach (int o in Pictures(d, ShapeVersion(c))) if (U16(d, o) != 65535) Array.Copy(W(Take(U16(d, o))), 0, d, o, 2); }
            else if (c == 39) d = Join(new byte[] { 0, 0, 1, 0 }, Still(d));
            else if (!IsPicture(c)) throw new InvalidDataException("kind " + c);
            n = New[i] = Next++; Out.Add(Make(c, W(n), Cut(d, 2, d.Length))); return n; }
        byte[] Still(byte[] d) {
            List<byte[]> r = new List<byte[]>();
            foreach (Tag t in Tags(d, 4)) {
                int c = t.Kind; byte[] x = t.D; if (c == 1) break; if (c != 26 && c != 70) continue;
                int f = x[0], o = c == 26 ? 3 : 4; if ((f & 2) == 0 || (f & 1) != 0 || (c == 70 && (x[1] & 8) != 0)) continue;
                int m = (f & 4) != 0 ? Matrix(x, o + 2) : o + 2; if ((f & 8) != 0 && Unseen(x, m)) continue;
                x = (byte[])x.Clone(); Array.Copy(W(Take(U16(x, o))), 0, x, o, 2); x[0] &= 127; r.Add(Make(c, x)); }
            r.Add(Make(1)); r.Add(Make(0)); return Join(r); }
        public delegate int Get();
        public bool Try(string name, List<string> bad, Get get, out int got) { // all of it or nothing
            int kept = Out.Count, next = Next; Dictionary<int, int> was = new Dictionary<int, int>(New); got = 0;
            try { got = get(); return true; }
            catch (Exception e) { Next = next; New = was; Out.RemoveRange(kept, Out.Count - kept); bad.Add(name + ": " + e.Message); return false; } }
    }
    static void Icons(string folder, string swf) {
        int first = 61000; List<byte[]> add = new List<byte[]>(); List<string> order = new List<string>(), bad = new List<string>(); Dictionary<string, int> have = new Dictionary<string, int>(); List<object[]> inside = Inside(); List<string[]> parts = Parts();
        for (int w = 0; w < Want.GetLength(0); w++) {
            string file = Want[w, 0]; Copy src; try { src = new Copy(new Swf(Path.Combine(folder, file + ".swf")), first); } catch (Exception e) { bad.Add(file + ".swf: " + e.Message); continue; }
            foreach (object[] p in inside) if ((string)p[0] == file) try { int i = src.Names[(string)p[2]]; for (int k = 3; k < p.Length; k++) i = src.Inside(i, p[k]); src.Names[(string)p[1]] = i; } catch (Exception e) { bad.Add(p[1] + ": " + e.Message); }
            List<string> all = new List<string>(src.Names.Keys); all.Sort(StringComparer.Ordinal); Regex wanted = new Regex("^(?:" + Want[w, 1] + @")\z"); int got;
            foreach (string n in all) { if (have.ContainsKey(n) || !wanted.IsMatch(n)) continue; int from = src.Names[n]; if (src.Try(n, bad, delegate { return src.Take(from); }, out got)) { order.Add(n); have[n] = got; } }
            foreach (string[] p in parts) { if (p[0] != file) continue; string[] way = p; if (src.Try(p[1], bad, delegate { int i = src.Take(src.Nested(way)); return way[1].Contains("_Stat_") ? src.Lighter(i) : i; }, out got)) { if (!have.ContainsKey(p[1])) order.Add(p[1]); have[p[1]] = got; } }
            add.AddRange(src.Out); first = src.Next; }
        foreach (string n in order) add.Add(Make(56, W(1, have[n]), Named("Swl_" + n.TrimStart('_'))));
        if (first > 64000) throw new InvalidDataException("too many parts");
        new Swf(swf).Insert(swf, Join(add)); Said.Add("icons of the game: " + order.Count); foreach (string b in bad) Said.Add("  left out " + b);
    }

    // ---------- signs on the map (addmapicons.py) ----------
    const string Signs = "arrowself player playerdirection player_dragons player_illuminati player_templars shop missiongiver missiongiver_new missionitem missionitem_new questlocation questdirection resurrectionpoint resurrectionpoint_red tracking marker marker_green tower facility boss boss_grey enemy_spawns npc_help radar_blip energy_cybernetic tombstone tombstonedirection entrance_zone entrance_dungeon entrance_agartha npc control_dragons control_illuminati control_templars spawn_dragons spawn_illuminati spawn_templars hotspot vendor vendor_pvp bank tradepost hairsalon facial";
    static byte[] Tga(string p, out int w, out int h) {
        byte[] d = File.ReadAllBytes(p); int kind = d[2], o = 18 + d[0], z = d[16] / 8; w = U16(d, 12); h = U16(d, 14); if ((kind != 2 && kind != 10) || (z != 3 && z != 4)) throw new InvalidDataException(p + " is an unknown kind of picture");
        byte[] px = new byte[w * h * z];
        if (kind == 2) Array.Copy(d, o, px, 0, px.Length);
        else for (int at = 0; at < px.Length;) {
            int c = d[o++], n = (c & 127) + 1; if ((c & 128) != 0) { for (; n > 0; n--, at += z) Array.Copy(d, o, px, at, z); o += z; }
            else { Array.Copy(d, o, px, at, n * z); at += n * z; o += n * z; } }
        byte[] r = new byte[w * h * 4]; int t = 0;
        for (int y = 0; y < h; y++) for (int x = 0, i = ((d[17] & 32) != 0 ? y : h - 1 - y) * w * z; x < w; x++, i += z) { int a = z == 4 ? px[i + 3] : 255; r[t++] = (byte)a; r[t++] = (byte)(px[i + 2] * a / 255); r[t++] = (byte)(px[i + 1] * a / 255); r[t++] = (byte)(px[i] * a / 255); }
        return r; }
    static Write Place(int x, int y) { return new Write().U(1, 1).U(22, 5).U(20 << 16, 22).U(20 << 16, 22).U(0, 1).U(15, 5).U(x, 15).U(y, 15); } // 20 units a pixel, moved to x, y
    static void Edges(Write s, int x, int y) { int[] d = { x, y, -x, -y }; for (int i = 0; i < 4; i++) s.U(3, 2).U(14, 4).U(0, 1).U(i % 2, 1).U(d[i], 16); }
    static void MapSigns(string folder, string swf) {
        List<byte[]> add = new List<byte[]>(), names = new List<byte[]>(); int i = 64001, found = 0;
        foreach (string n in Signs.Split(' ')) {
            string p = Path.Combine(folder, "minimap_" + n + ".tga"); if (!File.Exists(p)) { Said.Add("map signs: no " + n); continue; }
            int w, h; byte[] px = Tga(p, out w, out h); int X = w * 10, Y = h * 10;
            Write b = new Write().U(16, 5).U(-X, 16).U(X, 16).U(-Y, 16).U(Y, 16), s = new Write().U(5, 6).U(16, 5).U(-X, 16).U(-Y, 16).U(1, 1); Edges(s, 2 * X, 2 * Y); s.U(0, 6);
            add.Add(Make(36, W(i), new byte[] { 5 }, W(w, h), Zlib(px))); add.Add(Make(32, W(i + 1), b.Out(), new byte[] { 1, 0x41 }, W(i), Place(-X, -Y).Out(), new byte[] { 0, 0x10 }, s.Out()));
            add.Add(Make(39, W(i + 2, 1), Make(26, new byte[] { 6 }, W(1, i + 1), new byte[1]), Make(1), Make(0))); names.Add(W(i + 2)); names.Add(Named("map_" + n)); found++; i += 3; }
        add.Add(Make(56, W(found), Join(names))); new Swf(swf).Insert(swf, Join(add)); Said.Add("map signs: " + found);
    }

    // ---------- maps (addmaps.py) ----------
    const uint INDEX = 1010012, DATA = 1010013;
    class Spot { public byte F; public uint O, L; }
    class Tile { public int X, Y; public byte[] Jpg; }
    class Level { public int C, R; public uint[] T; }
    static byte[] Box(int w, int h) { return new Write().U(17, 5).U(0, 17).U(w, 17).U(0, 17).U(h, 17).Out(); }
    static byte[] Picture(List<Tile> tiles, int size, int border, int[] crop) {
        int wide = 0, high = 0; foreach (Tile t in tiles) { wide = Math.Max(wide, t.X + size); high = Math.Max(high, t.Y + size); } if (crop != null) { wide = crop[0]; high = crop[1]; }
        List<byte[]> r = new List<byte[]>(), fills = new List<byte[]>(); r.Add(Make(9, new byte[3])); Write s = new Write(); int nf = 0; while (tiles.Count >> nf != 0) nf++;
        for (int i = 0; i < tiles.Count; i++) {
            Tile t = tiles[i]; r.Add(Make(21, W(i + 1), t.Jpg)); fills.Add(new byte[] { 0x41 }); fills.Add(W(i + 1)); fills.Add(Place((t.X - border) * 20, (t.Y - border) * 20).Out());
            s.U(5, 6).U(16, 5).U(t.X * 20, 16).U(t.Y * 20, 16).U(i + 1, nf); Edges(s, (crop != null ? crop[0] : size) * 20, (crop != null ? crop[1] : size) * 20); }
        s.U(0, 6); r.Add(Make(2, W(100), Box(wide * 20, high * 20), new byte[] { (byte)tiles.Count }, Join(fills), new byte[] { 0, (byte)(nf << 4) }, s.Out()));
        r.Add(Make(26, new byte[] { 6 }, W(1, 100), new byte[1])); r.Add(Make(1)); r.Add(Make(0));
        byte[] body = Join(Box(wide * 20, high * 20), new byte[] { 0, 0x1e, 1, 0 }, Join(r)); return Join(new byte[] { (byte)'F', (byte)'W', (byte)'S', 8 }, U32((uint)body.Length + 8), body); }
    static byte[] Read(string game, Spot s) {
        using (FileStream f = new FileStream(Path.Combine(game, "RDB", s.F.ToString("00") + ".rdbdata"), FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
            f.Seek(s.O, SeekOrigin.Begin); byte[] d = new byte[s.L]; int n = 0, k; while (n < d.Length && (k = f.Read(d, n, d.Length - n)) > 0) n += k; return Cut(d, 0, n); } }
    static void Maps(string game, string to, string mark) {
        byte[] idx; using (FileStream f = new FileStream(Path.Combine(game, "RDB", "le.idx"), FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (MemoryStream m = new MemoryStream()) { f.CopyTo(m); idx = m.ToArray(); }
        long n = idx.Length < 28 ? 0 : R32(idx, 24); if (idx.Length <= 28 + 36 * n || Latin.GetString(idx, 0, 4) != "IBDR") throw new InvalidDataException("unknown index of the game's resources");
        Dictionary<uint, Spot> lists = new Dictionary<uint, Spot>(), data = new Dictionary<uint, Spot>();
        for (int i = 0; i < n; i++) {
            uint t = R32(idx, 28 + 8 * i); if (t != INDEX && t != DATA) continue;
            int o = (int)(28 + 8 * n + 28 * i); Spot s = new Spot(); s.F = idx[o]; s.O = R32(idx, o + 4); s.L = R32(idx, o + 8); (t == INDEX ? lists : data)[R32(idx, 32 + 8 * i)] = s; }
        SortedDictionary<int, SortedSet<int>> maps = new SortedDictionary<int, SortedSet<int>>(); SortedDictionary<int, int> also = new SortedDictionary<int, int>();
        foreach (KeyValuePair<uint, Spot> e in lists) {
            Spot d; if (e.Value.F == 255 || !data.TryGetValue(e.Key, out d) || d.F == 255) continue; // 255: not downloaded yet
            int m = (int)(e.Key & 0xFFFFFF); if (!maps.ContainsKey(m)) maps[m] = new SortedSet<int>(); maps[m].Add((int)(e.Key >> 24)); }
        foreach (KeyValuePair<uint, Spot> e in data) { // the same picture under a number next to it
            if (e.Key >> 24 != 0 || maps.ContainsKey((int)e.Key)) continue; int k = (int)e.Key;
            foreach (int m in maps.Keys) if (m / 10 == k / 10 && maps[m].Contains(0) && Math.Abs((double)data[(uint)m].L - e.Value.L) < data[(uint)m].L * .1) { also[k] = m; break; } }
        Directory.CreateDirectory(to); StringBuilder rows = new StringBuilder("<Maps>\n"), sign = new StringBuilder(mark); int places = 0; long total = 0;
        foreach (KeyValuePair<int, SortedSet<int>> e in maps) sign.Append(";" + e.Key + ":" + string.Join(",", e.Value)); foreach (KeyValuePair<int, int> e in also) sign.Append(";" + e.Key + "=" + e.Value);
        foreach (KeyValuePair<int, SortedSet<int>> e in maps) {
            int m = e.Key; int[] size = null; List<int> good = new List<int>();
            foreach (int v in e.Value) {
                uint key = (uint)m | (uint)v << 24; byte[] d = Read(game, lists[key]); uint[] w = new uint[d.Length / 4]; for (int i = 0; i < w.Length; i++) w[i] = R32(d, 4 * i);
                string kind = Latin.GetString(d, 0, Math.Min(4, d.Length)); long levels, o; if (kind == "MTIL" && w[1] == 2) { levels = w[3]; o = 4; } else if (kind == "MTI1") { levels = w[1]; o = 2; } else { Said.Add("maps: " + m + " has an unknown kind of list"); continue; }
                List<Level> L = new List<Level>();
                for (; levels > 0; levels--) { Level a = new Level(); a.C = (int)w[o]; a.R = (int)w[o + 1]; o += 4; a.T = new uint[2 * a.C * a.R]; Array.Copy(w, o, a.T, 0, a.T.Length); o += a.T.Length; L.Add(a); }
                if (o != w.Length || L.Count < 3) { Said.Add("maps: " + m + " is not laid out as expected"); continue; }
                byte[] J = Read(game, data[key]); Level fine = L[L.Count - 1], use = L[L.Count - 2]; int c = use.C, r = use.R; int[] whole = { fine.C * 64, fine.R * 64 }; if (size == null) size = whole;
                List<byte[]> jpg = new List<byte[]>(); bool fits = whole[0] == size[0] && whole[1] == size[1];
                for (int i = 0; i < c * r; i++) { byte[] j = Cut(J, use.T[2 * i], (long)use.T[2 * i] + use.T[2 * i + 1]); if (j.Length < 2 || j[0] != 0xFF || j[1] != 0xD8) fits = false; jpg.Add(j); }
                if (!fits) { Said.Add("maps: " + m + " does not fit"); continue; }
                string name = m + "_" + v; int big = Math.Max(size[0], size[1]); Tile all = new Tile(); all.Jpg = Cut(J, L[0].T[0], (long)L[0].T[0] + L[0].T[1]);
                Dictionary<string, byte[]> files = new Dictionary<string, byte[]>(); files[name] = Picture(new List<Tile> { all }, 512, 0, new int[] { 512 * size[0] / big, 512 * size[1] / big });
                for (int by = 0; by < r; by += 2) for (int bx = 0; bx < c; bx += 2) {
                    List<Tile> four = new List<Tile>(); for (int y = by; y < Math.Min(r, by + 2); y++) for (int x = bx; x < Math.Min(c, bx + 2); x++) { Tile t = new Tile(); t.X = x % 2 * 256; t.Y = y % 2 * 256; t.Jpg = jpg[y * c + x]; four.Add(t); }
                    files[name + "_" + bx / 2 + "_" + by / 2] = Picture(four, 256, 4, null); }
                foreach (KeyValuePair<string, byte[]> f in files) { File.WriteAllBytes(Path.Combine(to, f.Key + ".swf"), f.Value); total += f.Value.Length; }
                good.Add(v); }
            if (good.Count > 0) { rows.Append("<M i=\"" + m + "\" w=\"" + size[0] + "\" h=\"" + size[1] + "\" v=\"" + string.Join(",", good) + "\"/>\n"); places++; } }
        foreach (KeyValuePair<int, int> e in also) rows.Append("<M i=\"" + e.Key + "\" as=\"" + e.Value + "\"/>\n");
        File.WriteAllText(Path.Combine(to, "maps.xml"), rows + "</Maps>\n", new UTF8Encoding(false));
        using (SHA1 h = SHA1.Create()) File.WriteAllText(Path.Combine(to, "stamp"), BitConverter.ToString(h.ComputeHash(Encoding.UTF8.GetBytes(sign.ToString()))).Replace("-", "").ToLowerInvariant());
        Said.Add("maps: " + places + " places, " + also.Count + " more that share a picture, " + (total >> 20) + " MB");
    }

    // game: its folder; ui: the folder with the .swf files, which are changed; mark: anything that changes with this program, so that maps are made anew after an update
    public static void AddAll(string game, string ui, string mark) {
        Said.Clear(); string flash = Path.Combine(game, "Data", "Gui") + Path.DirectorySeparatorChar + Path.Combine("Default", "Flash"), bar = Path.Combine(ui, "SwlPadBar.swf"), fonts = Path.Combine(flash, "gfxfontlib.swf");
        try { Icons(flash, bar); } catch (Exception e) { Said.Add("without the game's icons, the UI writes words instead: " + e.Message); }
        Fonts(fonts, bar); MapSigns(Path.Combine(Path.Combine(game, "Data", "Gui"), "Default", "gfx", "WorldmapGUI"), bar); Maps(game, Path.Combine(ui, "maps"), mark); Fonts(fonts, Path.Combine(ui, "SwlPadLogin.swf")); Fonts(fonts, Path.Combine(ui, "SwlPadSmall.swf")); Fonts(fonts, Path.Combine(ui, "SwlPadDesk.swf"));
    }
}
