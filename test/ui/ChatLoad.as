// What our chat window costs under load, for test/ui/scenes/chatload.mjs: the time of its three kinds of work, by the clock of the computer (whole milliseconds, right over many), as the clock of the test stands still within a frame.
class ChatLoad {
    static var c:Object; static var was:Object;
    static function now():Number { return Number(flash.external.ExternalInterface.call("realtime")); }
    static function zero():Void { c = {lines:0, files:0, take:0, takeMost:0, always:0, alwaysMost:0, draws:0, draw:0, drawMost:0, step:0, stepMost:0, added:0, addedMost:0, sized:0, painted:0, dressed:0, dressedMost:0, sizedMost:0, paintedMost:0, from:getTimer()}; }
    static function wrap(l:Object, n:String, k:String):Void {
        var f:Function = l[n]; l[n] = function(a, b, d) { var t:Number = ChatLoad.now(); var at:Number = l.last; var r = f.call(l, a, b, d); t = ChatLoad.now() - t; var o:Object = ChatLoad.c; o[k] += t; if (t > o[k + "Most"]) o[k + "Most"] = t; if (k == "take") { o.files++; o.lines += l.last - at; } if (k == "draw") o.draws++; else { o.step += t; if (o.step > o.stepMost) o.stepMost = o.step; if (k == "always") { o.step = 0; for (var i:Number = 0; i < 4; i++) { var q:String = ["added", "sized", "painted", "dressed"][i]; if (o[q] > o[q + "Most"]) o[q + "Most"] = o[q]; o[q] = 0; } } } return r; };
    }
    static function old(l:Object, w:String):Array { var o:Array = []; for (var i:Number = 0; i < l.lines.length; i++) if (l.lines[i].w == w) o.push(l.lines[i]); return o; } // of the window as it was before it had a store
    static var ITEM:String = "1,2,3,4,5,6,1,2,3,4,1,2,3,4,1,2,3,4"; static var MORE:String = ", and it goes on with many more words about what exactly happened there, how much of it was blocked, glanced or evaded, who stood in the way and what is left of everybody now";
    static function line(n:Number, kind:String):String { // one line of the fight, as the DLL writes it
        var t:String = "You hit the target for " + n + " damage, a blow of the usual kind" + (kind == "long" ? MORE : ""); var k:String = ""; if (kind == "links") { t = "You got: [Old Lamp " + n + "] and [Rusty Key " + n + "]"; var a:Number = t.indexOf("["); var b:Number = t.lastIndexOf("["); k = " k=\"i," + (t.length - a) + "," + (t.indexOf("]") - a + 1) + ",178936," + ITEM + "|i," + (t.length - b) + "," + (t.length - b) + ",178936," + ITEM + "\""; }
        return "<L n=\"" + n + "\" w=\"Combat\" c=\"ChatGroupOutgoingEffectByMe\" f=\"\" t=\"" + t + "\" h=\"21:07\"" + k + "/>";
    }
    // So many lines a second, in files of the latest 40 every 150 ms, as the DLL gives them. In here, as the test itself can only look every 300 ms
    static function feed(l:Object, rate:Number, kind:String, ms:Number):Void {
        var end:Number = getTimer() + ms; var from:Number = l.last; var all:Array = []; var began:Number = getTimer(); var next:Number = 0; l.news = function() {}; _root.createEmptyMovieClip("swlfeed", 9191).onEnterFrame = function() {
            var t:Number = getTimer(); if (t < next) return; next = t + 150; var to:Number = from + Math.floor((Math.min(t, end) - began) * rate / 1000); for (var i:Number = from + all.length + 1; i <= to; i++) all.push(ChatLoad.line(i, kind)); if (to > l.last) { var x:XML = new XML(); x.parseXML("<Chat>" + all.slice(-40).join("") + "</Chat>"); l.take(x.firstChild); }
            if (t >= end) { delete this.onEnterFrame; GameWindows.log("FED " + l.last); }
        };
    }
    static function count(l:Object, n:String, k:String):Void { var f:Function = l[n]; if (f == undefined) return; l[n] = function(a, b, d, e, g, h, i) { if (k != "sized" || a.h == undefined) ChatLoad.c[k]++; return f.call(this, a, b, d, e, g, h, i); }; } // how much of it in one step: that is the same on a busy computer
    static function run(a:Array):Void {
        var l:Object = SwlPadBar.inst.log; if (a[1] == "on") { zero(); if (was != l) { was = l; wrap(l, "take", "take"); wrap(l, "rows", "draw"); wrap(l, "always", "always"); count(l.store, "add", "added"); count(l, "measure", "sized"); count(l, "put_", "painted"); count(l, "dress", "dressed"); } return; }
        if (a[1] == "feed") { zero(); feed(l, Number(a[2]), a[3], Number(a[4])); return; }
        if (a[1] == "done") { delete l.news; return; }
        if (a[1] == "zero") { zero(); return; }
        if (a[1] == "big") { var s0:String = ""; for (var b:Number = l.last + 1; b <= l.last + 600; b++) s0 += line(b, "plain"); var big:XML = new XML(); big.ignoreWhite = true; big.parseXML("<Chat>" + s0 + "</Chat>"); l.news = function() {}; var had:Number = l.store.wait.length - l.store.next; l.take(big.firstChild, true); GameWindows.log("BIG " + (l.store.wait.length - l.store.next - had) + " " + l.last); return; } // the large file, all of it new
        if (a[1] == "left") { GameWindows.log("LEFT " + (l.store.rest == undefined ? 0 : 1) + " " + (l.store.wait.length - l.store.next) + " " + l.store.kept[Number(a[2])][l.store.kept[Number(a[2])].length - 1].n); return; }
        if (a[1] == "has") { var o:Array = []; var p:Array = l.store == undefined ? ChatLoad.old(l, l.tabs[Number(a[2])]) : l.store.kept[Number(a[2])]; for (var i:Number = 0; i < p.length; i++) if (p[i].blow != true && !(p[i].t == undefined && !p[i].say)) o.push(p[i].t == undefined ? p[i].text : p[i].t); GameWindows.log("HAS " + o.join("|")); return; }
        if (a[1] == "seen") { var s:String = ""; for (var j:Number = 0; j < l.held.length; j++) s += (j ? "|" : "") + (l.held[j].t == undefined ? l.held[j].text : l.held[j].t); GameWindows.log("SEEN " + s + "|" + l.onpage.length + " painted, " + (l.store.wait.length - l.store.next) + " waiting"); return; }
        var t:Object = c; GameWindows.log("LOAD " + [t.lines, t.files, t.take, t.takeMost, t.draws, t.draw, t.drawMost, t.always, t.alwaysMost, t.stepMost, getTimer() - t.from, l.last, t.addedMost, t.sizedMost, t.paintedMost, t.dressedMost].join(" "));
    }
}
