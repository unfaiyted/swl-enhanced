// Talking to people: missions they offer and topics to ask about. Also hosts the game's own questions (SwlPadTalkAsk).
import com.GameInterface.DialogueBase;
import com.GameInterface.QuestsBase;
import com.GameInterface.Game.CharacterBase;
import com.Utils.ID32;
import com.Utils.LDBFormat;
class SwlPadTalk {
    static var W:Number = 760; static var H:Number = 476; static var LW:Number = 300;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var ask:SwlPadTalkAsk; var from:Number; var check:ID32; var npc:ID32; var at:Number; var tries:Number; var shownAt:Number; var began:Boolean;
    var win:MovieClip; var list:SwlPadList; var head:TextField; var name:TextField; var meta:TextField; var body:TextField; var help:TextField; var shownText:String; var sure:String; var sureAt:Number; var topics:Object; var speaking:Number; var spoke:Number;

    function SwlPadTalk(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; n = getTimer(); from = 0; topics = {}; speaking = -1; sure = ""; mc._visible = false; win = SwlPadArt.clip(mc, "win"); SwlPadArt.panel(win, W, H, ""); head = win["head"]; head._width = W - 44;
        list = new SwlPadList(win, "list", b, 20, 50, LW, 14, 27, 74); var x:Number = LW + 48; var w:Number = W - x - 24;
        name = SwlPadArt.text(win, "name", x, 48, w, 17, "left", true, 0xFFFFFF); name.multiline = true; name.wordWrap = true; name._height = 50; meta = SwlPadArt.text(win, "meta", x, 98, w, 12, "left", false, 0xFFD98A);
        body = SwlPadArt.text(win, "bodytext", x, 122, w, 14, "left", false, 0xD3DCE8); body.multiline = true; body.wordWrap = true; body._height = 294; help = SwlPadArt.text(win, "help", 14, H - 30, W - 28, 12, "center", false, 0x9FB2CC);
        ask = new SwlPadTalkAsk(SwlPadArt.clip(mc, "ask"), b);
        QuestsBase.SignalOpenMissionWindow.Connect(onUse, this); DialogueBase.SignalNPCChatQuestionListReceived.Connect(onTopics, this); DialogueBase.SignalConversationInfoReceived.Connect(onDepths, this);
        DialogueBase.SignalVoiceStarted.Connect(onVoice, this); DialogueBase.SignalVoiceFinished.Connect(onQuiet, this); DialogueBase.SignalVoiceAborted.Connect(onQuiet, this);
        var self:SwlPadTalk = this; clock = b.root.createEmptyMovieClip("talkclock", 42); clock.onEnterFrame = function() { self.tick(); };
    }
    function stop():Void {
        QuestsBase.SignalOpenMissionWindow.Disconnect(onUse, this); DialogueBase.SignalNPCChatQuestionListReceived.Disconnect(onTopics, this); DialogueBase.SignalConversationInfoReceived.Disconnect(onDepths, this);
        DialogueBase.SignalVoiceStarted.Disconnect(onVoice, this); DialogueBase.SignalVoiceFinished.Disconnect(onQuiet, this); DialogueBase.SignalVoiceAborted.Disconnect(onQuiet, this);
        if (npc != undefined && gameWin(npc) != undefined) gameWin(npc)._visible = true; npc = undefined; ask.stop(); clock.removeMovieClip();
    }

    // ---- following the game's window. "Locked" is its word for being open in front of the player ----
    static function key(id:ID32):String { return id.GetType() + "_" + id.GetInstance(); }
    static function gameWin(id:ID32):MovieClip { return _root["dialoguecontroller"]["m_DialogueWindows"][String(id)]; }
    function onUse(id:ID32):Void { check = id; } // the same signal opens and closes it, so tick() looks at what the game made of it
    function onTopics(id:ID32, a:Array):Void { var t:Object = topic(id); if (t.list.length != a.length) t.heard = []; t.list = a; if (open) redraw(); } // arrives when you come near, before you talk
    function onDepths(id:ID32, a:Array):Void { topic(id).depth = a; }
    function topic(id:ID32):Object { var k:String = key(id); if (topics[k] == undefined) topics[k] = {list:[], depth:[], heard:[]}; return topics[k]; }
    function onVoice():Void { if (speaking >= 0) spoke = n + 180000; } // the finish signal ends it; three minutes in case that never comes
    function onQuiet():Void { speaking = -1; if (open) redraw(); }
    static function person(id:ID32):Object { var D:Object = _global.com.GameInterface.Game.Dynel; return D.GetDynel == undefined ? undefined : D.GetDynel(id); }

    function tick():Void {
        n = getTimer(); var w:MovieClip; // time, not frames: the frame rate varies a lot
        if (check != undefined) { var c:ID32 = check; check = undefined; w = gameWin(c); if (w == undefined) SwlPadBar.say("talk: the game's window was not found, leaving it alone"); else if (w["IsLocked"]() && (npc == undefined || key(npc) != key(c)) && SwlPadCfg.num("Settings.OurTalk") != 0) begin(c); }
        if (npc != undefined) { // closed by the game, or with the keyboard
            w = gameWin(npc); if (w == undefined || !w["IsLocked"]()) { if (w != undefined) w._visible = true; npc = undefined; }
            else if (open) w._visible = false; else if (tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(10); }
        }
        ask.tick(open, this); if (!open) return;
        if (npc == undefined && ask.now == undefined) { back(); return; }
        ask.mc._visible = ask.now != undefined; win._visible = !ask.mc._visible; if (speaking >= 0 && n > spoke) onQuiet();
        if (npc != undefined && !began && n - shownAt > 1000 && !topic(npc).list.length && person(npc).HasDialogue()) { began = true; DialogueBase.StartConversation(npc); } // our UI was reloaded after the game had fetched the topics
    }
    function begin(id:ID32):Void {
        var a:Array = gather(id); if (!a.length && !person(id).HasDialogue()) return; npc = id; tries = 0; began = false; speaking = -1; sure = ""; shownText = undefined;
        list.items = []; list.sel = list.top = 0; for (var i:Number = 0; i < a.length; i++) if (a[i].fresh) { list.sel = i; break; }
        if (open) redraw();
    }
    function back():Void { var f:Number = from; from = 0; if (f > 0 && f != 10) host.showScreen(f); else leave(); } // a question may have come up over another screen
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; sure = "";
        if (v) { SwlPadArt.place(win, W, H); shownAt = n; ask.mc._visible = win._visible = false; if (ask.now != undefined) ask.begin(); redraw(); return; } // tick() picks which of the two to show
        if (host.next == 0) ask.dismiss(); if (npc != undefined) end(host.next == 0); if (host.next == 0 && from == 9) host.screens[9].end(); from = 0;
    }
    function end(aim:Boolean):Void { // the game's window closes itself when aiming comes back; the second call is for when it did not
        var w:MovieClip = gameWin(npc); npc = undefined; w._visible = true; if (aim) CharacterBase.SetReticuleMode(); if (w["IsLocked"]()) w["SlotEnteredReticuleMode"]();
    }

    // ---- missions and topics ----
    static function state(q:Object):Array { // [text, can be accepted, new]
        if (QuestsBase.IsMissionActive(q.m_ID)) return ["active", false, false]; if (q.m_CooldownExpireTime > 0) return ["cooldown", false, false]; if (QuestsBase.IsMissionPaused(q.m_ID)) return ["paused", true, false];
        if (q.m_IsLocked) return ["locked", false, false]; return q.m_IsRepeatable && q.m_HasCompleted ? ["repeat", true, false] : ["new", true, true];
    }
    function gather(id:ID32):Array {
        var o:Array = []; var all:Array = QuestsBase.GetQuestGiver(id, true).m_AvailableQuests; var i:Number; var k:Array = SwlPadQuestData.kinds();
        if (all != undefined) { all = all.slice(0); all.sortOn("m_SortOrder", Array.NUMERIC);
            for (i = 0; i < all.length; i++) { var q:Object = all[i]; if ((q.m_HideIfLocked && q.m_IsLocked) || (!q.m_IsRepeatable && q.m_HasCompleted)) continue; var s:Array = state(q); var t:Number = SwlPadQuestData.kind(q.m_MissionType);
                o.push({id:"m" + q.m_ID, quest:q, state:s, fresh:s[2], name:SwlPadQuestData.plain(q.m_MissionName), value:s[0], mark:s[2], colour:t < 0 ? undefined : k[t][1], kind:t < 0 ? "Mission" : k[t][0], dim:!s[1]}); } }
        var c:Object = topic(id); for (i = 0; i < c.list.length; i++) { var d:Number = c.depth[i] > 0 ? c.depth[i] : 0; var h:Number = c.heard[i] > 0 ? c.heard[i] : 0; o.push({id:"t" + i, topic:i, name:SwlPadQuestData.plain(c.list[i]), value:speaking == i ? "speaking" : h == 0 ? "" : h >= d ? "heard" : h + " / " + d, dim:h > 0 && h >= d}); }
        return o;
    }
    function press(b:Number):Void {
        if (ask.now != undefined) { ask.press(b); return; } if (npc == undefined || (b == SwlPadMenu.CROSS && n - shownAt < 350)) return; // the press that started the talk does nothing here
        var asked:String = sure; var when:Number = sureAt; sure = "";
        if (b == SwlPadMenu.LEFT) body.scroll -= 4; else if (b == SwlPadMenu.RIGHT) body.scroll += 4; else if (b == SwlPadMenu.CROSS) { act(asked, when); if (npc == undefined) return; } else if (b != SwlPadMenu.SQUARE) list.move(b);
        redraw();
    }
    function act(asked:String, when:Number):Void {
        var e:Object = list.current(); if (e == undefined) return;
        if (e.quest != undefined) { if (!e.state[1]) return; if (swaps(e.quest) && (asked != e.id || n - when < 250)) { sure = e.id; sureAt = asked == e.id ? when : n; return; } QuestsBase.AcceptQuestFromQuestgiver(e.quest.m_ID, npc); leave(); return; } // the game ends the talk here too
        if (speaking >= 0) return; var c:Object = topic(npc); var d:Number = c.depth[e.topic] > 0 ? c.depth[e.topic] : 0; var h:Number = c.heard[e.topic] > 0 ? c.heard[e.topic] : 0; if (h >= d) h = 0; h++; // each topic has several parts, and starts over after the last
        c.heard[e.topic] = h; speaking = e.topic; spoke = n + 3000; DialogueBase.JumpToTopic(npc, e.topic, h);
    }
    static function swaps(q:Object):Boolean { return !QuestsBase.IsMissionPaused(q.m_ID) && QuestsBase.IsSwitchNecessary(q.m_Tiers[0].m_ID) == true; }
    function redraw():Void {
        if (!open || npc == undefined) return; list.set(gather(npc)); var p:Object = person(npc); var who:String = p == undefined ? QuestsBase.GetQuestGiver(npc, false).m_Name : p.GetName(); head.text = SwlPadQuestData.plain(who); var e:Object = list.current(); var t:String = ""; var acts:String = ""; var lead:Number = 0;
        if (e == undefined) { name.text = "Nothing to talk about yet"; meta.text = ""; }
        else if (e.quest != undefined) {
            var q:Object = e.quest; var k:Object = q.m_CurrentTask; name.text = e.name; name.textColor = e.colour == undefined ? 0xFFFFFF : e.colour; meta.text = e.kind + (q.m_MissionIsNightmare ? "   Nightmare" : "") + (k.m_PlayerLevel > 0 ? "   Level " + k.m_PlayerLevel : "") + (q.m_Xp > 0 ? "   " + SwlPadShop.count(q.m_Xp) + " XP" : "") + (q.m_Cash > 0 ? "   " + SwlPadShop.count(q.m_Cash) + " " + SwlPadShop.coin(_global.Enums.Token.e_Cash) : "");
            if (sure == e.id) t = "Taking this mission replaces one you are on. Press Cross again to take it.\n\n"; else if (e.state[0] == "locked") t = locked(q) + "\n\n"; else if (e.state[0] == "cooldown") t = "Available again in " + left(q.m_CooldownExpireTime - com.GameInterface.Utils.GetServerSyncedTime()) + ".\n\n"; else if (e.state[0] == "active") t = "You are on this mission.\n\n";
            lead = t.length; t += SwlPadQuestData.plain(q.m_MissionDesc); var d:String = SwlPadQuestData.plain(k.m_TierDesc); if (d != "") t += "\n\n" + d; var r:Array = []; for (var i:Number = 0; i < q.m_Rewards.length; i++) if (q.m_Rewards[i].m_InventoryItem.m_Name != undefined) r.push(q.m_Rewards[i].m_InventoryItem.m_Name); if (r.length) t += "\n\nReward: " + r.join(", ");
            if (e.state[1]) acts = "Cross: " + (sure == e.id ? "yes, take it     Square: no     " : e.state[0] == "paused" ? "resume     " : "take this mission     ");
        } else { name.text = e.name; name.textColor = 0xFFFFFF; meta.text = "Topic"; t = speaking == e.topic ? "Speaking..." : speaking >= 0 ? "Wait until they have finished speaking." : e.dim ? "You have heard all of this. Ask again to hear it from the start." : e.value != "" ? "There is more to hear about this." : "Ask about this."; if (speaking < 0) acts = "Cross: ask     "; }
        if (t != shownText) { shownText = t; body.text = t; body.scroll = 1; if (lead > 0) { var f:TextFormat = new TextFormat(); f.color = 0xFFD24A; body.setTextFormat(0, lead, f); } }
        help.text = acts + (body.maxscroll > 1 ? "Left / Right: scroll     " : "") + "Circle: end the talk";
    }
    function locked(q:Object):String {
        var l:Number = QuestsBase.GetMainQuestLevel(q.m_ID); if (l > host.character.GetStat(_global.Enums.Stat.e_Level, 2)) return "You need to be level " + l + ".";
        var s:String = SwlPadQuestData.plain(LDBFormat.LDBGetText("QuestUnavailableFeedback", q.m_ID)); return s == "" ? "You cannot take this mission yet." : s;
    }
    static function left(s:Number):String { s = Math.max(0, Math.round(s)); var h:Number = Math.floor(s / 3600); var m:Number = Math.ceil(s / 60) % 60; return h > 0 ? h + " h " + m + " min" : Math.max(1, m) + " min"; }
    function frame():Void { if (host.tick % 60 == 0) redraw(); }
}
