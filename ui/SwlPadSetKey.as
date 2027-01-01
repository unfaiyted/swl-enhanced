// A saved build in a slot of a hotbar, the controller's or that for mouse and keyboard: its picture and name, whether you wear it, putting it on with one press, and saving what you wear as a new one. Belongs to SwlPadAction.
// The slot keeps the build by its name. The DLL knows only numbers there (TAG and a number, as for mounts and pets), so it is a number made of the name, far above those of the game.
import com.GameInterface.Game.Character;
class SwlPadSetKey {
    static var SAVE:Number = 10000000; static var ROOM:Number = 89999990; static var REST:Number = 3; static var LONG:Number = 10; static var ANSWER:Number = 4000; static var FRESH:Number = 2000; static var APART:Number = 30; // SAVE: the number of "save as a new build", those of names lie above it. Seconds until one can be used again, and until one more can be saved. ms: how long the game may take, how long we believe what we have read, and how long after one build the next is read again: not all slots in one step
    var acts:SwlPadAction; var seen:Object; var now:Object; var nowAt:Number; var wait:Object; var on_:Boolean; var until:Number; var saveUntil:Number; var readAt:Number; var askedAt:Number; // when we read a build for a slot, and when we looked what became of a press
    function SwlPadSetKey(a:SwlPadAction) { acts = a; seen = {}; on_ = false; nowAt = -99999; until = saveUntil = 0; readAt = askedAt = -99999; }
    static function G():Object { return SwlPadSets.G(); }
    static function mine(id:Number):Boolean { return id >= SAVE && id < SAVE + ROOM + 2; }
    static function code(n:String):Number { var h:Number = 7; for (var i:Number = 0; i < n.length; i++) h = (h * 31 + n.charCodeAt(i)) % ROOM; return SAVE + 1 + h; }
    static function name(id:Number):String { var a:Array = SwlPadSets.names(); for (var i:Number = 0; i < a.length; i++) if (code(a[i]) == id) return a[i]; return undefined; } // undefined: deleted, or it has another name now
    static function list():Array { var o:Array = []; if (G().GetBuildList == undefined) return o; var a:Array = SwlPadSets.names(); for (var i:Number = 0; i < a.length; i++) o.push({act:"TAG" + code(a[i]), name:a[i], icon:SwlPadAction.path(picture(G().GetBuild(a[i])))}); o.push({act:"TAG" + SAVE, name:"Save as a new build"}); return o; }
    static function about(id:Number):String { return id == SAVE ? "Saves what you wear and use now as a new build, under a name that is free. No build is replaced." : name(id) == undefined ? "This build is gone: it was deleted, or it has another name now." : "Puts on this build: weapons, talismans, abilities, agents and anima. Not in a fight."; }
    static function message(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }

    // ---- what it looks like ----
    static function weapon(b:Object):Object { var a:Array = b.m_ItemArray; var o:Object; for (var i:Number = 0; i < a.length; i++) { if (a[i].m_InventoryItem.m_ItemType != _global.Enums.ItemType.e_ItemType_Weapon) continue; var p:Number = a[i].m_Position; if (o == undefined || first(p)) o = a[i].m_InventoryItem; } return o; }
    static function picture(b:Object) { return weapon(b).m_Icon; } // its first weapon tells it from the others
    static function first(p:Number):Boolean { return p == 600 || p == _global.Enums.ItemEquipLocation.e_Wear_First_WeaponSlot; } // as the game's own window tells the weapons apart
    static function parts(b:Object):Object { // all that is in it: a mark for each thing, and for an item two, one of which is enough. By its number or its name, as in SwlPadBuildFacts.like
        var o:Object = {}; var i:Number; var a:Array = b.m_ItemArray; for (i = 0; i < a.length; i++) { var it:Object = a[i].m_InventoryItem; if (it == undefined) continue; var w:String = it.m_ItemType != _global.Enums.ItemType.e_ItemType_Weapon ? "i" : first(a[i].m_Position) ? "first" : "second"; o[w + it.m_Name] = it.m_ACGItem.m_TemplateID0 > 0 ? w + "#" + it.m_ACGItem.m_TemplateID0 : true; }
        a = b.m_AbilityArray; for (i = 0; i < a.length; i++) if (a[i].m_SpellData.m_Id > 0) o["a" + a[i].m_Position + ":" + a[i].m_SpellData.m_Id] = true; a = b.m_SupportingAgents; for (i = 0; i < a.length; i++) if (a[i] > 0) o["g" + i + ":" + a[i]] = true; if (b.m_TriangleHealthRatio >= 0) o["t" + b.m_TriangleHealthRatio + "/" + b.m_TriangleHealingRatio] = true; return o;
    }
    function worn(b:Object):Boolean {
        var k:String; if (getTimer() - nowAt > FRESH) { nowAt = getTimer(); now = {}; var c:Object = parts(G().GetCurrentCharacterBuild()); for (k in c) { now[k] = true; if (c[k] !== true) now[c[k]] = true; } }
        var any:Boolean = false; var p:Object = parts(b); for (k in p) { if (!now[k] && !(p[k] !== true && now[p[k]])) return false; any = true; } return any;
    }
    function look(id:Number):Object { // {icon, name, caption, worn, off}
        if (id == SAVE) return {name:"Save as a new build", caption:"+ BUILD", off:false}; var e:Object = seen["s" + id]; if (e != undefined && (getTimer() - e.at < FRESH || getTimer() - readAt < APART)) return e; readAt = getTimer(); if (e.worn != undefined && SwlPadSets.fight()) { e.off = true; e.at = readAt; return e; } /* the game changes no build in a fight, so nothing is read there */ var n:String = SwlPadSets.state() == SwlPadSets.SURE ? name(id) : ""; if (n == "") e = {name:"One of your builds", caption:"BUILD", off:true}; /* the list is not there yet */ else if (n == undefined) e = {name:"A build that is gone", caption:"GONE", off:true}; else { var b:Object = G().GetBuild(n); e = {icon:picture(b), name:n, caption:n.substr(0, 10), worn:worn(b), off:SwlPadSets.fight()}; } e.at = getTimer(); seen["s" + id] = e; return e;
    }
    function fresh():Void { seen = {}; nowAt = -99999; }

    // ---- a press ----
    function use(id:Number):Boolean { // true: it was one of ours
        if (!mine(id)) return false; var t:Number = getTimer(); if (wait != undefined && t - wait.at > 2 * ANSWER) end(); /* nobody has looked: never blocked for good */ if (id == SAVE) { sure = undefined; if (t >= saveUntil) { if (wait != undefined) message("One moment, a build is being put on"); else save(); } return true; } if (t < until || wait != undefined) return true; var no:String = refusal(id); if (no != "") { sure = undefined; message(no); return true; }
        var n:String = name(id); if (sure != undefined && sure.id == id && t - sure.at < STANDS) { if (t - sure.at >= DOUBLE) go(id, n); return true; } sure = undefined; var a:Array = SwlPadSets.names(); var first:Array = []; var rest:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i] != n) { if (a[i] == kept || seen["s" + code(a[i])].worn == true) first.push(a[i]); else rest.push(a[i]); }
        wait = {name:n, at:t, id:id, left:first.concat(rest)}; if (first.length) look_(); if (wait.left != undefined) { clearInterval(looks); looks = setInterval(this, "look_", 30); } return true;
    }
    function go(id:Number, n:String):Void { done_(); sure = undefined; until = getTimer() + REST * 1000; acts.cool("set", REST); light(id); wait = {name:n, at:getTimer()}; kept = n; listen(true); G().UseBuild(n); }
    // What you have now would be lost if no build holds it: then the page Builds asks, and so does the slot, with a second press. One build is read in a step, the likely ones first, as each costs the client something: with the one you wear on a hotbar too, it is the first.
    var sure:Object; var kept:String; var looks:Number; static var STANDS:Number = 5000; static var DOUBLE:Number = 350; // sure: the slot that asked, and when; kept: the build that was worn when we looked last; how long the question stands, and what is no second press but a double one
    function look_():Void {
        if (wait.left == undefined) { done_(); return; } var id:Number = wait.id; var n:String = wait.name; if (SwlPadSets.fight()) { end(); message("You cannot change builds in a fight"); return; }
        var b = wait.left.shift(); if (b != undefined && worn(G().GetBuild(b))) { kept = b; go(id, n); return; } if (wait.left.length) return;
        end(); sure = {id:id, at:getTimer()}; message("What you have now is not saved as a build. Press again to put on " + n);
    }
    function done_():Void { clearInterval(looks); looks = undefined; if (wait.left != undefined) wait.left = undefined; }
    function refusal(id:Number):String { // why it is not even tried
        var s:Number = SwlPadSets.state(); if (s == SwlPadSets.NONE) return "The game does not show us its builds"; if (s == SwlPadSets.ASKING) return "Asking the game for your builds, try again in a moment"; if (s == SwlPadSets.SILENT) return "The game has not told us your builds yet"; var n:String = name(id); if (n == undefined) return "This build is gone: it was deleted, or it has another name now"; var me:Character = Character.GetClientCharacter();
        if (me.IsDead() == true) return "Not while you are dead"; if (SwlPadSets.closed()) return "The game does not allow builds yet"; if (SwlPadSets.fight()) return "You cannot change builds in a fight"; var b:Object = G().GetBuild(n); nowAt = -99999; if (worn(b)) return "You wear " + n + " already"; var gone:String = missing(b); return gone == "" ? "" : n + " was not put on: " + gone + " is not with you. The page Builds can equip the rest";
    }
    function missing(b:Object):String { // the first item that is neither worn nor in the bags
        var has:Object = {}; for (var v:Number = 0; v < 2; v++) { var from:Object = v ? acts.gadgets : acts.bag; var most:Number = from.GetMaxItems(); for (var i:Number = 0; i < most; i++) { var x:Object = from.GetItemAt(i); if (x == undefined) continue; has["n" + x.m_Name] = true; if (x.m_ACGItem.m_TemplateID0 > 0) has["t" + x.m_ACGItem.m_TemplateID0] = true; } }
        var a:Array = b.m_ItemArray; for (var j:Number = 0; j < a.length; j++) { var it:Object = a[j].m_InventoryItem; if (it != undefined && !has["n" + it.m_Name] && !has["t" + it.m_ACGItem.m_TemplateID0]) return it.m_Name; } return "";
    }
    function save():Void {
        if (SwlPadSets.state() != SwlPadSets.SURE) { message("The game has not told us your builds yet. The page Builds can save one"); return; } if (SwlPadSets.closed()) { message("The game does not allow builds yet"); return; } if (!SwlPadSets.room()) { message("All " + SwlPadSets.space() + " places for builds are used"); return; }
        saveUntil = getTimer() + LONG * 1000; acts.cool("save", LONG); light(SAVE); var n:String = SwlPadSets.free(); wait = {name:n, at:getTimer(), save:true}; listen(true); G().CreateBuild(n, undefined); fresh();
    }
    function light(id:Number):Void { for (var i:Number = 0; i < acts.slots.length; i++) if (acts.slots[i].kind == "set" && acts.slots[i].id == id) acts.flash(acts.slots[i]); }

    // ---- what became of it ----
    function listen(v:Boolean):Void { if (v == on_ || G().SignalGearManagerError == undefined) return; on_ = v; if (v) G().SignalGearManagerError.Connect(onError, this); else G().SignalGearManagerError.Disconnect(onError, this); }
    function onError(c:Number):Void { if (wait == undefined) return; var n:String = wait.name; end(); message(n + ": " + SwlPadSets.refusal(c)); }
    function end():Void { done_(); wait = undefined; listen(false); fresh(); }
    function frame():Void { // a few times a second
        if (sure != undefined && (acts.host.shown > 0 || acts.host.page.open || SwlPadSets.fight())) sure = undefined; // a window over it, or a fight: the line with the question is not what you look at any more
        if (wait == undefined || wait.left != undefined || getTimer() - askedAt < 200) return; askedAt = getTimer(); var n:String = wait.name; var late:Boolean = getTimer() - wait.at > ANSWER; if (wait.save) { if (SwlPadSets.has(n)) { end(); message("Saved as " + n); } else if (late) { end(); message("The game has not saved it"); } return; }
        nowAt = -99999; if (worn(G().GetBuild(n))) { end(); message("You wear " + n + " now"); } else if (late) { end(); message("Not all of " + n + " was put on. The game refuses while you cast and while an ability is on cooldown"); }
    }
    function stop():Void { done_(); wait = sure = kept = undefined; listen(false); fresh(); SwlPadSets.forget(); }
}
