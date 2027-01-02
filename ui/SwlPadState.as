// state.xml is loaded in every step, but the DLL writes it only when something has changed, and puts a number in front (s, see numbered() in src/settings.h).
class SwlPadState {
    static var serial:String; static var calm:Number = 0; static var kept:Object; // the number of the last writing, how often it was taken in full since, and what the chat hears of in every step
    // True: nothing was written since, and what must go on in every step is done. A new number is taken in full three times, as a file can be read while it is being written; and twice a second everything is, whatever the number says. A DLL without a number: always
    static function same(b:SwlPadBar, a:Object):Boolean {
        if (b.tick % 30 == 11) screen(b); if (a.r != undefined) SwlPadMode.told(b, a.r); if (a.s == undefined || a.s != serial || !b.linked) { serial = a.s; calm = 0; return false; } if (calm < 2) { calm++; return false; } if (a.c != b.cfgId || SwlPadStage.live || b.tick % 30 == 0) return false;
        if (b.tick % 4 == 0 || kept.h !== b.log.last) chat(b); /* lines that wait to be fetched are asked for in every step, the rest is as it was */ b.mouse.told(a.f); if (b.placing.up) b.placing.look(); return true;
    }
    // Slots of the hotbar that the UI works for: u counts their presses, i is the latest. We look only every other frame, so there may have been more than one since: v has up to three before it, oldest first, 0 for none. Each is done once, in order. A DLL without v: only the latest, as ever
    static function used(b:SwlPadBar, a:Object, u:Number):Void {
        var was:Number = b.uses; b.uses = u; if (was == undefined || !(u > was)) return; var l:Array = u - was > 1 && a.v != undefined ? a.v.split(" ") : []; l.push(a.i); for (var i:Number = Math.max(0, l.length - (u - was)); i < l.length; i++) { var id:Number = parseInt(l[i], 10); if (id > 0) b.useItem(id); }
    }
    static var wide:Number; static var high:Number; static function screen(b:SwlPadBar):Void { // another resolution, or the Deck on a television: everything takes its place, in the sizes that count there
        var v:Object = Stage["visibleRect"]; if (v.width == wide && v.height == high) return; var first:Boolean = wide == undefined; wide = v.width; high = v.height; if (first || SwlPadCfg.values["Settings.Mode"] == undefined) return; if (SwlPadSizes.put(SwlPadCfg.values)) SwlPadCfg.nums = {}; b.applyConfig();
    }
    static var INSIDE:Array = ["loot", "prompt", "game", "scene", "swap", "ask"]; // parts of our screens that put a mark into a window of the game
    static function pictures(b:SwlPadBar):Void { // another kind of controller, or the setting: all buttons on the screen are drawn anew, at once
        SwlPadBar.say("buttons: " + (SwlPadHint.xbox ? "Xbox" : "PlayStation")); SwlPadHint.repaint(b.root); b.keys.drop(undefined, 0); var S:Array = b.screens; for (var i:Number = 1; i < S.length; i++) { away(S[i]); for (var k:Number = 0; k < INSIDE.length; k++) away(S[i][INSIDE[k]]); }
        for (var v:String in SwlPadCfg.values) { b.applyConfig(); if (b.shown > 0) S[b.shown].redraw(); break; } // with the names in plain texts; not before the settings are there
    }
    static function away(o:Object):Void { for (var k:String in o) if (typeof(o[k]) == "movieclip" && o[k]._name == "swlpadmark") SwlPadHint.repaint(o[k]); }
    static function hear(b:SwlPadBar, a:Object):Void { if (SwlPadHint.pads(a.b)) pictures(b); b.map.signs.news = a.mk; kept = {q:parseInt(a.q, 10), h:parseInt(a.h, 10), w:parseInt(a.w, 10), y:parseInt(a.y, 10), e:parseInt(a.en, 10)}; chat(b); }
    static function chat(b:SwlPadBar):Void { b.log.post.heard(kept.q, kept.e); b.log.news(kept.h, kept.w); b.log.typed(kept.y); }
}
