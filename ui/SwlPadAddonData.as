// What one addon says about itself: its settings in groups, with their explanations. The DLL writes it into addon.xml when it is asked (page() in src/addons.h), as these texts are too long for bar.xml, which is read at every change.
// An older DLL does not answer: then its settings are taken from bar.xml, without groups and texts.
class SwlPadAddonData {
    static var LATE:Number = 700; static var TRIES:Number = 2; // ms until an answer counts as lost; how often to ask
    var name:String; var title:String; var about:String; var groups:Array; var commands:Array; var ready:Boolean; var waits:Boolean; var loading:Boolean; var n:Number; var at:Number; var tries:Number; var after:Function; // groups: [{name, rows}], after: called when something has come
    function SwlPadAddonData(f:Function) { after = f; name = title = about = ""; groups = []; commands = []; ready = waits = loading = false; n = at = tries = 0; }
    function open(s:String):Void { if (s != name) { name = s; title = about = ""; groups = []; commands = []; ready = false; } tries = 0; ask(); }
    function ask():Void { if (name == "") return; tries++; at = getTimer(); waits = true; SwlPadCfg.flush(); SwlPadCfg.seq++; n = SwlPadCfg.seq; _global.com.GameInterface.LogBase.Warning("SwlPad", "addon " + n + " " + name); }
    function frame(tick:Number):Void {
        if (!waits || loading || tick % 4 != 0) return; if (getTimer() - at > LATE) { if (tries < TRIES) { ask(); return; } waits = false; if (!ready) { plain(); after(); } return; }
        loading = true; var self:SwlPadAddonData = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.loading = false; if (ok && self.waits) self.take(x.firstChild); }; x.load("SwlPad/addon.xml");
    }
    static function text(s):String { return s == undefined ? "" : String(s); }
    function take(r:XMLNode):Void {
        while (r != null && r.nodeName != "Addon") r = r.nextSibling; var a:Object = r.attributes; if (r == null || Number(a.n) != n || a.k != name) return; waits = false; ready = true; title = text(a.t); about = text(a.i); commands = [];
        var by:Object = {}; var L:Array = text(a.g) == "" ? [] : a.g.split("|"); var o:Array = []; var g:Number; for (g = 0; g < L.length; g++) { o.push({name:L[g], rows:[]}); by["g" + L[g]] = o[g]; } var rest:Object = {name:L.length ? "More" : "", rows:[]};
        for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) {
            var b:Object = c.attributes; if (c.nodeName == "C") { commands.push({name:b.n, id:Number(b.d), help:text(b.h)}); continue; } if (c.nodeName != "O") continue;
            var e:Object = {key:"Addon." + name + "." + b.k, own:b.k, kind:b.y, low:Number(b.a), high:Number(b.b), step:Number(b.s), was:text(b.v), def:text(b.d), title:text(b.t), short_:text(b.n), about:text(b.i), notice:text(b.c), measured:text(b.m), state:text(b.z), wanted:b.e == undefined ? undefined : Number(b.e)};
            var to:Object = by["g" + b.g]; if (to == undefined) to = rest; to.rows.push(e);
        }
        o.push(rest); groups = []; for (g = 0; g < o.length; g++) if (o[g].rows.length) groups.push(o[g]); after();
    }
    function plain():Void { // from bar.xml, which has the settings of an addon only while it is on
        var o:Array = []; var A:Array = SwlPadCfg.ADDONS; var s:String = "Addon." + name + "."; for (var i:Number = 0; i < A.length; i++) if (A[i][1].substr(0, s.length) == s) o.push({key:A[i][1], own:A[i][1].substr(s.length), kind:A[i][2], low:A[i][4], high:A[i][5], step:A[i][6], was:String(A[i][3]), def:String(A[i][3]), title:SwlPadMenuRows.plain(A[i][0]), short_:"", about:"", notice:"", measured:"", state:""}); groups = o.length ? [{name:"", rows:o}] : []; ready = true;
    }

    // ---- a row that does something: kind "c", its default holds a chat command of the addon, as typed but without the slash ----
    function does(e:Object):Boolean { // false: the addon is not running, or does not know it
        var i:Number = e.def.indexOf(" "); var c:String = i < 0 ? e.def : e.def.substr(0, i); for (var k:Number = 0; k < commands.length; k++) if (commands[k].name == c && commands[k].id >= 100) { SwlPadCfg.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "command " + SwlPadCfg.seq + " " + commands[k].id + " " + (i < 0 ? "" : e.def.substr(i + 1))); return true; } return false;
    }

    // ---- values ----
    static function num(e:Object):Number { var v:Number = Number(SwlPadCfg.values[e.key] == undefined ? e.was : SwlPadCfg.values[e.key]); return isNaN(v) ? Number(e.def) : v; } // bar.xml is newer, but does not have those of an addon that is off
    static function changed(e:Object):Boolean { return e.kind != "c" && Math.abs(num(e) - Number(e.def)) > .001; }
    static function put(e:Object, v:Number):Void { e.was = String(v); SwlPadCfg.change(e.key, e.was); }
    static function words(e:Object, v:Number):String { return e.kind == "b" ? (v != 0 ? "On" : "Off") : String(v); }
    function wanted():Array { // the recommended settings that are not set, [{e, v}]
        var o:Array = []; for (var g:Number = 0; g < groups.length; g++) for (var i:Number = 0; i < groups[g].rows.length; i++) { var e:Object = groups[g].rows[i]; if (e.wanted != undefined && !isNaN(e.wanted) && Math.abs(num(e) - e.wanted) > .001) o.push({e:e, v:e.wanted}); } return o;
    }
    function advises():Boolean { for (var g:Number = 0; g < groups.length; g++) for (var i:Number = 0; i < groups[g].rows.length; i++) if (groups[g].rows[i].wanted != undefined) return true; return false; }
}
