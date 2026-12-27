-- Notes on the screen, kept between sessions. The example of an addon in Lua: copy the folder, rename it, change it, save it, done.
--   /note buy potions     adds one
--   /note done 1          takes the first one off
--   /note                 hides or shows the list
local X, Y = swl.setting("X", 12), swl.setting("Y", 260)
local session = swl.setting("Session", true)
local notes, hidden, started, changes = {}, false, swl.clock(), 0

for i = 1, swl.saved("Count", 0) do notes[i] = swl.saved("Note" .. i, "") end

local function save()
  swl.save("Count", #notes)
  for i, n in ipairs(notes) do swl.save("Note" .. i, n) end
end

swl.command("note", "your notes; /note some text adds one, /note done 1 removes it", function(all, first, second)
  if all == "" then hidden = not hidden return end
  if first == "done" and tonumber(second) then
    local gone = table.remove(notes, tonumber(second))
    print(gone and "Done: " .. gone or "There is no note " .. second)
  elseif #notes >= 10 then
    print("Ten notes are enough. /note done 1 removes the first.")
  else
    notes[#notes + 1] = all
  end
  save()
end)

swl.on("quest", function(now, before) if before then changes = changes + 1 end end)

swl.frame(function(c)
  if hidden or (#notes == 0 and not session) then return end
  local h = 10 + #notes * 18 + (session and 18 or 0)
  c:panel(X, Y, 230, h)
  c:box(0, 0, 230, h, 0x90101318, 8)
  local y = 5
  if session then
    local m = math.floor((swl.clock() - started) / 60)
    c:text(10, y, 13, 0xff9fb2cc, string.format("%d:%02d played, %d quest changes", m // 60, m % 60, changes))
    y = y + 18
  end
  for i, n in ipairs(notes) do c:text(10, y, 13, 0xffe6edf7, i .. "  " .. n) y = y + 18 end
end)
