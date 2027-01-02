// The game's windows that ask for something: the countdown before you leave, after dying, a resurrection offer, group finder, PvP and its score at the end, the reason for a vote to remove someone, a mission report. One press marks, the next answers; nothing is marked beforehand where the answer matters.
import com.GameInterface.Game.CharacterBase;
import com.GameInterface.Game.Character;
import com.GameInterface.QuestsBase;
import com.GameInterface.DistributedValue;
class SwlPadPrompt {
    var pop:SwlPadPopup; var kind:String; var w:Object; var sel:Number; var since:Number; var shownAt:Number; var did:Number; var hits:Number; var held:Boolean; var easy:Boolean; var mark:MovieClip; var drawn:String; var note:String; var noteAt:Number;
    function SwlPadPrompt(p:SwlPadPopup) { pop = p; easy = true; held = false; sel = -1; since = shownAt = did = noteAt = 0; note = drawn = ""; } // easy: only ever takes a few buttons

    static var GROUP:Array = [["ready", "groupfinderreadyprompt"], ["roles", "groupfinderroleselection"], ["pvp", "joinminigameprompt"], ["score", "pvpscoreboard"]];
    // ---- which window is up. After dying comes before everything else ----
    static function up(c:Object):Boolean { return c != undefined && c._parent != undefined && c._visible != false; }
    static var lent:Object; static var looked:Number = -9999;
    static function pausing():Object { // "Accepting this mission will pause ...": the client puts that window up itself, under a name we do not know, so it is known by its parts
        if (up(lent) && up(lent._parent)) return lent; lent = undefined; var n:Number = getTimer(); if (n - looked < (SwlPadRota.resting() ? 500 : 150)) return undefined; /* it goes through all windows: seldom while the client has opened none */ looked = n;
        for (var k:String in _root) { var f:Object = _root[k]["m_Window"]["form"]; if (f != undefined && f.m_RadioButtonsContainer != undefined && f.m_OKButton != undefined && f.m_RadioButtons.length > 0 && up(f)) { lent = f; return f; } } return undefined;
    }
    static function windows():Array {
        var o:Array = []; var q:Object = pausing(); if (q != undefined) o.push({k:"pause", w:q}); var d:Object = _root["deathwindowcontroller"]["m_CurrentWindow"]; if (up(d)) o.push({k:d._name == "i_BigWindow" ? "fallen" : "offer", w:d});
        var a:Array = GROUP; for (var i:Number = 0; i < a.length; i++) { var c:Object = _root[a[i][1]]["m_Window"]; if (up(c) && up(c.m_Content)) o.push({k:a[i][0], w:c.m_Content}); }
        var v:Object = _root["teamgui"]["m_VoteKickPrompt"]; if (up(v)) o.push({k:"kick", w:v});
        var g:Object = _root["agentunlock"]; if (up(g) && up(g.m_Window) && up(g.m_Window.m_Content)) o.push({k:"agent", w:g.m_Window.m_Content}); // a contract for an agent, used from the bags
        var l:Object = SwlPadLeave.window(); if (l != undefined && !SwlPadLeave.busy()) o.push({k:"leave", w:l}); // busy: about to be answered with the yes from our menu
        var r:Array = _root["missionrewardcontroller"]["m_RewardWindows"]; if (r.length > 0) { var t:Object = r[0]; for (var j:Number = 1; j < r.length; j++) if (r[j].getDepth() > t.getDepth()) t = r[j]; if (up(t) && up(t.GetContent())) o.push({k:"reward", w:t.GetContent()}); } // the one in front
        return o;
    }
    static function top():Object { // the first one we understand; they need a moment to build themselves
        var a:Array = windows(); for (var i:Number = 0; i < a.length; i++) { var w:Object = a[i].w; var c:Array = choices(a[i].k, w); var ok:Boolean = c.length > 0; for (var j:Number = 0; j < c.length; j++) if (c[j].b == undefined) ok = false; if (ok) return a[i];
            if (w.swlpadseen == undefined) w.swlpadseen = getTimer(); else if (!w.swlpadodd && getTimer() - w.swlpadseen > 1000) { w.swlpadodd = true; SwlPadBar.say("popup: the game's window (" + a[i].k + ") is not as expected, leaving it alone"); } }
        return undefined;
    }
    static function choices(k:String, w:Object):Array { // b: the button, do: what it is
        if (k == "fallen") return [{b:w.i_ReleaseButton, a:"release"}]; if (k == "offer") return [{b:w.i_YesButton, a:"release"}, {b:w.i_NoButton, a:"release"}];
        if (k == "ready") return [{b:w.m_AcceptButton, a:"AcceptClickHandler"}, {b:w.m_CancelButton, a:"CancelClickHandler"}];
        if (k == "roles") return [{b:w.m_TankRole, a:"role"}, {b:w.m_DPSRole, a:"role"}, {b:w.m_HealRole, a:"role"}, {b:w.m_AcceptButton, a:"AcceptClickHandler"}, {b:w.m_CancelButton, a:"CancelClickHandler"}];
        if (k == "kick") return [{b:w.m_OfflineButton, a:"one"}, {b:w.m_AFKButton, a:"one"}, {b:w.m_HarassmentButton, a:"one"}, {b:w.m_ConfirmButton, a:"ConfirmEventHandler"}, {b:w.m_CancelButton, a:"CancelEventHandler"}];
        if (k == "leave") return [{b:w.m_ExitButton, a:"SlotExit"}, {b:w.m_CancelButton, a:"SlotCancel"}];
        if (k == "pause") { var s:Array = []; if (w.m_RadioButtons.length > 1) for (var i:Number = 0; i < w.m_RadioButtons.length; i++) s.push({b:w.m_RadioButtons[i], a:"this"}); s.push({b:w.m_CancelButton, a:"no"}, {b:w.m_OKButton, a:"yes"}); return s; }
        if (k == "score") return [{b:w.m_Footer.m_CloseButton, a:"shut"}]; if (k == "reward") return [{b:w.m_CollectButton, a:"collect"}]; if (k == "agent") return [{b:w.m_ConfirmButton, a:"Confirm"}];
        var o:Array = []; var u:Object = w.m_UniformTypes; if (u != undefined) o.push({b:u.m_HighPoweredWeaponryRadioButton, a:"one"}, {b:u.m_ReinforcedArmorRadioButton, a:"one"}, {b:u.m_IntegratedAnimaConduitsRadioButton, a:"one"});
        o.push({b:w.m_JoinButton, a:"JoinEventHandler"}, {b:w.m_DeclineButton, a:"DeclineEventHandler"}); return o;
    }

    // ---- what SwlPadPopup asks ----
    function find():Boolean { if (SwlPadCfg.num("Settings.OurPopups") == 0) return false; var t:Object = top(); if (t == undefined) return false; kind = t.k; w = t.w; return true; }
    function alive():Boolean { return SwlPadCfg.num("Settings.OurPopups") != 0 && top().w == w; }
    function begin():Void {
        if (kind == "agent") fill(); since = pop.n; sel = -1; did = 0; note = drawn = ""; mark = undefined; if (w.swlpadlater) pop.later = true; held = pop.aimed && (kind == "ready" || kind == "roles" || kind == "pvp" || kind == "score"); // these take the aim away without giving it back
        SwlPadBar.say("popup: " + kind + " window, " + (pop.aimed ? "aiming before" : "pointer before") + ", " + (CharacterBase.IsInReticuleMode() ? "aiming" : "pointer") + " now" + (fight() ? ", in a fight" : ""));
    }
    function fill():Void { // the game forgets to show the agent if it hears who it is before the window has been built, and then its button would accept nobody
        var a:Object = _root["agentunlock"].m_AgentData; if (w.m_AgentData == undefined && a != undefined) { SwlPadBar.say("popup: agent, the window was empty, filled"); w.SetAgentData(a); }
    }
    static function dead():Boolean { return Character.GetClientCharacter().IsDead() == true; }
    function fight():Boolean { return kind != "fallen" && kind != "offer" && kind != "leave" && Character.GetClientCharacter().IsInCombat() == true; }
    function over():Boolean { return kind == "pause" || kind == "agent" || (dead() && (kind == "fallen" || kind == "offer")); } // may come up over another screen of ours
    function ready():Boolean { return wants() && (pop.mine || !fight()); }
    function wants():Boolean { return !(kind == "ready" && off(w.m_AcceptButton) && off(w.m_CancelButton)); } // answered: it stays up until the others have answered too
    function ours():Boolean { return false; }
    function bare():Boolean { return kind == "leave"; } // no line below it: the pictures on its two buttons say it all
    function shown():Void { shownAt = pop.n; hits = pop.host.hits; if (kind == "reward" || kind == "leave" || kind == "agent" || kind == "score") sel = 0; if (kind == "pause") sel = choices(kind, w).length - 1; look(); }
    static function shut():Void { SwlPadBar.say("popup: the score of the match is closed"); DistributedValue.SetDValue("pvp_scoreboard", false); } // as its own button does
    function stay():Void { if (kind == "score") { if (alive()) shut(); return; } if (kind == "pause" && alive()) { SwlPadBar.say("popup: mission not taken"); w.ResponseButtonEventHandler({target:w.m_CancelButton}); return; } if (kind != "leave" || !alive()) return; SwlPadBar.say("popup: staying"); w.SlotCancel(); } // Circle: an unseen countdown would be a bad surprise
    function end(shut:Boolean):Void {
        unmark(); sel = -1; if (kind != "reward" || !shut) return; // the report keeps waiting on our list
        var r:Array = _root["missionrewardcontroller"]["m_RewardWindows"]; var c:Array = []; for (var i:Number = 0; i < r.length; i++) c.push(r[i].GetContent()); for (var j:Number = 0; j < c.length; j++) c[j].Close();
    }
    function box(m:MovieClip):Object { var c:Object = kind == "ready" || kind == "roles" || kind == "pvp" || kind == "score" || kind == "leave" || kind == "pause" || kind == "agent" ? w._parent : kind == "reward" ? w._parent : w; return c.getBounds(m); }
    function tick(open:Boolean):Void {
        if (note != "" && pop.n - noteAt > 4000) note = ""; if (!open) return;
        var h:Boolean = pop.host.hits != hits && pop.host.slots[pop.host.hits % 16].kind == "spell"; hits = pop.host.hits; if (!wants() || h || (fight() && !pop.mine)) { pop.leave(); return; } // a fight needs all buttons; the window stays up
        look();
    }

    // ---- choosing ----
    static function off(b:Object):Boolean { return b.disabled == true; }
    static function middle(b:Object):Object { var r:Object = b.getBounds(_root); return {x:(r.xMin + r.xMax) / 2, y:(r.yMin + r.yMax) / 2}; }
    function wells():Number { return kind == "fallen" && w.m_DropdownMenu._visible ? _root["deathwindowcontroller"]["m_DataWellArray"].length : 0; }
    function first(c:Array):Number { if (kind == "roles" && !off(w.m_AcceptButton)) return 3; if (kind == "kick") for (var i:Number = 0; i < 3; i++) if (c[i].b.selected) return i; return 0; }
    function press(b:Number):Void {
        if (pop.n - shownAt < 400 || pop.n - did < 700 || (dead() && pop.n - since < 1200) || !alive()) return; // presses meant for the fight, and a second one for the same answer
        var c:Array = choices(kind, w); var way:Boolean = b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT; var side:Boolean = b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT;
        if (way) { note = ""; if (sel < 0) sel = c.length == 2 && b == SwlPadMenu.RIGHT ? 1 : first(c); else if (side && wells() > 1) well(b == SwlPadMenu.LEFT ? -1 : 1); else go(c, b); look(); return; }
        if (b != SwlPadMenu.CROSS) return; if (sel < 0) { say("Choose with the D-pad first"); return; } answer(c[sel]);
    }
    function go(c:Array, b:Number):Void {
        var at:Object = middle(c[sel].b); var best:Number = -1; var score:Number = 1e9;
        for (var i:Number = 0; i < c.length; i++) { if (i == sel) continue; var m:Object = middle(c[i].b); var x:Number = m.x - at.x; var y:Number = m.y - at.y; var a:Number = b == SwlPadMenu.UP ? -y : b == SwlPadMenu.DOWN ? y : b == SwlPadMenu.LEFT ? -x : x; var o:Number = Math.abs(b == SwlPadMenu.UP || b == SwlPadMenu.DOWN ? x : y); if (a > 6 && (o < 12 || b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) && a + o * 2 < score) { score = a + o * 2; best = i; } }
        if (best >= 0) sel = best;
    }
    function well(d:Number):Void { var n:Number = wells(); var m:Object = w.m_DropdownMenu; m.selectedIndex = (Number(m.selectedIndex) + d + n) % n; _root["deathwindowcontroller"]["DropdownMenuSelectHandler"](); } // tells the server if it already waits for the next wave
    function answer(c:Object):Void {
        var b:Object = c.b; if (kind == "agent") { fill(); if (w.m_AgentData == undefined) { say("The game has not said yet who it is"); return; } } if (off(b)) { say(kind == "roles" ? "Choose a role first" : dead() ? "Not while you are dead" : "Not possible right now"); return; }
        if (c.a == "role") { b.selected = !b.selected; w.RoleButtonClickHandler(); return; }
        if (c.a == "this") { var r:Array = w.m_RadioButtons; for (var j:Number = 0; j < r.length; j++) r[j].selected = r[j] == b; w.OnRadioToggle({target:b}); sel = r.length + 1; return; } // chosen: on to "Accept"
        if (c.a == "one") { var all:Array = choices(kind, w); for (var i:Number = 0; i < all.length; i++) if (all[i].a == "one" && all[i].b != b) all[i].b.selected = false; b.selected = true; return; }
        SwlPadBar.say("popup: " + kind + ", answered " + (kind == "reward" ? "collect" : c.a == "release" ? b._name : c.a)); did = pop.n; unmark(); var win:Object = w; if (kind != "reward") sel = -1;
        if (kind == "pause") win.ResponseButtonEventHandler({target:b}); else if (c.a == "shut") shut(); else if (c.a == "release") b.onRelease(); else if (c.a == "collect") { QuestsBase.AcceptQuestReward(win.m_QuestID, win.m_OptionalSelectedIcon.index); win.Close(); } else win[c.a](); // the game's collect button would also open its bag window and take the aim away
    }

    function spot(px:Number, py:Number):Object { // the mouse, which the game does not hear while we have the buttons
        var c:Array = choices(kind, w); var self:SwlPadPrompt = this; for (var i:Number = 0; i < c.length; i++) if (SwlPadMouse.on_(c[i].b, px, py)) return {key:"popup" + i, box:c[i].b, left:function() { self.click(i); }}; return undefined;
    }
    function click(i:Number):Void { if (pop.n - shownAt < 400 || pop.n - did < 700 || !alive()) return; if (sel != i) { sel = i; pop.draw(); return; } /* the first click chooses, as everywhere */ answer(choices(kind, w)[i]); if (pop.open && pop.now != undefined) pop.draw(); }

    // ---- telling ----
    function say(s:String):Void { note = s; noteAt = pop.n; }
    static function plain(s:String):String { return s == undefined ? "" : s; }
    function label(c:Object):String { var b:Object = c.b; if (kind == "fallen") return plain(b.i_ReleaseText.text) + (wells() ? ": " + plain(_root["deathwindowcontroller"]["m_DataWellArray"][w.m_DropdownMenu.selectedIndex].m_Name) : ""); if (kind == "offer") return plain(b == w.i_YesButton ? b.i_YesText.text : b.i_NoText.text);
        if (c.a == "yes") { var p:Array = w.m_RadioButtons; for (var g:Number = 0; g < p.length; g++) if (p[g].data == w.m_SelectedValue) return plain(b.label) + ", and pause: " + plain(p[g].label); }
        if (c.a == "role") return plain((b == w.m_TankRole ? w.m_TankLabel : b == w.m_DPSRole ? w.m_DPSLabel : w.m_HealLabel).text) + (b.selected ? ": chosen" : ": not chosen"); if (kind == "roles" && c.a == "AcceptClickHandler" && mine_() != "") return plain(b.label) + ": " + mine_(); if (kind == "score") return "The score of the match"; if (kind == "reward") return plain(w.m_SubjectText.text); if (kind == "agent") return plain(b.label) + ": " + plain(w.m_AgentData.m_Name); if (c.a == "ConfirmEventHandler" || c.a == "JoinEventHandler") { var o:Array = choices(kind, w); for (var i:Number = 0; i < o.length; i++) if (o[i].a == "one" && o[i].b.selected) return plain(b.label) + ": " + plain(o[i].b.label); } return plain(b.label); }
    function mine_():String { var o:Array = []; var c:Array = choices(kind, w); for (var i:Number = 0; i < 3; i++) if (c[i].b.selected) o.push(SwlPadGroupData.ROLE_NAMES[i]); return o.join(", "); } // the roles that are on
    function sign():Object { return kind != "roles" || sel < 0 || sel > 2 || !pop.open || note != "" ? undefined : {i:sel, on_:choices(kind, w)[sel].b.selected == true}; } // the picture before the line below: the role under the cursor
    function title():String { return note != "" ? note : !pop.open ? "This window waits for you" : kind == "roles" && sel < 0 ? (mine_() == "" ? "No role chosen yet" : "Chosen: " + mine_()) : sel < 0 ? "Nothing chosen yet" : label(choices(kind, w)[sel]); }
    function colour():Number { return note != "" ? SwlPadArt.BAD : SwlPadArt.TEXT; }
    function hint():String {
        if (!pop.open) return SwlPadPopup.key() + (kind == "score" ? ": close it" : ": answer"); if (kind == "score") return "Cross: close"; if (sel < 0) return "D-pad: choose     Circle: later"; var a:String = choices(kind, w)[sel].a;
        if (kind == "pause") return "Cross: " + (a == "this" ? "pause this one" : "confirm") + "     Circle: cancel"; if (kind == "leave") return "Cross: confirm     Circle: stay"; return "Cross: " + (kind == "reward" ? "collect     Circle: later" : (a == "role" ? (choices(kind, w)[sel].b.selected ? "take back" : "choose") : a == "one" ? "choose" : "confirm") + (wells() > 1 ? "     Left / Right: other place" : "") + "     Circle: later");
    }

    // ---- drawing, in the game's window ----
    function look():Void {
        if (sel < 0) { unmark(); return; } var m:MovieClip = MovieClip(w); var b:Object = choices(kind, w)[sel].b.getBounds(m); if (b == undefined || b.xMin > 100000) return; var s:String = sel + " " + b.xMin + " " + b.yMin + " " + b.xMax; if (s == drawn && mark._parent != undefined) return; unmark(); drawn = s;
        mark = SwlPadPopup.mark(m, b.xMin, b.yMin, b.xMax - b.xMin, b.yMax - b.yMin, -2, (b.yMax - b.yMin) / 2);
        if (kind == "leave" && sel == 0) { var q:Object = w.m_CancelButton.getBounds(m); var o:MovieClip = mark.createEmptyMovieClip("no", mark.getNextHighestDepth()); o._x = q.xMin - 2 - b.xMin; o._y = (q.yMin + q.yMax) / 2 - b.yMin; SwlPadArt.box(o, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 92); SwlPadArt.glyph(o.createEmptyMovieClip("x", 1), true, 1, 1.2); } // Circle stays
    }
    function unmark():Void { if (mark != undefined) mark.removeMovieClip(); mark = undefined; drawn = ""; }
}
