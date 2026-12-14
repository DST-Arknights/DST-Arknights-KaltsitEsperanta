-- 对不支持的语言兜底到英文（DST 原版 ChooseTranslationTable 只回退到 tbl[1]，
-- 但我们用字典键值而非数字索引，非 en/zh 语言会返回 nil 导致崩溃）
local function T(tbl)
    return ChooseTranslationTable(tbl) or tbl["en"]
end

name = T({
    en = "Kaltsit Esperanta",
    zh = "凯尔希 思衡托"
})
version = "2.1.7"

-- 版本更新说明（由发布脚本自动维护，请勿手动编辑）
local UPDATE_EN = [[
v2.1.7 (2026-12-14)
- Fixed Kal'tsit Esperanta's character voices and skill sound effects ignoring the in-game SFX volume slider and pause muting.
- Fixed portable crafting station tech leaking into external crafting stations, preventing unrelated recipes such as map scrolls from appearing there.
---
v2.1.6 (2026-11-29)
- Fixed direct Special Treatment Gun shots damaging allies before healing them. Skill 2 now spares player-built engineering structures.
- Summoned Mon3tr now spares allies when targeting, striking, charging, reflecting damage, or using Double Intimidation.
]]

local UPDATE_ZH = [[
v2.1.7 (2026-12-14)
- 修复思衡托的角色语音与技能音效不受游戏“音效”音量滑块与暂停静音控制的问题。
- 修复靠近外部制作站时随身制作站科技串入、导致地图卷轴等配方异常混入的问题。
---
v2.1.6 (2026-11-29)
- 修复特制治疗枪直击友军时先造成伤害的问题。二技能的拆除效果会避开玩家工程设施。
- 召唤的 Mon3tr 在索敌、爪击、突袭、反伤和双重恐吓时会避开友军。
]]

description = T({
    en = [[An Arknights character mod for Don't Starve Together, featuring Kal'tsit Esperanta, Intellect progression, advanced medical skills, and exclusive equipment. Design: 塔rua; Code: 望月心灵. Requires "Arknights: Nexus". Feedback and discussion: QQ group 696891347.

Current version: ]] .. version .. "\n" .. UPDATE_EN,
    zh = [[饥荒联机版明日方舟角色模组：凯尔希·思衡托。通过「智识」培养解锁进阶技能，使用专属医疗装备。策划：塔rua；代码：望月心灵。需要前置模组 源枢。交流与反馈：QQ群 696891347。

当前版本: ]] .. version .. "\n" .. UPDATE_ZH,
})
author = "望月心灵"
forumthread = "https://github.com/DST-Arknights/DST-Arknights-KaltsitEsperanta/issues"

api_version = 10

dont_starve_compatible = false
reign_of_giants_compatible = false

dst_compatible = true
all_clients_require_mod = true

icon_atlas = "modicon.xml"
icon = "modicon.tex"


server_filter_tags = {"character", "KaltsitEsperanta",  "kaltsit", "arknights", "明日方舟" }
configuration_options = {
    {
        name = "language",
        label = T({
            en = "Text Language",
            zh = "界面文本语言"
        }),
        hover = T({
            en = "Choose the mod's UI text language",
            zh = "选择模组界面文本的语言"
        }),
        options = {{
            description = T({
                en = "Auto (follow game)",
                zh = "自动 (跟随游戏)"
            }),
            data = "auto"
        }, {
            description = T({
                en = "Simplified Chinese",
                zh = "简体中文"
            }),
            data = "zh"
        }},
        default = "auto"
    },
    {
        name = "voice_language",
        label = T({
            en = "Voice Language",
            zh = "配音语言"
        }),
        hover = T({
            en = "Choose Kal'tsit Esperanta's voice language",
            zh = "选择凯尔希·思衡托的配音语言"
        }),
        options = {{
            description = T({
                en = "Chinese",
                zh = "中文"
            }),
            data = "zh"
        }, {
            description = T({
                en = "Japanese",
                zh = "日文"
            }),
            data = "jp"
        }},
        default = "jp"
    },
    {
        name = "skill2_damage_mode",
        label = T({
            en = "Skill 2 Damage Scheme",
            zh = "二技能伤害方案"
        }),
        hover = T({
            en = "Choose Skill 2's base damage. Each Skill 2 level adds 500 base damage.",
            zh = "选择二技能基础伤害方案；二技能每提升一段等级，基础伤害增加500点。"
        }),
        options = {{
            description = T({
                en = "1,000 fixed true damage",
                zh = "固定1000点真实伤害"
            }),
            data = "fixed_1000"
        }, {
            description = T({
                en = "2,000 fixed true damage",
                zh = "固定2000点真实伤害"
            }),
            data = "fixed_2000"
        }, {
            description = T({
                en = "500+3% target max health",
                zh = "500+敌人最大生命值3%"
            }),
            data = "percentage"
        }},
        default = "percentage"
    }, {
        name = "craft_hunger_cost",
        label = T({
            en = "Extra Hunger Cost When Crafting",
            zh = "制作时额外消耗饥饿值"
        }),
        hover = T({
            en = "Hunger is deducted the first time each recipe successfully produces an item; insufficient hunger does not block crafting.",
            zh = "每个配方首次成功生成物品时扣除饥饿值；饥饿值不足时不阻止制作。"
        }),
        options = {{
            description = "0",
            data = 0
        }, {
            description = "1",
            data = 1
        }, {
            description = "5",
            data = 5
        }, {
            description = "10",
            data = 10
        }},
        default = 5
    },
}


mod_dependencies = {
    {["DST-Arknights-Nexus"] = false},
}
