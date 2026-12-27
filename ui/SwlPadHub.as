// Controller main menu. Our own screens open directly; the game's windows open through their hotkey, tapped once by the DLL.
import com.GameInterface.DistributedValue;
class SwlPadHub {
    static var COLS:Number = 3; static var W:Number = 600; static var H:Number = 492;
    static var ITEMS:Array = [ // label, kind (s = our screen, k = hotkey, v = window variable, q = page of the quest window), value
        ["Bags", "s", 2], ["Character", "s", 7], ["Abilities", "s", 8], ["Quests", "s", 4], ["Map", "k", "M"], ["Teleport", "s", 6], ["Pets and mounts", "k", "SHIFT+P"], ["Dressing room", "k", "SHIFT+I"], ["Achievements and lore", "k", "L"],
        ["Group finder", "k", "SHIFT+V"], ["Challenges", "k", "SHIFT+J"], ["Agents", "k", "P"], ["Crafting", "k", "Y"], ["Auction house", "k", "H"], ["Emotes", "k", "O"], ["Friends", "k", "SHIFT+F"], ["Cabal", "k", "SHIFT+G"], ["The game's own bags", "k", "I"], ["The game's own journal", "k", "J"], ["Mission reports", "q", "reports"], ["Return to Agartha", "r", 0], ["The game's character sheet", "v", "character_sheet"], ["The game's ability window", "k", "N"],
        ["Controller settings", "s", 1], ["Chat", "s", 15], ["Addons", "a", 0], ["Move the HUD", "s", 13], ["Game menu", "k", "ESC"], ["Reload the UI", "k", "CTRL+SHIFT+F1"]];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var sel:Number; var tiles:Array;
    function SwlPadHub(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = 0; tiles = []; mc._visible = false; SwlPadArt.panel(mc, W, H, "Menu");
        for (var i:Number = 0; i < ITEMS.length; i++) {
            var t:MovieClip = SwlPadArt.clip(mc, "t" + i); t._x = 20 + (i % COLS) * 189; t._y = 50 + Math.floor(i / COLS) * 40; SwlPadArt.box(t, 0, 0, 182, 34, 7, 0x1A212D, 90);
            var hot:MovieClip = SwlPadArt.clip(t, "hot"); SwlPadArt.box(hot, 0, 0, 182, 34, 7, 0x2F6FC4, 100); SwlPadArt.text(t, "t", 0, 6, 182, 14, "center", true, 0xFFFFFF).text = ITEMS[i][0]; tiles.push(t);
        }
        SwlPadHint.line(mc, "help", 14, H - 32, W - 28, 13, "center", false, 0x9FB2CC, "Cross: open     Circle: close");
    }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = v; if (v) { SwlPadArt.place(mc, W, H); redraw(); } }
    function press(b:Number):Void {
        var n:Number = ITEMS.length; var row:Number = Math.floor(sel / COLS); var last:Number = Math.floor((n - 1) / COLS); var c:Number = sel % COLS;
        if (b == SwlPadMenu.LEFT) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.RIGHT) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.UP) sel = Math.min(n - 1, (row == 0 ? last : row - 1) * COLS + c); else if (b == SwlPadMenu.DOWN) sel = Math.min(n - 1, (row == last ? 0 : row + 1) * COLS + c);
        else if (b == SwlPadMenu.CROSS) {
            var e:Array = ITEMS[sel]; if (e[1] == "s") { host.showScreen(e[2]); return; }
            if (e[1] == "a") { host.menu.page = host.menu.pages.length - 1; host.showScreen(1); return; }
            if (e[1] == "q") { host.quests.focus(e[2]); host.showScreen(4); return; }
            if (e[1] == "r") SwlPadTravel.recall(host);
            if (e[1] == "v") DistributedValue.SetDValue(e[2], true);
            host.showScreen(0); SwlPadCfg.tap(e[1] == "k" ? e[2] : "NONE"); return;
        }
        redraw();
    }
    function redraw():Void { for (var i:Number = 0; i < tiles.length; i++) tiles[i].hot._visible = i == sel; }
    function frame():Void {}
}
