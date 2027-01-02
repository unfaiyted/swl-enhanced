// What you own besides things: every currency of the game's own wallet, with the most the game lets you keep of it where it tells one, and the keys for dungeons, scenarios and lairs. Only to look at; R3 opens the game's window.
// Everything is asked when it opens, and while it is open the client says what has changed. Closed it listens to nothing.
import com.GameInterface.Game.Character;
class SwlPadWallet {
    static var ME:Number = 36; static var W:Number = 480; static var H:Number = 470; static var ROWS:Number = 11; static var NEAR:Number = .9; // from here on a currency is called nearly full
    static var ALL:Array = ["Cash", "Premium_Token", "Gold_Bullion_Token", "CashShop_Token", "Agent_Bux", "DLC_Token"]; // as the game's wallet has them (GUI.Wallet.WalletWindow); then the keys
    static var KEYS:Array = ["Dungeon", "Scenario", "Lair"]; static var BOXES:Array = ["Lockbox_Key", "Epic_Lockbox_Key"]; static var TIMES:Array = ["Apocalypse_Token", "GoldenWeek_Token"]; // the last ones belong to events: only if you have some
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var list:SwlPadList; var help:SwlPadHint; var says:SwlPadHint; var heard:Object; var due:Boolean;
    function SwlPadWallet(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = due = false; mc._visible = false; }
    static function add(b:SwlPadBar):Void { SwlPadDiagram.add(b); SwlPadWelcome.add(b); b.screens[ME] = new SwlPadWallet(b.root.createEmptyMovieClip("wallet", 50), b); }
    var made:Boolean; function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, "Currencies"); list = new SwlPadList(mc, "list", host, 20, 50, W - 48, ROWS, 30, 170, 15); SwlPadArt.rule(mc, 20, H - 76, W - 40, 1, 55);
        says = new SwlPadHint(mc, "says", 14, H - 66, W - 28, 14, "center", false, SwlPadArt.SOFT); help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function stop():Void { hear(false); }
    function hear(v:Boolean):Void {
        if (v == (heard != undefined)) return; var c:Object = v ? host.character : heard; heard = v ? c : undefined; if (v) { c.SignalTokenAmountChanged.Connect(changed, this); Character["SignalReloadTokens"].Connect(changed, this); } else { c.SignalTokenAmountChanged.Disconnect(changed, this); Character["SignalReloadTokens"].Disconnect(changed, this); }
    }
    function changed():Void { due = true; } // many at once are one look

    // ---- what there is ----
    static function amount(c:Object, id:Number):Number { var n:Number = Number(c.GetTokens(id)); return n > 0 ? n : 0; }
    static function most(c:Object, id:Number):Number { // 0: the game tells none
        var n:String = c.GetTokenCapTweakName(id); if (n == undefined || n == "") return 0; var v:Number = Number(SwlPadCfg.lib("Utils", "GetGameTweak").GetGameTweak(n)); return v > 0 ? v : 0;
    }
    static function row(c:Object, id:Number, cap:Number):Object {
        var n:Number = amount(c, id); var full:Boolean = cap > 0 && n >= cap; var near:Boolean = cap > 0 && !full && n >= cap * NEAR; return {id:id, name:SwlPadIcon.coinName(id), pic:"T" + id, value:SwlPadQuestData.number(n) + (cap > 0 ? " of " + SwlPadQuestData.number(cap) : ""), vcolour:full ? SwlPadArt.BAD : n ? SwlPadArt.COIN : SwlPadArt.FAINT, full:full, near:near, cap:cap};
    }
    static function rows(c:Object):Array {
        var T:Object = _global.Enums.Token; var o:Array = []; var got:Object = {}; var i:Number; var id:Number; for (i = 0; i < ALL.length; i++) { id = T["e_" + ALL[i]]; if (id == undefined || got["t" + id]) continue; got["t" + id] = true; o.push(row(c, id, most(c, id))); }
        for (i = 0; i < KEYS.length; i++) { var k:Object = SwlPadGroupData.keys(KEYS[i]); if (k != undefined) o.push(row(c, k.coin, k.most)); } for (i = 0; i < BOXES.length; i++) { id = T["e_" + BOXES[i]]; if (id != undefined) o.push(row(c, id, most(c, id))); }
        for (i = 0; i < TIMES.length; i++) { id = T["e_" + TIMES[i]]; if (id != undefined && amount(c, id) > 0) o.push(row(c, id, most(c, id))); } return o;
    }

    // ---- the window ----
    function show(v:Boolean):Void { if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; hear(v); due = false; if (v) { SwlPadArt.place(mc, W, H); list.sel = list.top = 0; look(); } }
    function look():Void { list.set(rows(host.character)); redraw(); }
    function press(b:Number):Void { if (b == 7) { SwlPadDailyGame.theirs("wallet_window"); host.showScreen(0); SwlPadCfg.tap("NONE"); return; } if (list.move(b)) redraw(); }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); } function redraw():Void { if (!made) return; var e:Object = list.current(); says.text = e == undefined ? "" : e.full ? "Full. The game gives you no more of it: spend some." : e.near ? "Nearly full: spend some soon." : e.cap > 0 ? "You can keep " + SwlPadQuestData.number(e.cap) + "." : "The game tells no limit for it."; help.text = host.help(["R3: the game's window"]); }
    function frame():Void { if (due) { due = false; look(); } }
}
