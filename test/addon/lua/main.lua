-- For test/addons.sh: uses everything a script can call and reports what it gets.
local part = require("part")
swl.log("lua hello " .. part.word .. " " .. swl.setting("Word", 1) + 1 .. " " .. tostring(swl.setting("Flag", true)) .. " " .. swl.saved("Runs", 0))
swl.save("Runs", swl.saved("Runs", 0) + 1)
swl.log("shut " .. table.concat({tostring(io), tostring(debug), tostring(package), tostring(load), tostring(dofile), tostring(loadfile), tostring(os.execute), tostring(os.remove), tostring(string.dump)}, ","))
swl.log("no way out " .. tostring(pcall(require, "../part")))
swl.command("luacmd", "from Lua", function(all, a, b) swl.log("cmd <" .. all .. "> " .. a .. "+" .. b) print("said <" .. a .. ">") end)
swl.person("Lua greets", function(all, kind, number, group) swl.log("greets " .. kind .. "+" .. number .. "+" .. group) end, "not a member")
swl.on("zone", function(now, before) swl.log("zone " .. tostring(before) .. " to " .. now) end)
local ticks = 0
swl.every(.1, function() ticks = ticks + 1 if ticks == 3 then swl.log("third tick") end end)
swl.frame(function(c) c:panel(500, 50, 60, 40) c:box(0, 0, 60, 40, 0xff0000ff) end)
swl.stop(function() swl.log("lua goodbye") end)
