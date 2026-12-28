# track

本目录是从 `domain/chapter/*.rules.md` 生成的多方言轨道输出：
**10 条轨道 × 23 章 = 230 个文件**，每章每轨一个文件。

## 生成与检查

```powershell
python tools/gen_tracks.py
python tools/gen_tracks.py --check
```

生成器按契约 `DIALECT-CLOSURE-CONTRACT.md` §5 选择块、合并 `_shared.rules.md` 与章节声明、合成 `:requirements`、处理 `ppddl` 同名替代。轨道文件不写英文生成头；PDDL 系在规则块前保留中文 `;; 规则：` 注释。

## 轨道与扩展名

| 轨道目录 | 方言 | 扩展名 | 说明 |
|---|---|---|---|
| `classical/` | `[经典]` | `.pddl` | PDDL 1.2 + ADL |
| `numeric/` | `[数值]` | `.pddl21` | PDDL 2.1 numeric |
| `derived/` | `[派生]` | `.pddl22` | PDDL 2.2 derived |
| `constraints/` | `[约束]` | `.pddl3` | PDDL 3.0 constraints |
| `ppddl/` | `[随机] PPDDL` | `.ppddl` | PPDDL 1.0 |
| `rddl/` | `[随机] RDDL` | `.rddl` | 自包含 domain/non-fluents/instance |
| `hddl/` | `[HDDL]` | `.hddl` | 自包含 HDDL 1.0 域（HTN 规划） |
| `ma-pddl/` | `[多智]` | `.ma-pddl` | MA-PDDL，`:agents`/`:agent` |
| `epddl/` | `[认知]` | `.epddl` | E-PDDL，`:mep` |
| `pddl-plus/` | `[连续]` | `.pddl+` | PDDL+ |

每个文件名形如 `<章节><扩展名>`，例如 `numeric/10-combat.pddl21`、`rddl/10-combat.rddl`。

没有单独的 `htn/` 轨道：HTN 由 `hddl/`（HDDL 1.0）承载。旧 `htn/README.md` 是重构前说明，已归档到 `_legacy_pre_rebuild/htn-README.md`。

## 生成细节

- `rddl/` 与 `hddl/` 采用规则源中的自包含块，不叠加 `_shared.rules.md`；其余 PDDL 系轨道按 profile 合并声明与规则块。
- `ppddl/` 轨对 14-charge 的 `charge` 按契约 §5.3 1a 取 `[随机] PPDDL` 版，省略同名 `[数值]` 动作。
- `epddl/` 轨补入观察层所需的 `(looking ?i - agent)` 谓词声明；`agent` 按 E-PDDL 内建类型处理。
- 规则源中的 `[不可落域]` 标记只作为闭合证据，不写入轨道文件。

## 验证与边界

- 所有 230 个文件都经过结构/括号检查与方言禁用项检查；
- 23 个 `.rddl` 已通过官方 RDDLSim `DynamicValidator`，并执行随机动作冒烟；10-combat 执行动作级 pilot 检查；
- HDDL、PPDDL、MA-PDDL、E-PDDL、PDDL+、PDDL 2.1/2.2/3.0 的独立 parser/profile lint 仍未补齐（G4/G5）。生成器保证的是按契约的结构合成，不等同于各方言语义验证。
- **跨方言派生依赖**：`classical`、`numeric`、`ppddl` 轨按契约 §5.2 不含 `[派生]` 定义，但部分动作引用了派生谓词（如 `next`、`must-pre-retreat`、`in-supply-normal`、`retreat-blocked`、`is-commander` 等）。这些谓词在这些轨中仍声明为普通 `:predicates`，其真值需由问题数据或控制层补值；若要域内自洽，需要修订契约把 `[派生]` 纳入这些轨。此项留待 G6 语义抽检确认。

## 旧产物

重构前的 `classical/domain.pddl`、`probabilistic/domain.pddl`、`htn/README.md` 已归档到
`_legacy_pre_rebuild/`，仅作对照，不再作为验收对象。
