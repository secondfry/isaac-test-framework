"""Dry checks of specs/inventory.lua: its recon tests only record."""
import dry

UNPRESSED = "RECORDED; unreached: {n} {item} never happened, steps {m} count after to {k} settle skipped"
# Each test's verdict under `tags all` when nothing fails, by "inventory > <test>". The stub holds D4 and Genesis in no active slot
# (what giveitem does with them is unobserved), so their presses never happen.
WANT = {
    "inventory > Clicker removes items": "RECORDED",
    "inventory > D4 rerolls items": UNPRESSED.format(n=7, item="D4", m=8, k=9),
    "inventory > D4 under TMTRAINER makes glitched items": UNPRESSED.format(n=8, item="D4", m=9, k=10),
    "inventory > Genesis": UNPRESSED.format(n=7, item="Genesis", m=8, k=9),
}


def test_inventory(path):
    mode = "tags inventory"
    got = dry.finished(dry.run(path, mode=mode), mode, path)
    dry.expect_results(got, mode, dry.expected(path, mode))
    print("PASS inventory:", ", ".join(f"{n} {got[n]}" for n in WANT))


TESTS = [test_inventory]
