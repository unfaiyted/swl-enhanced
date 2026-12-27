// Quest list on the right edge of the HUD. Selecting it with the controller (screen 5) lets you open or track a quest.
import com.GameInterface.QuestsBase;
import flash.filters.GlowFilter;
class SwlPadTrack {
    static var W:Number = 290;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var body:MovieClip; var sel:Number; var rows:Array; var was:String;
    function SwlPadTrack(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = false; sel = 0; rows = []; was = ""; }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + v.width + SwlPadCfg.num("Quests.X"); mc._y = v.y + SwlPadCfg.num("Quests.Y"); mc._xscale = mc._yscale = SwlPadCfg.num("Quests.Scale"); was = ""; }
    function show(v:Boolean):Void { if (v == open) return; open = v; sel = 0; was = ""; redraw(); }
    function gather():Array { // the tracked quest first, then the rest
        var all:Array = SwlPadQuestData.list(false); var t:Number = SwlPadQuestData.tracked(); var out:Array = []; var others:Boolean = open || SwlPadCfg.num("Quests.Others") != 0;
        if (QuestsBase.AnyUnsentReports()) out.push({id:-1, name:"Mission report ready", kind:"Report", colour:0xFFD24A});
        for (var i:Number = 0; i < all.length; i++) if (all[i].id == t) out.push(all[i]);
        for (var j:Number = 0; j < all.length; j++) if (all[j].id != t && (others || all[j].area)) out.push(all[j]);
        return out;
    }
    function redraw():Void {
        mc._visible = open || (SwlPadCfg.num("Quests.Show") != 0 && host.shown != 2 && host.shown != 4 && host.shown != 6); // the big windows would overlap it if (!mc._visible) return;
        var keep:Number = rows[sel].id; var next:Array = gather(); var t:Number = SwlPadQuestData.tracked(); var sign:String = open + "|" + t;
        for (var i:Number = 0; i < next.length; i++) { var r:Object = next[i]; r.goals = r.id == t || r.area ? SwlPadQuestData.goals(r.id) : []; r.left = r.id > 0 ? SwlPadQuestData.timeLeft(r.quest) : ""; sign += "|" + r.id + r.name + r.tier + r.left + r.goals.join("/"); }
        if (open && keep != undefined && next[sel].id != keep) for (var s:Number = 0; s < next.length; s++) if (next[s].id == keep) { sel = s; break; }
        rows = next; if (sel >= rows.length) sel = Math.max(0, rows.length - 1); sign += "|" + sel; if (sign == was) return; was = sign;
        body.removeMovieClip(); body = mc.createEmptyMovieClip("body", 1); body._x = -W; var y:Number = 0; var limit:Number = open ? 24 : 9;
        var marks:MovieClip = SwlPadArt.clip(body, "marks"); var words:MovieClip = SwlPadArt.clip(body, "words"); words.filters = [new GlowFilter(0x05070A, .9, 4, 4, 2.4, 1)]; // readable over any scenery without a panel
        if (open && !rows.length) y = line(words, "none", y, "No active quests", 14, false, 0xC4D0E0);
        for (var n:Number = 0; n < rows.length && n < limit; n++) {
            var q:Object = rows[n]; var main:Boolean = q.id == t; var from:Number = y;
            y = line(words, "q" + n, y, q.name, main ? 16 : 13, main || q.id < 0, main ? 0xFFFFFF : q.colour);
            if (q.id < 0) y = line(words, "k" + n, y - 2, open ? "Cross: send it and get your rewards" : "Select this list to send it", 11, false, 0xC4D0E0);
            else if (main || q.area) {
                y = line(words, "k" + n, y - 2, q.kind + (q.area ? "" : "   Tier " + q.tier + " / " + q.tiers) + (q.left == "" ? "" : "   " + q.left), 11, false, q.colour);
                for (var g:Number = 0; g < q.goals.length; g++) y = line(words, "g" + n + "_" + g, y, q.goals[g], 13, false, 0xFFE3A3);
            }
            if (open && n == sel) { SwlPadArt.box(marks, -10, from - 3, W + 18, y - from + 6, 8, 0x2F6FC4, 62); }
            y += main ? 10 : 4;
        }
        if (open) line(words, "help", y + 4, rows[sel].id < 0 ? "Cross: send     Circle: back" : "Cross: open     Square: track     Circle: back", 12, false, 0xC4D0E0);
    }
    function line(p:MovieClip, n:String, y:Number, s:String, size:Number, bold:Boolean, col:Number):Number {
        var t:TextField = SwlPadArt.text(p, n, 0, y, W, size, "right", bold, col); t.multiline = true; t.wordWrap = true; t.text = s; t._height = t.textHeight + 6; return y + t.textHeight + 4;
    }
    function press(b:Number):Void {
        var n:Number = rows.length; var q:Object = rows[sel]; if (!n) return;
        if (b == SwlPadMenu.UP) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.CROSS && q.id < 0) { host.showScreen(0); SwlPadCfg.tap("CTRL+R"); return; } // the game's own report window opens
        else if (b == SwlPadMenu.CROSS) { host.quests.focus(q.id); host.showScreen(4); return; }
        else if (b == SwlPadMenu.SQUARE && q.id > 0 && !q.area) { SwlPadQuestData.track(q.id); }
        redraw(); // follows the selected quest if tracking it moved it to the top
    }
    function frame():Void {}
}
