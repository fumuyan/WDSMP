# RDDL chapters (t5) — implementation & validation notes

- Task: t5 (`rddl-rest`), team `dialect-closure`, member `rddl`
- Date: 2026-12-28
- Contract: `DIALECT-CLOSURE-CONTRACT.md` v1.1 §3 D07 (RDDL 2.0), §4.2 (marker
  discipline), §6.4 (shared constants), §8 (control-layer phase signals)
- Pilot (t4): `10-combat`, see `rddl-pilot-10-combat-notes.md`
- Status: implementation + self-validation done. Independent verification
  (G1–G8) is **not** claimed here (verifier ≠ implementer).

## 1. Delivered

One self-contained `[随机] RDDL` block was appended (append-only; existing blocks
untouched) to each of the 22 remaining chapter rule sources:

`2-rules-chain`, `3-stacking`, `4-zoc`, `5-leaders`, `6-command`, `7-movement`,
`8-hidden`, `9-expulsion`, `11-combat-mods`, `12-combat-result`, `13-artillery`,
`14-charge`, `15-fortifications`, `16-vedettes`, `17-supply`, `18-vehicles`,
`19-reinforcements`, `20-march-orders`, `21-morale`, `22-recovery`,
`23-weather`, `24-cards`.

Each block is a single `domain` + canonical RDDL 2.0 `non-fluents` block
(objects/static data) + `instance`, all with:

* `requirements = { reward-deterministic }`;
* `//` comments only; no PDDL top-level forms;
* single action layer (`max-nondef-actions = 1` in the instance); no `:levels`,
  no concurrency, no partial observability;
* at least one stochastic CPF: `Discrete(die-face, @d1..@d6 : 1/6)` for the D6
  entropy/roll where the rule uses a D6, `Bernoulli(p)` for binary rule checks
  (5/6 leader checks, AV/6 initiative, 1/6 fortification, 1/2 vehicle fates,
  1/2 no-path, 2/6–3/6 reorg elimination), and deterministic `KronDelta` for
  bool/int CPFs; real-valued deterministic CPFs are plain expressions (the
  reference simulator's `KronDelta` accepts bool/int, real CPFs are Dirac-valued
  expressions such as Reservoir's `rlevel'`).

New validation assets: `tools/rddl_pilot/check_all_rddl.py` and
`tools/rddl_pilot/RddlSmokeSim.java` (random-legal-action smoke through the
reference `ActionGenerator` + `Simulator`).

Total RDDL code in the 23 chapters: 5257 lines / 196069 chars (including the
t4 pilot block: 576 lines / 16766 chars).

## 2. Chapter mapping (key mechanics in each RDDL block)

| chapter | RDDL domain | key rules encoded | RDDL `[不可落域]` markers |
|---|---|---|---|
| 2-rules-chain | `rules-chain-2` | day/night phase chain (42 phases, 42 next edges as non-fluent data), unique current phase, advance-phase along the chain, roll-d6 entropy | — |
| 3-stacking | `stacking-3` | phase-end stacking check with RDDL `sum` aggregates: vehicle/no-stack (3.3), total caps 2/3/5 (3.21), officer infantry cap 3/2 (3.22), vedettes <= 3 (3.24) | — |
| 4-zoc | `zoc-4` | ZOC/EZOC inlined; must-stop (4.31), vehicle-blocked, leader-blocked (4.32); forced-attack audit at combat-done (4.4) | — |
| 5-leaders | `leaders-5` | 5/6 vs 1/6 leader capture/retreat checks with one shared Bernoulli intermediate; off-map/captured state; alternative officer returns at return-turn with AV −1 | — |
| 6-command | `command-6` | assign-command-points (cp budget, range 4, commander), officer/unit initiative checks (AV/6, low-morale AV−1), in-command closure (same-org in range 3), OOC/checked/passed/failed/reorg-ooc flags, command-phase reset | — |
| 7-movement | `movement-7` | begin-move-phase MP reset; move-one-hex, road-normal, road-march (0.5 MP, no stacking/road-march pass), move-minimum (first move, cost > MP), declare/end road-march; real MP arithmetic | — |
| 8-hidden | `hidden-8` | public hidden/revealed transitions: LOS reveal at combat start, EZOC recon reveal for light cavalry/vedette, re-hide unaffected at combat end; hidden/revealed exclusivity | 8.1→2.1, 8.2→2.2 |
| 9-expulsion | `expulsion-9` | expel ratio (vedette or attack/defense ≥ 5), MP cost, reveal both, success move/expelled/retreat-pending/expelled-count, failure road-march off + movement-ended + must-attack; 9.21 max 2 | 9.12→2.1 |
| 11-combat-mods | `combat-mods-11` | commit-guard once/side (column-shift +1), guard-morale trigger/pending, guard-morale-penalty −4 morale once (pending/done/exempt) | — |
| 12-combat-result | `combat-result-12` | crt table lookup; apply-result Ae/Ar*/De/Dr*/Sk/Ex (one-shot per pair); guard-morale pending; retreat 1 hex/step with inlined EZOC-nonvedette; surrounded no-path (reduced/blocked: fair 1/2 wait/eliminate); advance; resolve-melee; retreat-distance | — (NOTICE §1.10/§1.12 suspended in comments) |
| 13-artillery | `artillery-13` | begin-bombard-phase clearing; bombard with range/LOS/terrain/road-march/isolated-EZOC/target rules and bomb-table lookup; counter-battery in reaction phase; hold-ground / low-morale with AV/6 Bernoulli (Dr→R1); one result per hex | — |
| 14-charge | `charge-14` | roll-charge stores D6 in per-unit `charge-roll` (enum roll, uniform Discrete) + has-charge-roll; charge with all 14.1/14.22/14.3 guards and charge-table lookup; Ae/Pr/OR effects; charged/charged-unit/mp=0 | — |
| 15-fortifications | `fortifications-15` | build-fortification with >= 2 unmoved infantry via sum; build-fortification-roll 1/6 complete vs 5/6 building (Bernoulli); fortification/building exclusivity; castle-active/defense documented | — |
| 16-vedettes | `vedettes-16` | create-vedettes (light cavalry → pool, vedettes → map), create-mixed-vedettes flip; reassemble (pooled mother returns, MP = vedette MP − 1, vedettes → pool, accepted propagation); reassemble-mixed-vedettes; pool/map exclusivity | — (NOTICE §1.1 suspended) |
| 17-supply | `supply-17` | in-supply-normal inlined (path <= 14, terrain-ok, path not enemy-blocked, source or supplying train); resolve-supply sets out-of-supply by normal supply (auto-supply consumed via 17.3), expire-auto-supply; D6 entropy | — (NOTICE §1.9 suspended) |
| 18-vehicles | `vehicles-18` | deploy-pontoon (both ends not enemy-occupied, slope/road, snowstorm/frost/snow/pontoon-forbidden/fire, road-march), restore-pontoon (non-EZOC end); vehicle fate 1/2 capture vs destroy (captured pontoon/train marks), pontoon fate (1/2, friendly-at-end exception in the CPFs), displace-vehicle-retreat (only unblocked adjacent hex is friendly vehicle → destroy + waiting) | — |
| 19-reinforcements | `reinforcements-19` | begin-reinforcement-phase clears surcharge/prior cost; enter-reinforcement (entry-open/delayed/arrival turn, entry-unblocked/entry-hex, hex-cost + entry-surcharge), enter-reinforcement-stack (prior cost), enter-reinforcement-vedettes (light cavalry → pool, vedettes on map), delay-reinforcement-group (all-or-none), reroute-reinforcement (blocked-entry + nearest-open-entry data); real cost state | — (NOTICE §1.3 suspended) |
| 20-march-orders | `march-orders-20` | issue-march-order (game-start, once/side, town/bridge), issue-night-march-order (pending), activate-night-orders (replace target, clear used-night), cancel-march-order (reached/adjacent-enemy/command), issue-general-retreat (once, clear orders/exemptions, turn), release-general-retreat (per-unit, non-low-morale, in-command, after a turn or adjacent enemy) | 20.21→2.1 |
| 21-morale | `morale-21` | record-casualty once per eliminated combat unit; casualty-marker += full-strength-count(u); casualty-recorded; supply-cut/canceled-order trigger inputs; D6 entropy | — (NOTICE §1.7 suspended) |
| 22-recovery | `recovery-22` | begin-recovery/reorg phases; recover-unit (printed-av/6 Bernoulli, waiting→recovered/reduced/tested); night auto recovery; reorganize (2 recovered combat units, can-reorganize, count>=2, not EZOC; move to leader hex, casualty markers decrease, recorded clear, non-commander leader ooc/reorg-ooc); low-morale reorg checks 2/6 or 3/6; clear-reorg-ooc; vedette-to-waiting | — (NOTICE §1.6 suspended) |
| 23-weather | `weather-23` | current weather one-hot; weather-effect table; extinguish-fire when current weather has extinguishes-fire; control-set-weather / control-ignite-fire; D6 entropy roll-weather-die | — (NOTICE §1.11 suspended) |
| 24-cards | `cards-24` | begin-card-phase reset; draw-card deck→hand; play-card (normal) / play-mode-card / play-tactical-card-combat with type, night reward-card, once-per-phase guards; side MP overwrite from card, VP score, discard unless long-term; combat begin clears tactical flag; phase-end must-have-played constraint for non-first-round active sides | 24.22→2.1, 24.2→2.8 (NOTICE §1.8 suspended) |

Markers inside RDDL blocks total **7**; all cite existing NOTICE §2.x:
`10.33→2.2`, `20.21→2.1`, `24.22→2.1`, `24.2→2.8`, `8.1→2.1`, `8.2→2.2`,
`9.12→2.1`. No RDDL marker cites §1.x. Natural-language issues are handled as
conservative comments in the blocks (§1.1, §1.2, §1.3, §1.4, §1.5, §1.6, §1.7,
§1.8, §1.9, §1.10, §1.11, §1.12 as copied above); they are not `[不可落域]`.

## 3. Design patterns shared by the 22 blocks
* **Self-contained**: objects and static predicates are in a `non-fluents` block
  (canonical RDDL 2.0); instances give a small pilot scenario per chapter. No
  PDDL declaration layer is merged; RDDL track is self-contained per contract §5.
* **Derived predicates inlined**: RDDL 2.0 has no derived-fluent readable by
  state-action-constraints; intermediate fluents are evaluated after action
  choice. All PDDL derived predicates (must-pre-retreat, ezoc, effective-in-
  command, stack-legal, can-bombard, can-advance, retreat-blocked, can-charge,
  etc.) are expanded at use sites; several are documented as data/comments when
  they are consumed only by other chapters (e.g. `may-move`, `can-advance`).
* **One shared stochastic draw**: where several state CPFs depend on one random
  check, the draw is an `interm-fluent` (`check-move`, `roll-success`,
  `roll-success-low`, `build-success`, `fate-captured`, `recover-success`,
  `reorg-kill-*`, `hold-success*`, `retreat-survives`, `expel-success`) evaluated
  once per step and read by the state CPFs. Enumerated die-face values use
  `types { die-face : { @d1, ..., @d6 }; }` / `roll : { @r1..@r6 }` and are
  mapped to `_shared.rules.md` die-face/roll constants in the block comments.
* **Phase/control interface**: phase flags are state fluents; `control-*`
  action fluents are the NOTICE §5.2 / contract §8 control-layer interface (not
  rule actions). Decision rules of each chapter are in `state-action-constraints`.
* **Numeric**: integer/real state fluents for MP, cp, turn, casualty markers,
  morale/column shift, entry costs, VP/score, distance; RDDL aggregates `sum`,
  `count`-style expressions via `sum_{...} [ if ... then 1 else 0 ]` for
  stacking, card costs and reorganization casualty writes.
* **Error-free real-valued CPFs**: real fluents (MP / entry costs / side MP /
  score) use plain deterministic expressions (not `KronDelta`, which the
  reference simulator restricts to bool/int). This was verified by dynamic runs.

## 4. Validation evidence (self-check; reproducible)

Toolchain: official Java RDDLSim, GitHub `ssanner/rddlsim` master commit
`97684e11e9cf1c709f021764a6b479283823775b` (2024-03-18), archive SHA-256
`970F98B757A701E951FA8C779A9D5368B2FA16DEFF9AA173D5C94D7A83933633`, Temurin JDK
21, `javac --release 8`. Fetch/compile commands are in `tools/rddl_pilot/README.md`.

```powershell
# source-level + rddlsim checks over every chapter
python tools/rddl_pilot/check_all_rddl.py --rddlsim-home <rddlsim-master> --smoke-seeds 12345,777
# t4 pilot's action-level harness (still green)
python tools/rddl_pilot/run_pilot_check.py --rddlsim-home <rddlsim-master> --samples 1200
```

Results (2026-12-28):

* `rule_source.validate`: all 24 rules files (23 chapters + `_shared`) pass,
  no `invalid_blocks`.
* `rule_source.triage` in memory: **23 chapters, all `required_missing == []`**,
  `[随机] RDDL` present in every chapter. (This snapshot includes the other
  teammates' dialect blocks; the generated `dialect-triage.*`/backlog files are
  not overwritten by this task and should be refreshed at closure.)
* Every chapter has exactly one `[随机] RDDL` block; all blocks balanced after
  comment stripping; markers valid (7 RDDL markers, all NOTICE §2.x).
* `rddl.validate.DynamicValidator`: **23/23 chapters** parsed, instantiated,
  intermediates/CPFs and reward evaluated for two NOOP steps (exit 0).
* `RddlSmokeSim`: **22 chapters × 2 seeds (12345, 777) = 44 random-legal-action
  runs passed**; the pilot 10-combat was handled by `CombatPilotCheck` in t4
  (76 passed / 0 failed, D6 counts 209/188/202/208/208/185 over 1200 samples).
  Additional manual seeds 777 and 2026 were run over all 22 chapters before
  landing the blocks (all 44 passed) — see tool README for the recorded commands.
* All 22 chapter blocks were also individually checked by `DynamicValidator`
  before appending (same toolchain), then the extracted-from-source copies were
  checked again by `check_all_rddl.py` after appending (source of truth is the
  rules file, not a separate .rddl).

## 5. Known scope limits / approximations (documented in block comments)

These are modelling scope limits or data/control-layer boundaries, **not**
hidden gaps; they are not written as `[不可落域]` unless a NOTICE §2.x ceiling
applies (the 7 markers above).

* 2: the next-chain is non-fluent data; no rule action beyond advance/roll.
* 3: stacking only checked when `phase-end` is true; transient 16.12 overstack
  window is NOTICE §1.1 suspended (comment).
* 4: `move-unit`/`mark-attacked` are the public movement/attack vocabulary of
  this chapter; 4.4 audit is enforced; enemy-occupied entry is a conservative
  precondition; ZOC/EZOC formulas are inlined with same-side data.
* 5/6: 21.2 low-morale AV−1 variants are explicit extra actions; derived
  can-move/can-advance etc. are consumer interfaces documented in comments.
* 7: may-move, night-move-allowed, march-step/allowed data, road/trail terrain
  cost and blocked data are non-fluents (chapters 4/6/20/control layer).
  `stacked-move` is data for 7.53; no separate road-march-passing CPF beyond
  the constraint.
* 8: hidden information is NOTICE §2.1 ceiling (marker 8.1); stack "top unit"
  is §2.2 (marker 8.2); only public hidden/revealed state is modelled. LOS
  geometry is precomputed data; recon-table lookup is control-layer data.
* 9: battle ratios/defense strengths are data; recon-table random draws not
  modelled beyond D6 entropy; reveal is public state (marker 9.12).
* 11: combined-arms/Napoleon shift derived predicates and 11.1 modifiers are
  documented/consumed via strength/column data; guard morale pending is set by
  a control trigger here and by 12's apply-result in 12.
* 12: full CRT/melee tables are data; 16.24 vedette stack result propagation is
  in the 16/12 interface comments rather than extra CPFs; Ex is simplified to
  both-eliminated (NOTICE §1.10 suspended); 12.32/12.33 are NOTICE §1.12
  suspended; surrounded/blocked-by-units are precomputed data (NOTICE §2.5 is a
  PDDL precompute boundary; RDDL carries it as problem data per §5.1).
* 13: complete column×D6 table is data and `bombard` takes the matched result
  (table existence constraint); weather/terrain strength modifiers are data;
  hold-ground uses Bernoulli AV/6 (or (AV−1)/6 low-morale).
* 14: charge-table is data; `roll-charge` stores D6 in `charge-roll`; weather/
  terrain/fire flags are non-fluents; 14.2 result check uses the table lookup.
* 15: `castle-active`/`castle-defense` are documented derived predicates (not
  separate CPF nodes); 15.31/15.33 modifiers are data/actions as above.
* 16: `reorganize-vedette` fixed-arity expansions (0–3 vedettes) share the base
  reassemble transitions; 16.22 transient cap is NOTICE §1.1; 16.24 result
  propagation is the 12 interface comment; accepted propagation implemented.
* 17: in-supply-normal is inlined (two sites) and paths/sources/trains are data;
  17.41/18.21 allocation ambiguity NOTICE §1.9 suspended; auto-supply expire
  CPF implemented (no primed constraint).
* 18: enemy-occupied/ezoc__vehicles/retreat-blocked/edge/terrain data are
  non-fluents; victory points on captured trains are NOTICE §5.1 data (not a
  separate VP counter in this block); friendly-at-bridge-end exception is
  encoded in the fate CPFs.
* 19: entry-hex/entry-unblocked/entry-available/nearest-open-entry/costs are
  data; 19.31 tie/nearest ambiguity NOTICE §1.3 suspended; no 19.32 extra.
* 20: hidden march-order target is NOTICE §2.1 (marker 20.21); 20.22 path/
  slowest rule is chapter 7/control data (NOTICE §1.4 comment); general-retreat
  release per-unit (NOTICE §1.5 comment); 20.52 exit-map and 7-move coupling
  are not separately re-encoded here (the public order/retreat state is).
* 21: low-morale-formation/low-morale-unit derived predicates are documented
  and consumed via data/22; small-formation threshold NOTICE §1.7 suspended;
  record-casualty is the only rule action (as in the source chapter).
* 22: reorganize base (2 combat units) and low-morale checks/clear-ooc/vedette-
  to-waiting are encoded; reorganize-vedette1/2/3 are noted as fixed-arity
  expansions; 22.24 vedette OOC exception/failure timing NOTICE §1.6 suspended;
  recover-unit probability uses printed AV / 6 via a Bernoulli intermediate.
* 23: current weather/effect table and extinguish/ignite/set-weather actions
  encoded; full 23.11/23.12 persistence and 23.14/23.16 timing are data/control
  layer and NOTICE §1.11 suspended; fire-los-blocked/fire-* forbidden are
  derived from fire + between in other chapters (documented).
* 24: deck/hand hidden information is NOTICE §2.1 (marker 24.22); shuffle/
  deck order is NOTICE §2.8 (marker 24.2); card text effects are data
  (NOTICE §2.9 is a PDDL/translation boundary, not a dialect ceiling); 24.31/
  24.33/24.36 interaction is NOTICE §1.8 suspended and conservatively encoded
  as separate card-played / combat-card-played flags; first-round exception is
  data (`first-round(side)`) and the phase-card-end obligation constraint is
  present. The pilot instance sets first-round(red/blue) true to keep random
  smoke from hitting the normative end-of-phase obligation.

## 6. For closure / independent verification

* Re-run `python tools/rule_source.py triage domain/chapter --json-out … --md-out …`
  and the backlog generator to refresh generated files (this task deliberately
  did not overwrite shared generated artifacts).
* Run G1 (validate), G3 (marker discipline — 7 RDDL markers listed above),
  G4 (profile lint, expected to be the new `tools/validate_dialects.py`),
  G5 (track generation / `--check`), G6 independent semantic sampling, G7
  control layer, G8 docs. RDDL track outputs: 23 `.rddl` files, one per chapter,
  generated by the track generator from the `[随机] RDDL` blocks (self-contained;
  do not merge PDDL declaration layers).
* Suggested independent probes for RDDL: extract each block as this task's
  `check_all_rddl.py` does; compare `phase-*`/`control-*` actions to contract §8;
  run the RDDL 10-combat `CombatPilotCheck` harness and the all-chapter
  `RddlSmokeSim` on the verifier's own rddlsim build; check marker reasons are
  consistent with NOTICE §2.1/2.2/2.8.
