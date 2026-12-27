// Mounts, pets and emotes in one window: use, mark as favourite, put on the cross hotbar.
// Favourites, "show the ones I do not have" and what sprinting uses are kept where the game's own two windows keep them, so both show the same.
import com.GameInterface.LoreBase;
import com.GameInterface.SpellBase;
import com.GameInterface.DistributedValue;
import com.Utils.ID32;
class SwlPadPets {
    static var MOUNTS:Number = 0; static var PETS:Number = 1; static var EMOTES:Number = 2; static var L2:Number = 16; static var R2:Number = 17; static var TAGS:Number = 1073741824; // the DLL adds this to a tag's number, bag items are always below it
    static var COLS:Number = 10; static var ROWS:Number = 5; static var CELL:Number = 47; static var W:Number = 522; static var H:Number = 492; static var SPRINT:Number = 7913; // the plain sprint, which the game puts first
    static var RUNNING:Array = [7481588, 7758936, 7758937, 7758938, 9114480, 9115262]; // one buff for each sprint speed, the same for every mount
    static var STYLES:Array = ["the one you used last", "a random one", "one of your favourites"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var sels:Array; var top:Number; var group:Number; var groups:Array; var all:Array; var list:Array; var tabs:Array; var cells:Array; var rows:SwlPadList; var kinds:MovieClip; var kindName:TextField; var dice:MovieClip; var thumb:MovieClip; var big:Object;
    var name:TextField; var info:TextField; var text:TextField; var count:TextField; var help:SwlPadHint; var more:SwlPadHint; var placing:Boolean; var said:String; var stale:Boolean; var last:Number; var wait:Object;

    function SwlPadPets(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = 0; sels = [0, 0, 0]; top = group = 0; groups = []; all = []; list = []; cells = []; placing = false; said = ""; stale = true; mc._visible = false; var S:Number = SwlPadBar.SIZE; var i:Number;
        SwlPadArt.panel(mc, W, H, "Mounts, pets and emotes"); count = SwlPadArt.text(mc, "count", W - 222, 15, 200, 13, "right", false, 0x8FA3BD); tabs = SwlPadArt.strip(mc, "tab", 24, 44, W - 48, 5, ["Mounts", "Pets", "Emotes"]);
        for (var c:Number = 0; c < COLS * ROWS; c++) {
            var k:MovieClip = SwlPadArt.clip(mc, "c" + c); k._x = 27 + (c % COLS) * CELL; k._y = 82 + Math.floor(c / COLS) * CELL; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80);
            var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); var fav:MovieClip = SwlPadArt.clip(k, "fav"); star(fav, S - 9, 9, 7); var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100);
            cells.push({mc:k, art:art, edge:edge, fav:fav, pick:pick, icon:undefined, path:"", colour:-1});
        }
        dice = SwlPadArt.clip(mc, "dice"); die(dice, S / 2, 24); thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, W - 14, 0, 4, 100, 2, 0x9FC7FF, 60);
        kinds = SwlPadArt.clip(mc, "kinds"); kinds._y = 80; SwlPadArt.key(kinds, "k", 24, 0, "Left / Right"); kindName = SwlPadArt.text(kinds, "t", 54, 1, 400, 14, "left", true, 0x9FC7FF);
        rows = new SwlPadList(mc, "rows", host, 20, 108, W - 48, 8, 26, 150);
        var pic:MovieClip = SwlPadArt.clip(mc, "big"); pic._x = 27; pic._y = 330; pic._xscale = pic._yscale = 130; SwlPadArt.box(pic, 0, 0, S, S, 5, 0x1A212D, 80); big = {mc:pic, art:SwlPadArt.clip(pic, "art"), dice:SwlPadArt.clip(pic, "dice"), icon:undefined, path:""}; die(big.dice, S / 2, 24);
        name = SwlPadArt.text(mc, "name", 94, 324, 400, 17, "left", true, 0xFFFFFF); info = SwlPadArt.text(mc, "info", 94, 348, 400, 13, "left", false, 0x9FB2CC); text = SwlPadArt.text(mc, "text", 94, 367, 400, 14, "left", false, 0xC4D0E0); text.multiline = text.wordWrap = true; text._height = 60;
        help = new SwlPadHint(mc, "help", 14, H - 58, W - 28, 13, "center", false, 0x9FB2CC); more = new SwlPadHint(mc, "more", 14, H - 33, W - 28, 13, "center", false, 0x9FB2CC);
        LoreBase.SignalTagAdded.Connect(onTag, this);
    }
    function stop():Void { LoreBase.SignalTagAdded.Disconnect(onTag, this); }
    function onTag():Void { stale = true; }
    static function star(m:MovieClip, x:Number, y:Number, r:Number):Void { m.lineStyle(2, 0x0A0C10, 90); m.beginFill(0xFFD24A, 100); for (var i:Number = 0; i <= 10; i++) { var a:Number = i * Math.PI / 5 - Math.PI / 2; var d:Number = i % 2 ? r * .45 : r; if (i) m.lineTo(x + d * Math.cos(a), y + d * Math.sin(a)); else m.moveTo(x + d * Math.cos(a), y + d * Math.sin(a)); } m.endFill(); m.lineStyle(); }
    static function die(m:MovieClip, at:Number, s:Number):Void { SwlPadArt.box(m, at - s / 2, at - s / 2, s, s, 5, 0xE6EDF7, 100); for (var i:Number = 0; i < 5; i++) { var d:Number = i == 4 ? 0 : s * .27; SwlPadArt.box(m, at + (i % 2 ? d : -d) - 2.5, at + (i > 1 ? d : -d) - 2.5, 5, 5, 2.5, 0x1A212D, 100); } }

    // ---- what the game keeps for its own windows ----
    static function module(t:Number):Object { return _global.com.GameInterface.GUIModuleIF.FindModuleIF(t == EMOTES ? "Emotes" : "PetInventory"); }
    static function config(t:Number):Object { var a:Object = module(t).LoadConfig(); if (a != undefined) return a; var A:Function = _global.com.Utils.Archive; return A == undefined ? undefined : new A(); }
    static function read(t:Number, key:String, other:Object):Object { var a:Object = config(t); return a == undefined ? other : a.FindEntry(key, other); }
    static function write(t:Number, key:String, values:Array):Boolean { // everything else in it stays as it is
        var a:Object = config(t); var m:Object = module(t); if (a == undefined || m == undefined) { SwlPadBar.say("pets: the game offers no place to keep " + key); return false; }
        a.DeleteEntry(key); for (var i:Number = 0; i < values.length; i++) a.AddEntry(key, values[i]); m.StoreConfig(a);
        var b:Array = config(t).FindEntryArray(key); var n:Number = b == undefined ? 0 : b.length; if (n != values.length) SwlPadBar.say("pets: " + key + " was not kept, " + n + " of " + values.length); return n == values.length;
    }
    static function favourites(t:Number):Array { var a:Array = config(t).FindEntryArray("Favorites"); return a == undefined ? [] : a.slice(); }
    static function hidden(t:Number):Boolean { return read(t, t == EMOTES ? "Unowned" : "CheckUnowned", true) == false; }
    static function style():Number { var n:Number = Number(read(MOUNTS, "EquipStyle", 0)); return n >= 0 && n < 3 ? n : 0; }

    // ---- what there is ----
    static function children(id:Number):Array { var a:Array = LoreBase.GetTagChildrenIdArray(id, 0); return a == undefined ? [] : a; }
    static function header(t:Number):Number { var E:Object = _global.Enums.LoreNodeType; var L:Object = LoreBase; return L.GetHeaderNodeId(t == MOUNTS ? E.e_HeaderMounts : t == PETS ? E.e_HeaderPets : E.e_HeaderEmotes); }
    static function kindOf(id:Number):Number { if (id < 3) return id - 1; var E:Object = _global.Enums.LoreNodeType; var y:Number = LoreBase.GetTagType(id); return y == E.e_Mounts ? MOUNTS : y == E.e_Pets ? PETS : y == E.e_Emotes ? EMOTES : -1; }
    static function gather(t:Number):Array { // every entry the game would show in its window
        var out:Array = []; var a:Array = children(header(t)); var T:Object = com.GameInterface.Utils; var f:Object = {}; var F:Array = favourites(t); var i:Number; for (i = 0; i < F.length; i++) f["i" + F[i]] = true;
        for (i = 0; i < a.length; i++) {
            if (t != EMOTES) { if (!(T.GetGameTweak((t == PETS ? "HidePet_" : "HideMount_") + a[i]) > 0)) out.push(entry(a[i], f, a[i] == SPRINT ? 1 : 2, i)); continue; }
            var c:Array = children(a[i]); for (var j:Number = 0; j < c.length; j++) { var need:Number = LoreBase.GetTagMountType(c[j]); if (need > 0 && LoreBase.IsLocked(need)) continue; out.push(entry(c[j], f, 2, i)); } // for emotes that number is another tag which must be there first
        }
        out.sort(function(p:Object, q:Object):Number { return p.order != q.order ? p.order - q.order : p.name < q.name ? -1 : p.name > q.name ? 1 : p.id - q.id; }); return out;
    }
    static function entry(id:Number, f:Object, order:Number, g:Number):Object { var no:Boolean = LoreBase.IsLocked(id); var fav:Boolean = f["i" + id] == true; return {id:id, name:LoreBase.GetTagName(id), locked:no, fav:fav, group:g, order:(no ? 10 : 0) + (fav ? 0 : order)}; }
    static function icon(id:Number):ID32 { var n:Number = LoreBase.GetIcon(id); if (!(n > 0)) n = LoreBase.GetIcon(LoreBase.GetTagParent(id)); return n > 0 ? new ID32(_global.Enums.RDBID.e_RDB_FlashFile, n) : undefined; }
    static function pictures(id:Number):ID32 { return id < 3 || kindOf(id) == EMOTES ? undefined : icon(id); } // the game shows none for emotes
    static function title(id:Number):String { return id == 1 ? "Random mount" : id == 2 ? "Random pet" : LoreBase.GetTagName(id); }
    static function caption(id:Number):String { return id == 1 ? "MOUNT ?" : id == 2 ? "PET ?" : title(id).split(" ")[0].toUpperCase().substr(0, 8); } // on a hotbar slot without a picture
    function load():Void {
        stale = false; all = gather(tab); groups = []; var i:Number; var had:Number = 0; for (i = 0; i < all.length; i++) if (!all[i].locked) had++; count.text = all.length ? had + " of " + all.length + " are yours" : "";
        if (tab == EMOTES) { var a:Array = children(header(EMOTES)); groups = [{name:"All"}, {name:"Favourites"}]; for (i = 0; i < a.length; i++) groups.push({name:LoreBase.GetTagName(a[i]), id:i}); if (group >= groups.length) group = 0; }
        filter();
    }
    function filter():Void {
        var keep:Object = current(); var hide:Boolean = hidden(tab); list = []; var mine:Number = 0; for (var i:Number = 0; i < all.length; i++) { var e:Object = all[i]; if (!e.locked) mine++; if ((hide && e.locked) || (tab == EMOTES && group > 0 && (group == 1 ? !e.fav : e.group != groups[group].id))) continue; list.push(e); }
        if (tab != EMOTES && mine > 1) list.unshift({id:tab + 1, name:title(tab + 1)});
        if (keep != undefined) for (var k:Number = 0; k < list.length; k++) if (list[k].id == keep.id) sels[tab] = k; if (sels[tab] >= list.length) sels[tab] = Math.max(0, list.length - 1);
    }
    function current():Object { return list[sels[tab]]; }

    // ---- using one ----
    static function refuse(s:String):Boolean { SwlPadTarget.message(s); return false; }
    function running():Boolean { var b:Object = host.character.m_InvisibleBuffList; for (var i:Number = 0; i < RUNNING.length; i++) if (b[RUNNING[i]] != undefined) return true; return false; }
    function any(t:Number):Number { // one that is yours, among the favourites if there are some, and not the same twice
        var a:Array = gather(t); var f:Array = []; var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (!a[i].locked) { o.push(a[i].id); if (a[i].fav) f.push(a[i].id); } if (f.length > 1) o = f;
        for (var k:Number = o.length - 1; k >= 0 && o.length > 1; k--) if (o[k] == last) o.splice(k, 1); return o[Math.floor(Math.random() * o.length)];
    }
    function use(id:Number):Boolean { // also from the hotbar
        var t:Number = kindOf(id); var chosen:Boolean = id > 2; if (host.character.IsDead() == true) return refuse("Not while you are dead"); if (t < 0) return refuse("The game does not know this one any more");
        if (DistributedValue.GetDValue(t == EMOTES ? "Emotes_Allowed" : "PetsSprints_Allowed", true) == false) return refuse(t == EMOTES ? "The game does not allow emotes now" : "The game does not allow mounts and pets now");
        if (!chosen) { id = any(t); if (id == undefined) return refuse(t == PETS ? "You have no pet yet" : "You have no mount yet"); } if (LoreBase.IsLocked(id)) return refuse(LoreBase.GetTagName(id) + " is not yours yet");
        if (t == EMOTES) { SpellBase.CastEmoteFromTag(id); return true; }
        if (t == PETS) { var r = SpellBase.SummonPetFromTag(id); if (r === false) return refuse(host.character.IsInCombat() ? "No pets in a fight" : "You cannot summon a pet here or now"); said = (last == id ? "Called or sent away: " : "Called: ") + LoreBase.GetTagName(id); last = id; return true; }
        var S:Object = SpellBase; var was:Boolean = running(); if (was && chosen && id == Number(read(MOUNTS, "SelectedMount", 0))) { S.SummonMountFromTag(); wait = {on_:false, at:getTimer()}; said = "You get off."; return true; } // without a number the game's sprint button is meant
        if (chosen) write(MOUNTS, "SelectedMount", [id]); last = id; S.SummonMountFromTag(id); wait = was ? undefined : {on_:true, at:getTimer()}; said = "Getting on: " + LoreBase.GetTagName(id); return true;
    }
    function always():Void { // the game does not say whether mounting worked, so look for the buff
        if (wait == undefined) return; if (running() == wait.on_) { wait = undefined; return; } if (getTimer() - wait.at < 3500) return; var up:Boolean = wait.on_; wait = undefined; if (!up) return;
        said = host.character.IsInCombat() ? "You cannot mount in a fight" : "You cannot mount here or now"; refuse(said); if (open) redraw();
    }

    // ---- the window ----
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; placing = false; said = ""; host.edit(false); if (!v) return;
        for (var t:Number = PETS; t <= EMOTES; t++) { var w:String = t == EMOTES ? "emotes_window" : "petInventory_window"; if (DistributedValue.GetDValue(w, false) == true) DistributedValue.SetDValue(w, false); } // it would write its own idea of the favourites over ours when it closes
        SwlPadArt.place(mc, W, H); turn(tab);
    }
    function turn(t:Number):Void { tab = t; list = []; top = 0; load(); redraw(); }
    function press(b:Number):Void {
        said = ""; var n:Number = list.length; var i:Number = sels[tab]; var e:Object = current(); if (placing) { place(b); redraw(); return; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn((tab + (b == SwlPadMenu.L1 ? 2 : 1)) % 3); return; }
        if (b == L2) { var h:Boolean = hidden(tab); if (!write(tab, tab == EMOTES ? "Unowned" : "CheckUnowned", [h])) refuse("The game does not keep this now"); filter(); }
        else if (b == R2 && tab == MOUNTS) { if (!write(MOUNTS, "EquipStyle", [(style() + 1) % 3])) refuse("The game does not keep this now"); }
        else if (tab == EMOTES && (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT)) { group = (group + groups.length + (b == SwlPadMenu.LEFT ? -1 : 1)) % groups.length; sels[EMOTES] = 0; list = []; filter(); }
        else if (tab == EMOTES && n && (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN)) sels[EMOTES] = (i + n + (b == SwlPadMenu.UP ? -1 : 1)) % n;
        else if (b == SwlPadMenu.LEFT) sels[tab] = Math.max(0, i - 1); else if (b == SwlPadMenu.RIGHT) sels[tab] = Math.min(Math.max(0, n - 1), i + 1);
        else if (b == SwlPadMenu.UP) { if (i >= COLS) sels[tab] = i - COLS; } else if (b == SwlPadMenu.DOWN) { if (i + COLS < n) sels[tab] = i + COLS; else if (Math.floor(i / COLS) < Math.floor((n - 1) / COLS)) sels[tab] = n - 1; }
        else if (e != undefined) act(b, e);
        redraw();
    }
    function act(b:Number, e:Object):Void {
        if (b == SwlPadMenu.CROSS) { if (use(e.id) && tab == EMOTES) { host.showScreen(0); SwlPadCfg.tap("NONE"); } } // out of the way, so that you see it
        else if (b == SwlPadMenu.TRIANGLE) {
            if (e.id < 3) { said = "This one stays first."; return; } var f:Array = favourites(tab); var was:Boolean = false; for (var i:Number = f.length - 1; i >= 0; i--) if (f[i] == e.id) { f.splice(i, 1); was = true; } if (!was) f.push(e.id);
            if (!write(tab, "Favorites", f)) { refuse("The game does not keep favourites now"); return; } said = was ? "No longer a favourite." : "Marked as a favourite."; load();
        }
        else if (b == SwlPadMenu.SQUARE) { if (e.locked) refuse(e.name + " is not yours yet"); else { placing = true; host.edit(true); } }
    }
    function place(b:Number):Void {
        if (b == SwlPadMenu.UP) host.moveCursor(0, -1); else if (b == SwlPadMenu.DOWN) host.moveCursor(0, 1); else if (b == SwlPadMenu.LEFT) host.moveCursor(-1, 0); else if (b == SwlPadMenu.RIGHT) host.moveCursor(1, 0);
        else if (b == SwlPadMenu.CROSS || b == SwlPadMenu.SQUARE) { placing = false; host.edit(false); if (b == SwlPadMenu.CROSS) { host.put(host.cursor, "TAG" + current().id); said = "Placed on the hotbar."; } }
    }
    static function lines(s:String):Array { var a:Array = SwlPadQuestData.plain(s).split("\r\n").join("\n").split("\r").join("\n").split("\n"); return a; }
    static function about(e:Object, t:Number):String { // for what you do not have the game's text ends with where it comes from
        var a:Array = lines(LoreBase.GetTagText(e.id)); if (e.locked) return t == EMOTES ? (a[1] == undefined ? "" : a[1]) : a[a.length - 1]; if (t == EMOTES) return a[0]; return a.join(" ");
    }
    static function rank(e:Object):Number { var c:Number = _global.com.Utils.Colors.GetItemRarityColor(LoreBase.GetRank(e.id)); return c == undefined ? 0xFFFFFF : c; }
    function facts(e:Object):String {
        if (e.id < 3) return "Picks one of yours, or of your favourites if you have two or more"; var s:Array = []; if (tab == EMOTES) s.push(LoreBase.GetTagName(LoreBase.GetTagParent(e.id))); else { var r:String = SwlPadGear.ldb("MiscGUI", "PowerLevel_" + LoreBase.GetRank(e.id), ""); if (r != "") s.push(r); }
        if (tab == MOUNTS) { var y:Number = LoreBase.GetTagMountType(e.id); if (y == 1 || y == 2) { var k:String = SwlPadGear.ldb("GenericGUI", y == 1 ? "MountTypeSprint" : "MountTypeClassic", ""); if (k != "") s.push(k); } }
        if (e.fav) s.push("favourite"); if (onBar(e.id)) s.push("on your hotbar"); if (e.locked) { var p:Object = _global.com.GameInterface.ShopInterface.GetTagPriceInfo(e.id); s.push(p[1] > 0 ? "not yours yet, sold in the game's own window" : "not yours yet"); } var o:String = s.join(", "); return o.charAt(0).toUpperCase() + o.substr(1);
    }
    static function onBar(id:Number):Boolean { for (var i:Number = 0; i < 16; i++) if (SwlPadCfg.slot(i) == "TAG" + id) return true; return false; }
    function redraw():Void {
        if (!open) return; if (stale) load(); var em:Boolean = tab == EMOTES; var i:Number = sels[tab]; var n:Number = list.length; var e:Object = current(); var c:Number;
        for (var t:Number = 0; t < 3; t++) SwlPadArt.lit(tabs[t], t == tab); kinds._visible = rows.mc._visible = em; dice._visible = false; thumb._visible = false;
        if (em) {
            for (c = 0; c < cells.length; c++) cells[c].mc._visible = false; kindName.text = groups.length ? groups[group].name + (group ? "" : " emotes") : ""; var o:Array = []; for (var k:Number = 0; k < n; k++) o.push({id:list[k].id, name:list[k].name, value:list[k].locked ? "not yours yet" : group ? "" : groups[list[k].group + 2].name, vcolour:0x8FA3BD, mark:list[k].fav, dim:list[k].locked}); rows.items = o; rows.sel = i; rows.draw();
        } else {
            var row:Number = Math.floor(i / COLS); if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1; var all_:Number = Math.ceil(n / COLS); if (top > Math.max(0, all_ - ROWS)) top = Math.max(0, all_ - ROWS);
            for (c = 0; c < cells.length; c++) {
                var s:Object = cells[c]; var x:Object = list[top * COLS + c]; s.mc._visible = x != undefined; if (x == undefined) continue; host.setIcon(s, x.id < 3 ? "" : SwlPadBar.path(icon(x.id))); s.art._alpha = x.locked ? 35 : 100; s.fav._visible = x.fav == true; s.pick._visible = top * COLS + c == i;
                var col:Number = x.id < 3 || x.locked ? -2 : rank(x); if (col != s.colour) { s.colour = col; s.edge.clear(); SwlPadArt.ring(s.edge, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, col < 0 ? 1 : 2, col < 0 ? 0xFFFFFF : col, col < 0 ? 14 : 90); } if (x.id < 3) { dice._visible = true; dice._x = s.mc._x; dice._y = s.mc._y; }
            }
            thumb._visible = all_ > ROWS; thumb._yscale = ROWS * CELL * ROWS / all_; thumb._y = 82 + ROWS * CELL * top / all_;
        }
        var pic:String = em || e == undefined || e.id < 3 ? "" : SwlPadBar.path(icon(e.id)); big.mc._visible = !em && e != undefined; host.setIcon(big, pic); big.art._alpha = e.locked ? 45 : 100; big.dice._visible = e.id < 3; name._x = info._x = text._x = em || e == undefined ? 24 : 94;
        name.text = e != undefined ? e.name : !all.length ? "The game lists none" : em && group == 1 ? "No favourites yet" : "None of these are yours yet"; name.textColor = e == undefined || e.locked ? 0x9FB2CC : em || e.id < 3 ? 0xFFFFFF : rank(e);
        info.text = e == undefined ? "" : facts(e); text.text = placing ? "Choose a hotbar slot below. Whatever is there is replaced." : said != "" ? said : e != undefined ? (e.id < 3 ? "" : about(e, tab)) : !all.length ? "It may still be loading. Try again in a moment." : em && group == 1 ? "Triangle on an emote puts it here." : hidden(tab) ? "The ones you do not have are hidden." : ""; text.textColor = said != "" || placing ? 0xFFD98A : 0xC4D0E0;
        if (placing) { help.text = "D-pad: pick a slot     Cross: place     Square: back"; more.text = ""; return; }
        help.text = e == undefined ? "" : (e.locked ? "" : em ? "Cross: play     " : tab == PETS ? "Cross: call or send away     " : "Cross: ride or get off     ") + (e.id < 3 ? "" : "Triangle: " + (e.fav ? "remove favourite     " : "favourite     ")) + (e.locked ? "" : "Square: to hotbar");
        more.text = (tab == MOUNTS ? "R2: sprint uses " + STYLES[style()] + "     " : "") + "L2: " + (hidden(tab) ? "show all" : "only yours") + "     Circle: close";
    }
    function frame():Void { if (host.tick % 30 == 0 && !placing) redraw(); }
}
