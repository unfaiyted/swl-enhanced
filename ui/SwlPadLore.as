// Lore and achievements: a tree on the left, the page to read on the right. Takes the place of the game's window when that opens.
import com.GameInterface.LoreBase;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadLore {
    static var ME:Number = 20; static var L2:Number = 16; static var R2:Number = 17; static var VAR:String = "achievement_lore_window"; static var FOCUS:String = "achievement_window_focus"; static var CLIP:String = "achievement"; static var REST:Number = 280; static var PATIENCE:Number = 4000; // how long a choice must stay before pictures and voices are loaded; how long the game's window may take to come
    static var W:Number = 900; static var H:Number = 560; static var ROWS:Number = 15; static var RH:Number = 28; static var LW:Number = 326; static var X:Number = 392; static var TW:Number = 476; static var TOP:Number = 84; static var END:Number = 516; static var SUBS:Number = 16; static var SH:Number = 25; static var PICW:Number = 176; static var PICH:Number = 112; static var READ:Number = 16;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var page:Number; var tabs:Array; var strip:MovieClip; var shownTabs:String; var count:TextField; var list:SwlPadList; var arrows:Array; var opened:Object; var kept:Array; var none:TextField;
    var name:TextField; var way:TextField; var state:SwlPadHint; var rule:MovieClip; var body:TextField; var probe:TextField; var lineH:Number; var bar:MovieClip; var gauge:MovieClip; var prizes:Array; var subs:Array; var help:SwlPadHint; var pic:MovieClip; var art:Object; var loads:MovieClipLoader; var picture:String; var picReady:Boolean;
    var node:Object; var restAt:Number; var rested:Boolean; var view:Number; var sides:Array; var from:Number; var items:Array; var room:Number; var want:Number; var shown:Array; var voice:String; var voiceAt:Number; var news:SwlPadHint; var said:String; var saidAt:Number; var stamp:Number; var told:String;
    var seen:Boolean; var given:Number; var tries:Number; var at:Number; var shownAt:Number; var aimAt:Number; var aimed:Boolean; var backAt:Number; var called:Boolean; var used:Number; var lost:Boolean;

    function SwlPadLore(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = seen = rested = aimed = called = lost = picReady = false; page = SwlPadLoreData.LORE; opened = {}; kept = []; given = tries = at = shownAt = backAt = used = saidAt = stamp = from = room = view = restAt = voiceAt = 0; aimAt = -9999; said = picture = voice = shownTabs = told = ""; items = []; sides = []; shown = []; mc._visible = false; var i:Number; SwlPadParty.BIG.push(ME);
        SwlPadArt.panel(mc, W, H, "Achievements and lore"); count = SwlPadArt.text(mc, "count", W - 324, 14, 300, 13, "right", false, SwlPadArt.FAINT); SwlPadArt.group(SwlPadArt.clip(mc, "pane"), X - 14, TOP - 8, TW + 28, END - TOP + 12);
        list = new SwlPadList(mc, "list", b, 20, TOP, LW, ROWS, RH, 92, 14); arrows = []; for (i = 0; i < ROWS; i++) { var a:MovieClip = SwlPadArt.clip(list.lines[i].mc, "arrow"); a._y = RH / 2 - 1; a.beginFill(SwlPadArt.TEXT, 80); a.moveTo(-3, -5); a.lineTo(4, 0); a.lineTo(-3, 5); a.lineTo(-3, -5); a.endFill(); arrows.push(a); }
        none = SwlPadArt.text(mc, "none", 30, TOP + 8, LW - 20, 15, "left", false, SwlPadArt.FAINT); none.multiline = none.wordWrap = true; none._height = 120;
        name = SwlPadArt.text(mc, "name", X, TOP - 5, TW, 18, "left", true, SwlPadArt.TEXT); name.multiline = name.wordWrap = true; way = SwlPadArt.text(mc, "way", X, 0, TW, 14, "left", false, SwlPadArt.FAINT); state = new SwlPadHint(mc, "state", X + 2, 0, TW, 14, "left", false, SwlPadArt.COIN); rule = SwlPadArt.clip(mc, "rule"); SwlPadArt.rule(rule, X, 0, TW, 1, 55);
        body = field("body", TW - 12); probe = field("probe", TW - 12); probe._visible = false; bar = SwlPadArt.scroller(mc, "bar", X + TW, 0, 100);
        gauge = SwlPadArt.clip(mc, "gauge"); gauge._x = X + 2; meter(gauge, TW - 4, 8); prizes = []; for (i = 0; i < 4; i++) { var p:MovieClip = SwlPadArt.clip(mc, "prize" + i); p._x = X + 2; prizes.push({mc:p, slot:new SwlPadSlot(p, "slot", 0, 0, 28 / SwlPadBar.SIZE * 100, true), t:SwlPadArt.text(p, "t", 38, 3, TW - 44, 15, "left", false, SwlPadArt.TEXT)}); }
        subs = []; for (i = 0; i < SUBS; i++) { var s:MovieClip = SwlPadArt.clip(mc, "sub" + i); s._x = X; SwlPadDaily.tick_(s, "tick", 10, 12, 1.1); SwlPadArt.ring(SwlPadArt.clip(s, "dot"), 6, 8, 8, 8, 4, 1, SwlPadArt.TEXT, 40); var mt:MovieClip = SwlPadArt.clip(s, "meter"); mt._x = 300; mt._y = 9; meter(mt, 90, 6); subs.push({mc:s, t:SwlPadArt.text(s, "t", 0, 1, 290, 15, "left", false, SwlPadArt.TEXT), v:SwlPadArt.text(s, "v", 394, 1, TW - 396, 14, "right", false, SwlPadArt.COIN)}); }
        pic = SwlPadArt.clip(mc, "pic"); var hold:MovieClip = SwlPadArt.clip(mc, "icon"); hold._x = X + 2; hold._y = TOP; art = {mc:hold, art:SwlPadArt.clip(hold, "art"), icon:undefined, path:""}; hold._xscale = hold._yscale = 124; help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); news = new SwlPadHint(mc, "news", 22, TOP + ROWS * RH + 3, LW, 13, "left", false, SwlPadArt.TEXT);
        var self:SwlPadLore = this; loads = new MovieClipLoader(); loads.addListener({onLoadInit:function(c:MovieClip) { self.loaded(c); }}); SwlPadLoreData.start(); SwlPadFound.start(); clock = b.root.createEmptyMovieClip("loreclock", 73); clock.onEnterFrame = function() { self.tick(); }; // runs while we are hidden too
    }
    function stop():Void { hush(); SwlPadLoreData.stop(); SwlPadFound.stop(); clock.removeMovieClip(); }
    function field(n:String, w:Number):TextField { var t:TextField = SwlPadArt.text(mc, n, X, 0, w, READ, "left", false, SwlPadArt.SOFT); t.multiline = t.wordWrap = true; t._height = 60; return t; }
    static function meter(m:MovieClip, w:Number, h:Number):Void { SwlPadArt.box(m, 0, 0, w, h, h / 2, SwlPadArt.TEXT, 14); var f:MovieClip = SwlPadArt.clip(m, "full"); SwlPadArt.box(f, 0, 0, w, h, h / 2, SwlPadArt.THUMB, 100); }
    static function part(m:MovieClip, have:Number, need:Number):Void { var k:Number = need > 0 ? have / need : 0; m.full._visible = k > 0; m.full._xscale = 100 * Math.min(1, k); }

    // ---- the game's window ----
    function tick():Void {
        var n:Number = getTimer(); if (CharacterBase.IsInReticuleMode()) aimAt = n; var there:Boolean = _root[CLIP] != undefined && DistributedValue.GetDValue(VAR, false) == true;
        if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        if (!there) { if (seen || n - given > PATIENCE) given = 0; seen = false; return; } var fresh:Boolean = !seen; if (fresh) { seen = true; at = n; tries = 0; aimed = n - aimAt < 1500; } if (given > 0 || SwlPadCfg.num("Settings.OurLore") == 0) return;
        if (open) { var again:Boolean = fresh && n - shownAt > 500; backAt = n + 250; DistributedValue.SetDValue(VAR, false); if (again) leave(); return; } // its key again while ours is up means close
        if (host.shown == 10 || host.shown == 14 || tries > 2 || (tries > 0 && n - at < 3000)) return; tries++; at = n; called = true; host.request(ME); // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function original():Void { if (node != undefined) DistributedValue.SetDValue(FOCUS, node.id); given = getTimer(); host.showScreen(0); DistributedValue.SetDValue(VAR, true); SwlPadCfg.tap("NONE"); }

    function show(v:Boolean):Void {
        if (v == open) return; if (v && SwlPadCfg.num("Settings.OurLore") == 0) { original(); return; } open = v; mc._visible = v; if (!v) { settle(); hush(); called = false; return; }
        shownAt = getTimer(); said = ""; SwlPadArt.place(mc, W, H); probe.text = "A"; lineH = probe.textHeight; probe.text = "A\nA\nA\nA\nA\nA\nA\nA\nA\nA\nA"; lineH = (probe.textHeight - lineH) / 10; // the size of the letters is a setting
         if (!SwlPadLoreData.kids(SwlPadLoreData.root(page)).length) SwlPadLoreData.reset(); /* asked before the game knew them */ var to:Number = SwlPadLoreData.latest; SwlPadLoreData.latest = undefined; var f:Number = Number(DistributedValue.GetDValue(FOCUS, 0)); if (to == undefined && called && f != used && f > 0) to = f; if (f > 0) used = f; called = false; // what the notice on the screen is about, or what a click in the game asked for
        node = undefined; var n:Object = to == undefined ? undefined : SwlPadLoreData.find(to); if (n != undefined && n.up != undefined) go(n, to); else turn(page);
    }

    // ---- the tree ----
    function turn(p:Number):Void { page = p; strips(); rows(); pick(); }
    function strips():Void { // a tab for every page the game has now
        var P:Array = SwlPadLoreData.pages(); var s:String = P.join(","); if (s != shownTabs) { shownTabs = s; if (strip != undefined) strip.removeMovieClip(); strip = SwlPadArt.clip(mc, "strip"); var N:Array = []; for (var i:Number = 0; i < P.length; i++) N.push(SwlPadLoreData.NAMES[P[i]]); tabs = SwlPadArt.strip(strip, "tab", 20, 44, W - 40, 5, N); tabs["pages"] = P; }
        var found:Boolean = false; for (var j:Number = 0; j < P.length; j++) if (P[j] == page) found = true; if (!found) page = P[0]; for (var t:Number = 0; t < P.length; t++) SwlPadArt.lit(tabs[t], P[t] == page);
    }
    function rows():Void { // everything that is unfolded; what stands in a row is filled in when it comes to the screen
        var o:Array = []; var r:Object = SwlPadLoreData.root(page); stamp = SwlPadLoreData.version; if (r != undefined) unfold(r, 0, o); var keep:Number = node != undefined && node.page == page ? node.id : kept[page]; list.items = o; list.sel = Math.min(list.sel, Math.max(0, o.length - 1)); for (var i:Number = 0; i < o.length; i++) if (o[i].id == keep) list.sel = i; paint();
    }
    function unfold(n:Object, deep:Number, o:Array):Void { var k:Array = SwlPadLoreData.kids(n); if (deep > 8) return; for (var i:Number = 0; i < k.length; i++) if (SwlPadLoreData.shows(k[i])) { o.push({id:k[i].id, node:k[i], deep:deep}); if (opened["o" + k[i].id] && !SwlPadLoreData.entry(k[i])) unfold(k[i], deep + 1, o); } }
    static function done(n:Object):Boolean { return n.counted && n.need > 0 && n.have >= n.need; }
    function fill(e:Object):Void {
        var D:Object = SwlPadLoreData; var n:Object = e.node; e.name = D.title(n); if (e.name == "") e.name = "Without a name"; e.mark = n.fresh > 0 || (D.entry(n) && n.isNew); e.vcolour = SwlPadArt.COIN;
        if (D.deed(n)) { var c:Object = n.locked ? D.counter(n) : undefined; e.colour = n.locked ? SwlPadArt.FAINT : undefined; e.value = !n.locked ? "done" : c != undefined && c.have > 0 ? SwlPadQuestData.number(c.have) + " / " + SwlPadQuestData.number(c.need) : ""; if (!n.locked) e.vcolour = SwlPadArt.GOOD; return; }
        if (n.page == D.LORE && D.entry(n) && !n.counted) { var a:Array = D.kids(n); var h:Number = 0; for (var i:Number = 0; i < a.length; i++) if (!D.read(a[i]).locked) h++; e.value = h + " / " + a.length; e.colour = h == 0 ? SwlPadArt.FAINT : undefined; if (h == a.length) e.vcolour = SwlPadArt.GOOD; return; }
        e.value = n.counted && n.need > 0 ? SwlPadQuestData.number(n.have) + " / " + SwlPadQuestData.number(n.need) : ""; e.colour = D.entry(n) && n.have == 0 ? SwlPadArt.FAINT : undefined; if (done(n)) e.vcolour = SwlPadArt.GOOD;
    }
    function paint():Void {
        var I:Array = list.items; var n:Number = I.length; var a:Number = Math.max(0, Math.min(list.top, list.sel) - ROWS); var b:Number = Math.min(n, Math.max(list.top, list.sel) + ROWS + 1); if (b - a > 4 * ROWS) { a = Math.max(0, list.sel - ROWS); b = Math.min(n, list.sel + ROWS + 1); } for (var i:Number = a; i < b; i++) fill(I[i]); list.draw();
        for (var r:Number = 0; r < ROWS; r++) { var e:Object = I[list.top + r]; if (e == undefined) continue; if (e.name == undefined) fill(e); var l:Object = list.lines[r]; var fold:Boolean = !SwlPadLoreData.entry(e.node); var x:Number = 18 + Math.min(e.deep, 5) * 13; arrows[r]._visible = fold; arrows[r]._x = x + 5; arrows[r]._rotation = opened["o" + e.id] ? 90 : 0; l.name._x = x + 13; l.name._width = l.full - x + 4; list.fit(l.name, e.name); }
        var D:Object = SwlPadLoreData; var t:Object = D.root(page); SwlPadArt.words(none, n ? "" : t == undefined ? "The game does not know these yet. Try again in a moment." : page == D.LORE ? "Nothing found yet. Lore appears here when you pick it up in the world." : "Nothing here yet. Achievements and events appear as you play; look again later."); SwlPadArt.label(count, t == undefined || !n ? "" : (t.counted ? SwlPadQuestData.number(t.have) + " of " + SwlPadQuestData.number(t.need) + (page == D.LORE ? " found" : " done") : "Counting...") + (page == D.DEEDS && D.points() > 0 ? "     " + SwlPadQuestData.number(D.points()) + " points" : ""));
    }
    function go(n:Object, tag:Number):Void { // unfolds the way to it
        var fold:Boolean = !SwlPadLoreData.entry(n); for (var p:Object = fold ? n : n.up; p != undefined; p = p.up) if (p.up != undefined) opened["o" + p.id] = true; page = n.page; node = n; kept[page] = n.id; strips(); rows(); pick(); if (tag != undefined && tag != n.id) want = tag; compose();
    }
    function pick():Void { // the choice may have changed
        var e:Object = list.current(); var n:Object = e.node; if (n != node) settle(); node = n; if (n != undefined) kept[page] = n.id; restAt = getTimer(); rested = false; from = 0; want = undefined; hush(); sides = n == undefined ? [] : SwlPadLoreData.entry(n) ? SwlPadLoreData.views(n) : []; view = 0; compose(); body.scroll = 1; moveBar(); hints();
    }
    function settle():Void { if (rested) { for (var i:Number = 0; i < shown.length; i++) SwlPadLoreData.seen(shown[i]); } shown = []; } // read long enough: no longer new once you go on

    // ---- the page on the right ----
    static function where(n:Object):String { var s:String = ""; for (var p:Object = n.up; p != undefined && p.up != undefined; p = p.up) s = SwlPadLoreData.title(p) + (s == "" ? "" : "  >  " + s); return s; }
    static function tint(t:TextField, a:Number, b:Number, col:Number):Void { var f:TextFormat = new TextFormat(); f.color = col; if (b > a) t.setTextFormat(a, b, f); }
    function linesOf(s:String):Number { probe.text = s == "" ? "A" : s; return Math.max(1, Math.round(probe.textHeight / lineH)); }
    function compose():Void {
        var D:Object = SwlPadLoreData; var n:Object = node; var i:Number; for (i = 0; i < prizes.length; i++) prizes[i].mc._visible = false; for (i = 0; i < subs.length; i++) subs[i].mc._visible = false; gauge._visible = false; art.mc._visible = false; items = []; room = 0;
        name.text = way.text = state.text = body.text = ""; rule._visible = bar._visible = false; if (n == undefined) { picturePath(""); return; } var deed:Boolean = D.deed(n); var lore:Boolean = D.entry(n) && !deed; rule._visible = true;
        // head
        var p:String = deed ? "" : D.picture(n); picturePath(p); if (deed && n.face == undefined) n.face = D.icon(n); var face:Boolean = deed && n.face != ""; var in_:Number = face ? 64 : 0; var wide:Number = TW - in_ - (p != "" ? PICW + 14 : 0); name._x = X + in_; name._width = wide; name._height = 58; SwlPadArt.words(name, D.title(n)); if (name.textHeight > 56) list.fit(name, name.text.substr(0, 60)); var y:Number = TOP - 5 + Math.min(52, name.textHeight) + 5; way._x = X + in_; way._y = y; way._width = wide; list.fit(way, where(n)); var more:Number = Math.max(1, SwlPadArt.grown); if (way.text != "") y += Math.round(20 * more); state.mc._x = X + in_ + 2; state.mc._y = y; y += Math.round(24 * more);
        if (face) { art.mc._visible = true; host.setIcon(art, rested ? n.face : art.path); art.art._alpha = !rested ? 0 : n.locked ? 40 : 100; y = Math.max(y, TOP + 58); } if (p != "") y = Math.max(y, TOP + PICH + 8); rule._y = y; y += 8;
        // text
        var s:String = ""; var marks:Array = []; if (lore) s = tell(n, marks); else s = SwlPadQuestData.plain(LoreBase.GetTagText(n.id)); var c:Object = deed ? D.counter(n) : undefined; var gifts:Array = deed ? D.rewards(n) : [];
        items = deed ? D.steps(n) : lore ? [] : below(n); var need:Number = (c != undefined ? 34 : 0) + (gifts.length ? 26 + Math.min(4, gifts.length) * 34 : 0) + (items.length ? 34 + Math.min(4, items.length) * SH : 0); var most:Number = Math.max(3, Math.floor((END - y - need - 4) / lineH)); var h:Number = s == "" ? 0 : lore ? most : Math.min(most, linesOf(s));
        body._visible = h > 0; if (h > 0) { body._y = y; body._height = Math.floor(h * lineH) + 4; body.text = s; for (i = 0; i < marks.length; i++) tint(body, marks[i][0], marks[i][1], marks[i][2]); y += body._height + 8; if (want != undefined) for (i = 0; i < marks.length; i++) if (marks[i][3] == want) body.scroll = linesOf(s.substr(0, marks[i][0]) + "A"); }
        // progress, rewards, steps
        if (c != undefined) { gauge._visible = true; gauge._y = y + 4; part(gauge, c.have, c.need); y += 24; }
        if (gifts.length) { for (i = 0; i < prizes.length && i < gifts.length; i++) { var z:Object = prizes[i]; z.mc._visible = true; z.mc._y = y + 2; var q:SwlPadSlot = z.slot; if (rested) q.item(host, gifts[i]); else { host.setIcon(q, ""); q.dress(SwlPadSlot.frameOf(gifts[i]), gifts[i].m_ColorLine, 0); } z.t.text = (i == 3 && gifts.length > 4 ? "and " + (gifts.length - 3) + " more" : "Reward: " + gifts[i].m_Name); y += 34; } y += 4; }
        if (items.length) { room = Math.min(SUBS, Math.floor((END - y) / SH)); for (i = 0; i < subs.length; i++) subs[i].mc._y = y + i * SH; steps(); }
        // the line under the name
        var a:Array = []; if (deed) { a.push(n.locked ? c != undefined ? SwlPadQuestData.number(c.have) + " of " + SwlPadQuestData.number(c.need) : "Not done yet" : "Done"); var v:Number = LoreBase["GetPointsValue"](n.id); if (v > 0) a.push(v + (v == 1 ? " point" : " points")); if (items.length) { var got:Number = 0; for (i = 0; i < items.length; i++) if (items[i].done) got++; a.push(got + " of " + items.length + " steps"); } state.textColor = n.locked ? SwlPadArt.COIN : SwlPadArt.GOOD; }
        else if (lore) { var all:Number = shown["total"]; a.push(shown["have"] + " of " + all + " parts found" + (sides.length > 1 ? " here" : "")); if (sides.length > 1) a.push(D.viewName(sides[view])); state.textColor = shown["have"] == all ? SwlPadArt.GOOD : SwlPadArt.COIN; } else { if (n.counted) a.push(n.need > 0 ? SwlPadQuestData.number(n.have) + " of " + SwlPadQuestData.number(n.need) + (n.page == D.LORE ? " parts found" : " done") : "Empty"); state.textColor = done(n) ? SwlPadArt.GOOD : SwlPadArt.COIN; } if (n.fresh > 0) a.push(deed ? "New" : n.fresh + " new"); state.text = a.join("     "); moveBar();
        if (deed) shown = n.isNew ? [n] : []; else if (lore && n.isNew) shown.push(n);
    }
    function tell(n:Object, marks:Array):String { // all parts of a piece of lore as one text; marks: from, to, colour, tag
        var P:Array = SwlPadLoreData.parts(n, sides[view]); var s:String = ""; var have:Number = 0; var was:Array = shown; shown = []; shown["total"] = P["total"]; for (var i:Number = 0; i < P.length; i++) {
            var p:Object = P[i]; var a:Number = s.length; if (p.text == undefined) { s += (p.from == p.to ? "Part " + p.from : (p.to == p.from + 1 ? "Parts " + p.from + " and " + p.to : "Parts " + p.from + " to " + p.to)) + ": not found yet"; marks.push([a, s.length, SwlPadArt.OFF, p.id]); }
            else { have++; if (p.isNew) shown.push(SwlPadLoreData.all["t" + p.id]); var h:String = (P["total"] > 1 ? "Part " + p.from : "") + (p.isNew ? (P["total"] > 1 ? "  -  " : "") + "new" : ""); if (h != "") { s += h + "\n"; marks.push([a, s.length - 1, p.isNew ? SwlPadArt.COIN : SwlPadArt.FAINT, p.id]); } else marks.push([a, a, SwlPadArt.SOFT, p.id]); s += p.text; } if (i < P.length - 1) s += "\n\n"; }
        shown["have"] = have; return s;
    }
    static function below(n:Object):Array { var o:Array = []; var k:Array = SwlPadLoreData.kids(n); for (var i:Number = 0; i < k.length; i++) if (SwlPadLoreData.shows(k[i])) o.push({node:k[i]}); return o; }
    function steps():Void { // as many as there is room for, the rest with Left / Right
        var over:Boolean = items.length > room; for (var i:Number = 0; i < subs.length; i++) { var l:Object = subs[i]; var e:Object = i < room ? items[from + i] : undefined; l.mc._visible = e != undefined; if (e == undefined) continue; var n:Object = e.node; var tree:Boolean = n != undefined && !SwlPadLoreData.deed(n); var ok:Boolean = n == undefined ? e.done : SwlPadLoreData.deed(n) ? !n.locked : done(n);
            l.mc.tick._visible = ok && !tree; l.mc.dot._visible = !ok && !tree; l.mc.meter._visible = tree && n.counted; part(l.mc.meter, n.have, n.need); l.t._x = tree ? 0 : 20; l.t._width = tree ? 292 : TW - 26; list.fit(l.t, n == undefined ? e.name : SwlPadLoreData.title(n)); l.t.textColor = ok ? SwlPadArt.TEXT : tree ? SwlPadArt.SOFT : SwlPadArt.FAINT; l.v.text = tree && n.counted ? SwlPadQuestData.number(n.have) + " / " + SwlPadQuestData.number(n.need) : ""; l.v.textColor = ok ? SwlPadArt.GOOD : SwlPadArt.COIN; }
        if (over) { bar._y = subs[0].mc._y; SwlPadArt.slide(bar, from, room, items.length, room * SH); }
    }
    function moveBar():Void {
        var m:Number = body._visible ? body.maxscroll : 1; if (!(m > 1)) { bar._visible = items.length > room && room > 0; if (bar._visible) steps(); return; } var see:Number = body.bottomScroll - body.scroll + 1; bar._y = body._y; SwlPadArt.slide(bar, body.scroll - 1, see, m + see - 1, body._height);
    }
    function long():Boolean { return (body._visible && body.maxscroll > 1) || (room > 0 && items.length > room); }
    function roll(d:Number):Boolean { // line by line, with the right stick
        if (node == undefined) return false; if (!(d < 0 && from > 0) && SwlPadScroll.field(body, d)) { moveBar(); return true; }
        if (!(room > 0 && items.length > room)) return false; var f:Number = Math.max(0, Math.min(items.length - room, from + d)); if (f == from) return false; from = f; steps(); return true;
    }
    function leaf(d:Number):Boolean { // a page on or back; false at the ends
        if (body._visible && body.maxscroll > 1) { var see:Number = Math.max(1, body.bottomScroll - body.scroll); var to:Number = Math.max(1, Math.min(body.maxscroll, body.scroll + d * see)); if (to != body.scroll && !(d < 0 && from > 0)) { body.scroll = to; moveBar(); return true; } }
        if (room > 0 && items.length > room) { var f:Number = Math.max(0, Math.min(items.length - room, from + d * room)); if (f != from) { from = f; steps(); return true; } } return false;
    }

    // ---- pictures and the voice, once the choice has rested ----
    function picturePath(p:String):Void { picture = p; picReady = p != "" && p == pic.have; pic._visible = picReady; }
    function loadPicture():Void { if (picture == "" || picReady || pic.path == picture) return; pic.path = picture; pic.have = ""; var c:MovieClip = pic.createEmptyMovieClip("inner", 1); loads.loadClip(picture, c); }
    function loaded(c:MovieClip):Void { // into the corner at the right, with a thin frame
        var w:Number = c._width; var h:Number = c._height; if (!(w > 0 && h > 0)) return; var k:Number = Math.min(PICW / w, PICH / h); c._xscale = c._yscale = k * 100; pic._x = X + TW - w * k; pic._y = TOP; var f:MovieClip = pic.createEmptyMovieClip("frame", 2); SwlPadArt.ring(f, 0, 0, w * k, h * k, 0, 1.5, SwlPadArt.TEXT, 55); pic.have = pic.path; picReady = pic.path == picture; pic._visible = picReady && node != undefined;
    }
    function rest():Void {
        rested = true; loadPicture(); if (SwlPadLoreData.deed(node)) { if (node.face != "") { host.setIcon(art, node.face); art.art._alpha = node.locked ? 40 : 100; } var g:Array = SwlPadLoreData.rewards(node); for (var i:Number = 0; i < prizes.length && i < g.length; i++) { var q:SwlPadSlot = prizes[i].slot; q.item(host, g[i]); } }
        var L:Object = LoreBase; if (node.page == SwlPadLoreData.LORE && SwlPadLoreData.entry(node) && L.IsLocked(node.id) == false && L.LoadTagSound(node.id) == true) voice = "ready"; hints();
    }
    function hush():Void { var L:Object = LoreBase; if (voice != "" && voice != undefined) L.StopTagSound(); voice = ""; }
    function speak():Void { var L:Object = LoreBase; if (voice == "playing") { L.PauseTagSound(); voice = "paused"; } else if (voice == "paused") { L.PauseTagSound(); voice = "playing"; voiceAt = getTimer(); } else { L.PlayTagSound(node.id); voice = "playing"; voiceAt = getTimer(); } }

    // ---- buttons ----
    function say(s:String):Void { said = s; saidAt = getTimer(); }
    function press(b:Number):Void {
        said = ""; var P:Array = tabs["pages"]; var i:Number; var n:Object = node; var fold:Boolean = n != undefined && !SwlPadLoreData.entry(n);
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { if (P.length > 1) { for (i = 0; i < P.length; i++) if (P[i] == page) break; settle(); node = undefined; list.sel = list.top = 0; turn(P[(i + P.length + (b == SwlPadMenu.L1 ? -1 : 1)) % P.length]); } }
        else if (b == 7) { original(); return; }
        else if (b == R2) next();
        else if (n == undefined) {}
        else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { var c:Number = list.items.length; list.sel = (list.sel + c + (b == SwlPadMenu.UP ? -1 : 1)) % c; paint(); pick(); }
        else if (b == SwlPadMenu.CROSS) { if (fold) toggle(n, !opened["o" + n.id]); else if (voice != "") speak(); else if (long() && !leaf(1)) { from = 0; body.scroll = 1; moveBar(); } }
        else if (b == SwlPadMenu.RIGHT) { if (fold && !opened["o" + n.id]) toggle(n, true); else leaf(1); }
        else if (b == SwlPadMenu.LEFT) { if (leaf(-1)) {} else if (fold && opened["o" + n.id]) toggle(n, false); else if (n.up != undefined && n.up.up != undefined) { list.sel = Math.max(0, seat(n.up)); paint(); pick(); } }
        else if (b == L2 && sides.length > 1) { settle(); view = (view + 1) % sides.length; from = 0; want = undefined; compose(); body.scroll = 1; moveBar(); rested = false; restAt = getTimer(); hush(); }
        hints();
    }
    function seat(n:Object):Number { for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].node == n) return i; return -1; }
    function toggle(n:Object, v:Boolean):Void { opened["o" + n.id] = v; rows(); }
    function next():Void { // the new ones, one after the other
        settle(); var a:Array = SwlPadLoreData.news; if (!a.length) { say(SwlPadLoreData.root(page).counted ? "Nothing new." : "Still counting. Try again in a moment."); return; } var t:Object = a[0]; var n:Object = SwlPadLoreData.entry(t) ? t : t.up; settle(); go(n, t.id); // it stops being new when you go on
        for (var i:Number = 0; i < sides.length; i++) if (sides.length > 1 && LoreBase["GetTagViewpoint"](t.id) == sides[i] && view != i) { view = i; want = t.id; compose(); }
    }
    function hints():Void {
        var n:Object = node; var a:Array = []; var fold:Boolean = n != undefined && !SwlPadLoreData.entry(n); news.text = said;
        if (n != undefined) { if (fold) a.push(opened["o" + n.id] ? "Cross: fold up" : "Cross: unfold"); else if (voice != "") a.push(voice == "playing" ? "Cross: pause the voice" : voice == "paused" ? "Cross: go on speaking" : "Cross: hear it"); if (long()) a.push("Right stick: scroll"); if (sides.length > 1) a.push("L2: " + SwlPadLoreData.viewName(sides[(view + 1) % sides.length])); }
        var c:Number = SwlPadLoreData.news.length; if (c) a.push("R2: next new one (" + c + ")"); a.push("R3: the game's window"); help.text = host.help(a);
    }
    function frame():Void {
        var n:Number = getTimer(); if (said != "" && n - saidAt > 4000) { said = ""; hints(); } if (!rested && node != undefined && n - restAt > REST) rest(); var L:Object = LoreBase; if (voice == "playing" && n - voiceAt > 1500 && L.IsPlayingTagSound() == false) { hush(); voice = L.LoadTagSound(node.id) == true ? "ready" : ""; hints(); }
        var was:Boolean = SwlPadLoreData.root(page).counted; var over:Boolean = SwlPadLoreData.count(page); if (stamp != SwlPadLoreData.version) { var id:Number = node.id; var at_:Number = body.scroll; var f:Number = from; strips(); rows(); var e:Object = list.current().node; if (e.id != id) pick(); else { node = e; compose(); from = f; body.scroll = at_; moveBar(); hints(); } } // something was found while we look
        else if (over != was || (!over && host.tick % 12 == 0)) { if (over && page == SwlPadLoreData.SEASON) rows(); else paint(); if (node != undefined && !SwlPadLoreData.entry(node)) { compose(); } else if (over != was) hints(); strips(); } else if (host.tick % 30 == 0) hints();
    }
}
