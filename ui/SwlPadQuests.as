// Quest window: active, paused and completed quests, and the mission reports waiting to be handed in.
import com.GameInterface.QuestsBase;
class SwlPadQuests {
    static var W:Number = 980; static var H:Number = 560; static var ROWS:Number = 15; static var LW:Number = 330; static var X:Number = 390; static var TW:Number = 562; static var CELL:Number = 36; static var SLOTS:Number = 15;
    static var ACTIVE:Number = 0; static var PAUSED:Number = 1; static var DONE:Number = 2; static var REPORTS:Number = 3; static var TABS:Array = ["Active", "Paused", "Completed", "Reports"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var tabs:Array; var list:SwlPadList; var want; var said:String; var count:TextField;
    var name:TextField; var meta:TextField; var status:TextField; var body:TextField; var bar:MovieClip; var pay:SwlPadHint; var pic:MovieClip; var picked:String; var tier:MovieClip; var tiered:String; var prize:TextField; var help:SwlPadHint; var cells:Array; var prizes:Array; var firstAt:Number; var shownText:String; var shownId;
    var menu:MovieClip; var paper:MovieClip; var lineH:Number; var acts:SwlPadList; var asking:Boolean; var sure:Boolean; // the list of further actions
    var look:Number; var still:Number; var tip:Object; // walking along the reward items; -1 when not
    var regions:Array; var region:String; var sent:Object; var handed:Boolean; var stale:Boolean;
    function SwlPadQuests(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = 0; tabs = []; cells = []; prizes = []; look = -1; still = 0; asking = false; sure = false; sent = {}; handed = false; stale = false; said = ""; mc._visible = false; SwlPadArt.panel(mc, W, H, "Quests");
        tabs = SwlPadArt.strip(mc, "tab", 20, 44, 500, 4, TABS); count = SwlPadArt.text(mc, "count", W - 482, 47, 454, 13, "right", false, 0x8FA3BD);
        list = new SwlPadList(mc, "list", b, 20, 84, LW, ROWS, 28, 58, 14);
        pic = SwlPadArt.clip(mc, "pic"); pic._x = X; pic._y = 85; tier = SwlPadArt.clip(mc, "tier"); SwlPadArt.box(mc, X - 20, 84, 1, H - 128, 0, 0x9FC7FF, 25); SwlPadArt.box(mc, X, 150, TW, 1, 0, 0x9FC7FF, 30);
        name = SwlPadArt.text(mc, "name", X, 79, TW, 19, "left", true, 0xFFFFFF); meta = SwlPadArt.text(mc, "meta", X, 104, TW, 14, "left", false, 0xFFFFFF); status = SwlPadArt.text(mc, "status", X, 124, TW - 170, 14, "left", false, 0xB4C2D6);
        body = SwlPadArt.text(mc, "bodytext", X, 157, TW - 6, 14, "left", false, 0xD3DCE8); body.multiline = true; body.wordWrap = true; body.text = "A"; lineH = body.textHeight; body.text = "A\nA"; lineH = body.textHeight - lineH; body.text = ""; bar = SwlPadArt.clip(mc, "bar"); SwlPadArt.box(bar, W - 20, 0, 3, 100, 1, 0x9FC7FF, 60);
        pay = new SwlPadHint(mc, "pay", X, 446, TW, 14, "left", false, 0xFFD98A); prize = SwlPadArt.text(mc, "prize", X, 504, TW, 13, "left", false, 0xB4C2D6); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, 0x9FB2CC);
        for (var c:Number = 0; c < SLOTS; c++) {
            var k:MovieClip = SwlPadArt.clip(mc, "cell" + c); k._x = X + 2 + c * CELL; k._y = 470; k._xscale = k._yscale = 76; var S:Number = SwlPadBar.SIZE; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge");
            var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100); cells.push({mc:k, art:art, edge:edge, pick:pick, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, S - 20, S - 2, 13, "right", true, 0xFFFFFF)});
        }
        menu = SwlPadArt.clip(mc, "menu"); menu._x = X + 60; menu._y = 150; paper = SwlPadArt.clip(menu, "paper"); acts = new SwlPadList(menu, "acts", b, 14, 16, 408, 8, 29, 150, 14); menu._visible = false;
        QuestsBase.SignalQuestRewardInventorySpace.Connect(onNoRoom, this); QuestsBase.SignalQuestRewardAcceptAcknowledged.Connect(onChange, this); QuestsBase.SignalCompletedQuestsChanged["Connect"](onChange, this);
    }
    function stop():Void { hideTip(); QuestsBase.SignalQuestRewardInventorySpace.Disconnect(onNoRoom, this); QuestsBase.SignalQuestRewardAcceptAcknowledged.Disconnect(onChange, this); QuestsBase.SignalCompletedQuestsChanged["Disconnect"](onChange, this); }
    function onNoRoom():Void { said = "The game reports no room for the reward. Make space in your bags and try again."; sent = {}; stale = true; }
    function onChange():Void { stale = true; } // redrawn on the next frame, however many of these arrive at once
    function focus(id):Void { want = id; } // a quest, or "reports"
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; leave(); if (!v) { finish(); regions = undefined; return; }
        SwlPadArt.place(mc, W, H); var id = want == undefined ? SwlPadQuestData.tracked() : want; want = undefined; go(id == "reports" ? REPORTS : ACTIVE); if (tab == ACTIVE) { select(id); redraw(); }
    }
    function go(t:Number):Void {
        tab = (t + 4) % 4; list.items = []; list.sel = list.top = 0; shownText = undefined; regions = undefined; region = undefined; leave(); finish();
        if (tab == REPORTS && QuestsBase.GetAllRewards().length > 0) QuestsBase.MissionReportWindowOpened(); // the game's own window tells the server the same before it accepts
        redraw();
    }
    function leave():Void { asking = sure = false; menu._visible = false; look = -1; said = ""; hideTip(); }
    function finish():Void { if (handed) _global.GUI.Mission.MissionSignals.SignalMissionReportWindowClosed.Emit(); handed = false; } // lets the game's tracker drop its own "send report" button
    function select(id):Void { for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].id == id) list.sel = i; }

    // ---- buttons ----
    function press(b:Number):Void {
        var e:Object = list.current(); said = "";
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { go(tab + (b == SwlPadMenu.L1 ? -1 : 1)); return; }
        if (asking) { menuPress(b); return; }
        if (look >= 0) {
            var n:Number = Math.min(prizes.length, SLOTS); if (b == SwlPadMenu.LEFT) look = (look + n - 1) % n; else if (b == SwlPadMenu.RIGHT) look = (look + 1) % n; else look = -1;
            hideTip(); still = 0; if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) { redraw(); return; }
        }
        if (list.move(b)) {}
        else if (b == SwlPadMenu.LEFT) body.scroll -= 6; else if (b == SwlPadMenu.RIGHT) body.scroll += 6;
        else if (tab == REPORTS) { reportPress(b, e); if (!open) return; }
        else if (b == SwlPadMenu.TRIANGLE) ask();
        else if (e == undefined) return;
        else if (e.region != undefined) { if (b == SwlPadMenu.CROSS) region = region == e.region ? undefined : e.region; }
        else if (b == SwlPadMenu.CROSS && tab == ACTIVE && !e.q.area) SwlPadQuestData.track(e.id);
        else if (b == SwlPadMenu.SQUARE && e.q.map) { map(e.q); return; }
        redraw();
    }
    function away():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); } // makes room for a window of the game
    function map(q:Object):Void { QuestsBase.ShowQuestOnMap(q.quest.m_ID); away(); }
    function reportPress(b:Number, e:Object):Void {
        if (b == SwlPadMenu.TRIANGLE && SwlPadQuestData.waiting() > 0) { host.showScreen(0); SwlPadCfg.tap("CTRL+R"); return; }
        if (e == undefined) return;
        if (b == SwlPadMenu.SQUARE && prizes.length) { look = 0; still = 0; }
        else if (b == SwlPadMenu.CROSS && sent["r" + e.id] == undefined) { sent["r" + e.id] = getTimer(); handed = true; QuestsBase.AcceptQuestReward(e.id, undefined); } // no index: neither does the game's window, first-time rewards come along by themselves
    }

    // ---- further actions ----
    function ask():Void { asking = true; sure = false; acts.items = []; acts.sel = acts.top = 0; }
    function actions():Array { // {id, name, value, run}
        var e:Object = list.current(); var q:Object = e.q; var out:Array = [];
        if (q != undefined) {
            if (q.map) out.push({id:"map", name:"Show on the map"}); if (prizes.length) out.push({id:"look", name:"Look at the reward items"});
            var m:Array = SwlPadQuestData.media(q.quest, seen(q)); for (var i:Number = 0; i < m.length; i++) out.push({id:"media" + i, name:m[i].label, value:"Tier " + m[i].tier, media:m[i]});
            if (tab == ACTIVE && !q.area) out.push(SwlPadQuestData.inTeam(host.me) ? {id:"share", name:"Share with your team"} : {id:"share", name:"Share with your team", value:"Not in a team", dim:true});
            if (q.pause) out.push({id:"pause", name:sure ? "Press again to pause it" : "Pause this quest", colour:sure ? 0xFFD24A : undefined});
        }
        if (tab == DONE) { if (region != undefined) out.push({id:"shut", name:"Close this region"}); } else out.push({id:"sort", name:"Sort by", value:SwlPadQuestData.SORTS[SwlPadCfg.num("Quests.Sort")]});
        return out;
    }
    function menuPress(b:Number):Void {
        var a:Object = acts.current(); var q:Object = list.current().q; if (acts.move(b)) { sure = false; redraw(); return; }
        if (b == SwlPadMenu.TRIANGLE || b == SwlPadMenu.SQUARE) asking = false;
        else if (b == SwlPadMenu.CROSS && a != undefined && !a.dim) {
            if (a.id == "map") { map(q); return; } if (a.media != undefined) { away(); QuestsBase.ShowMedia(a.media.type, a.media.id); return; }
            if (a.id == "sort") SwlPadCfg.change("Quests.Sort", String((SwlPadCfg.num("Quests.Sort") + 1) % 4));
            else if (a.id == "pause" && !sure) sure = true;
            else {
                asking = false; if (a.id == "pause") QuestsBase.PauseQuest(q.id); else if (a.id == "share") { QuestsBase.ShareQuest(q.id); said = "Offered to your team."; } else if (a.id == "look") { look = 0; still = 0; }
                else if (a.id == "shut") { var r:String = region; region = undefined; redraw(); select("r:" + r); }
            }
        }
        redraw();
    }

    // ---- drawing ----
    function seen(q:Object):Number { return tab == DONE ? 99 : q.tier; }
    function rows():Array {
        var out:Array = []; var i:Number; var a:Array;
        if (tab == REPORTS) { a = SwlPadQuestData.reports(); for (i = 0; i < a.length; i++) out.push({id:a[i].id, name:a[i].name, pic:a[i].pic, report:a[i], colour:0xFFD24A, value:sent["r" + a[i].id] == undefined ? "" : "sent"}); return out; }
        if (tab != DONE) { a = SwlPadQuestData.list(tab == PAUSED, SwlPadCfg.num("Quests.Sort")); var now:Number = SwlPadQuestData.tracked(); for (i = 0; i < a.length; i++) out.push({id:a[i].id, name:a[i].name, pic:a[i].pic, badge:tab == PAUSED ? "Paused" : "", q:a[i], colour:a[i].colour, mark:tab == ACTIVE && a[i].id == now, value:a[i].area ? "" : a[i].tier + " / " + a[i].tiers}); return out; }
        if (regions == undefined) { regions = SwlPadQuestData.regions(); if (regions.length == 1) region = regions[0].name; }
        for (i = 0; i < regions.length; i++) {
            var r:Object = regions[i]; out.push({id:"r:" + r.name, name:r.name, region:r.name, colour:r.wait ? 0xFFD98A : 0xFFFFFF, value:String(r.quests.length)}); if (region != r.name) continue;
            if (r.list == undefined) { r.list = []; var k:Array = SwlPadQuestData.kinds(); for (var j:Number = 0; j < r.quests.length; j++) r.list.push(SwlPadQuestData.entry(r.quests[j], j, k)); if (!r.wait) r.list.sortOn("name", Array.CASEINSENSITIVE); } // names are looked up only for a region you open
            for (var n:Number = 0; n < r.list.length; n++) { var q:Object = r.list[n]; var s:Number = SwlPadQuestData.until(q.quest.m_CooldownExpireTime); out.push({id:r.name + ":" + q.id, name:q.name, pic:q.pic, badge:s > 0 ? "Cooldown" : "", q:q, colour:q.colour, value:s > 0 ? SwlPadQuestData.span(s) : q.quest.m_IsRepeatable ? "again" : ""}); }
        }
        return out;
    }
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < 4; t++) SwlPadArt.lit(tabs[t], t == tab); var ready:Number = SwlPadQuestData.waiting(); tabs[REPORTS].t.text = "Reports" + (ready > 0 ? " (" + ready + ")" : "");
        for (var k:String in sent) if (getTimer() - sent[k] > 5000) { delete sent[k]; stale = true; } // still listed after that: Cross may try again
        var was:Number = list.sel; list.set(rows()); var e:Object = list.current(); var total:Number = 0; for (var i:Number = 0; i < regions.length; i++) if (!regions[i].wait) total += regions[i].quests.length;
        count.text = tab == DONE ? SwlPadQuestData.number(total) + " completed" : tab == REPORTS ? "" : list.items.length + (tab ? " paused" : " active") + "     Sorted by " + SwlPadQuestData.SORTS[SwlPadCfg.num("Quests.Sort")].toLowerCase();
        if (e.q != undefined) quest(e.q); else if (e.report != undefined) report(e.report); else blank(e);
        if (look >= Math.min(prizes.length, SLOTS)) look = -1; drawPrizes(); menu._visible = asking; if (asking) { acts.set(actions()); var tall:Number = Math.min(8, Math.max(1, acts.items.length)) * 29 + 30; paper.clear(); SwlPadArt.box(paper, 0, 0, 440, tall, 12, 0x141B27, 100); SwlPadArt.ring(paper, 0, 0, 440, tall, 12, 1.5, 0x9FC7FF, 70); } helpText(e);
    }
    function blank(e:Object):Void {
        prizes = []; look_("", "", 0, 0); pay.text = meta.text = status.text = ""; if (e.region != undefined) { name.text = e.name; meta.textColor = 0xB4C2D6; meta.text = e.value + (e.value == "1" ? " quest" : " quests"); fill([], e.id); return; }
        name.text = ["No active quests", "No paused quests", "No completed quests", "No mission reports"][tab]; fill(tab == REPORTS ? [[SwlPadQuestData.waiting() > 0 ? "The game has a report it does not list yet. Its own window has it, see below." : "Finish a quest, and its report and rewards wait here.", 0xD3DCE8]] : [], undefined);
    }
    function quest(q:Object):Void {
        var d:Object = q.quest; var g:Array = tab == ACTIVE ? SwlPadQuestData.goals(q.id) : []; var l:Object = SwlPadQuestData.level(q.level); var bits:Array = [];
        look_(q.pic, tab == PAUSED ? "Paused" : tab == DONE && SwlPadQuestData.until(d.m_CooldownExpireTime) > 0 ? "Cooldown" : "", tab == DONE || q.area ? 0 : q.tier, q.tiers); name.text = q.name; var type:String = q.kind + (q.detail == "" ? "" : ", " + q.detail.toLowerCase()); meta.textColor = q.colour; meta.text = type + (l == undefined ? "" : "     " + l.text) + (q.night ? "     Nightmare" : ""); if (l != undefined) tint(meta, type.length, type.length + 5 + l.text.length, l.colour); if (q.night) tint(meta, meta.text.length - 9, meta.text.length, 0xFF7A6B);
        if (tab == ACTIVE && list.current().mark) { var far:String = SwlPadQuestData.distanceText(); bits.push(far == "" ? "Tracked" : "Tracked, " + far); } var left:String = tab == ACTIVE ? SwlPadQuestData.timeLeft(d, g) : ""; if (left != "") bits.push(left + " left");
        if (tab == DONE) bits.push(SwlPadQuestData.again(d)); else if (d.m_IsRepeatable) bits.push("Repeatable"); if (q.map) bits.push("On this map"); status.text = bits.join("     ");
        // rewards; for story quests the numbers belong to the tier, so the game's journal leaves them out as well
        var story:Boolean = q.kind == "Story"; pay.text = story ? "" : SwlPadQuestData.money(d.m_Xp, d.m_Cash); firstAt = story ? 0 : SwlPadQuestData.items(d.m_Rewards).length; prizes = story ? [] : SwlPadQuestData.items(d.m_Rewards).concat(SwlPadQuestData.items(d.m_OptionalRewards));
        var s:Array = []; var now:Number = tab == DONE ? 0 : q.tier; var i:Number; var media:Array = SwlPadQuestData.media(d, seen(q));
        if (now > 0) { if (!q.area && q.tiers > 1) s.push(["Tier " + now + " of " + q.tiers + ", you are here\n", 0x9FC7FF]); var td:String = SwlPadQuestData.plain(d.m_CurrentTask.m_TierDesc); if (td != "") s.push([td + "\n", 0xE6EDF7]); }
        for (i = 0; i < g.length; i++) { var end:Number = g[i].done ? 0 : SwlPadQuestData.until(g[i].end); s.push([(g[i].done ? "Done:  " : "-  ") + SwlPadQuestData.goalText(g[i]) + "\n", g[i].done ? 0x7F9A86 : 0xFFD98A]); }
        var about:String = SwlPadQuestData.plain(d.m_MissionDesc); if (about != "") s.push([(s.length ? "\n" : "") + "About\n", 0x9FC7FF], [about + "\n", 0xC4D0E0]);
        for (i = (now > 0 ? now - 1 : d.m_Tiers.length); i >= 1; i--) { var td2:String = SwlPadQuestData.plain(d.m_Tiers[i - 1].m_TierDesc); if (td2 != "") s.push(["\nTier " + i + (now > 0 ? ", done" : "") + "\n", 0x9FC7FF], [td2 + "\n", 0x9FB0C4]); }
        if (tab == DONE) { var end2:String = SwlPadQuestData.plain(d.m_SolvedText); if (end2 != "") s.push(["\nReport\n", 0x9FC7FF], [end2 + "\n", 0xC4D0E0]); }
        if (media.length) s.push(["\nAttached: " + media.length + (media.length > 1 ? " items" : " item") + ", under More\n", 0x8FA3BD]); fill(s, list.current().id);
    }
    function report(r:Object):Void {
        look_(r.pic, "Checked", 0, 0); name.text = r.name; meta.textColor = 0xFFD24A; meta.text = "Mission report"; prizes = r.items.concat(r.first); firstAt = r.items.length; pay.text = SwlPadQuestData.money(r.xp, r.cash);
        status.text = sent["r" + r.id] != undefined ? "Sent, waiting for the game..." : "Ready to hand in"; fill(r.text == "" ? [] : [[r.text, 0xD3DCE8]], r.id);
    }
    function look_(what:String, badge:String, at:Number, all:Number):Void { // the quest's icon beside its name, and how far along its tiers it is
        if (picked != what + badge) { picked = what + badge; var w:Number = SwlPadIcon.quest(pic, "i", what, badge, 0, 0, 54); name._x = meta._x = status._x = w ? X + w + 12 : X; name._width = meta._width = X + TW - name._x; }
        if (tiered == at + "/" + all) return; tiered = at + "/" + all; tier.clear(); if (tier.t == undefined) SwlPadArt.text(tier, "t", X + TW - 160, 115, 160, 13, "right", false, 0x9FC7FF); tier.t.text = at > 0 && all > 1 ? "Tier " + at + " of " + all : ""; if (!(at > 0 && all > 1)) return;
        var each:Number = Math.min(26, 160 / all); for (var i:Number = 0; i < all; i++) SwlPadArt.box(tier, X + TW - (all - i) * each + 3, 137, each - 3, 5, 2, i + 1 < at ? 0x5C8FC9 : i + 1 == at ? 0xFFD24A : 0x2A3548, 100);
    }
    function tint(t:TextField, a:Number, b:Number, col:Number):Void { var f:TextFormat = new TextFormat(); f.color = col; if (b > a) t.setTextFormat(a, b, f); }
    function fill(s:Array, id):Void { // coloured pieces of text; keeps your place while the same quest is only updated
        var txt:String = ""; for (var i:Number = 0; i < s.length; i++) txt += s[i][0]; var bottom:Number = prizes.length ? 438 : pay.text != "" ? 486 : 522; var tall:Number = bottom - body._y; if (lineH > 8) tall = Math.floor((tall - 5) / lineH) * lineH + 5; /* whole lines only */ if (Math.abs(body._height - tall) > 1) body._height = tall;
        if (txt != shownText || id != shownId) { var at:Number = id == shownId ? body.scroll : 1; shownText = txt; shownId = id; body.text = txt; var p:Number = 0; for (var j:Number = 0; j < s.length; j++) { tint(body, p, p + s[j][0].length, s[j][1]); p += s[j][0].length; } body.scroll = at; }
        moveBar();
    }
    function moveBar():Void { var n:Number = body.maxscroll; bar._visible = n > 1; if (!bar._visible) return; var see:Number = body.bottomScroll - body.scroll + 1; bar._yscale = body._height * see / (n + see - 1); bar._y = body._y + (body._height - bar._yscale) * (body.scroll - 1) / (n - 1); }
    function drawPrizes():Void {
        var n:Number = prizes.length; pay.mc._y = n ? 444 : 494; prize._visible = n > 0;
        for (var c:Number = 0; c < SLOTS; c++) {
            var k:Object = cells[c]; var it:Object = prizes[c]; k.mc._visible = it != undefined; if (it == undefined) continue; host.setIcon(k, SwlPadBar.path(it.m_Icon)); k.count.text = it.m_StackSize > 1 ? String(it.m_StackSize) : ""; k.pick._visible = c == look;
            var col:Number = colour(it); if (col != k.colour) { k.colour = col; k.edge.clear(); SwlPadArt.ring(k.edge, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 2, col, 90); }
        }
        var i:Object = prizes[look >= 0 ? look : 0]; prize.text = look < 0 && n > 1 ? n + " items" + (n > SLOTS ? ", the first " + SLOTS + " shown" : "") : ((look < 0 ? 0 : look) >= firstAt ? "First time: " : "") + i.m_Name + (i.m_StackSize > 1 ? "  x" + i.m_StackSize : ""); prize.textColor = look < 0 && n > 1 ? 0xB4C2D6 : colour(i);
    }
    static function colour(it:Object):Number { var c:Number = _global.com.Utils.Colors.GetItemRarityColor(it.m_Rarity); return c == undefined ? 0xFFFFFF : c; }
    function helpText(e:Object):Void {
        var a:Array = []; if (said != "") { help.text = said; help.textColor = 0xFFD24A; return; } help.textColor = 0x9FB2CC;
        if (asking) a = sure ? ["You pick a paused quest up again from whoever gave it", "Triangle: back"] : ["Cross: choose", "Triangle: back"];
        else if (look >= 0) a = ["Left / Right: next item", "Cross: back"];
        else {
            if (tab == REPORTS) { if (e != undefined) { a.push("Cross: hand in and collect"); if (prizes.length) a.push("Square: look at the items"); } if (SwlPadQuestData.waiting() > 0) a.push("Triangle: the game's window"); }
            else if (e.region != undefined) a.push(region == e.region ? "Cross: close" : "Cross: open"); else if (e != undefined) { if (tab == ACTIVE && !e.q.area && !e.mark) a.push("Cross: track"); if (e.q.map) a.push("Square: map"); }
            if (tab != REPORTS) a.push("Triangle: more"); if (body.maxscroll > 1) a.push("Left / Right: scroll");
        }
        a.push("Circle: close"); help.text = a.join("     ");
    }

    // The game's own tooltip for a reward, once the selection rests for a moment.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var it:Object = prizes[look]; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || it.m_ACGItem == undefined) return;
        var d:Object = T.TooltipDataProvider.GetACGItemTooltip(it.m_ACGItem, it.m_Rank); if (d == undefined) return; hideTip(); tip = T.TooltipManager.GetInstance().ShowTooltip(cells[look].mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        still++; if (still == 9 && look >= 0) showTip(); moveBar();
        if (stale) { stale = false; if (tab == DONE) regions = undefined; redraw(); } else if (host.tick % 30 == 0) redraw();
        if (handed && tab == REPORTS && !list.items.length) finish();
    }
}
