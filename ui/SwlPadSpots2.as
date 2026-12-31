// What the screens from 16 on have for the mouse, see SwlPadSpots.
class SwlPadSpots2 {
    static function many(k:String, a:Array, from:Number, most:Number, now:Number, x:Number, y:Number, bring:Function):Object { return SwlPadSpots.many(k, a, from, most, now, x, y, bring); }
    static function press(h:SwlPadBar, b:Number):Function { return function() { h.press(b); }; }
    static function s17(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the game's menu for a player
        var most:Number = s.now["m_DataProvider"].length; for (var c:Number = 0; c < most; c++) { var m:MovieClip = s.row(c); if (!SwlPadSpot.hit(m["m_Background"], x, y) || !s.usable(c)) continue; var i:Number = c; return {key:"p" + c, box:m["m_Background"], chosen:s.sel == c, pick:function() { s.ask(-1); s.sel = i; s.redraw(); }}; }
        return undefined;
    }
    static function s19(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // agents: missions, those who can go, and all of them
        if (s.tab == 2 && s.mode != "") return undefined; var big:Boolean = s.tab == 0 || s.tab == 1 && s.mode != "send"; var v:Object = s.tab == 0 ? s.work : s.tab == 2 ? s.crew : big ? s.fresh : s.fit; var a:Array = big ? s.cards : s.rows;
        var z:Object = many("a", a, v.top, v.items.length, v.sel, x, y, function(i:Number) { s.sure.no(); s.past = undefined; s.said = ""; s.still = 0; s.hideTip(); v.sel = i; s.redraw(); }); if (z != undefined) z.wheel = SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z;
    }
    static function s20(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // achievements and lore: the wheel reads on, by roll(); and what the right half names is gone to
        var v:Object = s.page_; var z:Object; var to:Function = function(n:Object) { if (n == undefined) return; s.said = ""; s.settle(); s.go(n); }; var A:Array = v.carded ? v.cards : v.steps; var from:Number = v.from * v.cols;
        if (v.room > 0) z = many("c", A, from, v.items.length, -1, x, y, function(i:Number) { to(v.items[i].node); }); if (z == undefined && v.lasts._visible) z = many("n", v.near, 0, 99, -1, x, y, function(i:Number) { to(SwlPadLoreNear.best[v.node.page][i].n); });
        if (z == undefined && v.lasts._visible) z = many("l", v.last, 0, 99, -1, x, y, function(i:Number) { to(SwlPadLoreNear.last(v.node.page)[i]); }); if (z == undefined) return SwlPadSpots.text(s, s.body, x, y, undefined); z.left = z.pick; z.pick = undefined; z.wheel = function(d:Number) { s.roll(d > 0 ? -2 : 2); }; return z;
    }
    static function s21(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // questions of the game and what lies in a bag, on the game's own windows
        var o:Object = s.now; if (o == undefined || !o.alive()) return undefined; var i:Number; if (o instanceof SwlPadPrompt) { var C:Array = SwlPadPrompt.choices(o.kind, o.w); for (i = 0; i < C.length; i++) if (SwlPadSpot.hit(C[i].b, x, y) && SwlPadSpot.seen(C[i].b)) return one(s, o, i, C[i].b); return undefined; } if (o instanceof SwlPadAgain) return undefined; // its line of buttons is enough
        for (i = 0; i < o.w.m_ItemSlots.length; i++) { var m:MovieClip = o.w.m_LootBagMC["slot_" + i]; if (o.item(i) != undefined && SwlPadSpot.hit(m, x, y)) return one(s, o, i, m); } return undefined;
    }
    static function one(s:Object, o:Object, i:Number, m:MovieClip):Object { return {key:"o" + i, box:m, chosen:o.sel == i, pick:function() { o.note = ""; if (o.hideTip != undefined) o.hideTip(); o.sel = i; o.look(); s.draw(); }}; }
    static function s22(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // mounts and pets; the emotes are a list
        if (s.placing) return SwlPadSpots.hotbar(h, s, x, y, true); if (s.tab >= SwlPadPets.EMOTES) return undefined; var z:Object = many("c", s.cells, s.top * SwlPadPets.COLS, s.list.length, s.sels[s.tab], x, y, function(i:Number) { s.said = ""; s.bad = false; s.sels[s.tab] = i; s.redraw(); }); if (z != undefined) z.wheel = SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z;
    }
    static function s23(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // challenges are a list; the calendar; and the game's own reward window
        if (!s.ours) { var K:Object = s.game.now.m_Skin == undefined ? s.game.now : s.game.now.m_Skin; var B:Array = [K.m_ClaimButton, 12, K.m_PrevButton, SwlPadMenu.L1, K.m_NextButton, SwlPadMenu.R1]; for (var j:Number = 0; j < 6; j += 2) if (SwlPadSpot.seen(B[j]) && SwlPadSpot.hit(B[j], x, y)) return {key:"g" + j, box:B[j], left:press(h, B[j + 1])}; return undefined; }
        if (s.tab != SwlPadDaily.LOGIN) return undefined; var from:Number = Math.floor(s.day / SwlPadDaily.CELLS) * SwlPadDaily.CELLS; return many("d", s.cells, from, 1e6, s.day, x, y, function(i:Number) { s.said = ""; s.still = 0; s.hideTip(); s.follow = false; s.day = i; s.redraw(); });
    }
    static function s24(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the auction house: price and amount of what is to be sold, and letters
        if (s.tab == SwlPadTrade.SELL && s.form != undefined) { var z:Object = many("f", s.boxes, 0, 2, -1, x, y, function(i:Number) { if (s.wait == undefined) s.form.row = i; s.redraw(); }); if (z == undefined) return undefined; var bring:Function = z.pick; z.pick = undefined; z.wheel = function(d:Number) { bring(); h.press(d > 0 ? SwlPadMenu.RIGHT : SwlPadMenu.LEFT); }; z.left = function() { bring(); h.press(SwlPadMenu.TRIANGLE); }; return z; }
        return s.tab == SwlPadTrade.MAIL ? SwlPadSpots.text(s, s.body, x, y, function() { s.redraw(); }) : undefined;
    }
    static function s25(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // cabal and friends: headings that sort, kinds of entries in the log, the message
        var i:Number; if (s.page == SwlPadCabal.INFO) return SwlPadSpots.text(s, s.note, x, y, function() { s.redraw(); });
        if (s.page == SwlPadCabal.LOG) for (i = 0; i < 4; i++) if (SwlPadSpot.hit(s.kinds[i].hot, x, y)) { var k:Number = i; return {key:"k" + i, box:s.kinds[i].hot, left:function() { for (var g:Number = 0; g < 4 && s.kind != k; g++) h.press(SwlPadMenu.RIGHT); }}; }
        if (s.page == SwlPadCabal.MEMBERS || s.page == SwlPadCabal.FRIENDS) for (i = 0; i < 4; i++) { var t:TextField = s.heads[i]; if (t.text == "" || !t._visible || !SwlPadSpot.seen(t._parent)) continue; var a:Object = SwlPadSpot.area(t._parent, t._x, t._y, t._width, 21); if (!SwlPadSpot.within(a, x, y)) continue; var to:Number = i; return {key:"s" + i, rect:a, left:function() { for (var q:Number = 0; q < 4 && s.by != to; q++) h.press(SwlPadMenu.RIGHT); }}; }
        return undefined;
    }
    static function s26(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // crafting: the workbench at the left, the bags at the right
        var v:Object = s.view; var pick:Function = function(side:Number, i:Number) { s.said = s.news = ""; s.still = 0; v.touchedAt = getTimer(); v.hideTip(); s.side = side; if (side) s.sel = i; else s.spot = i; v.redraw(); }; var bench:Number = s.side == 0 ? s.spot : -1; var left:Function = function(i:Number) { pick(0, i); };
        var z:Object = many("b", v.bag, s.top * SwlPadCraftView.COLS, s.list.length, s.side ? s.sel : -1, x, y, function(i:Number) { pick(1, i); }); if (z != undefined) { z.wheel = SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z; }
        if (SwlPadSpot.seen(v.go) && SwlPadSpot.hit(v.go.hot, x, y)) return {key:"go", box:v.go.hot, left:press(h, SwlPadMenu.TRIANGLE)};
        z = many("t", [v.panes.target], 0, 1, bench, x, y, left); if (z == undefined && s.tab == 0) z = many("f", v.feed, 1, 6, bench, x, y, left); if (z == undefined && s.tab == 1) z = many("s", [v.second], 1, 2, bench, x, y, left); if (z != undefined) return z;
        if (s.tab == 2 && v.acts.mc._visible) for (var r:Number = 0; r < v.acts.rows; r++) { var l:Object = v.acts.lines[r]; if (!l.mc._visible || !SwlPadSpot.hit(l.hot, x, y)) continue; var i:Number = 1 + v.acts.top + r; return {key:"a" + i, box:l.hot, chosen:bench == i, pick:function() { left(i); }}; }
        return undefined;
    }
    static function s27(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the group finder, and in its place trading and the game's windows for scenarios
        var o:Object = s.now; if (o == undefined) for (var c_:Number = 0; c_ < s.chips.length; c_++) if (SwlPadSpot.hit(s.chips[c_].hot, x, y) && SwlPadSpot.seen(s.chips[c_])) { var to:Number = c_; return {key:"k" + c_, box:s.chips[c_].hot, left:function() { s.ask_.no(); s.said = ""; s.goKind(to); s.redraw(); }}; }
        if (o == undefined) return many("o", s.opts, 0, 5, s.foot ? s.opt : -1, x, y, function(i:Number) { s.ask_.no(); s.said = ""; s.foot = true; s.opt = i; s.redraw(); });
        var i:Number; var r:Object; if (o.parts != undefined) { var P:Array = o.parts(); for (i = 0; i < P.length; i++) if (SwlPadSpot.hit(P[i].m, x, y) && SwlPadSpot.seen(P[i].m)) { r = P[i]; return {key:"x" + i, box:r.m, chosen:o.side == 0 && o.at == r.m, pick:function() { o.asked = o.said = ""; o.still = 0; o.hideTip(); o.view.touch(); o.side = 0; o.at = r.m; o.draw(); }}; } return undefined; }
        var R:Array = o.rows(); for (i = 0; i < R.length; i++) if (SwlPadSpot.hit(R[i].b, x, y) && SwlPadSpot.seen(R[i].b)) { r = R[i]; var k:Number = i; var c:Object = SwlPadSpot.rect(r.b); var z:Object = {key:"g" + i, rect:c, chosen:o.sel == i, pick:function() { o.sure.no(); o.note = ""; o.sel = k; o.draw(); }}; if (r.key != undefined) { var b:Number = x < (c.xMin + c.xMax) / 2 ? SwlPadMenu.LEFT : SwlPadMenu.RIGHT; z.first = true; z.left = press(h, b); } return z; }
        return o.kind == "report" && SwlPadSpot.hit(o.w, x, y) ? {key:"", wheel:SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN)} : undefined;
    }
    static function s28(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // keypads, computers and films of the world
        var o:Object = s.now; if (o == undefined) return undefined; var i:Number; var k:Number;
        if (o instanceof SwlPadKeypad) { var K:Array = SwlPadKeypad.keys(o.c); for (i = 0; i < K.length; i++) if (SwlPadSpot.hit(K[i], x, y)) { k = i; return {key:"k" + i, box:K[i], left:function() { o.sel = k; o.look(); h.press(12); }}; } return undefined; }
        if (o instanceof SwlPadComputer) { if (o.typing) return SwlPadSpots.s14(h, o.board, x, y); var f:Object = o.field(); if (typeof(f.getCharBoundaries) != "function" || !SwlPadSpot.hit(o.w, x, y)) return undefined; for (i = 0; i < o.words.length; i++) { var p:Object = f.getCharBoundaries(o.words[i].a); var q:Object = f.getCharBoundaries(o.words[i].b - 1); if (!(p.width > 0) || !(q.width > 0) || q.y > p.y) continue; var a:Object = SwlPadSpot.area(f._parent, f._x + p.x, f._y + p.y, q.x + q.width - p.x, p.height); if (!SwlPadSpot.within(a, x, y)) continue; k = i; return {key:"w" + i, rect:a, chosen:o.sel == i, pick:function() { o.sel = k; o.look(); s.draw(); }}; } return undefined; }
        return SwlPadSpot.hit(o.w, x, y) ? {key:"", wheel:SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN)} : undefined;
    }
    static function s29(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the dressing room: the colours
        var p:Object = s.piece(); var most:Number = p == undefined || s.named() ? 0 : p.kids.length; if (!(most > 1)) return undefined; var D:Number = SwlPadWardrobe.DOTS; var L:Number = SwlPadWardrobe.LINE; var from:Number = most > D ? Math.max(0, Math.min(most - D, (Math.floor(s.colour / L) - 1) * L)) : 0;
        for (var c:Number = 0; c < D && from + c < most; c++) if (SwlPadSpot.seen(s.dots[c].mc) && SwlPadSpot.hit(s.dots[c].paint, x, y)) { var i:Number = from + c; return {key:"d" + i + "/" + c, box:s.dots[c].paint, chosen:s.colour == i, wheel:SwlPadSpots.steps(h, SwlPadMenu.LEFT, SwlPadMenu.RIGHT), pick:function() { s.said = ""; s.colour = i; s.changed(); s.redraw(); }}; }
        return undefined;
    }
    static function s30(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // looking at another player: the places on the body, and the clothes
        var v:Object = s.view; var pick:Function = function(i:Number) { s.sel = i; s.moved = true; s.still = 0; s.redraw(); }; var z:Object = many("g", v.cells, 0, SwlPadInspectView.ROW, s.sel, x, y, pick); return z != undefined ? z : many("l", v.rows, SwlPadInspectView.ROW, 99, s.sel, x, y, pick);
    }
    static function s32(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the addons: the list, and the settings of one
        var A:Object = SwlPadAddons; var M:Object = SwlPadMenu; var w:Function = SwlPadSpots.steps(h, M.UP, M.DOWN); var z:Object; if (SwlPadSpot.seen(s.info) && SwlPadSpot.hit(s.ground, x, y)) return {key:"", wheel:function(d:Number) { s.roll(d > 0 ? -2 : 2); }};
        if (!s.inside) { z = many("a", s.cards, s.top, SwlPadAddons.all().length, s.sel, x, y, function(i:Number) { s.said = ""; s.sel = i; s.redraw(); }); if (z == undefined) return undefined; z.wheel = w; if (SwlPadSpot.local(s.mc, x, y).x > A.X0 + A.R - 50) { z.first = true; z.left = function() { var r:Number = s.now().r; h.press(r == 0 || r == 3 ? M.RIGHT : M.LEFT); }; } return z; }
        var L:Array = s.rows(); z = many("s", s.lines, s.from, L.length, s.row, x, y, function(i:Number) { s.sure.no(); s.said = ""; s.row = i; s.redraw(); }); if (z == undefined) return undefined; z.wheel = w;
        for (var c:Number = 0; c < s.lines.length; c++) if (s.lines[c].hot == z.box) { var l:Object = s.lines[c]; var e:Object = L[s.from + c]; var p:Number = SwlPadSpot.local(l.mc, x, y).x;
            if (e.kind != "n") { if (e.use || e.kind == "c" || p > A.R - 50) { z.first = true; z.left = function() { h.press(M.CROSS); }; } }
            else if (p > A.SX - 10 && p < A.SX + A.SW + 10) { var a:Object = SwlPadSpot.area(l.mc, A.SX, 0, A.SW, A.RH - 2); z.rect = SwlPadSpot.area(l.mc, A.SX - 10, 0, A.SW + 20, A.RH - 2); z.key += "s"; z.first = true; z.drag = function(px:Number, py:Number) { var v:Number = e.low + Math.max(0, Math.min(1, (px - a.xMin) / (a.xMax - a.xMin))) * (e.high - e.low); s.change(e, Math.min(e.high, Math.round((e.low + Math.round((v - e.low) / e.step) * e.step) * 100) / 100)); s.redraw(); }; z.left = function() { z.drag(x, y); }; }
            break; }
        return z;
    }
    static function s75(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // effects on you and on your target
        var F:Array = [s.me, s.foe]; for (var k:Number = 0; k < 2; k++) { var f:Object = F[k]; if (!f.shown) continue; for (var c:Number = 0; c < f.icons.length && f.first + c < f.list.length; c++) { var m:MovieClip = f.icons[c].mc; if (!SwlPadSpot.seen(m) || !SwlPadSpot.hit(m, x, y)) continue; var i:Number = f.first + c; return {key:"e" + k + i, box:m, chosen:s.sel.f == f && s.sel.i == i, pick:function() { s.sel.f = f; s.choose(i); }}; } }
        return undefined;
    }
}
