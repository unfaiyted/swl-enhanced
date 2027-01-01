// The game's menu line at the top (mainmenuwindow) and its compass: shown or hidden each by itself (docs/hud.md, "The top menu and the compass"). The client has only one switch for both, main_menu, and that unloads them, so it stays on and they are only made invisible.
// Used by the large UI and, as a copy, by the small one (SwlPadSmallTop, ui/bare.sh): it knows none of our other classes. A step sets nothing that is already so.
class SwlPadTopClips {
    static var IN_MENUS:Number = 0; static var ALWAYS:Number = 1; static var NEVER:Number = 2; static var LATE:Number = 300; static var TALK:Number = 300; // how; ms it stays when it is not wanted any more; ms between two looks whether somebody is talked to
    var how:Number; var compass:Boolean; var edit:Boolean; var off:Boolean; var gone:Boolean; var since:Number; var freeAt:Number; var talk:Boolean; var askedAt:Number; var ears:Object; // edit: the displays are being moved; off, gone: we have hidden the menu line, the compass
    function SwlPadTopClips() { // one that is not seen now was hidden by an earlier one of us: a clip of the client always begins visible
        how = ALWAYS; compass = true; var m:MovieClip = _root["mainmenuwindow"]; off = m != undefined && !m._visible; var c:MovieClip = _root["compass"]; gone = c != undefined && !c._visible; edit = m["m_MinimapEditModeMask"]._visible == true; hear(true);
    }
    function hear(v:Boolean):Void { var s:Object = v ? _global.com.Utils.GlobalSignal.SignalSetGUIEditMode : undefined; if (s === ears) return; if (ears != undefined) ears.Disconnect(edits, this); ears = s; if (s != undefined) s.Connect(edits, this); } // for the lock in the game's menu and for both of our ways to move things
    function edits(v:Boolean):Void { edit = v == true; }
    function set(h:Number, c:Boolean):Void { how = h == IN_MENUS || h == NEVER ? h : ALWAYS; compass = c; }
    function still():Boolean { return how == ALWAYS && compass && !off && !gone; } // nothing to do at all
    static function talks():Boolean { var o:Object = _root["dialoguecontroller"]["m_DialogueWindows"]; for (var k:String in o) if (o[k]["IsLocked"]() == true) return true; return false; } // there is one for everybody near you with something to say; locked: you talk
    function pointer(free:Boolean, wait:Number):Boolean { // does the pointer want the menu line? Once it has been free for so long, against a flash when one of our windows closes and the game aims again a moment later; and not while somebody is talked to
        if (!free) { freeAt = undefined; return false; } var n:Number = getTimer(); if (freeAt == undefined) { freeAt = n; talk = undefined; } if (off && n - freeAt < wait) return false; return !talking();
    }
    function talking():Boolean { var n:Number = getTimer(); if (talk == undefined || n - askedAt > TALK) { askedAt = n; talk = talks(); } return talk; } // looked up in the game's windows now and then, not asked of the client
    function step(want:Boolean):Void { // want: only looked at with IN_MENUS
        var m:MovieClip = _root["mainmenuwindow"]; if (m != undefined) {
            if (how == ALWAYS || edit || (how == IN_MENUS && (want || m["m_IsMenuOpen"] == true))) { since = undefined; if (off) { off = false; m._visible = true; } } // its list is open; or the frame for moving the minimap is wanted, which is a part of it
            else if (m._visible) { if (!off && how == IN_MENUS) { var n:Number = getTimer(); if (since == undefined) since = n; if (n - since < LATE) m = undefined; } if (m != undefined) { off = true; since = undefined; m._visible = false; } } // off and visible: the client has loaded it anew
        }
        var c:MovieClip = _root["compass"]; if (c == undefined) return; if (compass || edit) { if (gone) { gone = false; c._visible = true; } } else if (c._visible) { gone = true; c._visible = false; }
    }
    function back():Void { if (off) _root["mainmenuwindow"]._visible = true; if (gone) _root["compass"]._visible = true; off = gone = false; } // somebody else has the screen now
}
