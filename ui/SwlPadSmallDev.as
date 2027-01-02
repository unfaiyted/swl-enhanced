// What the developer's tool, tools/dev, may do with the page of the small UI: open and close it, choose a tab and mark a row, to look at it (docs/stage.md). Nothing here changes a setting or presses a button of ours. The orders come in say.xml, as for the large UI.
class SwlPadSmallDev {
    static var seq:Number = 0; static var ours:Boolean = false; // ours: the tool has opened it, so the tool's end closes it
    static function run(host:SwlPadSmall, n:Number, words:String):Void { if (isNaN(n) || words == "stop") return; var no:String = does(host, words.split(" ")); if (no == "") line(n + " ok"); line(n + (no == "" ? " over" : " no " + no)); }
    static function line(s:String):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "dev " + seq + " " + s); }
    static function does(host:SwlPadSmall, w:Array):String { // "" or why not
        var p:SwlPadSmallPage = host.page; if (!p.open) ours = false; if (w[0] != "page") return "not known here"; if (w[1] == "end") { if (ours) p.shut(); ours = false; return ""; } if (w[1] == "close") { p.shut(); ours = false; return ""; }
        if (w[1] == "open") { if (SwlPadSmall.hidden) return "a cutscene"; var list:Boolean = w[2] == "settings" || w[2] == "addons" || w[2] == "hotbars"; if (!list && !(p.addon(w[2]).main)) return "no such page"; if (!p.open) { p.show(list ? w[2] : "addons"); ours = true; } if (list) p.go(w[2]); else p.go("addon", w[2]); return ""; }
        if (!p.open) return "the page is not open"; var k:Number = Number(w[2]); if (w[1] == "tab") { if (p.view != "addon" || !(k >= 1 && k <= p.data.groups.length)) return "no such tab"; p.turnTo(k - 1); return ""; }
        if (w[1] != "row") return "not known here"; var L:Array = p.rows(); if (isNaN(k)) for (var i:Number = 0; i < L.length; i++) if (named(L[i].key) == w[2]) { k = i + 1; break; } if (isNaN(k) || k < 1 || k > L.length || L[k - 1].head != undefined) return "no such row"; p.top = Math.max(0, Math.min(L.length - SwlPadSmallPage.ROWS, k - 1 - Math.floor(SwlPadSmallPage.ROWS / 2))); p.over = k - 1 - p.top; p.redraw(); return "";
    }
    static function named(key:String):String { return key == undefined ? "" : key.substr(key.lastIndexOf(".") + 1).toLowerCase(); } // "Addon.looks.Falls" is "falls": a place in the list changes with every new setting, the name does not
}
