// Quest window: active and paused quests, with goals and story text.
import com.GameInterface.QuestsBase;
class SwlPadQuests {
    static var W:Number = 760; static var H:Number = 476; static var ROWS:Number = 13; static var RH:Number = 26; static var LW:Number = 290;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var sel:Number; var top:Number; var list:Array; var tabs:Array; var lines:Array; var name:TextField; var meta:TextField; var body:TextField; var help:TextField; var thumb:MovieClip; var sure:Number; var want:Number; var shownText:String;
    function SwlPadQuests(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = 0; sel = 0; top = 0; list = []; tabs = []; lines = []; sure = 0; mc._visible = false; SwlPadArt.panel(mc, W, H, "Quests");
        for (var i:Number = 0; i < 2; i++) tabs.push(SwlPadArt.tab(mc, "tab" + i, 20 + i * 100, 44, 95, i ? "Paused" : "Active"));
        for (var r:Number = 0; r < ROWS; r++) {
            var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._x = 20; l._y = 80 + r * RH; var h:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(h, 0, 0, LW, RH - 2, 6, 0x27415F, 100);
            var d:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(d, 5, 8, 8, 8, 4, 0xFFD24A, 100); lines.push({mc:l, hot:h, star:d, name:SwlPadArt.text(l, "n", 17, 3, LW - 20, 13, "left", false, 0xE6EDF7)});
        }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, LW + 24, 0, 3, 100, 1, 0x9FC7FF, 60);
        var x:Number = LW + 44; var w:Number = W - x - 24; name = SwlPadArt.text(mc, "name", x, 44, w, 18, "left", true, 0xFFFFFF); meta = SwlPadArt.text(mc, "meta", x, 74, w, 12, "left", false, 0xFFFFFF);
        body = SwlPadArt.text(mc, "bodytext", x, 100, w, 14, "left", false, 0xD3DCE8); body.multiline = true; body.wordWrap = true; body._height = 326;
        help = SwlPadArt.text(mc, "help", 14, H - 30, W - 28, 12, "center", false, 0x9FB2CC);
    }
    function focus(id:Number):Void { want = id; }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; sure = 0; if (!v) return;
        SwlPadArt.place(mc, W, H); tab = 0; sel = 0; top = 0; shownText = undefined; var id:Number = want == undefined ? SwlPadQuestData.tracked() : want; want = undefined;
        list = SwlPadQuestData.list(false); for (var i:Number = 0; i < list.length; i++) if (list[i].id == id) sel = i; redraw();
    }
    function press(b:Number):Void {
        var n:Number = list.length; var q:Object = list[sel]; var asked:Number = sure; sure = 0;
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { tab = 1 - tab; sel = 0; top = 0; list = []; }
        else if (b == SwlPadMenu.LEFT) body.scroll -= 4; else if (b == SwlPadMenu.RIGHT) body.scroll += 4;
        else if (!n) return;
        else if (b == SwlPadMenu.UP) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.CROSS && tab == 0 && !q.area) SwlPadQuestData.track(q.id);
        else if (b == SwlPadMenu.SQUARE && q.map) { QuestsBase.ShowQuestOnMap(q.id); host.showScreen(0); SwlPadCfg.tap("NONE"); return; }
        else if (b == SwlPadMenu.TRIANGLE && q.pause) { if (asked == q.id) QuestsBase.PauseQuest(q.id); else sure = q.id; }
        redraw();
    }
    function redraw():Void {
        if (!open) return; var keep:Number = list[sel].id; list = SwlPadQuestData.list(tab == 1);
        if (keep != undefined && list[sel].id != keep) for (var s:Number = 0; s < list.length; s++) if (list[s].id == keep) { sel = s; break; }
        var n:Number = list.length; if (sel >= n) sel = Math.max(0, n - 1); if (sel < top) top = sel; if (sel >= top + ROWS) top = sel - ROWS + 1; if (top > Math.max(0, n - ROWS)) top = Math.max(0, n - ROWS);
        for (var t:Number = 0; t < 2; t++) SwlPadArt.lit(tabs[t], t == tab); var now:Number = SwlPadQuestData.tracked();
        for (var r:Number = 0; r < ROWS; r++) { var l:Object = lines[r]; var e:Object = list[top + r]; l.mc._visible = e != undefined; if (e == undefined) continue; l.hot._visible = top + r == sel; l.star._visible = tab == 0 && e.id == now; l.name.text = e.name; l.name.textColor = e.colour; }
        thumb._visible = n > ROWS; thumb._yscale = ROWS * RH * ROWS / n; thumb._y = 80 + ROWS * RH * top / n;
        var q:Object = list[sel]; if (q == undefined) { name.text = tab ? "No paused quests" : "No active quests"; meta.text = body.text = ""; shownText = undefined; help.text = "L1 / R1: page     Circle: close"; return; }
        var left:String = SwlPadQuestData.timeLeft(q.quest); name.text = q.name; meta.textColor = q.colour; meta.text = q.kind + (q.area ? "" : "   Tier " + q.tier + " / " + q.tiers) + (q.quest.m_Xp > 0 ? "   " + q.quest.m_Xp + " XP" : "") + (left == "" ? "" : "   " + left + " left") + (tab == 0 && q.id == now ? "   Tracked" : "");
        var g:Array = tab ? [] : SwlPadQuestData.goals(q.id); var txt:String = ""; for (var i:Number = 0; i < g.length; i++) txt += "-  " + g[i] + "\n"; if (g.length) txt += "\n";
        var d:String = SwlPadQuestData.plain(q.quest.m_CurrentTask.m_TierDesc); if (d != "") txt += d + "\n\n"; txt += SwlPadQuestData.plain(q.quest.m_MissionDesc);
        if (txt != shownText) { shownText = txt; body.text = txt; body.scroll = 1; if (g.length) { var f:TextFormat = new TextFormat(); f.color = 0xFFD98A; body.setTextFormat(0, body.text.indexOf(g[g.length - 1]) + g[g.length - 1].length, f); } }
        help.text = sure == q.id ? "Press Triangle again to pause this quest. You pick it up again from whoever gave it." : (tab == 0 && !q.area ? "Cross: track     " : "") + (q.map ? "Square: show on map     " : "") + (q.pause ? "Triangle: pause     " : "") + (body.maxscroll > 1 ? "Left / Right: scroll     " : "") + "L1 / R1: page     Circle: close";
    }
    function frame():Void { if (host.tick % 30 == 0) redraw(); }
}
