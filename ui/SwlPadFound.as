// Lore you found and have not read yet. Its notice is short, so it also waits in the quest list, and the touchpad opens it a while longer. Told by the game's own signal, so it does not matter whether we saw the notice.
import com.GameInterface.LoreBase;
import com.Utils.ID32;
class SwlPadFound {
    static var FIRST:Number = -200; static var MOST:Number = 3; static var LONG:Number = 25000; // ids of the rows count down from FIRST; LONG: ms in which the touchpad goes straight to it
    static var all:Array = []; static var ear:Object = new Object(); // {id, at, name}, the newest first
    static function start():Void { var L:Object = LoreBase; L.SignalTagAdded.Connect(onTag, ear); }
    static function stop():Void { var L:Object = LoreBase; L.SignalTagAdded.Disconnect(onTag, ear); all = []; }
    static function onTag(id:Number, who:ID32):Void {
        if (SwlPadRest.asked) return;
        if (who != undefined && !who.Equal(com.GameInterface.Game.Character.GetClientCharID())) return; var y:Number = LoreBase.GetTagType(id); SwlPadOpened.tag(id); SwlPadBar.say("found: " + id + " of kind " + y); if (y == undefined || y != _global.Enums.LoreNodeType.e_Lore) return;
        var n:String = SwlPadQuestData.plain(LoreBase.GetTagName(LoreBase.GetTagParent(id))); all.unshift({id:id, at:getTimer(), name:n == undefined || n == "" || n == "undefined" ? "New lore" : "New lore: " + n}); if (all.length > MOST) all.pop();
    }
    static function list():Array { var L:Object = LoreBase; for (var i:Number = all.length - 1; i >= 0; i--) if (getTimer() - all[i].at > 3000 && L.IsNew(all[i].id) == false) all.splice(i, 1); return all; } // read, by whatever way. The first moments the game may not have it as new yet
    static function rows():Array { var o:Array = []; if (SwlPadCfg.num("Settings.OurLore") == 0) return o; var a:Array = list(); for (var i:Number = 0; i < a.length; i++) o.push({id:FIRST - i, lore:a[i].id, name:a[i].name, colour:SwlPadArt.GOLD}); return o; }
    static function fresh():Number { if (SwlPadCfg.num("Settings.OurLore") == 0) return 0; var a:Array = list(); return a.length && getTimer() - a[0].at < LONG ? a[0].id : 0; }
    static function take(id:Number):Void { for (var i:Number = all.length - 1; i >= 0; i--) if (all[i].id == id) all.splice(i, 1); SwlPadLoreData.latest = id; } // the lore window opens at that one next
}
