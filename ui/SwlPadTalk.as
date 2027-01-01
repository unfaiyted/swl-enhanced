// Talking to people, in the game's own small window: the controller chooses there and a tag beside the choice says what Cross does.
// Also hosts the game's own questions (SwlPadTalkAsk).
import com.GameInterface.QuestsBase;
import com.GameInterface.Game.CharacterBase;
import com.Utils.ID32;
class SwlPadTalk {
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var n:Number; var ask:SwlPadTalkAsk; var from:Number; var check:ID32; var npc:ID32; var at:Number; var tries:Number; var shownAt:Number;
    var tag:MovieClip; var plate:MovieClip; var label:TextField; var wide:Number; var cur:String; var lit:MovieClip; var setAt:Number; var sure:String; var sureAt:Number;

    function SwlPadTalk(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; n = getTimer(); from = 0; sure = ""; cur = ""; setAt = 0; mc._visible = false; tag = SwlPadArt.clip(mc, "tag"); plate = SwlPadArt.clip(tag, "plate"); var g:MovieClip = SwlPadArt.clip(tag, "g"); g._x = 13; g._y = 12; SwlPadArt.glyph(g, true, 2, 1.2);
        label = SwlPadArt.text(tag, "label", 24, 1, 300, 13, "left", true, SwlPadArt.TEXT); wide = 0; ask = new SwlPadTalkAsk(b); QuestsBase.SignalOpenMissionWindow.Connect(onUse, this);
        SwlPadRota.add(b, "talkclock", this, true);
    }
    var bare:Boolean; // our quest list is away, so that the missions can be read (HUD.TalkClear). Only in a talk, not for a question of the game
    function clear():Void { var v:Boolean = open && npc != undefined && ask.now == undefined && SwlPadCfg.num("HUD.TalkClear") != 0; if (v == (bare == true)) return; bare = v; host.tracker.redraw(); }
    function stop():Void { QuestsBase.SignalOpenMissionWindow.Disconnect(onUse, this); dark(); npc = undefined; ask.stop(); SwlPadRota.end(this); }

    // ---- following the game's window. "Locked" is its word for being open in front of the player ----
    static function key(id:ID32):String { return id.GetType() + "_" + id.GetInstance(); }
    static function gameWin(id:ID32):MovieClip { return _root["dialoguecontroller"]["m_DialogueWindows"][String(id)]; }
    function onUse(id:ID32):Void { check = id; SwlPadRota.wake(); } // the same signal opens and closes it, so tick() looks at what the game made of it
    function rests():Boolean { return !open && npc == undefined && check == undefined && !ask.wait.length; } // see SwlPadRota
    function tick():Void {
        n = getTimer(); var w:MovieClip; // time, not frames: the frame rate varies a lot
        if (check != undefined) { var c:ID32 = check; check = undefined; w = gameWin(c); if (w == undefined) SwlPadBar.say("talk: the game's window was not found, leaving it alone"); else if (w["IsLocked"]() && (npc == undefined || key(npc) != key(c)) && SwlPadCfg.num("Settings.OurTalk") != 0) { dark(); npc = c; tries = 0; cur = sure = ""; shownAt = n; } }
        if (npc != undefined) { // closed by the game, or with the keyboard
            w = gameWin(npc); if (w == undefined || !w["IsLocked"]()) { dark(); npc = undefined; } else if (!open && tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(10); }
        }
        ask.tick(open, this); clear(); if (!open) return;
        if (npc == undefined && ask.now == undefined) { away(); return; }
        tag._visible = ask.now == undefined && npc != undefined; if (npc != undefined) settle(w);
    }
    function deep():Boolean { return sure != "" || (ask.now != undefined && (npc != undefined || (from > 0 && from != 10))); } // a mission to replace, or a question of the game over a talk or another screen of ours
    function back():Void { if (sure != "") sure = ""; else ask.dismiss(); } // tick() then goes back to where the question came up
    var beside:Boolean; // the screen we came from was beside the game
    function away():Void { var f:Number = from; from = 0; if (f == 14 && host.write.goal == undefined) f = 0; if (f > 0 && f != 10) { if (beside) host.showLight(f); else host.showScreen(f); } else leave(); } // a question may have come up over another screen
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; sure = "";
        if (v) { shownAt = n; tag._visible = false; if (ask.now != undefined) ask.begin(); return; } // tick() picks which of the two to show
        if (host.next == 0) ask.dismiss(); ask.unmark(); if (npc != undefined) end(host.next == 0); if (host.next == 0 && from == 9) host.screens[9].end(); if (host.next != 14) host.write.drop(); from = 0; clear();
    }
    function end(aim:Boolean):Void { // the game's window closes itself when aiming comes back; the second call is for when it did not
        dark(); var w:MovieClip = gameWin(npc); npc = undefined; if (aim) CharacterBase.SetReticuleMode(); if (w["IsLocked"]()) w["SlotEnteredReticuleMode"]();
    }

    // ---- what there is to choose: missions, then the topics, or the button that opens them ----
    function rows(w:Object):Array {
        var o:Array = []; var i:Number; var m:Array = w.m_MissionList; for (i = 0; i < m.length; i++) o.push({k:"m" + m[i].id, m:m[i], clip:m[i].m_Button, box:m[i].m_Icon});
        if (w.m_DialogueClip == undefined) return o; var q:Array = w.m_QuestionClips;
        if (w.m_IsDialogueOpen && q.length > 0) for (i = 0; i < q.length; i++) o.push({k:"t" + i, clip:q[i], box:q[i]}); else o.push({k:"d", box:w.m_DialogueClip.m_DialogueButton}); return o;
    }
    static function find(a:Array, k:String):Number { for (var i:Number = 0; i < a.length; i++) if (a[i].k == k) return i; return -1; }
    function choice(w:Object):Object { var a:Array = rows(w); return a[find(a, cur)]; }
    function pick(w:Object, r:Object):Void { dark(); sure = ""; cur = r.k; setAt = n; if (r.m != undefined) { if (!w.IsMissionOpen(r.m.id)) w.AnimateSelector(r.m.m_Icon, false); } else if (r.k == "d" && !w.m_IsDialogueOpen) w.ToggleDialogue(); }
    function dark():Void { if (lit != undefined) lit["onRollOut"](); lit = undefined; }
    function settle(w:Object):Void { // the game may rebuild its lists, and opens the topics only once it has them
        var a:Array = rows(w); if (!a.length) { tag._visible = false; return; } var i:Number = find(a, cur);
        if (i < 0) {
            if (cur == "d" && w.m_IsDialogueOpen) i = find(a, "t0"); else if (cur.charAt(0) == "t") i = find(a, "d"); else { i = w.m_IsDialogueOpen ? find(a, "t0") : find(a, "m" + w.m_OpenMissionID); if (i < 0) i = 0; }
            if (i < 0) i = 0; var first:Boolean = cur == ""; dark(); cur = a[i].k; if (first) setAt = n;
        }
        var r:Object = a[i]; if (n - setAt > 700 && !w.m_IsOpeningInProgress && (r.m != undefined ? !w.IsMissionOpen(r.m.id) || w.m_IsDialogueOpen : false)) { setAt = n; w.AnimateSelector(r.m.m_Icon, false); }
        if (r.clip != undefined && lit != r.clip && !w.m_IsOpeningInProgress && (r.m == undefined || w.IsMissionOpen(r.m.id))) { dark(); lit = r.clip; lit["onRollOver"](); }
        draw(r);
    }
    // the game's numbers: 0 on it, 1 paused, 2 cooling down, 3 new, 4 locked, 5 done but repeatable, 6 not bought
    static function can(m:Object):Boolean { return m.state == 1 || m.state == 3 || m.state == 5; }
    static function swaps(m:Object):Boolean { return m.isSwitchNecessary == true && m.state != 1; }
    function draw(r:Object):Void {
        var s:String = r.m != undefined ? (m_text(r)) : r.k == "d" ? "Topics" : r.clip.m_IsPlaying ? "Speaking" : r.clip.m_Disabled ? "Wait" : "Ask"; var ok:Boolean = r.m != undefined ? can(r.m) : r.k != "d" && !r.clip.m_IsPlaying && !r.clip.m_Disabled;
        if (label.text != s || wide == 0) { SwlPadArt.label(label, s); wide = label.textWidth + 34; SwlPadArt.wipe(plate); SwlPadArt.glass(plate, 0, 0, wide, 24, 6, SwlPadArt.CLEAR); } label.textColor = sure == cur ? SwlPadArt.GOLD : ok ? SwlPadArt.TEXT : SwlPadArt.FAINT; tag["g"]._alpha = ok ? 100 : 30;
        var b:Object = r.box.getBounds(mc); var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.strip_(wide + 8); tag._xscale = tag._yscale = k * 100; tag._x = Math.max(v.x + 4, b.xMin - (wide + 8) * k); tag._y = (b.yMin + b.yMax) / 2 - 12 * k;
    }
    function m_text(r:Object):String { var m:Object = r.m; return sure == r.k ? "again: replaces a mission" : m.state == 0 ? "You are on this" : m.state == 2 ? "Not yet" : m.state == 4 || m.state == 6 ? "Locked" : m.state == 1 ? "Resume" : "Take mission"; }

    function press(b:Number):Void {
        if (ask.now != undefined) { ask.press(b); return; } if (npc == undefined) return; var w:Object = gameWin(npc); var a:Array = rows(w); var i:Number = find(a, cur); if (i < 0) return; var c:Number = a.length;
        if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { if (c > 1) pick(w, a[(i + (b == SwlPadMenu.UP ? c - 1 : 1)) % c]); return; }
        if (b == SwlPadMenu.SQUARE) { sure = ""; return; } if (b != SwlPadMenu.CROSS || n - shownAt < 350) return; // the press that started the talk does nothing here
        var r:Object = a[i]; if (r.m == undefined) { if (r.clip != undefined) r.clip.onRelease(); return; }
        if (!can(r.m)) { SwlPadSound.play("refuse"); return; } if (w.m_IsOpeningInProgress || !w.IsMissionOpen(r.m.id)) return; if (swaps(r.m) && (sure != r.k || n - sureAt < SwlPadSure.DELAY)) { if (sure != r.k) { sureAt = n; SwlPadSound.play("ask"); } sure = r.k; return; }
        lit = undefined; r.clip.onRelease(); // the game takes the mission, and ends the talk
    }
    function frame():Void {}
}
