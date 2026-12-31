// Lore and achievements: a tree on the left, the page to read on the right. Takes the place of the game's window when that opens.
import com.GameInterface.LoreBase;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadLore {
    static var ME:Number = 20; static var L2:Number = 16; static var R2:Number = 17; static var VAR:String = "achievement_lore_window"; static var FOCUS:String = "achievement_window_focus"; static var CLIP:String = "achievement"; static var REST:Number = 280; static var PATIENCE:Number = 4000; // how long a choice must stay before pictures and voices are loaded; how long the game's window may take to come
    static var W:Number = 960; static var H:Number = 582; static var ROWS:Number = 13; static var RH:Number = 34; static var LW:Number = 384; static var VW:Number = 106; static var TOP:Number = 84;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var tabs:Array; var strip:MovieClip; var shownTabs:String; var count:TextField; var whole:MovieClip; var list:SwlPadList; var icons:SwlPadLoreIcons; var signs:Array; var opened:Object; var kept:Array; var none:TextField;
    var page_:SwlPadLoreView; var body:TextField; var help:SwlPadHint; var news:SwlPadHint; // page_: the right half; body: its long text
    var node:Object; var restAt:Number; var voice:String; var voiceAt:Number; var said:String; var saidAt:Number; var stamp:Number;
    var seen:Boolean; var given:Number; var tries:Number; var at:Number; var shownAt:Number; var aimed:Boolean; var backAt:Number; var called:Boolean; var used:Number; var lost:Boolean;

    function SwlPadLore(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = seen = aimed = called = lost = false; page = SwlPadLoreData.LORE; opened = {}; kept = []; given = tries = at = shownAt = backAt = used = saidAt = stamp = restAt = voiceAt = 0; said = voice = shownTabs = ""; mc._visible = false; SwlPadParty.BIG.push(ME);
        var self:SwlPadLore = this; SwlPadLoreData.start(); SwlPadFound.start(); SwlPadRota.add(b, "loreclock", this, true);
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; var i:Number; SwlPadArt.panel(mc, W, H, "Achievements and lore"); count = SwlPadArt.text(mc, "count", W - 324, 12, 300, 14, "right", false, SwlPadArt.SOFT); whole = SwlPadLoreMarks.meter(mc, "whole", 275, 18, 400, 8);
        list = new SwlPadList(mc, "list", b, 20, TOP, LW, ROWS, RH, VW, 14); icons = new SwlPadLoreIcons(list.mc, "icons", RH - 4, ROWS + 8); signs = []; for (i = 0; i < ROWS; i++) { var g:MovieClip = SwlPadArt.clip(list.mc, "signs" + i); g._y = i * RH; var a:MovieClip = SwlPadArt.clip(g, "arrow"); a._y = RH / 2 - 1; a.beginFill(SwlPadArt.TEXT, 80); a.moveTo(-3, -5); a.lineTo(4, 0); a.lineTo(-3, 5); a.lineTo(-3, -5); a.endFill(); signs.push({mc:g, arrow:a, state:SwlPadArt.clip(g, "state"), fresh:SwlPadArt.clip(g, "fresh"), gift:SwlPadArt.clip(g, "gift"), bar:SwlPadLoreMarks.meter(g, "bar", LW - 96, RH - 6, 88, 4)}); }
        none = SwlPadArt.text(mc, "none", 30, TOP + 8, LW - 20, 15, "left", false, SwlPadArt.FAINT); none.multiline = none.wordWrap = true; none._height = 120;
        page_ = new SwlPadLoreView(mc, b, list); body = page_.body; help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); news = new SwlPadHint(mc, "news", 22, TOP + ROWS * RH, LW, 13, "left", false, SwlPadArt.TEXT);
    }
    function bare(n:String, depth:Number):Void { hush(); mc.removeMovieClip(); mc = host.root.createEmptyMovieClip(n, depth); mc._visible = made = false; shownTabs = ""; strip = undefined; node = undefined; } // see SwlPadIdle
    function stop():Void { hush(); SwlPadLoreData.stop(); SwlPadFound.stop(); SwlPadFinds.want(false); SwlPadRota.end(this); }

    // ---- the game's window ----
    function rests():Boolean { return !open && !seen && !(given > 0) && !(backAt > 0); } // see SwlPadRota
    function tick():Void {
        SwlPadFinds.look(); var n:Number = getTimer(); var there:Boolean = _root[CLIP] != undefined && DistributedValue.GetDValue(VAR, false) == true;
        if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        if (!there) { if (!Boolean(DistributedValue.GetDValue(VAR, false)) && (seen || n - given > PATIENCE)) given = 0; /* a scene and the dressing room take the window away for a while; the variable stays, and so does what R3 asked for */ seen = false; return; } var fresh:Boolean = !seen; if (fresh) { seen = true; at = n; tries = 0; aimed = n - SwlPadRota.aimAt < 1500; } if (given > 0 || SwlPadCfg.num("Settings.OurLore") == 0) return;
        if (open) { var again:Boolean = fresh && n - shownAt > 500; backAt = n + 250; DistributedValue.SetDValue(VAR, false); if (again) leave(); return; } // its key again while ours is up means close
        if (host.shown == 10 || host.shown == 14 || tries > 2 || (tries > 0 && n - at < 3000)) return; tries++; at = n; called = true; host.request(ME); // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function original():Void { if (node != undefined) DistributedValue.SetDValue(FOCUS, node.id); given = getTimer(); host.showScreen(0); DistributedValue.SetDValue(VAR, true); SwlPadCfg.tap("NONE"); }

    function show(v:Boolean):Void {
        if (v == open) return; if (v && SwlPadCfg.num("Settings.OurLore") == 0) { original(); return; } if (v && !made) make(); open = v; mc._visible = v; if (!v) { settle(); hush(); called = false; return; }
        shownAt = getTimer(); said = ""; SwlPadArt.place(mc, W, H); page_.measure();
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
        var o:Array = []; var r:Object = SwlPadLoreData.root(page); stamp = SwlPadLoreData.version; if (r != undefined) unfold(r, 0, o); if (o.length) o.unshift({id:r.id, node:r, deep:0}); /* the overview */ var keep:Number = node != undefined && node.page == page ? node.id : kept[page]; list.items = o; list.sel = Math.min(list.sel, Math.max(0, o.length - 1)); for (var i:Number = 0; i < o.length; i++) if (o[i].id == keep) list.sel = i; paint();
    }
    function unfold(n:Object, deep:Number, o:Array):Void { var k:Array = SwlPadLoreData.kids(n); if (deep > 8) return; for (var i:Number = 0; i < k.length; i++) if (SwlPadLoreData.shows(k[i])) { o.push({id:k[i].id, node:k[i], deep:deep}); if (opened["o" + k[i].id] && !SwlPadLoreData.entry(k[i])) unfold(k[i], deep + 1, o); } }
    function fill(e:Object):Void { // what stands in a row: name, value, bar (have and need), state (a sign, see SwlPadLoreMarks), face (a picture)
        var D:Object = SwlPadLoreData; var A:Object = SwlPadArt; var n:Object = e.node; var top:Boolean = n.up == undefined; e.name = top ? "Overview" : D.title(n); if (e.name == "") e.name = "Without a name"; e.fresh = n.fresh > 0 || (D.entry(n) && n.isNew); e.vcolour = A.COIN; e.colour = undefined; e.state = e.value = e.face = ""; e.need = 0; e.gift = false;
        if (!top && D.deed(n)) { var c:Object = n.locked ? D.progress(n) : undefined; e.face = D.face(n); e.gift = D.gifted(n); e.state = n.locked ? "lock" : "tick"; if (!n.locked) { e.value = "done"; e.vcolour = A.GOOD; return; } if (c.have > 0) { e.state = "cog"; e.value = SwlPadLoreMarks.pair(c.have, c.need); e.have = c.have; e.need = c.need; return; } e.colour = e.vcolour = A.FAINT; var p:Number = D.points_(n); if (p > 0) e.value = p + (p == 1 ? " point" : " points"); return; }
        var h:Number = n.have; var all:Number = n.counted ? n.need : 0; if (n.page == D.LORE && D.entry(n) && !n.counted) { var a:Array = D.kids(n); h = 0; all = a.length; for (var i:Number = 0; i < all; i++) if (!D.read(a[i]).locked) h++; }
        if (!(all > 0)) return; e.have = h; e.need = all; e.value = SwlPadLoreMarks.pair(h, all); if (h >= all) { e.vcolour = A.GOOD; e.state = "tick"; } else if (h == 0) { e.colour = e.vcolour = A.FAINT; e.state = "lock"; }
    }
    function paint():Void {
        var I:Array = list.items; var n:Number = I.length; var D:Object = SwlPadLoreData; var top:Number = Math.max(0, Math.min(n - ROWS, Math.max(list.sel - ROWS + 1, Math.min(list.sel, list.top)))); for (var i:Number = top; i < top + ROWS && i < n; i++) fill(I[i]); list.draw(); // only what will be seen
        var want:Array = []; for (var r:Number = 0; r < ROWS; r++) { var e:Object = I[list.top + r]; var g:Object = signs[r]; g.mc._visible = e != undefined; if (e == undefined) continue; var l:Object = list.lines[r]; var fold:Boolean = e.node.up != undefined && !D.entry(e.node); var x:Number = 21 + Math.min(e.deep, 5) * 13; g.arrow._visible = fold; g.arrow._x = x + 5; g.arrow._rotation = opened["o" + e.id] ? 90 : 0; if (e.node.up != undefined && e.face == "") x += 13; var gift:Boolean = e.gift; var right:Boolean = e.face == "" && e.state != "";
            if (e.face != "") { want.push({path:e.face, x:x, y:r * RH + 1, dim:e.state == "lock"}); SwlPadLoreMarks.sign(g.state, e.state, x + 18, 17, 15); x += RH + 2; } else SwlPadLoreMarks.sign(g.state, e.state, l.vx - l.more - 16, 8, 15);
            SwlPadLoreMarks.sign(g.fresh, e.fresh ? "fresh" : "", 3, 9, 13); SwlPadLoreMarks.sign(g.gift, gift ? "gift" : "", l.vx - l.more - 16, 9, 14); g.gift._alpha = e.state == "lock" ? 60 : 100; g.bar._visible = e.need > 0; SwlPadLoreMarks.fill(g.bar, e.have, e.need); l.name._x = x; l.name._width = l.full - l.more - x + (gift || right ? -4 : 14); list.fit(l.name, e.name); }
        icons.show(want); var t:Object = D.root(page); SwlPadArt.words(none, n ? "" : t == undefined ? "The game does not know these yet. Try again in a moment." : page == D.LORE ? "Nothing found yet. Lore appears here when you pick it up in the world." : "Nothing here yet. Achievements and events appear as you play; look again later.");
        SwlPadArt.label(count, t == undefined || !n ? "" : (t.counted ? SwlPadQuestData.number(t.have) + " of " + SwlPadQuestData.number(t.need) + (page == D.LORE ? " found" : " done") : "Counting...") + (page == D.DEEDS && D.points() > 0 ? "     " + SwlPadQuestData.number(D.points()) + " points" : "")); whole._visible = n > 0 && t.counted; SwlPadLoreMarks.fill(whole, t.have, t.need); whole._width = Math.max(60, W - 24 - count.textWidth - 18 - whole._x);
    }
    function go(n:Object, tag:Number):Void { // unfolds the way to it
        var fold:Boolean = !SwlPadLoreData.entry(n); for (var p:Object = fold ? n : n.up; p != undefined; p = p.up) if (p.up != undefined) opened["o" + p.id] = true; page = n.page; node = n; kept[page] = n.id; strips(); rows(); pick(); if (tag != undefined && tag != n.id) page_.want = tag; page_.compose();
    }
    function pick():Void { // the choice may have changed
        var e:Object = list.current(); var n:Object = e.node; if (n != node) settle(); node = n; if (n != undefined) kept[page] = n.id; restAt = getTimer(); hush(); page_.pick(n); hints();
    }
    function settle():Void { if (page_.rested && !SwlPadStage.live) { for (var i:Number = 0; i < page_.shown.length; i++) SwlPadLoreData.seen(page_.shown[i]); } page_.shown = []; } // read long enough: no longer new once you go on

    // ---- the page on the right, see SwlPadLoreView ----
    function long():Boolean { return page_.long(); }
    function roll(d:Number):Boolean { return page_.roll(d); } // line by line, with the right stick
    function leaf(d:Number):Boolean { return page_.leaf(d); }
    function rest():Void {
        page_.rest(); var L:Object = LoreBase; if (node.up != undefined && node.page == SwlPadLoreData.LORE && SwlPadLoreData.entry(node) && L.IsLocked(node.id) == false && L.LoadTagSound(node.id) == true) voice = "ready"; hints();
    }
    function hush():Void { var L:Object = LoreBase; if (voice != "" && voice != undefined) L.StopTagSound(); voice = ""; }
    function speak():Void { var L:Object = LoreBase; if (voice == "playing") { L.PauseTagSound(); voice = "paused"; } else if (voice == "paused") { L.PauseTagSound(); voice = "playing"; voiceAt = getTimer(); } else { L.PlayTagSound(node.id); voice = "playing"; voiceAt = getTimer(); } }

    // ---- buttons ----
    function say(s:String):Void { said = s; saidAt = getTimer(); }
    function press(b:Number):Void {
        said = ""; var P:Array = tabs["pages"]; var i:Number; var n:Object = node; var top:Boolean = n != undefined && n.up == undefined; var fold:Boolean = n != undefined && !top && !SwlPadLoreData.entry(n);
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { if (P.length > 1) { for (i = 0; i < P.length; i++) if (P[i] == page) break; settle(); node = undefined; list.sel = list.top = 0; turn(P[(i + P.length + (b == SwlPadMenu.L1 ? -1 : 1)) % P.length]); } }
        else if (b == 7) { original(); return; }
        else if (b == R2) next();
        else if (n == undefined) {}
        else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { var c:Number = list.items.length; list.sel = (list.sel + c + (b == SwlPadMenu.UP ? -1 : 1)) % c; paint(); pick(); }
        else if (b == SwlPadMenu.CROSS) { if (top) { var c0:Object = SwlPadLoreNear.best[page][0]; if (c0 != undefined) { go(c0.n); lacking(); } } else if (fold) toggle(n, !opened["o" + n.id]); else if (voice != "") speak(); else if (long() && !leaf(1)) { page_.from = 0; body.scroll = 1; page_.moveBar(); } }
        else if (b == SwlPadMenu.RIGHT) { if (fold && !opened["o" + n.id]) toggle(n, true); else leaf(1); }
        else if (b == SwlPadMenu.LEFT) { if (leaf(-1)) {} else if (fold && opened["o" + n.id]) toggle(n, false); else if (n.up != undefined) { list.sel = Math.max(0, seat(n.up)); paint(); pick(); } }
        else if (b == L2 && page_.sides.length > 1) { settle(); page_.other(); restAt = getTimer(); hush(); }
        hints();
    }
    function lacking():Void { var S:Array = page_.sides; for (var i:Number = 0; i < S.length && S.length > 1; i++) { var P:Array = SwlPadLoreData.parts(node, S[i]); for (var j:Number = 0; j < P.length; j++) if (P[j].text == undefined) { if (i != page_.view) page_.other(); return; } } } // to the side of the story on which something is missing
    function seat(n:Object):Number { for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].node == n) return i; return -1; }
    function toggle(n:Object, v:Boolean):Void { opened["o" + n.id] = v; rows(); }
    function next():Void { // the new ones, one after the other
        settle(); var a:Array = SwlPadLoreData.news; if (!a.length) { say(SwlPadLoreData.root(page).counted ? "Nothing new." : "Still counting. Try again in a moment."); return; } var t:Object = a[0]; var n:Object = SwlPadLoreData.entry(t) ? t : t.up; settle(); go(n, t.id); // it stops being new when you go on
        var S:Array = page_.sides; for (var i:Number = 0; i < S.length; i++) if (S.length > 1 && LoreBase["GetTagViewpoint"](t.id) == S[i] && page_.view != i) { page_.view = i; page_.want = t.id; page_.compose(); }
    }
    function hints():Void {
        var n:Object = node; var a:Array = []; var top:Boolean = n != undefined && n.up == undefined; var fold:Boolean = n != undefined && !top && !SwlPadLoreData.entry(n); news.text = said;
        if (n != undefined) { var S:Array = page_.sides; if (top) { if (SwlPadLoreNear.best[page].length) a.push("Cross: closest to done"); } else if (fold) a.push(opened["o" + n.id] ? "Cross: fold up" : "Cross: unfold"); else if (voice != "") a.push(voice == "playing" ? "Cross: pause the voice" : voice == "paused" ? "Cross: go on speaking" : "Cross: hear it"); if (long()) a.push("Right stick: scroll"); if (S.length > 1) a.push("L2: " + SwlPadLoreData.viewName(S[(page_.view + 1) % S.length])); }
        var c:Number = SwlPadLoreData.news.length; if (c) a.push("R2: next new one (" + c + ")"); a.push("R3: the game's window"); help.text = host.help(a);
    }
    function frame():Void {
        var n:Number = getTimer(); if (said != "" && n - saidAt > 4000) { said = ""; hints(); } if (!page_.rested && node != undefined && n - restAt > REST) rest(); icons.frame(); page_.frame(); var L:Object = LoreBase; if (voice == "playing" && n - voiceAt > 1500 && L.IsPlayingTagSound() == false) { hush(); voice = L.LoadTagSound(node.id) == true ? "ready" : ""; hints(); }
        var was:Boolean = SwlPadLoreData.root(page).counted; var over:Boolean = SwlPadLoreData.count(page); if (stamp != SwlPadLoreData.version) { var id:Number = node.id; var at_:Number = body.scroll; strips(); rows(); var e:Object = list.current().node; if (e.id != id) pick(); else { node = page_.node = e; page_.compose(); body.scroll = at_; page_.moveBar(); hints(); } } // something was found while we look
        else if (over != was || (!over && host.tick % 12 == 0)) { if (over && page == SwlPadLoreData.SEASON) rows(); else paint(); if (node != undefined && (node.up == undefined || !SwlPadLoreData.entry(node))) page_.compose(); else if (over != was) hints(); strips(); } else if (host.tick % 30 == 0) hints(); if (over && node != undefined && node.up == undefined && SwlPadLoreNear.frame(page)) { page_.compose(); hints(); }
    }
}
