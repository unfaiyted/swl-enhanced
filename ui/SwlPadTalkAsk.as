// The game's own questions (yes / no, accept / decline, ok), answered through the game's window for them, which stays hidden meanwhile.
import com.GameInterface.DialogIF;
import com.GameInterface.Game.CharacterBase;
import com.Utils.LDBFormat;
class SwlPadTalkAsk {
    static var W:Number = 540; static var H:Number = 250;
    var mc:MovieClip; var host:SwlPadBar; var wait:Array; var now:Object; var n:Number; var drawn:Number; var at:Number; var sel:Number; var body:TextField; var help:SwlPadHint; var buttons:Array; var labels:Array; var said:String;
    function SwlPadTalkAsk(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; wait = []; n = getTimer(); drawn = 0; buttons = []; mc._visible = false; SwlPadArt.panel(mc, W, H, "The game asks");
        body = SwlPadArt.text(mc, "bodytext", 30, 50, W - 60, 15, "center", false, 0xE6EDF7); body.multiline = true; body.wordWrap = true; body._height = 112; help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 12, "center", false, 0x9FB2CC);
        for (var i:Number = 0; i < 2; i++) buttons.push(SwlPadArt.tab(mc, "b" + i, 60 + i * 215, 174, 205, "")); DialogIF.SignalShowDialog.Connect(onAsk, this);
    }
    function onAsk(d:DialogIF):Void { wait.push({d:d, seen:false, tries:0, at:n}); if (wait.length > 10) wait.shift(); } // the game's window queues them too and shows one at a time
    static function alive(d:Object):Boolean { return d.m_Window != undefined && d.m_Window._parent != undefined; } // a removed clip keeps its reference but loses its parent
    function current():Object { // the one the game shows right now
        for (var i:Number = 0; i < wait.length; i++) { var r:Object = wait[i]; if (alive(r.d)) { r.seen = true; return r; } if (r.seen) wait.splice(i--, 1); } return undefined;
    }
    function tick(open:Boolean, talk:SwlPadTalk):Void {
        n = getTimer(); var r:Object = SwlPadCfg.num("Settings.OurPrompts") == 0 ? undefined : current(); if (r != now) { now = r; if (r != undefined && open) begin(); } if (r == undefined) return;
        var w:MovieClip = r.d.m_Window; if (open) { w._visible = false; if (n - drawn > 200) redraw(); return; }
        // only when the game itself has let go of the controls: an invitation must not take the pad away in a fight
        if (w._visible && r.tries < 3 && (r.tries == 0 || n - r.at >= 3000) && (host.shown > 0 || !CharacterBase.IsInReticuleMode())) { r.tries++; r.at = n; talk.from = host.shown; host.request(10); }
    }
    function begin():Void { // two answers start on the safe one
        var b:Object = _global.Enums.StandardButtons; var k:Number = now.d.m_Buttons; labels = k == b.e_ButtonsOk ? ["Ok"] : k == b.e_ButtonsCancel ? ["Cancel"] : k == b.e_ButtonsOkCancel ? ["Ok", "Cancel"] : k == b.e_ButtonsAcceptDecline ? ["Accept", "Decline"] : ["Yes", "No"];
        sel = labels.length - 1; at = n; said = undefined; SwlPadArt.place(mc, W, H); redraw();
    }
    function press(b:Number):Void {
        if (n - at < 400) return; // the press that caused the question must not answer it
        if (b == SwlPadMenu.CROSS) answer(sel); else if (b == SwlPadMenu.SQUARE) answer(labels.length - 1); else if (labels.length > 1 && (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT)) sel = b == SwlPadMenu.LEFT ? 0 : 1; else if (b == SwlPadMenu.UP) body.scroll--; else if (b == SwlPadMenu.DOWN) body.scroll++;
        redraw();
    }
    function answer(i:Number):Void { var e:Object = _global.Enums.StandardButtonID; reply(labels.length > 1 && i == 0 ? e.e_ButtonIDYes : e.e_ButtonIDNo); } // the game's single button also reports No
    function dismiss():Void { if (now != undefined) reply(undefined); } // as Esc
    function reply(id:Number):Void {
        var d:Object = now.d; for (var i:Number = 0; i < wait.length; i++) if (wait[i] == now) wait.splice(i, 1); now = undefined; if (!alive(d)) return; var w:MovieClip = d.m_Window;
        var f:String = id == undefined ? "SlotESCPressed" : "SlotButtonSelected"; if (w[f] != undefined) w[f](id); else { d.Respond(id == undefined ? -1 : id); d.Close(); }
        if (alive(d)) w._visible = true; // still there: leave it to the player and the pointer
    }
    function redraw():Void {
        if (now == undefined) return; drawn = n; var t:String = now.d.m_Window.m_Frame.m_Label.text; if (t == undefined || t == "") t = SwlPadQuestData.plain(now.d.m_Message); if (t != said) { said = t; body.text = t; } // read from the game's window: countdowns change it
        for (var i:Number = 0; i < 2; i++) { var b:MovieClip = buttons[i]; b._visible = i < labels.length; if (!b._visible) continue; var l:String = LDBFormat.LDBGetText("GenericGUI", labels[i]); b.t.text = l == undefined || l == "" ? labels[i] : l; b._x = labels.length > 1 ? 60 + i * 215 : (W - 205) / 2; SwlPadArt.lit(b, i == sel); }
        help.text = (labels.length > 1 ? "Left / Right: choose     " : "") + "Cross: answer" + (labels.length > 1 ? "     Square: " + buttons[1].t.text : "") + (body.maxscroll > 1 ? "     Up / Down: scroll" : "") + "     Circle: close";
    }
    function stop():Void { DialogIF.SignalShowDialog.Disconnect(onAsk, this); for (var i:Number = 0; i < wait.length; i++) if (alive(wait[i].d)) wait[i].d.m_Window._visible = true; wait = []; now = undefined; }
}
