-- Flip and Missing No. on characters other than Tainted Lazarus. Session rehud-rework,flip (J511) showed giveitem puts Flip in the
-- primary slot and a press spends 6 -> 0 and changes nothing else, so those tests assert it; whether MC_USE_ITEM fires is recorded.
local console = include("scripts.console")
local give, stage, freshStart = console.give, console.stage, console.fresh
local press = include("scripts.press")
local pressWatched, esauJr = press.pressWatched, press.esauJr
local record = include("scripts.record")
local snap, watchLineup = record.snap, record.watchLineup
local expect = include("scripts.assert").expect
local fixtures = include("scripts.fixtures")
local snapshotTest = include("scripts.snapshot").test
local ids = include("scripts.ids")
local FLIP, MISSING_NO, SCHOOLBAG, YUM_HEART, ISAAC, JACOB, PRIMARY, PEDESTAL = ids.FLIP, ids.MISSING_NO, ids.SCHOOLBAG,
	ids.YUM_HEART, ids.ISAAC, ids.JACOB, ids.PRIMARY, ids.PEDESTAL

local BATCH = "batch-1206"
local function watched(t) t.onUpdate = watchLineup(10) return t end

local function pedestalItems() local t = {} for _, e in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP, PEDESTAL)) do t[#t + 1] = e.SubType end return table.concat(t, " ") end
-- A c1 pedestal 120 px left of player 0, away from where it stands, so Flip has an item to act on.
local function spawnPedestal()
	local p = Isaac.GetPlayer(0)
	Isaac.Spawn(EntityType.ENTITY_PICKUP, PEDESTAL, 1, p.Position + Vector(-120, 0), Vector(0, 0), nil)
end

-- `before` (steps), then Flip given and pressed once from the primary slot: spent, and nothing else changed.
local function flipDoesNothing(name, fixture, before, label)
	-- limit: pressWatched's 600-update ceiling, its 30 watched updates, and the setup
	return { name = name, tags = { "flip", "vanilla", BATCH }, fixture = fixture, limit = 700, steps = {
		before, give(FLIP),
		function(ctx)
			expect(ctx, "engine: giveitem puts Flip in the primary slot", Isaac.GetPlayer(0):GetActiveItem(PRIMARY), FLIP)
			ctx.pedestals = pedestalItems()
		end,
		pressWatched(label, FLIP, PRIMARY),
		function(ctx)
			local r = ctx.pressed
			expect(ctx, "engine: " .. label .. " charge", r.charge, "6 -> 0")
			expect(ctx, "engine: " .. label .. " left lineup, seed and items", r.after, r.before)
			expect(ctx, "engine: " .. label .. " left Flip in the primary slot", Isaac.GetPlayer(0):GetActiveItem(PRIMARY), FLIP)
			expect(ctx, "engine: " .. label .. " left the pedestals", pedestalItems(), ctx.pedestals)
			snap(ctx, label .. " MC_USE_ITEM calls", r.uses)
		end,
	} }
end

local fresh = fixtures.freshRun(ISAAC)
return { name = "flip", tests = {
	flipDoesNothing("Isaac given Flip uses it", fresh, {}, "Flip by Isaac"),
	flipDoesNothing("Isaac given Flip uses it beside an item pedestal", fresh, { spawnPedestal }, "Flip by Isaac"),
	-- The Schoolbag keeps the Esau Jr. copy holding Isaac, so Flip is the only way back tried.
	flipDoesNothing("Isaac Jr. given Flip uses it", fixtures.holdingJr("Isaac", ISAAC), { esauJr("Esau Jr.: Isaac -> Isaac Jr."), give(SCHOOLBAG) },
		"Flip by Isaac Jr."),
	flipDoesNothing("Jacob given Flip uses it", fixtures.jacobAndEsau({ freshStart(JACOB) }), {}, "Flip by Jacob"),
	-- Does Missing No.'s reroll change the actives? The SNAP after each give shows which actives are held. Floors change by the `stage`
	-- command, not a descent; if nothing rerolls, a real descent is the next thing to try.
	watched(snapshotTest("Missing No. with Flip across floors", { "flip", "vanilla" }, fresh, { { "give Schoolbag", give(SCHOOLBAG) }, { "give Yum Heart", give(YUM_HEART) },
		{ "give Flip", give(FLIP) }, { "give Missing No.", give(MISSING_NO) }, { "stage 2", stage(2) }, { "stage 3", stage(3) },
		{ "stage 4", stage(4) } }, { strict = true })),
} }
