# 10-combat RDDL 2.0 pilot — implementation & validation notes

- Task: t4 (`rddl-pilot`), team `dialect-closure`, member `rddl`
- Date: 2026-12-28
- Contract: `DIALECT-CLOSURE-CONTRACT.md` v1.1, §3 D07 (RDDL 2.0), §4.2 (marker
  discipline), §6.4 (shared constants in RDDL), §8 (control-layer phase signals)
- Status: implementation + self-validation done; independent verification (G1–G8)
  is **not** claimed here (verifier ≠ implementer).

## 1. What was delivered

| deliverable | path |
|---|---|
| `[随机] RDDL` rule-source block (source of truth) | `domain/chapter/10-combat.rules.md`, lines 588–1166 (appended, append-only; existing blocks untouched) |
| reproducible check driver | `tools/rddl_pilot/run_pilot_check.py` |
| action-level semantic harness | `tools/rddl_pilot/CombatPilotCheck.java` |
| toolchain / commands / last results | `tools/rddl_pilot/README.md` |
| this note | `domain/chapter/rddl-pilot-10-combat-notes.md` |

The block is one self-contained RDDL 2.0 description: `domain napoleon-combat-10`
+ `non-fluents napoleon-combat-10-pilot-nf` + `instance napoleon-combat-10-pilot`
(it therefore carries its own `domain` and `instance`, plus the canonical RDDL 2.0
non-fluents block for objects/static data). `requirements = { reward-deterministic }`;
single action layer; `max-nondef-actions = 1`; no observations/partial observability;
comments are `//` only.

Generated triage/backlog files were **not** rewritten by this task. An in-memory
`rule_source.triage()` at validation time showed the `10-combat` row with
`required_missing == []` and `[随机] RDDL` in `required_present`; whoever closes the
matrix should re-run `rule_source.py triage --json-out … --md-out …` after all
implementer tasks land.

## 2. Rule coverage (10-combat source → RDDL)

| source block / rule | RDDL elements | validation evidence |
|---|---|---|
| `[派生]` 16.26 `must-pre-retreat` | inlined formula (see §3) used in the `control-end-pre-retreat` guard, the `phase-pre-retreat-end` invariant, and `pre-retreat-eliminate` precondition | trapped vs escapable vs stacked-vedette cases in `CombatPilotCheck` |
| r10.2.1.1 1-hex pre-battle retreat | `pre-battle-retreat(unit, hex)`; CPFs `at'`, `pre-retreat-done'`; constraints: phase-combat-start, at, adjacent, side, unit-type (cavalry/artillery/vedette), ezoc(origin), ~ezoc(dest), ~done | legal red-cav a2→a3, red-art a2→a3; illegal dest-in-EZOC b2→b1 |
| 10.21/16.26 2-hex retreat | `pre-battle-retreat-2(unit, hex)`; exists midpoint check; only cavalry/vedette | legal red-cav a2→a4; illegal when no legal midpoint; illegal for artillery |
| 16.26/12.34 eliminate unretreatable vedette | `pre-retreat-eliminate(unit)`; effect removed from `at`, `eliminated'`, `pre-retreat-done'` | legal for red-ved-b (trapped); illegal for red-ved-g (has escape) and non-vedettes |
| r10.3.1.1 `declare-attack` | `declare-attack(a, d)`; guards: phase-combat, in-contact, ~road-march(a), ~charged-unit(a), ~vedette(a/d), ~vehicle(a/d), ~declared(a,d), river edge only if frozen or bridge; effects `declared'`, `engaged'`, `no-pursuit'` when bridge | legal normal/bridge/frozen pairs; illegal unfrozen-unbridged, vedette target/attacker, vehicle target, road-march, charged-unit, non-contact, double declare |
| r10.4.1 resolve (D6 roll) | `resolve-combat(a, d)`; guards declared+engaged+~resolved; `resolved'`; `die-roll'` = `Discrete(die-face, @d1..@d6 : 1/6)` when a resolve action is chosen, else `KronDelta(die-roll)` | legal once, illegal second time; 1200 samples = 209/188/202/208/208/185; unchanged when no resolve |
| `[约束]` 16.26 phase-end obligation | `phase-pre-retreat-end => forall_u [ MUST(u) => (pre-retreat-done(u) \| eliminated(u)) ]`; plus the same condition as precondition of `control-end-pre-retreat` | `control-end-pre-retreat` illegal at init; legal after eliminating red-ved-b and retreating red-ved-g (blue-ved-h is legally not MUST because stacked with blue-inf-h) |
| 10.33 multi-hex / multi-stack combat | only unit-versus-unit approximation; explicit marker `// 【不可落域】10.33 :: … :: NOTICE 2.2` (first line of the block code) | `rule_source.validate` + marker parse; `NOTICE 2.2` exists |
| 10.32 bridge no-pursuit | `no-pursuit'(?a)` when the attack's two current hexes have `bridge-edge` | red-inf-d → blue-inf-d across bridge sets it; frozen red-inf-f does not |

Phase interface (NOTICE §5.2 / contract §8): state fluents `phase-combat-start`,
`phase-pre-retreat-end`, `phase-combat`; action fluents `control-begin-pre-retreat`,
`control-end-pre-retreat`, `control-begin-combat`, `control-end-combat` are the
externally-timed control actions. They are model-internal stand-ins for the control
loop, not rule actions.

Reward (documented in the block): deterministic shaping only — +1 on
`control-end-pre-retreat`, +1 per `resolve-combat`, +10 on `control-end-combat` when
every declared pair is resolved. Actual score/CRT belongs to chapter 12.

## 3. Design decisions and limits

1. **Derived predicates are inlined.** RDDL 2.0 (IPPC 2011) has no `derived-fluent`
   node readable by `state-action-constraints`; the reference simulator evaluates
   `interm-fluent`s only after the action is chosen and clears them between steps.
   The frozen contract subset lists only `state-fluent | action-fluent |
   interm-fluent | non-fluent`, so `derived-fluent` was not used. `must-pre-retreat`
   and `ezoc-nonvedette` therefore appear as textually identical inlined formulas at
   every use site, with comments saying so. This keeps state-action constraints
   semantically equivalent to the PDDL source.
2. **EZOC conservative reading.** `ezoc-nonvedette(s,h)` is computed as: an enemy
   non-vedette unit is at `h` or adjacent to `h`. Thus the enemy-occupied hex counts
   as EZOC for retreat purposes. This is what makes the b1–b2 pocket elimination
   test work and is a conservative over-approximation of forbidden destinations.
   The formula uses non-fluents `enemy(s1,s2)` (no object-variable inequality is
   needed; RDDL 2.0 expressions compare pvariables, not bare object variables).
3. **Action arity reduced, not rule semantics.** `pre-battle-retreat-2` takes
   `(unit, destination)`; the origin and a legal midpoint are existentially derived
   from `at`/`adjacent` in the precondition. `declare-attack` infers hexes from
   `at`. This keeps the ground action set small enough for the Java evaluator.
4. **10.33 remains a ceiling** (NOTICE §2.2) — declared as the block's only
   `[不可落域]` marker. Natural-language issues §1.2 (16.26/12.34 unretreatable
   disposition) and §1.12 (18.16 only-retreat-hex) are suspended by comment in the
   block with conservative readings; no `[不可落域]` cites §1.x. NOTICE §2.7 is not
   cited by RDDL because NOTICE §0.1's applicability table does not list RDDL for
   that ceiling and the model carries phases as state fluents.
5. **Not modelled here** (other chapters / control layer, not hidden gaps): 10.4
   steps 1–2 strength ratio, terrain modifiers, CRT column lookup and result
   application (chapters 11/12); 10.31 forced-attack audit (4-zoc constraints /
   control layer; the 10 source has no such block); stacking/aggregation identity of
   10.33 (NOTICE §2.2).
6. **Pilot instance** is a validation fixture, not rule data: 24 units, 25 hexes in
   11 disconnected lanes exercising 1/2-hex retreat, successful/trapped vedette,
   normal/bridged/frozen/unbridged river attacks, vedette/vehicle targets,
   road-march/charged attackers, and a stacked vedette (not MUST). It starts in
   `phase-combat-start` with `die-roll = @d1`; horizon 40.

## 4. Validation evidence (self-check, reproducible)

Toolchain: official Java RDDLSim, GitHub `ssanner/rddlsim` master commit
`97684e11e9cf1c709f021764a6b479283823775b` (2024-03-18), archive SHA-256
`970F98B757A701E951FA8C779A9D5368B2FA16DEFF9AA173D5C94D7A83933633`, compiled with
Temurin JDK 21 `javac --release 8`. Exact fetch/compile commands are in
`tools/rddl_pilot/README.md`.

Commands run from the project root:

```powershell
python tools/rule_source.py validate domain/chapter
python tools/rddl_pilot/run_pilot_check.py --rddlsim-home <rddlsim-master> --samples 1200
```

Results:

* `rule_source.py validate domain/chapter`: exit 0; 24 files, no `invalid_blocks`;
  `10-combat.rules.md`: 14 blocks, header ok, no invalid blocks.
* `run_pilot_check.py`:
  * extracted RDDL block: 16766 chars, `()`/`{}` balanced after comment stripping;
  * marker parse: `[{"rule":"10.33","reason":"…","notice":"2.2"}]`, NOTICE §2.2 exists;
  * triage (in memory): 10-combat `required_missing == []`; `[随机] RDDL` present;
    10 `unlandable` markers across all dialects of the chapter (other dialects from
    other owners);
  * `rddl.validate.DynamicValidator`: exit 0, `ROUND END` printed (parse, instantiate,
    derived ordering, initial CPFs, 2 NOOP steps, reward);
  * `CombatPilotCheck`: **76 passed, 0 failed**; die-roll counts over 1200 samples
    `209 188 202 208 208 185` (every face occurs; each within 4σ of uniform
    `[148,251]`; χ² ≈ 2.91, df=5); reward guard for unresolved declared combat → 0.
* A separate earlier check of the same harness repeated the identical die counts,
  confirming the fixed seed/rerunnability.

Note on RDDL 2.0 syntax learned during this pilot (useful for t5):
`exists_{…}` / `forall_{…}` / `sum_{…}` bind looser than `^`/`|` in the reference
grammar, so each aggregate must be parenthesised when used as an operator operand
(otherwise the aggregate swallows the rest of the expression); CPF branches must be
`KronDelta(...)`/distribution expressions, not bare booleans; top-level domain,
non-fluents and instance blocks close with `}` (no semicolon); the reference parser
requires a `non-fluents` block for objects/static values.

## 5. Handoff to t5 (remaining chapters)

Follow the same structure per chapter: one block labelled `[方言] [随机] RDDL` (the
`[随机]` tag is separate from the other tags, per contract §4.1), self-contained
`domain` + `non-fluents` + `instance`, `//` comments, `requirements` restricted to
`reward-deterministic` (add `cpf-deterministic` only if all CPFs are deterministic),
`max-nondef-actions = 1`, `Discrete`/`Bernoulli`… for the chapter's dice/randomness
with enum values mapped in comments to `_shared` constants, phase signals from the
§8 list as state fluents consumed by actions, and `[不可落域]` markers only for
NOTICE §2.x ceilings applicable to RDDL (§0.1 table: notably §2.1/§2.2/§2.8/§2.9;
not §2.7). Derived predicates must be inlined into state-action constraints (see §3).
Pilot-specific harness code should be generalised or cloned per chapter when the
track generator/verifier tasks build `tools/validate_dialects.py` and G4–G6.
