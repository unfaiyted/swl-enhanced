// The tree of one page: where every ability stands, the lines between them, the cursor, and the way the D-pad goes. The places come from the client: m_CellIndex is the row, m_AbilityIndex the place in it, as in the game's own window.
import com.GameInterface.FeatData;
class SwlPadSkillTree {
    static var W:Number = 642; static var H:Number = 410; static var NAMES:Number = 100; // the area, and how wide a name may be
    static var ROWS:Array = [3, 5]; static var COLS:Array = [5, 10]; static var CAP:Number = -1; // of the active and the passive page; CAP: the id of the capstone's place, as another feat stands there after each one learned
    var mc:MovieClip; var s:SwlPadSkills; var page:Number; var links:MovieClip; var rows:Array; var pool:Array; var pick:MovieClip; var picked:Number; var nodes:Array; var wired:String; var empty:SwlPadHint; // nodes: {id, x, y, size, shape, row, col, spot, state}
    function SwlPadSkillTree(m:MovieClip, owner:SwlPadSkills, p:Number) {
        mc = m; s = owner; page = p; nodes = []; pool = []; rows = []; wired = ""; picked = -1; var under:MovieClip = SwlPadArt.clip(mc, "under"); for (var i:Number = 0; i < ROWS[p]; i++) band(under, i); links = SwlPadArt.clip(mc, "links"); pick = SwlPadArt.clip(mc, "pick"); pick._visible = false;
        empty = new SwlPadHint(mc, "empty", 20, H / 2 - 10, W - 40, 14, "center", false, SwlPadArt.SOFT);
    }
    // ---- places ----
    static function high(p:Number):Number { return (H + 4) / ROWS[p]; } // from one row to the next
    static function rowY(p:Number, r:Number):Number { return r * high(p) + (p ? 57 : 88); } // middle of its pictures
    static function colX(p:Number, c:Number):Number { return p ? 112 + c * 53.3 : 58 + c * 104; }
    static function middle(p:Number):Number { return p ? rowY(1, 2) : rowY(0, 1); }
    function band(u:MovieClip, r:Number):Void { // the ground of a row
        var y:Number = r * high(page); var h:Number = high(page) - 4; var x:Number = page ? 84 : 0; var w:Number = page ? W - 84 : 522; var g:MovieClip = SwlPadArt.clip(u, "band" + r); var c:MovieClip = SwlPadArt.fade(g, x, y, w, h, false, page ? [SwlPadArt.CELL, SwlPadArt.PANE] : [SwlPadArt.PANE, SwlPadArt.CELL], [100, 100], [0, 255]); SwlPadArt.path(c, x, y, w, h, 3); c.endFill();
        if (!page) rows.push(SwlPadArt.heading(u, "row" + r, 0, y, 522, ""));
    }
    function build(list:Array, top:Boolean):Void { // list: {id, cell, at}, in the game's order. top: there is a capstone
        nodes = []; var a:Array = []; var taken:Object = {}; var lost:Number = 0; var i:Number; var e:Object; for (i = 0; i < list.length; i++) {
            e = list[i]; var root:Boolean = page == 1 && e.cell === 0; var r:Number = page ? e.cell - 1 : e.cell; var ok:Boolean = root ? e.at === 0 : r >= 0 && r < ROWS[page] && e.at >= 0 && e.at < COLS[page]; var k:String = e.cell + "/" + e.at; if (!ok || taken[k]) { lost++; continue; } taken[k] = true; a.push({id:e.id, row:root ? 2 : r, col:root ? -1 : e.at});
        }
        if (lost) SwlPadSkillFacts.once("place" + page + s.weapon, lost + " of " + list.length + " places of " + SwlPadSkills.WEAPONS[s.weapon][0] + (page ? " passives" : " abilities") + " are not as in the game's window" + (a.length * 2 < list.length ? ", so all are shown in rows" : "; left out, as there")); var wide:Number = COLS[page];
        if (a.length * 2 < list.length) { a = []; wide = Math.max(wide, Math.ceil(list.length / ROWS[page])); for (i = 0; i < list.length; i++) a.push({id:list[i].id, row:Math.floor(i / wide), col:i % wide}); } // without places: simply one after the other
        var tight:Number = (COLS[page] - 1) / Math.max(1, wide - 1); for (i = 0; i < a.length; i++) { e = a[i]; var fits:Boolean = s.canEquip(SwlPadSkills.feat(e.id)); e.x = e.col < 0 ? 44 : colX(page, 0) + (colX(page, e.col) - colX(page, 0)) * tight; e.y = rowY(page, e.row); e.shape = fits ? SwlPadSkillNode.SQUARE : SwlPadSkillNode.ROUND; e.size = page ? (e.col < 0 ? 46 : fits ? 36 : 28) : 46; nodes.push(e); }
        if (top) nodes.push({id:CAP, x:582, y:middle(0), size:78, shape:SwlPadSkillNode.TOP, row:1, col:COLS[0]});
        for (i = 0; i < Math.max(pool.length, nodes.length); i++) { if (pool[i] == undefined) pool.push(spot(i)); var p:Object = pool[i]; e = nodes[i]; p.node.mc._visible = p.name._visible = e != undefined; if (e == undefined) continue; e.spot = p; p.node.put(e.x, e.y, e.size); p.said = undefined; }
        for (i = 0; i < rows.length; i++) SwlPadArt.label(rows[i], SwlPadSkillFacts.row(s.weapon, i)); empty.mc._visible = !nodes.length; wired = "";
    }
    function spot(i:Number):Object { var n:SwlPadSkillNode = new SwlPadSkillNode(mc, "node" + i); var t:TextField = SwlPadArt.text(mc, "name" + i, 0, 0, NAMES + 4, 13, "center", false, SwlPadArt.TEXT); t.multiline = t.wordWrap = true; t._height = 38; return {node:n, name:t}; }
    // The nearest one in the direction pressed: what lies aside counts more than what lies ahead. -1: nothing there
    function next(from:Number, b:Number):Number {
        var o:Object = nodes[from]; var side:Boolean = b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT; var sign:Number = b == SwlPadMenu.LEFT || b == SwlPadMenu.UP ? -1 : 1; var best:Number = -1; var least:Number = 1e9;
        for (var i:Number = 0; i < nodes.length; i++) { var n:Object = nodes[i]; var ahead:Number = (side ? n.x - o.x : n.y - o.y) * sign; var aside:Number = Math.abs(side ? n.y - o.y : n.x - o.x); if (ahead < 6) continue; var cost:Number = ahead + aside * 2.2; if (cost < least) { least = cost; best = i; } } return best;
    }
    function at(id:Number):Number { for (var i:Number = 0; i < nodes.length; i++) if (nodes[i].id == id) return i; return -1; }
    function feat(i:Number):FeatData { var n:Object = nodes[i]; return n == undefined ? undefined : n.id == CAP ? s.capstones().feat : SwlPadSkills.feat(n.id); }
    function before(i:Number):FeatData { var n:Object = nodes[i]; if (n.id == CAP) return undefined; for (var j:Number = 0; j < nodes.length; j++) if (nodes[j].row == n.row && nodes[j].col == n.col - 1) return feat(j); return undefined; } // the one to its left

    // ---- drawing ----
    function draw(sel:Number):Void {
        var known:String = ""; var worn:Object = {}; for (var k:Number = 0; k < s.slots(); k++) if (s.spellAt(k)) worn["s" + s.spellAt(k)] = k + 1; for (var i:Number = 0; i < nodes.length; i++) {
            var n:Object = nodes[i]; var f:FeatData = feat(i); var p:Object = n.spot; var fits:Boolean = n.shape == SwlPadSkillNode.SQUARE; var slot:Number = fits && f.m_Trained ? worn["s" + f.m_Spell] : 0; if (slot == undefined) slot = 0; n.state = s.state(f, slot); known += n.state; s.host.setIcon(p.node, SwlPadBar.path(f.m_IconID)); p.node.dress(n.shape, n.state, f.m_ColorLine, SwlPadSkillFacts.elite(f), slot);
            var t:String = n.id == CAP || (page && !fits) ? "" : f.m_Name; if (p.said != t || p.grown != SwlPadArt.grown) { p.said = t; p.grown = SwlPadArt.grown; name(p.name, t, n); } p.name.textColor = n.state == SwlPadSkillNode.LOCK ? SwlPadArt.FAINT : SwlPadSkillFacts.kind(f, false).c;
        }
        if (known != wired) { wired = known; wire(); } cursor(sel);
    }
    function name(t:TextField, w:String, n:Object):Void { // at most two lines, standing right above the picture
        t._x = Math.max(-8, n.x - NAMES / 2 - 2); SwlPadArt.words(t, w); var c:String = w; while (t.maxscroll > 1 && c.length > 3) { c = c.substr(0, c.length - 1); t.text = c + "..."; } t._y = n.y - n.size / 2 - (page ? 6 : 10) - t.textHeight - 3;
    }
    function cursor(sel:Number):Void {
        var n:Object = nodes[sel]; pick._visible = n != undefined && !s.placing; if (n == undefined) return; if (picked != n.shape) { picked = n.shape; pick.clear(); SwlPadSkillNode.line(pick, picked, 9, 7, SwlPadArt.GOLD, 24); SwlPadSkillNode.line(pick, picked, 6.5, 3.5, SwlPadArt.GOLD, 100); } var k:Number = n.size / SwlPadSkillNode.S; pick._xscale = pick._yscale = k * 100; pick._x = n.x - n.size / 2; pick._y = n.y - n.size / 2;
    }
    static function path(m:MovieClip, a:Array, off:Number, thick:Number, col:Number, alpha:Number, dash:Boolean):Void { // a: x and y of the corners; off: this far beside it
        m.lineStyle(thick, col, alpha); for (var i:Number = 0; i + 3 < a.length; i += 2) { var x:Number = a[i]; var y:Number = a[i + 1] + off; var dx:Number = a[i + 2] - x; var dy:Number = a[i + 3] + off - y; if (!dash) { m.moveTo(x, y); m.lineTo(x + dx, y + dy); continue; } var l:Number = Math.sqrt(dx * dx + dy * dy); for (var d:Number = 0; d < l; d += 7) { var e:Number = Math.min(l, d + 4); m.moveTo(x + dx * d / l, y + dy * d / l); m.lineTo(x + dx * e / l, y + dy * e / l); } } m.lineStyle();
    }
    function wire():Void { // the lines: bright up to what is learned, dim behind it
        links.clear(); var ends:Array = []; var starts:Array = []; var root:Object; var cap:Object; var i:Number; var j:Number; for (i = 0; i < nodes.length; i++) {
            var n:Object = nodes[i]; if (n.col < 0) { root = n; continue; } if (n.id == CAP) { cap = n; continue; } if (ends[n.row] == undefined || ends[n.row].col < n.col) ends[n.row] = n; if (starts[n.row] == undefined || starts[n.row].col > n.col) starts[n.row] = n;
            for (j = 0; j < nodes.length; j++) if (nodes[j].row == n.row && nodes[j].col == n.col - 1 && nodes[j].col >= 0) piece([nodes[j].x + nodes[j].size / 2 + 3, n.y, n.x - n.size / 2 - 3, n.y], n.state);
        }
        for (i = 0; i < ROWS[page]; i++) { var a:Object = starts[i]; var z:Object = ends[i]; if (a == undefined) continue; var from:Number = a.x - a.size / 2 - 4; var to:Number = z.x + z.size / 2 + 4; var up:Number = i ? 1 : -1; for (j = -1; j < 2; j += 2) { var o:Number = j * 13;
                if (page) path(links, [84, a.y, W - 8, a.y], o * 1.6, 1, SwlPadArt.LINE, 13, true); else path(links, [0, a.y, z.x, a.y], o, 1, SwlPadArt.LINE, 15, true);
                if (cap != undefined) path(links, i == 1 ? [z.x, z.y, cap.x - cap.size / 2 - 4, z.y] : [z.x, z.y, 530 - o * up * .5, z.y, cap.x - o * up * 1.1, cap.y + up * (cap.size / 2 + 4) - o], o, 1, SwlPadArt.LINE, 15, true); }
            if (root != undefined) { var bow:Number = i < 2 ? 12 : -12; piece(i == 2 ? [root.x + root.size / 2 + 5, root.y, from, a.y] : [root.x + root.size / 2 + 5, root.y, 78, root.y, 88, root.y - bow, 88, a.y + bow, from, a.y], a.state); } // a stem beside the root, a branch into every row
            if (cap != undefined) piece(i == 1 ? [to, z.y, cap.x - cap.size / 2 - 4, z.y] : [to, z.y, 530, z.y, cap.x, cap.y + up * (cap.size / 2 + 4)], cap.state); }
    }
    function piece(a:Array, state:Number):Void { path(links, a, 0, state <= SwlPadSkillNode.HAVE ? 2 : 1.5, SwlPadArt.LINE, state <= SwlPadSkillNode.HAVE ? 85 : state < SwlPadSkillNode.LOCK ? 48 : 22, false); }
}
