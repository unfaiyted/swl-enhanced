// Quest window: active, paused and completed quests, and the mission reports waiting to be handed in.
import com.GameInterface.QuestsBase;
class SwlPadQuests {
    static var W:Number = 980; static var H:Number = 560; static var ROWS:Number = 15; static var LW:Number = 330; static var X:Number = 390; static var TW:Number = 562; static var CELL:Number = 36; static var SLOTS:Number = 15;
    static var ACTIVE:Number = 0; static var PAUSED:Number = 1; static var DONE:Number = 2; static var REPORTS:Number = 3; static var TABS:Array = ["Active", "Paused", "Completed", "Reports"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var tabs:Array; var list:SwlPadList; var want; var said:String; var bad:Boolean; var news:SwlPadHint; var count:TextField;
    var name:TextField; var meta:TextField; var status:TextField; var body:TextField; var bar:MovieClip; var pay:SwlPadHint; var pic:MovieClip; var picked:String; var tier:MovieClip; var tiered:String; var prize:TextField; var help:SwlPadHint; var cells:Array; var prizes:Array; var firstAt:Number; var shownText:String; var shownId;
    var menu:MovieClip; var title:TextField; var menuHelp:SwlPadHint; var paper:MovieClip; var lineH:Number; var acts:SwlPadList; var asking:Boolean; var sure:SwlPadSure; // the list of further actions
    var look:Number; var still:Number; var tip:Object; // walking along the reward items; -1 when not
    var regions:Array; var region:String; var held:String; var sent:Object; var handed:Boolean; var stale:Boolean;
    function SwlPadQuests(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = 0; tabs = []; cells = []; prizes = []; look = -1; still = 0; asking = false; sent = {}; handed = false; stale = false; said = ""; bad = false; mc._visible = false;
        QuestsBase.SignalQuestRewardInventorySpace.Connect(onNoRoom, this); QuestsBase.SignalQuestRewardAcceptAcknowledged.Connect(onChange, this); QuestsBase.SignalCompletedQuestsChanged["Connect"](onChange, this);
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Quests");
        tabs = SwlPadArt.strip(mc, "tab", 20, 44, W - 40, 5, TABS); count = SwlPadArt.text(mc, "count", W - 424, 14, 400, 13, "right", false, SwlPadArt.FAINT);
        list = new SwlPadList(mc, "list", b, 20, 84, LW, ROWS, 28, 58, 14);
        pic = SwlPadArt.clip(mc, "pic"); pic._x = X; pic._y = 85; tier = SwlPadArt.clip(mc, "tier"); SwlPadArt.group(mc, X - 14, 78, TW + 24, H - 122); SwlPadArt.wash(mc, X, 150, TW, 1, 55, 0);
        name = SwlPadArt.text(mc, "name", X, 79, TW, 19, "left", true, SwlPadArt.TEXT); meta = SwlPadArt.text(mc, "meta", X, 104, TW, 14, "left", false, SwlPadArt.TEXT); status = SwlPadArt.text(mc, "status", X, 124, TW - 170, 14, "left", false, SwlPadArt.SOFT);
        body = SwlPadArt.text(mc, "bodytext", X, 157, TW - 6, 14, "left", false, SwlPadArt.SOFT); body.multiline = true; body.wordWrap = true; bar = SwlPadArt.scroller(mc, "bar", W - 26, 157, 100);
        pay = new SwlPadHint(mc, "pay", X, 446, TW, 14, "left", false, SwlPadArt.COIN); prize = SwlPadArt.text(mc, "prize", X, 494, TW, 13, "left", false, SwlPadArt.SOFT); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); news = new SwlPadHint(mc, "news", 22, 507, LW + 20, 13, "left", false, SwlPadArt.GOOD);
        for (var c:Number = 0; c < SLOTS; c++) cells.push(new SwlPadSlot(mc, "cell" + c, X + 2 + c * CELL, 460, 76));
        menu = SwlPadArt.clip(mc, "menu"); menu.modal = true; menu._x = X + 60; menu._y = 150; paper = SwlPadArt.clip(menu, "paper"); title = SwlPadArt.text(menu, "title", 16, 8, 408, 14, "left", true, SwlPadArt.TEXT); acts = new SwlPadList(menu, "acts", b, 14, 36, 408, 8, 29, 150, 14); sure = new SwlPadSure(menu, "sure", 14, 0, 412); menuHelp = new SwlPadHint(menu, "help", 16, 0, 408, 13, "left", false, SwlPadArt.SOFT); menu._visible = false;
    }
    function stop():Void { hideTip(); QuestsBase.SignalQuestRewardInventorySpace.Disconnect(onNoRoom, this); QuestsBase.SignalQuestRewardAcceptAcknowledged.Disconnect(onChange, this); QuestsBase.SignalCompletedQuestsChanged["Disconnect"](onChange, this); }
    function onNoRoom():Void { if (SwlPadRest.asked) return; tell("No room for the reward. Make space in your bags.", true); sent = {}; stale = true; SwlPadSound.play("refuse"); }
    function tell(s:String, no:Boolean):Void { said = s; bad = no == true; }
    function onChange():Void { stale = true; } // redrawn on the next frame, however many of these arrive at once
    function focus(id):Void { want = id; } // a quest, or "reports"
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; leave(); if (!v) { finish(); regions = undefined; return; }
        SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); body.text = "A"; lineH = body.textHeight; body.text = "A\nA"; lineH = body.textHeight - lineH; body.text = ""; /* the size of the letters is a setting */ var id = want == undefined ? SwlPadQuestData.tracked() : want; want = undefined; var r:Object = resume; resume = undefined; if (r.again) { go(r.tab); region = r.region; redraw(); if (reading()) held = r.id; else { select(r.id); redraw(); } return; } go(id == "reports" ? REPORTS : ACTIVE); if (tab == ACTIVE) { select(id); redraw(); }
    }
    function go(t:Number):Void {
        tab = (t + 4) % 4; list.items = []; list.sel = list.top = 0; shownText = undefined; regions = undefined; region = undefined; leave(); finish();
        if (tab == REPORTS && QuestsBase.GetAllRewards().length > 0) QuestsBase.MissionReportWindowOpened(); // as the game's own window does. It only ends aiming, see docs/world.md
        redraw();
    }
    function leave():Void { asking = false; sure.no(); menu._visible = false; look = -1; said = ""; hideTip(); }
    function deep():Boolean { return asking || look >= 0; }
    function back():Void { if (sure.key != "") sure.no(); else if (asking) asking = false; else { look = -1; hideTip(); } redraw(); } // the question, the list of actions or the walk along the items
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
        else if (b == SwlPadMenu.SQUARE) ask();
        else if (e == undefined) return;
        else if (e.region != undefined) { if (b == SwlPadMenu.CROSS) region = region == e.region ? undefined : e.region; }
        else if (b == SwlPadMenu.TRIANGLE) { var m:Object = SwlPadQuestData.newest(e.q.quest, seen(e.q)); if (m != undefined) { watch(m); return; } }
        else if (b == SwlPadMenu.CROSS && tab == ACTIVE && !e.q.area) SwlPadQuestData.track(e.id);
        redraw();
    }
    function away():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); } // makes room for a window of the game
    var resume:Object; // where to go on once the picture is closed
    function watch(m:Object):Void { var e:Object = list.current(); resume = {tab:tab, id:e.id, region:region}; host.screens[28].from(4); SwlPadMedia.asked = {q:e.q.quest, last:seen(e.q), at:getTimer()}; away(); QuestsBase.ShowMedia(m.type, m.id); }
    function map(q:Object):Void { SwlPadMapWin.quest(q.quest.m_ID); } // our large map, or the game's if that is of no use
    function reportPress(b:Number, e:Object):Void {
        if (b == 7 && SwlPadQuestData.waiting() > 0) { host.showScreen(0); SwlPadCfg.tap("CTRL+R"); return; }
        if (e == undefined) return;
        if (b == SwlPadMenu.SQUARE && prizes.length) { look = 0; still = 0; }
        else if (b == SwlPadMenu.CROSS && sent["r" + e.id] == undefined) { sent["r" + e.id] = getTimer(); handed = true; SwlPadSound.play("done"); QuestsBase.AcceptQuestReward(e.id, undefined); } // no index: neither does the game's window, first-time rewards come along by themselves
    }

    // ---- further actions ----
    function ask():Void { asking = true; sure.no(); acts.items = []; acts.sel = acts.top = 0; }
    function actions():Array { // {id, name, value, run}
        var e:Object = list.current(); var q:Object = e.q; var out:Array = [];
        if (q != undefined) {
            if (q.map) out.push({id:"map", name:"Show on the map"}); if (prizes.length) out.push({id:"look", name:"Look at the reward items"});
            var m:Array = SwlPadQuestData.media(q.quest, seen(q)); for (var i:Number = 0; i < m.length; i++) out.push({id:"media" + i, name:m[i].label, value:"Tier " + m[i].tier, media:m[i]});
            if (tab == ACTIVE && !q.area) out.push(SwlPadQuestData.inTeam(host.me) ? {id:"share", name:"Share with your team"} : {id:"share", name:"Share with your team", value:"Not in a team", dim:true});
            if (q.pause) out.push({id:"pause", name:"Pause this quest"});
        }
        if (tab == DONE) { if (region != undefined) out.push({id:"shut", name:"Fold up this region"}); } else out.push({id:"sort", name:"Sort by", value:SwlPadQuestData.SORTS[SwlPadCfg.num("Quests.Sort")]});
        return out;
    }
    function menuPress(b:Number):Void {
        var a:Object = acts.current(); var q:Object = list.current().q; if (acts.move(b)) { sure.no(); redraw(); return; }
        if (b == SwlPadMenu.TRIANGLE || b == SwlPadMenu.SQUARE) { back(); return; }
        else if (b == SwlPadMenu.CROSS && a != undefined && !a.dim) {
            if (a.id == "map") { map(q); return; } if (a.media != undefined) { watch(a.media); return; }
            if (a.id == "sort") SwlPadCfg.change("Quests.Sort", String((SwlPadCfg.num("Quests.Sort") + 1) % 4));
            else if (a.id != "pause" || sure.yes("p" + q.id)) {
                asking = false; if (a.id == "pause") { QuestsBase.PauseQuest(q.id); SwlPadSound.play("done"); } else if (a.id == "share") { QuestsBase.ShareQuest(q.id); tell("Offered to your team."); SwlPadSound.play("done"); } else if (a.id == "look") { look = 0; still = 0; }
                else if (a.id == "shut") { var r:String = region; region = undefined; redraw(); select("r:" + r); }
            }
        }
        else if (b == SwlPadMenu.CROSS) SwlPadSound.play("refuse");
        redraw();
    }

    // ---- drawing ----
    function seen(q:Object):Number { return tab == DONE ? 99 : q.tier; }
    function rows():Array {
        var out:Array = []; var i:Number; var a:Array;
        if (tab == REPORTS) { a = SwlPadQuestData.reports(); for (i = 0; i < a.length; i++) out.push({id:a[i].id, name:a[i].name, pic:a[i].pic, report:a[i], colour:SwlPadArt.COIN, value:sent["r" + a[i].id] == undefined ? "" : "sent"}); return out; }
        if (tab != DONE) { a = SwlPadQuestData.list(tab == PAUSED, SwlPadCfg.num("Quests.Sort")); var now:Number = SwlPadQuestData.tracked(); for (i = 0; i < a.length; i++) out.push({id:a[i].id, name:a[i].name, pic:a[i].pic, badge:tab == PAUSED ? "Paused" : "", q:a[i], colour:a[i].colour, mark:tab == ACTIVE && a[i].id == now, value:a[i].area ? "" : a[i].tier + " / " + a[i].tiers}); return out; }
        if (regions == undefined) { regions = SwlPadQuestData.regions(); if (regions.length == 1) region = regions[0].name; }
        for (i = 0; i < regions.length; i++) {
            var r:Object = regions[i]; out.push({id:"r:" + r.name, name:r.name, region:r.name, colour:r.wait ? SwlPadArt.COIN : SwlPadArt.TEXT, value:String(r.quests.length)}); if (region != r.name) continue;
            if (!read(r)) { out.push({id:"wait", name:"Looking...", dim:true}); continue; }
            for (var n:Number = 0; n < r.list.length; n++) { var q:Object = r.list[n]; var s:Number = SwlPadQuestData.until(q.quest.m_CooldownExpireTime); out.push({id:r.name + ":" + q.id, name:q.name, pic:q.pic, badge:s > 0 ? "Cooldown" : "", q:q, colour:q.colour, value:s > 0 ? SwlPadQuestData.span(s) : q.quest.m_IsRepeatable ? "again" : ""}); }
        }
        return out;
    }
    function read(r:Object):Boolean { // names are looked up only for a region you open, a few of them in every frame; true when all are there
        if (r.list != undefined) return true; if (r.part == undefined) { r.part = []; if (held == undefined) held = list.current().id; } var t:Number = getTimer(); var k:Array = SwlPadQuestData.kinds(); while (r.part.length < r.quests.length && getTimer() - t < 4) r.part.push(SwlPadQuestData.entry(r.quests[r.part.length], r.part.length, k));
        if (r.part.length < r.quests.length) return false; r.list = r.part; if (!r.wait) r.list.sortOn("name", Array.CASEINSENSITIVE); return true;
    }
    function reading():Boolean { if (tab != DONE || region == undefined) return false; for (var i:Number = 0; i < regions.length; i++) if (regions[i].name == region) return regions[i].list == undefined; return false; }
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < 4; t++) SwlPadArt.lit(tabs[t], t == tab); var ready:Number = SwlPadQuestData.waiting(); tabs[REPORTS].t.text = "Reports" + (ready > 0 ? " (" + ready + ")" : "");
        for (var k:String in sent) if (getTimer() - sent[k] > 5000) { delete sent[k]; stale = true; } // still listed after that: Cross may try again
        list.set(rows()); if (held != undefined && !reading()) { select(held); held = undefined; list.draw(); } var e:Object = list.current(); var total:Number = 0; for (var i:Number = 0; i < regions.length; i++) if (!regions[i].wait) total += regions[i].quests.length;
        SwlPadArt.label(count, tab == DONE ? SwlPadQuestData.number(total) + " completed" : tab == REPORTS ? "" : list.items.length + (tab ? " paused" : " active") + "     Sorted by " + SwlPadQuestData.SORTS[SwlPadCfg.num("Quests.Sort")].toLowerCase());
        if (e.q != undefined) quest(e.q); else if (e.report != undefined) report(e.report); else blank(e);
        if (look >= Math.min(prizes.length, SLOTS)) look = -1; drawPrizes(); menu._visible = asking; if (asking) { acts.set(actions()); if (acts.current().id != "pause" || !sure.asks("p" + e.q.id)) sure.no(); var ask:Boolean = sure.key != ""; var tall:Number = Math.min(8, Math.max(1, acts.items.length)) * 29 + (ask ? 106 : 70); if (tall != paper.tall) { paper.tall = tall; SwlPadArt.wipe(paper); SwlPadArt.glass(paper, 0, 0, 440, tall, 6, 100); } SwlPadArt.short(title, e.q != undefined ? e.q.name : e.name != undefined ? e.name : "More"); menuHelp.mc._y = tall - 26; menuHelp.text = ask ? host.helpAsk("pause") : host.help(["Cross: choose"]); sure.mc._y = tall - 64; sure.show("Cross again: pause it. Whoever gave it keeps it for you"); } helpText(e);
    }
    function blank(e:Object):Void {
        prizes = []; look_("", "", 0, 0); name.textColor = SwlPadArt.TEXT; pay.text = meta.text = status.text = ""; if (e.region != undefined) { SwlPadArt.label(name, e.name); meta.textColor = SwlPadArt.SOFT; SwlPadArt.label(meta, e.value + (e.value == "1" ? " quest" : " quests")); fill([], e.id); return; }
        SwlPadArt.label(name, e != undefined ? e.name : ["No active quests", "No paused quests", "No completed quests", "No mission reports"][tab]); name.textColor = SwlPadArt.FAINT; if (e != undefined) { fill([], e.id); return; }
        fill([[["People and things with a mark on the map have quests for you.", "A quest you pause waits here until you go back to whoever gave it.", "What you have finished is listed here, by region.", SwlPadQuestData.waiting() > 0 ? "The game has a report it does not list yet. Its own window has it, see below." : "Finish a quest, and its report and rewards wait here."][tab], SwlPadArt.SOFT]], undefined);
    }
    function quest(q:Object):Void {
        name.textColor = SwlPadArt.TEXT; var d:Object = q.quest; var g:Array = tab == ACTIVE ? SwlPadQuestData.goals(q.id) : []; var l:Object = SwlPadQuestData.level(q.level); var bits:Array = [];
        look_(q.pic, tab == PAUSED ? "Paused" : tab == DONE && SwlPadQuestData.until(d.m_CooldownExpireTime) > 0 ? "Cooldown" : "", tab == DONE || q.area ? 0 : q.tier, q.tiers); SwlPadArt.label(name, q.name); var type:String = q.kind + (q.detail == "" ? "" : ", " + q.detail.toLowerCase()); meta.textColor = q.colour; SwlPadArt.label(meta, type + (l == undefined ? "" : "     " + l.text) + (q.night ? "     Nightmare" : "")); if (l != undefined) tint(meta, type.length, type.length + 5 + l.text.length, l.colour); if (q.night) tint(meta, meta.text.length - 9, meta.text.length, SwlPadArt.BAD);
        if (tab == ACTIVE && list.current().mark) { var far:String = SwlPadQuestData.distanceText(); bits.push(far == "" ? "Tracked" : "Tracked, " + far); } var left:String = tab == ACTIVE ? SwlPadQuestData.timeLeft(d, g) : ""; if (left != "") bits.push(left + " left");
        if (tab == DONE) bits.push(SwlPadQuestData.again(d)); else if (d.m_IsRepeatable) bits.push("Repeatable"); if (q.map) bits.push("On this map"); SwlPadArt.label(status, bits.join("     "));
        // rewards; for story quests the numbers belong to the tier, so the game's journal leaves them out as well
        var story:Boolean = q.kind == "Story"; pay.text = story ? "" : SwlPadQuestData.money(d.m_Xp, d.m_Cash); firstAt = story ? 0 : SwlPadQuestData.items(d.m_Rewards).length; prizes = story ? [] : SwlPadQuestData.items(d.m_Rewards).concat(SwlPadQuestData.items(d.m_OptionalRewards));
        var s:Array = []; var now:Number = tab == DONE ? 0 : q.tier; var i:Number; var media:Array = SwlPadQuestData.media(d, seen(q));
        if (now > 0) { if (!q.area && q.tiers > 1) s.push(["Tier " + now + " of " + q.tiers + ", you are here\n", SwlPadArt.TEXT]); var td:String = SwlPadGuide.quest(SwlPadQuestData.plain(d.m_CurrentTask.m_TierDesc)); if (td != "") s.push([td + "\n", SwlPadArt.SOFT]); }
        if (now > 0 && media[media.length - 1].tier == now) s.push([{l:"A picture shows more about this step", p:"A recording belongs to this step", f:"A film shows more about this step"}[media[media.length - 1].what] + "\n", SwlPadArt.GOLD]);
        for (i = 0; i < g.length; i++) { var end:Number = g[i].done ? 0 : SwlPadQuestData.until(g[i].end); s.push([(g[i].done ? "Done:  " : "-  ") + SwlPadQuestData.goalText(g[i]) + "\n", g[i].done ? SwlPadArt.FAINT : SwlPadArt.COIN]); }
        var about:String = SwlPadGuide.quest(SwlPadQuestData.plain(d.m_MissionDesc)); if (about != "") s.push([(s.length ? "\n" : "") + "About\n", SwlPadArt.TEXT], [about + "\n", SwlPadArt.SOFT]);
        for (i = (now > 0 ? now - 1 : d.m_Tiers.length); i > 0; i--) { var td2:String = SwlPadGuide.quest(SwlPadQuestData.plain(d.m_Tiers[i - 1].m_TierDesc)); if (td2 != "") s.push(["\nTier " + i + (now > 0 ? ", done" : "") + "\n", SwlPadArt.TEXT], [td2 + "\n", SwlPadArt.FAINT]); }
        if (tab == DONE) { var end2:String = SwlPadQuestData.plain(d.m_SolvedText); if (end2 != "") s.push(["\nReport\n", SwlPadArt.TEXT], [end2 + "\n", SwlPadArt.SOFT]); }
        if (media.length > 1) s.push(["\n" + media.length + " pictures or recordings so far, all of them under More\n", SwlPadArt.FAINT]); fill(s, list.current().id);
    }
    function report(r:Object):Void {
        look_(r.pic, "Checked", 0, 0); SwlPadArt.label(name, r.name); name.textColor = SwlPadArt.TEXT; meta.textColor = SwlPadArt.COIN; SwlPadArt.label(meta, "Mission report"); prizes = r.items.concat(r.first); firstAt = r.items.length; pay.text = SwlPadQuestData.money(r.xp, r.cash);
        SwlPadArt.label(status, sent["r" + r.id] != undefined ? "Waiting for the game..." : "Ready to hand in"); fill(r.text == "" ? [] : [[r.text, SwlPadArt.SOFT]], r.id);
    }
    function look_(what:String, badge:String, at:Number, all:Number):Void { // the quest's icon beside its name, and how far along its tiers it is
        if (picked != what + badge) { picked = what + badge; var w:Number = SwlPadIcon.quest(pic, "i", what, badge, 0, 0, 54); name._x = meta._x = status._x = w ? X + w + 12 : X; name._width = meta._width = X + TW - name._x; }
        if (tiered == at + "/" + all) return; tiered = at + "/" + all; SwlPadArt.wipe(tier); if (tier.t == undefined) SwlPadArt.text(tier, "t", X + TW - 160, 115, 160, 13, "right", false, SwlPadArt.SOFT); SwlPadArt.label(tier.t, at > 0 && all > 1 ? "Tier " + at + " of " + all : ""); if (!(at > 0 && all > 1)) return;
        var each:Number = Math.min(26, 160 / all); for (var i:Number = 0; i < all; i++) SwlPadArt.box(tier, X + TW - (all - i) * each + 3, 137, each - 3, 5, 0, i + 1 < at ? SwlPadArt.FAINT : i + 1 == at ? SwlPadArt.TEXT : SwlPadArt.KEY, 100);
    }
    function tint(t:TextField, a:Number, b:Number, col:Number):Void { var f:TextFormat = new TextFormat(); f.color = col; if (b > a) t.setTextFormat(a, b, f); }
    function fill(s:Array, id):Void { // coloured pieces of text; keeps your place while the same quest is only updated
        var txt:String = ""; for (var i:Number = 0; i < s.length; i++) txt += s[i][0]; var bottom:Number = prizes.length ? 428 : pay.text != "" ? 486 : 512; var tall:Number = bottom - body._y; if (lineH > 8) tall = Math.floor((tall - 5) / lineH) * lineH + 5; /* whole lines only */ if (Math.abs(body._height - tall) > 1) body._height = tall;
        if (txt != shownText || id != shownId) { var at:Number = id == shownId ? body.scroll : 1; shownText = txt; shownId = id; body.text = txt; var p:Number = 0; for (var j:Number = 0; j < s.length; j++) { tint(body, p, p + s[j][0].length, s[j][1]); p += s[j][0].length; } body.scroll = at; }
        moveBar();
    }
    function roll(d:Number):Boolean { if (asking || !SwlPadScroll.field(body, d)) return false; moveBar(); return true; }
    function moveBar():Void { var n:Number = body.maxscroll; var see:Number = body.bottomScroll - body.scroll + 1; SwlPadArt.slide(bar, body.scroll - 1, see, n > 1 ? n + see - 1 : see, body._height); }
    function drawPrizes():Void {
        var n:Number = prizes.length; pay.mc._y = n ? 434 : 494; prize._visible = n > 0;
        for (var c:Number = 0; c < SLOTS; c++) {
            var k:Object = cells[c]; var it:Object = prizes[c]; k.mc._visible = it != undefined; if (it == undefined) continue; k.item(host, it); k.pick._visible = c == look;
        }
        var i:Object = prizes[look >= 0 ? look : 0]; SwlPadArt.label(prize, look < 0 && n > 1 ? n + " items" + (n > SLOTS ? ", the first " + SLOTS + " shown" : "") : ((look < 0 ? 0 : look) >= firstAt ? "First time: " : "") + i.m_Name + (i.m_StackSize > 1 ? "  x" + i.m_StackSize : "")); prize.textColor = look < 0 && n > 1 ? SwlPadArt.SOFT : colour(i);
    }
    static function colour(it:Object):Number { var c:Number = _global.com.Utils.Colors.GetItemRarityColor(it.m_Rarity); return c == undefined ? SwlPadArt.TEXT : c; }
    function helpText(e:Object):Void {
        news.text = said; news.textColor = bad ? SwlPadArt.BAD : SwlPadArt.GOOD; if (asking) { help.text = ""; return; } var a:Array = []; // the menu brings its own hint
        if (look >= 0) a = ["Left / Right: next item"];
        else {
            if (tab == REPORTS) { if (e != undefined) { a.push("Cross: hand in and collect"); if (prizes.length) a.push("Square: look at the items"); } if (SwlPadQuestData.waiting() > 0) a.push("R3: the game's window"); }
            else if (e.region != undefined) a.push(region == e.region ? "Cross: fold up" : "Cross: unfold"); else if (e != undefined) { if (tab == ACTIVE && !e.q.area && !e.mark) a.push("Cross: track"); }
            if (tab != REPORTS && e.q != undefined) { var m:Object = SwlPadQuestData.newest(e.q.quest, seen(e.q)); if (m != undefined) a.push("Triangle: " + m.label.toLowerCase()); }
            if (tab != REPORTS) a.push("Square: more"); if (body.maxscroll > 1) a.push("Right stick: scroll");
        }
        help.text = host.help(a);
    }

    // The game's own tooltip for a reward, once the selection rests for a moment.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var it:Object = prizes[look]; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || it.m_ACGItem == undefined) return;
        var d:Object = T.TooltipDataProvider.GetACGItemTooltip(it.m_ACGItem, it.m_Rank); if (d == undefined) return; hideTip(); tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(cells[look].mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        still++; if (still == 9 && look >= 0) showTip(); moveBar();
        if (stale) { stale = false; if (tab == DONE) regions = undefined; redraw(); } else if (host.tick % 30 == 0 || reading()) redraw();
        if (handed && tab == REPORTS && !list.items.length) finish();
    }
}
