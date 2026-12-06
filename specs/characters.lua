-- Characters added for a while, duos and Birthright.
local P = include("scripts.log").P
local engine = include("scripts.game")
local ofType, owned, withParent, heldItems = engine.ofType, engine.owned, engine.withParent, engine.heldItems
local rehud = include("scripts.rehud")
local entries, keyOf, countEntries, leftEntries, number, letter, isSwapped = rehud.entries, rehud.keyOf, rehud.countEntries, rehud.leftEntries,
	rehud.number, rehud.letter, rehud.isSwapped
local wait = include("scripts.wait")
local act = wait.act
local console = include("scripts.console")
local fresh, give, remove, stage, giveAnyone = console.fresh, console.give, console.remove, console.stage, console.giveAnyone
local steps = include("scripts.steps")
local giveEsau, addCard, giveType, useCard, keeperJoins, changeType = steps.giveEsau, steps.addCard, steps.giveType, steps.useCard,
	steps.keeperJoins, steps.changeType
local assertions = include("scripts.assert")
local expect, expectN, expectCount, oneC4, twoC4, birthrightOwners = assertions.expect, assertions.expectN, assertions.expectCount,
	assertions.oneC4, assertions.twoC4, assertions.birthrightOwners
local record = include("scripts.record")
local verdict, idsInfo, parentsInfo, playerCount, pocketHeld, watchLineup = record.verdict, record.idsInfo, record.parentsInfo,
	record.playerCount, record.pocketHeld, record.watchLineup
local settle = include("scripts.settle")
local look, settled, lookC = settle.look, settle.settled, settle.lookC
local press = include("scripts.press")
local flip, soulJE, birthrightFlip, deadFirst, dropOnce, pressWatched = press.flip, press.soulJE, press.birthrightFlip, press.deadFirst,
	press.dropOnce, press.pressWatched
local jrSteps = include("scripts.esau_jr_steps")
local jrPair, flipV = jrSteps.jrPair, jrSteps.flipV
local fixtures = include("scripts.fixtures")
local fixture = fixtures.fixture
local snapshot = include("scripts.snapshot")
local snapshotTest, perCharacter, continued = snapshot.test, snapshot.perCharacter, snapshot.continued
local named = include("scripts.characters").named
local ids = include("scripts.ids")
local FLIP, BIRTHRIGHT, STRAWMAN, POCKET = ids.FLIP, ids.BIRTHRIGHT, ids.STRAWMAN, ids.POCKET
local ISAAC, DEAD_T_LAZ, KEEPER, ESAU = ids.ISAAC, ids.DEAD_T_LAZ, ids.KEEPER, ids.ESAU

local game = Game()

local function keeperPresent() return withParent(KEEPER) ~= nil, "no Strawman Keeper" end
local STRICT, STRICT_CONTINUE = { strict = true }, { strict = true, limit = 1000 } -- 600 of the latter's updates are the user's Exit & Continue

-- Soul of Jacob and Esau's Esau after a room change: logs the transition, the room once it changes, every 10 updates while he stays,
-- and when he goes; still present after 150 updates, a note.
local function leaveRoom()
	local level = game:GetLevel()
	local cur, rooms = level:GetCurrentRoomIndex(), level:GetRooms()
	for i = 0, rooms.Size - 1 do
		local d = rooms:Get(i)
		if d.SafeGridIndex >= 0 and d.SafeGridIndex ~= cur then
			game:StartRoomTransition(d.SafeGridIndex, Direction.NO_DIRECTION, RoomTransitionAnim and RoomTransitionAnim.WALK or 0)
			return d.SafeGridIndex
		end
	end
	error("no other room")
end
local function esauLeaves(ctx)
	ctx.t = (ctx.t or 0) + 1
	local e, room = withParent(ESAU), game:GetLevel():GetCurrentRoomIndex()
	if ctx.t == 1 then
		ctx.esauKey, ctx.esauRoom = e and keyOf(e), room
		local ok, res = pcall(leaveRoom)
		P("INFO", ctx.name, "leave the room: StartRoomTransition", ok and ("to " .. tostring(res)) or ("failed: " .. tostring(res)))
	elseif room ~= ctx.esauRoom then
		P("INFO", ctx.name, "room changed", ctx.esauRoom, "->", room, "after", ctx.t, "updates, temporary Esau", e and "present" or "gone")
		ctx.esauRoom = room
	end
	if not e then
		P("INFO", ctx.name, "temporary Esau gone after", ctx.t, "updates, room", room, "players", game:GetNumPlayers())
		ctx.t, ctx.esauGone = nil, true
		return
	end
	if ctx.t % 10 == 0 then P("INFO", ctx.name, "temporary Esau still present at update", ctx.t, "room", room) end
	if ctx.t >= 150 then
		table.insert(ctx.notes, "temporary Esau never left")
		ctx.t = nil
		return
	end
	return "again"
end

-- The Keeper killed: whether it leaves GetPlayer or stays dead in it (logged every 10 updates, up to 100), and where ReHUD puts its
-- items (ReHUD reads it as a merge, roster.lua shortcut).
local killKeeper = act("Kill the Strawman Keeper", function(ctx)
	local k = withParent(KEEPER)
	if not k then error("no Keeper") end
	ctx.keeperKey = keyOf(k)
	P("INFO", ctx.name, "Keeper ControllerIndex", k.ControllerIndex, "Isaac's", Isaac.GetPlayer(0).ControllerIndex)
	P("INFO", ctx.name, "Keeper Kill():", tostring(pcall(function() k:Kill() end)), "key", ctx.keeperKey)
end, function(ctx)
	local k = withParent(KEEPER)
	if not k then
		P("INFO", ctx.name, "Keeper left GetPlayer after", ctx.t, "updates, players", game:GetNumPlayers())
		return true
	end
	if ctx.t % 10 == 0 then P("INFO", ctx.name, "Keeper still in GetPlayer at update", ctx.t, "IsDead", k:IsDead(), "players", game:GetNumPlayers()) end
	return ctx.t >= 100, "Keeper still a player"
end, 110)

-- Waits up to `n` updates for the player count to fall back to ctx.players (counted before the summon) and logs when; `move` first
-- changes room, as what makes a summoned character leave is unobserved.
local function countPlayers(ctx) ctx.players = game:GetNumPlayers() end
local function untilBack(label, n, move)
	return act(label, function(ctx)
		if not move then return end
		local ok, res = pcall(leaveRoom)
		P("INFO", ctx.name, label, "StartRoomTransition", ok and ("to " .. tostring(res)) or ("failed: " .. tostring(res)))
	end, function(ctx)
		local now = game:GetNumPlayers()
		if now > ctx.players and ctx.t < n then return false, now .. " players" end
		P("INFO", ctx.name, label, now > ctx.players and "still" or "back to", now, "players after", ctx.t, "updates, room",
			game:GetLevel():GetCurrentRoomIndex())
		return true
	end, n + 10)
end
-- A summon by `use` (a { label, step } pair), then its leaving: first in the room, then after a room change.
local function summoned(use)
	return { { "players before", countPlayers }, use, { "parents after the summon", parentsInfo("after the summon") },
		{ "wait in the room", untilBack("wait in the room", 150), nil, 170 },
		{ "change room", untilBack("change room", 150, true), nil, 170 }, { "parents at the end", parentsInfo("at the end") } }
end
local function keeperItems(ctx)
	local isaac, owners, on = keyOf(Isaac.GetPlayer(0)), {}, rehud.present() -- a snapshot test, so it also plays without ReHUD
	for _, e in ipairs(on and entries() or {}) do owners[#owners + 1] = "c" .. e.id .. ":" .. (e.owner == isaac and "Isaac" or e.owner == ctx.keeperKey and "Keeper" or tostring(e.owner)) end
	P("INFO", ctx.name, "after the Keeper left: Keeper number", on and tostring(number(ctx.keeperKey)) or "no ReHUD", "entries", on and table.concat(owners, " ") or "no ReHUD", "Isaac engine items", heldItems(Isaac.GetPlayer(0)))
end

local BATCH_TAG = "batch-1206"
local BATCH = { "characters", "vanilla", BATCH_TAG }
local function watched(t) t.onUpdate = watchLineup(10) return t end
local function flipHeld() return Isaac.GetPlayer(0):GetActiveItem(POCKET) == FLIP end
local ASSERTING = { "characters", "rehud" }
local REHUD_2_8 = { "characters", "rehud", "rehud-2.8" }

local tests = {
	{ name = "Birthright twins keep their items through two Flips and a new floor", tags = ASSERTING,
		fixture = fixtures.FLIPPED, steps = {
			give(BIRTHRIGHT, 2), look("after Birthright", birthrightOwners),
			flip("Flip 1 of 2"), look("after Flip 1", birthrightOwners), flip("Flip 2 of 2"), look("after two Flips", birthrightOwners),
			stage(3), look("on stage 3", birthrightOwners),
		} },
	-- Run 7: Dead Tainted Lazarus holds c711 from Basement II; he is Tainted Lazarus's twin, number 0 letter b (shown 1b; run 7 saw number 1 before twin letters).
	{ name = "removing Birthright stores Dead Tainted Lazarus, and Flip brings him back", tags = ASSERTING,
		fixture = fixtures.TLAZ_C4_FLOOR_2, steps = {
			look("after c4", oneC4),
			give(BIRTHRIGHT, 2), look("after Birthright", function(ctx, label)
				oneC4(ctx, label)
				ctx.dead = keyOf(ofType(DEAD_T_LAZ))
			end),
			remove(BIRTHRIGHT, 1), look("after remove Birthright", function(ctx, label)
				oneC4(ctx, label)
				expect(ctx, label .. ": Dead form swapped", isSwapped(ctx.dead), true)
				expect(ctx, label .. ": Dead form number", tostring(number(ctx.dead)) .. tostring(letter(ctx.dead)), "0b")
				expectCount(ctx, label, 1, FLIP, ctx.floors[2], nil, ctx.dead)
			end),
			stage(3), flip("Flip"), look("after Flip", function(ctx, label)
				oneC4(ctx, label)
				expect(ctx, label .. ": player 0 is the Dead form", keyOf(Isaac.GetPlayer(0)), ctx.dead)
				expectCount(ctx, label, 1, FLIP, ctx.floors[2], nil, ctx.dead)
				expect(ctx, label .. ": left entries", leftEntries(), 0)
			end),
		} },
	{ name = "temporary Esau from Soul of Jacob and Esau keeps his own items", tags = ASSERTING,
		fixture = fixture("Isaac with two c4 on floor 2", { fresh(ISAAC), give(4), give(4), stage(2) }, ISAAC), steps = {
			look("before Soul of Jacob and Esau", twoC4),
			addCard(Card.CARD_SOUL_JACOB), soulJE, look("after Soul of Jacob and Esau", twoC4),
			-- ReHUD 2.8 lists the temporary Esau: his c1 under him.
			giveEsau(1), look("after Esau c1", function(ctx, label) twoC4(ctx, label) expectN(ctx, label, 1, 1, nil, keyOf(ofType(ESAU))) end),
			stage(3), look("on stage 3", twoC4),
		} },
	-- Strawman's Keeper (type 14, a Parent) has his own number; giveitem then goes to him (in-game 2026-11-22).
	{ name = "Strawman's Keeper is a character with his own items", tags = REHUD_2_8, limit = 200,
		fixture = { name = "Isaac with Strawman's Keeper", setup = { fresh(ISAAC), give(4), give(STRAWMAN),
			keeperJoins }, done = keeperPresent }, steps = {
			named("Isaac"), named("Keeper", KEEPER),
			lookC("Keeper", function(ctx, label) expect(ctx, label .. ": Keeper has a number", number(keyOf(withParent(KEEPER))) ~= nil, true) end),
			giveAnyone(5), lookC("after giveitem c5", function(ctx, label)
				local k = withParent(KEEPER)
				expect(ctx, "engine, not ReHUD: Keeper owns c5", owned(k, 5), 1)
				expectCount(ctx, label .. " (Keeper)", 1, 5, nil, nil, keyOf(k))
			end),
			giveType(6, KEEPER), lookC("after Keeper AddCollectible c6", function(ctx, label) expectCount(ctx, label, 1, 6, nil, nil, keyOf(withParent(KEEPER))) end),
		} },
	-- The temporary Esau (type 20, a Parent) has a number while present and none once he is gone; whether a room change takes him is recorded.
	{ name = "temporary Esau has a number until he leaves", tags = REHUD_2_8, limit = 350,
		fixture = fixture("Isaac holding Soul of Jacob and Esau", { fresh(ISAAC), give(4), give(5), addCard(Card.CARD_SOUL_JACOB) }, ISAAC), steps = {
			soulJE, named("Esau", ESAU),
			lookC("temporary Esau present", function(ctx, label) expect(ctx, label .. ": Esau has a number", number(keyOf(withParent(ESAU))) ~= nil, true) end),
			esauLeaves, lookC("after Esau left", function(ctx, label)
				if not ctx.esauGone then return end
				expect(ctx, label .. ": Esau's number", number(ctx.esauKey), nil)
				expect(ctx, label .. ": Esau's entries", countEntries(function(e) return e.owner == ctx.esauKey end), 0)
			end),
		} },
	-- Review question (2026-11-22): the harness's GetData tag through Flip.
	snapshotTest("harness tag on Tainted Lazarus through Flip", REHUD_2_8, fixtures.TLAZ_C4, {
		{ "Flip", verdict("Flip", flip("Flip")) }, { "settle", settled }, { "Flip back", verdict("Flip back", flip("Flip back")) } }, STRICT),
	snapshotTest("Strawman's Keeper killed", { "characters", "rehud-2.8", "vanilla", BATCH_TAG }, { name = "Isaac with Strawman's Keeper holding c5", setup = { fresh(ISAAC), give(4),
		give(STRAWMAN), keeperJoins, giveType(5, KEEPER) }, done = keeperPresent }, {
		{ "parents before the kill", parentsInfo("before the kill") }, { "kill the Keeper", killKeeper }, { "settle", settled },
		{ "where its items went", keeperItems }, { "parents after the kill", parentsInfo("after the kill") } }, STRICT),
	-- Which id tells the two Birthright twins apart and stays stable across Flip, Esau Jr. and Exit & Continue?
	snapshotTest("ids of the Birthright twins through Flip, Esau Jr. and Exit & Continue", { "characters", "rehud", "exit-continue" },
		fixtures.TLAZ_JR_TWINS, {
		{ "ids after Birthright", idsInfo("after Birthright") },
		{ "Flip", flipV("Flip") }, { "ids after Flip", idsInfo("after Flip") }, { "Flip back", flipV("Flip back") }, { "ids after Flip back", idsInfo("after Flip back") },
		{ "select type-29 twin", birthrightFlip, deadFirst }, jrPair("Esau Jr. #1"), { "ids after Esau Jr. #1", idsInfo("after Esau Jr. #1") },
		jrPair("Esau Jr. #2"), { "ids after Esau Jr. #2", idsInfo("after Esau Jr. #2") }, continued, { "ids after Continue", idsInfo("after Continue") },
		{ "Flip after Continue", flipV("Flip after Continue") }, { "ids after Flip after Continue", idsInfo("after Flip after Continue") } }, STRICT_CONTINUE),
	-- Recon: when the summoned Esau and the summoned Forgotten leave, and the player list before and after.
	watched(snapshotTest("Soul of Jacob and Esau's Esau leaving", BATCH, fixture("Isaac holding Soul of Jacob and Esau",
		{ fresh(ISAAC), addCard(Card.CARD_SOUL_JACOB) }, ISAAC), summoned({ "Soul of Jacob and Esau", soulJE }), { strict = true, limit = 700 })),
	-- Then a drop press by any entity (does he switch to The Soul?) and an Exit & Continue.
	watched(snapshotTest("Soul of the Forgotten's Forgotten leaving", { "characters", "vanilla", "exit-continue", BATCH_TAG }, fixtures.freshRun(ISAAC), {
		summoned({ "Soul of the Forgotten", useCard(ids.SOUL_FORGOTTEN) }), { "drop press", dropOnce("drop press", { index = 0, any = true }) },
		continued, { "parents after Continue", parentsInfo("after Continue") } }, { strict = true, limit = 1300 })),
	-- Recon: Birthright given to Dead Tainted Lazarus while Tainted Lazarus is stored.
	snapshotTest("Birthright on Dead Tainted Lazarus", BATCH, fixtures.FLIPPED, { { "ids before Birthright", idsInfo("before Birthright") },
		{ "give Birthright", give(BIRTHRIGHT) }, { "players after Birthright", playerCount }, { "ids after Birthright", idsInfo("after Birthright") },
		{ "Flip", flipV("Flip") }, { "ids after Flip", idsInfo("after Flip") } }, STRICT),
	-- Recon: a character made Dead Tainted Lazarus without a Flip, by script (Clicker's roll cannot be chosen) and by `restart 38`.
	-- Its Flip spends the charge and brings no other character (batch-1206, docs/engine-facts.md), so the test ends recording that.
	snapshotTest("Isaac turned Dead Tainted Lazarus by ChangePlayerType", BATCH, fixture("Isaac holding c4", { fresh(ISAAC), give(4) }, ISAAC), {
		{ "ChangePlayerType 38", changeType(DEAD_T_LAZ) }, { "pocket", pocketHeld }, { "ids", idsInfo("after ChangePlayerType") },
		{ "Flip", pressWatched("Flip", FLIP, POCKET), flipHeld } }, STRICT),
	snapshotTest("restart 38", BATCH, fixtures.character({ type = DEAD_T_LAZ, name = "Dead Tainted Lazarus" }), {
		{ "pocket", pocketHeld }, { "ids", idsInfo("after restart 38") }, { "Flip", pressWatched("Flip", FLIP, POCKET), flipHeld } }, STRICT),
}

-- Recon: the characters items add, by UseCard (whether Soul of the Forgotten brings a Forgotten is unobserved), across
-- Exit & Continue; the body and soul switch by a real drop press; Birthright and Flip on Tainted Lazarus.
local RECON = fixtures.RECON_CHARACTERS
local function only(...)
	local want, out = { ... }, {}
	for _, c in ipairs(RECON) do
		for _, t in ipairs(want) do if c.type == t then out[#out + 1] = c end end
	end
	return out
end
perCharacter(tests, "characters", "Strawman, Soul of Jacob and Esau, Soul of the Forgotten, then Exit & Continue", RECON, fixtures.character,
	function()
		return { { "give Strawman", give(STRAWMAN) }, { "Soul of Jacob and Esau", useCard(ids.SOUL_JACOB) },
			{ "Soul of the Forgotten", useCard(ids.SOUL_FORGOTTEN) }, { "ids before the exit", idsInfo("before the exit") }, continued,
			{ "ids after Continue", idsInfo("after Continue") } }
	end, true)
perCharacter(tests, "characters", "switch between body and soul", only(ids.FORGOTTEN, ids.T_FORGOTTEN), fixtures.character, function(c)
	return { { "switch", dropOnce("switch", c.who) }, { "switch back", dropOnce("switch back", c.who) } }
end)
perCharacter(tests, "characters", "Birthright and Flip", only(ids.T_LAZ), fixtures.character, function()
	return { { "give Birthright", give(BIRTHRIGHT, 2) }, { "ids after Birthright", idsInfo("after Birthright") }, { "Flip", flipV("Flip") },
		{ "ids after Flip", idsInfo("after Flip") }, { "Flip back", flipV("Flip back") } }
end)

return { name = "characters", tests = tests }
