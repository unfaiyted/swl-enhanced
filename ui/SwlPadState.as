// state.xml is loaded in every step, but the DLL writes it only when something has changed, and puts a number in front (s, see numbered() in src/settings.h).
class SwlPadState {
    static var serial:String; static var calm:Number = 0; static var kept:Object; // the number of the last writing, how often it was taken in full since, and what the chat hears of in every step
    // True: nothing was written since, and what must go on in every step is done. A new number is taken in full three times, as a file can be read while it is being written; and twice a second everything is, whatever the number says. A DLL without a number: always
    static function same(b:SwlPadBar, a:Object):Boolean {
        if (a.s == undefined || a.s != serial || !b.linked) { serial = a.s; calm = 0; return false; } if (calm < 2) { calm++; return false; } if (a.c != b.cfgId || SwlPadStage.live || b.tick % 30 == 0) return false;
        chat(b); b.mouse.told(a.f); if (b.placing.up) b.placing.look(); return true;
    }
    static function hear(b:SwlPadBar, a:Object):Void { kept = {q:parseInt(a.q, 10), h:parseInt(a.h, 10), w:parseInt(a.w, 10), y:parseInt(a.y, 10)}; chat(b); }
    static function chat(b:SwlPadBar):Void { b.log.heard(kept.q); b.log.news(kept.h, kept.w); b.log.typed(kept.y); }
}
