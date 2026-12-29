// The game's three quick items (Shift + 1 to 3): places that point at something in the bags or among the mission items. Choosing what they point at, as dragging onto the game's own ability bar does.
import com.GameInterface.Game.Shortcut;
class SwlPadQuick {
    static var MANY:Number = 3; static var WAIT:Number = 3000; // ms for the game to answer
    static var due:Object; // what was asked for and has not been seen yet: {n, id, pos, name, at}, id undefined: to be empty
    static function place(n:Number):Number { return SwlPadBar.inst.pocketBase + n; }
    static function at(n:Number):Object { var s:Object = Shortcut.m_ShortcutList[place(n)]; if (s == undefined) return undefined; var v = new com.GameInterface.Inventory(s.m_InventoryId); var it:Object = v.GetItemAt(s.m_InventoryPos); return it == undefined ? undefined : {id:s.m_InventoryId, pos:s.m_InventoryPos, name:it.m_Name}; }
    static function holds(n:Number, id:Object, pos:Number):Boolean { var o:Object = at(n); return o != undefined && o.pos == pos && o.id.Equal(id); }
    static function of(id:Object, pos:Number):Number { for (var n:Number = 0; n < MANY; n++) if (holds(n, id, pos)) return n; return -1; } // which one it is, -1: none
    static function rows(id:Object, pos:Number):Array {
        var a:Array = []; var is:Number = of(id, pos); for (var n:Number = 0; n < MANY; n++) { var o:Object = at(n); a.push({id:"q" + n, name:(n + 1) + ":  " + (o == undefined ? "empty" : o.name)}); } if (is > -1) a.push({id:"q9", name:"Take it off " + (is + 1)}); return a;
    }
    static function put(n:Number, id:Object, pos:Number, name:String):Void {
        if (holds(n, id, pos)) { due = {n:n, id:id, pos:pos, name:name, at:getTimer()}; return; } for (var i:Number = 0; i < MANY; i++) if (i == n ? Shortcut.m_ShortcutList[place(i)] != undefined : holds(i, id, pos)) Shortcut.RemoveFromShortcutBar(place(i)); // one thing has one place, as in the game
        var S:Object = Shortcut; S.AddItem(place(n), id, pos); due = {n:n, id:id, pos:pos, name:name, at:getTimer()}; SwlPadBar.say("quick item " + (n + 1) + ": asked for " + (id.GetType()) + "/" + pos);
    }
    static function off(id:Object, pos:Number):Void { var n:Number = of(id, pos); if (n < 0) return; Shortcut.RemoveFromShortcutBar(place(n)); due = {n:n, at:getTimer()}; }
    static var seen:String;
    static function watch():Void { // the game fills them by itself, too, for example with a mission item: the log says when, by the kind of bag and the place in it
        var a:Array = []; for (var n:Number = 0; n < MANY; n++) { var o:Object = at(n); a.push(o == undefined ? "-" : o.id.GetType() + "/" + o.pos); } var s:String = a.join(", "); if (s == seen) return; seen = s; SwlPadBar.say("quick items: " + s);
    }
    static function news():Object { // {text, bad} once it is known how it went, otherwise undefined
        if (due == undefined) return undefined; var d:Object = due; var well:Boolean = d.id == undefined ? at(d.n) == undefined : holds(d.n, d.id, d.pos); if (!well && getTimer() - d.at < WAIT) return undefined; due = undefined; SwlPadBar.say("quick item " + (d.n + 1) + ": " + (well ? "done" : "the game did not do it"));
        if (!well) return {text:"The game did not change quick item " + (d.n + 1) + ".", bad:true}; if (d.id == undefined) return {text:"Quick item " + (d.n + 1) + " is empty now.", bad:false};
        return {text:d.name + " is quick item " + (d.n + 1) + "." + (SwlPadCfg.onBar("SHIFT+" + (d.n + 1)) > 0 ? "" : " It has no hotbar slot yet: Settings > Hotbar."), bad:false};
    }
}
