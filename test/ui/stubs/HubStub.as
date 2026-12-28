// Lets the scenes ask what the main menu and the settings show, so they can go to an entry by its name, and set up what the menus should show.
class HubStub {
  static function text(s:String):String { return "\"" + s.split("\\").join("\\\\").split("\"").join("\\\"") + "\""; }
  static function fire(a:Array):Void {
    var B:SwlPadBar = SwlPadBar.inst; var T:Object = SwlPadCfg; var o:Array = []; var i:Number; var j:Number; var r:Array;
    if (a[0] == "tell") { var h:SwlPadHub = SwlPadHub(B.screens[3]); for (i = 0; i < SwlPadHub.ITEMS.length; i++) { r = []; for (j = 0; j < SwlPadHub.ITEMS[i].length; j++) r.push(text(SwlPadHub.ITEMS[i][j][0])); o.push("[" + r.join(",") + "]"); }
      r = []; for (i = 0; i < h.tiles.length; i++) r.push(h.tiles[i].badge._visible && h.tiles[i]._visible ? text(h.tiles[i].badge.t.text) : "\"\""); GameWindows.log("HUB {\"page\":" + h.page + ",\"sel\":" + h.sel + ",\"cols\":" + SwlPadHub.COLS + ",\"says\":" + text(h.says.text) + ",\"help\":" + text(h.help.text) + ",\"marks\":[" + r.join(",") + "],\"pages\":[" + o.join(",") + "]}"); }
    else if (a[0] == "settings") { var m:SwlPadMenu = B.menu; for (i = 0; i < m.pages.length; i++) { r = []; for (j = 0; j < m.pages[i].rows.length; j++) { var e:Object = m.pages[i].rows[j]; r.push(e.head != undefined ? "{\"head\":" + text(e.head) + "}" : "{\"key\":" + text(e.key == undefined ? "@" + e.link : e.key) + ",\"name\":" + text(e.name) + ",\"about\":" + text(e.about) + ",\"changed\":" + m.changed(e) + "}"); } o.push("{\"name\":" + text(m.pages[i].name) + ",\"rows\":[" + r.join(",") + "]}"); }
      r = []; if (m.picking != "") for (i = 0; i < m.choices.length; i++) r.push(m.choices[i].act == undefined ? "\"\"" : text(m.choices[i].act)); GameWindows.log("HUB {\"choices\":[" + r.join(",") + "],\"page\":" + m.page + ",\"row\":" + m.row + ",\"slots\":" + m.slots() + ",\"picking\":" + text(m.picking) + ",\"said\":" + text(m.said) + ",\"help\":" + text(m.help.text) + ",\"pages\":[" + o.join(",") + "]}"); }
    else if (a[0] == "all") { for (var k:String in T) if (T[k] instanceof Array && k != "BUILTIN" && k != "ADDONS") for (i = 0; i < T[k].length; i++) if (T[k][i] instanceof Array && typeof(T[k][i][1]) == "string" && T[k][i][1].indexOf(".") > 0) o.push(text(T[k][i][0] == "" ? "" : T[k][i][1])); GameWindows.log("HUB [" + o.join(",") + "]"); }
    else if (a[0] == "size") { Stage["visibleRect"] = {x:0, y:0, width:Number(a[1]), height:Number(a[2])}; B.applyConfig(); var c:Object = B.screens[B.shown]; if (c != undefined) { var K:Object = B.shown == 3 ? SwlPadHub : SwlPadMenu; SwlPadArt.place(c.mc, K.W, K.H); } }
    else if (a[0] == "wait") SwlPadHub.tell(a[1], Number(a[2]), a[3]);
    else if (a[0] == "new") { T["LATER"] = [["A new part of the screen", "Later.Show", "b", 1], ["Left / right", "Later.X", "n", 0, 0, 100, 5, ""]]; SwlPadCfg.HUD.push(["A setting nobody sorted in", "Settings.Newest", "b", 1]); B.menu.pages = SwlPadMenuRows.build(); }
  }
}
