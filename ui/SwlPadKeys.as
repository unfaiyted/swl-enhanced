// The game names keyboard keys in its own displays. While the controller is in use, the button the player has on that key is drawn there instead, on top of the game's display: its texts are only hidden, never changed.
class SwlPadKeys {
    static var PAD:Array = [["A", "Cross"], ["B", "Circle"], ["Y", "Triangle"], ["X", "Square"], ["LB", "L1"], ["RB", "R1"], ["L3", "L3"], ["R3", "R3"], ["DpadUp", "D-pad up"], ["DpadRight", "D-pad right"], ["DpadDown", "D-pad down"], ["DpadLeft", "D-pad left"], ["Start", "Options"], ["Touch", "Touchpad"]];
    static var BAR:Array = [["m_HotkeyLabel0", "Q"], ["m_LMB_Hotkey", "MOUSE1"], ["m_HotkeyLabel2", "1"], ["m_RMB_Hotkey", "MOUSE2"], ["m_HotkeyLabel4", "2"], ["m_HotkeyLabel5", "E"], ["m_HotkeyLabel_Gadget", "C"], ["m_HotkeyLabel_Potion", "TAB"], ["m_HotkeyLabel_Sprint", "X"]]; // the ability bar's labels and the game's own keys for them
    static var S:Number = 14; // pictures are drawn at this text size and then scaled
    var host:SwlPadBar; var mc:MovieClip; var held:Array; var tick:Number; var ids:Number; var told:Object;
    function SwlPadKeys(b:SwlPadBar) { host = b; held = []; tick = ids = rested = 0; had = false; told = {}; mc = b.root.createEmptyMovieClip("keypictures", 64); SwlPadRota.add(b, "keys", this, true, "frame", true); }
    function stop():Void { SwlPadRota.end(this); drop(undefined, 0); mc.removeMovieClip(); }
    function on_():Boolean { return host.linked && !host.hand && SwlPadCfg.num("Settings.ButtonHints") != 0; }
    function once(s:String):Void { if (told[s]) return; told[s] = true; SwlPadBar.say("keys: " + s); }

    // ---- which button ----
    static var found_:Object; static var of:Object; static var page:Number; static var box_:Boolean; // what was found, until a setting or the page of the hotbar changes: a thing you can use is asked about in every step
    static function button(key:String):String { if (of !== SwlPadCfg.nums || page != SwlPadCfg.page || box_ != SwlPadHint.xbox || found_ == undefined) { box_ = SwlPadHint.xbox; of = SwlPadCfg.nums; page = SwlPadCfg.page; found_ = {}; keys_ = {}; } var b:String = found_["k" + key]; if (b == undefined) b = found_["k" + key] = seek(key); return b; }
    static function seek(key:String):String { // as SwlPadHint writes it, with the colon it takes as the sign that the button is meant; "" if there is none
        var tab:Boolean = SwlPadCfg.num("Settings.TabTarget") != 0;
        for (var i:Number = 0; i < PAD.length; i++) { var v:String = tab ? SwlPadCfg.str("TabTarget." + PAD[i][0]) : ""; if (v == "") v = SwlPadCfg.str("Buttons." + PAD[i][0]); if (v.toUpperCase() == key) return PAD[i][1] + ":"; }
        for (var s:Number = 0; s < 16; s++) if (SwlPadCfg.slot(s) == key) for (var p:Number = 0; p < PAD.length; p++) if (PAD[p][0] == SwlPadCfg.SLOTS[s % 8]) return (s < 8 ? "L2 " : "R2 ") + PAD[p][1] + ":";
        return "";
    }
    static var LAYERS:Array = [["HoldStart", "Options"], ["HoldBack", "{Create}"], ["HoldTouch", "Touchpad"]]; // buttons that are held, from bar.xml
    static function layer(key:String):String { // "Options + D-pad left:". Only for sentences: a label of the game is too small for two
        button(""); var b:String = found_["l" + key]; if (b != undefined) return b; b = ""; for (var l:Number = 0; l < LAYERS.length && b == ""; l++) { if (l == 2 && SwlPadHint.xbox) break; /* it has no touchpad */ for (var i:Number = 0; i < PAD.length; i++) { var v:String = SwlPadCfg.values[LAYERS[l][0] + "." + PAD[i][0]]; if (v != undefined && v.toUpperCase() == key) { b = LAYERS[l][1] + " + " + PAD[i][1] + ":"; break; } } } found_["l" + key] = b; return b;
    }
    static function direct():Boolean { return SwlPadCfg.num("Settings.DirectCommands") != 0; } // our buttons give commands, whatever key the game has for them. Off: they press keys
    static function keyOf(s:String, def:String, small:Boolean):String { // the client puts the key into the text itself. Whether we then read "F" or still its "<variable ...>" is not known, so both work
        var n:String = (small ? "s" : "l") + def + "|" + s; var k:String = keys_[n]; if (k == undefined) k = keys_[n] = keyOf_(s, def, small); return k; } static var keys_:Object = {}; // a dozen labels are asked about six times a second, and each would be looked for in the list of all commands. Forgotten together with the buttons
    static function keyOf_(s:String, def:String, small:Boolean):String {
        if (s == undefined || s.indexOf("<") >= 0) return def; s = s.split(" ").join("").toUpperCase(); if (s.length < 2 || SwlPadCfg.action(s) != undefined) return s; return small ? def : s; // short labels are abbreviated in a way we do not know
    }

    // ---- where the game names one. each: {f: text or clip, b: button, also: hidden with it, words: a sentence around it} ----
    function add(o:Array, f:Object, key:String, small:Boolean, also:Object):Void {
        if (f == undefined) return; if (f.text != undefined) { if (!direct() || f.text == "") key = keyOf(f.text, key, small); if (key == "") return; } /* whatever key stands there: the game's display for a command is ours for the same one */ var b:String = button(key); if (b == "") { once("no button for " + key + ", the game's hint stays"); return; } o.push({f:f, b:b, also:also, calm:small, slim:small && b.indexOf(" ") > 0 && b.charAt(2) == " "});
    }
    static function part(n:String):Object { var c:Object = _root[n.toLowerCase()]; return c == undefined ? _root[n] : c; }
    function quick():Array { var o:Array = []; add(o, part("CrosshairController")["m_UseBox"]["UseBoxHotKey"], "F", false); return o; } // a new box for every thing looked at
    // ---- "(L) to view": the notice for something you found. The touchpad opens it while it is there ----
    var found:Object; // {id, screen, at}: what the last notice was about
    var none:Number; var rested:Number; function notice():Object { // the clips all have the same name, so by depth, the newest first. Never compare with m_TutorialClip: Flash finds a clip by its name, so once that hint is gone the variable means whatever notice came after it
        var g:MovieClip = MovieClip(part("GetEffectsController")); if (g == undefined) return undefined; var high:Number = g.getNextHighestDepth(); if (high === none && ++rested % 4 != 0 && !(MovieClip(g.getInstanceAtDepth(high - 1))["m_Id"] > 0)) return undefined; none = undefined; /* nothing the last time, and nothing on top of it since */ var top:Number = Math.min(200, high); for (var d:Number = top - 1; d >= 0; d--) { var c:MovieClip = g.getInstanceAtDepth(d); if (c != undefined && c.m_Id > 0 && c.m_DismissClip == undefined && (SwlPadPost.is_(c) || screenOf(c.m_Id))) return c; } none = high; return undefined;
    }
    static function screenOf(id:Number):Number { var E:Object = _global.Enums.LoreNodeType; var y:Number = com.GameInterface.LoreBase.GetTagType(id); if (y == undefined) return 0; if (y == E.e_Pets || y == E.e_Mounts || y == E.e_Emotes) return 22; if (y == E.e_Teleports) return 6; return y == E.e_Lore || y == E.e_Achievement || y == E.e_SubAchievement || y == E.e_SeasonalAchievement || y == E.e_SeasonalSubAchievement ? 20 : 0; }
    function view(o:Array):Void {
        var c:Object = notice(); if (c == undefined) return; var post:Boolean = SwlPadPost.is_(c); var s:Number = post ? POST : screenOf(c.m_Id); if (!s) return; var b:String = button("FOCUS"); if (b == "") { once("no button for the parts of the HUD, so a notice keeps its key"); return; } found = {id:c.m_Id, screen:s, at:getTimer(), c:c}; if (post) { var P:Object = c.m_LoreText; var g:Object = P.m_Hotkey.text != undefined && P.m_Hotkey.text != "" ? P.m_Hotkey : P.m_TagText; if (g.text == undefined) { once("the notice of a message is not as expected"); return; } var r:String = b + (b == "Touchpad:" ? " press " + SwlPadHint.word("Touchpad") + " to read it" : " to read it"); if (g == P.m_TagText) { if (c.swlsays == undefined) c.swlsays = bare(String(g.text)); if (c.swlsays != "") r = c.swlsays + "   " + r; } o.push({f:g, b:b, words:r, inside:true}); return; }
        var T:Object = c.m_AchievementText; var f:Object = c.m_LoreText != undefined ? c.m_LoreText.m_Hotkey : T != undefined ? T.m_Description : c.m_Description.m_Text; if (f.text == undefined) { once("a notice is not as expected, its key stays"); return; }
        var v:String = String(_global.com.Utils.LDBFormat.LDBGetText("MiscGUI", "toView")); if (v == "undefined" || v == "") v = "to view"; var w:String = b + (b == "Touchpad:" ? " press " + SwlPadHint.word("Touchpad") + " " : " ") + v; /* its picture alone says too little */ if (s == 20 && T != undefined) { var t:String = bare(String(com.GameInterface.LoreBase.GetTagText(c.m_Id))); if (t != "" && t != "undefined") w = t + "   " + w; } o.push({f:f, b:b, words:w, inside:true});
    }
    static var POST:Number = -1; // no screen of ours: the game shows the message itself
    function open():Number { // the touchpad was pressed: the screen for it, or 0. Three seconds longer than the notice, as one sees it go while reaching for the pad
        if (found == undefined || getTimer() - found.at > 3000) { var late:Number = button("FOCUS") == "" ? 0 : SwlPadFound.fresh(); if (!late) return 0; SwlPadFound.take(late); SwlPadBar.say("notice: opens 20, late"); return 20; } var s:Number = found.screen; if (s == POST) { var f:Object = found; found = undefined; SwlPadPost.read(f.id, f.c); return s; } if (s == 20) SwlPadFound.take(found.id); else if (s == 22) host.screens[22].turnTo(found.id); found = undefined; SwlPadBar.say("notice: opens " + s); return s;
    }
    function take(m:Number):Number { // the DLL has opened this screen: the one that is to be shown, or -1 if it is done already. The quest list may be what a notice is about; and while a hint for new players names a window, the button of the main menu opens that one, once
        if (m == 5) { m = host.screens[21].summon(); if (m == 5) { var v:Number = open(); if (v) m = v < 0 ? 0 : v; } return m; } if (m != 3 || host.shown != 0 || !on_() || tip() == undefined) return m;
        SwlPadGuide.words(tip().m_TextClip.m_Text.text); var n:String = SwlPadGuide.one; if (n == "") return m; for (var p:Number = 0; p < SwlPadHub.ITEMS.length; p++) for (var i:Number = 0; i < SwlPadHub.ITEMS[p].length; i++) { var e:Array = SwlPadHub.ITEMS[p][i]; if (e[0] != n) continue; SwlPadBar.say("hint: opens " + n); if (n == "Emotes") host.screens[22].wanted = SwlPadGuide.who; host.showScreen(3); host.screens[3].start(e); dismiss(); return -1; } return m;
    }
    function rest():Array {
        var o:Array = []; var a:Object = _root["abilitybar"];
        if (a != undefined && a._visible && a._width > 0 && SwlPadCfg.num("HUD.AbilityBar") != 0) { // 0: we hide it
            for (var i:Number = 0; i < BAR.length; i++) { var l:Object = a[BAR[i][0]]; if (l.m_HotkeyText != undefined) add(o, l.m_HotkeyText, BAR[i][1], true, l.m_Background); else if (BAR[i][1].substr(0, 5) == "MOUSE") add(o, l, BAR[i][1], true); }
            add(o, a.m_Ultimate.m_Hotkey.m_Text, "Z", true, a.m_Ultimate.m_Hotkey.m_Background); for (var q:Number = 0; q < 3; q++) { var t:Object = a.m_ItemSlots[q].GetSlotMC()["m_ItemHotkeyLabel"]; add(o, t.m_HotkeyText, "SHIFT+" + (q + 1), true, t.m_Background); }
        }
        var t2:Object = tip(); if (t2 != undefined) { // a hint for new players
            var w:String = SwlPadGuide.words(t2.m_TextClip.m_Text.text); if (w != "") o.push({f:t2.m_TextClip.m_Text, b:"", words:w, left:true, inside:true}); else once("a hint kept as it is: " + String(t2.m_TextClip.m_Text.text).substr(0, 90)); // the game's own words, so that a missing one can be added
            var c:String = button("ESC"); if (c == "" && SwlPadCfg.num("Settings.TabTarget") != 0) c = button("TARGETBACK"); if (c != "") o.push({f:t2.m_DismissClip.m_DismissText, b:"", words:c + " close", inside:true});
        }
        view(o); sentence(o, part("MouseModeOverlay")["m_OverlayText"]["m_OverlayText"], "MouseModeOverlayContinue", button("ALT"), "ALT");
        var p:Object = host.screens[21]; if (p.now != undefined && p.now == p.loot) { var bags:Array = _root["lootcontroller"]["m_LootBags"]; for (var g:Number = 0; g < bags.length; g++) sentence(o, bags[g].m_LootBagMC.LootHelpText.LootText, "LootBagHelpText", "Triangle:"); } // our loot window takes all with that
        return o;
    }
    static function tip():Object { var c:Object = part("GetEffectsController")["m_TutorialClip"]; return c._parent != undefined && c._currentframe < 170 && c.m_TextClip.m_Text.text != undefined ? c : undefined; } // the text: see notice()
    function dismiss():Boolean { if (!on_() || tip() == undefined) return false; part("GetEffectsController")["EscapePressed"](); return true; } // Circle, where it is not the game's Escape
    function sentence(o:Array, f:Object, name:String, b:String, key:String):Void { // the game's own words around the key, in the player's language
        if (f == undefined || b == "") return; if (key != undefined && f.text != undefined && f.text.indexOf("<") < 0 && f.text.toUpperCase().indexOf(key) < 0 && !(direct() && SwlPadCfg.values["Keys.Toggle_Target_Mode"] != undefined)) { once("another key in " + name + ", left alone"); return; }
        var s:Object = _global.com.Utils.LDBFormat.LDBGetText("MiscGUI", name); var a:Array = s == undefined ? [] : bare(String(s)).split("%s"); if (a.length != 2) { once(name + " is not as expected, left alone"); return; } o.push({f:f, b:b, words:a[0] + " " + b + " " + a[1]});
    }
    static function bare(s:String):String { var o:String = ""; var i:Number = 0; while (i < s.length) { var c:String = s.charAt(i); var e:Number = c == "<" ? s.indexOf(">", i) : -1; if (e > i) { i = e + 1; continue; } o += c; i++; } return o; }

    // ---- drawing ----
    var had:Boolean; var ax:Number; var ay:Number; var ak:Number; var aa:Number; var av:Boolean; var aw:Number; // had: there was a thing to use in the last step; the others: where the game's ability bar was, its size, how strong, whether it is shown, and our window over it
    var box:Object; function frame():Void { // in every step, as the key of a thing just looked at must not be seen first; that is one look while there is none
        tick++; if (box == undefined || box._parent == undefined) box = part("CrosshairController"); var use:Boolean = box["m_UseBox"]["UseBoxHotKey"] != undefined; if (held.length == 0 && tick % 10 != 1 && !use) return; if (!on_()) { if (held.length > 0) drop(undefined, 0); had = false; return; }
        if (use || had) put(quick(), 1); had = use; if (tick % 10 == 1) { put(rest(), 2); return; } var a:Object = _root["abilitybar"]; var moved:Boolean = a != undefined && (a._x != ax || a._y != ay || a._xscale != ak || a._alpha != aa || a._visible != av || host.shown != aw); if (moved) { ax = a._x; ay = a._y; ak = a._xscale; aa = a._alpha; av = a._visible; aw = host.shown; } // the labels of the ability bar stay where they are on it, so they follow at once when it moves, and else are only looked at now and then
        for (var i:Number = 0; i < held.length; i++) if (held[i].set == 2) { var h:Object = held[i]; if (h.inside || h.hint == undefined || (h.calm ? moved || (tick + i) % 12 == 0 : (tick + i) % 3 == 0)) place(h); else { if (h.f._visible) h.f._visible = false; if (h.also._visible) h.also._visible = false; } } // the game's label must not be seen in any step; where it is, and how strong, may follow two later
    }
    function put(a:Array, set:Number):Void {
        for (var i:Number = 0; i < a.length; i++) { var h:Object = undefined; for (var k:Number = 0; k < held.length; k++) if (held[k].f == a[i].f) h = held[k];
            if (h == undefined) { if (a[i].f._visible == false) continue; h = {f:a[i].f, also:a[i].also, was:a[i].also._visible, set:set, said:""}; h.inside = a[i].inside == true; h.c = SwlPadArt.clip(h.inside ? h.f._parent : mc, "swlkey" + (ids++)); held.push(h); }
            var say:String = a[i].words == undefined ? a[i].b : a[i].words; h.at = tick; h.words = a[i].words != undefined; h.slim = a[i].slim; h.calm = a[i].calm == true; h.left = a[i].left == true; if (h.said != say) { h.said = say; h.hint.mc.removeMovieClip(); h.hint = undefined; } place(h); }
        drop(tick, set);
    }
    function drop(but:Number, set:Number):Void { // gives back what this pass did not find again
        for (var i:Number = held.length - 1; i >= 0 && held.length > 0; i--) { var h:Object = held[i]; if (set > 0 && (h.set != set || h.at == but)) continue; h.c.removeMovieClip(); h.f._visible = true; if (h.also != undefined) h.also._visible = h.was; held.splice(i, 1); }
    }
    function room(f:Object):Object { // in our coordinates
        if (f.text == undefined) return f.getBounds(host.root); var a:Object = {x:f._x, y:f._y}; var b:Object = {x:f._x + f._width, y:f._y + f._height}; f._parent.localToGlobal(a); f._parent.localToGlobal(b); host.root.globalToLocal(a); host.root.globalToLocal(b); return {xMin:a.x, yMin:a.y, xMax:b.x, yMax:b.y};
    }
    function place(h:Object):Void {
        var f:Object = h.f; if (f._visible) f._visible = false; if (h.also != undefined && h.also._visible) h.also._visible = false;
        if (h.inside) { if (h.hint == undefined) make(h, f); h.c._x = f._x + f._width / 2; h.c._y = h.left ? f._y + (f._height - h.hint.high) / 2 : f._y; h.c._visible = true; return; } // the game's window lies above everything of ours, so ours goes into it
        var a:Number = f._alpha / 100; var p:Object = f._parent; while (p != undefined && p != _root) { a *= p._visible ? p._alpha / 100 : 0; p = p._parent; }
        var r:Object = room(f); var x:Number = (r.xMin + r.xMax) / 2; var y:Number = (r.yMin + r.yMax) / 2; if (!(a > .02) || !(r.xMax - r.xMin > 0) || covered(x, y)) { h.c._visible = false; return; }
        var tall:Number = r.yMax - r.yMin; if (h.hint == undefined) make(h, f);
        var k:Number = h.words ? (r.xMax - r.xMin) / f._width : (h.slim ? Math.max(15, Math.min(24, tall * .85)) : Math.max(20, Math.min(30, tall * 1.2))) / (S * 1.44); h.c._xscale = h.c._yscale = k * 100; h.c._x = x; h.c._y = h.left ? y - h.hint.high * k / 2 : h.words ? r.yMin : y - (S * .62 + 2) * k; h.c._alpha = a * 100; h.c._visible = true;
    }
    function make(h:Object, f:Object):Void {
        var wide:Number = h.words ? f._width : 240; var size:Number = h.words ? Math.max(13, Number(f.getTextFormat().size)) : S; if (!(size > 0)) size = 16; h.hint = new SwlPadHint(h.c, "h" + tick, -wide / 2, 0, wide, size, h.left ? "left" : "center", false, h.words && f.textColor > 0 ? f.textColor : SwlPadArt.TEXT); h.hint.edge = true; h.hint.room = 72; h.hint.text = h.said; while (h.left && h.hint.high > 72 && size > 9) { h.hint.mc.removeMovieClip(); size--; h.hint = new SwlPadHint(h.c, "h" + tick + "_" + size, -wide / 2, 0, wide, size, "left", false, SwlPadArt.TEXT); h.hint.edge = true; h.hint.room = 72; h.hint.text = h.said; }
    }
    function covered(x:Number, y:Number):Boolean { var m:MovieClip = host.shown > 0 ? host.screens[host.shown].mc : undefined; if (m == undefined) return false; var g:Object = {x:x, y:y}; host.root.localToGlobal(g); return m.hitTest(g.x, g.y, true); } // a window of ours lies over it
}
