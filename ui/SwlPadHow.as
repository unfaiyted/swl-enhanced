// Finds the keys and the clicks in any text of the game, whatever sentence they stand in, and puts our buttons and words there. What has a sentence of ours is in SwlPadGuide, which also knows the button for a key.
// The game's language data has the keys as plain letters, always the standard ones, also for a player who has changed them: so a letter stands for what it does, not for the key. docs/world.md says how many there are and which are left; tools/hints.mjs lists them from the player's own files.
class SwlPadHow {
    static var PAIRS:Array = ["[", "]", "(", ")", "'", "'", "\"", "\"", "\u2018", "\u2019", "\u201C", "\u201D", "\u201E", "\u201C", "\u00AB", "\u00BB"]; // what a key may stand in
    static var BEFORE:Object = {press:1, pressing:1, appuyez:1, touche:1, sur:1, avec:1, mit:1, sie:1}; // right before a key that stands by itself: English, French, German
    static var ALSO:String = " with by the using key "; // after these the brackets go
    static var PARTS:String = " part volume chapter act book phase section appendix figure teil band kapitel partie chapitre tome "; // and after these it is a number or a letter: "part (I)"
    static var NAMES:Object = {SPACEBAR:"SPACE", LEERTASTE:"SPACE", MAJ:"SHIFT", UMSCHALT:"SHIFT", UMSCHALTTASTE:"SHIFT", STRG:"CTRL", CONTROL:"CTRL", RETURN:"ENTER", EINGABE:"ENTER", EINGABETASTE:"ENTER", ESCAPE:"ESC", TABULATOR:"TAB"};
    static var LONG:Array = ["SPACE BAR", "SPACE", "BARRE D'ESPACE", "SPACE", "ENTR\u00C9E", "ENTER", "\u00C9CHAP", "ESC"]; // those that a name of a field cannot be
    static var WHOLE:Object = {SPACE:1, ENTER:1, ESC:1, TAB:1, SHIFT:1, CTRL:1, ALT:1, BACKSPACE:1};
    // the game's commands and the keys they come with, as in src/gamekeys.h; the core tests compare them
    static var USUAL:String = "Shortcutbar_1 Q Shortcutbar_3 1 Shortcutbar_5 2 Shortcutbar_6 E Shortcutbar_Ultimate Z Use_Gadget C Use_Potion TAB InventoryShortcuts_1 SHIFT+1 InventoryShortcuts_2 SHIFT+2 InventoryShortcuts_3 SHIFT+3 Movement_Dodge SHIFT Movement_Forward W Movement_Backward S Movement_StrafeLeft A Movement_StrafeRight D Movement_TurnLeft LEFT Movement_TurnRight RIGHT Movement_Jump SPACE Movement_SprintToggle X Movement_DefaultSprintToggle CTRL+X Movement_ToggleRunWalk BACKSPACE Movement_4everForwardToggle NUMLOCK ActionModeTargeting_Use F Toggle_Target_Mode ALT Target_AutoAim CTRL Action_Attack_Stance GRAVE AssistOffensive CTRL+F Combat_SwapAlternateWeapons SHIFT+R Target_FriendlyNext CTRL+TAB Target_FriendlyPrevious CTRL+SHIFT+TAB ToggleSelectSelf F1 SelectTeammember2 F2 SelectTeammember3 F3 SelectTeammember4 F4 SelectTeammember5 F5 SelectRaidMember1 SHIFT+F1 SelectRaidMember2 SHIFT+F2 SelectRaidMember3 SHIFT+F3 SelectRaidMember4 SHIFT+F4 SelectRaidMember5 SHIFT+F5 Toggle_InventoryView I Toggle_SkillHive N Toggle_MissionJournalWindow J Toggle_Maps M Toggle_AchievementWindow L Toggle_CraftingWindow Y Toggle_TradepostWindow H Toggle_PetWindow SHIFT+P Toggle_EmotesWindow O Toggle_RegionTeleportWindow SHIFT+T Toggle_GroupFinderWindow SHIFT+V Toggle_GroupSearchWindow SHIFT+C Toggle_ChallengeJournalWindow SHIFT+J Toggle_DressingRoom SHIFT+I Toggle_AgentSystemWindow P Toggle_FriendsView SHIFT+F Toggle_GuildWindow SHIFT+G Toggle_LockoutWindow SHIFT+L Toggle_Browser B ToggleVanityMode V Toggle_GUI CTRL+Z Toggle_Options F10 SendReport CTRL+R SendBugReport CTRL+B CopyActiveTextRegion CTRL+C TakeScreenShot F11 TakeScreenShotJpeg CTRL+F11 Debug_PosToChat F9 Chat_FastReply R Chat_FastTell CTRL+T ActivateCommandInput NUMDIV";
    static var usual_:Object; static function usual(id:String):String { if (usual_ == undefined) { usual_ = {}; var a:Array = USUAL.split(" "); for (var i:Number = 0; i + 1 < a.length; i += 2) usual_["k" + a[i]] = a[i + 1]; } var k:String = usual_["k" + id]; return k == undefined ? "" : k; }
    static function changed(key:String):String { // the standard key of the command that the player has put on this key, or ""
        usual(""); for (var k:String in usual_) if (String(SwlPadCfg.values["Keys." + k.substr(1)]).toUpperCase() == key) return usual_[k]; return "";
    }

    static function upper(s:String):String { s = s.toUpperCase().split("\u00E9").join("\u00C9"); while (s.charAt(0) == " ") s = s.substr(1); while (s.length && s.charAt(s.length - 1) == " ") s = s.substr(0, s.length - 1); return s; }
    static function digit(c:String):Boolean { var n:Number = Number(c); return c.length == 1 && n > -1; } // never n >= 0: MTASC makes "not smaller" of it, which is true for a letter as well
    static function letter(c:String):Boolean { if (c == "") return false; var n:Number = c.charCodeAt(0); return n >= 48 && n <= 57 || n >= 65 && n <= 90 || n >= 97 && n <= 122 || n >= 192; }
    static function key(s:String):String { // "Shift + T", "Maj+T", "i", "Spacebar": as our settings write it, or "" if it is no key
        if (s == undefined || s.length > 24) return ""; s = upper(s); for (var l:Number = 0; l < LONG.length; l += 2) s = s.split(LONG[l]).join(LONG[l + 1]); if (s == "+" || s == "") return ""; var a:Array = s.split("+"); for (var i:Number = 0; i < a.length; i++) {
            var k:String = upper(a[i]); if (NAMES[k] != undefined) k = NAMES[k]; var last:Boolean = i == a.length - 1; if (!last && k != "SHIFT" && k != "CTRL" && k != "ALT") return "";
            if (last) { var n:Number = k.charCodeAt(0); var one:Boolean = k.length == 1 && (n >= 48 && n <= 57 || n >= 65 && n <= 90); var f:Number = k.charAt(0) == "F" ? Number(k.substr(1)) : 0; if (!one && WHOLE[k] != 1 && !(f > 0 && f < 13)) return ""; } a[i] = k;
        }
        return a.join("+");
    }
    static function word(s:String, at:Number):String { var e:Number = at; while (e < s.length && letter(s.charAt(e))) e++; return s.substring(at, e); }
    static function before(s:String, at:Number):String { var e:Number = at; while (e > 0 && s.charAt(e - 1) == " ") e--; var b:Number = e; while (b > 0 && letter(s.charAt(b - 1))) b--; return s.substring(b, e).toLowerCase(); }
    static function lone(s:String, at:Number):String { // a key without anything around it that starts here, as it is written there. "" if there is none
        var w:String = word(s, at); if (w == "") return ""; var b:String = before(s, at); var near:Boolean = BEFORE[b] == 1; if (!near) { var from:String = s.substring(Math.max(0, at - 45), at).toLowerCase(); var d:Number = from.lastIndexOf("dr\u00FCck"); near = d >= 0 && from.indexOf(".", d) < 0 && w != "I" && w != "A"; } // German puts other words between
        if (!near && !(b == "the" && s.substr(at + w.length, 4).toLowerCase() == " key")) return ""; var plain:Boolean = b != "press" && b != "pressing"; var all:String = w; var e:Number = at + w.length;
        while (true) { var p:Number = e; while (s.charAt(p) == " ") p++; if (s.charAt(p) != "+") break; p++; while (s.charAt(p) == " ") p++; var m:String = word(s, p); if (m == "") break; e = p + m.length; all = s.substring(at, e); }
        for (var l:Number = 0; l < LONG.length; l += 2) if (upper(s.substr(at, LONG[l].length)) == LONG[l] && !letter(s.charAt(at + LONG[l].length))) return s.substr(at, LONG[l].length);
        if (all == w) { if (w.length == 1) { if (w != w.toUpperCase() || digit(w)) return ""; if (w == "A" && (plain || letter(s.charAt(e + 1)) && s.substr(e, 4) != " to ")) return ""; } else if (plain && w != w.toUpperCase() && NAMES[w.toUpperCase()] == undefined) return ""; if (s.charAt(e) == "'" || s.charAt(e) == "\u2019" || s.charAt(e) == "-") return ""; }
        return key(all) == "" ? "" : all;
    }
    // Every key in the text that a button is known for. how(key): the button, as SwlPadHint writes it, or "". plain: as words instead of pictures
    static function keys(s:String, how:Function, plain:Boolean):String {
        s = filled(s); var o:String = ""; var at:Number = 0; while (at < s.length) {
            var c:String = s.charAt(at); var k:String = ""; var end:Number = at; if (c == "<") { var z:Number = s.indexOf(">", at); if (z > at) { o += s.substring(at, z + 1); at = z + 1; continue; } }
            for (var p:Number = 0; k == "" && p < PAIRS.length; p += 2) if (c == PAIRS[p]) {
                var e:Number = s.indexOf(PAIRS[p + 1], at + 1); if (e < 0 || e - at > 25 || at > 0 && PARTS.indexOf(" " + before(s, at) + " ") >= 0) continue; var in_:String = s.substring(at + 1, e); if (in_.length == 1 && (c == "(" && digit(in_) || c != "[" && in_ != "i" && in_ != in_.toUpperCase())) continue; // "(1)" counts something, and a small letter in quotes is a word
                k = key(in_); end = e + 1;
            }
            if (k == "" && letter(c) && !letter(s.charAt(at - 1))) { var l:String = lone(s, at); if (l != "") { k = key(l); end = at + l.length; } }
            var b:String = k == "" ? "" : how(k); if (b == "" || b == undefined) { if (letter(c)) { var w:String = word(s, at); o += w; at += w.length; } else { o += c; at++; } continue; }
            if (s.substr(end, 4).toLowerCase() == " key" && !letter(s.charAt(end + 4))) { end += 4; if (o.substr(o.length - 4).toLowerCase() == "the ") o = o.substr(0, o.length - 4); } // "the [N] key"
            var pre:String = before(s, at); var aside:Boolean = (c == "(" || c == "[") && pre != "" && BEFORE[pre] != 1 && ALSO.indexOf(" " + pre + " ") < 0; if (aside) o += "("; // "the Group Finder [Shift+V]": the brackets belong to the sentence
            if (plain) b = SwlPadGuide.said(b); else { var q:String = o.charAt(o.length - 1); if (q != "" && q != " " && q != "\n" && q != "\r" && q != "(") o += " "; } o += b + (aside ? ")" : ""); if (!plain && letter(s.charAt(end))) o += " "; at = end;
        }
        return o;
    }
    static function filled(s:String):String { // a key that the client has not put in: "<variable name='hotkey:Toggle_Maps'/>"
        var at:Number = 0; while ((at = s.indexOf("<variable", at)) >= 0) { var e:Number = s.indexOf(">", at); var h:Number = s.indexOf("hotkey:", at); if (e < 0) return s; if (h < 0 || h > e) { at = e; continue; } var z:Number = h + 7; while (letter(s.charAt(z)) || s.charAt(z) == "_") z++; var k:String = usual(s.substring(h + 7, z)); if (k == "") { at = e; continue; } var c:String = s.charAt(at - 1); var w:Boolean = c == "[" || c == "(" || c == "'" || c == "\""; s = s.substring(0, at) + (w ? k : "[" + k + "]") + s.substr(e + 1); }
        return s;
    }

    // ---- "click" ----
    static var CLICKS:Array = ["right-clicking", "left-clicking", "double-clicking", "right clicking", "left clicking", "double clicking", "clicking", "right-click", "left-click", "double-click", "right click", "left click", "double click", "click"];
    static var MAY:String = " to then and or by can you must should now simply just please before after when will tutorial optional that "; // what stands before it where something is to be clicked. "an audible click" is none
    static var OTHERS:Array = [" \u00E0 l'aide du bouton droit de la souris", "", " \u00E0 l'aide de la touche droite de votre souris", "", "double-cliquez sur ", "choisissez ", "double-cliquez pour ", "choisissez cet objet pour ", "cliquez pour ", "choisissez cet objet pour ", "cliquez avec le bouton droit sur ", "choisissez ", "cliquez droit sur ", "choisissez ", "effectuez un clic droit sur ", "choisissez ", "cliquez sur ", "choisissez ", "double-cliquer sur ", "choisir ", "cliquer sur ", "choisir ", "en cliquant sur ", "en choisissant ", "en cliquant dessus", "en le choisissant", "double-cliquer dessus", "le choisir", "cliquez dessus", "choisissez-le",
        "klicken sie mit der rechten maustaste auf ", "w\u00E4hlen Sie ", "doppelklicken sie auf ", "w\u00E4hlen Sie ", "rechtsklicken sie auf ", "w\u00E4hlen Sie ", "linksklicken sie auf ", "w\u00E4hlen Sie ", "rechtsklicken sie in ihrem inventar auf ", "w\u00E4hlen Sie in Ihrem Inventar ", "rechtsklicken sie, um", "w\u00E4hlen Sie es aus, um", "klicken sie dann auf ", "w\u00E4hlen Sie dann ", "klicken sie auf ", "w\u00E4hlen Sie "]; // French and German, where the words around it stay as they are
    static function first(was:String, s:String):String { var c:String = was.charAt(0); return c != c.toLowerCase() ? s.charAt(0).toUpperCase() + s.substr(1) : s; }
    static function clicks(s:String):String {
        var l:String = s.toLowerCase(); if (l.indexOf("cli") < 0 && l.indexOf("klick") < 0) return s; var i:Number; for (i = 0; i < OTHERS.length; i += 2) { var h:Number = 0; while ((h = l.indexOf(OTHERS[i], h)) >= 0) { if (h > 0 && letter(OTHERS[i].charAt(0)) && letter(s.charAt(h - 1))) { h++; continue; } var n:String = first(s.substr(h, 1), OTHERS[i + 1]); s = s.substring(0, h) + n + s.substr(h + OTHERS[i].length); l = s.toLowerCase(); h += n.length; } }
        var at:Number = 0; while ((at = l.indexOf("click", at)) >= 0) {
            var c:String = ""; var b:Number = at; for (i = 0; i < CLICKS.length && c == ""; i++) { var off:Number = CLICKS[i].indexOf("click"); if (at >= off && l.substr(at - off, CLICKS[i].length) == CLICKS[i]) { c = CLICKS[i]; b = at - off; } } var e:Number = b + c.length; var ing:Boolean = c.substr(c.length - 3) == "ing"; var p:String = before(s, b); var q:String = b > 0 ? s.charAt(b - 1) : ""; if (q == " ") q = s.charAt(b - 2);
            var go:Boolean = b == 0 || !letter(q) || p != "" && MAY.indexOf(" " + p + " ") >= 0; var x:String = l.charAt(e + 1); if (c == "left-clicking" && (l.charAt(e) == "," || l.charAt(e) == ".")) { s = s.substring(0, b) + "looking at it" + s.substr(e); l = s.toLowerCase(); at = b + 13; continue; } /* how one aims */ if (l.charAt(e) != " " || !letter(x) && x != "\"" && x != "'" && x != "\u201C" && x != "[" || letter(s.charAt(b - 1)) || !go && !ing) { at += 5; continue; } // followed by what is meant
            var to:String = l.substr(e, 4) == " on " ? " " : l.substr(e, 4) == " to " || l.substr(e, 4) == " in " ? (l.substr(e, 24).indexOf(" them") > 0 ? " them " : " it ") : ""; if (to != "" && l.substr(e, 6) == " to a ") { at += 5; continue; } var r:String = first(s.substr(b, 1), ing ? "choosing" : "choose") + to; s = s.substring(0, b) + r + s.substr(to == " " ? e + 4 : to != "" ? e + 1 : e); l = s.toLowerCase(); at = b + r.length;
        }
        return s;
    }
    static function quoted(s:String):String { for (var p:Number = 6; p < PAIRS.length; p += 2) { if (p == 8) continue; var a:Number = s.indexOf(PAIRS[p]); var e:Number = a < 0 ? -1 : s.indexOf(PAIRS[p + 1], a + 1); if (e > a + 1 && e - a < 32 && key(s.substring(a + 1, e)) == "") return s.substring(a + 1, e); } return ""; } // a name in the hint, such as the emote it asks for
}
