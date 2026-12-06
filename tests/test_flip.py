"""Dry checks of specs/flip.lua: Flip off Tainted Lazarus asserted, Missing No. recorded."""
import dry

WANT = {  # each test's verdict under `tags all` when nothing fails, by "flip > <test>"
    "flip > Isaac given Flip uses it": "PASS 5 assertions",
    "flip > Isaac given Flip uses it beside an item pedestal": "PASS 5 assertions",
    "flip > Isaac Jr. given Flip uses it": "PASS 5 assertions",
    "flip > Jacob given Flip uses it": "PASS 5 assertions",
    "flip > Missing No. with Flip across floors": "RECORDED",
}


def test_flip(path):
    mode = "tags flip"
    got = dry.finished(dry.run(path, mode=mode), mode, path)
    dry.expect_results(got, mode, dry.expected(path, mode))
    print("PASS flip:", ", ".join(f"{n} {got[n]}" for n in WANT))


TESTS = [test_flip]
