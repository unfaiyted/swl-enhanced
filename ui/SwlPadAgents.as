// Agents: what is under way and what to collect, new missions with the agent that fits best, and the agents themselves. Sending an agent asks first; one press collects one mission.
import com.GameInterface.AgentSystem;
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase;
class SwlPadAgents {
    static var W:Number = 880; static var H:Number = 556; static var LW:Number = 500; static var TOP:Number = 82; static var UNDER:Number = 114; // where rows begin, and where they do below a line of their own
    static var WORK:Number = 0; static var NEW:Number = 1; static var PEOPLE:Number = 2; static var TABS:Array = ["Missions", "New missions", "Your agents"]; static var SORTS:Array = ["level", "name"]; static var L2:Number = 16; static var R2:Number = 17; static var CARDS:Number = 5; static var ROWS:Number = 8; static var WAIT:Number = 4000; // ms the game gets to do what was asked
    static var VAR:String = "agentSystem_window"; var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var mode:String; var tabs:Array; var stars:MovieClip; var chips:Array; var star:Number; var line:SwlPadHint; var purse:SwlPadHint; var cards:Array; var rows:Array; var list:SwlPadList; var thumb:MovieClip; var pane:MovieClip; var card:SwlPadAgentsView; var info:SwlPadHint; var help:SwlPadHint;
    var work:Object; var fresh:Object; var fit:Object; var crew:Object; var target:Object; var who:Number; var asked:Object; var said:String; var saidAt:Number; var bad:Boolean; var past:Object; var sort:Number; var dirty:Boolean; var tip:Object; var still:Number; var sure:SwlPadSure; var read:Number;
    var seen:Boolean; var given:Number; var cameAt:Number; var calls:Number; var aimed:Boolean; var backAt:Number; var shownAt:Number; // the game's own window, which ours replaces: is it there, when R3 asked for it, since when, how often we asked for ours, did the player aim before

    function SwlPadAgents(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = WORK; mode = ""; star = 1; asked = {}; said = ""; saidAt = still = sort = read = 0; dirty = true; mc._visible = false; work = view(CARDS); fresh = view(CARDS); fit = view(ROWS); crew = view(ROWS); listen(true); seen = aimed = false; given = cameAt = calls = backAt = shownAt = 0; SwlPadRota.add(b, "agentclock", this, true, "finds");
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; var i:Number;
        SwlPadArt.panel(mc, W, H, "Agents"); purse = new SwlPadHint(mc, "purse", 330, 14, W - 354, 14, "right", false, SwlPadArt.TEXT); tabs = SwlPadArt.strip(mc, "tab", 22, 44, W - 44, 5, TABS); for (i = 0; i < 3; i++) SwlPadHub.badge(tabs[i], 240, 5);
        pane = SwlPadArt.clip(mc, "pane"); SwlPadArt.group(pane, 22 + LW + 16, TOP - 2, W - LW - 60, 412);
        line = new SwlPadHint(mc, "line", 26, TOP + 4, LW - 8, 14, "left", false, SwlPadArt.SOFT); stars = SwlPadArt.clip(mc, "stars"); chips = SwlPadArt.strip(stars, "s", 22, TOP, LW, 4, ["1", "2", "3", "4", "5", "Special"], "D-pad left", "D-pad right"); for (i = 0; i < 5; i++) { var g:MovieClip = SwlPadArt.clip(chips[i], "star"); SwlPadPets.star(g, 48, 13, 6); chips[i].t._x = -8; }
        cards = []; rows = []; card = new SwlPadAgentsView(mc, b, 22 + LW + 27, TOP + 7, W - LW - 82); for (i = 0; i < CARDS; i++) cards.push(card.mission(mc, "card" + i, 22, TOP + i * 75, LW)); for (i = 0; i < ROWS; i++) rows.push(card.agent(mc, "row" + i, 22, UNDER + i * 46.5, LW));
        list = new SwlPadList(mc, "list", b, 22, UNDER, LW, 10, 36, 190, 14); thumb = SwlPadArt.scroller(mc, "thumb", 22 + LW + 5, TOP, 100);
        info = new SwlPadHint(mc, "info", 24, H - 57, W - 48, 14, "center", false, SwlPadArt.COIN); sure = new SwlPadSure(mc, "ask", 22, H - 61, W - 44); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function listen(v:Boolean):Void { var s:Array = [AgentSystem.SignalActiveMissionsUpdated, AgentSystem.SignalMissionCompleted, AgentSystem.SignalAvailableMissionsUpdated, AgentSystem.SignalAgentStatusUpdated, AgentSystem.SignalPassiveChanged]; for (var i:Number = 0; i < s.length; i++) if (v) s[i].Connect(news, this); else s[i].Disconnect(news, this); }
    function stop():Void { SwlPadRota.end(this); hideTip(); listen(false); }
    function news():Void { dirty = true; SwlPadAgentsData.counted = undefined; } // the game may say it many times at once: read again with the next picture

    // ---- lists that keep their place ----
    static function view(rows:Number):Object { return {items:[], sel:0, top:0, rows:rows}; }
    static function hold(v:Object, a:Array):Void { var keep = v.items[v.sel].id; v.items = a; if (keep != undefined && a[v.sel].id != keep) for (var i:Number = 0; i < a.length; i++) if (a[i].id == keep) { v.sel = i; break; } if (v.sel >= a.length) v.sel = Math.max(0, a.length - 1); }
    static function move(v:Object, b:Number):Void { var n:Number = v.items.length; if (!n) return; if (b == SwlPadMenu.UP) v.sel = (v.sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) v.sel = (v.sel + 1) % n; else if (b == SwlPadMenu.LEFT) v.sel = Math.max(0, v.sel - v.rows); else if (b == SwlPadMenu.RIGHT) v.sel = Math.min(n - 1, v.sel + v.rows); }
    static function now(v:Object):Object { return v.items[v.sel]; }

    // ---- coming and going ----
    function show(v:Boolean):Void {
        if (v == open) return; if (v && SwlPadCfg.num("Settings.OurAgents") == 0) { host.showScreen(0); SwlPadCfg.tap("P"); return; } if (v && !made) make(); open = v; mc._visible = v; hideTip(); asked = {}; said = ""; sure.no(); past = undefined; if (!v) return;
        shownAt = getTimer(); if (DistributedValue.GetDValue(VAR, false) == true) { if (!seen) aimed = shownAt - SwlPadRota.aimAt < 1500; /* else it is from another time */ backAt = shownAt + 250; DistributedValue.SetDValue(VAR, false); } tab = WORK; mode = ""; work = view(CARDS); dirty = true; SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); redraw();
    }
    function rests():Boolean { return !seen && !(given > 0) && !(backAt > 0); }
    function finds():Void { // see SwlPadRota. After a new contract, from its menu and with its key the game opens its own window: ours comes instead, on the active missions
        var n:Number = getTimer(); if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        var on_:Boolean = DistributedValue.GetDValue(VAR, false) == true; if (!on_ && (seen || n - given > 4000)) given = 0; if (!on_ || _root["agentsystem"] == undefined) { seen = false; return; } /* a scene and the dressing room take it away for a while: then on_ stays, and so does what R3 asked for */ var fresh:Boolean = !seen; if (fresh) { seen = true; cameAt = n; calls = 0; aimed = n - SwlPadRota.aimAt < 1500; } if (given > 0 || SwlPadCfg.num("Settings.OurAgents") == 0) return;
        if (open) { var again:Boolean = cameAt - shownAt > 500; backAt = n + 250; DistributedValue.SetDValue(VAR, false); if (again) { host.showScreen(0); SwlPadCfg.tap("NONE"); } return; } // its key again while ours is up means close
        if (host.shown == 10 || host.shown == 14 || host.shown == 21 || calls > 2 || (calls > 0 && n - cameAt < 3000)) return; calls++; cameAt = n; if (calls == 1) SwlPadBar.say("agents: the game opened its window, ours comes instead"); host.request(19); // again if the DLL missed it
    }
    function original():Void { given = getTimer(); backAt = 0; /* no aiming while theirs needs the pointer */ host.showScreen(0); DistributedValue.SetDValue(VAR, true); SwlPadCfg.tap("NONE"); }
    function sound(s:String):Void { SwlPadSound.game(host.character, "agent_system_" + s); }

    // ---- controller ----
    function deep():Boolean { return sure.key != "" || mode != ""; }
    function back():Void { said = ""; still = 0; hideTip(); if (sure.key != "") sure.no(); else if (mode == "gear") options(); else mode = ""; redraw(); }
    function asks():String { // what Cross would do that needs a second press, as the key of its question: it is void as soon as this changes
        if (tab == NEW && mode == "send") { var p:Object = now(fit); var o:Object = SwlPadAgentsData.override(target.m, p.id); return p == undefined || asked[target.id] != undefined || SwlPadAgentsData.refusal(target, p, o) != "" ? "" : "send" + target.id + ":" + p.id + ":" + SwlPadAgentsData.price(target.m, o).join(",") + ":" + p.chance; }
        var e:Object = list.current(); return tab == PEOPLE && mode == "gear" && e.it != undefined ? "wear" + who + ":" + e.id + ":" + sign(e.it) : "";
    }
    function press(b:Number):Void {
        said = ""; still = 0; hideTip(); if (b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE) sure.no(); var old:Object = past; past = undefined;
        if (b == 7) { original(); return; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { tab = (tab + (b == SwlPadMenu.L1 ? 2 : 1)) % 3; mode = ""; }
        else if (b == SwlPadMenu.SQUARE) { if (deep()) back(); }
        else if (!SwlPadAgentsData.open()) { }
        else if (tab == WORK) { if (b != SwlPadMenu.CROSS) move(work, b); else if (old == undefined || now(work).state != SwlPadAgentsData.FREE) begin(now(work)); }
        else if (tab == NEW) { if (mode == "send") { if (b == SwlPadMenu.CROSS) send(now(fit)); else move(fit, b); } else offers(b); }
        else if (mode == "") { if (b == L2 || b == R2) { sort = (sort + (b == L2 ? 4 : 1)) % 5; crew = view(ROWS); } else if (b == SwlPadMenu.CROSS) { if (now(crew) != undefined) { who = now(crew).id; options(); } } else move(crew, b); }
        else if (b == SwlPadMenu.CROSS) { fillList(); if (mode == "agent") choose(list.current()); else wear(list.current()); } else list.move(b);
        redraw();
    }
    function offers(b:Number):Void {
        var a:Array = SwlPadAgentsData.stars(); var at:Number = 0; for (var i:Number = 0; i < a.length; i++) if (a[i] == star) at = i;
        if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { star = a[(at + a.length + (b == SwlPadMenu.LEFT ? -1 : 1)) % a.length]; fresh = view(CARDS); } else if (b != SwlPadMenu.CROSS) move(fresh, b);
        else if (now(fresh).state == SwlPadAgentsData.OFFER) { target = now(fresh); mode = "send"; fit = view(ROWS); dirty = true; }
    }
    function begin(e:Object):Void { // Cross on one of the places
        var D:Object = SwlPadAgentsData; if (e.state == D.FREE) { tab = NEW; mode = ""; return; } if (e.state == D.GOING) { tell("Still under way: " + SwlPadAgentsView.time(e.end), true); return; } if (e.state != D.DONE || asked[e.id] != undefined) return;
        var r:Object = D.report(e); if (r == undefined) { tell("The report has not come yet. Try again in a moment.", true); return; } // never collect what cannot be shown
        ask(e.id, function():Boolean { return AgentSystem.IsMissionActive(e.no) != true; }, "Collected: " + e.name, "The game did not hand it over. Is there room in your bag?", r); sound("open_completed_mission"); AgentSystem.AcceptMissionReward(e.no);
    }
    function send(p:Object):Void {
        var e:Object = target; if (p == undefined || asked[e.id] != undefined) return; var no:String = SwlPadAgentsData.refusal(e, p, SwlPadAgentsData.override(e.m, p.id)); if (no != "") { sure.no(); tell(no, true); return; } if (!sure.yes(asks())) return;
        ask(e.id, function():Boolean { return AgentSystem.IsMissionActive(e.no) == true; }, p.name + " is on the way.", "The game did not start this mission."); sound("assign_agent"); AgentSystem.StartMission(e.no, p.id);
    }
    function ask(k:String, test:Function, good:String, no:String, report:Object):Void { asked[k] = {at:getTimer(), test:test, good:good, no:no, report:report}; }
    function tell(s:String, no:Boolean):Void { said = s; bad = no == true; saidAt = getTimer(); if (bad) SwlPadSound.play("refuse"); }
    function check():Void { // the game answers nothing, so look what has become of it
        for (var k:String in asked) { var a:Object = asked[k]; var ok:Boolean = a.test(); if (!ok && getTimer() - a.at < WAIT) continue; delete asked[k]; SwlPadAgentsData.reset(); dirty = true; tell(ok ? a.good : a.no, !ok); if (!ok) { SwlPadBar.say("agents: nothing came of " + k); continue; }
            if (a.report != undefined && tab == WORK) { var next:Array = SwlPadAgentsData.running(); work = view(CARDS); hold(work, next); if (next[0].state != SwlPadAgentsData.DONE) past = a.report; } // on to the next one; the last report stays until a button is pressed
            if (mode == "send" && k == target.id) { mode = ""; if (SwlPadAgentsData.free() < 1) { tab = WORK; work = view(CARDS); } } if (mode == "gear" && k == "gear") options(); }
        if (said != "" && getTimer() - saidAt > 6000) said = "";
    }

    // ---- what an agent wears and lends ----
    function fillList():Void {
        var D:Object = SwlPadAgentsData; var o:Array = []; var g:Object = D.gearOf(who); if (mode == "gear") { if (g != undefined) o.push({id:"off", name:"Take off: " + g.m_Name, off:true}); o = o.concat(D.gear()); list.set(o); return; }
        o.push({id:"gear", name:"Equipment", value:g == undefined ? "nothing" : g.m_Name, vcolour:g == undefined ? SwlPadArt.FAINT : SwlPadQuests.colour(g)}); for (var i:Number = 0; i < 3; i++) { var a:Object = D.ability(i); var mine:Boolean = a.agent.m_AgentId == who; o.push({id:"a" + i, at:i, name:"Ability, place " + (i + 1), dim:!a.open, open:a.open, mine:mine, mark:mine, value:!a.open ? "not open yet" : a.agent == undefined ? "empty" : mine ? "from this agent" : "from " + a.agent.m_Name, vcolour:mine ? SwlPadArt.COIN : SwlPadArt.FAINT}); } list.set(o);
    }
    function options():Void { mode = "agent"; list.items = []; list.sel = list.top = 0; } // from the top: a place kept from the list of gear would be another choice here
    function away():Boolean { if (!AgentSystem.IsAgentOnMission(who)) return false; tell("Not while this agent is on a mission.", true); return true; }
    function choose(e:Object):Void {
        if (e.id == "gear") { mode = "gear"; list.items = []; list.sel = list.top = 0; return; } if (e.open != true || asked[e.id] != undefined) { if (e.open != true) tell("This place is not open to you yet.", true); return; } var at:Number = e.at; var id:Number = who; var p:Object = SwlPadAgentsData.find(id);
        if (e.mine) { ask(e.id, function():Boolean { return !(AgentSystem.GetPassiveInSlot(at) > 0); }, "Taken out of place " + (at + 1) + ".", "The game did not take it out."); AgentSystem.UnequipPassive(at); return; }
        ask(e.id, function():Boolean { return AgentSystem.GetPassiveInSlot(at) > 0 && AgentSystem.GetAgentForPassiveSlot(at).m_AgentId == id; }, p.name + " lends you this ability now.", "The game did not put it there."); AgentSystem.EquipPassive(id, at);
    }
    static function sign(it:Object):String { return it == undefined ? "" : it.m_ACGItem.m_TemplateID0 + "|" + it.m_Name + "|" + it.m_Rank; }
    function wear(e:Object):Void {
        if (e == undefined || asked.gear != undefined || away()) return; var id:Number = who; var before:Object = SwlPadAgentsData.gearOf(id);
        if (e.off) {
            var s:Object = SwlPadAgentsData.store(); var to:Number = s.GetFirstFreeItemSlot(); if (!(to > -1)) { tell("The agents' bag is full. Make some room in the game's own window.", true); return; }
            ask("gear", function():Boolean { return SwlPadAgentsData.gearOf(id) == undefined; }, "Taken off.", "The game did not take it off."); AgentSystem.UnequipItemOnAgent(id, s.GetInventoryID(), to); return;
        }
        var it:Object = e.inv.GetItemAt(e.at); if (sign(it) != sign(e.it)) { tell("That has moved. Choose it again.", true); return; } if (sign(it) == sign(before)) { tell("This agent wears the same already.", true); return; }
        if (it.m_IsBoundToPlayer == false && !sure.yes(asks())) return; // the game's data does not say whether it will
        ask("gear", function():Boolean { return SwlPadAgents.sign(SwlPadAgentsData.gearOf(id)) == SwlPadAgents.sign(it); }, "Put on: " + e.name, "The game did not put it on."); AgentSystem.EquipItemOnAgent(e.inv.GetInventoryID(), e.at, id);
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; check(); var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; if (dirty || (!(D.mine.length > 0) && getTimer() - read > 1000) || getTimer() - read > 15000) { dirty = false; read = getTimer(); D.reset(); } var i:Number; var ok:Boolean = D.open(); var n:Number = ok ? D.waiting() : 0;
        for (i = 0; i < 3; i++) { SwlPadArt.lit(tabs[i], i == tab); SwlPadHub.mark(tabs[i], i == WORK ? n : 0); } var c:Array = [D.have(0), D.have(1), D.have(2)]; var o:Array = []; for (i = 0; i < 3; i++) o.push(SwlPadIcon.coin(D.COINS[i][2]) + " " + SwlPadQuestData.number(c[i])); purse.text = ok ? o.join("     ") : "";
        var mission:Boolean = ok && (tab == WORK || (tab == NEW && mode == "")); var people:Boolean = ok && (tab == PEOPLE && mode == "" || tab == NEW && mode == "send"); for (i = 0; i < CARDS; i++) cards[i].mc._visible = false; for (i = 0; i < ROWS; i++) rows[i].mc._visible = false; list.mc._visible = ok && tab == PEOPLE && mode != ""; stars._visible = ok && tab == NEW && mode == ""; line.text = ""; thumb._visible = false; if (sure.key != "" && !sure.asks(asks())) sure.no();
        if (!ok) { say("Agents are not open to you yet", "They come with the story. The game tells you when it is time.", []); }
        else if (mission) missions(); else if (people) agents(); else details();
        var bare:Boolean = !ok || mission && !(tab == WORK ? work : fresh).items.length || people && !(tab == NEW ? fit : crew).items.length; card.mc._x = bare ? (W - card.w) / 2 : 22 + LW + 27; card.mc._y = TOP + (bare ? 130 : 7); pane._visible = !bare; // nothing on the left: say so in the middle
        if (sure.key != "") { sure.show(mode == "gear" ? "Cross again: put on " + list.current().name + ". This may bind it to you." : "Cross again: send " + now(fit).name + costs()); help.text = host.helpAsk(mode == "gear" ? "put it on" : "send"); } info.visible = sure.key == ""; info.text = said; info.textColor = bad ? SwlPadArt.BAD : SwlPadArt.GOOD;
    }
    function costs():String { var D:Object = SwlPadAgentsData; var c:String = D.coins(D.price(target.m, D.override(target.m, now(fit).id))); return (c == "" ? "" : " for " + c) + ". The chance is " + now(fit).chance + "%."; }
    function say(t:String, s:String, h:Array):Void { card.draw(0, "", {title:t, colour:SwlPadArt.SOFT, sub:"", parts:[["a", s, 5]]}); help.text = host.help(h); }
    function bar(v:Object, top:Number, pitch:Number):Void { if (v.sel < v.top) v.top = v.sel; if (v.sel >= v.top + v.rows) v.top = v.sel - v.rows + 1; var n:Number = v.items.length; v.top = Math.max(0, Math.min(v.top, n - v.rows)); thumb._y = top; SwlPadArt.slide(thumb, v.top, v.rows, n, v.rows * pitch - 5); }
    static function hue(m:Object):Number { return m.m_Rarity == SwlPadAgentsData.URGENT ? 0xC77DFF : m.m_Rarity == SwlPadAgentsData.RARE ? 0x4FA8FF : 0x75849A; }
    static function kind(m:Object):String { return m.m_Rarity == SwlPadAgentsData.URGENT ? SwlPadAgentsView.paint(0xC77DFF, "Urgent") + "     " : m.m_Rarity == SwlPadAgentsData.RARE ? SwlPadAgentsView.paint(0x4FA8FF, "Rare") + "     " : ""; }
    static function level(m:Object):String { return m.m_StarRating > 5 ? "Special" : m.m_StarRating + (m.m_StarRating == 1 ? " star" : " stars"); }
    static function chanceHue(n:Number):Number { return n >= 75 ? SwlPadArt.GOOD : n >= SwlPadAgentsData.LEAST ? SwlPadArt.COIN : SwlPadArt.BAD; }
    static function xp(n:Number):String { return n > 0 ? SwlPadQuestData.number(n) + " " + (SwlPadIcon.ok("Icon_XP") ? "{Icon_XP}" : "XP") : ""; }
    static function lasts(m:Object, o:Object):String { var s:Number = SwlPadAgentsData.changed(o, m, "m_ActiveDuration"); return SwlPadAgentsData.clock() + (s > 0 ? SwlPadQuestData.span(s) : "?"); }
    static function bonusLine(m:Object, p:Object):String { // the traits that earn more; lit are those he has
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var w:Array = D.wants(m); if (!w.length) return ""; var o:Array = []; for (var i:Number = 0; i < w.length; i++) { var has:Boolean = p == undefined || D.knows(p, w[i]); var pic:String = D.traitPic(w[i]); var word:String = D.trait(w[i]); o.push((pic == word ? "" : pic + " ") + V.paint(p == undefined ? SwlPadArt.TEXT : has ? SwlPadArt.GOOD : SwlPadArt.FAINT, word)); } return o.slice(0, 2).join("    ") + (o.length > 2 ? "\n" + o.slice(2).join("    ") : "");
    }

    function missions():Void {
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var v:Object = tab == WORK ? work : fresh; var top:Number = tab == WORK ? TOP : UNDER; var i:Number; hold(v, tab == WORK ? D.running() : offersNow()); bar(v, top, 75);
        for (i = 0; i < CARDS; i++) { var e:Object = v.items[v.top + i]; var c:Object = cards[i]; c.mc._visible = e != undefined; if (e == undefined) continue; c.mc._y = top + i * 75; c.hot._visible = v.top + i == v.sel; one(c, e); if (c.hot._visible) c.plain.textColor = SwlPadArt.TEXT; }
        var x:Object = now(v); if (past != undefined) { told(past); help.text = host.help([x.state == D.FREE ? "Any button: go on" : "", "R3: the game's window"]); return; }
        var end:Array = [tab == NEW ? "Left / Right: stars" : "", "R3: the game's window"]; if (x == undefined) { say("No missions here right now", "It may still be loading, or new ones come later.", end); return; }
        if (x.state == D.DONE) { var r:Object = D.report(x); if (r == undefined) say(x.name, "The report has not come yet.", end); else told(r); help.text = host.help([r == undefined || asked[x.id] != undefined ? "" : "Cross: collect"].concat(end)); }
        else if (x.state == D.FREE) say("Room for a mission", D.free() == 1 ? "One more agent can go out." : D.free() + " more agents can go out.", ["Cross: choose a mission"].concat(end)); else if (x.state == D.MEMBERS) say("A place for members", "Members can have one more mission under way.", end); else if (x.state == D.LOCKED) say("Not open yet", "More places open as your agents gain experience.", end);
        else if (x.state == D.SOON) say("A new mission is on its way", "It comes in " + V.time(x.end) + ".", end); else { about(x); help.text = host.help([tab == NEW ? "Cross: choose an agent" : ""].concat(end)); }
    }
    function offersNow():Array {
        var D:Object = SwlPadAgentsData; var a:Array = D.stars(); var there:Boolean = false; var i:Number; for (i = 0; i < 6; i++) chips[i]._alpha = 30; for (i = 0; i < a.length; i++) { if (a[i] == star) there = true; chips[a[i] - 1]._alpha = 100; chips[a[i] - 1].t.textColor = D.urgent(a[i]) && a[i] != star ? 0xC77DFF : 0xFFFFFF; } if (!there) star = 1; for (i = 0; i < 6; i++) SwlPadArt.lit(chips[i], i + 1 == star); return D.offers(star);
    }
    function one(c:Object, e:Object):Void { // a row for a mission or its place
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var s:Number = e.state; var real:Boolean = s == D.DONE || s == D.GOING || s == D.OFFER; c.name._visible = real; c.a.visible = real; c.b.visible = s == D.OFFER; c.bar._visible = s == D.GOING; c.plain._visible = !real; c.big._visible = c.cap._visible = real; V.tint(c, real ? hue(e.m) : -1); c.mc._alpha = s == D.LOCKED || s == D.MEMBERS ? 60 : 100;
        card.show(c.face, s == D.OFFER ? 0 : e.agent.m_AgentId, e.agent.m_Name); if (s != D.OFFER) c.gift.mc._visible = false;
        if (!real) { c.plain.text = s == D.FREE ? "Free: choose a mission" : s == D.MEMBERS ? "One more place for members" : s == D.SOON ? "The next mission comes in " + V.time(e.end) : "Not open yet"; c.plain.textColor = s == D.FREE ? SwlPadArt.TEXT : SwlPadArt.FAINT; return; }
        if (c.said != e.name) { c.said = e.name; SwlPadDaily.cut(c.name, e.name); }
        if (s == D.OFFER) { var it:Array = D.items([e.m.m_TeaserReward > 0 ? e.m.m_TeaserReward : e.m.m_Rewards[0]]); card.fill(c.gift, it[0]); var n:Array = D.needs(e.m); var t:Array = [lasts(e.m)]; for (var i:Number = 0; i < 3; i++) if (n[i] > 0) t.push(D.statPic(i) + " " + n[i]); c.a.text = t.join("     "); c.b.text = coinsAnd(D.pay(e.m), e.m.m_XPReward); var top:Number = D.top(e.no); c.big.text = top == undefined ? "..." : top + "%"; c.big.textColor = top == undefined ? SwlPadArt.FAINT : chanceHue(top); c.cap.text = "best chance"; return; }
        c.a.text = e.agent.m_Name + (e.agent.m_Level > 0 ? "     level " + e.agent.m_Level : ""); if (s == D.DONE) { c.big.text = asked[e.id] != undefined ? "..." : "Done"; c.big.textColor = SwlPadArt.COIN; c.cap.text = "ready to collect"; return; }
        var left:Number = SwlPadQuestData.until(e.end); var o:Object = D.override(e.m, e.agent.m_AgentId); var all:Number = D.changed(o, e.m, "m_ActiveDuration"); c.full._xscale = 100 * Math.max(0, Math.min(1, all > 0 ? 1 - left / all : 0)); c.big.text = left > 0 ? SwlPadQuestData.span(left) : "soon"; c.big.textColor = SwlPadArt.TEXT; c.cap.text = "left";
    }
    static function coinsAnd(a:Array, n:Number):String { var s:String = SwlPadAgentsData.coins(a); var x:String = xp(n); return s + (s != "" && x != "" ? "    " : "") + x; }
    function about(e:Object):Void { // a mission by itself
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var going:Boolean = e.state == D.GOING; var o:Object = D.override(e.m, e.agent.m_AgentId); var n:Array = D.needs(e.m); var t:Array = []; for (var i:Number = 0; i < 3; i++) if (n[i] > 0) t.push(D.statPic(i) + " " + (D.statPic(i).charAt(0) == "{" ? D.stat(i) + " " : "") + V.paint(SwlPadArt.TEXT, String(n[i])));
        var w:String = bonusLine(e.m, going ? D.find(e.agent.m_AgentId) : undefined); var p:Array = [["a", SwlPadGuide.quest(SwlPadQuestData.plain(e.m.m_Description)), going ? 4 : 3]]; if (!going) { p.push(["h", t.length ? V.head("Needs") + "\n" + t.join("    ") : ""]); var c:String = D.coins(D.price(e.m)); p.push(["h", V.head("Costs") + "    " + (c == "" ? "nothing" : V.paint(SwlPadArt.TEXT, c))]); }
        p.push(["h", V.head("Rewards") + "\n" + V.paint(SwlPadArt.TEXT, coinsAnd(D.pay(e.m, o), D.changed(o, e.m, "m_XPReward")))], ["i", D.items(e.m.m_Rewards).slice(0, 4)]); if (w != "") p.push(["h", V.head("Bonus") + "    " + w], ["i", D.items(e.m.m_BonusRewards).slice(0, 2)]);
        var gone:Number = going ? 0 : SwlPadQuestData.until(AgentSystem.GetMissionRefreshTime(e.no)); card.draw(going ? e.agent.m_AgentId : 0, e.agent.m_Name, {title:e.name, sub:kind(e.m) + level(e.m) + "     " + (going ? "\n" + e.agent.m_Name + "\nback in " + V.time(e.end) : lasts(e.m) + (gone > 0 ? "     offered for " + SwlPadQuestData.span(gone) : "")), parts:p});
    }
    function told(r:Object):Void { // the report of a finished mission
        var V:Object = SwlPadAgentsView; var s:String = coinsAnd(r.coins, r.xp); card.draw(r.agent.m_AgentId, r.agent.m_Name, {title:r.name, sub:V.paint(r.best ? SwlPadArt.COIN : SwlPadArt.GOOD, r.word) + "\n" + r.agent.m_Name + (r.level > 0 ? ", level " + r.level : "") + (r.up ? "  " + V.paint(SwlPadArt.COIN, "level up!") : ""), parts:[["a", r.text, 4], ["a", r.more, 2], ["h", V.head("Rewards") + "\n" + V.paint(SwlPadArt.TEXT, s)], ["i", r.items.slice(0, r.bonus.length ? 4 : 6)], ["h", r.bonus.length ? V.head("Bonus rewards") : ""], ["i", r.bonus.slice(0, 2)]]});
    }

    function agents():Void {
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var sending:Boolean = tab == NEW; var v:Object = sending ? fit : crew; var i:Number; hold(v, sending ? D.fitting(target.m) : D.sorted(sort)); bar(v, UNDER, 46.5); var n:Array = sending ? D.needs(target.m) : [0, 0, 0];
        if (sending) { line.text = V.paint(SwlPadArt.TEXT, "Who goes?") + "     " + D.free() + " of " + D.total() + " places free"; } else line.text = v.items.length ? v.items.length + " of " + D.known() + " agents are yours     by " + (sort < 2 ? SORTS[sort] : D.stat(sort - 2)) : "";
        for (i = 0; i < ROWS; i++) {
            var p:Object = v.items[v.top + i]; var r:Object = rows[i]; r.mc._visible = p != undefined; if (p == undefined) continue; r.hot._visible = v.top + i == v.sel; var could:Boolean = !sending || (p.state == D.READY && p.chance >= D.LEAST); r.mc._alpha = could ? 100 : 55; card.show(r.face, p.id, p.name); if (r.said != p.name) { r.said = p.name; SwlPadDaily.cut(r.name, p.name); }
            var t:Array = []; var k:Number; for (k = 0; k < p.traits.length; k++) t.push(D.traitPic(p.traits[k].cat)); r.a.text = "Level " + p.level + "     " + t.join(" ") + (sending && p.bonus ? "   " + V.paint(SwlPadArt.COIN, "bonus") : ""); var s:Array = []; for (k = 0; k < 3; k++) if (!sending || n[k] > 0) s.push(D.statPic(k) + " " + V.paint(sending && !(p.stats[k] < n[k]) ? SwlPadArt.GOOD : SwlPadArt.TEXT, String(p.stats[k]))); r.b.text = s.join("   ");
            r.big.text = p.state == D.READY ? (sending ? p.chance + "%" : "") : p.end > 0 ? V.time(p.end) : ""; r.cap.text = p.state == D.READY ? "" : p.state == D.AWAY ? "away" : "hurt"; r.big._y = p.state == D.READY ? 8 : 0; r.big.textColor = p.state == D.READY ? chanceHue(p.chance) : p.state == D.AWAY ? SwlPadArt.FAINT : SwlPadArt.BAD; if (r.hot._visible && SwlPadList.weak(r.big.textColor)) r.big.textColor = SwlPadArt.TEXT;
        }
        var x:Object = now(v); var end:Array = [v.items.length > ROWS ? "Left / Right: scroll" : "", sending ? "" : "L2 / R2: sort", "R3: the game's window"]; if (x == undefined) { if (D.known()) say("You have no agents yet", "They come as dossiers, from missions and rewards.", end); else say("Waiting for the game...", "It has not sent the list of agents yet.", end); return; }
        if (sending) { goes(target, x); help.text = host.help([asked[target.id] == undefined && D.refusal(target, x, D.override(target.m, x.id)) == "" ? "Cross: send" : ""].concat(end)); } else { person(x); help.text = host.help(["Cross: equipment and ability"].concat(end)); }
    }
    function goes(e:Object, p:Object):Void { // this mission with this agent: what it takes, what it brings
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var o:Object = D.override(e.m, p.id); var n:Array = D.needs(e.m); var t:Array = []; var i:Number; for (i = 0; i < 3; i++) if (n[i] > 0) t.push(D.statPic(i) + " " + V.paint(p.stats[i] < n[i] ? SwlPadArt.BAD : SwlPadArt.GOOD, String(p.stats[i])) + " of " + n[i]);
        var c:Array = D.price(e.m, o); var pay:Array = []; for (i = 0; i < c.length; i++) if (c[i] > 0) pay.push(SwlPadIcon.coin(D.COINS[i][2]) + " " + V.paint(c[i] > D.have(i) ? SwlPadArt.BAD : SwlPadArt.TEXT, SwlPadQuestData.number(c[i]))); var w:String = bonusLine(e.m, p); var full:Boolean = D.bonus(e.m, p);
        card.draw(p.id, p.name, {title:e.name, big:p.chance + "%", bigColour:chanceHue(p.chance), sub:p.name + "\n" + lasts(e.m, o) + (p.state == D.AWAY ? "     " + V.paint(SwlPadArt.FAINT, "away now") : p.state == D.TIRED ? "     " + V.paint(SwlPadArt.BAD, "hurt, back in " + V.time(p.end)) : ""), parts:[["h", V.head("Sending costs") + "    " + (pay.length ? pay.join("    ") : "nothing")], ["h", t.length ? V.head("Has") + "    " + t.join("     ") : ""], ["h", V.head("Rewards") + "\n" + V.paint(SwlPadArt.TEXT, coinsAnd(D.pay(e.m, o), D.changed(o, e.m, "m_XPReward")))], ["i", D.items(e.m.m_Rewards).slice(0, 4)], ["h", w == "" ? "" : V.head("Bonus") + "    " + w + (full ? "    " + V.paint(SwlPadArt.COIN, "all there") : "")], ["i", w == "" ? [] : D.items(e.m.m_BonusRewards).slice(0, 2)]]});
    }
    function person(p:Object):Void {
        var D:Object = SwlPadAgentsData; var V:Object = SwlPadAgentsView; var i:Number; var s:Array = []; for (i = 0; i < 3; i++) s.push(D.statPic(i) + " " + (D.statPic(i).charAt(0) == "{" ? D.stat(i) + " " : "") + V.paint(p.stats[i] != p.own[i] ? SwlPadArt.GOOD : SwlPadArt.TEXT, String(p.stats[i])));
        var t:Array = []; for (i = 0; i < p.traits.length; i++) { var x:Object = p.traits[i]; var pic:String = D.traitPic(x.cat); var word:String = SwlPadQuestData.plain(AgentSystem.GetTraitName(x.no)); t.push((pic.charAt(0) == "{" ? pic + " " : "") + V.paint(x.gear ? SwlPadArt.GOOD : SwlPadArt.TEXT, D.trait(x.cat) + (word == "" ? "" : ": " + word)) + (x.gear ? " (gear)" : "")); }
        var a:Number = AgentSystem.GetAgentXPForLevel(p.level); var b:Number = AgentSystem.GetAgentXPForLevel(p.level + 1); var g:Object = p.g; var f:Array = []; var q:Array = [g.m_Profession, g.m_Species, g.m_Gender, g.m_Age]; for (i = 0; i < 4; i++) { var z:String = SwlPadQuestData.plain(String(q[i])); if (z != "") f.push(z); } var k:Object = D.talent(g); var it:Object = D.gearOf(p.id);
        card.draw(p.id, p.name, {title:p.name, sub:"Level " + p.level + (b > a && g.m_XP >= a && g.m_XP < b ? "     " + V.paint(SwlPadArt.FAINT, SwlPadQuestData.number(b - g.m_XP) + " XP to the next") : "") + "\n" + (p.state == D.AWAY ? V.paint(SwlPadArt.FAINT, "on a mission" + (p.end > 0 ? ", back in " + V.time(p.end) : "")) : p.state == D.TIRED ? V.paint(SwlPadArt.BAD, "hurt, back in " + V.time(p.end)) : V.paint(SwlPadArt.GOOD, "ready")) + (f.length ? "\n" + V.paint(SwlPadArt.FAINT, f.join(", ")) : ""),
            parts:[["h", s[0] + "    " + s[1] + "\n" + s[2]], ["h", t.join("\n")], ["h", k == undefined ? "" : V.head("Ability you can borrow:") + "  " + V.paint(SwlPadArt.TEXT, k.name)], ["a", k == undefined ? "" : k.text, 3], ["h", V.head("Equipment") + (it == undefined ? "    nothing" : "")], ["i", it == undefined ? [] : [it]], ["a", SwlPadQuestData.plain(g.m_Description), k == undefined ? 4 : 2]]});
    }
    function details():Void { // the list of what can be done with one agent, and his gear
        var D:Object = SwlPadAgentsData; var p:Object = D.find(who); if (p == undefined) { mode = ""; dirty = true; return; } fillList(); line.text = SwlPadAgentsView.paint(SwlPadArt.TEXT, p.name) + "     " + (mode == "gear" ? (list.items.length ? "what to wear" : "You have no equipment for agents") : "equipment, and the ability you borrow"); person(p); var e:Object = list.current();
        help.text = host.help([mode == "gear" ? (e == undefined ? "" : e.off ? "Cross: take off" : "Cross: put on") : e.id == "gear" ? "Cross: change" : e.open ? (e.mine ? "Cross: take out" : "Cross: put this agent's ability here") : "", "R3: the game's window"]);
    }

    // ---- the game's own tooltip for a piece of gear ----
    function showTip():Void { if (tab != PEOPLE || mode != "gear") return; var e:Object = list.current(); var T:Object = _global.com.GameInterface.Tooltip; if (e.inv == undefined || T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(e.inv.GetInventoryID(), e.at); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, W, H); }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        still++; if (still == 12) showTip(); if (host.tick % 12 == 0) redraw(); if (tab != NEW || mode != "" || host.tick % 3 || !SwlPadAgentsData.open()) return;
        for (var i:Number = 0; i < fresh.items.length; i++) { var e:Object = fresh.items[i]; if (e.state == SwlPadAgentsData.OFFER && SwlPadAgentsData.top(e.no) == undefined) { SwlPadAgentsData.rate(e.no); return; } }
    }
}
