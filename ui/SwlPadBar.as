// Controller UI for Secret World Legends: cross hotbar, plus the settings menu (SwlPadMenu).
// The DLL reports the held trigger, menu presses and item uses through state.xml, and all settings through bar.xml.
import com.GameInterface.Game.Shortcut;
import com.GameInterface.Game.ShortcutData;
import com.GameInterface.Game.Character;
import com.GameInterface.Inventory;
import com.GameInterface.InventoryItem;
import com.GameInterface.ProjectUtils;
import com.GameInterface.Resource;
import com.GameInterface.Utils;
import com.GameInterface.DistributedValue;
import com.Utils.ID32;

class SwlPadBar {
    static var SIZE:Number = 42; static var STEP:Number = 45; static var SPREAD:Number = 72; static var HALF:Number = 146; static var WIDE:Number = 568; static var TALL:Number = 88; /* the whole hotbar */ static var POTION:Number = 9269472;
    static var inst:SwlPadBar; static var RING:Array = [5, 76, 75, 15, 11]; static var TOUCH:Number = 11; // screens the touchpad goes through; its button number
    var root:MovieClip; var bar:MovieClip; var halves:Array; var slots:Array; var energy:Array; var side:Number; var tick:Number; var menu:SwlPadMenu; var screens:Array; var shown:Number; var next:Number; var asked:Number; var quests:SwlPadQuests; var idle:SwlPadIdle; var tracker:SwlPadTrack; var target:SwlPadTarget; var chat:SwlPadChat; var write:SwlPadWrite; var later:SwlPadLater; var log:SwlPadLog; var cast:SwlPadCast; var dodge:SwlPadDodge; var gains:SwlPadGains; var mouse:SwlPadMouse; var map:SwlPadMapWin; var sticks:String; var party:SwlPadParty; var frames:SwlPadFrames; var moved:SwlPadMoved; var hand:Boolean; var keys:SwlPadKeys; var tip:SwlPadTip; // hand: the keyboard or mouse was used last
    var placing:SwlPadPlace; var trail:SwlPadFollow; var live:Number; var from:Number; var pages:Object; // the DLL's page of the hotbar, while editing another one may be shown; the page the carried slot is from
    var editing:Boolean; var cursor:Number; var carried:Number;
    var spellBase:Number; var pocketBase:Number; var ultBase:Number; var loader:MovieClipLoader; var gadgets:Inventory; var bag:Inventory; var quest:Inventory; var character:Character; var me:ID32;
    var cds:Object; var items:Object; var potionIcon:ID32; var busy:Number; var cfgId:String; var presses:Number; var uses:Number; var linked:Boolean; var hits:Number; var opening:Number; var toldDeep:Number; var awake:Boolean; var restyle:Boolean; var hide:Array; var bagNews:Boolean; var signals:Array; // awake: something on the hotbar moves; restyle: a slot looks different; hide: names of the game's clips that are kept hidden

    static function main(mc:MovieClip):Void {
        if (mc == undefined) mc = _root; SwlPadMode.left = false;
        mc.onLoad = function() { SwlPadBar.boot(mc); };
        mc.onUnload = function() { SwlPadBar.inst.stop(); SwlPadBar.inst = undefined; };
        mc.onEnterFrame = function() { if (SwlPadBar.inst == undefined) SwlPadBar.boot(mc); else SwlPadBar.inst.frame(); };
    }
    static function boot(mc:MovieClip):Void { if (inst == undefined && !SwlPadMode.left) { inst = new SwlPadBar(mc); inst.start(); } }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", s); }

    function SwlPadBar(mc:MovieClip) { root = mc; halves = []; slots = []; energy = []; side = 0; tick = 0; cds = {}; items = {}; busy = 0; cfgId = ""; editing = false; cursor = 0; carried = -1; live = from = SwlPadCfg.page = 0; shown = 0; next = 0; asked = 0; opening = 0; linked = false; toldDeep = 0; told = claim = 0; cameAt = -99999; echoes = []; awake = restyle = bagNews = true; hide = []; signals = []; }
    var cameAt:Number; var told:Number; var claim:Number; var claimAt:Number; var echoes:Array; // the screen the DLL knows of, one the game asked for meanwhile, and what it has yet to confirm
    static function front(v:Number):Void { say("front " + getTimer() + " " + v); } // where the game is, see front.h and SwlPadLogin
    function start():Void { // when the game opens its windows, at each teleport too, all of this is in one frame. So the parts of the large windows come later, see SwlPadLater
        var began:Number = getTimer();
        front(0); spellBase = ProjectUtils.GetUint32TweakValue("PlayerStartSlotSpells"); pocketBase = ProjectUtils.GetUint32TweakValue("PlayerStartSlotPocket");
        ultBase = _global.Enums.UltimateAbilityShortcutSlots.e_UltimateShortcutBarFirstSlot;
        loader = new MovieClipLoader(); SwlPadArt.base = root; belongings(true);
        potionIcon = com.GameInterface.Spell.GetSpellData(POTION).m_Icon; if (potionIcon == undefined) potionIcon = com.GameInterface.Spell.GetBuffData(POTION).m_Icon;
        var fonts:String = SwlPadArt.chooseFonts(root); SwlPadIcon.probe = root;
        bar = root.createEmptyMovieClip("bar", 10); bar.steady = true; bar._visible = false; // shown once settings arrive
        for (var h:Number = 0; h < 2; h++) makeHalf(h); makePages();
        Shortcut.SignalCooldownTime.Connect(onCooldown, this); Shortcut.SignalShortcutEnabled.Connect(onEnabled, this);
        Shortcut.SignalShortcutRangeEnabled.Connect(onRange, this); Shortcut.SignalShortcutUsed.Connect(onUsed, this);
        SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Connect(alive, this);
        menu = new SwlPadMenu(root.createEmptyMovieClip("menu", 20), this, 1);
        screens = [undefined, menu, new SwlPadBag(root.createEmptyMovieClip("bags", 21), this), new SwlPadHub(root.createEmptyMovieClip("hub", 22), this)];
        quests = new SwlPadQuests(root.createEmptyMovieClip("quests", 23), this); tracker = new SwlPadTrack(root.createEmptyMovieClip("tracker", 9), this);
        screens.push(quests, tracker, new SwlPadTravel(root.createEmptyMovieClip("travel", 24), this)); // 4, 5, 6; the order is shared with settings.h
        screens.push(new SwlPadGear(root.createEmptyMovieClip("gear", 25), this), new SwlPadSkills(root.createEmptyMovieClip("skills", 26), this), new SwlPadShop(root.createEmptyMovieClip("shop", 27), this), new SwlPadTalk(root.createEmptyMovieClip("talk", 28), this)); // 7 to 10
        screens.push(new SwlPadMap(root.createEmptyMovieClip("map", 29), this), new SwlPadTargetMenu(root.createEmptyMovieClip("targetmenu", 30), this), new SwlPadLayout(root.createEmptyMovieClip("layout", 31), this));; write = new SwlPadWrite(root.createEmptyMovieClip("write", 32), this); screens.push(write); log = new SwlPadLog(root.createEmptyMovieClip("chatlog", 8), this); screens.push(log, new SwlPadBank(root.createEmptyMovieClip("bankwindow", 33), this), new SwlPadPerson(root.createEmptyMovieClip("person", 34), this)); // 11 to 17
        map = new SwlPadMapWin(root.createEmptyMovieClip("mapwindow", 13), this); screens[18] = map;
        screens[21] = new SwlPadPopup(root.createEmptyMovieClip("popups", 35), this);
        screens[22] = new SwlPadPets(root.createEmptyMovieClip("petwindow", 36), this);
        screens[25] = new SwlPadCabal(root.createEmptyMovieClip("cabal", 39), this);
        screens[20] = new SwlPadLore(root.createEmptyMovieClip("lore", 66), this);
        screens[29] = new SwlPadWardrobe(root.createEmptyMovieClip("wardrobe", 67), this);
        say("started, potion icon " + (potionIcon != undefined) + ", " + bag.GetMaxItems() + " bag slots, fonts: " + fonts + ", game icons " + (SwlPadIcon.ok("T10") && SwlPadIcon.ok("Icon_Mission_Action")));
        var to:Array = SwlPadTravel.places(); var names:Array = []; for (var i:Number = 0; i < to.length; i++) names.push(to[i].region + "/" + to[i].name); say("quests: " + SwlPadQuestData.list(false).length + " active, tracking " + SwlPadQuestData.tracked() + ", " + to.length + " teleports: " + names.join(", ").substr(0, 900));
        screens[19] = new SwlPadAgents(root.createEmptyMovieClip("agents", 65), this);
        screens[23] = new SwlPadDaily(root.createEmptyMovieClip("daily", 37), this);
        screens[27] = new SwlPadGroup(root.createEmptyMovieClip("group", 49), this);
        screens[28] = new SwlPadWorld(root.createEmptyMovieClip("world", 62), this);
        screens[26] = new SwlPadCraft(root.createEmptyMovieClip("craft", 40), this);
        screens[30] = new SwlPadInspect(root.createEmptyMovieClip("inspect", 68), this);
        screens[31] = new SwlPadClaim(root.createEmptyMovieClip("claims", 44), this);
        screens[32] = new SwlPadAddons(root.createEmptyMovieClip("addons", 71), this);
        screens[35] = new SwlPadMenu(root.createEmptyMovieClip("padmenu", 53), this, 35); screens[34] = new SwlPadHotbar(root.createEmptyMovieClip("hotbar", 51), this); screens[24] = new SwlPadTrade(root.createEmptyMovieClip("tradewindow", 38), this);
        target = new SwlPadTarget(this); var low:MovieClip = root.createEmptyMovieClip("cast", 11); frames = new SwlPadFrames(SwlPadArt.clip(low, "frames"), this); screens[SwlPadFrames.SCREEN] = frames; screens[SwlPadNotes.SCREEN] = new SwlPadNotes(root.createEmptyMovieClip("notes", 14), this); root.notes.steady = true; cast = new SwlPadCast(low, this); dodge = new SwlPadDodge(low, this); gains = new SwlPadGains(low, this); party = new SwlPadParty(root.createEmptyMovieClip("party", 12), this); keys = new SwlPadKeys(this); moved = new SwlPadMoved(this); chat = new SwlPadChat(this); mouse = new SwlPadMouse(this); tip = new SwlPadTip(root.createEmptyMovieClip("tip", 69), this); placing = new SwlPadPlace(root.createEmptyMovieClip("placing", 77), this); trail = new SwlPadFollow(root.createEmptyMovieClip("follow", 72), this); root.placing.steady = true; readConfig();
        idle = new SwlPadIdle(this); var fixed:Array = ["tracker", "chatlog", "cast", "party"]; for (var f:Number = 0; f < fixed.length; f++) root[fixed[f]].steady = true; // parts of the HUD, with sizes of their own
        later = new SwlPadLater(this, began);
    }
    function belongings(v:Boolean):Void { // the character's bags and slots, and what we want to hear of them
        var q:Number; if (!v) {
            gadgets.SignalItemCooldown.Disconnect(onGadgetCd, this); gadgets.SignalItemCooldownRemoved.Disconnect(onGadgetCdEnd, this); bag.SignalItemCooldown.Disconnect(onBagCd, this); quest.SignalItemCooldown.Disconnect(onQuestCd, this);
            for (q = 0; q < signals.length; q++) signals[q].Disconnect(onBag, this); signals = []; return;
        }
        character = Character.GetClientCharacter(); me = Character.GetClientCharID();
        gadgets = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, me.GetInstance()));
        bag = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_BackpackContainer, me.GetInstance())); quest = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_QuestContainer, me.GetInstance())); // mission items have a bag of their own
        gadgets.SignalItemCooldown.Connect(onGadgetCd, this); gadgets.SignalItemCooldownRemoved.Connect(onGadgetCdEnd, this); bag.SignalItemCooldown.Connect(onBagCd, this); quest.SignalItemCooldown.Connect(onQuestCd, this);
        potions(true); var news:Array = ["Added", "Removed", "Moved", "Changed", "Loaded", "StatChanged"]; for (q = 0; q < 2 * news.length; q++) { var sig:Object = (q < news.length ? bag : quest)["SignalItem" + news[q % news.length]]; if (sig != undefined) { signals.push(sig); sig.Connect(onBag, this); } }
    }
    function potions(v:Boolean):Void { if (v) { character.SignalPotionCooldown.Connect(onPotionCd, this); character.SignalEndPotionCooldown.Connect(onPotionCdEnd, this); } else { character.SignalPotionCooldown.Disconnect(onPotionCd, this); character.SignalEndPotionCooldown.Disconnect(onPotionCdEnd, this); } }
    function alive():Void { potions(false); character = Character.GetClientCharacter(); potions(true); } // the game may have made a new one
    function stop():Void {
        SwlPadStage.told(0); front(3); target.stop(); chat.stop(); cast.stop(); gains.stop(); party.stop(); keys.stop(); moved.stop(); reticle(true); hide = []; /* not shown again here: see SwlPadFrames.stop */ SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Disconnect(alive, this);
        SwlPadCfg.flush(); for (var i:Number = 1; i < screens.length; i++) if (screens[i].stop != undefined) screens[i].stop();
        Shortcut.SignalCooldownTime.Disconnect(onCooldown, this); Shortcut.SignalShortcutEnabled.Disconnect(onEnabled, this);
        Shortcut.SignalShortcutRangeEnabled.Disconnect(onRange, this); Shortcut.SignalShortcutUsed.Disconnect(onUsed, this);
        belongings(false);
        potions(false);
    }

    // ---- building ----
    function makeHalf(h:Number):Void {
        var m:MovieClip = SwlPadArt.clip(bar, "half" + h); m._x = h ? HALF : -HALF; halves.push(m); m.grow = m.fade = 100; m.light = 0; // as they are drawn now: hotbar() sets only what differs
        var glow:MovieClip = SwlPadArt.clip(m, "glow"); SwlPadArt.shadow(glow, 350, 165); glow._alpha = 0;
        for (var g:Number = 0; g < 2; g++) for (var i:Number = 0; i < 4; i++) // a cross as in FFXIV: up and down touch in the middle, left and right stand beside them at half height
            slots.push(makeSlot(m, h * 8 + g * 4 + i, (g ? SPREAD : -SPREAD) + (i == 1 ? STEP : i == 3 ? -STEP : 0), i == 0 ? -STEP / 2 : i == 2 ? STEP / 2 : 0, g == 1, i));
        var tag:MovieClip = SwlPadArt.clip(m, "tag"); SwlPadArt.box(tag, -17, -43, 34, 18, 6, 0x101318, 92); SwlPadArt.ring(tag, -17, -43, 34, 18, 6, 1, 0xFFFFFF, 35);
        SwlPadArt.text(tag, "t", -20, -43, 40, 12, "center", true, 0xFFFFFF).text = h ? "R2" : "L2";
        var e:MovieClip = SwlPadArt.clip(m, "energy"); e._y = 21; var pips:Array = [];
        for (var p:Number = 0; p < 15; p++) { var q:MovieClip = SwlPadArt.clip(e, "p" + p); q._x = -41 + p * 5.6; SwlPadArt.box(q, 0, 16, 4, 7, 1, h ? 0xFFB347 : 0x5CC8FF, 100); pips.push(q); }
        energy.push({mc:e, pips:pips, num:SwlPadFrames.twice(e, "n", -20, -3, 40, 13, "center", h ? 0xFFCB85 : 0xA5E1FF), was:-1});
    }
    // In the middle: the four shapes that go with R1, the one of this page lit.
    function makePages():Void {
        var m:MovieClip = SwlPadArt.clip(bar, "pages"); m._y = -50; pages = {mc:m, at:-1, marks:[]}; SwlPadArt.box(SwlPadArt.clip(m, "back"), -37, -9, 74, 18, 9, 0x101318, 92);
        for (var p:Number = 0; p < 4; p++) { var c:MovieClip = SwlPadArt.clip(m, "p" + p); c._x = -26 + p * 17.3; var hot:MovieClip = SwlPadArt.clip(c, "hot"); SwlPadArt.ring(hot, -8, -7.5, 16, 15, 5, 1.5, 0xFFFFFF, 100); SwlPadArt.glyph(SwlPadArt.clip(c, "g"), true, p, .95); pages.marks.push({mc:c, hot:hot}); }
    }
    function drawPages():Void { for (var p:Number = 0; p < 4; p++) { var o:Object = pages.marks[p]; o.hot._visible = p == SwlPadCfg.page; o.mc._alpha = p == SwlPadCfg.page ? 100 : 45; } pages.mc._visible = SwlPadCfg.page > 0 || editing || SwlPadCfg.num("Settings.BarPages") != 0; }
    function turn(p:Number):Void { // shows that page
        if (p == SwlPadCfg.page) return; SwlPadCfg.page = p; for (var i:Number = 0; i < 16; i++) assign(slots[i], SwlPadCfg.slot(i)); pages.mc._xscale = pages.mc._yscale = 125; refresh(); drawPages(); wake();
    }
    function makeSlot(p:MovieClip, n:Number, x:Number, y:Number, face:Boolean, i:Number):Object {
        var m:MovieClip = SwlPadArt.clip(p, "s" + n); m._x = x - SIZE / 2; m._y = y - SIZE / 2; var S:Number = SIZE;
        var back:MovieClip = m.createEmptyMovieClip("back", 1); SwlPadArt.box(back, 0, 0, S, S, 6, 0x0D1016, 82); SwlPadArt.ring(back, .5, .5, S - 1, S - 1, 6, 1, 0xFFFFFF, 22);
        var art:MovieClip = m.createEmptyMovieClip("art", 2); var icon:MovieClip = art.createEmptyMovieClip("icon", 1);
        var dim:MovieClip = art.createEmptyMovieClip("dim", 2); SwlPadArt.box(dim, 0, 0, S, S, 0, 0x05070A, 62); dim._visible = false;
        var cd:MovieClip = art.createEmptyMovieClip("cd", 3); SwlPadArt.box(cd, 0, 0, S, S, 0, 0x05070A, 68); cd._visible = false;
        var fl:MovieClip = art.createEmptyMovieClip("flash", 4); SwlPadArt.box(fl, 0, 0, S, S, 0, 0xFFFFFF, 100); fl._alpha = 0;
        var mask:MovieClip = m.createEmptyMovieClip("mask", 3); SwlPadArt.box(mask, 0, 0, S, S, 6, 0xFFFFFF, 100); art.setMask(mask);
        var edge:MovieClip = m.createEmptyMovieClip("edge", 4); SwlPadArt.ring(edge, 0, 0, S, S, 6, 2, 0xC9D3E0, 80);
        var pick:MovieClip = m.createEmptyMovieClip("pick", 5); SwlPadArt.ring(pick, -3, -3, S + 6, S + 6, 8, 3, 0xFFD24A, 100); pick._visible = false;
        var badge:MovieClip = m.createEmptyMovieClip("badge", 6); badge._x = S - 5; badge._y = S - 5; SwlPadArt.box(badge, -8, -8, 16, 16, 8, 0x0A0C10, 92); SwlPadArt.glyph(SwlPadArt.clip(badge, "g"), face, i, 1);
        var hit:MovieClip = m.createEmptyMovieClip("hit", 8); SwlPadArt.box(hit, 0, 0, S, S, 6, 0xBFE6FF, 35); SwlPadArt.ring(hit, -1, -1, S + 2, S + 2, 7, 3, 0xFFFFFF, 100); hit._visible = false; // the button was pressed, whatever the game makes of it
        var top:MovieClip = m.createEmptyMovieClip("top", 7);
        return {n:n, mc:m, x:x + (n < 8 ? -HALF : HALF), y:y, icon:icon, art:art, dim:dim, cd:cd, flash:fl, back:back, edge:edge, pick:pick, badge:badge, hit:hit, push:0, left:m._x, top:m._y,
            name:SwlPadArt.text(top, "name", -4, 12, S + 8, 11, "center", true, 0xF4F7FC), time:new SwlPadEdge(top, "time", -4, 9, S + 8, 16, "center", true, 0xFFFFFF), count:new SwlPadEdge(top, "count", 2, -2, 36, 13, "left", true, 0xFFFFFF),
            key:"", kind:"", pos:-1, id:0, path:"", t0:0, t1:0, ena:true, range:true};
    }

    // ---- settings and controller state from the DLL ----
    function readConfig():Void {
        var x:XML = new XML(); x.ignoreWhite = true; var self:SwlPadBar = this;
        x.onLoad = function(ok:Boolean) { if (ok && SwlPadCfg.load(x)) self.applyConfig(); else SwlPadBar.say("bar.xml not readable"); };
        x.load("SwlPad/bar.xml");
    }
    function applyConfig():Void {
        if (SwlPadMode.leaves(this)) return;
        var v:Object = Stage["visibleRect"];
        bar._x = v.x + v.width / 2 + SwlPadCfg.at("Bar.X"); bar._y = v.y + v.height + SwlPadCfg.at("Bar.Y"); bar._xscale = bar._yscale = SwlPadCfg.size("Bar");
        bar._visible = SwlPadCfg.num("Bar.Show") != 0 || editing;
        wake(); hide = []; for (var i:Number = 0; i < 16; i++) assign(slots[i], SwlPadCfg.slot(i)); drawPages();
        for (var h:Number = 0; h < SwlPadCfg.HUD.length; h++) { // only what swlpad.ini mentions; the rest stays as the game has it
            var row:Array = SwlPadCfg.HUD[h]; if (SwlPadCfg.values[row[1]] == undefined) continue;
            var show:Boolean = SwlPadCfg.num(row[1]) != 0; if (!show && row[5] != undefined) hide.push(row[5]);
            for (var d:Number = 0; d < row[4].length; d++) if (Boolean(DistributedValue.GetDValue(row[4][d])) != show) SwlPadKept.put(row[4][d], show);
        }
        reticle(SwlPadCfg.num("HUD.Reticle") != 0); follow(); refresh(); if (SwlPadArt.grow(root, SwlPadCfg.num("HUD.TextSize") / 100)) screens[6].written = undefined; /* it remembers what it has cut to fit */ menu.fit(); menu.redraw(); screens[35].fit(); screens[35].redraw(); screens[34].fit(); screens[34].redraw(); screens[SwlPadAddons.ME].config(); tracker.apply(); tracker.redraw(); log.apply(); cast.apply(); dodge.apply(); gains.apply(); map.apply(); party.apply(); frames.apply();
    }
    // The game's own camera: 0 it follows, 1 it also levels itself, 2 neither. The client obeys at once. Looked at again now and then, as the settings of the character come after us and may bring the old value.
    static function follow():Void { var on_:Boolean = SwlPadCfg.num("Settings.CameraFollow") != 0; var v:Object = DistributedValue.GetDValue("CameraFollow"); if (v == undefined) return; if (!on_ && Number(v) != 2) { SwlPadKept.put("CameraFollow", 2); say("camera: the game does not move it any more, it was " + v); } else if (on_ && Number(v) == 2) DistributedValue.SetDValue("CameraFollow", Number(SwlPadKept.own("CameraFollow", 0)) == 2 ? 0 : SwlPadKept.own("CameraFollow", 0)); }
    static function reticle(v:Boolean):Void { // the game has a kind of crosshair that draws nothing, though it does not offer it
        var now:Number = Number(DistributedValue.GetDValue("CrosshairType", 0)); var kept:Number = SwlPadCfg.num("HUD.ReticleKind");
        if (!v && now != 11) { if (now >= 0 && now != kept) SwlPadCfg.change("HUD.ReticleKind", String(now)); SwlPadKept.put("CrosshairType", 11); } else if (v && now == 11) DistributedValue.SetDValue("CrosshairType", kept);
    }
    // The client shows every clip again once it has loaded, whatever its saved setting says, so hidden ones are kept hidden here.
    function keepHidden():Void {
        for (var h:Number = 0; h < hide.length; h++) { var c:MovieClip = _root[hide[h]]; if (c._visible) c._visible = false; }
    }
    // A screen asks for the pad because the game opened something. The DLL answers by setting m, which shows it.
    function request(n:Number):Void { if (shown == 0 || opening == 0) SwlPadCfg.ask(n); else { claim = n; claimAt = getTimer(); showScreen(n); } } // opening 0: the pad is only half ours, which is not enough for this screen
    function showScreen(n:Number):Void { next = n; if (n != shown) mouse.spots.came = getTimer(); if (n == 0) SwlPadSound.closing(); if (shown > 0 && n > 0 && shown != n) cameAt = getTimer(); if (shown > 0 && shown != n) screens[shown].show(false); shown = n; if (n > 0) { SwlPadArt.work(true); screens[n].show(true); } tracker.redraw(); if (n == 0) told = 0; else if (opening > 0 && n != told) tell(n, false); }
    // The DLL has to know which screen has the pad: chat, map and screens beside the game are treated differently there. It answers by setting m, which then changes nothing.
    function tell(n:Number, light:Boolean):Void { told = n; echoes.push(n); SwlPadCfg.steps("now", opening, light ? n + 256 : n); }
    function showLight(n:Number):Void { var full:Boolean = opening > 0; told = n; showScreen(n); if (full) tell(n, true); } // back to a screen beside the game

    var line:XML;
    function poll():Void {
        if (busy > 0 && tick - busy < 60) return; if (line == undefined || busy > 0) { // one object for all questions: a new one each time is a ring (it holds its onLoad, which holds it) that only the engine's big clean-up can free, and that stops the game for 60 ms
            var x:XML = new XML(); var self:SwlPadBar = this; line = x; // the last one never answered: if it does so now it is out of date, and would repeat presses
            x.onLoad = function(ok:Boolean) { if (x != self.line) return; self.busy = 0; if (ok) self.onState(x.firstChild.attributes); };
        }
        busy = tick; line.load("SwlPad/state.xml");
    }
    function onState(a:Object):Void {
        if (a.k == undefined || a.k.length != 16) return;
        if (SwlPadState.same(this, a)) return;
        if (!linked) { linked = true; say("controller link is up"); }
        SwlPadStage.told(parseInt(a.e, 10)); sticks = a.z; hand = (parseInt(a.w, 10) & 4) == 4; var held:Number = side; var g:Number = parseInt(a.g, 10); if (g != opening) { opening = g; toldDeep = 0; echoes = []; } side = parseInt(a.t, 10); if (side != held) wake(); var j:Number = parseInt(a.j, 10); if (!(j >= 0 && j < 4)) j = 0; if (j != live) { live = j; if (!editing) turn(j); } // always say decimal: Flash takes a leading zero to mean octal
        if (a.c != cfgId && SwlPadCfg.age > 60) { cfgId = a.c; readConfig(); } // not while a change of ours is still on its way
        chat.news(parseInt(a.o, 10)); SwlPadState.hear(this, a); var n:Number = parseInt(a.n, 10); var u:Number = parseInt(a.u, 10);
        // the first sight of a counter (or one that went backwards after a DLL reload) only sets the baseline: old presses are never replayed
        if (uses != undefined && u > uses) useItem(parseInt(a.i, 10)); uses = u;
        var esc:Boolean = presses != undefined && n > presses && a.k.substr(14, 2) == "99"; var under:Number = esc && shown == 10 ? screens[10].from : 0; if (n < presses) besides = undefined; // a new core
        var m:Number = parseInt(a.m, 10); if (m != asked) { asked = m; var e:Number = 0; while (e < echoes.length && echoes[e] != m) e++;
            if (e < echoes.length) { echoes.splice(0, e + 1); if (claim == m) claim = 0; }
            else if (m == 0 && claim > 0 && claim == shown && getTimer() - claimAt < 600) { claim = asked = 0; echoes = []; SwlPadCfg.ask(shown); } // it closed the screen before, and had not heard of this one yet
            else { echoes = []; claim = 0; told = m; if (SwlPadStage.live) SwlPadStage.show(m); else { if (m == 5) { m = screens[21].summon(); if (m == 5) { var v:Number = keys.open(); if (v) m = v < 0 ? 0 : v; } } showScreen(m); } } } if (esc) escaped(under); // screens may also switch among themselves while the DLL keeps the menu open
        if (presses != undefined && n > presses && shown > 0) { var c:Number = n - presses; if (c > 8) c = 8; for (var i:Number = 8 - c; i < 8 && shown > 0; i++) { var k:Number = parseInt(a.k.substr(i * 2, 2), 10); if (k >= SwlPadStage.MARK && k != 99) SwlPadStage.press(k - SwlPadStage.MARK, n - 7 + i); else if (k == CIRCLE) goBack(n - 7 + i); else if (k != 99) press(k); } tellDeep(); }
        presses = n; var p:Number = parseInt(a.p, 10); if (hits != undefined && p > hits) { slots[p % 16].push = 1; awake = true; } if (!isNaN(p)) hits = p; mouse.told(a.f); placing.told(a.a == "1"); if (placing.up) placing.look(); SwlPadStage.frame();
    }

    var besides:Boolean;
    function press(b:Number):Void {
        presses_++; tip.gone(); if (b == SwlPadMenu.CROSS && getTimer() - cameAt < 350) return; // the second half of a double press must not choose something on the screen that the first one opened
        if (b != TOUCH) { SwlPadSound.before(); screens[shown].press(b); SwlPadSound.after(b); return; }
        for (var i:Number = 0; i < RING.length; i++) if (RING[i] == shown) { while (i + 1 < RING.length && RING[i + 1] > 70 && !screens[RING[i + 1]].has()) i++; /* effects and signs only while there are some */ if (i + 1 < RING.length) showScreen(RING[i + 1]); else { showScreen(0); SwlPadCfg.tap("NONE"); } return; }
    }

    // ---- Escape on the keyboard ----
    // The DLL has closed the screen that had the pad. What waited under a question of the game goes the same way, as with Circle on its first page, and so does the map beside the game.
    function escaped(under:Number):Void {
        if (shown != 0) return; for (var i:Number = 1; i < screens.length; i++) { var s:Object = screens[i]; if (s.parked == true || (i == under && (i == 23 || i == 28))) { s.parked = false; s.open = true; s.show(false); } } if (map.open) map.close();
    }
    function tellBeside():Void { var v:Boolean = map.open == true; if (v === besides) return; besides = v; say("beside " + getTimer() + " " + (v ? 1 : 0)); } // so that the DLL knows whether Escape is ours

    // ---- Circle ----
    // A screen with an inner step (a question, a sub-page, a small menu) has deep(), true while there is one, and back(), which leaves one. The DLL then hands us Circle and wants an answer to each;
    // otherwise it closes the screen by itself. It also closes when Circle is held, when no answer comes, and always on Options. opening is its number for this opening, 0 when it keeps Circle for itself.
    static var CIRCLE:Number = 13; static var presses_:Number = 0; // presses_: counts them, see SwlPadList.roll
    function deep():Boolean { return shown > 0 && opening > 0 && screens[shown].deep() == true; }
    function tellDeep():Void { var d:Number = (deep() ? 1 : 0) + (shown > 0 && opening > 0 && screens[shown].analog() == true ? 2 : 0); if (d == toldDeep) return; toldDeep = d; if (opening > 0) SwlPadCfg.steps("deep", opening, d); } // analog(): the screen moves something with the left stick, see sticks
    function goBack(n:Number):Void { // n: the number of this press
        tip.gone(); if (deep()) { SwlPadSound.before(); screens[shown].back(); SwlPadSound.after(CIRCLE); SwlPadCfg.steps("back", opening, n); } else { showScreen(0); SwlPadCfg.tap("NONE"); } // the step was left by itself in the meantime
    }
    // The line of help of a screen, always in the same order and with the right word for Circle, unless a part brings its own ("Circle: cancel the trade"): host.help(["Cross: open", ready ? "Square: more" : "", "L1 / R1: page"]). "" is left out. Call it whenever the screen draws its texts.
    static var ORDER:Array = ["Cross", "Square", "Triangle", "L1", "R1", "L2", "R2", "L3", "R3", "Left", "Right", "Up", "Down", "D-pad", "Touchpad", "Options"];
    function help(parts:Array):String {
        var last:String = circle(); for (var c:Number = 0; c < parts.length; c++) if (parts[c].substr(0, 7) == "Circle:") { last = parts[c]; parts[c] = ""; } var out:Array = []; for (var r:Number = 0; r <= ORDER.length; r++) for (var i:Number = 0; i < parts.length; i++) if (parts[i] != undefined && parts[i] != "" && rank(parts[i]) == r) out.push(parts[i]); out.push(last); return out.join("     ");
    }
    function helpAsk(verb:String):String { return help(["Cross: " + verb, "Square: no"]); } // for every question: yes, no and back, always on the same buttons
    static function rank(s:String):Number { for (var r:Number = 0; r < ORDER.length; r++) if (s.substr(0, ORDER[r].length) == ORDER[r]) return r; return ORDER.length; }
    function circle():String { return deep() ? "Circle: back" : "Circle: close"; }

    // ---- slots ----
    // What a binding shows: {kind, pos, id}
    function describe(key:String):Object {
        var ab:Object = {Q:0, MOUSE1:1, MOUSE2:3, E:5}; ab["1"] = 2; ab["2"] = 4;
        if (ab[key] != undefined) return {kind:"spell", pos:spellBase + ab[key]};
        if (key == "Z") return {kind:"spell", pos:ultBase};
        if (key == "C") return {kind:"gadget"};
        if (key == "TAB") return {kind:"potion"};
        if (key.length == 7 && key.substr(0, 6) == "SHIFT+" && "123".indexOf(key.charAt(6)) > -1) return {kind:"pocket", pos:pocketBase + Number(key.charAt(6)) - 1};
        if (key.substr(0, 4) == "ITEM") return {kind:"item", id:Number(key.substr(4))};
        if (key.substr(0, 3) == "TAG" && Number(key.substr(3)) > 0) return {kind:"tag", id:Number(key.substr(3))}; // a mount, pet or emote
        if (key == "RECALL") return {kind:"key"}; return {kind:(key == "NONE" || key == "") ? "empty" : "key"};
    }
    // Live {icon, count, name} for a described binding
    function look(d:Object):Object {
        var r:Object = {}; var it:InventoryItem;
        if (d.kind == "spell" || d.kind == "pocket") {
            var s:ShortcutData = Shortcut.m_ShortcutList[d.pos]; if (s == undefined) return r;
            r.icon = s.m_Icon; r.name = s.m_Name;
            if (d.kind == "pocket") { var inv:Inventory = new Inventory(s.m_InventoryId); it = inv.GetItemAt(s.m_InventoryPos); if (it != undefined) { r.icon = it.m_Icon; r.name = it.m_Name; r.count = it.m_StackSize; } }
        } else if (d.kind == "gadget") { it = gadgets.GetItemAt(_global.Enums.ItemEquipLocation.e_Aegis_Talisman_1); if (it != undefined) { r.icon = it.m_Icon; r.name = it.m_Name; } }
        else if (d.kind == "potion") { r.icon = potionIcon; r.count = character.GetStat(_global.Enums.Stat.e_PotionCount); }
        else if (d.kind == "item") { var b:Object = items["i" + d.id]; if (b != undefined) { r.icon = b.item.m_Icon; r.name = b.item.m_Name; r.count = b.count; } else { r.name = "Item not in your bag"; r.count = 0; } }
        else if (d.kind == "tag") { r.icon = SwlPadPets.pictures(d.id); r.name = SwlPadPets.title(d.id); }
        return r;
    }
    function title(key:String):String {
        var a:Array = SwlPadCfg.action(key); var d:Object = describe(key); if (d.kind == "empty") return "Empty";
        var n:String = look(d).name; if (n == undefined || n == "") n = undefined;
        if (d.kind == "item") return n;
        if (d.kind == "tag") return n == undefined ? "Mount, pet or emote" : n;
        var base:String = a == undefined ? "Key " + key : a[1]; return n == undefined || a == undefined ? base : base + ": " + n;
    }
    static function path(id:ID32):String { return id == undefined ? "" : Utils.CreateResourceString(id); }
    function setIcon(s:Object, p:String):Void { // s needs icon, art, path
        if (p == s.path) return; s.path = p; s.icon.removeMovieClip(); s.icon = s.art.createEmptyMovieClip("icon", 1);
        if (p != "") { loader.loadClip(p, s.icon); s.icon._xscale = s.icon._yscale = SIZE; }
    }
    function assign(s:Object, key:String):Void {
        if (s.key == key) return;
        bind(s, key); s.t0 = s.t1 = 0; s.ena = s.range = true; s.dim._visible = false; s.cd._visible = false; set_(s, "time", ""); wake();
        if (s.kind == "spell" || s.kind == "pocket") Shortcut.RefreshShortcuts(s.pos, 1); // have the game announce cooldown and range again
    }
    function bind(s:Object, key:String):Void { var d:Object = describe(key); var a:Array = SwlPadCfg.action(key); s.key = key; s.kind = d.kind; s.pos = d.pos == undefined ? -1 : d.pos; s.id = d.id; s.caption = a == undefined ? (d.kind == "key" ? key : "") : a[2]; }
    function face(s:Object):Object { // picture, number and word of a slot, here and in the Hotbar window. true in its "news": it looks different now
        if (s.kind == "tag") s.caption = SwlPadPets.caption(s.id); var l:Object = look(s); setIcon(s, path(l.icon)); // the names may arrive after the bindings
        set_(s, "count", l.count == undefined || (l.count == 1 && s.kind != "potion") ? "" : String(l.count)); var cap:String = s.path == "" && s.caption != undefined ? s.caption : ""; if (s.isname !== cap) { set_(s, "name", cap); l.news = true; var nk:Number = Math.min(1, 35 / Math.max(1, s.name.textWidth)); s.name._xscale = 100 * nk; s.name._x = (SIZE - (SIZE + 8) * nk) / 2; }
        if (s.kind == "item" || s.kind == "potion") s.dim._visible = !(l.count > 0); var full:Boolean = s.path != "" || (cap != "" && s.kind != "pocket"); /* an empty quick item is an empty slot that says what it is */ if (full != s.filled) { s.filled = full; l.news = true; } return l;
    }
    function scanBag():Void { // stacks of the same item count together
        bagNews = false; items = {}; scan(bag); scan(quest);
    }
    function scan(v:Inventory):Void {
        var most:Number = v.GetMaxItems(); for (var i:Number = 0; i < most; i++) {
            var it:InventoryItem = v.GetItemAt(i); if (it == undefined || !v["CanAddItemToShortcuts"](i)) continue;
            var id:Number = it.m_ACGItem.m_TemplateID0; if (!(id > 0) || id >= 1073741824) continue;
            var e:Object = items["i" + id]; if (e == undefined) items["i" + id] = {id:id, item:it, inv:v, pos:i, count:it.m_StackSize > 0 ? it.m_StackSize : 1}; else e.count += it.m_StackSize > 0 ? it.m_StackSize : 1;
        }
    }
    function useItem(id:Number):Void {
        if (id >= SwlPadPets.TAGS) { screens[22].use(id - SwlPadPets.TAGS); for (var t:Number = 0; t < 16; t++) if (slots[t].kind == "tag" && slots[t].id == id - SwlPadPets.TAGS) flash(slots[t]); return; }
        if (id == 1) { if (SwlPadTravel.recall(this)) request(6); return; } if (id == 9) { trail.start(); return; } if (id <= 11) { target.use(id); return; }
        scanBag(); var e:Object = items["i" + id]; if (e == undefined) { say("item " + id + " is not in the bag"); return; }
        SwlPadOpened.begin(e.item, true); e.inv.UseItem(e.pos); for (var i:Number = 0; i < 16; i++) if (slots[i].id == id) flash(slots[i]);
    }
    function refresh():Void {
        var need:Boolean = false; for (var j:Number = 0; j < 16; j++) if (slots[j].kind == "item") need = true; if (need && (bagNews || tick % 240 == 0)) scanBag(); if (tick % 60 == 0) SwlPadQuick.watch(); // the slow look is for whatever the game does not announce
        for (var i:Number = 0; i < 16; i++) {
            var s:Object = slots[i]; if (face(s).news) wake();
            var c:Object = s.kind == "gadget" ? cds.gadget : s.kind == "potion" ? cds.potion : s.kind == "item" ? cds["i" + s.id] : undefined; if (c != undefined && s.t1 != c.b) { s.t0 = c.a; s.t1 = c.b; awake = true; }
        }
        for (var h:Number = 0; h < 2; h++) {
            var e:Object = energy[h]; var it:InventoryItem = gadgets.GetItemAt(h ? _global.Enums.ItemEquipLocation.e_Wear_Second_WeaponSlot : _global.Enums.ItemEquipLocation.e_Wear_First_WeaponSlot);
            var t:Number = it == undefined ? 0 : resourceOf(it.m_Type); e.mc._visible = t > 0 && SwlPadCfg.num("Bar.Energy") != 0; e.type = t;
        }
    }
    static function resourceOf(type:Number):Number {
        var f:Object = _global.Enums.WeaponTypeFlag; var r:Object = _global.Enums.ResourceType;
        var t:Array = [f.e_WeaponType_Death, r.e_BloodResourceType, f.e_WeaponType_Jinx, r.e_ChaosResourceType, f.e_WeaponType_Fire, r.e_ElementalResourceType, f.e_WeaponType_Sword, r.e_CutResourceType, f.e_WeaponType_Fist, r.e_StrikeResourceType,
            f.e_WeaponType_Club, r.e_SlamResourceType, f.e_WeaponType_AssaultRifle, r.e_ClipResourceType, f.e_WeaponType_Handgun, r.e_BulletResourceType, f.e_WeaponType_Shotgun, r.e_ShellResourceType];
        for (var i:Number = 0; i < t.length; i += 2) if ((type & t[i]) != 0) return t[i + 1]; return 0;
    }
    function find(pos:Number, f:Function):Void { for (var i:Number = 0; i < 16; i++) if (slots[i].pos == pos) f(slots[i]); } // the same ability may sit in two slots
    static function shade(s:Object):Void { s.dim._visible = !(s.ena && s.range); }
    function onBag():Void { bagNews = true; }
    function wake():Void { awake = restyle = true; }
    static function set_(s:Object, field:String, v:String):Void { if (s["is" + field] === v) return; s["is" + field] = v; s[field].text = v; } // setting a text costs, even the same one
    function flash(s:Object):Void { s.flash._alpha = 70; awake = true; }
    function onCooldown(pos:Number, a:Number, b:Number, flags:Number):Void { awake = true; find(pos, function(s:Object) { if (flags > 0 && b > a) { s.t0 = a; s.t1 = b; } else if (flags == 0 && b <= a) s.t0 = s.t1 = 0; }); }
    function onEnabled(pos:Number, v:Boolean):Void { find(pos, function(s:Object) { s.ena = v; SwlPadBar.shade(s); }); }
    function onRange(pos:Number, v:Boolean):Void { find(pos, function(s:Object) { s.range = v; SwlPadBar.shade(s); }); }
    function onUsed(pos:Number):Void { awake = true; find(pos, function(s:Object) { s.flash._alpha = 70; }); }
    function cool(k:String, sec:Number):Void { var n:Number = Utils.GetGameTime(); cds[k] = {a:n, b:n + sec}; awake = true; }
    function onGadgetCd(inv:ID32, pos:Number, sec:Number):Void { if (pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) cool("gadget", sec); }
    function onGadgetCdEnd(inv:ID32, pos:Number):Void { if (pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) cool("gadget", 0); }
    function onQuestCd(inv:ID32, pos:Number, sec:Number):Void { var id:Number = quest.GetItemAt(pos).m_ACGItem.m_TemplateID0; if (id > 0) cool("i" + id, sec); }
    function onBagCd(inv:ID32, pos:Number, sec:Number):Void { var id:Number = bag.GetItemAt(pos).m_ACGItem.m_TemplateID0; if (id > 0) cool("i" + id, sec); }
    function onPotionCd(sec:Number):Void { if (sec > 0) cool("potion", sec); }
    function onPotionCdEnd():Void { cool("potion", 0); }

    // ---- editing, driven by the menu ----
    function edit(v:Boolean):Void { editing = v; wake(); if (!v) { carried = -1; turn(live); } drawPages(); bar._visible = v || SwlPadCfg.num("Bar.Show") != 0; }
    function arrange(b:Number):Boolean { // the D-pad over the slots, L2 / R2 through the pages. false: another button, or down from the lowest slot
        if (b == SwlPadMenu.L2 || b == SwlPadMenu.R2) { turn((SwlPadCfg.page + (b == SwlPadMenu.L2 ? 3 : 1)) % 4); return true; } if (b > 3) return false;
        return moveCursor(b == SwlPadMenu.LEFT ? -1 : b == SwlPadMenu.RIGHT ? 1 : 0, b == SwlPadMenu.UP ? -1 : b == SwlPadMenu.DOWN ? 1 : 0) || b != SwlPadMenu.DOWN;
    }
    function moveCursor(dx:Number, dy:Number):Boolean { // nearest slot in that direction
        var c:Object = slots[cursor]; var best:Number = -1; var score:Number = 1e9;
        for (var i:Number = 0; i < 16; i++) { var s:Object = slots[i]; var a:Number = (s.x - c.x) * dx + (s.y - c.y) * dy; var o:Number = Math.abs((s.x - c.x) * dy) + Math.abs((s.y - c.y) * dx); if (a > 5 && a + o * 1.5 < score && o <= a * 2.1) { score = a + o * 1.5; best = i; } }
        if (best >= 0) cursor = best; return best >= 0;
    }
    function put(i:Number, key:String):Void { SwlPadCfg.change(SwlPadCfg.slotKey(i), key); assign(slots[i], key); refresh(); }
    function pickOrDrop():Void {
        if (carried < 0) { if (slots[cursor].kind != "empty") { carried = cursor; from = SwlPadCfg.page; } return; }
        if (carried != cursor || from != SwlPadCfg.page) { var a:String = SwlPadCfg.slot(carried, from); var b:String = SwlPadCfg.slot(cursor); put(cursor, a); if (from == SwlPadCfg.page) put(carried, b); else SwlPadCfg.change(SwlPadCfg.slotKey(carried, from), b); }
        carried = -1;
    }

    // Between two servers (after character creation, a scene, some teleports) the old character is taken away while we are here already, and asking for something in its bags ends the client (see gone.h). A character who is gone has no level.
    var away:Boolean;
    var goneAt:Number; var goneSaid:Boolean; // the answer for this step: the first clock that asks works it out for all. frame(), which runs after them, always asks for itself and clears it; nor is it ever used for more than 8 ms
    function gone():Boolean { var now:Number = getTimer(); if (goneAt != undefined && now - goneAt < 8 && now >= goneAt) return goneSaid; goneSaid = left(); goneAt = now; return goneSaid; }
    static function left():Boolean { var c:Object = Character.GetClientCharacter(); var id:Number = _global.Enums.Stat.e_Level; return c == undefined || (id != undefined && !(c.GetStat(id, 2) > 0)); }
    function frame():Void {
        goneAt = undefined; if (left()) { if (!away) { away = true; say("the character is gone, waiting for the next"); } return; } if (away) { away = false; potions(false); belongings(false); belongings(true); cds = {}; bagNews = awake = restyle = true; tracker.onQuests(); say("a character is here, with bags of its own"); }
        tick++; if (later.left.length > 0) later.frame(); SwlPadArt.work(); SwlPadCfg.age++; poll(); keepHidden();
        if (SwlPadCfg.age == 10) SwlPadCfg.flush();
        if (linked) { screens[22].always(); idle.frame(); }
        target.frame(); trail.frame(); log.always(); cast.frame(); dodge.frame(); map.always(); if (linked) { SwlPadFeel.frame(this); gains.frame(); party.frame(); frames.always(); party.veil(); } if (tick % 15 == 0) refresh(); if (tick % 8 == 2 && linked) SwlPadData.frame(this); if (tick % 20 == 7 && linked) { SwlPadTurnIn.tick(); tracker.look(); }
        for (var h:Number = 0; h < 2; h++) { var e:Object = energy[h]; if (!e.mc._visible) continue; var v:Number = Resource.GetResourceAmount(e.type, me); if (v == e.was) continue; e.was = v; SwlPadFrames.write(e.num, String(v)); for (var p:Number = 0; p < 15; p++) e.pips[p]._alpha = p < v ? 100 : 18; }
        if (awake || editing) hotbar(); SwlPadScroll.frame(this); if (shown > 0) screens[shown].frame(); tip.frame(); tellDeep(); tellBeside(); SwlPadStage.frame(); if (tick % 60 == 30) follow();
    }
    static function near(v:Number, to:Number):Number { var n:Number = v + (to - v) * .35; return Math.abs(to - n) < .2 ? to : n; }
    function hotbar():Void { // only while something moves, runs down or has changed
        var now:Number = Utils.GetGameTime(); var more:Boolean = false; var style:Boolean = restyle || editing; restyle = false; var i:Number; var s:Object;
        for (var h:Number = 0; h < 2; h++) {
            var m:MovieClip = halves[h]; var mine:Boolean = side == h + 1; var other:Boolean = side != 0 && !mine; if (editing) { mine = false; other = false; }
            var g:Number = SwlPadCfg.num("Bar.Grow"); var a:Number = mine ? 100 + g : other ? 100 - g / 3 : 100; var b:Number = mine || editing ? 100 : other ? SwlPadCfg.num("Bar.Fade") : SwlPadCfg.num("Bar.Idle"); var l:Number = mine ? SwlPadCfg.num("Bar.Glow") : 0; if (m.grow == a && m.fade == b && m.light == l) continue; more = true; m.grow = near(m.grow, a); m.fade = near(m.fade, b); m.light = near(m.light, l);
            m._xscale = m._yscale = m.grow; m._alpha = m.fade; m._y = -(m.grow - 100) * .5; m._x = (h ? 1 : -1) * (HALF + (m.grow - 100) * .9);
            m.glow._alpha = m.light;
        }
        if (pages.mc._xscale > 100) { more = true; pages.mc._xscale = pages.mc._yscale = near(pages.mc._xscale, 100); }
        if (side != 0 && halves[side - 1].getDepth() < halves[2 - side].getDepth()) halves[side - 1].swapDepths(halves[2 - side]); // the grown side sits on top
        if (style) { var empties:Number = SwlPadCfg.num("Bar.Empty"); for (i = 0; i < 16; i++) {
            s = slots[i]; var held:Boolean = side == (i < 8 ? 1 : 2);
            s.mc._visible = s.filled || editing || empties == 2 || (empties == 1 && held);
            s.edge._visible = s.filled; s.back._alpha = s.filled || s.isname != "" ? 100 : 60; /* a word needs a ground it can be read on */ s.badge._alpha = s.filled || held ? 100 : 45;
            s.pick._visible = editing && i == cursor; s.mc._alpha = editing && carried == i && from == SwlPadCfg.page ? 45 : 100;
        } }
        for (i = 0; i < 16; i++) {
            s = slots[i]; var left:Number = s.t1 - now;
            if (left > 0) {
                more = true; var f:Number = left / (s.t1 - s.t0); s.cd._visible = true; s.cd._yscale = 100 * (f > 1 ? 1 : f);
                set_(s, "time", (s.t1 - s.t0 < 1.6) ? "" : (left >= 60) ? Math.ceil(left / 60) + "m" : (left >= 10) ? String(Math.ceil(left)) : String(Math.ceil(left * 10) / 10));
            } else if (s.cd._visible) { s.cd._visible = false; set_(s, "time", ""); }
            if (s.push > 0 || s.hit._visible) { more = true; if (!(s.push > 0)) restyle = true; s.hit._visible = s.push > 0; s.hit._alpha = 100 * s.push; var k:Number = 1 - .2 * s.push; s.mc._xscale = s.mc._yscale = 100 * k; s.mc._x = s.left + SIZE * (1 - k) / 2; s.mc._y = s.top + SIZE * (1 - k) / 2; if (s.push > 0) { s.mc._visible = true; s.push = Math.max(0, s.push - .06); } }
            var w:Number = s.flash._alpha; if (w > 0) { more = true; s.flash._alpha = w < 8 ? 0 : w - 7; }
        }
        awake = more;
    }
}
