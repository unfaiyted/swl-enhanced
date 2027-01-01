// The game's hints for new players name keys and mouse clicks. Here is what to do with the controller instead: by the player's own buttons, so a changed one is right too. What has no sentence here gets its keys and clicks replaced where they stand, by SwlPadHow.
class SwlPadGuide {
    // a piece of the game's sentence in small letters, and ours. {NAME}: the button for that key or action, see how().
    static var TIPS:Array = [
        ["on a ladder", "On a ladder {F} begins the climb."], ["toggle sprint", "{X} starts and ends a sprint. You can only sprint outside of a fight."], ["spacebar to jump", "{SPACE} jumps over things and onto them."],
        ["default movement keys", "The left stick walks. The right stick looks around and aims."], ["g.h.o.s.t. interface", "Some computers can be used. Look at the computer, then {F}."],
        ["ask people about a variety", "Talk to people with {F}. Then the D-pad chooses a topic and Cross: asks about it."], ["point at a loot bag", "Look at a loot bag, then {F} opens it."], ["marked with a yellow outline", "Things you can use have a yellow outline. Look at one, then {F} uses it."],
        ["minimap is visible", "The minimap shows what is around you. For the map: {MAPWINDOW}"], ["dodge in that direction", "{SHIFT} dodges in the direction of the left stick. That is useful against powerful attacks."],
        ["soldier on the ground", "Look at the soldier on the ground to select him. Hold L2 or R2 and use your new healing ability to heal him."], ["enemies in a cone", "You have a new ability! It deals damage to enemies in a cone in front of you. More about it: {SKILLS}"],
        ["to select a target", "Look at an enemy to select it. If you have no target, abilities go for the closest enemy.", "{TARGETPREV} / {TARGETNEXT} selects a target. If you have none, abilities go for the closest enemy."],
        ["press keys 1 to 6", "Hold L2 or R2 and press a button of the hotbar at the bottom of the screen to use an ability."],
        ["equip your weapon now", "Open your bags: {BAGS}\nCross: equips what you have chosen there. Equip your weapon now."], ["found a gadget", "You have found a Gadget! Open your bags: {BAGS}\nCross: equips what you have chosen there."], ["agartha conduit", "You have received an Agartha Conduit. Open your bags: {BAGS}\nCross: on it learns the teleport."],
        ["the dead rise", "Move close to the Dream Architect, then {F} and choose the action mission \"The Dead Rise\"."], ["mei ling", "Move close to Mei Ling, then {F} and choose the story mission \"Ground Zero\"."],
        ["earned your first skill points", "You have earned your first Skill Points (SP) and Ability Points (AP). You spend them here: {SKILLS}"], ["spend your skill points", "Remember to spend your Skill Points on passives: {SKILLS}"], ["spend your ability points", "Remember to spend your Ability Points on new abilities: {SKILLS}"], ["first passive skill", "Buy your first passive skill here: {SKILLS}"],
        ["on the anima well", "You are suffering from Physical Exhaustion. Return to your body, or look at the Anima Well and {F} to recover."], ["click on send report", "Well done! You have finished the last tier of the mission. Send the report and claim your reward: {REPORTS}"],
        ["new teleport location", "You have unlocked a new teleport location. To go there: {TELEPORT}"], ["quest journal", "Your quests, with progress and clues: {QUESTS}"], ["holding a torch", "Holding a torch disables your normal actions. {E} drops the torch again. Some items grant unique abilities."],
        ["auction house can be", "The auction house can be used in Agartha, and from anywhere in the field: {H}"], ["moonwalk action", "Use a Moonwalk action over the metal pressure plates to avoid detection. Emotes: {O}"], ["moonwalk like", "You have learned how to Moonwalk like a Pro! It is among your emotes: {O}"],
        ["cartwheeling", "You can perform actions like Cartwheeling as emotes: {O}"], ["facepalm", "You can perform actions like Facepalm or Cover eyes as emotes: {O}"], ["sent you a message", "Your faction handler has sent you a message. It is the first entry in the list of quests: {POST}\nCross: reads it there."], ["between anima wells", "You can travel between Anima Wells at once: in the main menu choose Full map, then click their icons with the pointer."], ["click on this tip", "This hint opens the rules of the battlefield. {ALT} brings the pointer: then click the hint."], ["to start chatting", "You can talk to other players in the chat: {CHAT}"], ["open the crafting window", "To upgrade your weapon, first open the crafting window: {Y}"], ["character sheet by pressing", "You may be wearing the weapon. Open crafting: {Y}\nThe list at the right has what you wear too. Cross: puts the weapon in."], ["perform an emote", "You can perform emotes. Choose one here: {O}"]];
    // action, the game's key for the same, and its name in our main menu (SwlPadHub.ITEMS)
    static var WAYS:Array = [["BAGS", "I", "Bags"], ["MAPWINDOW", "M", "Map"], ["SKILLS", "N", "Abilities"], ["QUESTS", "J", "Quests"], ["TELEPORT", "SHIFT+T", "Teleport"], ["O", "O", "Emotes"], ["PETS", "SHIFT+P", "Mounts and pets"], ["H", "H", "Auction house"], ["REPORTS", "", "Mission reports"], ["CHAT", "ENTER", "Chat"], ["GEAR", "", "Character"],
        ["Y", "Y", "Crafting"], ["L", "L", "Achievements and lore"], ["P", "P", "Agents"], ["SHIFT+V", "SHIFT+V", "Group finder"], ["SHIFT+J", "SHIFT+J", "Challenges"], ["SHIFT+I", "SHIFT+I", "Dressing room"], ["SHIFT+F", "SHIFT+F", "Friends"], ["SHIFT+G", "SHIFT+G", "Cabal"]]; // all of the client's Hotkeys.xml that open a window the main menu has too

    static var tipping:Boolean = false; static var one:String = ""; static var who:String = ""; // while a hint for new players is read: the window that the main menu's button opens now, by its name in the main menu, and the name in quotes in the hint. See SwlPadKeys.take
    static var MEANS:Object = {C:"GEAR", K:"SKILLS", TAB:"TARGETNEXT"}; // what these are in the texts: older than the keys of today, where C is the gadget and Tab the potion
    static function how(k:String):String { if (MEANS[k] != undefined) return way(MEANS[k]); var b:String = way(k); if (b != "") return b; var c:String = SwlPadHow.changed(k); return c == "" || c == k ? "" : way(c); } // "" if there is no way. The game's texts mean the standard key; a key that means nothing there may be one the player has set
    static function way(k:String):String {
        if (k == "POST") { var l:String = SwlPadCfg.num("Settings.TabTarget") != 0 ? SwlPadKeys.button("FOCUS") : ""; return l != "" ? l : SwlPadKeys.button("TRACKER"); } var b:String = SwlPadKeys.button(k); if (b != "") return b;
        for (var i:Number = 0; i < WAYS.length; i++) if (WAYS[i][0] == k || WAYS[i][1] == k) {
            b = SwlPadKeys.button(WAYS[i][0]); if (b == "" && WAYS[i][1] != "") b = SwlPadKeys.button(WAYS[i][1]); if (b != "") return b; var menu:String = SwlPadKeys.button("MAINMENU");
            if (tipping && menu != "" && (one == "" || one == WAYS[i][2])) { one = WAYS[i][2]; return menu; } // the hint is up: one press opens it
            b = SwlPadKeys.layer(WAYS[i][0]); if (b != "" && (WAYS[i][0] != WAYS[i][1] || k == "O")) return b; return menu == "" ? (WAYS[i][1] == "" ? "" : SwlPadKeys.layer(WAYS[i][1])) : menu + " " + WAYS[i][2];
        }
        return SwlPadKeys.layer(k);
    }
    static function twice():Boolean { return SwlPadKeys.button("SHIFT") == "R1:" && SwlPadCfg.num("Settings.DodgeTwice") != 0 && SwlPadCfg.num("Settings.BarPages") != 0; } // as src/mapper.h has it
    static var lastOf:String; static var lastIs:String; static var lastAt:Object; static var lastPage:Number; static var lastBox:Boolean;
    static function words(s:String):String { // "": leave the game's own text. Asked for three times a second while a hint is up
        if (s == undefined) return ""; if (s === lastOf && lastAt === SwlPadCfg.nums && lastPage == SwlPadCfg.page && lastBox == SwlPadHint.xbox) return lastIs; lastBox = SwlPadHint.xbox; lastOf = s; lastAt = SwlPadCfg.nums; lastPage = SwlPadCfg.page; one = who = ""; tipping = true; lastIs = words_(s); tipping = false; who = SwlPadHow.quoted(s); return lastIs;
    }
    static function words_(s:String):String {
        var l:String = s.split("\r").join(" ").split("\n").join(" ").toLowerCase(); var tab:Boolean = SwlPadCfg.num("Settings.TabTarget") != 0; if (l.indexOf("dodge in that direction") >= 0 && twice()) return "Press " + SwlPadKeys.button("SHIFT") + " twice to dodge in the direction of the left stick. That is useful against powerful attacks.";
        if (l.indexOf(" the ") >= 0 || l.indexOf(" to ") >= 0 || l.indexOf(" you") >= 0) for (var i:Number = 0; i < TIPS.length; i++) if (l.indexOf(TIPS[i][0]) >= 0) { var t:String = fill(tab && TIPS[i][2] != undefined ? TIPS[i][2] : TIPS[i][1]); if (t != "") return t; one = ""; } // names of people are the same in every language
        var o:String = SwlPadHow.clicks(SwlPadHow.keys(s, how, false)); return o == s ? "" : o;
    }
    // The words of a quest, of an agent's mission or of a thing: the keys in them, only where they speak of pressing one ("part (I)" is no key), and clicks. pictures: for SwlPadHint, otherwise as plain words.
    static var PRESS:Array = ["press", "key", "hit ", "tap ", "gui (", " with (", "dr\u00FCck", "taste", "appuy", "touche"]; static var kept:Object; static var many:Number; static var keptAt:Object; static var keptPage:Number; static var keptBox:Boolean;
    static function quest(s:String, pictures:Boolean):String { // lists are drawn often, so what was made of a text is kept
        if (s == undefined || s == "" || !SwlPadBar.inst.keys.on_()) return s; if (keptAt !== SwlPadCfg.nums || keptPage != SwlPadCfg.page || keptBox != SwlPadHint.xbox || many > 200) { kept = {}; many = 0; keptAt = SwlPadCfg.nums; keptPage = SwlPadCfg.page; keptBox = SwlPadHint.xbox; }
        var k:String = (pictures ? "p" : "w") + s; var o:String = kept[k]; if (o != undefined) return o; var l:String = s.toLowerCase(); o = s; for (var i:Number = 0; i < PRESS.length; i++) if (l.indexOf(PRESS[i]) >= 0) { o = SwlPadHow.keys(s, how, !pictures); break; } o = SwlPadHow.clicks(o); kept[k] = o; many++; return o;
    }
    static function item(d:Object):Object { var a:Array = d.m_Descriptions; if (SwlPadBar.inst.keys.on_()) for (var i:Number = 0; i < a.length; i++) if (typeof(a[i]) == "string") a[i] = quest(a[i], false); return d; } // what the game tells of a thing ("Right-click this item to ..."), before its own tooltip shows it

    static function said(b:String):String { b = SwlPadHint.words(b); for (var n:String in SwlPadHint.LETTERS) b = b.split(n).join(SwlPadHint.word(n)); return b.charAt(b.length - 1) == ":" ? b.substr(0, b.length - 1) : b.split(": ").join(" > "); }
    static function fill(s:String):String { // a sentence of ours: each {NAME} must have a button, or nothing is said
        var a:Array = s.split("{"); var o:String = a[0]; for (var i:Number = 1; i < a.length; i++) { var e:Number = a[i].indexOf("}"); var b:String = how(a[i].substring(0, e)); if (b == "") return ""; o += b + a[i].substr(e + 1); } return o;
    }
}
