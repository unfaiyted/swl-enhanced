// Controller main menu. Our own screens open directly; the game's windows open through their hotkey, tapped once by the DLL.
// It always opens on the first tab with Bags chosen: the entries around it (left, right, up and down go round) are two presses away, the map and the last thing used are one.
import com.GameInterface.DistributedValue;
import com.GameInterface.FeatInterface;
class SwlPadHub {
    static var COLS:Number = 4; static var ROWS:Number = 3; static var W:Number = 640; static var H:Number = 404; static var TW:Number = 144; static var TH:Number = 76; static var GAP:Number = 8; static var TOP:Number = 82;
    static var PAGES:Array = ["Main", "Activities", "System", "The game's own"];
    // One row per entry: label, kind, value. Kinds: s = our screen, k = hotkey, v = window variable, q = page of the quest window, w = the map, e = page of the mounts window, r = back to Agartha, c = crafting.
    // A fourth column may set something on our screen before it opens: ["Friends", "s", 25, {start:1}]. Picture and sentence are in ABOUT, by label.
    // The auction house and the mail share a window: there it is the tab.
    static var ITEMS:Array = [
        [
            ["Bags", "s", 2],
            ["Character", "s", 7],
            ["Abilities", "s", 8],
            ["Quests", "s", 4],
            ["Teleport", "s", 6],
            ["Map", "w", 0],
            ["Hotbar", "s", 34],
            ["Daily rewards", "s", 23],
            ["Crafting", "c", 0],
            ["Mounts and pets", "e", 0],
            ["Chat", "s", 15],
            ["Return to Agartha", "r", 0]
        ], [
            ["Group finder", "s", 27],
            ["Group search", "k", "SHIFT+C"],
            ["Agents", "s", 19],
            ["Auction house", "k", "H", 0],
            ["Mail", "k", "H", 4],
            ["Mission reports", "q", "reports"],
            ["Achievements and lore", "s", 20],
            ["Friends", "k", "SHIFT+F"],
            ["Cabal", "s", 25],
            ["Emotes", "e", 2],
            ["Dressing room", "s", 29],
            ["Currencies", "s", 36]
        ], [
            ["Settings", "s", 1],
            ["Your buttons", "s", 37],
            ["Controller", "s", 35],
            ["Addons", "s", 32],
            ["Move the HUD", "s", 13],
            ["Game menu", "k", "ESC"],
            ["Character select", "x", 1],
            ["Exit game", "x", 3],
            ["Reload the UI", "k", "CTRL+SHIFT+F1"]
        ], [
            ["Bag window", "k", "I"],
            ["Character sheet", "v", "character_sheet"],
            ["Ability window", "k", "N"],
            ["Journal", "k", "J"],
            ["Teleport window", "k", "SHIFT+T"],
            ["Full map", "k", "M"],
            ["Mounts and pets window", "k", "SHIFT+P"],
            ["Emotes window", "k", "O"],
            ["Challenges", "k", "SHIFT+J"],
            ["Login rewards", "v", "dailyLogin_window"]
        ]];
    static var ABOUT:Array = [ // label, picture (see SwlPadSign), what it is, and the setting that decides between our window and the game's. An entry that is missing here gets a plain window as its picture
        ["Bags", "bags", "Use, equip and move what you carry, or put it on the hotbar."], ["Character", "character", "Your equipment, your stats and your saved builds (gear sets)."], ["Abilities", "abilities", "Learn abilities and passives and choose the ones you use."], ["Hotbar", "hotbar", "Choose what the buttons do while you hold {L2} or {R2}."], ["Quests", "quests", "What you are doing, what is paused and what you have finished."],
        ["Teleport", "teleport", "Travel to a place you have already found."], ["Map", "map", "The map of this area. You can walk on while it is open."], ["Return to Agartha", "home", "Teleports you to Agartha at once."], ["Daily rewards", "gift", "Challenges of the day and the reward for logging in."],
        ["Mission reports", "reports", "Send in reports of finished missions and choose your reward."], ["Mounts and pets", "paw", "Choose what you ride and who follows you."], ["Dressing room", "clothes", "Change how your clothes and weapons look.", "Settings.OurWardrobe"], ["Chat", "chat", "Read back in the chat and write to others."],
        ["Group finder", "group", "Find people for dungeons, raids and scenarios.", "Settings.OurGroups"], ["Group search", "flag", "Find a group of other players, or people for your own."], ["Currencies", "coins", "What you have of each currency and key, and how much you can keep."], ["Agents", "agent", "Send your agents on missions and collect what they bring.", "Settings.OurAgents"], ["Auction house", "scales", "Buy and sell with other players.", "Settings.OurTrade"], ["Mail", "mail", "Read your letters and take what is in them.", "Settings.OurTrade"], ["Crafting", "hammer", "Improve, combine and take apart equipment.", "Settings.OurCraft"],
        ["Achievements and lore", "book", "What you have achieved, and the lore you have found.", "Settings.OurLore"], ["Friends", "friends", "Who is online, and the people you ignore.", "Settings.OurCabal"], ["Cabal", "shield", "Your cabal, its members and its ranks.", "Settings.OurCabal"], ["Emotes", "smile", "Gestures and dances for your character."],
        ["Settings", "gear", "Size and text, sounds, chat, quest list, party, map, and what is shown on the screen."], ["Your buttons", "pad", "A large picture of your controller, and what every button does now."], ["Controller", "pad", "What the buttons and sticks do, the camera, and choosing targets."], ["Addons", "addons", "Extra parts, each with its settings and what they do."], ["Move the HUD", "move", "Move the parts of the screen, and make them larger or smaller."], ["Game menu", "lines", "The game's own menu with its options, for the pointer."], ["Character select", "friends", "Logs this character out and goes back to the list of your characters."], ["Exit game", "door", "Logs out and closes the game."], ["Reload the UI", "reload", "Starts the interface again if something on it is stuck."],
        ["Character sheet", "character", "Everything about your character in one window."], ["Ability window", "abilities", "Needed for learning a new weapon."], ["Bag window", "bags", "All your bags, side by side."], ["Journal", "quests", "The quest journal."], ["Teleport window", "teleport", "The list of places to travel to."], ["Full map", "map", "The map over the whole screen."], ["Mounts and pets window", "paw", "Mounts and pets, with previews."], ["Emotes window", "smile", "The list of emotes."], ["Challenges", "target", "Challenges of the day and the week."], ["Login rewards", "gift", "The calendar of login rewards."]];
    static var told:Object = {}; static var points:Array = [0, 0]; static var most:Array = [0, 0]; // what other screens said with tell(); ability and passive points that can be spent, counted when the menu opens; how many the game lets you keep, 0: not known
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var sel:Number; var top:Number; var kept:Array; var tiles:Array; var tabs:Array; var says:SwlPadHint; var sure:SwlPadSure; var help:SwlPadHint; var bar:MovieClip; var last:Array; var counted:Boolean; var tries:Number;
    function SwlPadHub(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = sel = top = 0; kept = [0, 0, 0, 0]; tiles = []; tabs = []; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; SwlPadArt.panel(mc, W, H, "Menu"); tabs = SwlPadArt.strip(mc, "tab", 20, 44, W - 40, 5, PAGES);
        for (var i:Number = 0; i < COLS * ROWS; i++) {
            var t:MovieClip = SwlPadArt.clip(mc, "t" + i); t._x = 20 + (i % COLS) * (TW + GAP); t._y = TOP + Math.floor(i / COLS) * (TH + GAP); SwlPadArt.plate(t, 0, 0, TW, TH, 3, 80);
            var hot:MovieClip = SwlPadArt.clip(t, "hot"); SwlPadArt.chosen(hot, 0, 0, TW, TH, 100); SwlPadArt.text(t, "t", 2, 47, TW - 4, 14, "center", false, SwlPadArt.TEXT); badge(t, TW - 5, 5); t.pts0 = t.pts1 = ""; t.pic = ""; tiles.push(t);
        }
        for (var p:Number = 0; p < tabs.length; p++) badge(tabs[p], 0, 5);
        bar = SwlPadArt.scroller(mc, "bar", W - 14, TOP, ROWS * (TH + GAP) - GAP);
        SwlPadArt.rule(mc, 20, H - 70, W - 40, 1, 55); says = new SwlPadHint(mc, "says", 14, H - 62, W - 28, 14, "center", false, SwlPadArt.TEXT); help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT); sure = new SwlPadSure(mc, "sure", 20, H - 64, W - 40, 28);
    }
    // Circle, while a question is open
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); redraw(); }
    static function badge(t:MovieClip, right:Number, y:Number):Void { var b:MovieClip = SwlPadArt.clip(t, "badge"); b._x = right; b._y = y; b.steady = true; SwlPadArt.clip(b, "back"); SwlPadArt.text(b, "t", -40, -2.5, 40, 13, "center", true, SwlPadArt.GROUND); b.was = -1; }
    static function mark(t:MovieClip, n:Number):Void { // a round mark that grows to the left
        var b:MovieClip = t.badge; b._visible = n > 0; if (!(n > 0) || b.was === n) return; b.was = n; b.t.text = n > 99 ? "99+" : String(n); var w:Number = n > 99 ? 32 : n > 9 ? 23 : 17; SwlPadArt.wipe(b.back); SwlPadArt.box(b.back, -w, 0, w, 16, 8, SwlPadArt.COIN, 100); b.t._x = -w / 2 - 20; b.wide = w;
    }
    // ---- what waits. Other screens call SwlPadHub.tell("Group finder", 1, "Your group is ready.") when it changes: how many things wait there (0 takes the mark away), and, if wanted, a sentence that takes the place of the usual one ("" for the usual one again) ----
    static function tell(name:String, n:Number, words:String):Void { told["n" + name] = {n:n > 0 ? n : 0, words:words == undefined ? "" : words}; }
    static function waiting(e:Array):Number {
        if (e == undefined) return 0; var o:Number = told["n" + e[0]].n; if (o > 0) return o;
        return e[1] == "s" && e[2] == 23 ? SwlPadDailyData.waiting() : e[1] == "s" && e[2] == 19 ? SwlPadAgentsData.waiting() : e[1] == "q" ? SwlPadQuestData.waiting() : e[1] == "s" && e[2] == 8 ? points[0] + points[1] : 0;
    }
    function count():Void { // points that would buy something. Many players have plenty left and nothing to buy, and a mark that never goes away says nothing
        points = [0, 0]; counted = true; most = [SwlPadSkillFacts.most(host, 0), SwlPadSkillFacts.most(host, 1)]; var ap:Number = Number(host.character.GetTokens(SwlPadSkills.token(0))); var sp:Number = Number(host.character.GetTokens(SwlPadSkills.token(1))); if (!(ap > 0) && !(sp > 0)) return;
        var owned:Object = {}; var k:String; var f:Object; var c:Number; for (var w:Number = 0; w < SwlPadSkills.WEAPONS.length; w++) owned["c" + SwlPadSkills.WEAPONS[w][1]] = true;
        counted = false; for (k in FeatInterface.m_FeatList) { f = FeatInterface.m_FeatList[k]; if (f != undefined) counted = true; c = f.m_ClusterIndex % 100; if (c == 10 && !f.m_Trained) owned["c" + (f.m_ClusterIndex - 10)] = false; }
        if (!counted) { FeatInterface.BuildFeatList(); return; } // the game makes this list when it is asked for; frame() looks again
        var act:Boolean = false; var pas:Boolean = false; for (k in FeatInterface.m_FeatList) { f = FeatInterface.m_FeatList[k]; if (f == undefined || f.m_Trained || !f.m_CanTrain || !(f.m_Cost > 0)) continue; c = f.m_ClusterIndex % 100; if (owned["c" + (f.m_ClusterIndex - c)] != true) continue; if ((c == 11 || c == 12) && f.m_Cost <= ap) act = true; else if (c == 21 && f.m_Cost <= sp) pas = true; if (act && pas) break; }
        points = [act ? ap : 0, pas ? sp : 0];
    }
    static function full(p:Number):Boolean { return most[p] > 0 && points[p] >= most[p]; }
    static function coins(t:MovieClip, here:Boolean):Void { // on the abilities: the game's two signs, each with its number, red at the limit
        var y:Number = 5; for (var p:Number = 0; p < 2; p++) {
            var n:Number = here ? points[p] : 0; var hot:Boolean = n > 0 && full(p); var was:String = n > 0 ? n + "/" + hot + y : ""; if (t["pts" + p] != was) {
                t["pts" + p] = was; var c:MovieClip = t["coin" + p]; if (c != undefined) c.removeMovieClip(); if (was != "") {
                    c = SwlPadArt.clip(t, "coin" + p); c.steady = true; c._y = y; var back:MovieClip = SwlPadArt.clip(c, "back"); var f:TextField = SwlPadArt.text(c, "t", -44, .5, 40, 13, "right", true, hot ? 0xFFFFFF : SwlPadArt.COIN); f.text = String(n); var x:Number = -8 - f.textWidth; var w:Number = SwlPadIcon.put(c, "i", "T" + (p + 1), 0, 2, 16);
                    if (w > 0) { c["i"]._x = x - 4 - w; x -= 4 + w; } else { var u:TextField = SwlPadArt.text(c, "u", x - 44, .5, 40, 13, "right", true, hot ? 0xFFFFFF : SwlPadArt.TEXT); u.text = SwlPadSkills.unit(p); x -= 8 + u.textWidth; }
                    SwlPadArt.box(back, x - 4, 0, 4 - x, 20, 5, hot ? 0xA8231B : 0x101318, 100); c._x = TW - 5;
                } }
            if (n > 0) y += 22;
        }
    }
    static function spare():String { // the sentence for it
        var s:String = ""; var red:Boolean = false; for (var p:Number = 0; p < 2; p++) if (points[p] > 0) { red = red || full(p); s += (s == "" ? "" : "     ") + (SwlPadIcon.ok("T" + (p + 1)) ? SwlPadIcon.coin(p + 1) : SwlPadSkills.unit(p)) + (full(p) ? " {#FF8A7A}" : " ") + points[p] + (most[p] > 0 ? " of " + most[p] : "") + (full(p) ? "{#}" : ""); }
        return s + (red ? "     At the limit: spend some." : "     Enough for something new.");
    }
    static function picture(t:MovieClip, what:String, col:Number):Void { // the letter is the game's own, in our colours; the drawn one stands in for it
        var w:Number = what == "mail" ? SwlPadIcon.put(t, "sign", "MailIcon", 0, 0, 24) : 0; if (!(w > 0)) { SwlPadSign.put(t, "sign", what, TW / 2 - 15, 12, 30, col); return; } var c:MovieClip = t["sign"]; c._x = (TW - w) / 2; c._y = 15; var k:Color = new Color(c); k.setRGB(col);
    }
    static function about(e:Array):Array { for (var i:Number = 0; i < ABOUT.length; i++) if (ABOUT[i][0] == e[0]) return ABOUT[i]; return [e[0], "window", ""]; }
    function sentence(e:Array):String {
        if (e == undefined) return ""; var n:Number = waiting(e); var t:Object = told["n" + e[0]]; if (t.words != undefined && t.words != "") return t.words;
        if (e[2] === 27) { var g:String = SwlPadGroupData.brief(); if (g != e[0]) return g + ". You can go on playing while you wait."; } if (n > 0 && e[1] == "q") return n == 1 ? "A mission report is ready to be sent." : n + " mission reports are ready to be sent."; if (n > 0 && e[2] === 23) return n == 1 ? "A reward is waiting for you." : n + " rewards are waiting for you."; if (n > 0 && e[2] === 8) return spare();
        var a:Array = about(e); var game:Boolean = a[3] != undefined ? SwlPadCfg.num(a[3]) == 0 : e[1] == "v" || (e[1] == "k" && e[2] != "CTRL+SHIFT+F1"); return a[2] + (game ? (a[2] == "" ? "" : " ") + "The game's window, with the pointer." : "");
    }

    function show(v:Boolean):Void { if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; sure.no(); if (!v) { kept[page] = sel; return; } SwlPadArt.place(mc, W, H); page = sel = top = tries = 0; count(); redraw(); }
    function press(b:Number):Void {
        if (b != SwlPadMenu.CROSS) sure.no(); var n:Number = ITEMS[page].length; var row:Number = Math.floor(sel / COLS); var end:Number = Math.floor((n - 1) / COLS); var c:Number = sel % COLS; var wide:Number = Math.min(COLS, n - row * COLS);
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { kept[page] = sel; page = (page + (b == SwlPadMenu.L1 ? PAGES.length - 1 : 1)) % PAGES.length; sel = kept[page]; top = 0; }
        else if (b == SwlPadMenu.LEFT) sel = row * COLS + (c + wide - 1) % wide; else if (b == SwlPadMenu.RIGHT) sel = row * COLS + (c + 1) % wide;
        else if (b == SwlPadMenu.UP) sel = Math.min(n - 1, (row == 0 ? end : row - 1) * COLS + c); else if (b == SwlPadMenu.DOWN) sel = Math.min(n - 1, (row == end ? 0 : row + 1) * COLS + c);
        else if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; }
        else if (b == SwlPadMenu.TRIANGLE) { if (last != undefined) start(last); return; }
        else if (b == SwlPadMenu.CROSS) { start(ITEMS[page][sel]); return; }
        redraw();
    }
    function start(e:Array):Void {
        if (e == undefined) return; if (e[1] == "x") { // the game then asks, too: SwlPadLeave answers that, or in a fight SwlPadPrompt helps with it
            if (!sure.yes(e[0])) { redraw(); return; } SwlPadBar.say("menu: " + e[0]); host.showScreen(0); SwlPadLeave.meant(); if (e[2] == 3) { SwlPadCfg.quit(); return; } SwlPadCfg.tap("NONE"); com.GameInterface.ProjectUtils.StartQuitGame(); return; // whatever its name says: it goes to the character list
        }
        if (e[1] != "r" && e[2] != "CTRL+SHIFT+F1") last = e; // these two are not places to go back to
        if (e[1] == "s") { for (var k:String in e[3]) host.screens[e[2]][k] = e[3][k]; host.showScreen(e[2]); return; }
        if (e[1] == "q") { host.quests.focus(e[2]); host.showScreen(4); return; }
        if (e[1] == "c") { SwlPadCraft.start(); return; }
        if (e[1] == "w") { SwlPadMapWin.start(); return; }
        if (e[1] == "e") { host.screens[22].tab = e[2]; host.showScreen(22); return; }
        if (e[1] == "r" && SwlPadTravel.recall(host)) { host.showScreen(6); return; } if (e[2] == "H") host.screens[24].entry = e[3];
        if (e[1] == "v") SwlPadDailyGame.theirs(e[2]); else if (e[2] == "SHIFT+J") SwlPadDailyGame.letIn("challengeJournal_window");
        host.showScreen(0); SwlPadCfg.tap(e[1] == "k" ? e[2] : "NONE");
    }
    function redraw():Void {
        var L:Array = ITEMS[page]; if (!(sel >= 0 && sel < L.length)) sel = 0; var row:Number = Math.floor(sel / COLS); var all:Number = Math.ceil(L.length / COLS); if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1;
        for (var p:Number = 0; p < tabs.length; p++) { SwlPadArt.lit(tabs[p], p == page); var n:Number = 0; for (var j:Number = 0; j < ITEMS[p].length; j++) n += waiting(ITEMS[p][j]) > 0 ? 1 : 0; mark(tabs[p], p == page ? 0 : n); if (n) { var at:TextField = tabs[p].t; tabs[p].badge._x = at._x + (at._width + at.textWidth) / 2 + 6 + tabs[p].badge.wide; } } // on a tab: how many of its entries have something
        for (var i:Number = 0; i < tiles.length; i++) {
            var t:MovieClip = tiles[i]; var e:Array = L[top * COLS + i]; t._visible = e != undefined; if (e == undefined) continue; var on_:Boolean = top * COLS + i == sel; t.hot._visible = on_; var pts:Boolean = e[1] == "s" && e[2] == 8; mark(t, pts ? 0 : waiting(e)); coins(t, pts);
            var pic:String = about(e)[1] + on_; if (t.pic != pic) { t.pic = pic; picture(t, about(e)[1], on_ ? SwlPadArt.TEXT : SwlPadArt.SOFT); }
            if (t.t.text != e[0] || t.grown != SwlPadArt.grown) { t.grown = SwlPadArt.grown; t.t._xscale = 100; t.t._x = 2; t.t._width = TW - 4; SwlPadArt.label(t.t, e[0]); if (t.t.textWidth > TW - 10) { var k:Number = (TW - 10) / t.t.textWidth; t.t._width = (TW - 4) / k; t.t._xscale = 100 * k; } else t.t._width = TW - 4; } t.t._alpha = on_ ? 100 : 88;
        }
        SwlPadArt.slide(bar, top, ROWS, all);
        says.text = sentence(L[sel]); says.visible = sure.key == ""; sure.show("Cross again: " + (sure.key == "Exit game" ? "log out and close the game" : "log out, to the character list") + (sure.key != "" && SwlPadLeave.held() ? ", after a countdown" : "")); help.text = sure.key != "" ? host.help(["Cross: yes"]) : host.help(["Cross: open", "Square: map", last != undefined ? "Triangle: " + last[0] + " again" : ""]);
    }
    function frame():Void { if (host.tick % 30 != 0) return; if (!counted && tries++ < 5) count(); redraw(); }
}
