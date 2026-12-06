-- The dry session loop, in Lua so each update costs no Python round trip: tests/dry.py run() calls it once per session.
-- `walk(HARNESS)`, when given, names the pedestal a manual walk targets; else the started walk step's own target.
local ASK = "ACTION exit to the menu and Continue now by type"
function drySession(maxUpdates, renderEvery, continueAfter, continues, walk)
  startRun(3, false)
  local seen, late, update = 0, {}, 0
  for u = 1, maxUpdates do
    update = u
    if pendingStart ~= nil then
      local t = pendingStart
      pendingStart = nil
      startRun(t, false)
    end
    local target
    if walk then target = walk(HARNESS)
    else
      local m = HARNESS.session and HARNESS.session.manual
      target = m and m.kind == "walk" and m.target or nil
    end
    if target then fakeUserWalk(target) end
    engineInput()
    fire(1)
    if u % renderEvery == 0 then fire(2) end
    local size = #LOG
    for i = seen + 1, size do
      if LOG[i]:find(ASK, 1, true) then late[#late + 1] = u + continueAfter break end
    end
    while late[1] and late[1] <= u do
      table.remove(late, 1)
      startRun(0, continues)
    end
    seen = size
    if LOG[size] == "PROBE HARNESS DONE" then break end
  end
  return update
end
