// Cast bars for yourself and for whoever you have chosen, from the same news the game's own bars use. Each can be moved in the HUD layout.
import com.GameInterface.Game.Character;
import com.Utils.ID32;
class SwlPadCast {
    static var OWN:Number = 0xB9C6CC; static var FOE:Number = 0xFF7A5C; static var W:Number = 284; static var H:Number = 14; static var PARTS:Array = ["Cast", "CastTarget"];
    var host:SwlPadBar; var bars:Array; var trying:Boolean; var hid:Boolean;
    function SwlPadCast(m:MovieClip, b:SwlPadBar) {
        host = b; bars = []; trying = false; hid = false; SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Connect(alive, this); for (var i:Number = 0; i < 2; i++) { // plain drawing: name above, a filling line, a white edge when it cannot be interrupted
            var c:MovieClip = SwlPadArt.clip(m, "bar" + i); var back:MovieClip = SwlPadArt.clip(c, "back"); SwlPadArt.box(back, -W / 2 - 3, -3, W + 6, H + 6, 6, SwlPadArt.GROUND, 70); var fill:MovieClip = SwlPadArt.clip(c, "fill"); fill._x = -W / 2; SwlPadArt.box(fill, 0, 0, W, H, 0, i ? FOE : OWN, 95);
            var edge:MovieClip = SwlPadArt.clip(c, "edge"); SwlPadArt.ring(edge, -W / 2 - 3, -3, W + 6, H + 6, 6, 2, SwlPadArt.LINE, 100); c._visible = false;
            bars.push({mc:c, back:back, fill:fill, edge:edge, name:SwlPadFrames.twice(c, "name", -W / 2, -25, W, 14, "center", SwlPadArt.TEXT), who:undefined, id:"", busy:false, empties:false, was:-1, at:0});
        }
    }
    function alive():Void { bars[0].id = ""; }
    function stop():Void { SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Disconnect(alive, this); for (var i:Number = 0; i < 2; i++) follow(bars[i], undefined, ""); if (hid) game(SwlPadCfg.num("HUD.CastBars") != 0); }
    static function game(v:Boolean):Void { SwlPadKept.put("player_cast_bar", v); SwlPadKept.put("target_cast_bar", v); }
    function shows(i:Number):Boolean { return SwlPadCfg.num(PARTS[i] + ".Show") != 0; }
    function apply():Void {
        var v:Object = Stage["visibleRect"]; for (var i:Number = 0; i < 2; i++) { var m:MovieClip = bars[i].mc; var p:String = PARTS[i]; m._x = v.x + v.width / 2 + SwlPadCfg.at(p + ".X"); m._y = v.y + v.height + SwlPadCfg.at(p + ".Y"); m._xscale = m._yscale = SwlPadCfg.size(p); SwlPadPlaces.inside(m, -W / 2, 0, W, H); m._visible = shows(i) && (bars[i].busy || trying); }
        var ours:Boolean = shows(0) && shows(1); if (ours && !hid) { hid = true; game(false); } else if (!ours && hid) { hid = false; game(SwlPadCfg.num("HUD.CastBars") != 0); } // two of each would be one too many
    }
    function preview(v:Boolean):Void { trying = v; for (var i:Number = 0; i < 2; i++) { var b:Object = bars[i]; if (v && !b.busy) { SwlPadFrames.write(b.name, i ? "Your target casts" : "You cast"); b.fill._xscale = 60; b.edge._visible = i == 1; } } apply(); }

    // ---- whose casts ----
    function follow(b:Object, c:Object, id:String):Void {
        var o:Object = b.who; if (o != undefined) { o.SignalCommandStarted.Disconnect(b.started, b); o.SignalCommandEnded.Disconnect(b.ended, b); o.SignalCommandAborted.Disconnect(b.ended, b); }
        b.who = c; b.id = id; b.busy = false; b.mc._visible = trying && b.mc._visible; if (c == undefined) return; var self:SwlPadCast = this;
        if (b.started == undefined) { b.started = function(name:String, type:Number, firm:Boolean) { self.begin(b, name, type, firm); }; b.ended = function() { b.busy = false; if (!self.trying) b.mc._visible = false; }; } // once for each bar: another target comes every second in a fight
        c.SignalCommandStarted.Connect(b.started, b); c.SignalCommandEnded.Connect(b.ended, b); c.SignalCommandAborted.Connect(b.ended, b); c.ConnectToCommandQueue();
    }
    function begin(b:Object, name:String, type:Number, firm:Boolean):Void {
        b.busy = true; b.was = -1; b.at = getTimer(); b.empties = type == _global.Enums.CommandProgressbarType.e_CommandProgressbar_Empty; SwlPadFrames.write(b.name, name == undefined ? "" : SwlPadQuestData.plain(name)); b.edge._visible = firm == true || b.who.GetStat(_global.Enums.Stat.e_Uninterruptable, 2) > 0; b.fill._xscale = b.empties ? 100 : 0; b.mc._visible = shows(b == bars[0] ? 0 : 1);
    }
    function frame():Void {
        if (host.tick % 10 == 6) { // a new character object after a zone change or a death, and another target
            var me:ID32 = Character.GetClientCharID(); var k:String = SwlPadTarget.key(me); if (bars[0].id != k) follow(bars[0], Character.GetClientCharacter(), k);
            var id:ID32 = host.target.current(); var t:String = SwlPadTarget.real(id) && !id.Equal(me) ? SwlPadTarget.key(id) : ""; if (bars[1].id != t) follow(bars[1], t == "" ? undefined : Character.GetCharacter(id), t);
        }
        for (var i:Number = 0; i < 2; i++) { var b:Object = bars[i]; if (!b.busy) continue; var p:Number = b.who.GetCommandProgress(); if (isNaN(p)) p = 0; if (p != b.was) { b.was = p; b.at = getTimer(); } else if (getTimer() - b.at > 3000) { b.ended(); continue; } p = Math.max(0, Math.min(1, p)); b.fill._xscale = 100 * (b.empties ? 1 - p : p); }
    }
}
