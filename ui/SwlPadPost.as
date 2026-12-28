// Messages from your faction handler and others, for which the game puts an envelope on the screen. One is a hidden effect on your character with a number for the message in it; the envelope only makes one call with that number, and so do we. See docs/world.md.
import com.GameInterface.SpellBase;
class SwlPadPost {
    static var FIRST:Number = -100; // ids of their rows in the quest list count down from here
    static var kept:Array; static var at:Number; static var facts:Object = {}; // facts: number and words of an effect do not change
    static function number(id:Number):Number { var E:Object = _global.Enums.Stat; if (E.e_NotificationBuff == undefined) return 0; var n:Number = Number(SpellBase.GetStat(id, E.e_NotificationBuff)); return n > 0 || n < 0 ? n : 0; }
    static function about(id:Number):Object {
        var f:Object = facts["b" + id]; if (f != undefined && (!f.n || f.from != "")) return f; f = {id:id, n:number(id), from:""}; facts["b" + id] = f; if (!f.n) return f;
        var d:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider.GetBuffTooltip(id, SwlPadBar.inst.me); f.from = SwlPadQuestData.plain(d.m_Title); if (f.from == undefined || f.from == "undefined") f.from = ""; return f;
    }
    static function list():Array { // the quest list asks all the time, so remembered for a moment
        if (kept != undefined && getTimer() - at < 1000) return kept; at = getTimer(); kept = []; var a:Object = SwlPadBar.inst.character.m_InvisibleBuffList; for (var k:String in a) { var id:Number = Number(a[k].m_BuffId); if (id > 0) { var f:Object = about(id); if (f.n) kept.push(f); } } return kept;
    }
    static function rows():Array { var o:Array = []; var a:Array = list(); for (var i:Number = 0; i < a.length; i++) o.push({id:FIRST - i, post:a[i].id, name:a[i].from == "" ? "A message for you" : "Message: " + a[i].from, colour:SwlPadArt.GOLD}); return o; }
    static function is_(c:Object):Boolean { return c.m_Id > 0 && SwlPadBar.inst.character.m_InvisibleBuffList[c.m_Id] != undefined && number(c.m_Id) != 0; } // is this notice one of them? The numbers of lore are of another kind and may be the same
    static function read(id:Number, notice:Object):Void {
        var h:SwlPadBar = SwlPadBar.inst; if (h.shown > 0) h.showScreen(0); SwlPadCfg.tap("NONE"); kept = undefined; SwlPadBar.say("message: opens " + id);
        if (notice._parent != undefined && typeof(notice.onRelease) == "function") notice.onRelease(); else SpellBase.ActivateNotification(number(id)); // a click on the notice also takes it away
    }
}
