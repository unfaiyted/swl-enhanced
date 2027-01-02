// Character creation with the controller (see docs/login.md), a part of SwlPadLogin: marks the controls of the game's own pages and calls what a click on them calls. Barber shop and plastic surgeon are pages of the same clip.
// A page that is not as expected is left to the pointer. No name is read: only whether a field has the focus and whether the game has enabled its own button.
class SwlPadCreate {
    static var g:MovieClip; static var p:MovieClip; static var pay:MovieClip; static var under:Object; static var page:String = ""; // the game's clip, its page, the payment dialog, where the mark was under a dialog
    static var grp:String = ""; static var at:Number = 0; static var armed:Boolean = false; static var armedAt:Number = 0; static var note:String = ""; static var noteAt:Number = 0; static var due:Number = -1; static var dueAt:Number = 0; static var sexAt:Number = -9999;
    static var rx:Number = 0; static var ry:Number = 0; static var last:Number = 0; static var mark:MovieClip; static var help:MovieClip; static var drawn:String = ""; static var said:String = "";
    // Where a direction leads at the edge of a group; a group that is not there passes it on.
    static var LINKS:Object = {factions:{d:"plays"}, plays:{u:"factions", d:"nav"}, tabs:{r:"items", d:"gender"}, items:{l:"tabs", d:"colors"}, colors:{u:"items", l:"gender", d:"nav"}, gender:{u:"tabs", l:"tabs", r:"items", d:"size"}, size:{u:"gender", d:"nav"}, fields:{r:"outfit", d:"outfit"}, outfit:{u:"fields", l:"fields", r:"nav", d:"nav"}, nav:{}, pay:{}, video:{}};
    static var OVER:Object = {faction:"plays", body:"size", outfit:"items", classes:"tabs", name:"outfit", barber:"items", surgeon:"size"}; // above the bar at the bottom
    static var FIRST:Object = {faction:"factions", body:"tabs", outfit:"tabs", classes:"tabs", name:"fields", barber:"tabs", surgeon:"tabs", pay:"pay", video:"video"};

    static function ok(m:MovieClip):Boolean { return m != undefined && m._parent != undefined && m._visible; }
    // ---- which page ----
    static function look(clip:MovieClip):Object {
        g = clip; p = g.m_CurrentPanel; pay = undefined; if (!ok(p)) { p = undefined; for (var k:String in g) if (k.substr(0, 8) == "CC_Panel" && ok(g[k]) && (p == undefined || g[k].getDepth() > p.getDepth())) p = g[k]; }
        var n:String = which(); if (n != page) { if (n == "video" || n == "pay") under = {page:page, grp:grp, at:at}; page = n; enter(n); if (under.page == n) { grp = under.grp; at = under.at; } if (n != "video" && n != "pay") under = undefined; } if (n == "" || group(FIRST[n]).length == 0) return {name:"creation", hint:"Sticks: pointer     Cross: click, hold it to turn the character     L2 / R2: zoom     Names need the keyboard"};
        return {name:"creation, " + n, page:n, list:[]};
    }
    static function which():String {
        if (p == undefined) return ""; var d:MovieClip = g.m_CurrentDialog; if (ok(d)) { var c:MovieClip = d.GetContent(); if (ok(c) && ok(c.m_ConfirmButton) && ok(c.m_CancelButton)) { pay = c; return "pay"; } }
        if (p.m_TemplarsSelector != undefined) return p.m_VideoPlayerIsOpen ? "video" : "faction"; if (p.m_NamingBox != undefined) return "name"; if (p.m_ClassSelectBox != undefined) return "classes"; if (p.m_OutfitSelectBox != undefined) return "outfit";
        if (p.m_FeatureSelectBox == undefined) return ""; return p.m_GenderSelector != undefined ? "body" : p.m_ProceedButton == undefined ? "" : p.m_CharacterSizeSlider != undefined ? "surgeon" : "barber";
    }
    static function enter(n:String):Void {
        armed = false; note = ""; due = -1; grp = n == "" ? "" : FIRST[n]; at = 0; if (grp == "tabs") at = Math.max(0, chosen("tabs"));
        if (n == "faction") { var F:Object = _global.Enums.Factions; var o:Array = [F.e_FactionIlluminati, F.e_FactionTemplar, F.e_FactionDragon]; for (var i:Number = 1; i < 3; i++) if (g.m_CurrentFaction == o[i] && group("factions").length == 3) at = i; }
    }

    // ---- the controls ----
    static function box():MovieClip { return p.m_ClassSelectBox != undefined ? p.m_ClassSelectBox : p.m_OutfitSelectBox != undefined ? p.m_OutfitSelectBox : p.m_FeatureSelectBox; }
    static function back():MovieClip { return p.m_BackButton != undefined ? p.m_BackButton : p.m_CancelButton; }
    static function next():MovieClip { return p.m_ForwardButton != undefined ? p.m_ForwardButton : p.m_ProceedButton; }
    static function items():MovieClip { return p.m_HexGridPicker.m_ItemList; }
    static function put(o:Array, m:MovieClip):Void { if (ok(m) && !m.disabled) o.push(m); }
    static function group(n:String):Array { // its clips; for the pictures only as many entries as there are, as most are scrolled away
        var o:Array = []; var i:Number;
        if (n == "factions") { put(o, p.m_IlluminatiSelector); put(o, p.m_TemplarsSelector); put(o, p.m_DragonSelector); } else if (n == "plays") { put(o, p.m_PlayButtonIlluminati); put(o, p.m_PlayButtonTemplars); put(o, p.m_PlayButtonDragon); }
        else if (n == "tabs") { var b:MovieClip = box(); for (i = 0; i < 9; i++) put(o, b[(p.m_ClassSelectBox != undefined ? "m_ClassButton_" : "m_Feature_") + i]); }
        else if (n == "items") { if (ok(p.m_HexGridPicker)) o.length = items().dataProvider.length > 0 ? items().dataProvider.length : 0; }
        else if (n == "colors") { var h:MovieClip = p.m_HexGridPicker; if (ok(h) && h.m_ColorTitle._visible) for (i = 0; i < h.m_ColorList.dataProvider.length && i < 30; i++) { var c:MovieClip = h["Color_" + (i + 1)]; if (!ok(c)) break; o.push(c); } }
        else if (n == "gender") { put(o, p.m_GenderSelector.m_ButtonGenderMale); put(o, p.m_GenderSelector.m_ButtonGenderFemale); } else if (n == "size") put(o, p.m_CharacterSizeSlider);
        else if (n == "fields") { put(o, p.m_NamingBox.m_NickNameInput); put(o, p.m_NamingBox.m_FirstNameInput); put(o, p.m_NamingBox.m_LastNameInput); } else if (n == "outfit") { put(o, p.m_OutfitSelector.m_ButtonOutfitStreet); put(o, p.m_OutfitSelector.m_ButtonOutfitClass); }
        else if (n == "nav") { put(o, back()); put(o, next()); } else if (n == "pay") { put(o, pay.m_CancelButton); put(o, pay.m_ConfirmButton); } else if (n == "video") put(o, p.m_CloseButton);
        return o;
    }
    static function chosen(n:String):Number { // what the game has chosen in it, -1 for nothing
        if (n == "items") { var s:Number = items().selectedIndex; return s >= 0 ? s : -1; } if (n == "colors") { var c:Number = p.m_HexGridPicker.m_ColorList.selectedIndex; return c >= 0 ? c : -1; }
        var a:Array = group(n); for (var i:Number = 0; i < a.length; i++) if (a[i].selected) return i; return -1;
    }
    static function picture(i:Number):MovieClip { var L:MovieClip = items(); for (var k:Number = 0; k < L.renderers.length; k++) { var r:MovieClip = L.renderers[k]; if (r.index == i && r.data != undefined) return r; } return undefined; }
    static function area(n:String, i:Number):Object {
        var m:MovieClip = n == "items" ? picture(i) : group(n)[i]; if (!ok(m)) return undefined; if (n == "items" && m.m_ImageMask != undefined) m = m.m_ImageMask; else if (n == "colors" && m.m_Color != undefined) m = m.m_Color; else if ((n == "nav" || n == "factions") && m.m_Background != undefined) m = m.m_Background;
        if (n == "tabs") return row(m); if (n == "gender" || n == "outfit") return hex(m); if (n == "fields" && ok(m.m_Stroke)) m = m.m_Stroke; return bounds(m, n == "size" ? 6 : n == "colors" ? 3 : 0);
    }
    static function bounds(m:MovieClip, more:Number):Object { if (!ok(m)) return undefined; var b:Object = m.getBounds(SwlPadLogin.inst.root); var w:Number = b.xMax - b.xMin; if (!(w > 3 && w < 9000)) return undefined; return {x:b.xMin - more, y:b.yMin - more, w:w + 2 * more, h:b.yMax - b.yMin + 2 * more}; }
    // What can be seen of a control: the light around a chosen one is a part of its clip and grows and shrinks.
    static function row(m:MovieClip):Object { var a:Object = bounds(m, 0); var l:TextField = m.m_Label; if (a == undefined || l == undefined) return a; var y:Number = point(m, 0, l._y + l._height / 2).y; var h:Number = Math.min(y - a.y, a.y + a.h - y); if (!(h > 4)) return a; a.y = y - h; a.h = 2 * h; return a; }
    static function hex(m:MovieClip):Object { var b:Object = m.getBounds(m); if (!(b.xMax >= 300 && b.yMax >= 260)) return bounds(m, 0); var p0:Object = point(m, 0, 0); var p1:Object = point(m, 300, 260); return {x:p0.x, y:p0.y, w:p1.x - p0.x, h:p1.y - p0.y}; } // the hexagon as it was drawn, 300 by 260
    static function point(m:MovieClip, x:Number, y:Number):Object { var o:Object = {x:x, y:y}; m.localToGlobal(o); SwlPadLogin.inst.root.globalToLocal(o); return o; }
    static var lit:MovieClip; // it has the look the game gives to what is under the mouse. Only its picture changes, nothing is told to the page
    static function light(m:MovieClip):Void { if (m != lit) { if (ok(lit) && lit.state == "over") lit.setState("out"); lit = m; } if (ok(lit) && !lit.disabled && lit.setState != undefined && lit.state != "over" && lit.state != "down") lit.setState("over"); }
    static function middle(n:String, i:Number):Object { var a:Object = area(n, i); return a == undefined ? undefined : {x:a.x + a.w / 2, y:a.y + a.h / 2}; }
    static function click(m:MovieClip):Boolean { if (!ok(m) || m.disabled) return false; if (m.handleClick != undefined) m.handleClick(0, 0); else m.onRelease(); return true; } // the two kinds of buttons the game has there

    // ---- moving ----
    static function go(dx:Number, dy:Number, quick:Boolean):Void { // quick: a direction is being held, that never leaves a group
        if (grp == "size" && dx != 0) { size(dx); return; } var a:Array = group(grp); if (!a.length) { enter(page); return; } if (at >= a.length) at = a.length - 1; var to:Number = -1;
        if (grp == "items") { var c:Number = at % 3 + dx; var last_:Number = a.length - 1; if (dx != 0) { if (c >= 0 && c < 3 && at + dx <= last_) to = at + dx; } else { to = at + 3 * dy; if (to > last_ && Math.floor(last_ / 3) > Math.floor(at / 3)) to = last_; if (to < 0 || to > last_) to = -1; } }
        else to = beside(a.length, dx, dy);
        if (to >= 0) { at = to; if (grp == "fields" && typing()) into(a[to]); if (grp == "items") show(to); if (grp == "tabs") { due = to; dueAt = getTimer(); } return; }
        if (quick) return; var d:String = dx < 0 ? "l" : dx > 0 ? "r" : dy < 0 ? "u" : "d"; var n:String = grp == "nav" && d == "u" ? OVER[page] : LINKS[grp][d]; for (var i:Number = 0; i < 6 && n != undefined && !group(n).length; i++) n = LINKS[n][d]; if (n == undefined) return;
        settle(); var from:Object = middle(grp, at); var was:String = grp; if (typing()) quiet(); grp = n; at = 0;
        if (n == "tabs" || (n == "items" && was != "colors" && was != "nav")) { at = Math.max(0, chosen(n)); if (n == "items") show(at); return; }
        var best:Number = 1e9; var many:Number = group(n).length; for (var j:Number = 0; j < many; j++) { var m:Object = middle(n, j); if (m == undefined) continue; var far:Number = Math.abs(m.x - from.x) + Math.abs(m.y - from.y) * 2; if (far < best) { best = far; at = j; } } // the nearest
    }
    static function beside(n:Number, dx:Number, dy:Number):Number { // by rows: the colours are a honeycomb
        var from:Object = middle(grp, at); var M:Array = []; var row:Number = 1e9; for (var i:Number = 0; i < n; i++) { var m:Object = middle(grp, i); M.push(m); if (dy != 0 && i != at) { var off:Number = (m.y - from.y) * dy; if (off > 4 && off < row) row = off; } }
        var best:Number = -1; var least:Number = 1e9; for (var k:Number = 0; k < n; k++) { if (k == at || M[k] == undefined) continue; var x:Number = M[k].x - from.x; var y:Number = (M[k].y - from.y) * dy; var far:Number = dx != 0 ? x * dx : Math.abs(x); if (dx != 0 ? Math.abs(M[k].y - from.y) <= 4 && far > 1 : Math.abs(y - row) <= 4) if (far < least - .5) { least = far; best = k; } } return best;
    }
    static function show(i:Number):Void { var L:MovieClip = items(); var row:Number = Math.floor(i / 3); var top:Number = L.scrollPosition > 0 ? L.scrollPosition : 0; if (row < top) L.scrollPosition = row; else if (row > top + 2) L.scrollPosition = row - 2; }
    static function size(d:Number):Void { var s:MovieClip = p.m_CharacterSizeSlider; var v:Number = Math.max(s.minimum, Math.min(s.maximum, s.value + d * (s.maximum - s.minimum) / 20)); if (isNaN(v) || v == s.value) return; s.value = v; p.OnCharacterSizeSliderChanged(); }
    static function settle():Void { if (due < 0) return; var i:Number = due; due = -1; tab(i); } // the mark runs along the parts at once, the game follows when it rests
    static function tab(i:Number):Void { var b:MovieClip = group("tabs")[i]; if (!b.selected) click(b); }
    static function turn(d:Number):Void { // L1 / R1: the part before or after
        var n:Number = group("tabs").length; if (!n) return; var i:Number = due >= 0 ? due : chosen("tabs"); i = i < 0 ? 0 : (i + d + n) % n; due = i; dueAt = getTimer(); if (grp != "tabs") { settle(); if (grp == "items" || !group(grp).length) { grp = group("items").length ? "items" : "tabs"; at = Math.max(0, chosen(grp)); if (grp == "items") show(at); } } else at = i;
    }

    // ---- pressing ----
    static function typing():Boolean { if (p.m_NamingBox == undefined) return false; var a:Array = group("fields"); for (var i:Number = 0; i < a.length; i++) if (a[i].focused) return true; return false; }
    static function unlit(but:MovieClip):Void { var a:Array = group("fields"); for (var i:Number = 0; i < a.length; i++) if (a[i] != but && a[i].focused) a[i].focused = false; }
    static function into(m:MovieClip):Void { unlit(m); m.focused = true; }
    static function quiet():Void { unlit(undefined); Selection.setFocus(null); } // both: the game's FocusHandler takes no notice when a text loses the keyboard to nothing, so its field would stay lit, and count as written in, for good
    static function tell(s:String):Void { note = s; noteAt = getTimer(); }
    static function press(b:Number, quick:Boolean):Void {
        var n:Number = getTimer(); var yes:Boolean = armed && n - armedAt < 4000; if (yes && (b == 12 || b == 14) && n - armedAt < 300) return; // a double press is no answer
        armed = false; note = ""; if (b < 4) { go(b == 3 ? 1 : b == 2 ? -1 : 0, b == 1 ? 1 : b == 0 ? -1 : 0, quick); return; }
        if (b == 4) { com.GameInterface.DistributedValue.SetDValue("mainmenu_window", true); return; } if (b == 16 || b == 17) { zoom(b == 17 ? 1 : -1); return; } if (b == 8 || b == 9) { turn(b == 9 ? 1 : -1); return; }
        if (b == 13) { due = -1; if (yes) return; if (page == "pay") click(pay.m_CancelButton); else if (page == "video") shut(); else if (typing()) quiet(); else click(back()); return; }
        if (b == 15) { if (page == "faction") { var v:Array = group("plays"); if (grp != "factions" && grp != "plays") { grp = "factions"; at = 0; } click(v[at]); } return; }
        if (b == 14) { if (page != "faction" && page != "video" && page != "pay") forward(yes); return; } if (b != 12) return;
        var a:Array = group(grp); if (at >= a.length) return; var m:MovieClip = a[at];
        if (page == "video") shut(); else if (page == "pay") { if (m == pay.m_CancelButton) click(m); else if (yes) click(m); else arm(); }
        else if (grp == "tabs") { due = -1; tab(at); if (group("items").length) { grp = "items"; at = Math.max(0, chosen("items")); show(at); } }
        else if (grp == "items") { if (items().selectedIndex != at) items().selectedIndex = at; } else if (grp == "colors") { var c:MovieClip = p.m_HexGridPicker.m_ColorList; if (c.selectedIndex != at) c.selectedIndex = at; } // the lists tell the page, as after a click
        else if (grp == "gender") { if (!m.selected && n - sexAt > 1200) { sexAt = n; click(m); } } // the game holds its camera for a second then
        else if (grp == "outfit") { if (!m.selected) click(m); }
        else if (grp == "fields") { if (!m.focused) into(m); else if (at + 1 < a.length) { at++; into(a[at]); } else { quiet(); forward(false); } }
        else if (grp == "nav" && m == next()) forward(yes); else click(m);
    }
    static function arm():Void { armed = true; armedAt = getTimer(); }
    static function shut():Void { if (p.m_BackButton.disabled) p.CloseFactionVideoPlayer(); } // while it fades out the page is open again already
    static function forward(yes:Boolean):Void {
        settle(); var m:MovieClip = next(); if (!ok(m)) return;
        if (m.disabled) { tell(page == "name" ? "All three names need 3 letters or more, from the keyboard" : page == "classes" ? "Choose a class first" : page == "body" || page == "outfit" ? "One of these choices is locked" : "Nothing is changed yet, or a choice is locked"); return; }
        if (page == "name" && !yes) { quiet(); grp = "nav"; at = group("nav").length - 1; arm(); return; } click(m);
    }

    // ---- the character: the game's own answers to dragging and to the wheel ----
    static function stick(z:String, mine:Boolean):Void { rx = ry = 0; if (!mine || z == undefined || z.length != 9) return; rx = (parseInt(z.substr(4, 2), 10) - 10) / 10; ry = (parseInt(z.substr(6, 2), 10) - 10) / 10; if (isNaN(rx) || isNaN(ry)) rx = ry = 0; }
    static function frame():Void {
        var n:Number = getTimer(); var t:Number = Math.min(100, n - last) / 1000; last = n; if (page == "") return; if (armed && n - armedAt > 4000) armed = false; if (note != "" && n - noteAt > 4000) note = "";
        if (due >= 0 && n - dueAt > 220) settle(); if (grp == "tabs" && due < 0) { var c:Number = chosen("tabs"); if (c >= 0) at = c; } // the mouse may choose too
        if (grp == "fields") { var f:Array = group(grp); for (var i:Number = 0; i < f.length; i++) if (f[i].focused) at = i; }
        var many:Number = group(grp).length; if (!many) { grp = FIRST[page]; at = 0; } else if (at >= many) at = many - 1;
        if ((rx == 0 && ry == 0) || page == "faction" || page == "video" || page == "pay" || g.m_WasHit) return; // m_WasHit: the mouse is dragging
        g.m_WasHit = true; g.m_LastPos.x = _root._xmouse - rx * 260 * t; g.m_LastPos.y = _root._ymouse - ry * 300 * t; g.OnMouseMove(); g.m_WasHit = false;
    }
    static function zoom(d:Number):Void {
        if (page == "faction" || page == "video" || page == "pay") return; if (page != "barber" && page != "surgeon") { g.m_CameraController.MouseWheel(d); return; }
        var v:Number = Math.max(g.m_SurgeryCameraDistanceMin, Math.min(g.m_SurgeryCameraDistanceMax, g.m_SurgeryCameraDistance - d * .05)); if (!isNaN(v)) g.m_SurgeryCameraDistance = v;
    }

    // ---- drawing ----
    static function clear():Void { light(undefined); mark.removeMovieClip(); help.removeMovieClip(); mark = help = undefined; drawn = said = ""; }
    static function leave():Void { if (page == "" && mark == undefined && help == undefined) return; clear(); page = ""; under = undefined; g = p = pay = undefined; rx = ry = 0; due = -1; armed = false; }
    static function hints(marks:Boolean):Array { // the most important first: what has no room is left out from the end
        if (armed) return ["Cross again: " + (page == "pay" ? "pay" : "create the character"), "Circle: no"]; if (note != "") return [note]; if (!marks) return ["Cross: click", "D-pad: choose without the pointer", "L2 / R2: zoom"];
        var cam:Array = ["R3: pointer", "Right stick turns", "L2 / R2: zoom"]; if (page == "faction") return [grp == "plays" ? "Cross: watch" : grp == "nav" ? "Cross: back" : "Cross: choose", "Triangle: video", "R3: pointer"]; if (page == "video") return ["Circle: close the video", "R3: pointer"]; if (page == "pay") return ["Cross: choose", "Circle: do not pay", "R3: pointer"];
        if (page == "name") return typing() ? ["Type with the keyboard", "Cross: next name", "Circle: done"] : grp == "fields" ? ["Cross: type, on the keyboard"].concat(cam) : ["Cross: choose"].concat(cam); if (grp == "size") return ["Left / Right: size"].concat(cam); return [grp == "tabs" && page != "classes" ? "Cross: open" : "Cross: choose"].concat(cam);
    }
    static function face(m:MovieClip, x:Number, y:Number, i:Number):Void { var c:MovieClip = SwlPadArt.clip(m, "f" + i); c._x = x; c._y = y; SwlPadArt.box(c, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 95); SwlPadArt.glyph(SwlPadArt.clip(c, "g"), true, i, 1.2); }
    static function draw(link:Number):Void {
        var root:MovieClip = SwlPadLogin.inst.root; var marks:Boolean = link == 2; var a:Object = marks ? area(grp, at) : undefined; var B:Object = bounds(back(), 0); var N:Object = page == "video" || page == "pay" ? undefined : bounds(next(), 0); var T:Object = marks && page != "pay" && group("tabs").length ? bounds(box(), 0) : undefined; var P:Object = marks && page == "faction" ? area("plays", grp == "nav" ? 0 : at) : undefined;
        var soft:Boolean = a != undefined && (grp == "tabs" || grp == "items" || grp == "gender" || grp == "outfit" || grp == "size"); var it:MovieClip = !soft ? undefined : grp == "items" ? picture(at) : grp == "size" ? p.m_CharacterSizeSlider.thumb : group(grp)[at]; light(it); // these show the place with the game's own look, not with a frame
        var s:String = !marks ? "" : [num(a), num(B), num(N), num(T), num(P), grp, page, armed].join(" ");
        if (s != drawn || (s != "" && !ok(mark))) { drawn = s; mark.removeMovieClip(); mark = undefined; if (s != "") { mark = root.createEmptyMovieClip("swlpadmarkc", 15);
            if (soft) { if (grp != "size" && it.setState == undefined) SwlPadArt.box(SwlPadArt.clip(mark, "c"), a.x + 2, a.y + 2, a.w - 4, a.h - 4, 4, SwlPadArt.LINE, 14);
                if (grp == "size") { SwlPadArt.box(SwlPadArt.clip(mark, "d"), a.x + a.w + 6, a.y + a.h / 2 - 12, 26, 24, 6, SwlPadArt.GROUND, 95); SwlPadHint.line(mark, "k", a.x + a.w + 6, a.y + a.h / 2 - 12, 26, 14, "center", false, SwlPadArt.TEXT, "Left / Right"); } else if (grp == "tabs") face(mark, a.x + a.w - 22, a.y + a.h / 2, 2); else face(mark, a.x + a.w * .75, a.y + 1, 2); } // the row's right end, the hexagon's upper right corner
            else if (a != undefined) { var c:MovieClip = SwlPadArt.clip(mark, "c"); c._x = a.x; c._y = a.y; var r:Number = a.w < 60 && grp != "size" ? 0 : 4; if (r) SwlPadArt.box(c, 2, 2, a.w - 4, a.h - 4, r, armed ? SwlPadArt.GOLD : SwlPadArt.LINE, armed ? 28 : 12); SwlPadArt.ring(c, 1, 1, a.w - 2, a.h - 2, r, 4, SwlPadArt.GROUND, 55); SwlPadArt.ring(c, 1, 1, a.w - 2, a.h - 2, r, 2, SwlPadArt.GOLD, 100); if (r && grp != "size" && grp != "nav" && page != "video") face(c, 0, 0, 2); } // on the corner: no label is there
            if (B != undefined && page != "video" && page != "pay") face(mark, B.x + B.w + 14, B.y + B.h / 2, 1); if (N != undefined) face(mark, N.x - 14, N.y + N.h / 2, 3); if (P != undefined) face(mark, P.x + 26, P.y + P.h / 2, 0);
            if (T != undefined) { var y:Number = Math.max(2, T.y - 30); SwlPadArt.key(mark, "l1", T.x, y, "L1"); SwlPadArt.key(mark, "r1", T.x + T.w - 29, y, "R1"); } } }
        var H:Array = link == 0 ? [] : hints(marks); var v:Object = Stage["visibleRect"]; var bar:Object = bounds(p.m_NavigationBar, 0); var left:Number = B == undefined ? v.x + 20 : B.x + B.w + 32; var right:Number = v.x + v.width - 20; if (N != undefined) right = N.x - 32; else if (B != undefined) left = Math.max(left, v.x + 200); // in the empty middle of the game's bar
        var top:Number = bar == undefined || bar.y > v.y + v.height - 20 ? v.y + v.height - 40 : bar.y + (Math.min(52, v.y + v.height - bar.y) - 28) / 2; if (N == undefined) right = v.x + v.width - (left - v.x); var W:Number = Math.min(860, right - left); var x:Number = left + (right - left - W) / 2; var t:String = H.join("     ") + [Math.round(x), Math.round(top), Math.round(W)].join(" "); if (t == said) return; said = t; help.removeMovieClip(); help = undefined; if (!H.length || W < 120) return;
        help = root.createEmptyMovieClip("swlpadmarkh", 47); help._x = x; help._y = top; SwlPadArt.glass(help, 0, 0, W, 28, 6, 96); if (armed) { var gold:MovieClip = SwlPadArt.fade(help, 0, 0, W, 28, false, [SwlPadArt.GOLD, SwlPadArt.GOLD], [46, 14], [0, 255]); SwlPadArt.path(gold, 0, 0, W, 28, 6); gold.endFill(); }
        var h:SwlPadHint = SwlPadHint.line(help, "t", 8, 2, W - 16, 14, "center", false, SwlPadArt.TEXT, H.join("     ")); while (h.rows > 1 && H.length > 1) { H.pop(); h.text = H.join("     "); }
    }
    static function num(a:Object):String { return a == undefined ? "-" : [Math.round(a.x), Math.round(a.y), Math.round(a.w), Math.round(a.h)].join(","); }
}
