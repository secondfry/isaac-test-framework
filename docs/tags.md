# Tags

Which tests a session plays. How to write the tags line and run a session: [sessions.md](sessions.md).

## Rules

Line 1 of `data\isaac_test_framework\save<slot>.dat` in the game folder (the vanilla `SaveData` file of the save slot played), written before launch:

- `tags a,b` (commas or spaces): every test that has one of the tags; `tags all`: every test but the `opt-in` ones.
- Empty line, or no file: every test but the `opt-in` ones and the `exit-continue` ones not tagged `new`.
- An `opt-in` test plays only when one of its other tags is named.
- `--update-snapshots` anywhere on the line lets `report.py` replace the snapshots that differ.

`HARNESS START` logs the line; a skipped test logs `RESULT <spec> > <test> SKIP <why> (tags '<line>')` and takes no update. The lines below line 1 are the harness's own (`WAIT`, `STUCK`) and never change the tags; `HARNESS START` drops the last session's.

## The tags

Tag a test with its spec's name, `vanilla` or `rehud`, and each manual step it asks for.

- One per spec: `hello`, `engine`, `continue`, `characters`, `esau_jr`, `base_change`, `item_copies`, `regressions`, `revive`, `flip` (Flip and Missing No. on characters other than Tainted Lazarus), `inventory` (recon: Clicker, D4, D4 under TMTRAINER, Genesis).
- `batch-1206`: the recon batch of 2026-12-06 (summoned characters leaving, Strawman's Keeper killed and across a Continue, Birthright on Dead Tainted Lazarus, Dead Tainted Lazarus without a Flip, a Dead Tainted Lazarus Jr.'s Flip without a Continue, an Isaac Jr. with the stored character's items, Esau Jr. after a pedestal walk, Flip chains then Clicker, inventory items) and the Flip tests it turned into assertions.
- `vanilla` (no ReHUD needed) or `rehud` (reads ReHUD).
- `exit-continue`: asks for an Exit & Continue; these tests play last, back to back.
- `walk`: forced pedestal walks (whether a forced walk picks up the item is unobserved until a `walk` session). `drop`: asks for a drop press.
- `new`: an `exit-continue` test the empty line still plays. Set it until the test has passed in game, and again whenever its steps or assertions change.
- `opt-in`.
- `rehud-2.8`: ReHUD 2.8's final build.
- `rehud-rework`: recon for ReHUD matching a character back from Exit & Continue by its owned items.
- `seed`: what the `seed` command does.
- `recon`: one recon test per character (Isaac, Tainted Isaac, Jacob and Esau, The Forgotten, Tainted Forgotten, Tainted Lazarus, Tainted Jacob); tagged `vanilla` too, as they read no ReHUD.
- `stored-character`: snapshot tests of a stored Esau Jr. or Flip character through Clicker, ChangePlayerType and losing Esau Jr.

## What each line plays

From the runner's plan (`dry.plan`): the tests, the Exit & Continues asked of the player, the pedestal walks (forced by the harness, nothing asked), and the worst case: the updates when every test with a limit runs to it (`HARNESS DONE` included; 30 updates a second; menu time for the Continues not counted). A test without a limit has no cap of its own: each of its waits gives up after at most 600 updates, an Exit & Continue after 9000, except a `revive` test on the death certificate, which waits for its new game (updates stop there, session 3c), so no limit counts.

| Tags line | Tests | Exit & Continues | Walks | Worst case, tests with a limit | Tests without a limit |
|---|---|---|---|---|---|
| (empty) | 88 | 0 | 4 | 27821 updates (15.5 min) | 30 |
| `tags all` | 128 | 40 | 6 | 66521 (37.0 min) | 33 |
| `base_change` | 15 | 7 | 0 | 9531 (5.3 min) | 3 |
| `batch-1206` | 19 | 3 | 2 | 13731 (7.6 min) | 0 |
| `characters` | 23 | 9 | 0 | 14111 (7.8 min) | 3 |
| `continue` | 18 | 17 | 2 | 16401 (9.1 min) | 3 |
| `drop` | 3 | 0 | 0 | 1336 (0.7 min) | 0 |
| `engine` | 5 | 0 | 0 | - | 5 |
| `esau_jr` | 47 | 7 | 4 | 20341 (11.3 min) | 13 |
| `exit-continue` | 40 | 40 | 2 | 38701 (21.5 min) | 3 |
| `flip` | 5 | 0 | 0 | 3246 (1.8 min) | 0 |
| `hello` | 3 | 0 | 0 | 446 (0.2 min) | 2 |
| `inventory` | 4 | 0 | 0 | 2401 (1.3 min) | 0 |
| `item_copies` | 4 | 0 | 0 | - | 4 |
| `recon` | 34 | 31 | 2 | 33736 (18.7 min) | 0 |
| `regressions` | 6 | 0 | 0 | 1251 (0.7 min) | 0 |
| `rehud` | 70 | 7 | 2 | 20816 (11.6 min) | 26 |
| `rehud-2.8` | 19 | 1 | 2 | 8026 (4.5 min) | 0 |
| `rehud-rework` | 3 | 3 | 2 | 4401 (2.4 min) | 0 |
| `revive` | 7 | 0 | 0 | 4693 (2.6 min) | 1 |
| `seed` | 1 | 0 | 0 | 446 (0.2 min) | 0 |
| `stored-character` | 12 | 0 | 0 | 5341 (3.0 min) | 0 |
| `vanilla` | 60 | 33 | 4 | 46906 (26.1 min) | 7 |
| `walk` | 3 | 1 | 6 | 4801 (2.7 min) | 0 |
