// What the developer's tool, tools/dev, asks of this interface: only "cost <seconds>" and "stop" (docs/stage.md). The DLL puts it into say.xml, with its number, and reads the lines SwlPadMeter writes into the log.
class SwlPadDev {
    static var id:Number; static var seq:Number = 0; // id: what is being measured for the tool
    static function line(s:String):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "dev " + seq + " " + s); }
    static function run(host:SwlPadBar, n:Number, words:String):Void {
        var w:Array = words.split(" "); if (isNaN(n)) return; if (w[0] == "stop") { if (id != undefined) { SwlPadMeter.stop(); SwlPadRecord.rest(); over(); } return; }
        var s:Number = Number(w[1]); if (w[0] != "cost" || w.length != 2 || !(s >= 5 && s <= 300)) { line(n + " no not known here"); return; }
        if (SwlPadRecord.W != undefined && !SwlPadRecord.light) { line(n + " no a recording runs"); return; } if (SwlPadMeter.P != undefined) { line(n + " no it is measuring already"); return; } id = n; line(n + " ok"); SwlPadMeter.start(host, s);
    }
    static function over():Void { if (id == undefined) return; line(id + " over"); id = undefined; }
}
