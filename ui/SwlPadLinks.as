// Links in our chat window (docs/chat-links.md): the line the cursor is on, the link in it, what a link shows and does, and the way of an item from the bags into the typing bar.
// The DLL has read the links strictly (src/links.h) and hands on numbers only. What others have written is never given to a text field as HTML, and nothing is sent from here.
class SwlPadLinks {
    static var TONES:Array = [0xFFFFFF, 0xFFFFFF, 0x00FF16, 0x00FF16, 0x02B6FF, 0x02B6FF, 0xD565F8, 0xD565F8, 0xF29F05, 0xF29F05, 0xE62738, 0xEE6A76]; // the game's colours of quality and what we write them in: the red is too dark for our ground
    static var BUILD:Number = 0x8FE3DA; static var PLAIN:Number = 0xFFFFFF; static var WHO:Number = 99; static var REST:Number = 9; static var MOST:Number = 3; static var LONGEST:Number = 1000; // at: on the name; frames until the tooltip; items in a line we send, and its length then: src/direct.h takes 1200
    static var real_:Object; static var known:Number = 0; static var shared:Array = []; static var last:String; // the quality the game itself told of an item, by its numbers; what was put into the typing bar: {name, code}
    var log:SwlPadLog; var line:Object; var at:Number; var places:Array; var seen:Array; var target:Object; var still:Number; var tip:Object; var beside:Boolean; var flat:TextField; var dot:Number; // dot: the width of a point, which is set behind what is measured; line, at: the cursor, -1 on the line itself; places: of links in sight; target: {l, k} whose tooltip is wanted; beside: with what you wear
    function SwlPadLinks(l:SwlPadLog) { log = l; at = -1; places = []; seen = []; still = 0; beside = false; }

    // ---- reading ----
    static function digits(s:String):Boolean { if (!(s.length > 0 && s.length < 11)) return false; for (var i:Number = 0; i < s.length; i++) if (s.charCodeAt(i) < 48 || s.charCodeAt(i) > 57) return false; return true; }
    static function read(k:String, text:String):Array { // "i,<letters from its beginning to the end of the line>,<its letters>,<colour>,<18 numbers>|b,...,<name>/<code>"
        var o:Array = []; if (k == undefined || k == "") return o; var a:Array = k.split("|"); for (var i:Number = 0; i < a.length && i < 6; i++) {
            var p:Array = a[i].split(","); if ((p[0] != "i" && p[0] != "b") || !digits(p[1]) || !digits(p[2]) || !digits(p[3])) continue; var back:Number = parseInt(p[1], 10); var n:Number = parseInt(p[2], 10); var from:Number = text.length - back; if (n < 3 || from < 0 || n > back || text.charAt(from) != "[" || text.charAt(from + n - 1) != "]") continue;
            var l:Object = {kind:p[0], back:back, n:n, name:text.substr(from + 1, n - 2)}; if (p[0] == "i") { var v:Array = p.slice(4); var fine:Boolean = v.length == 18; for (var j:Number = 0; j < v.length; j++) if (!digits(v[j])) fine = false; if (!fine) continue; l.id = v.join(","); l.col = quality(parseInt(p[3], 10)); if (l.col == undefined) l.col = PLAIN; } else { l.id = p.slice(4).join(","); l.col = BUILD; if (l.id.indexOf("/") < 1) continue; } o.push(l);
        }
        return o;
    }
    static function quality(c:Number):Number { for (var i:Number = 0; i < TONES.length; i += 2) if (TONES[i] == c) return TONES[i + 1]; return undefined; } // the colour in a link is what the sender's client says, so it must be one of the game's
    static function tone(k:Object):Number { var c:Number = real_["n" + k.id]; return c == undefined ? k.col : c; }
    static function learn(k:Object, c:Number):Boolean { // true: the link has said something else
        c = quality(c); if (c == undefined || k.kind != "i") return false; if (real_ == undefined || known > 200) { real_ = {}; known = 0; } var was:Number = tone(k); if (real_["n" + k.id] == undefined) { known++; real_["n" + k.id] = c; } return was != c;
    }
    static function thing(k:Object):Object { // the item as the game's chat makes one of a link
        var C = _global.com.GameInterface.ACGItem; var o:Object = C == undefined ? {} : new C(); var v:Array = k.id.split(","); for (var i:Number = 0; i < 18; i++) v[i] = parseInt(v[i], 10);
        o.m_TemplateID0 = v[0]; o.m_TemplateID1 = v[1]; o.m_TemplateID2 = v[2]; o.m_Level = v[3]; o.m_PrefixLevel = v[4]; o.m_SuffixLevel = v[5]; o.m_DecryptionKey0 = v.slice(6, 10); o.m_DecryptionKey1 = v.slice(10, 14); o.m_DecryptionKey2 = v.slice(14, 18); return o;
    }

    // ---- where they stand ----
    function width(l:Object, a:Number, b:Number):Number { log.dress(flat, l, a, b, "."); return flat.textWidth - dot; }
    function high(l:Object, a:Number, b:Number):Number { log.dress(log.probe, l, a, b, ""); return log.probe.textHeight; }
    function lay(l:Object):Void { // once for each line that has any. A link can go on in the next row, so it is a few boxes: found by how high the text is up to each of its words (half: the sign of the channel is smaller, and no row of its own)
        if (flat._parent == undefined) { flat = SwlPadArt.text(log.view, "flat", 0, 0, 2000, log.size, "left", false, PLAIN); flat._visible = false; flat.text = "."; dot = flat.textWidth; } var half:Number = log.size * .6; var ends:Array = []; for (var i:Number = 1; i <= l.s.length; i++) if (i == l.s.length || (l.s.charAt(i) == " " && l.s.charAt(i - 1) != " ")) ends.push(i);
        var tall:Array = []; var ends_:Number = ends.length; // tall: how high the text is up to the end of a word, looked at once
        for (var n:Number = 0; n < l.links.length; n++) {
            var k:Object = l.links[n]; k.p = []; var from:Number = l.s.length - k.back; var to:Number = from + k.n; var last:Number = -1; var o:Object = undefined; var row:Number; var till:Number;
            for (var e:Number = 0; e < ends_; e++) {
                if (ends[e] <= from) continue; var a:Number = Math.max(from, e ? ends[e - 1] + 1 : 0); if (a >= to) break; if (tall[e] == undefined) tall[e] = high(l, 0, ends[e]); var h:Number = tall[e];
                if (h > last + half) { if (o != undefined) o.w = width(l, row, till) - o.x; last = h; var lo:Number = 0; var up:Number = e; while (lo < up) { var m:Number = Math.floor((lo + up) / 2); if (tall[m] == undefined) tall[m] = high(l, 0, ends[m]); if (tall[m] > h - half) up = m; else lo = m + 1; } row = lo ? ends[lo - 1] + 1 : 0; var one:Number = high(l, a, Math.min(ends[e], to)); o = {x:width(l, row, a), y:h - one, h:one}; k.p.push(o); } till = Math.min(ends[e], to);
            }
            if (o != undefined) o.w = width(l, row, till) - o.x;
        }
    }
    function begin():Void { places = []; seen = []; }
    function drawn(l:Object, y:Number, page:MovieClip):Void { // a line in sight, before its words are drawn. Where its links stand is looked for only when the pointer or the cursor can get there, as that costs more than drawing the line: not in the middle of a fight
        seen.push(l); if (l == line) { var m:MovieClip = SwlPadArt.clip(page, "sel"); SwlPadArt.box(m, SwlPadLog.LEFT - 5, y, log.W - SwlPadLog.LEFT - 5, l.h - 1, 3, SwlPadArt.LINE, at == -1 ? 16 : 9); if (at == -1) SwlPadArt.ring(m, SwlPadLog.LEFT - 4.5, y + .5, log.W - SwlPadLog.LEFT - 6, l.h - 2, 3, 1, SwlPadArt.LINE, 70); page = SwlPadArt.clip(page, "mark"); if (at == WHO) mark(page, SwlPadLog.LEFT + l.nx, y, l.nw, log.size * 1.35); }
        if (log.open || log.near_) for (var i:Number = 0; i < l.links.length; i++) { var k:Object = l.links[i]; if (k.p == undefined) lay(l); for (var j:Number = 0; j < k.p.length; j++) { var p:Object = k.p[j]; places.push({x:SwlPadLog.LEFT + p.x, y:y + p.y, w:p.w, h:p.h, l:l, i:i}); if (l == line && at == i) mark(page, SwlPadLog.LEFT + p.x, y + p.y, p.w, p.h); } }
    }
    function mark(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Void { SwlPadArt.box(m, x - 3, y, w + 6, h + 1, 3, SwlPadArt.GROUND, 70); SwlPadArt.ring(m, x - 2.5, y + .5, w + 5, h, 3, 1.5, SwlPadArt.LINE, 100); }
    function end():Void { if (line == undefined || sees(line)) return; if (has(line)) { if (at != -1) { at = -1; want(undefined); log.keys(); } } else drop(); } // scrolled away: it keeps its place, but nothing of it is open any more
    function sees(l:Object):Boolean { for (var i:Number = 0; i < seen.length; i++) if (seen[i] == l) return true; return false; }
    function has(l:Object):Boolean { for (var i:Number = 0; i < log.held.length; i++) if (log.held[i] == l) return true; return false; }
    function find(x:Number, y:Number):Object { for (var i:Number = 0; i < places.length; i++) if (SwlPadLog.within(places[i], x, y)) return places[i]; return undefined; }
    function under(x:Number, y:Number):Object { // what the mouse is on, unless a window of ours lies over it
        var z:Object = find(x, y); if (z == undefined) return undefined; var M:SwlPadMouse = log.host.mouse; return M.under(M.live ? M.x : _root._xmouse, M.live ? M.y : _root._ymouse).kind == "chat" ? z : undefined;
    }

    // ---- the cursor ----
    function drop():Void { line = undefined; at = -1; want(undefined); log.keys(); }
    function step(d:Number):Void { // -1 up. From nothing to the newest line in sight; below the newest line of all it is left again
        var a:Array = log.held; var i:Number; var n:Number = a.length; if (!n) return; var under:Number = 0; var to:Number = -1; // under: how much of the page is below a line
        if (line != undefined && sees(line)) { for (i = 0; i < n; i++) if (a[i] == line) to = i + d; if (to < 0) to = 0; if (to >= n) { log.newest(); return; } }
        else if (line == undefined && d > 0 && log.off == 0) return; else if (d < 0) { for (i = n - 1; i >= 0; i--) { to = i; if (under >= log.off - 1) break; under += log.measure(a[i]); } } else for (i = n - 1; i >= 0; i--) { under += log.measure(a[i]); if (to >= 0 && under > log.off + log.high() + 1) break; to = i; }
        line = a[to]; at = -1; want(undefined); under = 0; for (i = to + 1; i < n; i++) under += log.measure(a[i]); if (log.off > under) log.off = under; else if (log.off < under + log.measure(line) - log.high()) log.off = under + log.measure(line) - log.high(); log.fresh = getTimer(); log.rows(); log.keys();
    }
    function side(d:Number):Void { // the name stands on the left of the line, its links on the right
        var n:Number = line.links.length; if (!sees(line)) { step(d); return; } if (at == -1) { if (d > 0 && n) at = 0; else if (d < 0 && line.say) at = WHO; else return; } else if (at == WHO) { if (d < 0) return; at = -1; } else if (at + d >= n) return; else at += d;
        want(at == -1 || at == WHO ? undefined : {l:line, i:at}); log.rows(); log.keys();
    }
    function back():Void { if (at != -1) { at = -1; want(undefined); log.rows(); log.keys(); } else { drop(); log.rows(); } }
    function help():Array { // what the buttons do now
        var k:Object = line.links[at]; if (at == WHO) return ["Cross: whisper to them, more"]; if (k != undefined) return [k.kind == "i" ? beside && tip != undefined ? "Cross: without yours" : "Cross: compare with yours" : "Cross: keep this build", line.links.length > 1 ? "Left / Right: other links" : "Left: the line"];
        var n:Number = line.links.length; return ["Cross: write", n ? "Right: " + (n > 1 ? "its links" : "its link") : "", line.say ? "Left: the name" : "", "Square: newest"];
    }

    // ---- what a link does ----
    function open(l:Object, i:Number, x:Number, y:Number, mouse:Boolean):Void { // as a click in the game's chat: an item opens its tooltip to stay, a build is offered to be kept
        var k:Object = l.links[i]; if (k == undefined) return; if (k.kind == "b") { log.ask([{label:"Keep the build " + short(k.name), build:k}, {label:"Cancel"}], x, y); return; }
        var U:Object = _global.com.GameInterface.Tooltip.TooltipUtils; if (mouse && SwlPadLog.pointer() && U.ShowFloatingTooltip != undefined) { hide(); U.ShowFloatingTooltip(thing(k)); still = REST + 1; return; } // its cross needs the pointer, so without one the same is shown for as long as you are on the link
        var b:Boolean = !(beside && tip != undefined); want({l:l, i:i}); beside = b; show(); log.keys();
    }
    function act():Void { // Cross on it. A small menu opens below it
        var o:Object; var a:Array = at == WHO ? log.names : places; for (var i:Number = 0; i < a.length; i++) if (o == undefined && a[i].l == line && (at == WHO || a[i].i == at)) o = a[i]; if (o == undefined) return;
        if (at == WHO) log.offer(line.who, o.x, o.y + 16); else open(line, at, o.x, o.y + 16, false); if (log.pop != undefined) log.light(0);
    }
    static function short(s:String):String { return s.length > 24 ? s.substr(0, 22) + "..." : s; }
    function press(x:Number, y:Number):Boolean { var z:Object = find(x, y); if (z == undefined) return false; open(z.l, z.i, x, y, true); return true; }
    static function keep(k:Object):Void { // the game would do this with a build of the same name too, and what becomes of yours then we do not know
        var G:Object = _global.com.GameInterface.GearManager; var name:String = k.id.substr(0, k.id.indexOf("/")); if (G.DecodeGearLink == undefined || SwlPadSets.state() == SwlPadSets.ASKING) { SwlPadChat.print("Asking the game for your builds, try again in a moment."); return; }
        var a:Array = G.GetBuildList(); for (var i:Number = 0; i < a.length; i++) if (a[i] == name) { SwlPadChat.print("You already have a build with this name. Rename yours first."); return; } SwlPadChat.print(G.DecodeGearLink("buildref://" + k.id) ? "The build is with yours now." : "The game does not take this build.");
    }

    // ---- tooltips ----
    function want(t:Object):Void { if (t.l == target.l && t.i == target.i) return; hide(); target = t; still = 0; beside = false; }
    function show():Void { // the game's own, asked for only now
        hide(); var k:Object = target.l.links[target.i]; var T:Object = _global.com.GameInterface.Tooltip; if (k.kind != "i" || T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; still = REST + 1; var it:Object = thing(k); var none; var d:Object = T.TooltipDataProvider.GetACGItemTooltip(it, none); if (d == undefined) return;
        var yours:Array = []; if (beside) { var worn:Array = d.m_CurrentlyEquippedItems; for (var i:Number = 0; i < worn.length; i++) { var w:Object = T.TooltipDataProvider.GetInventoryItemTooltipCompareACGItem(new com.Utils.ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0), worn[i], it); if (w != undefined) { w.m_IsEquipped = true; yours.push(w); } } }
        var M:Object = T.TooltipManager.GetInstance(); var side_:Number = T.TooltipInterface.e_OrientationHorizontal; tip = yours.length ? SwlPadLinks.stay(M.ShowTooltip(log.ground, side_, 0, SwlPadGuide.item(d), yours)) : SwlPadLinks.stay(M.ShowTooltip(log.ground, side_, 0, SwlPadGuide.item(d))); if (learn(k, Number(d.m_Color))) log.again();
    }
    static function stay(t:Object):Object { if (t["m_IsClosing"] === true) t["m_IsClosing"] = false; return t; } // while aiming the game marks every tooltip as closed at birth, before its window is loaded (ProjectTooltipInterface). Our windows are used while aiming goes on, so every tooltip of ours is opened through this
    function hide():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function hover(z:Object):Void { if (z != undefined) want({l:z.l, i:z.i}); else want(at == -1 || at == WHO ? undefined : {l:line, i:at}); } // the mouse first, then the cursor
    function always():Void { if (target != undefined && still <= REST && ++still > REST) show(); }

    // ---- from the bags into the typing bar ----
    static function num(v:Object):String { var n:Number = Number(v); if (isNaN(n)) n = 0; if (n < 0) n += 4294967296; return String(n); }
    static function hex(v:Object):String { var n:Number = Number(num(v)); var s:String = ""; do { var d:Number = n % 16; s = "0123456789abcdef".charAt(d) + s; n = (n - d) / 16; } while (n > 0); return s; }
    static function key(a:Array):String { return hex(a[0]) + ":" + hex(a[1]) + ":" + hex(a[2]) + ":" + hex(a[3]); }
    static function four(a:Array):Array { return [a[0], a[1], a[2], a[3]]; }
    static function clean(s:String):String { var o:String = ""; for (var i:Number = 0; i < s.length; i++) { var c:String = s.charAt(i); if (s.charCodeAt(i) >= 32 && "<>&\"".indexOf(c) < 0) o += c; } return o; }
    static function can(it:Object):Boolean { return it.m_ACGItem != undefined && Number(it.m_ACGItem.m_TemplateID0) > 0 && it.m_Name != undefined && clean(it.m_Name) != ""; }
    static function code(it:Object):String { // what the game's MakeItemLink writes. That one writes into the line of its own chat window and gives it the keyboard, so src/share.h catches it, and we write ours ourselves
        var a:Object = it.m_ACGItem; var n:Function = SwlPadLinks.num; var C = _global.com.Utils.Colors.GetItemRarityColor(it.m_Rarity); return item([n(a.m_TemplateID0), n(a.m_TemplateID1), n(a.m_TemplateID2), n(a.m_Level), n(a.m_PrefixLevel), n(a.m_SuffixLevel)].concat(four(a.m_DecryptionKey0), four(a.m_DecryptionKey1), four(a.m_DecryptionKey2)), isNaN(C) ? 0xFFFFFF : C, clean(it.m_Name));
    }
    static function item(v:Array, col:Number, name:String):String { return anchor("itemref://" + v.slice(0, 6).concat([key(v.slice(6, 10)), key(v.slice(10, 14)), key(v.slice(14, 18))]).join("/"), hex(col), name); }
    static function anchor(href:String, col:String, name:String):String { return "<a style=\"text-decoration:none\" href=\"" + href + "\"><font color=#" + col + ">[" + name + "]</font></a>"; }
    static function given(what:String, name:String):Void { // from the DLL, with the text of the bar: a link the game itself has made, by Ctrl + right button in its bags or "share" at its sets. "<which one>;<as in a line of the chat>"
        if (what == undefined || what == last) return; last = what; var k:String = what.substr(what.indexOf(";") + 1); var l:Object = read(k, name)[0]; if (l == undefined || l.n != name.length || clean(l.name) != l.name) return;
        remember(name, l.kind == "i" ? item(l.id.split(","), Number(k.split(",")[3]), l.name) : anchor("buildref://" + l.id, "FF0000", l.name));
    }
    static function remember(s:String, c:String):Void { for (var i:Number = 0; i < shared.length; i++) if (shared[i].name == s) shared.splice(i--, 1); shared.push({name:s, code:c}); if (shared.length > 12) shared.shift(); }
    static function share(host:SwlPadBar, it:Object):String { // "" or why not. Only the name goes into the bar; the player writes the rest and sends it
        if (!can(it)) return "The game has no link for this."; var s:String = "[" + clean(it.m_Name) + "]"; var keys:Boolean = host.hand && host.log.ours; var W:SwlPadWrite = host.write; if (!keys && W.text.length + s.length + 2 > SwlPadWrite.MAX) return "There is no room for it in your line.";
        remember(s, code(it));
        if (keys) { SwlPadLog.line("insert", s); return ""; } W.type((W.text == "" || W.text.charAt(W.text.length - 1) == " " ? "" : " ") + s + " "); host.showScreen(14); return "";
    }
    static function expand(s:String):String { // a finished line: the names that came from the bags become links, all others stay what they are
        var o:String = ""; var n:Number = 0; for (var i:Number = 0; i < s.length; i++) {
            var hit:Object = undefined; if (s.charAt(i) == "[" && n < MOST) for (var k:Number = 0; k < shared.length; k++) if (s.substr(i, shared[k].name.length) == shared[k].name) hit = shared[k]; if (hit == undefined || o.length + hit.code.length + s.length - i > LONGEST) { o += s.charAt(i); continue; } o += hit.code; i += hit.name.length - 1; n++;
        }
        return o;
    }
}
