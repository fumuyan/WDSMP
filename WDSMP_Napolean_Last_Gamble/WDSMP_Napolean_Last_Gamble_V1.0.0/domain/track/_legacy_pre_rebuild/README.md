# 重构前旧 track 产物（仅对照）

本目录保存多方言规则源重构前、旧合并域裁剪生成的轨道文件：

- `classical-domain.pddl`
- `probabilistic-domain.pddl`
- `htn-README.md`

它们在新的 per-track 生成物落地后归档，**不是验收对象**，也不参与 `tools/gen_tracks.py --check`。
新的 10 条轨道生成物在本目录的上一级，按 `classical/`、`numeric/`、`derived/`、`constraints/`、
`ppddl/`、`rddl/`、`hddl/`、`ma-pddl/`、`epddl/`、`pddl-plus/` 分目录保存，扩展名见
`../README.md`。
