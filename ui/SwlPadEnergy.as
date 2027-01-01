// The energy of your two weapons under the halves of the hotbar. The game says when one changes, as it does for its own display; besides that it is looked at four times a second, with the contents of the hotbar (SwlPadBar.refresh).
import com.GameInterface.Resource;
class SwlPadEnergy {
    var host:SwlPadBar; var due:Boolean;
    function SwlPadEnergy(b:SwlPadBar) { host = b; due = true; Resource.SignalResourceChanged.Connect(changed, this); }
    function stop():Void { Resource.SignalResourceChanged.Disconnect(changed, this); }
    function changed():Void { due = true; }
    function frame():Void {
        due = false; for (var h:Number = 0; h < 2; h++) { var e:Object = host.energy[h]; if (!e.mc._visible) continue; var v:Number = Resource.GetResourceAmount(e.type, host.me); if (v == e.was) continue; e.was = v; SwlPadFrames.write(e.num, String(v)); for (var p:Number = 0; p < 15; p++) e.pips[p]._alpha = p < v ? 100 : 18; }
    }
}
