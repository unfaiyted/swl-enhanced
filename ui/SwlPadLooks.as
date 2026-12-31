// What the dressing room remembers for this character, as the client has nothing of the kind: favourite pieces, and whole looks with a name. And what takes several steps: finding out what you wear, and putting on many things.
// Kept by the game as one line of text (SwlPadLooks in CharPrefs.xml): "v1;12.34;Name|2=20081.4=0;Other|..." first the favourites, then one look each, with the kind of clothing and what is worn there, 0 for nothing.
import com.GameInterface.DressingRoom;
import com.GameInterface.DistributedValue;
class SwlPadLooks {
    static var KEPT:String = "SwlPadLooks"; static var MOST:Number = 20; static var LETTERS:Number = 24; static var BUDGET:Number = 3; static var EVERY:Number = 4; static var PATIENCE:Number = 3000; // looks; letters of a name; ms of looking in one frame; frames from one thing put on to the next; ms until it should be on
    var owner:SwlPadWardrobe; var fav:Object; var all:Array; var ok:Boolean; var jobs:Array; var steps:Number; var now:Object; var todo:Array; var sent:Array; var sentAt:Number; var left:Number; var lacks:Number; // now: kind -> what is worn there; left: how many the last look could not put on
    function SwlPadLooks(w:SwlPadWardrobe) { owner = w; jobs = []; todo = []; now = {}; steps = 0; ok = true; read(String(DistributedValue.GetDValue(KEPT, ""))); }

    // ---- kept ----
    function read(s:String):Void {
        fav = {}; all = []; var a:Array = s.split(";"); if (a[0] != "v1") return; var f:Array = a[1].split("."); var i:Number; for (i = 0; i < f.length; i++) if (Number(f[i]) > 0) fav["i" + f[i]] = true;
        for (i = 2; i < a.length && all.length < MOST; i++) { var p:Array = a[i].split("|"); if (p.length != 2 || p[0] == "") continue; var o:Object = {name:p[0], on_:[]}; var c:Array = p[1].split("."); for (var j:Number = 0; j < c.length; j++) { var e:Array = c[j].split("="); if (Number(e[0]) > 0 && Number(e[1]) >= 0) o.on_.push({kind:Number(e[0]), id:Number(e[1])}); } all.push(o); }
    }
    function write():Boolean {
        var f:Array = []; for (var k:String in fav) f.push(k.substr(1)); var a:Array = ["v1", f.join(".")]; for (var i:Number = 0; i < all.length; i++) { var c:Array = []; for (var j:Number = 0; j < all[i].on_.length; j++) c.push(all[i].on_[j].kind + "=" + all[i].on_[j].id); a.push(all[i].name + "|" + c.join(".")); }
        var s:String = a.join(";"); DistributedValue.SetDValue(KEPT, s); ok = DistributedValue.GetDValue(KEPT, "") == s; if (!ok) SwlPadBar.say("dressing room: the game did not keep our list, " + s.length + " letters"); return ok;
    }
    static function clean(s:String):String { var o:String = ""; for (var i:Number = 0; i < s.length && o.length < LETTERS; i++) { var c:String = s.charAt(i); if (";|=.<>&\"'".indexOf(c) < 0 && s.charCodeAt(i) >= 32 && !(c == " " && (o == "" || o.charAt(o.length - 1) == " "))) o += c; } while (o.charAt(o.length - 1) == " ") o = o.substr(0, o.length - 1); return o; }
    function mark(id:Number):Boolean { if (fav["i" + id]) delete fav["i" + id]; else fav["i" + id] = true; write(); return fav["i" + id] == true; }

    // ---- what you wear, looked up a little in every frame ----
    // then: called on owner when everything is known. kinds: the ids of the kinds of clothing to look at
    function find(kinds:Array, then:Function):Void { for (var i:Number = 0; i < kinds.length; i++) jobs.push({kind:kinds[i], at:0}); jobs.push({then:then}); }
    function look():Void {
        var t:Number = getTimer(); while (jobs.length && getTimer() - t < BUDGET) {
            var j:Object = jobs[0]; if (j.then != undefined) { jobs.shift(); j.then.call(owner); return; } if (j.list == undefined) { j.list = owner.pieces(j.kind); now["k" + j.kind] = 0; return; } // one list in one frame: the client makes it anew
            if (j.at >= j.list.length) { jobs.shift(); continue; } var id:Number = j.list[j.at++].m_NodeId; if (SwlPadWardrobe.trust >= 0 && DressingRoom.NodeEquipped(id) != true) continue; var c:Array = SwlPadWardrobe.kids(id); for (var i:Number = 0; i < c.length; i++) if (DressingRoom.NodeEquipped(c[i].m_NodeId) == true) { now["k" + j.kind] = c[i].m_NodeId; jobs.shift(); break; }
        }
    }
    function busy():Boolean { return todo.length > 0 || working(); }
    function working():Boolean { return jobs.length > 0 || sent != undefined; } // more than trying on: nothing may come in between

    // ---- trying on and putting on, one thing after the other ----
    function tryOn(o:Object):Void { todo = [{off:true}]; for (var i:Number = 0; i < o.on_.length; i++) if (o.on_[i].id > 0) todo.push({see:true, kind:o.on_[i].kind, id:o.on_[i].id}); }
    function wear(list:Array):Void { // [{kind, id}]: what is not yours stays away, what is on already too. 0: nothing there, so what you wear is taken off
        todo = []; sent = []; lacks = 0; for (var i:Number = 0; i < list.length; i++) { var e:Object = list[i]; var id:Number = e.id; if (id == 0) { id = now["k" + e.kind]; if (id > 0) todo.push({id:id, worn:false}); continue; } if (DressingRoom.NodeOwned(id) != true) { lacks++; continue; } if (DressingRoom.NodeEquipped(id) != true) todo.push({id:id, worn:true}); }
        sentAt = getTimer();
    }
    function forget():Void { jobs = []; todo = []; sent = undefined; }
    function frame():Void {
        if (jobs.length) { look(); return; } if (++steps % EVERY != 0) return;
        if (todo.length) { var e:Object = todo.shift(); if (e.off) { DressingRoom.ClearPreview(); owner.tried = {}; } else if (e.see) { if (DressingRoom.GetParent(e.id) != undefined) { DressingRoom.PreviewNodeItem(e.id); owner.tried["k" + e.kind] = e.id; } /* the client does not know it any more */ if (!todo.length) owner.dirty |= SwlPadWardrobe.HELP; } else { DressingRoom.EquipNode(e.id); sent.push(e); sentAt = getTimer(); } return; }
        if (sent == undefined) return; left = 0; for (var i:Number = 0; i < sent.length; i++) if ((DressingRoom.NodeEquipped(sent[i].id) == true) != sent[i].worn) left++; if (left > 0 && getTimer() - sentAt < PATIENCE) return; sent = undefined; owner.dressed(left, lacks);
    }
}
