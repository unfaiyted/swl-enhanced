// The game's hints for new players name keys and mouse clicks. Here is what to do with the controller instead: by the player's own buttons, so a changed one is right too.
class SwlPadGuide {
    // a piece of the game's sentence in small letters, and ours. {NAME}: the button for that key or action, see how(). Checked against every tip in the game's language data that names a key or the mouse.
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
        ["auction house can be", "The auction house can be used in Agartha, and from anywhere in the field: {H}"], ["moonwalk action", "Use a Moonwalk action over the metal pressure plates to avoid detection. Emotes: {PETS}"], ["moonwalk like", "You have learned how to Moonwalk like a Pro! It is among your emotes: {PETS}"],
        ["cartwheeling", "You can perform actions like Cartwheeling as emotes: {PETS}"], ["facepalm", "You can perform actions like Facepalm or Cover eyes as emotes: {PETS}"], ["sent you a message", "Your faction handler has sent you a message. It is the first entry in the list of quests: {POST}\nCross: reads it there."], ["between anima wells", "You can travel between Anima Wells at once: in the main menu choose Full map, then click their icons with the pointer."], ["click on this tip", "This hint opens the rules of the battlefield. {ALT} brings the pointer: then click the hint."], ["perform an emote", "You can perform emotes. Choose one here: {PETS}"]];
    // action, the game's key for the same, and where it is in our main menu if no button has it
    static var WAYS:Array = [["BAGS", "I", "Bags"], ["MAPWINDOW", "M", "Map"], ["SKILLS", "N", "Abilities"], ["QUESTS", "J", "Quests"], ["TELEPORT", "SHIFT+T", "Teleport"], ["O", "O", "Emotes"], ["PETS", "SHIFT+P", "Mounts and pets"], ["H", "H", "Auction house"], ["REPORTS", "", "Mission reports"],
        ["Y", "Y", "Crafting"], ["L", "L", "Achievements and lore"], ["P", "P", "Agents"], ["SHIFT+V", "SHIFT+V", "Group finder"], ["SHIFT+J", "SHIFT+J", "Challenges"], ["SHIFT+I", "SHIFT+I", "Dressing room"], ["SHIFT+F", "SHIFT+F", "Friends"], ["SHIFT+G", "SHIFT+G", "Cabal"]]; // all of the client's Hotkeys.xml that open a window the main menu has too

    static function how(k:String):String { // "" if there is no way
        if (k == "POST") { var l:String = SwlPadCfg.num("Settings.TabTarget") != 0 ? SwlPadKeys.button("FOCUS") : ""; return l != "" ? l : SwlPadKeys.button("TRACKER"); } var b:String = SwlPadKeys.button(k); if (b != "") return b; for (var i:Number = 0; i < WAYS.length; i++) if (WAYS[i][0] == k || WAYS[i][1] == k) { b = SwlPadKeys.button(WAYS[i][0]); if (b == "" && WAYS[i][1] != "") b = SwlPadKeys.button(WAYS[i][1]); if (b != "") return b; b = SwlPadKeys.button("MAINMENU"); return b == "" ? "" : b + " " + WAYS[i][2]; } return "";
    }
    static function twice():Boolean { return SwlPadKeys.button("SHIFT") == "R1:" && SwlPadCfg.num("Settings.DodgeTwice") != 0 && SwlPadCfg.num("Settings.BarPages") != 0; } // as src/mapper.h has it
    static function words(s:String):String { // "": leave the game's own text
        if (s == undefined) return ""; var l:String = s.split("\r").join(" ").split("\n").join(" ").toLowerCase(); var tab:Boolean = SwlPadCfg.num("Settings.TabTarget") != 0;
        if (l.indexOf("dodge in that direction") >= 0 && twice()) return "Press " + SwlPadKeys.button("SHIFT") + " twice to dodge in the direction of the left stick. That is useful against powerful attacks.";
        for (var i:Number = 0; i < TIPS.length; i++) if (l.indexOf(TIPS[i][0]) >= 0) return fill(tab && TIPS[i][2] != undefined ? TIPS[i][2] : TIPS[i][1], "{", "}", true);
        var o:String = s; var P:Array = ["[", "]", "(", ")", "'", "'"]; for (var p:Number = 0; p < P.length; p += 2) { var n:String = fill(o, P[p], P[p + 1], false); if (n != "") o = n; } return o == s ? "" : o; // another language, or one we have not seen: at least the keys
    }
    // The words of a quest: only the keys in them, "(N)" or "[N]", and only where they speak of pressing one: "part (I)" is no key. pictures: for SwlPadHint, otherwise as plain words.
    static var PRESS:Array = ["press", "key", "hit ", "tap ", "dr\u00FCck", "taste", "appuy", "touche"];
    static function quest(s:String, pictures:Boolean):String {
        if (s == undefined || (s.indexOf("(") < 0 && s.indexOf("[") < 0) || !SwlPadBar.inst.keys.on_()) return s; var l:String = s.toLowerCase(); var speaks:Boolean = false; for (var i:Number = 0; i < PRESS.length; i++) if (l.indexOf(PRESS[i]) >= 0) speaks = true; if (!speaks) return s;
        bare = !pictures; var o:String = s; var n:String = fill(o, "(", ")", false); if (n != "") o = n; n = fill(o, "[", "]", false); if (n != "") o = n; bare = false; return o;
    }
    static var bare:Boolean = false;
    static function said(b:String):String { for (var n:String in SwlPadHint.LETTERS) b = b.split(n).join(SwlPadHint.word(n)); return b.charAt(b.length - 1) == ":" ? b.substr(0, b.length - 1) : b.split(": ").join(" > "); }
    static function fill(s:String, a:String, z:String, all:Boolean):String { // all: every one of them must have a button, or nothing is said
        var o:String = ""; var at:Number = 0; var did:Boolean = false; while (true) {
            var i:Number = s.indexOf(a, at); var e:Number = i < 0 ? -1 : s.indexOf(z, i + 1); if (e < 0) return did || all ? o + s.substr(at) : ""; var k:String = s.substring(i + 1, e).toUpperCase().split(" + ").join("+"); var b:String = k.length > 0 && k.length < 13 && k.indexOf(" ") < 0 ? how(k) : "";
            if (b == "") { if (all) return ""; o += s.substring(at, i + 1); at = i + 1; continue; } if (bare) b = said(b); else if (b.charAt(b.length - 1) == ":" && i > 0 && s.charAt(i - 1) != " " && s.charAt(i - 1) != "\n") b = " " + b; o += s.substring(at, i) + b; at = e + 1; did = true;
        }
    }
}
