# 凯尔希项目协作约定

## 共享规范与依赖

- 通用 DST 开发规范与工作流按需遵循 `DST-Arknights-AICoding` 的对应 skill；本文件只记录凯尔希项目特有约定。
- 本项目依赖 `DST-Arknights-Nexus`（源枢）；保持 `modinfo.lua` 依赖键和源枢运行时 API 契约，不在本项目复制源枢实现或写入本机路径。

## 入口与玩法范围

- `modmain.lua` 负责 Prefab、双语 PO、语音、配置读取与模块导入。
- `modmain/kaltsit_esperanta_skill.lua`、`kaltsit_mon3tr_skill.lua`、`kaltsit_mon3tr_commands.lua`、`kaltsit_mon3tr_claw.lua` 与 `kaltsit_mon3tr_ui.lua` 维护凯尔希与 Mon3tr 的技能、指令和 UI。
- `modmain/special_treatment_gun.lua`、`special_treatment_bullet.lua`、`tactical_anchor_action.lua`、`kaltsit_intellect.lua`、`kaltsit_esperanta_tech.lua` 与 `kaltsit_animal_affinity.lua` 承载治疗枪、战术锚点、智识、科技与动物亲和玩法。
- 新增或调整玩法时，保持 `modmain.lua` 的 `PrefabFiles`、`modimport`、PO/语音注册及中英文配置说明同步。

## 资源、文案与发布

- 运行时资源位于 `anim/`、`images/`、`sound/` 和 `bigportraits/`；新动画与纹理直接编辑原生格式并输出 `anim/*.zip` / `images/`，临时工作放 `temp/`（不再维护额外的 `animSource/`、`imageSource/` 与 `SCML`；音频工程仍维护 `soundSource/` 与 `sound/` 同步）。
- `languages/` 保存中英文 PO 与语音映射；新增可见文本保持双语键集合与语义一致。
- 直接编辑手排 Steam BBCode `docs/steam-description-steam.txt`（玩家视角，不写内部实现细节），不再经 Markdown 转换。
- 发布入口为 `tools/publish.ps1`（委托源枢统一发布流程）；Agent 执行发布时在 `temp/` 编写 UTF-8 双语摘要，通过 `-Bump <patch|minor|major> -ChangelogFile <路径>` 执行（先 `-DryRun`）。

## 项目专属检查

- 修改技能、装备或 Prefab 后，检查 `modmain.lua` 导入/注册、bank/build/图集资源存在性及双语 PO 同步。
