// One thing that can be moved with the mouse (SwlPadMove): a display of the game (SwlPadPlaces), or of ours a hotbar, the bar of the dodge or the small button. Where it is, putting it somewhere, its size, back to its place, and what to remember for "Undo".
// put() and size() show it at once; done() then writes it down, once for a whole drag.
import com.GameInterface.DistributedValue;
class SwlPadMovePart {
    var host:Object; var kind:String; var p:Array; var q:Array; var n:Number; var id:Number; var name:String; var seen:Boolean; var asked:Boolean; var grew:Boolean; // host: the small UI (SwlPadSmall), in a clip of its own; asked: chosen from the list of what is not there now; kind: "game", "map", "bar", "dodge", "button" or "text"; p: the row of SwlPadPlaces; q: that of SwlPadMessages; n: which hotbar; id: for the names of its clips; seen: is it on the screen now?
    var a:Object; var box:MovieClip; var tag:MovieClip; var drawn:String; var wide:Number; var high:Number; var dx:Number; var dy:Number; var spot:Object; var room:Number; var ex:String; // for SwlPadMove: the area, its frame, its name with its size and where it stands, and as what it was drawn. ex: its example, "" while the real thing is there
    function SwlPadMovePart(h:Object, k:String, label:String) { host = h; kind = k; name = label; seen = true; }
    static function all(h:Object):Array { // what there is, ours first
        var o:Array = []; var t:SwlPadMovePart; var i:Number; var D:Object = h.desk() ? desk() : undefined; for (i = 0; i < D.rows.length; i++) if (D.rows[i] != undefined) { t = new SwlPadMovePart(h, "bar", "Hotbar " + (i + 1)); t.n = i; o.push(t); }
        o.push(new SwlPadMovePart(h, "dodge", "Dodge"), new SwlPadMovePart(h, "button", "Small button")); for (i = 0; i < SwlPadPlaces.PARTS.length; i++) { var p:Array = SwlPadPlaces.PARTS[i]; if (p[1] == "UltimateAbility" && SwlPadPlaces.module(p[1]) == undefined) continue; /* the game has switched that one off for everybody: it is on the ability bar */ t = new SwlPadMovePart(h, p[1] == "" ? "map" : "game", plain(p[0])); t.p = p; o.push(t); }
        for (i = 0; i < 8; i++) { var q:Array = h.texts.parts()[i]; if (q == undefined) break; t = new SwlPadMovePart(h, "text", q[1]); t.q = q; o.push(t); } return o; // the game's messages, see SwlPadMessages
    }
    static function plain(s:String):String { if (s.substr(0, 11) == "The game's ") s = s.substr(11); return s.charAt(0).toUpperCase() + s.substr(1); } // here nothing of ours has the same name
    static function desk():Object { return _global.SwlPadDesk.inst; } // the clip of the hotbars. All clips share one space for class names
    function row():Object { return desk().rows[n]; }
    function module():MovieClip { var m:MovieClip = SwlPadPlaces.module(p[1]); return m == null ? undefined : m; }
    function look():Boolean { // is it on the screen?
        if (kind == "game") { var m:MovieClip = module(); return m != undefined && m._visible && m._alpha > 0 && extent() != undefined; } if (kind == "text") return host.texts.live(q) != undefined; if (kind == "dodge") return host.dodgeOn(); if (kind == "button") return host.num("HUD.MouseButton", 1) != 0; return true;
    }

    function example():String { // what to draw as an example: "" if the real thing is there
        if (kind == "text") return host.texts.live(q) == undefined ? q[3] : ""; if (kind != "game" || !(asked || SwlPadPlaces.empty(p))) return ""; if (look() && !SwlPadPlaces.empty(p)) return ""; return SwlPadPlaces.RARE[p[2]] != undefined ? SwlPadPlaces.RARE[p[2]][4] : name;
    }

    // ---- where it is ----
    function area():Object {
        if (kind == "bar") { var r:Object = row(); var w:Number = r.width_() * r.k / 2; var h:Number = r.tall() / 2; return {xMin:r.x - w, xMax:r.x + w, yMin:r.y - h, yMax:r.y + h}; } if (kind == "dodge") return host.dodge.area(); if (kind == "button") return host.button.area(); if (kind == "map") return SwlPadPlaces.area(p); if (kind == "text") { var l:Object = host.texts.live(q); return l == undefined ? host.texts.area(q) : l; }
        var b:Object = extent(); if (b != undefined) return b;
        if (SwlPadPlaces.RARE[p[2]] != undefined) return SwlPadPlaces.stand(p); var o:Object = SwlPadPlaces.usual(p); return p[2] == "MissionTracker" ? SwlPadPlaces.quests(o.x, o.y, o.k) : {xMin:o.x, xMax:o.x + o.w, yMin:o.y, yMax:o.y + o.h};
    }
    function extent():Object { // of a display of the game: what the game itself takes for it, if it says so, as a display holds more than one sees. undefined: there is nothing of it now
        var e:MovieClip = module().m_EditModeMask; var b:Object = e._visible && e._width > 4 && !SwlPadPlaces.empty(p) ? e.getBounds(_root) : SwlPadPlaces.area(p); return b.xMax - b.xMin > 4 && b.yMax - b.yMin > 4 && b.xMin < 100000 ? b : undefined;
    }
    function pos():Object { // its own point: whatever it is moved by, this moves by as much
        if (kind == "bar") return {x:row().x, y:row().y}; if (kind == "dodge") return {x:host.dodge.mc._x, y:host.dodge.mc._y}; if (kind == "button") return {x:host.button.mc._x, y:host.button.mc._y}; if (kind == "text") return {x:host.texts.get(q[0], "X"), y:host.texts.get(q[0], "Y")}; if (kind == "map") return {x:-SwlPadPlaces.num("MinimapRightOffset", 0), y:SwlPadPlaces.num("MinimapTopOffset", 25)};
        var m:MovieClip = module(); if (m != undefined) return {x:m._x, y:m._y}; if (SwlPadPlaces.RARE[p[2]] != undefined) { var r:Object = SwlPadPlaces.stand(p); return {x:r.xMin, y:r.yMin}; } return SwlPadPlaces.usual(p); // not loaded now: where the game will put it
    }
    function put(x:Number, y:Number):Void {
        if (kind == "bar") row().put(x, y); else if (kind == "dodge") { host.dodge.auto = false; host.dodge.put(x, y); } else if (kind == "button") host.button.put(x, y); else if (kind == "text") { text("X", x); text("Y", y); shift(); } else if (kind == "map") SwlPadPlaces.map(Math.max(0, y), Math.max(0, -x));
        else { var m:MovieClip = module(); if (m == undefined) SwlPadPlaces.put(p, x, y); else { m._x = x; m._y = y; } }
    }
    function scales():Boolean { return kind == "text" ? q[2] != "p" : kind != "button"; } // the game draws hints, rewards and lore in one size for all
    function text(what:String, v:Number):Void { host.values["Moved." + q[0] + what] = String(Math.round(v)); }
    function shift():Void { host.texts.read(true); host.texts.apply(false); } // at once
    function scale():Number { return kind == "bar" ? desk().num("Size", n) : kind == "dodge" ? host.dodge.size() : kind == "button" ? 100 : kind == "text" ? host.texts.get(q[0], "Scale") : SwlPadPlaces.num(p[2] + "Scale", 100); }
    function size(v:Number):Void { // in percent
        v = Math.max(50, Math.min(200, Math.round(v))); if (kind == "bar") { desk().values[desk().own("Size" + letter())] = String(v); row().scale(); grew = true; } else if (kind == "dodge") { var o:Object = pos(); host.values[host.dodgeKey("Size")] = String(v); host.dodge.place(); put(o.x, o.y); } else if (kind == "text") { text("Scale", v); shift(); } else if (kind != "button") SwlPadPlaces.size(p, v); // the game then lays all of its own out anew
    }
    function letter():String { return "ABCDE".charAt(n); }
    static function part(v:Number, of:Number):String { return String(Math.round(v / of * 10000) / 10); } // in thousandths of the screen, so that it stays where it was on another one
    function done():Void {
        var v:Object = Stage["visibleRect"]; var o:Object = pos(); if (kind == "bar") { if (grew) desk().set(desk().own("Size" + letter()), String(scale())); grew = false; desk().store(); } else if (kind == "button") host.button.store(); else if (kind == "text") { host.change("Moved." + q[0] + "X", String(o.x)); host.change("Moved." + q[0] + "Y", String(o.y)); if (scales()) host.change("Moved." + q[0] + "Scale", String(scale())); } else if (kind == "map") SwlPadPlaces.map(o.y, -o.x);
        else if (kind == "dodge") { var S:Array = [["Size", String(scale())], ["Y", part(o.y - v.y, v.height)], ["X", part(o.x - v.x, v.width)]]; for (var i:Number = 0; i < 3; i++) host.change(host.dodgeKey(S[i][0]), S[i][1]); }
        else { SwlPadPlaces.put(p, o.x, o.y); if (p[1] == "AbilityBar") module()["m_InitialY"] = o.y; /* as the game does it after its own dragging */ }
        if (p != undefined) meant();
    }
    static function meant():Void { // the game forgets all places at the next login if they were made for another resolution, and only its own reset says for which. So whoever changed it and arranges things anew would lose them
        var now:Object = DistributedValue.GetDValue("DisplayResolution"); if (typeof(now) == "object") DistributedValue.SetDValue("CustomGUIResolution", now);
    }

    // ---- back to its place, and Undo ----
    function home():Void {
        if (kind == "bar") { desk().set(desk().own("PosX" + letter()), "-1"); desk().set(desk().own("Size" + letter()), "100"); desk().apply(); } else if (kind == "dodge") { host.change(host.dodgeKey("Size"), "100"); host.change(host.dodgeKey("X"), "-1"); }
        else if (kind == "button") { host.change("HUD.MouseButtonX", "717"); host.change("HUD.MouseButtonY", "-1"); host.button.place(); } else if (kind == "text") { back(usual()); } else SwlPadPlaces.reset(p);
    }
    function usual():Array { var o:Array = [["Moved." + q[0] + "X", "0"], ["Moved." + q[0] + "Y", "0"]]; if (scales()) o.push(["Moved." + q[0] + "Scale", "100"]); return o; }
    function keep():Array { // what back() needs: [name, value] of all that done() and home() change
        var o:Array = []; var K:Array; var i:Number; if (p != undefined) { K = p[2] == "Minimap" ? ["Scale", "TopOffset", "RightOffset"] : ["Scale", "X", "Y"]; for (i = 0; i < 3; i++) o.push([p[2] + K[i], DistributedValue.GetDValue(p[2] + K[i])]); return o; }
        var V:Object = host.values; if (kind == "bar") { V = desk().values; K = []; for (i = 0; i < 5; i++) for (var j:Number = 0; j < 3; j++) K.push([desk().own(["Size", "PosX", "PosY"][j] + "ABCDE".charAt(i)), ["100", "-1", "0"][j]]); } // all of them: moving one gives the others a place of their own, too
        else K = kind == "text" ? usual() : kind == "button" ? [["HUD.MouseButtonX", "717"], ["HUD.MouseButtonY", "-1"]] : [[host.dodgeKey("Size"), "100"], [host.dodgeKey("Y"), "0"], [host.dodgeKey("X"), "-1"]];
        for (i = 0; i < K.length; i++) o.push([K[i][0], V[K[i][0]] == undefined ? K[i][1] : V[K[i][0]]]); return o;
    }
    function back(o:Array):Void {
        var i:Number; if (p != undefined) { for (i = 0; i < o.length; i++) DistributedValue.SetDValue(o[i][0], o[i][1]); if (kind == "map") SwlPadPlaces.map(o[1][1], o[2][1]); else SwlPadPlaces.again(p); return; }
        if (kind == "bar") { for (i = 0; i < o.length; i++) if (desk().values[o[i][0]] != o[i][1]) desk().set(o[i][0], o[i][1]); desk().apply(); return; } for (i = 0; i < o.length; i++) if (kind != "text" || (host.values[o[i][0]] == undefined ? (i == 2 ? "100" : "0") : host.values[o[i][0]]) != o[i][1]) host.change(o[i][0], o[i][1]); if (kind == "text") shift(); if (kind == "button") host.button.place();
    }
}
