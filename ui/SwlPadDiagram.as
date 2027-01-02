// "Your buttons": a big picture of the controller with what every button does now. L1 and R1 go through what the buttons do in play, while L2, R2 or another one is held, and in our windows; holding L2, R2, Create or the touchpad shows its side at once (not Options, which always closes). Pressing any other button marks it, says what it does and leads to where it is changed, and from there Circle leads back to the same place.
// Made piece by piece (next()), at most a few milliseconds in a step: the frame and its title at once, then the drawing, the words at both sides, and the rest; L2 and R2 are made ahead while it is open. Presses count from the first step on. Each page keeps what was made for it (V).
// Made when it opens; closed it costs nothing, and after half a minute nothing of it is left (SwlPadIdle). What the buttons do is in SwlPadDiagramFacts, the picture in SwlPadDiagramArt.
class SwlPadDiagram {
    static var ME:Number = 37; static var W:Number = 1000; static var H:Number = 618; static var CW:Number = 218; static var TOP:Number = 80; static var END:Number = 466; static var MX:Number = 500; static var MY:Number = 270; static var MOST:Number = 9; // CW: how wide the columns with the words are, between TOP and END; MX, MY: the middle of the picture
    static var TITLE:String = "Your buttons"; static var LINKS:Array = ["All buttons", "Hotbar", "Camera", "Sticks", "Targets", "Rumble", ""]; // below the picture; the last one is the picture itself
    static var lead:Number = 0; static var HOME:Number = 1; static var STRAIGHT:Number = 2; // how another window was opened from here: Circle on its first page comes back here; or its list of actions was opened, and any end of it does
    static var view:Number = 0; static var mark:String = "A"; static var page:Number = 0; // kept, so that the player comes back to the same place
    static var BUDGET:Number = 3; static var PIECES:Number = 3; // ms in which another piece may be begun, and how many in one step
    var V:Array; var gen:Number; var stale:Boolean; var bagged:Boolean; var fresh:Boolean; var ready:Boolean; var tabAt:Number; var ids:Array; // V: by page {mc, L, rows, gen, page, lines, line, lined}; gen goes up when the settings may have changed
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var shape:Number; var art:SwlPadDiagramArt; var tabRow:MovieClip; var tabs:Array; var views:Array; var L:Array; var box:MovieClip; var sign:SwlPadHint; var name_:TextField; var about:SwlPadHint; var plain:TextField; var says:SwlPadHint; var links:Array; var help:SwlPadHint; var tip:SwlPadHint; var held:Number; var base:Number; var used:Boolean; var first:Boolean; var mx:Number; var my:Number;
    function SwlPadDiagram(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = made = used = ready = false; L = []; gen = 0; held = base = 0; mc._visible = false; }
    static function add(b:SwlPadBar):Void { b.screens[ME] = new SwlPadDiagram(b.root.createEmptyMovieClip("diagram", 54), b); }
    static function kind():Number { var v:Number = SwlPadCfg.num("Settings.ButtonPictures"); return !SwlPadHint.xbox ? SwlPadDiagramArt.PS : v == 3 || (v == 0 && SwlPadGraphics.deck(SwlPadCfg.values)) ? SwlPadDiagramArt.DECK : SwlPadDiagramArt.XBOX; }

    // ---- making ----
    function make():Void { made = true; SwlPadArt.panel(mc, W, H, TITLE); links = []; shaped(); }
    function shaped():Void { // what differs with the controller begins anew
        shape = kind(); if (art != undefined) art.mc.removeMovieClip(); tabRow.removeMovieClip(); for (var i:Number = 0; i < 8; i++) V[i].mc.removeMovieClip(); V = []; views = SwlPadDiagramFacts.views(shape); art = new SwlPadDiagramArt(mc, "pad", shape); art.mc._x = MX; art.mc._y = MY; art.mc._xscale = art.mc._yscale = SwlPadDiagramArt.SCALE[shape]; tabRow = SwlPadArt.clip(mc, "tabrow"); tabs = undefined; tabAt = 0; ready = false;
    }
    function next():Boolean { // makes the next thing that is missing; false: nothing is
        var i:Number; if (stale) { see(); marks(); return true; }
        if (tabs == undefined) { var N:Array = []; for (i = 0; i < views.length; i++) N.push(""); tabs = SwlPadArt.strip(tabRow, "tab", 20, 44, W - 40, 5, N); marks(); return true; }
        if (tabAt < tabs.length) { for (i = 0; i < 2 && tabAt < tabs.length; i++) { tabs[tabAt].say = SwlPadHint.line(tabs[tabAt], "say", 0, 3, tabs[tabAt].hot._width, 13, "center", false, SwlPadArt.TEXT, SwlPadDiagramFacts.TABS[views[tabAt]]); tabAt++; } marks(); return true; }
        if (!art.done) { art.more(); if (art.done) marks(); return true; }
        if (row(V[view])) return true;
        if (box == undefined) { box = SwlPadArt.clip(mc, "box"); box._x = 20; box._y = END + 8; SwlPadArt.group(box, 0, 0, W - 40, 76); sign = new SwlPadHint(box, "sign", 12, 6, 60, 16, "left", false, SwlPadArt.TEXT); name_ = SwlPadArt.text(box, "name", 60, 5, W - 120, 16, "left", false, SwlPadArt.COIN); about = new SwlPadHint(box, "about", 12, 33, W - 64, 13, "left", false, SwlPadArt.TEXT); about.room = 42; plain = SwlPadArt.text(box, "plain", 10, 33, W - 60, 13, "left", false, SwlPadArt.TEXT); plain.multiline = plain.wordWrap = true; plain._height = 42; words(); return true; }
        if (links.length < LINKS.length) { var w:Number = (W - 40 - 6 * 6) / 7.6; i = links.length; links.push(SwlPadArt.button(mc, "link" + i, 20 + i * (w + 6), END + 92, i == LINKS.length - 1 ? W - 40 - i * (w + 6) : w, 26, LINKS[i])); if (i == LINKS.length - 1) { SwlPadArt.able(links[5], rumble()); marks(); } return true; }
        if (help == undefined) { help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); says = new SwlPadHint(mc, "says", MX - 190, END - 26, 380, 14, "center", false, SwlPadArt.SOFT); words(); return true; }
        if (tip == undefined) { tip = SwlPadHint.line(mc, "tip", 240, 12, W - 262, 14, "right", false, SwlPadArt.SOFT, "Press a button to see what it does.   Hold L2 or R2 to see their side."); return true; }
        for (i = SwlPadDiagramFacts.LEFT; i <= SwlPadDiagramFacts.RIGHT; i++) { if (V[i] == undefined || V[i].gen != gen || V[i].page != page) { if (bag()) return true; plan(i); return true; } if (row(V[i])) return true; } // ahead, for the first time L2 or R2 is held
        return false;
    }
    function bag():Boolean { if (bagged) return false; host.scanBag(); return bagged = true; } // how many there are of each thing, for the two halves of the hotbar
    function work():Void { var t:Number = getTimer(); for (var i:Number = 0; i < PIECES; i++) { if (!next()) { ready = true; return; } if (getTimer() - t >= BUDGET) return; } }

    // ---- the pages ----
    function plan(v:Number):Void { // what stands on it and where; the clips follow in row()
        var o:Object = V[v]; if (o == undefined) { o = V[v] = {mc:SwlPadArt.clip(mc, "page" + v), rows:[[], []], lined:"", drawn:""}; o.mc._visible = false; } var F:Object = SwlPadDiagramFacts.all(host, v, shape, page); o.gen = gen; o.page = page; o.at = 0; o.L = []; o.lined = "";
        for (var s:Number = 0; s < 2; s++) { var a:Array = s ? F.right : F.left; var each:Number = Math.min(66, (END - TOP) / Math.max(1, a.length)); var y:Number = TOP + Math.max(0, (END - TOP - each * a.length) * .42); var i:Number; for (i = 0; i < a.length; i++) { var e:Object = a[i]; e.side = s; e.nth = i; e.high = Math.min(56, each - 3); e.top = y + i * each; e.y = e.top + e.high / 2; e.at = o.rows[s][i]; o.L.push(e); o.lined += e.id + Math.round(e.y) + " "; } for (; i < o.rows[s].length; i++) o.rows[s][i].mc._visible = false; }
    }
    function see():Void { // the page that counts now, as the settings are
        stale = false; if (shape != kind() || SwlPadDiagramFacts.views(shape).length != views.length) shaped(); if (!there(view)) view = 0; var o:Object = V[view]; if (o == undefined || o.gen != gen || o.page != page) { if (sided()) bag(); plan(view); o = V[view]; } L = o.L; ready = false; if (link() < 0 && find(mark) == undefined) mark = L[0].id; for (var i:Number = 0; i < 8; i++) if (V[i] != undefined) V[i].mc._visible = i == view;
    }
    function row(o:Object):Boolean { // the next of its rows that is not as it should be, and then its lines
        while (o.at < o.L.length) { var e:Object = o.L[o.at++]; var c:Object = o.rows[e.side][e.nth]; if (c == undefined) c = o.rows[e.side][e.nth] = place(o.mc, e.side, e.nth); e.at = c; c.mc._visible = true; var k:String = [e.sign, e.name, e.more, e.icon, e.none, e.high, SwlPadArt.grown].join("|"); c.hot._visible = o == V[view] && e.id == mark; c.mc._y = e.top; if (c.is == k) continue; c.is = k; write(c, e, e.side, e.high); return true; }
        if (o.drawn == o.lined) return false; o.drawn = o.lined; wire(o); return true;
    }
    function place(p:MovieClip, s:Number, i:Number):Object { // the words for one button: its sign towards the picture
        var m:MovieClip = SwlPadArt.clip(p, "c" + s + "_" + i); m._x = s ? W - 20 - CW : 20; var hot:MovieClip = SwlPadArt.clip(m, "hot"); hot._visible = false; var a:String = s ? "left" : "right";
        return {mc:m, hot:hot, high:0, icon:undefined, path:"", sign:new SwlPadHint(m, "sign", s ? 8 : CW - 56, 0, 48, 17, a, false, SwlPadArt.TEXT), name:SwlPadArt.text(m, "n", 0, 0, 100, 15, a, false, SwlPadArt.TEXT)};
    }

    // ---- coming and going ----
    function show(v:Boolean):Void { if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; held = 0; stale = true; ready = false; fresh = v; if (!v) { SwlPadCfg.flush(); return; } if (lead == 0) { view = 0; mark = "A"; page = host.live; } lead = 0; first = SwlPadCfg.num("Settings.PadWelcome") == 3; if (first) SwlPadWelcome.put(0); gen++; bagged = false; L = []; SwlPadArt.place(mc, W, H); }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); }
    function stop():Void { lead = 0; }
    // For the windows that were opened from here: is Circle on their first page the way back? And when one of them closes: to something else than these, and it is forgotten
    static function leads():Boolean { return lead > 0; }
    static function home(host:SwlPadBar):Void { if (lead == 0) lead = HOME; host.showScreen(ME); }
    static function done(host:SwlPadBar):Boolean { if (lead != STRAIGHT) return false; home(host); return true; } // a list of actions that was opened from here has ended
    static function left(host:SwlPadBar):Void { var n:Number = host.next; if (n != ME && n != 32 && n != 34 && n != 35) lead = 0; }
    function away(n:Number, how:Number):Void { lead = how; host.showScreen(n); }

    // ---- buttons ----
    static var HELD:Array = [0, SwlPadDiagramFacts.LEFT, SwlPadDiagramFacts.RIGHT, SwlPadDiagramFacts.CREATE, SwlPadDiagramFacts.TOUCH]; static var IDS:Array = ["DpadUp", "DpadDown", "DpadLeft", "DpadRight", "Start", "Back", "L3", "R3", "LB", "RB", "", "Touch", "A", "B", "X", "Y", "LT", "RT"]; // as host.side, and as kBtn in mapper.h
    function there(v:Number):Boolean { for (var i:Number = 0; i < views.length; i++) if (views[i] == v) return true; return false; }
    function hold():Void { // what is held now shows its own side; let go, the one from before is back, unless something was looked up there
        var h:Number = host.side > 0 && host.side < HELD.length ? host.side : 0; if (h == held) return; if (!held) { base = view; used = false; } held = h; if (h) { if (there(HELD[h])) view = HELD[h]; } else if (!used) view = base; turn();
    }
    function deep():Boolean { if (!open) return false; return host.side > 0 && host.side < HELD.length; } // Circle is one of the buttons to look up then
    function back():Void { hold(); look("B"); }
    function look(b:String):Void { if (b == "Touch" && shape != SwlPadDiagramArt.PS) b = "Back"; if (stale) see(); if (find(b) == undefined) return; used = true; mark = b; marks(); }
    function find(b:String):Object { for (var i:Number = 0; i < L.length; i++) if (L[i].id == b) return L[i]; return undefined; }
    function press(b:Number):Void {
        var M:Object = SwlPadMenu; if (stale) see(); hold(); if (held) { if (b != M.L2 && b != M.R2 && IDS[b] != "") look(IDS[b]); return; }
        if (b == M.L1 || b == M.R1) { var n:Number = views.length; var i:Number = 0; while (i < n && views[i] != view) i++; view = views[(i + (b == M.L1 ? n - 1 : 1)) % n]; } else if (b < 4) { move(b); marks(); return; } else if (b == M.CROSS) { go(); return; } else if (b == M.TRIANGLE && sided()) page = (page + 1) % 4; else if (b == M.L2 || b == M.R2) view = b == M.L2 ? SwlPadDiagramFacts.LEFT : SwlPadDiagramFacts.RIGHT; else { look(IDS[b]); return; } turn();
    }
    function sided():Boolean { return view == SwlPadDiagramFacts.LEFT || view == SwlPadDiagramFacts.RIGHT; }
    function link():Number { return mark.charAt(0) == "#" ? Number(mark.substr(1)) : -1; }
    function move(b:Number):Void { // through the words at both sides, and the row below them
        var M:Object = SwlPadMenu; var i:Number; var k:Number = link(); var e:Object = k < 0 ? find(mark) : undefined; if (k >= 0) { if (b == M.LEFT || b == M.RIGHT) mark = "#" + (k + (b == M.LEFT ? LINKS.length - 1 : 1)) % LINKS.length; else { var c:Array = side(k < LINKS.length / 2 ? 0 : 1); mark = c[b == M.UP ? c.length - 1 : 0].id; } return; }
        var a:Array = side(e.side); if (b == M.LEFT || b == M.RIGHT) { var o:Array = side(1 - e.side); var best:Object = o[0]; for (i = 1; i < o.length; i++) if (Math.abs(o[i].y - e.y) < Math.abs(best.y - e.y)) best = o[i]; mark = best.id; return; }
        for (i = 0; i < a.length; i++) if (a[i] == e) break; i += b == M.UP ? -1 : 1; mark = i < 0 || i >= a.length ? "#" + (e.side ? LINKS.length - 1 : 0) : a[i].id;
    }
    function side(s:Number):Array { var o:Array = []; for (var i:Number = 0; i < L.length; i++) if (L[i].side == s) o.push(L[i]); return o; }
    function go():Void { // to where it is changed
        var k:Number = link(); if (k < 0) { var e:Object = find(mark); if (e.slot != undefined) { var h:Object = host.screens[34]; if (view == SwlPadDiagramFacts.PLAY) { away(34, HOME); h.at = e.slot; h.redraw(); return; } away(34, STRAIGHT); h.at = e.slot; h.shown = page; h.peek(); return; } if (e.key != undefined) { away(35, STRAIGHT); host.screens[35].change(e.key); return; } if (view != SwlPadDiagramFacts.POINTER) { SwlPadSound.play("refuse"); return; } k = 7; }
        if (k == 1) { away(34, HOME); return; } if (k == 5) { if (rumble()) { away(32, STRAIGHT); host.screens[32].peek("rumble"); } else SwlPadSound.play("refuse"); return; }
        if (k == 6) { SwlPadCfg.change("Settings.ButtonPictures", String((SwlPadCfg.num("Settings.ButtonPictures") + 1) % 4)); SwlPadCfg.flush(); redraw(); return; }
        away(35, HOME); host.screens[35].name_([0, 0, "Camera", "Sticks", "Targets", 0, 0, "Mouse, pointer"][k] || "Buttons");
    }
    static function rumble():Boolean { var A:Array = SwlPadAddons.all(); for (var i:Number = 0; i < A.length; i++) if (A[i].id == "rumble") return true; return false; }

    // ---- the mouse: what it points at is marked, a click is Cross ----
    function spot(px:Number, py:Number):Object {
        var self:SwlPadDiagram = this; var moved:Boolean = px != mx || py != my; mx = px; my = py; var i:Number; var go_:Function = function() { self.host.press(SwlPadMenu.CROSS); };
        for (i = 0; i < L.length; i++) { var e:Object = L[i]; if (e.at != undefined && SwlPadSpot.hit(e.at.hot, px, py)) return over(e.id, moved, e.at.hot, go_); } for (i = 0; i < links.length; i++) if (SwlPadSpot.hit(links[i].hot, px, py)) return over("#" + i, moved, links[i].hot, go_);
        for (i = L.length - 1; i >= 0; i--) { var p:Object = art.parts[L[i].id]; if (p != undefined && SwlPadSpot.hit(p.cold._visible ? p.cold : p.hot, px, py)) return over(L[i].id, moved, p.cold, go_); } return undefined;
    }
    function over(id:String, moved:Boolean, m:MovieClip, f:Function):Object { if (moved && id != mark) { mark = id; marks(); } return {key:"g" + id, box:m, left:f}; }

    // ---- drawing ----
    function redraw():Void { if (!open) return; gen++; turn(); if (links[5] != undefined) SwlPadArt.able(links[5], rumble()); } // from outside: something was changed
    function turn():Void { if (sided() && bag()) { stale = true; ready = false; return; } /* the bag is a step of its own, the page comes with the next */ see(); marks(); } // another page, or another side of it
    function marks():Void { // what is marked, in whatever is there already. Nothing is made here but the one bright line
        var i:Number; var k:Number = link(); for (i = 0; i < tabs.length; i++) { SwlPadArt.lit(tabs[i], views[i] == view); tabs[i].say.mc._alpha = views[i] == view ? 100 : 72; } for (i = 0; i < L.length; i++) if (L[i].at != undefined) L[i].at.hot._visible = L[i].id == mark; for (i = 0; i < links.length; i++) SwlPadArt.lit(links[i], i == k);
        if (links[6] != undefined) { var s:String = "Picture: " + ["by the controller", "PlayStation", "Xbox", "Steam Deck"][SwlPadCfg.num("Settings.ButtonPictures")]; if (links[6].t.text != s) SwlPadArt.label(links[6].t, s); }
        if (art.done) { var own:String = ["", "LT", "RT", "Back", "Start", "Touch"][view]; var is:Object = {}; for (i = 0; i < L.length; i++) is[L[i].id] = true; for (var n:String in art.parts) { art.dim(n, !is[n] && !(sided() && n == own)); art.light(n, n == mark || n == own); } bright(); } words();
    }
    static var ABOUT:Array = ["What each button does, and the one place to change all of them.", "Choose what the buttons do while you hold L2 or R2, on all four pages.", "How fast it turns, up and down the other way round, and how it follows you.", "How far the sticks have to move, running on by itself, and how long \"held\" is.", "What the D-pad chooses, and the buttons for it.", "When the controller shakes, and how strongly.", "Which controller is drawn here, and whose buttons are shown everywhere. By itself it follows the one you use."];
    function words():Void {
        var k:Number = link(); var e:Object = k < 0 ? find(mark) : undefined; if (k < 0 && e == undefined) return;
        if (box != undefined) { sign.text = e == undefined ? "" : e.sign; var x:Number = e == undefined ? 10 : sign.wide() + 20; name_._x = x; var t:String = e == undefined ? (k == 6 ? "The picture" : LINKS[k]) : e.full != undefined ? e.full : e.name; if (name_.text != t) SwlPadArt.short(name_, t, W - 80 - x); t = (e == undefined ? (k == 5 && !rumble() ? "The addon for it is not there." : ABOUT[k]) : e.about); var signs:Boolean = SwlPadHint.any(t); about.text = signs ? t : ""; if (signs) t = ""; if (plain.text != t) SwlPadArt.words(plain, t); } // a field for each word only where buttons are drawn between them
        if (help == undefined) return; says.text = first ? "Any time: main menu > System > " + TITLE : sided() ? "Page " + (page + 1) + " of 4" : SwlPadDiagramFacts.SAYS[view] != "" ? SwlPadDiagramFacts.SAYS[view] : shape == SwlPadDiagramArt.DECK ? "Trackpads and the buttons at the back: set in Steam" : "";
        help.text = host.help([held ? "" : e != undefined && view == SwlPadDiagramFacts.MENUS ? "" : e == undefined ? (k == 6 ? "Cross: another one" : "Cross: open") : e.key != undefined || e.slot != undefined ? "Cross: change it" : view == SwlPadDiagramFacts.POINTER ? "Cross: settings of the pointer" : "", "L1 / R1: tab", sided() && !held ? "Triangle: next page" : ""]);
    }
    function write(c:Object, e:Object, s:Number, h:Number):Void {
        if (c.high != h) { c.high = h; SwlPadArt.wipe(c.mc); SwlPadArt.target(c.mc, 0, 0, CW, h); SwlPadArt.plate(c.mc, 0, 0, CW, h, 3, 45); SwlPadArt.wipe(c.hot); SwlPadArt.chosen(c.hot, 0, 0, CW, h, 100); } c.sign.text = e.sign; c.sign.mc._y = h / 2 - 15; var pic:Boolean = e.icon != undefined && e.icon != ""; if (pic && c.art == undefined) { c.art = SwlPadArt.clip(c.mc, "art"); c.art._xscale = c.art._yscale = 32 / SwlPadBar.SIZE * 100; } if (c.art != undefined) host.setIcon(c, pic ? e.icon : ""); c.art._visible = pic; c.art._y = (h - 32) / 2; c.art._x = s ? 46 : CW - 78;
        var in_:Number = Math.max(46, c.sign.wide() + 14) + (pic ? 38 : 0); var w:Number = CW - in_ - 8; var two:Boolean = e.more != ""; c.name._x = s ? in_ : 8; c.name._width = w; c.name._y = two ? h / 2 - 22 : h / 2 - 13; c.name.textColor = e.none ? SwlPadArt.FAINT : SwlPadArt.TEXT; SwlPadArt.label(c.name, e.name); /* smaller again, if it is too long in larger letters */ if (c.name.textWidth > w - 3) SwlPadArt.short(c.name, e.name, w - 3); var tail:String = e.more; if (!two && c.name.text != e.name) { var A:Array = e.name.split(" "); var B:Array = []; do { B.unshift(A.pop()); SwlPadArt.short(c.name, A.join(" "), w - 3); } while (A.length > 1 && c.name.text != A.join(" ")); tail = B.join(" "); c.name._y = h / 2 - 22; } /* a long one goes on below */ var signs:Boolean = SwlPadHint.any(tail);
        if (signs) { if (c.more == undefined) { c.more = new SwlPadHint(c.mc, "more", 0, 0, w - 2, 12, s ? "left" : "right", false, SwlPadArt.FAINT); c.more.room = 15; } if (c.more.w != w - 2) { c.more.w = w - 2; c.more.text = ""; } c.more.mc._x = s ? in_ + 2 : 6; c.more.mc._y = h / 2 + 2; } if (c.more != undefined) c.more.text = signs ? tail : "";
        if (!signs && tail != "") { if (c.tail == undefined) { c.tail = SwlPadArt.text(c.mc, "tail", 0, 0, 100, 12, s ? "left" : "right", false, SwlPadArt.FAINT); c.tail.multiline = c.tail.wordWrap = true; } c.tail._x = s ? in_ : 8; c.tail._width = w; c.tail._y = h / 2 + 1; c.tail._height = e.two ? 32 : 20; SwlPadArt.words(c.tail, tail); if (e.two && c.tail.textHeight > 22) { c.name._y -= 7; c.tail._y -= 7; } } else if (c.tail != undefined) c.tail.text = "";
    }
    // The lines from the words to the buttons, which end at the rim of each. WAYS: points on the way, where the straight one would go over another button or line (the scene "diagram" looks for that)
    static var WAYS:Array = [{Touch:[-88, -73], Back:[-126, -67], Start:[108, -76], Y:[158, -56], X:[170, -12, 139, -21], DpadRight:[-126, 0, -106, -10]}, {Back:[-100, -71], Start:[100, -76], Y:[136, -55], X:[148, -12, 117, -21], DpadRight:[-52, 58, -32, 48]}, {Start:[187, -68], Y:[209, -47], X:[197, -22], DpadRight:[-188, -6, -171, -12]}]; static var ENDS:Array = [{Touch:[-60, -66]}, {}, {}];
    function way(e:Object):Array { // from its words to the rim of the button
        var k:Number = art.mc._xscale / 100; var d:Number = e.side ? 1 : -1; var P:Array = [d * (MX - 20 - CW) / k, (e.y - MY) / k, d * (MX - 30 - CW) / k, (e.y - MY) / k].concat(WAYS[shape][e.id] == undefined ? [] : WAYS[shape][e.id]); var p:Object = art.parts[e.id]; var E:Array = ENDS[shape][e.id]; var x:Number = E == undefined ? p.x : E[0]; var y:Number = E == undefined ? p.y : E[1];
        var n:Number = P.length; var dx:Number = P[n - 2] - x; var dy:Number = P[n - 1] - y; var far:Number = Math.max(1, Math.sqrt(dx * dx + dy * dy)); var r:Number = p.r + (p.r ? 1 : 0); P.push(x + dx / far * r, y + dy / far * r); return P;
    }
    function stroke(m:MovieClip, e:Object, wide:Number, col:Number, a:Number):Void { var k:Number = art.mc._xscale / 100; var P:Array = e.way; m.lineStyle(wide, col, a); m.moveTo(P[0] * k, P[1] * k); for (var j:Number = 2; j < P.length; j += 2) m.lineTo(P[j] * k, P[j + 1] * k); }
    function wire(o:Object):Void { // all lines of a page, once
        if (o.lines == undefined) { o.lines = SwlPadArt.clip(o.mc, "lines"); o.line = SwlPadArt.clip(o.mc, "line"); o.lines._x = o.line._x = MX; o.lines._y = o.line._y = MY; } o.lines.clear(); for (var i:Number = 0; i < o.L.length; i++) { var e:Object = o.L[i]; e.way = way(e); stroke(o.lines, e, 1, SwlPadArt.LINE, 50); if (!art.parts[e.id].r) dot(o.lines, e, 2, SwlPadArt.LINE, 80); } if (o == V[view]) bright();
    }
    function bright():Void { var o:Object = V[view]; if (o.line == undefined) return; o.line.clear(); var e:Object = find(mark); if (e == undefined) return; if (e.way == undefined) e.way = way(e); stroke(o.line, e, 5, 0, 45); stroke(o.line, e, 2, SwlPadArt.GOLD, 100); if (!art.parts[e.id].r) dot(o.line, e, 3, SwlPadArt.GOLD, 100); o.line.lineStyle(); }
    function dot(m:MovieClip, e:Object, r:Number, col:Number, a:Number):Void { var k:Number = art.mc._xscale / 100; var n:Number = e.way.length; var x:Number = e.way[n - 2] * k; var y:Number = e.way[n - 1] * k; m.lineStyle(); m.beginFill(col, a); m.moveTo(x - r, y); m.lineTo(x, y - r); m.lineTo(x + r, y); m.lineTo(x, y + r); m.lineTo(x - r, y); m.endFill(); }
    function frame():Void { if (fresh) { fresh = false; return; } /* the step that opened it has done enough */ hold(); if (!ready) { work(); return; } if (host.tick % 30 == 0 && sided()) { plan(view); L = V[view].L; ready = false; marks(); } } // names and pictures of what is on the hotbar may come later
}
