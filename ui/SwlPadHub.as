// Controller main menu. Our own screens open directly; the game's windows open through their hotkey, tapped once by the DLL.
import com.GameInterface.DistributedValue;
class SwlPadHub {
    static var COLS:Number = 3; static var ROWS:Number = 4; static var W:Number = 600; static var H:Number = 286;
    static var PAGES:Array = ["Main", "Activities", "The game's own", "System"];
    static var ITEMS:Array = [ // per page: label, kind (s = our screen, k = hotkey, v = window variable, q = page of the quest window, w = the map, m = mark for the debug log, e = page of the mounts window), value
        [["Bags", "s", 2], ["Character", "s", 7], ["Abilities", "s", 8], ["Quests", "s", 4], ["Map", "w", 0], ["Teleport", "s", 6], ["Return to Agartha", "r", 0], ["Mounts and pets", "e", 0], ["Chat", "s", 15]],
        [["Group finder", "k", "SHIFT+V"], ["Challenges", "k", "SHIFT+J"], ["Mission reports", "q", "reports"], ["Friends", "k", "SHIFT+F"], ["Cabal", "k", "SHIFT+G"], ["Auction house", "k", "H"], ["Crafting", "k", "Y"], ["Agents", "k", "P"], ["Emotes", "e", 2], ["Dressing room", "k", "SHIFT+I"], ["Achievements and lore", "k", "L"]],
        [["Bags", "k", "I"], ["Journal", "k", "J"], ["Character sheet", "v", "character_sheet"], ["Ability window", "k", "N"], ["Teleport window", "k", "SHIFT+T"], ["Full map", "k", "M"], ["Mounts and pets window", "k", "SHIFT+P"], ["Emotes window", "k", "O"], ["Game menu", "k", "ESC"]],
        [["Controller settings", "s", 1], ["Addons", "a", 0], ["Move the HUD", "s", 13], ["Reload the UI", "k", "CTRL+SHIFT+F1"], ["Mark for the debug log", "m", 0]]];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var sel:Number; var tiles:Array; var tabs:Array;
    function SwlPadHub(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = sel = 0; tiles = []; tabs = []; mc._visible = false; SwlPadArt.panel(mc, W, H, "Menu");
        tabs = SwlPadArt.strip(mc, "tab", 20, 44, W - 40, 5, PAGES);
        for (var i:Number = 0; i < COLS * ROWS; i++) {
            var t:MovieClip = SwlPadArt.clip(mc, "t" + i); t._x = 20 + (i % COLS) * 189; t._y = 82 + Math.floor(i / COLS) * 40; SwlPadArt.box(t, 0, 0, 182, 34, 7, 0x1A212D, 90);
            var hot:MovieClip = SwlPadArt.clip(t, "hot"); SwlPadArt.box(hot, 0, 0, 182, 34, 7, 0x2F6FC4, 100); SwlPadArt.text(t, "t", 0, 6, 182, 14, "center", true, 0xFFFFFF); tiles.push(t);
        }
        SwlPadHint.line(mc, "help", 14, H - 34, W - 28, 13, "center", false, 0x9FB2CC, "Cross: open     Square: map     Circle: close");
    }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = v; if (v) { SwlPadArt.place(mc, W, H); redraw(); } }
    function press(b:Number):Void {
        var n:Number = ITEMS[page].length; var row:Number = Math.floor(sel / COLS); var last:Number = Math.floor((n - 1) / COLS); var c:Number = sel % COLS;
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { page = (page + (b == SwlPadMenu.L1 ? PAGES.length - 1 : 1)) % PAGES.length; sel = 0; }
        else if (b == SwlPadMenu.LEFT) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.RIGHT) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.UP) sel = Math.min(n - 1, (row == 0 ? last : row - 1) * COLS + c); else if (b == SwlPadMenu.DOWN) sel = Math.min(n - 1, (row == last ? 0 : row + 1) * COLS + c);
        else if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; }
        else if (b == SwlPadMenu.CROSS) {
            var e:Array = ITEMS[page][sel]; if (e[1] == "s") { host.showScreen(e[2]); return; }
            if (e[1] == "a") { host.menu.page = host.menu.pages.length - 1; host.showScreen(1); return; }
            if (e[1] == "q") { host.quests.focus(e[2]); host.showScreen(4); return; }
            if (e[1] == "w") { SwlPadMapWin.start(); return; }
            if (e[1] == "e") { host.screens[22].tab = e[2]; host.showScreen(22); return; }
            if (e[1] == "r") SwlPadTravel.recall(host); if (e[1] == "m") SwlPadData.mark(host);
            if (e[1] == "v") DistributedValue.SetDValue(e[2], true);
            host.showScreen(0); SwlPadCfg.tap(e[1] == "k" ? e[2] : "NONE"); return;
        }
        redraw();
    }
    function redraw():Void {
        for (var p:Number = 0; p < tabs.length; p++) SwlPadArt.lit(tabs[p], p == page);
        for (var i:Number = 0; i < tiles.length; i++) { var e:Array = ITEMS[page][i]; tiles[i]._visible = e != undefined; tiles[i].t.text = e == undefined ? "" : e[0]; tiles[i].hot._visible = i == sel; }
    }
    function frame():Void {}
}
