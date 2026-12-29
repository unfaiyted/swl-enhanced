// The player's own values of the game's settings that we change, noted before the change, so that switching to the game's own controls can put them back (docs/native.md).
// They stand in one variable of ours that the game saves for each character with the settings themselves: "new" or "old", then ";name:own:set" for each. old: somebody who used us before there were notes.
import com.GameInterface.DistributedValue;
class SwlPadKept {
    static var NAME:String = "SwlPadKept";
    static function code(v:Object):String { if (typeof(v) == "boolean") return v ? "b1" : "b0"; return v == undefined ? "" : "n" + Number(v); } // the compiler takes "typeof(v) == x ? a : b" for the type of all that
    static function value(c:String):Object { return c.charAt(0) == "b" ? c == "b1" : Number(c.substr(1)); }
    static function read():Object { // {old, list:{name:{own, set}}}, or undefined while the game does not know our variable: new files, and it was not restarted yet
        var s:Object = DistributedValue.GetDValue(NAME); if (typeof(s) != "string") return undefined; var a:Array = String(s).split(";"); var o:Object = {old:a[0] == "old" || (a[0] == "none" && before()), list:{}};
        for (var i:Number = 1; i < a.length; i++) { var p:Array = a[i].split(":"); if (p.length == 3 && p[1] != "" && p[2] != "") o.list[p[0]] = {own:p[1], set:p[2]}; } return o;
    }
    static function before():Boolean { return DistributedValue.GetDValue("SwlPadChatProven") == "yes" || (typeof(DistributedValue.GetDValue("SwlPadTips")) == "string" && DistributedValue.GetDValue("SwlPadTips") != "none"); }
    static function write(o:Object):Void { var s:String = o.old ? "old" : "new"; for (var n:String in o.list) s += ";" + n + ":" + o.list[n].own + ":" + o.list[n].set; DistributedValue.SetDValue(NAME, s); }
    // Sets one of the game's values. What was there is the player's own, unless it is what we have set ourselves.
    static function put(name:String, v:Object):Void {
        var now:Object = DistributedValue.GetDValue(name); if (now != undefined && code(now) == code(v)) return; var o:Object = now == undefined ? undefined : read();
        if (o != undefined) { var e:Object = o.list[name]; o.list[name] = {own:e != undefined && e.set == code(now) ? e.own : code(now), set:code(v)}; write(o); } DistributedValue.SetDValue(name, v);
    }
    static function own(name:String, def:Object):Object { var e:Object = read().list[name]; return e == undefined ? def : value(e.own); }
    // Everything back. rows: [name, what we have there, the game's default, whether only we would set it so]: for what was already as we want it, and nobody noted
    static function back(rows:Array):Number {
        var o:Object = read(); if (o == undefined) return 0; var n:Number = 0; for (var i:Number = 0; i < rows.length; i++) { var r:Array = rows[i]; if (o.list[r[0]] == undefined && (o.old || r[3]) && r[2] != undefined && code(DistributedValue.GetDValue(r[0])) == code(r[1])) o.list[r[0]] = {own:code(r[2]), set:code(r[1])}; }
        for (var k:String in o.list) { var e:Object = o.list[k]; if (e.own == e.set || code(DistributedValue.GetDValue(k)) != e.set) continue; DistributedValue.SetDValue(k, value(e.own)); n++; } // another value: the player has changed it since
        DistributedValue.SetDValue(NAME, "new"); return n;
    }
}
