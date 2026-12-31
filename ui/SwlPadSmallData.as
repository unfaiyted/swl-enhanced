// What one addon says of itself, for the page of the small UI: its settings in groups with their explanations, from addon.xml, which the DLL writes when it is asked. The large UI has a class of its own for it.
class SwlPadSmallData {
    static var LATE:Number = 700; static var TRIES:Number = 2; var host:SwlPadSmall; var id:String; var ready:Boolean; var groups:Array; var commands:Array; var waits:Boolean; var loading:Boolean; var n:Number; var at:Number; var tries:Number; var after:Function; // groups: [{name, rows}]
    function SwlPadSmallData(h:SwlPadSmall, f:Function) { host = h; after = f; id = ""; ready = waits = loading = false; groups = []; commands = []; }
    function open(s:String):Void { if (s != id) { id = s; ready = false; groups = []; commands = []; } tries = 0; ask(); }
    function ask():Void { tries++; at = getTimer(); waits = true; SwlPadSmall.send("addon", id); n = SwlPadSmall.seq; }
    function frame():Void {
        if (!waits || loading || host.tick % 4 != 0) return; if (getTimer() - at > LATE) { if (tries < TRIES) { ask(); return; } waits = false; if (!ready) { plain(); ready = true; after(); } return; }
        loading = true; var self:SwlPadSmallData = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.loading = false; if (ok && self.waits) self.take(x.firstChild); }; x.load("SwlPad/addon.xml");
    }
    static function text(s):String { return s == undefined ? "" : String(s); }
    function take(r:XMLNode):Void {
        while (r != null && r.nodeName != "Addon") r = r.nextSibling; var a:Object = r.attributes; if (r == null || Number(a.n) != n || a.k != id) return; waits = false; ready = true; commands = [];
        var L:Array = text(a.g) == "" ? [] : a.g.split("|"); var o:Array = []; var by:Object = {}; for (var g:Number = 0; g < L.length; g++) { o.push({name:L[g], rows:[]}); by["g" + L[g]] = o[g]; } var rest:Object = {name:L.length ? "More" : "", rows:[]};
        for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) { var b:Object = c.attributes; if (c.nodeName == "C") { commands.push({name:b.n, id:Number(b.d), help:text(b.h)}); continue; } if (c.nodeName != "O") continue;
            var to:Object = by["g" + b.g]; if (to == undefined) to = rest; to.rows.push({key:"Addon." + id + "." + b.k, name:text(b.t), kind:b.y, def:b.y == "c" ? text(b.d) : Number(b.d), was:Number(b.v), low:Number(b.a), high:Number(b.b), step:Number(b.s), about:text(b.i), notice:text(b.c), measured:text(b.m), state:text(b.z), short_:text(b.n), wanted:b.e == undefined ? undefined : Number(b.e)}); }
        o.push(rest); groups = []; for (var i:Number = 0; i < o.length; i++) if (o[i].rows.length) groups.push(o[i]); after();
    }
    function plain():Void { // the DLL did not answer: from bar.xml, which has them only while the addon is on
        var o:Array = []; var s:String = "Addon." + id + "."; for (var i:Number = 0; i < host.addons.length; i++) { var a:Object = host.addons[i]; if (a.key.substr(0, s.length) == s) o.push({key:a.key, name:a.title, kind:a.kind, def:a.def, was:a.def, low:a.low, high:a.high, step:a.step, about:"", notice:"", measured:"", state:"", short_:""}); } groups = o.length ? [{name:"", rows:o}] : [];
    }
    function num(e:Object):Number { var v:Number = host.num(e.key, e.was); return isNaN(v) ? Number(e.def) : v; }
    function put(e:Object, v:Number):Void { e.was = v; host.change(e.key, String(v)); }
    function wanted():Array { var o:Array = []; for (var g:Number = 0; g < groups.length; g++) for (var i:Number = 0; i < groups[g].rows.length; i++) { var e:Object = groups[g].rows[i]; if (e.wanted != undefined && !isNaN(e.wanted) && Math.abs(num(e) - e.wanted) > .001) o.push(e); } return o; } // the recommended settings that are not set
    function advises():Boolean { for (var g:Number = 0; g < groups.length; g++) for (var i:Number = 0; i < groups[g].rows.length; i++) if (groups[g].rows[i].wanted != undefined) return true; return false; }
    function recommend():Number { var L:Array = wanted(); for (var i:Number = 0; i < L.length; i++) put(L[i], L[i].wanted); return L.length; }
    function does(e:Object):Boolean { // a row that does something: its default is a chat command of the addon. false: that does not run
        var s:String = String(e.def); var i:Number = s.indexOf(" "); var c:String = i < 0 ? s : s.substr(0, i); for (var k:Number = 0; k < commands.length; k++) if (commands[k].name == c && commands[k].id >= 100) { SwlPadSmall.send("command", commands[k].id + " " + (i < 0 ? "" : s.substr(i + 1))); return true; } return false;
    }
}
