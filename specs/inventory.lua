-- Recon: items that change a character's inventory (Clicker's item removal, D4, a glitched item from D4 under TMTRAINER, Genesis).
-- The SNAP lines after each step hold every owned item; INFO lines add GetCollectibleCount, which also counts glitched items.
local P = include("scripts.log").P
local give = include("scripts.console").give
local press = include("scripts.press")
local clicker, pressWatched = press.clicker, press.pressWatched
local fixtures = include("scripts.fixtures")
local snapshot = include("scripts.snapshot")
local ids = include("scripts.ids")
local ISAAC, CLICKER, D4, GENESIS, TMTRAINER, PRIMARY = ids.ISAAC, ids.CLICKER, ids.D4, ids.GENESIS, ids.TMTRAINER, ids.PRIMARY

local TAGS = { "inventory", "vanilla", "batch-1206" }
local function total(ctx) P("INFO", ctx.name, "player 0 GetCollectibleCount", Isaac.GetPlayer(0):GetCollectibleCount()) end
-- Four passives (c1-c4), so a change in what is owned shows.
local function passives() return { { "give c1", give(1) }, { "give c2", give(2) }, { "give c3", give(3) }, { "give c4", give(4) },
	{ "count before", total } } end
local function test(name, steps)
	local all = passives()
	for _, s in ipairs(steps) do all[#all + 1] = s end
	all[#all + 1] = { "count after", total }
	return snapshot.test(name, TAGS, fixtures.freshRun(ISAAC), all, { strict = true, limit = 600 })
end

return { name = "inventory", tests = {
	test("Clicker removes items", { { "give Clicker", give(CLICKER) }, { "Clicker", clicker } }),
	test("D4 rerolls items", { { "give D4", give(D4) }, { "D4", pressWatched("D4", D4, PRIMARY) } }),
	test("D4 under TMTRAINER makes glitched items", { { "give TMTRAINER", give(TMTRAINER) }, { "give D4", give(D4) },
		{ "D4", pressWatched("D4", D4, PRIMARY) } }),
	test("Genesis", { { "give Genesis", give(GENESIS) }, { "Genesis", pressWatched("Genesis", GENESIS, PRIMARY) } }),
} }
