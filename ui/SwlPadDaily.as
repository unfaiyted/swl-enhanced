// What to look at every day: challenges with their progress and rewards, and the calendar of login rewards. Also comes in place of the game's two windows for these, which open by themselves. While the game's own login window is open, that one is used instead (SwlPadDailyGame).
import com.GameInterface.Claim;
import com.GameInterface.QuestsBase;
class SwlPadDaily {
    static var W:Number = 600; static var H:Number = 482; static var CHALLENGES:Number = 0; static var LOGIN:Number = 1; static var TABS:Array = ["Challenges", "Login reward"]; static var COLS:Number = 7; static var CELLS:Number = 28; static var L2:Number = 16; static var R2:Number = 17;
    var mc:MovieClip; var body:MovieClip; var host:SwlPadBar; var open:Boolean; var game:SwlPadDailyGame; var ours:Boolean; var tab:Number; var tabs:Array; var list:SwlPadList; var grid:MovieClip; var cells:Array; var gifts:Array;
    var head:TextField; var sub:SwlPadHint; var name:TextField; var info:SwlPadHint; var about:TextField; var help:SwlPadHint; var asked:Object; var said:String; var saidAt:Number; var day:Number; var cal:Number; var tip:Object; var still:Number; var got:Array; var follow:Boolean;

    function SwlPadDaily(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; ours = true; tab = CHALLENGES; asked = {}; said = ""; saidAt = day = cal = still = 0; got = []; follow = true; mc._visible = false; body = SwlPadArt.clip(mc, "body"); game = new SwlPadDailyGame(mc, b);
        QuestsBase.SignalQuestRewardInventorySpace.Connect(onFull, this); Claim.SignalRewardsUpdated.Connect(onNew, this); Claim.SignalRewardClaimed.Connect(onNew, this);
        SwlPadRota.add(b, "dailyclock", this, true);
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(body, W, H, "Daily rewards"); head = SwlPadArt.text(body, "count", 130, 14, W - 152, 13, "right", false, SwlPadArt.SOFT); tabs = SwlPadArt.strip(body, "tab", 24, 44, W - 48, 5, TABS);
        list = new SwlPadList(body, "list", b, 22, 78, W - 48, 7, 34, 290); for (var r:Number = 0; r < list.lines.length; r++) dress(list.lines[r]);
        sub = new SwlPadHint(body, "sub", 24, 76, W - 48, 14, "left", false, SwlPadArt.SOFT); grid = SwlPadArt.clip(body, "grid"); grid._x = 24; grid._y = 100; cells = []; for (var c:Number = 0; c < CELLS; c++) cells.push(cell(c));
        var line:MovieClip = SwlPadArt.clip(body, "line"); SwlPadArt.box(line, 24, 324, W - 48, 1, 0, SwlPadArt.LINE, 25);
        name = SwlPadArt.text(body, "name", 22, 326, W - 44, 17, "left", true, SwlPadArt.TEXT); info = new SwlPadHint(body, "info", 24, 350, W - 48, 14, "left", false, SwlPadArt.SOFT); info.room = 24; about = SwlPadArt.text(body, "about", 22, 367, W - 44, 13, "left", false, SwlPadArt.FAINT); about.multiline = about.wordWrap = true; about._height = 43;
        gifts = []; for (var g:Number = 0; g < 3; g++) { var s:Object = slot(body, "gift" + g, 24 + g * 184, 411, 32); s.name = SwlPadArt.text(s.mc, "n", 37, 6, 142, 13, "left", false, SwlPadArt.TEXT); gifts.push(s); }
        help = new SwlPadHint(body, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function stop():Void { hideTip(); game.stop(); QuestsBase.SignalQuestRewardInventorySpace.Disconnect(onFull, this); Claim.SignalRewardsUpdated.Disconnect(onNew, this); Claim.SignalRewardClaimed.Disconnect(onNew, this); SwlPadRota.end(this); }
    function onNew():Void { SwlPadDailyData.counted = undefined; SwlPadDailyData.made = {}; }
    function onFull():Void { for (var k:String in asked) if (open) { asked = {}; tell("Your bag is full. Make some room, then claim it again."); return; } }

    // ---- building ----
    function slot(p:MovieClip, n:String, x:Number, y:Number, size:Number):Object { // an item's picture with how many there are; setIcon() wants icon, art and path
        var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.box(m, 0, 0, size, size, 4, SwlPadArt.CELL, 80); var art:MovieClip = SwlPadArt.clip(m, "art"); art._xscale = art._yscale = size / SwlPadBar.SIZE * 100; var edge:MovieClip = SwlPadArt.clip(m, "edge");
        return {mc:m, art:art, icon:undefined, path:"", edge:edge, size:size, colour:-1, num:new SwlPadEdge(m, "num", -12, size - 17, size + 14, 13, "right", true, SwlPadArt.TEXT)};
    }
    function fill(s:Object, it:Object):Void { s.mc._visible = it != undefined; if (it == undefined) return; host.setIcon(s, SwlPadBar.path(it.m_Icon)); s.num.text = it.m_StackSize > 1 ? String(it.m_StackSize) : ""; var c:Number = SwlPadQuests.colour(it); if (c != s.colour) { s.colour = c; SwlPadArt.wipe(s.edge); SwlPadArt.ring(s.edge, 0, 0, s.size, s.size, 4, 1.5, c, 85); } }
    static function tick_(p:MovieClip, n:String, x:Number, y:Number, k:Number):MovieClip { var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; m.lineStyle(3, SwlPadArt.GROUND, 100); m.moveTo(-5 * k, 0); m.lineTo(-1.5 * k, 4 * k); m.lineTo(6 * k, -5 * k); m.lineStyle(2, SwlPadArt.GOOD, 100); m.moveTo(-5 * k, 0); m.lineTo(-1.5 * k, 4 * k); m.lineTo(6 * k, -5 * k); m.lineStyle(); return m; }
    function dress(l:Object):Void { // what a row of challenges has besides its name
        var m:MovieClip = l.mc; l.bar = SwlPadArt.clip(m, "bar"); l.bar._x = 298; l.bar._y = 11; SwlPadArt.box(l.bar, 0, 0, 110, 10, 5, SwlPadArt.CELL, 100); SwlPadArt.ring(l.bar, 0, 0, 110, 10, 5, 1, SwlPadArt.LINE, 40); l.full_ = SwlPadArt.clip(l.bar, "full"); l.count = SwlPadArt.text(m, "count", 410, 5, 74, 14, "center", false, SwlPadArt.TEXT); l.word = SwlPadArt.text(m, "word", 298, 5, 190, 14, "left", true, SwlPadArt.COIN); l.tick = tick_(m, "tick", 306, 16, 1.1);
        l.gifts = [slot(m, "g0", 492, 2, 27), slot(m, "g1", 522, 2, 27)]; l.type = undefined; l.part = -1;
    }
    function cell(i:Number):Object {
        var m:MovieClip = SwlPadArt.clip(grid, "c" + i); m._x = (i % COLS) * 79; m._y = Math.floor(i / COLS) * 55; SwlPadArt.box(m, 0, 0, 75, 51, 6, SwlPadArt.CELL, 90); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.box(hot, 0, 0, 75, 51, 6, 0x646464, 75); SwlPadArt.ring(hot, 0, 0, 75, 51, 6, 2, SwlPadArt.GOLD, 100); var today:MovieClip = SwlPadArt.clip(m, "today"); SwlPadArt.ring(today, 2.5, 2.5, 70, 46, 5, 2, SwlPadArt.GOOD, 100); var soon:MovieClip = SwlPadArt.clip(m, "soon"); SwlPadArt.ring(soon, 2.5, 2.5, 70, 46, 5, 1.5, SwlPadArt.LINE, 70);
        return {mc:m, hot:hot, today:today, soon:soon, no:SwlPadArt.text(m, "no", 3, 2, 24, 13, "left", true, SwlPadArt.SOFT), gift:slot(m, "gift", 28, 8, 35), more:slot(m, "more", 6, 26, 19), tick:tick_(m, "tick", 64, 40, 1.2)};
    }

    // ---- coming and going ----
    function rests():Boolean { return !open && game.now == undefined && game.shut == undefined && !game.due && !(game.asks > 0); } // see SwlPadRota
    function tick():Void { if (game.tick(open && !ours)) { if (!ours && game.now == undefined) leave(); else if (open) side(); } else if (open && ours && game.now != undefined) side(); }
    function side():Void { hideTip(); ours = game.now == undefined; body._visible = ours; game.show(!ours); if (ours) { SwlPadArt.place(body, W, H); SwlPadTipAt.room(body, W, 1); still = 0; redraw(); } } // ours, or the marks in the game's window
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; asked = {}; said = ""; if (!v) { hideTip(); game.show(false); if (!ours && host.next != 10) game.close(); return; } // 10: a question from the game, after which we are back
        SwlPadDailyData.counted = undefined; SwlPadDailyData.made = {}; var r:Object = SwlPadDailyData.ready(); if (r.challenges > 0) tab = CHALLENGES; else if (r.login > 0) tab = LOGIN; else if (game.from != undefined) tab = game.from; game.from = undefined; list.items = []; list.sel = list.top = 0; cal = 0; var t:Array = SwlPadDailyData.tracks(); while (cal < t.length - 1 && !t[cal].ready) cal++; if (!t[cal].ready) cal = 0; follow = true; side();
    }
    function original():Void { host.showScreen(0); SwlPadDailyGame.theirs(SwlPadDailyGame.CALLS[tab]); SwlPadCfg.tap("NONE"); } // the game's own window

    // ---- controller ----
    function press(b:Number):Void {
        if (!ours) { game.press(b); return; } said = ""; still = 0; hideTip();
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) tab = 1 - tab; else if (b == 7) { original(); return; } else if (tab == LOGIN) calendar(b);
        else if (b == SwlPadMenu.CROSS) { list.set(SwlPadDailyData.challenges().list); var e:Object = list.current(); if (e.state == SwlPadDailyData.READY && asked[e.id] == undefined) { asked[e.id] = getTimer(); SwlPadDailyData.claim(e); } } else list.move(b);
        redraw();
    }
    function calendar(b:Number):Void {
        var a:Array = SwlPadDailyData.tracks(); var t:Object = a[cal]; if (t == undefined) return; var n:Number = t.length; var row:Number = Math.floor(day / COLS); var last:Number = Math.floor((n - 1) / COLS); var c:Number = day % COLS;
        if (b == L2 || b == R2) { if (a.length > 1) { cal = (cal + (b == L2 ? a.length - 1 : 1)) % a.length; follow = true; } return; }
        if (b == SwlPadMenu.CROSS) { var k:String = "c" + t.no; if (!t.ready || !SwlPadDailyData.allowed()) return; if (day != t.at) { day = t.at; return; } if (asked[k] == undefined) { asked[k] = getTimer(); Claim.ClaimReward(t.no); SwlPadDailyData.counted = undefined; } return; }
        if (b == SwlPadMenu.LEFT) day = (day + n - 1) % n; else if (b == SwlPadMenu.RIGHT) day = (day + 1) % n; else if (b == SwlPadMenu.UP) day = Math.min(n - 1, (row == 0 ? last : row - 1) * COLS + c); else if (b == SwlPadMenu.DOWN) day = Math.min(n - 1, (row == last ? 0 : row + 1) * COLS + c);
    }
    function tell(s:String):Void { said = s; saidAt = getTimer(); SwlPadSound.play(s == "Claimed." ? "done" : "refuse"); }
    function check(ready:Object, kind:String):Void { // what became of the claims: gone from the list is good, still there after a while is not
        for (var k:String in asked) if (k.charAt(0) != kind) continue; else if (!ready[k]) { delete asked[k]; tell("Claimed."); SwlPadDailyData.counted = undefined; if (tab == CHALLENGES) { list.sel = list.top = 0; list.items = []; } } // the next one that is ready is on top
            else if (getTimer() - asked[k] > SwlPadDailyData.WAIT) { delete asked[k]; tell("The game did not hand it over. Is there room in your bag?"); }
        if (said != "" && getTimer() - saidAt > 6000) said = "";
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open || !ours) return; var r:Object = SwlPadDailyData.ready(); for (var t:Number = 0; t < 2; t++) { SwlPadArt.lit(tabs[t], t == tab); var n:Number = t == LOGIN ? r.login : r.challenges; tabs[t].t.text = TABS[t] + (n > 0 ? " (" + n + ")" : ""); }
        list.mc._visible = tab == CHALLENGES; grid._visible = sub.visible = tab == LOGIN; got = []; if (tab == LOGIN) login(); else challenges(); var a:Array = got;
        for (var g:Number = 0; g < gifts.length; g++) { fill(gifts[g], a[g]); if (a[g] == undefined) continue; gifts[g].name._width = a[g + 1] == undefined ? W - 66 - g * 184 : 142; gifts[g].mc._alpha = tab == LOGIN && g == 1 && !SwlPadQuestData.member() ? 45 : 100; cut(gifts[g].name, a[g].m_Name); gifts[g].name.textColor = SwlPadQuests.colour(a[g]); }
        info.textColor = said == "Claimed." ? SwlPadArt.GOOD : said != "" ? SwlPadArt.BAD : SwlPadArt.SOFT; if (said != "") info.text = said;
    }
    static function cut(t:TextField, s:String):Void { t.text = s; while (t.textWidth > t._width - 5 && s.length > 1) { s = s.substr(0, s.length - 1); t.text = s + "..."; } }
    function challenges():Void {
        var c:Object = SwlPadDailyData.challenges(); var ready:Object = {}; var i:Number; for (i = 0; i < c.list.length; i++) if (c.list[i].state == SwlPadDailyData.READY) ready[c.list[i].id] = true; check(ready, "t"); var L:Object = SwlPadDailyData;
        for (i = 0; i < c.list.length; i++) { c.list[i].dim = c.list[i].state >= L.LATER; c.list[i].colour = c.list[i].state == L.READY ? SwlPadArt.COIN : undefined; } list.set(c.list); for (var r:Number = 0; r < list.rows; r++) { row(list.lines[r], list.items[list.top + r]); if (list.top + r == list.sel && SwlPadList.weak(list.lines[r].word.textColor)) list.lines[r].word.textColor = SwlPadArt.SOFT; }
        SwlPadArt.label(head, (c.all > 0 ? c.done + " of " + c.all + " daily ones done     " : "") + "New ones in " + SwlPadQuestData.span(L.left())); var e:Object = list.current(); if (!list.items.length) e = undefined;
        if (e == undefined) { SwlPadArt.label(name, SwlPadDailyData.open() ? "No challenges right now" : "Challenges are not open to you yet"); info.text = about.text = ""; about["of"] = about["whole"] = undefined; help.text = host.help(["R3: the game's window"]); name.textColor = SwlPadArt.FAINT; return; }
        SwlPadArt.label(name, e.name); name.textColor = e.state == L.READY ? SwlPadArt.COIN : e.state >= L.LATER ? SwlPadArt.SOFT : SwlPadArt.TEXT; wrap(e.text); got = e.items; var s:Number = SwlPadQuestData.until(e.end); var pay:String = SwlPadQuestData.money(e.xp, e.cash);
        info.text = (e.state == L.LATER ? "They come after the daily ones" : (e.period == 2 ? "Weekly" : e.period ? "Daily" : "Special") + (asked[e.id] != undefined ? ", claiming..." : e.state == L.READY ? ", reward ready" : e.state == L.DONE ? ", done" + (s > 0 ? ", again in " + SwlPadQuestData.span(s) : "") : ", " + e.have + " of " + e.need)) + (pay == "" ? "" : "      " + pay);
        help.text = host.help([e.state == L.READY && asked[e.id] == undefined ? "Cross: claim" : "", SwlPadScroll.more(about) ? "Right stick: scroll" : "", "R3: the game's window"]);
    }
    function wrap(s:String):Void { SwlPadScroll.cut(about, s.split("\n").join(" "), " ..."); } // two lines of it, the rest with the right stick
    function roll(d:Number):Boolean { return about.text != "" && SwlPadScroll.field(about, d); }
    function row(l:Object, e:Object):Void {
        if (e == undefined) return; var L:Object = SwlPadDailyData; var busy:Boolean = asked[e.id] != undefined; if (l.type !== String(e.type)) { l.type = String(e.type); L.pic(l.mc, "kind", e.type, 14, 3, 26); } l.name._x = 46; l.mc.kind._alpha = e.dim ? 45 : 100;
        l.bar._visible = l.count._visible = e.state == L.GOING; l.tick._visible = e.state == L.DONE; l.word._x = e.state == L.DONE ? 318 : 298; l.word.text = e.state == L.READY ? (busy ? "Claiming..." : "Ready to claim") : e.state == L.DONE ? "Done" : e.state == L.LATER ? "After the daily ones" : ""; l.word.textColor = e.state == L.READY ? SwlPadArt.COIN : e.state == L.DONE ? SwlPadArt.GOOD : SwlPadArt.FAINT;
        var p:Number = Math.max(0, Math.min(1, e.have / e.need)); if (e.state == L.GOING && p != l.part) { l.part = p; SwlPadArt.wipe(l.full_); if (p > 0) SwlPadArt.box(l.full_, 1, 1, Math.max(8, 108 * p), 8, 4, SwlPadArt.THUMB, 100); } l.count.text = e.have + " / " + e.need;
        for (var g:Number = 0; g < 2; g++) { fill(l.gifts[g], e.items[g]); l.gifts[g].mc._alpha = e.dim ? 45 : 100; }
    }
    function login():Void {
        var a:Array = SwlPadDailyData.tracks(); if (cal >= a.length) cal = 0; var t:Object = a[cal]; var ready:Object = {}; var i:Number; for (i = 0; i < a.length; i++) if (a[i].ready) ready["c" + a[i].no] = true; var was:String = said; check(ready, "c"); if (said != was && said.substr(0, 7) == "Claimed") { for (i = 0; i < a.length; i++) if (a[i].ready) { cal = i; t = a[i]; break; } follow = true; } // on to the next calendar with something in it
        var next:String = SwlPadQuestData.span(SwlPadDailyData.left()); SwlPadArt.label(head, "Next day in " + next); about.text = "";
        if (t == undefined) { grid._visible = false; sub.text = ""; SwlPadArt.label(name, "No login rewards right now"); name.textColor = SwlPadArt.FAINT; info.text = ""; help.text = host.help(["R3: the game's window"]); return; }
        if (follow) { day = Math.min(t.at, t.length - 1); follow = false; } if (day >= t.length) day = t.length - 1; var from:Number = Math.floor(day / CELLS) * CELLS; var ok:Boolean = SwlPadDailyData.allowed(); var busy:Boolean = asked["c" + t.no] != undefined;
        sub.text = Math.min(t.at, t.length) + " of " + t.length + " collected" + (a.length > 1 ? "        Calendar " + (cal + 1) + " of " + a.length + (count(a, cal) ? "  (another one has a reward)" : "") : "");
        for (i = 0; i < CELLS; i++) {
            var c:Object = cells[i]; var d:Number = from + i; c.mc._visible = d < t.length; if (d >= t.length) continue; var it:Array = SwlPadDailyData.reward(t.no, d); var past:Boolean = d < t.at; c.no.text = String(d + 1); c.hot._visible = d == day; c.today._visible = d == t.at && t.ready; c.soon._visible = d == t.at && !t.ready; c.tick._visible = past; fill(c.gift, it[0]); fill(c.more, it[1]); c.gift.mc._alpha = c.more.mc._alpha = past ? 45 : 100; c.no.textColor = d == t.at && t.ready ? SwlPadArt.COIN : SwlPadArt.SOFT;
        }
        var w:Array = SwlPadDailyData.reward(t.no, day); if (w[0] != undefined) got.push(w[0]); if (w[1] != undefined) got.push(w[1]); var mine:Boolean = day == t.at; name.textColor = mine && t.ready ? SwlPadArt.COIN : SwlPadArt.TEXT; SwlPadArt.label(name, "Day " + (day + 1) + (w[0] == undefined ? "" : ":  " + SwlPadDailyData.label(w[0])));
        info.text = !ok ? "This character cannot receive items yet." : day < t.at ? "Collected" : !mine ? "Still to come" : busy ? "Claiming..." : t.ready ? "Today's reward, ready to claim" : "The next reward, in " + next; if (w[1] != undefined) SwlPadArt.words(about, "Members also get:  " + SwlPadDailyData.label(w[1]) + (SwlPadQuestData.member() ? "" : "  (you are not a member)"));
        help.text = host.help([!t.ready || !ok || busy ? "" : mine ? "Cross: claim" : "Cross: go to today's", a.length > 1 ? "L2 / R2: other calendar" : "", "R3: the game's window"]);
    }
    static function count(a:Array, but:Number):Boolean { for (var i:Number = 0; i < a.length; i++) if (i != but && a[i].ready) return true; return false; }
    function showTip():Void { // the game's own tooltip for the first reward
        var T:Object = _global.com.GameInterface.Tooltip; var it:Object = got[0]; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || it.m_ACGItem == undefined) return; hideTip();
        var d:Object = T.TooltipDataProvider.GetACGItemTooltip(it.m_ACGItem, it.m_Rank > 0 ? it.m_Rank : 1); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(body, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), body, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { if (!ours) return; still++; if (still == 12) showTip(); if (host.tick % 12 == 0) { var was:String = got[0].m_Name; redraw(); if (was != got[0].m_Name) { hideTip(); still = 0; } } }
}
