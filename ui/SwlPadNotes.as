// The small signs the game puts on the screen when something waits for you: the envelope and what stands above it, the signs for being in a queue, and the letter in the top bar, or ours while that is hidden (SwlPadMail). A stop of the touchpad while there is one. See docs/hud.md.
// Cross does what a click on the sign does, by asking the sign itself, or opens our own window where we have one. Which signs are there is read from the game's clips, so one that the game takes away is gone here too.
import com.GameInterface.DistributedValue;
class SwlPadNotes {
    static var SCREEN:Number = 76; static var W:Number = 380; static var H:Number = 56; // like the effects: only the UI knows this number
    static var NAMES:Array = [["m_PetitionIcon", "An answer from customer support"], ["m_ClaimIcon", "Items to claim"], ["m_PvPSpoilsIcon", "Rewards from PvP"], ["m_BrokenItemsIcon", "Broken equipment"], ["m_BreakingItemsIcon", "Equipment that is about to break"], ["m_AuxiliaryIcon", "Something new in your abilities"], ["m_PetIcon", "A new pet"], ["m_MountIcon", "A new mount"], ["m_TeleportIcon", "A new place to teleport to"], ["m_ChallengeIcon", "A finished challenge"], ["m_AchievementIcon", "A new achievement"], ["m_LoreIcon", "New lore"], ["m_LoreFilthIcon", "New lore"]];
    static var QUEUES:Array = [["m_GroupFinderIcon", "You are in the queue of the group finder"], ["m_LFGIcon", "You are looking for a group"], ["m_PvPIcon", "You are in a queue for PvP"]];
    var host:SwlPadBar; var mc:MovieClip; var pill:MovieClip; var pick:MovieClip; var name:TextField; var help:SwlPadHint; var open:Boolean; var list:Array; var sel:Number;
    function SwlPadNotes(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; list = []; sel = 0; pick = SwlPadArt.clip(mc, "pick"); pick._visible = false; pill = SwlPadArt.clip(mc, "pill"); pill._visible = false; SwlPadArt.glass(pill, 0, 0, W, H, 6, 97);
        name = SwlPadArt.text(pill, "name", 10, 4, W - 20, 15, "center", true, SwlPadArt.TEXT); help = new SwlPadHint(pill, "help", 10, 29, W - 20, 13, "center", false, SwlPadArt.SOFT); SwlPadRota.add(b, "notes", this, false, "inside");
    }

    // ---- what is there ----
    static function up(c:MovieClip):Boolean { return c != undefined && c._parent != undefined && c._visible; }
    static function badge(c:MovieClip):Number { var n:Number = Number(c["m_Badge"].m_Charge); return n > 1 ? n : 0; }
    static function gather():Array { // {key, name, clip, kind, post}. From the lowest up, as the game stacks them
        var o:Array = []; var w:MovieClip = SwlPadPlaces.module("AnimaWheelLink"); var i:Number;
        if (up(w) && w["m_EditModeMask"]._visible != true) { // while the signs are being moved the game shows one that means nothing
            if (up(w["m_SMSIcon"])) { var p:Array = SwlPadPost.list(); for (i = 0; i < p.length; i++) o.push({key:"post" + p[i].id, name:(p[i].from == "" ? "A message for you" : "Message: " + p[i].from) + (p.length > 1 ? "  (" + (i + 1) + " of " + p.length + ")" : ""), clip:w["m_SMSIcon"], kind:"post", post:p[i].id}); if (!p.length) o.push({key:"sms", name:"A message for you", clip:w["m_SMSIcon"], kind:"click"}); }
            for (i = 0; i < NAMES.length; i++) { var c:MovieClip = w[NAMES[i][0]]; if (up(c)) o.push({key:NAMES[i][0], name:NAMES[i][1] + (badge(c) ? ": " + badge(c) : ""), clip:c, kind:"click"}); }
        }
        var s:MovieClip = SwlPadPlaces.module("SignUpNotifications"); if (up(s) && s["m_EditModeMask"]._visible != true) for (i = 0; i < QUEUES.length; i++) if (up(s[QUEUES[i][0]])) o.push({key:QUEUES[i][0], name:QUEUES[i][1], clip:s[QUEUES[i][0]], kind:"queue"});
        var T:Object = _global.com.GameInterface.Tradepost; if (T.HasUnreadMail != undefined && T.HasUnreadMail() == true) { var b:MovieClip = _root["mainmenuwindow"]; o.push({key:"mail", name:"Unread mail", clip:up(b) ? b["m_MailIconContainer"] : SwlPadTop.mail.seen ? SwlPadTop.mail.mc : undefined, kind:"mail"}); }
        return o;
    }
    // A place of the game's settings may lie off the screen: chosen on a larger one, or pushed out with our own layout before it kept them in. Then a sign would wait unseen, so it is shown at the edge. The setting stays, until the player moves it.
    var nextAt:Number;
    function rests():Boolean { return true; }
    function inside():Void {
        if (getTimer() < nextAt || host.screens[13].open) return; nextAt = getTimer() + 2000; var P:Array = ["AnimaWheelLink", "SignUpNotifications"]; var v:Object = Stage["visibleRect"];
        for (var i:Number = 0; i < 2; i++) { var m:MovieClip = SwlPadPlaces.module(P[i]); if (!up(m) || m["m_EditModeMask"]._visible == true) continue; var r:Object = undefined; var N:Array = i ? QUEUES : NAMES.concat([["m_SMSIcon"]]);
            for (var j:Number = 0; j < N.length; j++) { var c:MovieClip = m[N[j][0]]; if (!up(c)) continue; var b:Object = c.getBounds(_root); if (!(b.xMax - b.xMin > 4) || b.xMax - b.xMin > 400) continue; if (r == undefined) r = b; else { r.xMin = Math.min(r.xMin, b.xMin); r.xMax = Math.max(r.xMax, b.xMax); r.yMin = Math.min(r.yMin, b.yMin); r.yMax = Math.max(r.yMax, b.yMax); } }
            if (r == undefined) continue; var dx:Number = edge(r.xMin, r.xMax, v.x, v.x + v.width); var dy:Number = edge(r.yMin, r.yMax, v.y, v.y + v.height); if (dx == 0 && dy == 0) continue; m._x += dx; m._y += dy; SwlPadBar.say("notes: " + P[i] + " was off the screen by " + Math.round(dx) + "," + Math.round(dy) + ", shown at the edge"); }
    }
    static function edge(a:Number, b:Number, low:Number, high:Number):Number { return (a + b) / 2 > high ? high - 8 - b : (a + b) / 2 < low ? low + 8 - a : 0; } // only if more than half of it is out
    function has():Boolean { return gather().length > 0; }

    // ---- choosing ----
    function show(v:Boolean):Void { if (v == open) return; open = v; if (v) { list = gather(); sel = 0; draw(); } pill._visible = pick._visible = v; if (v) mark(); }
    function draw():Void { var e:Object = list[sel]; SwlPadArt.short(name, e.name); help.text = host.help(["Cross: " + (e.kind == "post" ? "read it" : "open"), list.length > 1 ? "D-pad: the next one" : ""]); }
    function mark():Void { // a ring around the sign and the words beside it, on the side with more room
        var c:MovieClip = list[sel].clip; var v:Object = Stage["visibleRect"]; var k:Number = SwlPadCfg.whole(); pill._xscale = pill._yscale = 100 * k; SwlPadArt.wipe(pick); var r:Object = c == undefined ? undefined : c.getBounds(mc);
        if (r == undefined || !(r.xMax - r.xMin > 4) || r.xMax - r.xMin > 400) { pill._x = v.x + (v.width - W * k) / 2; pill._y = v.y + v.height * .3; return; }
        var x:Number = (r.xMin + r.xMax) / 2; var y:Number = (r.yMin + r.yMax) / 2; var q:Number = Math.max(18, Math.min(34, Math.max(r.xMax - r.xMin, r.yMax - r.yMin) / 2 + 4)); SwlPadArt.ring(pick, x - q, y - q, 2 * q, 2 * q, 6, 3, SwlPadArt.GOLD, 100);
        pill._x = x > v.x + v.width / 2 ? x - q - 10 - W * k : x + q + 10; pill._y = Math.max(v.y + 6, Math.min(v.y + v.height - H * k - 6, y - H * k / 2));
        var o:MovieClip = _root["compass"]; if (o == undefined || !o._visible) return; var b:Object = o.getBounds(mc); if (pill._x < b.xMax && pill._x + W * k > b.xMin && pill._y < b.yMax && pill._y + H * k > b.yMin) pill._y = b.yMax + 6; // it lies in a layer above ours
    }
    function press(b:Number):Void {
        var n:Number = list.length; if (!n) return; if (b == SwlPadMenu.UP || b == SwlPadMenu.RIGHT) sel = (sel + 1) % n; else if (b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT) sel = (sel + n - 1) % n; else { if (b == SwlPadMenu.CROSS) take(list[sel]); return; } draw(); mark();
    }
    static function mail(b:SwlPadBar):Void { b.screens[24].entry = SwlPadTrade.MAIL; SwlPadCfg.tap("H"); } // also for a click on our own sign
    function take(e:Object):Void {
        SwlPadBar.say("notes: opens " + e.key); if (e.kind == "post") { SwlPadPost.read(e.post, undefined); return; } if (e.kind == "queue") { host.showScreen(27); return; }
        host.showScreen(0); if (e.kind == "mail") { mail(host); return; } SwlPadCfg.tap("NONE"); if (up(e.clip) && typeof(e.clip.onPress) == "function") e.clip.onPress(); // the game's own click: it opens the window and takes the sign away
    }
    function frame():Void { // signs come and go: stay with the one that was chosen
        if (host.tick % 12 != 5) return; var was:Object = list[sel]; list = gather(); if (!list.length) { host.showScreen(0); SwlPadCfg.tap("NONE"); return; } var at:Number = Math.min(sel, list.length - 1); for (var i:Number = 0; i < list.length; i++) if (list[i].key == was.key) at = i; sel = at; draw(); mark();
    }
}
