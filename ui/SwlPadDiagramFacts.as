// What every button does now, for the picture of the controller (SwlPadDiagram): read from the player's settings and hotbar when it is shown, never a fixed list. Only the buttons in our own windows are always the same.
// A button is called as in swlpad.ini (LT is L2, Back is Create, Start is Options); SIGNS has the picture of each.
class SwlPadDiagramFacts {
    static var PLAY:Number = 0; static var LEFT:Number = 1; static var RIGHT:Number = 2; static var CREATE:Number = 3; static var OPTIONS:Number = 4; static var TOUCH:Number = 5; static var MENUS:Number = 6; static var POINTER:Number = 7; // what is shown
    static var TABS:Array = ["In play", "Hold L2", "Hold R2", "Hold {Create}", "Hold Options", "Hold Touchpad", "In menus", "With a pointer"];
    static var SAYS:Array = ["", "", "", "", "", "Press it and keep it down", "In our windows, always the same", "While the game shows its pointer"];
    static var SIGNS:Object = {LT:"L2", LB:"L1", Back:"Create", DpadUp:"D-pad up", DpadRight:"D-pad right", DpadDown:"D-pad down", DpadLeft:"D-pad left", L3:"Left stick", R3:"Right stick", RT:"R2", RB:"R1", Start:"Options", Y:"Triangle", B:"Circle", A:"Cross", X:"Square", Touch:"Touchpad"};
    // From the top down at the left and at the right, for each shape, so that no two lines cross
    static var ORDER:Array = [[["LT", "LB", "Touch", "Back", "DpadUp", "DpadLeft", "DpadDown", "DpadRight", "L3"], ["RT", "RB", "Start", "Y", "B", "X", "A", "R3"]],
        [["LT", "LB", "Back", "L3", "DpadUp", "DpadLeft", "DpadDown", "DpadRight"], ["RT", "RB", "Start", "Y", "B", "X", "A", "R3"]], [["LT", "LB", "Back", "DpadUp", "DpadLeft", "DpadDown", "DpadRight", "L3"], ["RT", "RB", "Start", "Y", "B", "X", "A", "R3"]]];
    static var WORDS:Object = {MENU:"Settings", OVERLAY:"Test of the controller", ENTER:"The game's own chat"}; // what can stand in the file, and is in no list of ours
    static var HOLDS:Array = ["", "", "", "HoldBack", "HoldStart", "HoldTouch"];

    static function views(shape:Number):Array { var o:Array = [PLAY, LEFT, RIGHT]; for (var v:Number = CREATE; v <= TOUCH; v++) if ((v != TOUCH || shape == SwlPadDiagramArt.PS) && any(HOLDS[v])) o.push(v); o.push(MENUS); if (SwlPadCfg.num("Settings.PointerMode") != 0) o.push(POINTER); return o; }
    static function any(sec:String):Boolean { for (var b:String in SIGNS) if (set(sec + "." + b) || set(sec + "." + b + ".hold")) return true; return false; }
    static function set(key:String):Boolean { var v:String = SwlPadCfg.values[key]; return v != undefined && v != "" && v.toUpperCase() != "NONE"; }
    static function of(key:String):String { return SwlPadCfg.str(key).toUpperCase(); }

    // {left, right}: entries {id, sign, name, more, about, key: the setting behind it, slot, icon}
    static function all(host:SwlPadBar, view:Number, shape:Number, page:Number):Object {
        var o:Array = [[], []]; for (var s:Number = 0; s < 2; s++) for (var i:Number = 0; i < ORDER[shape][s].length; i++) { var b:String = ORDER[shape][s][i]; var e:Object = view == PLAY ? play(host, b, shape) : view == LEFT || view == RIGHT ? slot(host, b, view == RIGHT ? 8 : 0, page) : view == MENUS ? menu(b) : view == POINTER ? pointer(host, b) : held(host, HOLDS[view], b); if (e == undefined) continue; e.id = b; e.sign = "{" + SIGNS[b] + "}"; if (e.more == undefined) e.more = ""; o[s].push(e); } return {left:o[0], right:o[1]};
    }
    static function name(host:SwlPadBar, k:String):String { return WORDS[k] != undefined ? WORDS[k] : SwlPadActions.name(host, k); }
    static function about(host:SwlPadBar, k:String):String { var s:String = SwlPadActions.about(host, k); return s != "" ? s : WORDS[k] != undefined ? "" : SwlPadCfg.action(k) == undefined ? "Presses this key of the keyboard, whatever the game does with it." : ""; }
    static function where(b:String):String { // the section that counts in play: that for choosing targets comes before the other
        return SwlPadCfg.num("Settings.TabTarget") != 0 && (of("TabTarget." + b) != "" || set("TabTarget." + b + ".hold")) ? "TabTarget." : "Buttons.";
    }
    static function editable(key:String):Boolean { var A:Array = SwlPadCfg.BUTTONS.concat(SwlPadCfg.TARGET); for (var i:Number = 0; i < A.length; i++) if (A[i][1] == key) return true; return false; }
    static function bound(host:SwlPadBar, key:String):Object { // one button of one section
        var v:String = of(key); var e:Object = {name:v == "" || v == "NONE" ? "Nothing" : name(host, v), about:v == "" || v == "NONE" ? "Nothing yet." : about(host, v), key:editable(key) ? key : undefined, none:v == "" || v == "NONE"};
        if (set(key + ".hold")) { var h:String = of(key + ".hold"); e.held = name(host, h); e.more = "held: " + e.held; e.about += "  Held: " + about(host, h); } return e;
    }
    static function play(host:SwlPadBar, b:String, shape:Number):Object {
        if (b == "LT" || b == "RT") return {name:b == "LT" ? "Hotbar, left half" : "Hotbar, right half", more:"hold it", slot:b == "LT" ? 0 : 8, about:"Hold it: then the D-pad and the four buttons at the right use what is on that half of the hotbar. Hold it now and you see what that is."};
        var e:Object; if (b == "Back" && !set("Buttons.Back")) { e = bound(host, where("Touch") + "Touch"); if (e.none || of("Buttons.Back") == "NONE") { e.name = "Nothing alone"; e.about = ""; } } else e = bound(host, where(b) + b);
        if (b == "Back" || b == "Start" || b == "Touch") { var v:Number = b == "Back" ? CREATE : b == "Start" ? OPTIONS : TOUCH; if (any(HOLDS[v])) { e.more = "hold it: more buttons"; e.about += "  While you hold it, the other buttons do something else: L1 / R1 show it."; } return e; }
        if (b == "L3" || b == "R3") { var n:String = e.name; e.more = b + " " + n + (e.held != undefined ? ", held: " + e.held : ""); e.about = b == "L3" ? "The stick walks. Pressed: " + e.about : "The stick turns the camera. Pressed: " + e.about; e.name = b == "L3" ? "Walk" : "Look around"; return e; }
        if (b == "LB") { var a:Array = []; if (SwlPadCfg.num("Settings.AutoRun") != 0) { a.push("+ {Left stick} run on"); e.about += "  Hold it and push the left stick: you keep running that way."; } if (SwlPadCfg.num("Settings.ZoomStick") != 0) { a.push("+ {Right stick} zoom"); e.about += "  Hold it and move the right stick up or down: the camera comes closer or goes away."; } if (a.length) e.more = a.join("   "); return e; }
        if (b == "RB" && SwlPadCfg.num("Settings.BarPages") != 0) { if (SwlPadCfg.num("Settings.DodgeTwice") != 0 && !e.none) e.name += ": two taps"; e.more = "+ {Triangle} {Circle} {Cross} {Square} page"; e.about += "  Hold it and press {Triangle} {Circle} {Cross} {Square} for page 1, 2, 3 or 4 of the hotbar."; } return e;
    }
    static function slot(host:SwlPadBar, b:String, from:Number, page:Number):Object {
        for (var i:Number = 0; i < 8; i++) if (SwlPadCfg.SLOTS[i] == b) { var k:String = SwlPadCfg.slot(from + i, page); var n:String = k == "NONE" ? "Empty" : SwlPadActions.name(host, k); var c:Number = n.indexOf(": "); return {name:c < 0 ? n : n.substr(0, c), more:c < 0 ? "" : n.substr(c + 2), full:n, two:true, about:SwlPadActions.about(host, k), slot:from + i, icon:SwlPadBar.path(host.look(host.describe(k)).icon), none:k == "NONE"}; } return undefined;
    }
    static function held(host:SwlPadBar, sec:String, b:String):Object { var key:String = sec + "." + b; if (!set(key) && !set(key + ".hold")) return undefined; var e:Object = bound(host, key); if (b == "L3" || b == "R3") e.more = b + (e.more == undefined || e.more == "" ? " pressed" : " " + e.more); e.about += "  This one is set in the file swlpad.ini, under [" + sec + "]."; return e; }
    static function pointer(host:SwlPadBar, b:String):Object {
        if (b == "L3") return {name:"Moves the pointer", about:"The left stick moves the game's pointer. How fast is in the settings of the controller."}; if (b == "R3") return {name:"Moves it slowly", about:"For small things: the right stick moves the pointer a little at a time."};
        var k:String = of("Cursor." + b); var N:Object = {MOUSE1:"Click", MOUSE2:"Right click", WHEELUP:"Scroll up", WHEELDOWN:"Scroll down", ESC:"Close"}; if (k == "" || k == "NONE") return undefined; return {name:N[k] == undefined ? name(host, k) : N[k], about:N[k] == undefined ? about(host, k) : "While the game shows its pointer: as the mouse or the keyboard does it. This is set in the file swlpad.ini, under [Cursor]."};
    }
    static var MENU:Object = {A:["Choose, open", "The main thing that can be done here. Whatever costs something asks first."], B:["Back, close", "One step back. Held, it closes everything of ours at once."], X:["More, or no", "A small menu for what is chosen, or \"no\" to a question."], Y:["Something extra", "A setting back to its default, sorting, and so on. The line at the bottom of each window says what."],
        LB:["Tab to the left", ""], RB:["Tab to the right", ""], LT:["A page up", "In long lists. Some windows use it for something else, and say so."], RT:["A page down", "In long lists. Some windows use it for something else, and say so."], DpadUp:["Up", "Goes up in a list. Hold it to go on."], DpadDown:["Down", "Goes down in a list. Hold it to go on."], DpadLeft:["Left", "Goes to the left, or makes a setting smaller."], DpadRight:["Right", "Goes to the right, or makes a setting larger."],
        L3:["Like the D-pad", "The left stick goes through lists as the D-pad does."], R3:["Long texts", "Moves a long text up and down. Pressed, it opens the game's own window, where there is one."], Start:["Close everything", "Closes all of our windows at once, always."], Touch:["Next part of the screen", "From the quest list on to the chat, the minimap and out again."], Back:["Next part of the screen", "From the quest list on to the chat, the minimap and out again."]};
    static function menu(b:String):Object { var a:Array = MENU[b]; return {name:a[0], about:a[1] == "" ? "This is the same in all of our windows." : a[1], more:b == "B" ? "held: close everything" : b == "R3" ? "R3 the game's own window" : ""}; }
}
