# RDDL pilot checks (10-combat)

This directory holds the reproducible validation for the `[随机] RDDL` pilot block in
`domain/chapter/10-combat.rules.md` (added by task t4, contract
`dialect-closure-contract/1.1` §3 D07 / §4).

## Files

| file | purpose |
|---|---|
| `run_pilot_check.py` | extracts the RDDL block from the rules source, runs the source-level checks, writes the extracted `.rddl`, and (optionally) drives the Java RDDLSim checks |
| `CombatPilotCheck.java` | action-level semantic harness for the official Java RDDLSim parser/evaluator |
| `README.md` | this note: toolchain provenance, commands, last results, limits |

The RDDL source of truth is the rule-source block, not a separate `.rddl` file. The
extracted file is always written to `--out-dir` (default: a fresh temp directory).

## Source-level checks (no external tool needed)

```powershell
python tools/rddl_pilot/run_pilot_check.py
```

They assert:

* `tools/rule_source.py validate` passes for `10-combat.rules.md` (header, block
  grammar, non-empty code, bracket balance, legal tags, marker syntax);
* the chapter contains exactly one `【方言】[随机] RDDL` block;
* the block has balanced `()` / `{}` after `//` comments are stripped;
* every `【不可落域】` marker in the block cites an existing NOTICE §2.x section
  (currently only `10.33 :: ... :: NOTICE 2.2`);
* the in-memory `triage()` row for `10-combat` lists `[随机] RDDL` in
  `required_present` and not in `required_missing` (the generated
  `dialect-triage.*` files are NOT overwritten by this script).

## Toolchain: official Java RDDLSim (RDDL 2.0 / IPPC 2011)

The reference parser + simulator is Scott Sanner's `rddlsim`:

* repository: <https://github.com/ssanner/rddlsim>
* tested commit: `97684e11e9cf1c709f021764a6b479283823775b` (2024-03-18, `Update README.md`)
* archive used: `https://codeload.github.com/ssanner/rddlsim/zip/refs/heads/master`,
  zip SHA-256 `970F98B757A701E951FA8C779A9D5368B2FA16DEFF9AA173D5C94D7A83933633`
* JDK: Eclipse Temurin 21.0.2, compiled with `javac --release 8`

Fetch and extract it somewhere outside the repo, then compile the packages needed by
the validator and the harness (`rddl`, `parser`, `validate`, `sim`, `policy`, `viz`):

```powershell
$p = "C:\path\to\rddlsim-master"
$libs = (Get-ChildItem "$p\lib\*.jar" | ForEach-Object { $_.FullName }) -join ';'
New-Item -ItemType Directory -Force -Path "$p\bin" | Out-Null
$files = @()
foreach ($pat in @('src\rddl\*.java','src\rddl\parser\*.java','src\rddl\validate\*.java',
                   'src\rddl\sim\*.java','src\rddl\policy\*.java','src\rddl\viz\*.java')) {
  $files += (Get-ChildItem (Join-Path $p $pat) | ForEach-Object { $_.FullName })
}
& "$env:JAVA_HOME\bin\javac.exe" --release 8 -nowarn -encoding UTF-8 `
    -classpath "$p\src;$libs" -d "$p\bin" @files
```

Then run the full check:

```powershell
$env:RDDLSIM_HOME = "C:\path\to\rddlsim-master"
python tools/rddl_pilot/run_pilot_check.py --samples 1200
```

(`--rddlsim-home` is equivalent to the env var. Without either, the script runs the
source-level checks and prints `SKIP` for the Java checks. `--out-dir <dir>` keeps the
extracted `.rddl` and compiled harness classes.)

### What the Java checks do

1. `rddl.validate.DynamicValidator <extracted.rddl>` — official parser, domain +
   non-fluents + instance instantiation, derived/intermediate-node ordering, initial
   CPF evaluation, two NOOP policy steps, reward sampling. Must exit 0 and print
   `ROUND END`.
2. `CombatPilotCheck <extracted.rddl> <samples>` — using `rddl.sim.Simulator` +
   `State.checkStateActionConstraints` + `State.computeNextState` + `State._reward`:
   * initial state: `phase-combat-start` on, `die-roll = @d1`, `phase-combat` off;
   * every rule action's legality/illegality in the pilot instance (retreat 1/2 hex,
     trapped-vedette elimination, declare-attack guards for vedette/vehicle/river/
     bridge/frozen/road-march/charged-unit, resolve only when declared+engaged+unresolved);
   * the 16.26 obligation: `control-end-pre-retreat` is illegal while
     `must-pre-retreat` units are not done/eliminated, legal afterwards; the
     `phase-pre-retreat-end` invariant;
   * CPF transitions: `at`, `eliminated`, `pre-retreat-done`, `declared`, `engaged`,
     `resolved`, `no-pursuit`, phase fluents;
   * `resolve-combat` samples `die-roll` via `Discrete(die-face, @d1..@d6 : 1/6)`;
     `die-roll` is unchanged when no resolve action is chosen;
   * reward shaping: +1 for ending the pre-retreat step, +1 per resolve, +10 for
     ending the combat phase when all declared attacks are resolved (0 if not).

## Last result (2026-12-28, task t4)

Toolchain: rddlsim master `97684e11…`, JDK 21 (`--release 8`).

```
PASS: 10-combat.rules.md: rule_source.validate passes (14 blocks, no invalid blocks)
PASS: extracted RDDL block: 16766 chars, parentheses and braces balanced
PASS: RDDL [不可落域] markers valid and backed by NOTICE §2: 2.2
PASS: 10-combat triage row: required_missing == [] (10 unlandable markers across all dialects)
PASS: rddlsim DynamicValidator: parsed, instantiated, 2 NOOP steps evaluated (exit 0)
die-roll counts over 1200 samples: 209 188 202 208 208 185
PASS: die-roll: every face d1..d6 occurs
PASS: die-roll: each face count within 4 sigma of uniform [148,251]
PASS  reward guard: ending with unresolved declared combat yields 0 (not +10)
SUMMARY: 76 passed, 0 failed
SUMMARY: source checks passed; rddlsim semantic checks passed
```

`rule_source.py validate domain/chapter` over all 24 files: exit 0, no invalid
blocks at that moment (the other 22 missing dialect cells are tracked by the team's
tasks; they are not part of this pilot).

## Modelling notes / limits (see the block comments for the full text)

* Profile: RDDL 2.0, `requirements = { reward-deterministic }`, single action layer
  (`max-nondef-actions = 1`, no `:levels`, no partial observability), `//` comments,
  self-contained `domain` + `non-fluents` + `instance`.
* `die-face : { @d1, @d2, @d3, @d4, @d5, @d6 }` maps to `_shared.rules.md`'s
  `die-face` constants `d1..d6`; the model does not re-declare `result`/`roll`
  (the CRT lookup is chapter 12).
* 10.33 (multi-hex / multi-stack combat) is explicitly `[不可落域]` with
  `NOTICE 2.2`; the rest of the chapter is encoded unit-versus-unit.
* The PDDL derived predicate `must-pre-retreat` and the problem predicate
  `ezoc-nonvedette` are **inlined** at each constraint use site: RDDL 2.0's
  `interm-fluent` is evaluated after the action is chosen (and cleared between
  steps), so it cannot be read by state-action constraints; the frozen contract
  subset has no `derived-fluent` kind. `ezoc-nonvedette` uses the conservative
  reading "enemy non-vedette unit's own hex or an adjacent hex" (so a retreat
  destination occupied by the enemy counts as EZOC).
* `control-begin-pre-retreat` / `control-end-pre-retreat` /
  `control-begin-combat` / `control-end-combat` are the NOTICE §5.2 control-layer
  phase interface modelled as RDDL action fluents, not rule actions. The phase
  state is `phase-combat-start` / `phase-pre-retreat-end` / `phase-combat`.
* NOTICE §1.2 (16.26/12.34 disposition of unretreatable vedettes) and §1.12
  (18.16 "only legal retreat hex") are suspended natural-language issues: the
  block uses the conservative reading and records it in comments; no
  `[不可落域]` marker cites §1.x.
* Reward is documented controller-progress shaping, not the game's score; chapter
  12 owns the CRT and actual result application.

## t5: all chapters (2–24; 10 is the t4 pilot)

`t5` appended one self-contained `[随机] RDDL` block to each remaining chapter
(2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23,
24).  See `domain/chapter/rddl-chapters-implementation-notes.md` for the
per-chapter rule mapping, design patterns, 7 RDDL `[不可落域]` markers
(`8.1→2.1`, `8.2→2.2`, `9.12→2.1`, `10.33→2.2`, `20.21→2.1`, `24.22→2.1`,
`24.2→2.8`), scope limits and the independent-verification checklist.

All-chapter check (source checks + optional rddlsim):

```powershell
$env:RDDLSIM_HOME = "C:\path\to\rddlsim-master"
python tools/rddl_pilot/check_all_rddl.py --smoke-seeds 12345,777
```

This script:

* runs `rule_source.validate` on all 24 rules files and `triage` in memory
  (asserts all 23 rows have `required_missing == []` and `[随机] RDDL` present);
* extracts each chapter's `[随机] RDDL` block to `--out-dir` (default
  `domain/chapter/_rddl_extract/`), checks exactly one block per chapter,
  parens/braces balance and marker syntax/NOTICE backing;
* with `RDDLSIM_HOME` / `--rddlsim-home`: compiles `RddlSmokeSim.java` and runs
  `rddl.validate.DynamicValidator` for every chapter plus a random-legal-action
  smoke (`RddlSmokeSim`, `RandomBoolPolicy` + `ActionGenerator`) for each seed.
  `10-combat` (pilot) is skipped in the random smoke by default because its
  large instance is covered by `CombatPilotCheck`; pass `--smoke-include-pilot`
  to include it.

`RddlSmokeSim.java` (in this directory): `RddlSmokeSim <file.rddl> [instance|-]
[seed]` — loads a self-contained domain+non-fluents+instance file, builds a
`Simulator`, runs `RandomBoolPolicy` for the instance horizon (legal actions are
enumerated through `ActionGenerator.getLegalBoolActionMap`, so any
state-action-constraint violation or EvalException fails the run), and prints
`SMOKE OK <instance> <Result>`.

Last t5 result (2026-12-28, same rddlsim commit, JDK 21 `--release 8`):

```
PASS: rule_source.validate: all 24 rules files pass (no invalid blocks)
PASS: triage: 23 chapters, all required_missing == [], [随机] RDDL present in every chapter
PASS: extracted 23 [随机] RDDL blocks ... (balanced, marker syntax valid)
PASS: compiled RddlSmokeSim.java
PASS: rddl.validate.DynamicValidator: 23 chapters parsed/instantiated/evaluated (NOOP 2 steps, reward)
PASS: random-legal-action smoke: 22 chapters x 2 seeds = 44 runs passed (pilot skipped)
SUMMARY: all checks passed (source + rddlsim)
```

Additional seed runs 777 and 2026 over the 22 new chapters were also all green
before landing the blocks.  The t4 pilot checks remain green: see the t4 section
above (76 passed / 0 failed; die counts 209/188/202/208/208/185).

Note: Python 3.12 + pyrddl 0.1.10 was evaluated during t4 but not used: pyrddl
rejects canonical RDDL 2.0 enum defaults (`default = @d1`) and accepts no
`non-fluents` block omission; the official Java RDDLSim parser is the toolchain
of record here.  RddlSmokeSim and check_all_rddl.py are the t5 additions; they do
not replace the independent G1–G8 verifier.
