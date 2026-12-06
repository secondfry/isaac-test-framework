# Isaac mods workspace

The names used for the ReHUD fork, its test harness and the other mods here: in code, tests, docs and when talking to the user.

## Test harness

**Session**:
What the user plays with the harness, from launching the game to saying DONE.
_Avoid_: run, harness run

**Spec**:
The test file for one concern.
_Avoid_: scenario group, batch

**Test**:
One isolated test of one behaviour, starting from its own fresh run on a fixed seed.
_Avoid_: scenario, check

**Fixture**:
A shared starting point a test begins from, such as Tainted Lazarus holding Esau Jr.
_Avoid_: setup, pre

**Step**:
One action in a test.

**Manual step**:
A step the user does by hand, such as Exit & Continue or walking onto a pedestal.
_Avoid_: YOU: step, hand step

**Assertion**:
One expected result in a test.
_Avoid_: check, expect line

**Snapshot**:
Game behaviour recorded once from a session the user played, compared on every later session; a difference means a game update changed it.
_Avoid_: observation, obs, baseline

**Recon test**:
A test without a snapshot yet; it only records.
_Avoid_: observation, obs scenario

**Tag**:
A label that picks which tests a session runs.
_Avoid_: mode

**Trace**:
The full log of a test, kept when it fails.
_Avoid_: dump, notes
