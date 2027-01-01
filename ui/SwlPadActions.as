// What a slot of the hotbar or a button can do, in groups with a sign each, and one sentence for everything. SwlPadCfg.ACTIONS has the keys and their names, this only sorts them; what is in no group turns up under "More".
import com.GameInterface.LoreBase;
class SwlPadActions {
    // name, sign (SwlPadSign), and its actions, or what is looked up when the list opens: "bag", "quest", "sets" (saved builds), or a page of the mounts window
    static var GROUPS:Array = [
        ["Abilities", "abilities", ["Q", "MOUSE1", "1", "MOUSE2", "2", "E", "Z", "C", "SHIFT+R"]], ["Potion, quick items", "flask", ["TAB", "SHIFT+1", "SHIFT+2", "SHIFT+3"]],
        ["From your bags", "bags", "bag"], ["Mission items", "quests", "quest"], ["Mounts", "horseshoe", 0], ["Pets", "paw", 1], ["Emotes", "smile", 2], ["Builds", "character", "sets"],
        ["Targets and group", "target", ["TARGETNEXT", "TARGETPREV", "TARGETBACK", "TARGETMENU", "PARTYNEXT", "PARTYPREV", "PLAYERNEXT", "PLAYERPREV"]], ["Moving, camera", "move", ["F", "SPACE", "SHIFT", "X", "MOUSE3", "CTRL", "ALT", "ESC", "WHEELUP", "WHEELDOWN", "V"]],
        ["Our windows", "window", ["MAINMENU", "BAGS", "GEAR", "SKILLS", "QUESTS", "TRACKER", "MAPWINDOW", "TELEPORT", "RECALL", "PETS", "CHAT", "WRITE", "FOCUS"]], ["Game's windows", "lines", ["I", "N", "J", "M", "L", "Y", "H", "P", "SHIFT+V", "SHIFT+I", "SHIFT+J", "SHIFT+F", "SHIFT+G", "SHIFT+P", "O", "SHIFT+T", "B"]], ["Pages, commands", "hotbar", ["PAGE1", "PAGE2", "PAGE3", "PAGE4", "CMDSPRINT", "CMDFOLLOW", "FOLLOW", "CMDMARK", "CMDPERF", "CMDCOST"]]];
    static var MOST:Number = 14; // groups, with "More"
    static var ABOUT:Object = say([
        "MAINMENU", "The menu with everything in it, as on Options.", "BAGS", "What you carry.", "GEAR", "Your equipment, your stats and your builds.", "SKILLS", "Learn abilities and passives, and choose the ones you use.", "QUESTS", "What you are doing, what is paused and what you have finished.", "TRACKER", "Goes into the quest list at the right edge of the screen.", "MAPWINDOW", "The small map. You can walk on while it is open.", "TELEPORT", "Travel to a place you have already found.", "RECALL", "Teleports you to Agartha at once.", "PETS", "The window with your mounts, pets and emotes.", "CHAT", "Read back in the chat and answer.", "WRITE", "Opens the line for writing in the chat.", "FOCUS", "Goes from one part of the screen to the next: quest list, effects, chat, minimap.",
        "F", "Talk, open, pick up: whatever is in front of you.", "SPACE", "Jump.", "SHIFT", "A quick roll out of danger.", "X", "Run faster, or get on your mount.", "MOUSE3", "You keep running until you stop it.", "CTRL", "Aims at an enemy for you.", "ALT", "Changes between aiming and the mouse pointer.", "ESC", "Closes or cancels something. If there is nothing to close, the game's menu.", "WHEELUP", "The camera comes closer.", "WHEELDOWN", "The camera goes further away.", "V", "Looks at your character from the front.",
        "TARGETNEXT", "Chooses the next enemy to the right.", "TARGETPREV", "Chooses the next enemy to the left.", "TARGETBACK", "You have no target any more.", "TARGETMENU", "What you can do with the one you have chosen. With nobody chosen it opens the map.", "PARTYNEXT", "Chooses you, then one member of your group after the other.", "PARTYPREV", "The same, the other way round.", "PLAYERNEXT", "Chooses the next player to the right.", "PLAYERPREV", "Chooses the next player to the left.", "FOLLOW", "Walks after the one you have chosen, a member of your group near you. Any button, a fight or a window ends it. Needs the addon Follow.", "CMDFOLLOW", "Walks after the friend you have chosen, or the nearest of your group. Any button, a fight or a window ends it. Needs the addon Follow.", "CMDSPRINT", "You sprint by yourself once you have run for a moment, outside fights. Lit while it is on. Off, it leaves the sprint as it is.", "CMDMARK", "For a hitch you have just felt, or something far too big on the screen: notes the time and all sizes, so that it can be found later. As /perf mark.", "CMDPERF", "Writes into the chat how the game runs. As /perf.", "CMDCOST", "Measures for five minutes what each part of our interface costs, then writes it into the chat. As /pad cost 300.",
        "Z", "Your strongest ability. Menu > Abilities is where you choose it.", "C", "Uses the gadget you wear. Menu > Character is where you choose it.", "SHIFT+R", "Your two weapons change places.", "TAB", "Drinks one of your potions. The number on the slot says how many you have left.", "I", "The game's own window, for the pointer."]);
    static function say(a:Array):Object { var o:Object = {}; for (var i:Number = 0; i < a.length; i += 2) o[a[i]] = a[i + 1]; return o; }
    static function in_(key:String, a:Object):Boolean { for (var i:Number = 0; i < a.length; i++) if (a[i] == key) return true; return false; }

    // ---- the list ----
    static function groups(host:SwlPadBar):Array { // [{name, sign, count, grid, items:[{id (= act), act, name, icon, coins (where it already is), left}]}], only those with something in them
        host.scanBag(); var at:Object = places(); var o:Array = []; var used:Object = {NONE:true}; for (var g:Number = 0; g < GROUPS.length; g++) {
            var G:Array = GROUPS[g]; var a:Array = []; if (G[2] instanceof Array) { for (var i:Number = 0; i < G[2].length; i++) { var k:String = G[2][i]; if (SwlPadCfg.action(k) != undefined) { a.push(item(host, k, at)); used[k] = true; } } }
            else if (G[2] == "sets") { a = SwlPadSetKey.list(); for (var b:Number = 0; b < a.length; b++) { a[b].id = a[b].act; a[b].coins = at["a" + a[b].act]; } } else if (typeof(G[2]) == "string") a = things(host, G[2] == "quest", at); else a = tags(Number(G[2]), host, at); if (a.length) o.push({name:G[0], sign:G[1], count:a.length, items:a, grid:G[2] == "bag" || G[2] == "quest"}); }
        var rest:Array = []; for (var r:Number = 0; r < SwlPadCfg.ACTIONS.length; r++) if (used[SwlPadCfg.ACTIONS[r][0]] != true) rest.push(item(host, SwlPadCfg.ACTIONS[r][0], at)); if (rest.length) o.push({name:"More", sign:"dots", count:rest.length, items:rest}); return o;
    }
    static function item(host:SwlPadBar, k:String, at:Object):Object { var d:Object = host.describe(k); return {id:k, act:k, name:name(host, k), icon:SwlPadBar.path(host.look(d).icon), coins:at["a" + k]}; }
    static function things(host:SwlPadBar, mission:Boolean, at:Object):Array { // one of each kind that the game lets on its own bar
        var a:Array = []; for (var k:String in host.items) { var e:Object = host.items[k]; if ((e.inv == host.quest) != mission) continue; a.push({id:"ITEM" + e.id, act:"ITEM" + e.id, name:e.item.m_Name, icon:SwlPadBar.path(e.item.m_Icon), it:e.item, left:e.count, coins:at["aITEM" + e.id]}); } a.sortOn("name"); return a;
    }
    static function tags(t:Number, host:SwlPadBar, at:Object):Array { // only what is yours; favourites first, as in their own window
        var a:Array = SwlPadPets.gather(t); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (!a[i].locked) o.push({id:"TAG" + a[i].id, act:"TAG" + a[i].id, name:a[i].name, icon:SwlPadBar.path(SwlPadPets.pictures(a[i].id)), coins:at["aTAG" + a[i].id]});
        if (t != SwlPadPets.EMOTES && o.length > 1) o.unshift({id:"TAG" + (t + 1), act:"TAG" + (t + 1), name:SwlPadPets.title(t + 1), coins:at["aTAG" + (t + 1)]}); return o;
    }

    // ---- words ----
    static function name(host:SwlPadBar, k:String):String { // as title() of the bar, but a place with nothing in it says so
        var d:Object = host.describe(k); var s:String = host.title(k); if (d.kind != "spell" && d.kind != "pocket" && d.kind != "gadget") return s; var n:String = host.look(d).name; return n == undefined || n == "" ? s + ": empty" : s;
    }
    static function buttons(i:Number):String { return (i < 8 ? "L2" : "R2") + " + " + SwlPadMenu.FACES[i % 8]; }
    static function hold(i:Number):String { return "Hold " + (i < 8 ? "L2" : "R2") + " and press " + SwlPadMenu.FACES[i % 8] + ":"; } // the colon makes a picture of the shapes too, see SwlPadHint
    static function places():Object { // where each thing is on the hotbar: the first place
        var o:Object = {}; for (var p:Number = 0; p < 4; p++) for (var i:Number = 0; i < 16; i++) { var k:String = "a" + SwlPadCfg.slot(i, p); if (o[k] == undefined) o[k] = buttons(i) + (p ? ", page " + (p + 1) : ""); } return o;
    }
    static function about(host:SwlPadBar, k:String):String { // one sentence: what it does
        var d:Object = host.describe(k); if (d.kind == "empty") return "Nothing yet. The buttons do nothing here.";
        if (d.kind == "pocket") { var n:Number = Number(k.charAt(6)); return SwlPadQuick.at(n - 1) == undefined ? "It uses whatever you put in the game's quick item " + n + ". Nothing is there yet. To fill it: in your bags, choose something and press Square: then \"Quick item...\"." : "It uses whatever is in the game's quick item " + n + ". To change it: in your bags, choose something and press Square: then \"Quick item...\"."; }
        if (d.kind == "spell" && ABOUT[k] == undefined) return "Place " + (d.pos - host.spellBase + 1) + " of your ability bar. Menu > Abilities is where you choose what is in it.";
        if (d.kind == "item") { var e:Object = host.items["i" + d.id]; return e == undefined ? "You have none of these in your bags now. The slot works again when you do." : "Uses one from your bags. You have " + e.count + "."; }
        if (d.kind == "set") return SwlPadSetKey.about(d.id);
        if (d.kind == "tag") { if (d.id < 3) return d.id == 1 ? "One of your mounts, a different one each time. If you marked favourites, one of those." : "One of your pets, a different one each time. If you marked favourites, one of those."; var t:Number = SwlPadPets.kindOf(d.id); return t == SwlPadPets.MOUNTS ? "Gets on this mount, or off it." : t == SwlPadPets.PETS ? "Calls this pet, or sends it away." : "Your character does this."; }
        if (k.substr(0, 4) == "PAGE") return "Shows page " + k.charAt(4) + " of the hotbar. R1 and " + SwlPadHint.word("shape") + " does the same."; if (in_(k, GROUPS[11][2])) return "The game's own window, for the pointer, unless ours takes its place (see Settings)."; return ABOUT[k] == undefined ? "" : ABOUT[k];
    }
}
