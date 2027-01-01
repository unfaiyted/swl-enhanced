// Writing in the chat with the controller: a keyboard on the screen. The finished line goes into the game's own chat input, and one tap of Enter sends it.
class SwlPadWrite {
    static var W:Number = 560; static var H:Number = 342; static var COLS:Number = 10; static var K:Number = 48;
    static var KEYS:Array = ["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.?"]; static var SIGNS:Array = ["!@#$%&*()-", "+=/\\:;\"<>_", "[]{}~^|`  ", "          "];
    static var LAST:Array = [["Shift", 2], ["Signs", 2], ["Space", 2], ["Delete", 2], ["Send", 2]]; // bottom row: caption, width in keys
    static var WAYS:Array = [["Say", "SayCommand_Name"], ["Group", "GroupCommand_Name"], ["Raid", "RaidCommand_Name"], ["Cabal", "GuildSayCommand_Name"], ["Shout", "ShoutCommand_Name"], ["Reply", "ReplyCommand_Name"], ["Whisper", "TellCommand_Name"], ["Command", ""]]; // name, the game's word for the command
    static var PHRASES:Array = ["Hello!", "Thank you!", "Ready!", "One moment, please.", "Can we group up?", "Well done!", "Sorry!", "Goodbye!"]; static var MAX:Number = 200;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var text:String; var goes:SwlPadTo; var row:Number; var col:Number; var upper:Boolean; var signs:Boolean; var phrase:Number; var added:String; var keys:Array; var low:Array; var line:TextField; var to:TextField; var help:SwlPadHint; var help2:SwlPadHint; var goal:Object; var kept:String; // goal: another window asks for a few words instead of a chat line
    function SwlPadWrite(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; text = ""; row = 1; col = 0; upper = false; signs = false; phrase = -1; keys = []; low = []; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; SwlPadArt.panel(mc, W, H, "Chat"); SwlPadArt.key(mc, "from", 205, 11, "L1"); SwlPadArt.key(mc, "next", W - 51, 11, "R1"); to = SwlPadArt.text(mc, "to", 238, 14, W - 290, 14, "center", true, SwlPadArt.TEXT);
        SwlPadArt.box(mc, 40, 46, W - 84, 30, 3, SwlPadArt.GROUND, 60); SwlPadArt.ring(mc, 40.5, 46.5, W - 85, 29, 3, 1, SwlPadArt.LINE, 26); line = SwlPadArt.text(mc, "line", 46, 50, W - 92, 14, "left", false, SwlPadArt.TEXT);
        for (var r:Number = 0; r < 4; r++) for (var c:Number = 0; c < COLS; c++) keys.push(key("k" + r + "_" + c, 40 + c * K, 86 + r * 40, K - 4));
        for (var i:Number = 0; i < LAST.length; i++) low.push(key("low" + i, 40 + i * 2 * K, 86 + 160, K * 2 - 4)); help = new SwlPadHint(mc, "help", 10, H - 48, W - 20, 13, "center", false, SwlPadArt.SOFT); help2 = new SwlPadHint(mc, "help2", 10, H - 28, W - 20, 13, "center", false, SwlPadArt.SOFT);
    }
    function key(n:String, x:Number, y:Number, w:Number):Object { var m:MovieClip = SwlPadArt.clip(mc, n); m._x = x; m._y = y; SwlPadArt.plate(m, 0, 0, w, 36, 3, 100); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, w, 36, 100); return {hot:hot, t:SwlPadArt.text(m, "t", 0, 7, w, 14, "center", true, SwlPadArt.TEXT)}; }
    function ask(title:String, verb:String, start:String, most:Number, back:Number, done:Function, me:Object, stay:Boolean):Void { kept = text; text = start; goal = {title:title, verb:verb, most:most, back:back, done:done, me:me, stay:stay == true}; if (start != "" && !isNaN(Number(start))) row = col = 0; host.showScreen(14); } // Circle leaves without an answer; with stay it goes back to the window that asked, whose "home" says that it is not opened anew
    function deep():Boolean { return open && goal.stay == true; }
    function back():Void { var g:Object = goal; g.me.home = true; host.showScreen(g.back); }
    function drop():Void { if (goal != undefined) { text = kept; goal = undefined; } } // kept while the game asks something in between
    function show(v:Boolean):Void { if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; if (!v && host.next != 10) drop(); if (v) { begin(); added = undefined; SwlPadArt.place(mc, W, H); redraw(); } } // an unfinished line stays for next time
    static function word(token:String):String { var s = _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", token); return s == undefined || s == "" || String(s).indexOf(" ") >= 0 ? undefined : String(s); }
    function whom():String { var t = host.target.current(); return SwlPadTarget.real(t) && t.IsPlayer() && !t.Equal(host.me) && SwlPadTarget.named(t) != "" ? SwlPadTarget.named(t) : undefined; }
    function begin():Void { if (goes == undefined || (text == "" && goal == undefined)) goes = SwlPadTo.fresh(host); } // a new line goes where the last choice says. One that was begun keeps its own
    function again(s:String, d:SwlPadTo):Void { if (goal != undefined) { if (kept != "") return; kept = s; } else { if (text != "") return; text = s; } goes = d; redraw(); } // it was not sent
    function send():Void { if (goal != undefined) { var g:Object = goal; var words:String = text; if (g.stay) g.me.home = true; host.showScreen(g.back); g.done.call(g.me, words); return; } if (text == "") return; var s:String = text; var plain:Boolean = s.charAt(0) != "/"; if (plain && !goes.check()) return; SwlPadBar.say("chat: sent " + s.length + " letters by " + (plain ? WAYS[goes.way][0] : "Command")); text = ""; host.showScreen(0); SwlPadCfg.tap("NONE"); host.log.post.send(s, plain ? goes.copy() : undefined, undefined, SwlPadSend.PAD); }
    function type(s:String):Void { if (!open) begin(); if (text.length + s.length <= (goal != undefined ? goal.most : MAX)) text += s; }
    function choose(d:Number):Void { goes.choose(d); }
    function press(b:Number):Void {
        if (b == SwlPadMenu.UP) move(-1); else if (b == SwlPadMenu.DOWN) move(1); else if (b == SwlPadMenu.LEFT) side(-1); else if (b == SwlPadMenu.RIGHT) side(1);
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { if (goal == undefined) choose(b == SwlPadMenu.L1 ? -1 : 1); } else if (b == SwlPadMenu.SQUARE) text = text.substr(0, text.length - 1); else if (b == SwlPadMenu.TRIANGLE) type(" "); else if (b == 16) upper = !upper; else if (b == 17) { send(); if (!open) return; }
        else if (b == 6) { if (goal == undefined) ready(); redraw(); return; }
        else if (b == SwlPadMenu.CROSS) { if (row < 4) { var s:String = letter(row, col); if (s != " ") type(s); upper = false; } else if (col < 2) upper = !upper; else if (col < 4) signs = !signs; else if (col < 6) type(" "); else if (col < 8) text = text.substr(0, text.length - 1); else { send(); if (!open) return; } }
        added = undefined; redraw();
    }
    function ready():Void { // a ready-made line goes behind what is there; pressed again at once, the next one takes its place
        if (added != undefined) text = added; else added = text; phrase = (phrase + 1) % PHRASES.length; type((text == "" || text.charAt(text.length - 1) == " " ? "" : " ") + PHRASES[phrase]);
    }
    function move(d:Number):Void { row = (row + d + 5) % 5; }
    function side(d:Number):Void { if (row == 4) col = (Math.floor(col / 2) * 2 + d * 2 + COLS) % COLS; else col = (col + d + COLS) % COLS; }
    function letter(r:Number, c:Number):String { var s:String = (signs ? SIGNS : KEYS)[r].charAt(c); return upper ? s.toUpperCase() : s; }
    function redraw():Void {
        if (!open) return; var lost:Boolean = goal == undefined && text.charAt(0) != "/" && !goes.check(); to.textColor = lost ? SwlPadTo.WARN : SwlPadLog.tone(goes.way); SwlPadArt.label(to, goal != undefined ? "" : text.charAt(0) == "/" ? "Command" : goes.label()); mc["head"].text = goal != undefined ? goal.title : "Chat"; mc["from"]._visible = mc["next"]._visible = goal == undefined; var verb:String = goal != undefined ? goal.verb : "Send"; help.text = "Cross: type     Square: delete     Triangle: space     L2: shift     R2: " + verb.toLowerCase(); help2.text = goal != undefined ? "Circle: back" : lost ? goes.lost + (text == "" ? "" : " Nothing is sent.") + "     L1 / R1: choose where it goes" : host.help(["L3: ready-made lines"]); var s:String = text; line.text = s + "_"; while (line.textWidth > W - 110 && s.length) { s = s.substr(1); line.text = "..." + s + "_"; }
        for (var i:Number = 0; i < 40; i++) { var r:Number = Math.floor(i / COLS); keys[i].t.text = letter(r, i % COLS); keys[i].hot._visible = r == row && i % COLS == col; }
        for (var j:Number = 0; j < 5; j++) { low[j].t.text = j == 4 ? verb : j == 0 && upper ? "Shift: on" : j == 1 && signs ? "Letters" : LAST[j][0]; low[j].hot._visible = row == 4 && Math.floor(col / 2) == j; }
    }
    function frame():Void {}
}
