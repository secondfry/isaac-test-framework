"""The real presses: the Clicker veto, a same-update type change, a Birthright Flip, the Clicker effect, a press the engine ignores and
a use that spends nothing."""
import dry

WANT = {}  # no spec of its own: it plays every spec
# The asserting tests (not opt-in) that never swap; every other one swaps, and each swap must FAIL without a spend: a stored presser
# (Esau Jr., Flip without Birthright) on its watched drop, a staying one (Clicker) on its charge, a card on its count.
NO_SWAP = {"engine > MaxCharges reads pre-REP+ charges", "engine > a card beside Flip sits in pocket slot 1",
           "characters > Strawman's Keeper is a character with his own items", "continue > item copies survive Exit & Continue"}
CHARGE = {"hello > Clicker on Isaac", "engine > Clicker stays held after a real press", "base_change > Clicker on Jacob and Esau until they split"}
CARD = {"characters > temporary Esau from Soul of Jacob and Esau keeps his own items", "characters > temporary Esau has a number until he leaves"}
EFFECT = "esau_jr > Tainted Lazarus's Esau Jr. character uses Clicker's effect"
VETOED = ["base_change > a cancelled Clicker on the Esau Jr. character", "base_change > a cancelled Clicker, then ChangePlayerType in the same update"]


def swapping(path):
    """The asserting tests a press swaps in, every one but the opt-in ones, NO_SWAP and item_copies (no press there)."""
    return [t.name for t in dry.plan(path) if not t.snapshot and "opt-in" not in t.tags and t.name not in NO_SWAP
            and not t.name.startswith("item_copies > ")]


def spend_why(name):
    if name == "flip > Isaac Jr. given Flip uses it":  # its Esau Jr. press fails first
        return "spent nothing: stored presser seen with no drop after its use"
    if name.startswith("flip > "):  # pressWatched: a Flip that swaps no one waits for its spend
        return "not spent: charge "
    return "spent nothing: charge" if name in CHARGE else "spent nothing: card count" if name in CARD else \
        "spent nothing: stored presser seen with no drop after its use"


MODE = "tags stored-character"


def test_stored_character(path):
    log = dry.run(path, mode=MODE, ignoreFirstVetoPress=True, birthrightDeadFirst=True)
    dry.expect_results(dry.finished(log, MODE, path), MODE, dry.expected(path, MODE))
    cancelled = [s for s in log if " cancelled Clicker update " in s]
    assert len(cancelled) == 2, cancelled
    for s in cancelled:
        before, after = s.split(" type ")[1].split(" charge ")[0].split(" -> ")
        assert before == after and s.endswith("charge 6 -> 0 MC_PRE_USE_ITEM calls 1 MC_USE_ITEM calls 0"), s
    crossed = [s for s in log if "same-update ChangePlayerType update " in s]
    assert len(crossed) == 1, crossed
    assert crossed[0].endswith("type 35"), crossed
    assert crossed[0].rsplit(" update ", 1)[1].split()[0] == cancelled[1].rsplit(" update ", 1)[1].split()[0], (crossed, cancelled)
    assert any(s.startswith("PROBE SWAP put type 29 in player 0 ") for s in log), "conditional Birthright Flip did not complete"
    assert any(f"{EFFECT} UseActiveItem Clicker type 29 -> 35 changed true primary 703 -> 703" in s for s in log)
    assert any(f"{EFFECT} MC_USE_ITEM " in s and s.endswith("slot -1 charge n/a") for s in log)
    # each copy keeps the character it last swapped out (console 2026-11-22): after a D6 the fresh copy makes a new form first; as in obsx
    # runs 2-6, where the original's fresh copy brought a form on its first form's seed (B present true); A present per press
    original = "esau_jr > Tainted Lazarus loses Esau Jr. after a round trip, returns recorded"
    expected = {"esau_jr > Tainted Lazarus's Esau Jr. character loses Esau Jr. and gets it back": ["false", "false"], EFFECT: ["true", "false"],
                "esau_jr > Isaac's Esau Jr. character loses Esau Jr. and gets it back": ["false", "false"], original: ["false", "true"]}
    for name, want in expected.items():
        history = [s for s in log if s.startswith(f"PROBE INFO {name} press #") and " A seed " in s]
        assert [s.rsplit(" ", 1)[1] for s in history] == want, history
    b_returns = [s for s in log if s.startswith(f"PROBE INFO {original} press #") and " B seed " in s]
    assert [s.rsplit(" ", 1)[1] for s in b_returns] == ["true", "false"], b_returns
    print(f"PASS {MODE}, re-armed veto, same-update change, Birthright Flip, and controls")


def test_clicker_effect_ignored(path):
    log = dry.run(path, mode=MODE, ignoreClickerEffect=True)
    dry.finished(log, "Clicker effect does nothing", path)
    prefix = f"PROBE INFO {EFFECT} "
    assert any(s.startswith(prefix + "UseActiveItem Clicker type 29 -> 29 changed false") for s in log)
    assert not any(s.startswith(prefix + "press #") for s in log)
    print("PASS an unchanged Clicker effect stops its test")


def unswapped(path):
    """The verdicts when no swap completes: a snapshot test whose assertion follows its first press only records."""
    return {**dry.expected(path), **{n: "RECORDED" for n in VETOED}}


def playing(names):
    """A loader that drops every planned test not in `names` from the play list."""
    def loader(lua, path):
        dry.load(lua, path)
        lua.execute("local keep, tests, n = ..., RUNNER.tests, 0 for i = 1, #tests do local t = tests[i] tests[i] = nil "
                    "if keep[t.name] then n = n + 1 tests[n] = t end end", lua.table_from({n: True for n in names}))
    return loader


LOST = "esau_jr > Tainted Lazarus's Esau Jr. character loses Esau Jr. and gets it back"


def press_ignored(spec, half=None, suffix=""):
    """Every swapping test of `spec` fails on its first press; one session per spec keeps each test small. `half` (0 or 1) plays only
    the spec's even or odd tests in play order, for a spec whose re-armed presses alone pass 10 s."""
    mode = f"tags {spec}"

    def test(path):
        plan = dry.plan(path)
        assert set(SPECS) == {t.name.split(" > ")[0] for t in plan}, "SPECS differs from main.lua's specs"
        own = [t.name for t in plan if t.name.startswith(spec + " > ")]
        names = [t.name for t in plan if half is None or t.name not in own or own.index(t.name) % 2 == half]
        log = dry.run(path, mode=mode, loader=playing(names), ignorePress=True)
        if spec == "esau_jr" and LOST in names:
            assert any(f"{LOST} 2 Esau Jr. never happened:" in s for s in log)
            assert not any(s == "PROBE CMD giveitem c105" for s in log)
        got = dry.check_finished(log, mode, names)
        want = {n: v for n, v in {**dry.expected(path, mode), **{n: "RECORDED" for n in VETOED if spec == "base_change"}}.items() if n in names}
        fails = [t.name for t in plan if t.name.startswith(spec + " > ") and t.name in names and (t.name in swapping(path)
                 or ("opt-in" in t.tags and not t.snapshot))]  # a tag line names the opt-in ones too
        dry.expect_results(got, mode, want, ("no new character, arms ", "not spent: charge ", "test limit "), fails, cut=True)
        stuck = [s for s in log if s.startswith("PROBE STUCK ")]
        assert stuck or not fails, f"{mode}: presses ignored but no wait logged STUCK"
        if not stuck:
            return print(f"PASS {mode} with presses ignored: nothing stuck")
        assert stuck[0].endswith(" 60"), stuck[:1]
        lines = dry.run.saved.split("\n")  # tags, DONE's WAIT exit-menu, then the STUCK line last
        assert lines[0] == mode and lines[-1].startswith(f"STUCK {len(stuck)} ") and " | " in lines[-1], dry.run.saved
        print(f"PASS {mode} with presses ignored: a stuck wait logs STUCK once and saves it under the tags line:", len(stuck), "stuck")
    test.__name__ = f"test_press_ignored_{spec}{suffix}"
    return test


SPECS = ("hello", "engine", "continue", "characters", "esau_jr", "base_change", "item_copies", "regressions", "revive", "flip", "inventory")
# esau_jr's swapping tests each re-arm to their 600-update ceiling: two sessions keep each under 10 s. Tags cannot split them, as
# the costly ones share the same tags.
IGNORED = [*(press_ignored(s) for s in SPECS if s != "esau_jr"), press_ignored("esau_jr", 0, "_even"), press_ignored("esau_jr", 1, "_odd")]


def test_no_spend(path):
    got = dry.finished(dry.run(path, noSpend=True), "no spend", path)
    swaps = swapping(path)
    for name, verdict in unswapped(path).items():
        assert dry.fails(got[name], spend_why(name)) if name in swaps else dry.reached(got[name]) == dry.reached(verdict), f"no spend: {name}: {got[name]}"
    print("PASS no spend fails every swap:", got[swaps[0]][:110])


TESTS = [test_stored_character, test_clicker_effect_ignored, *IGNORED, test_no_spend]
