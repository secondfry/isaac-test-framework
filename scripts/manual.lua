-- Manual steps: what the user does by hand (Exit & Continue), each waiting for its effect. Each is a step table whose `manual` the
-- runner shows the user once the step has started, and the dry test's fake user reads.
local P = include("scripts.log").P
local wait = include("scripts.wait")
local act, CONTINUE_TIMEOUT = wait.act, wait.CONTINUE_TIMEOUT
local runner = include("scripts.runner")
local expectStart, markWait = runner.expectStart, runner.markWait
local seeds = include("scripts.game").seeds

-- The user exits to the menu and continues: a continued game with the same players (seeds) as before the exit; `soft` takes any
-- players and logs them (obsy: what a continue does to a stored form is the question).
local function exitAndContinue(soft)
	return { manual = { kind = "continue" }, run = act("exit to the menu and Continue now", function()
		expectStart("continue")
		markWait()
		return { gen = HARNESS.session.gen, seeds = seeds() }
	end, function(ctx, b)
		local S = HARNESS.session
		if S.gen == b.gen then
			if ctx.t % 300 == 0 then P("ACTION exit to the menu and Continue now") end
			return false, "no Continue"
		end
		if not S.continued then error("a new run started, not a Continue") end
		if soft then P("INFO", ctx.name, "after Continue: player seeds", seeds(), "before the exit", b.seeds) return true end
		return seeds() == b.seeds, "players " .. seeds() .. ", want " .. b.seeds
	end, CONTINUE_TIMEOUT) }
end

return { exitAndContinue = exitAndContinue }
