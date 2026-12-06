local TechTree = require("techtree")

table.insert(Assets, Asset("ATLAS", "images/kaltsit_crafting.xml"))

AddTechBranch("KALTSIT_INTELLECT")
AddTechRequirement("KALTSIT_INTELLECT_ONE", "KALTSIT_INTELLECT", 1)
AddPrototyperTree('KALTSIT_INTELLECT_0', {
    SCIENCE = 3,
    MAGIC = 2,
    CARTOGRAPHY = 2,
    SEAFARING = 2,
    BOOKCRAFT = 1,
    KALTSIT_INTELLECT = 1,
})
AddPrototyperTree('KALTSIT_INTELLECT_1', {
    SCIENCE = 3,
    MAGIC = 3,
    CARTOGRAPHY = 2,
    SEAFARING = 2,
    BOOKCRAFT = 1,
    CARPENTRY = 3,
    KALTSIT_INTELLECT = 1,
})
AddPrototyperTree('KALTSIT_INTELLECT_2', {
    SCIENCE = 3,
    MAGIC = 3,
    CARTOGRAPHY = 2,
    SEAFARING = 2,
    BOOKCRAFT = 1,
    CARPENTRY = 3,
    ANCIENT = 4,
    CELESTIAL = 3,
    KALTSIT_INTELLECT = 1,
})

AddPrototyperDef("kaltsit_esperanta_prototyper", {
    icon_atlas = "images/kaltsit_crafting.xml",
    icon_image = "station_intellect.tex",
    is_crafting_station = true,
    filter_text = STRINGS.UI.CRAFTING_FILTERS.KALTSIT_INTELLECT,
    skip_default_station_focus = true,
})

local PROTOTYPER_TAGS = { "prototyper" }

local function CanUseExternalPrototyper(builder, inst)
    return inst ~= nil
        and inst:IsValid()
        and inst:HasTags(PROTOTYPER_TAGS)
        and not inst:HasOneOfTags(builder.exclude_tags)
        and not inst:HasTag("kaltsit_esperanta_prototyper")
        and inst.components.prototyper ~= nil
        and (inst.components.prototyper.restrictedtag == nil
            or builder.inst:HasTag(inst.components.prototyper.restrictedtag))
        and inst.components.prototyper:CanUsePrototyper(builder.inst)
end

local function FindExternalPrototyper(builder)
    local x, y, z = builder.inst.Transform:GetWorldPosition()
    local ents = TheSim:FindEntities(x, y, z, TUNING.RESEARCH_MACHINE_DIST, PROTOTYPER_TAGS, builder.exclude_tags)

    for _, ent in ipairs(ents) do
        if CanUseExternalPrototyper(builder, ent) then
            -- FindEntities is distance ordered; vanilla builder also uses the first valid station.
            return ent
        end
    end
end

local STATION_ONLY_TECH = {
    CARTOGRAPHY = true,
    ANCIENT = true,
    CELESTIAL = true,
}

local function ShouldMergePersonalTech(station, native, tech)
    local def = PROTOTYPER_DEFS ~= nil and PROTOTYPER_DEFS[station.prefab] or nil
    if def ~= nil and def.is_crafting_station and STATION_ONLY_TECH[tech] then
        return (native[tech] or 0) > 0
    end
    return true
end

local function UsesIntellectTech(builder, recipe)
    local intellect = builder.inst.prototyper_ent
    local station = builder.current_prototyper
    if intellect == nil or not intellect:IsValid() or intellect.components.prototyper == nil
        or station == nil or not station:IsValid() then
        return false
    end
    if station == intellect then
        return true
    end
    if recipe.manufactured or builder.station_recipes[recipe.name] ~= nil
        or (recipe.station_tag ~= nil and station:HasTag(recipe.station_tag))
        or station.components.prototyper == nil then
        return false
    end
    local personal = intellect.components.prototyper.trees
    local native = station.components.prototyper.trees
    local needs_intellect = false
    for _, tech in ipairs(TechTree.AVAILABLE_TECH) do
        local required = recipe.level[tech] or 0
        local available = builder.accessible_tech_trees[tech] or 0
        if required > available then
            return false
        end
        -- 保留原版和其他模组的永久、临时科技加成，包括刚在制作中消耗的加成。
        local personal_level = ShouldMergePersonalTech(station, native, tech) and (personal[tech] or 0) or 0
        local bonus = available - math.max(personal_level, native[tech] or 0)
        if required > (native[tech] or 0) + bonus then
            needs_intellect = true
        end
    end
    return needs_intellect
end

AddClassPostConstruct("components/builder_replica", function(self)
    if not self.inst:HasTag("kaltsit_esperanta") then
        return
    end
    ArkHookFunction(self, "SetCurrentPrototyper", function(next, self, station)
        local builder = self.inst.components.builder
        local intellect = self.inst.prototyper_ent
        if builder ~= nil and builder._kaltsit_evaluating_tech and station ~= nil
            and station == builder.current_prototyper and intellect ~= nil and intellect:IsValid()
            and intellect.components.prototyper ~= nil and station ~= intellect then
            -- 原版已复制实体科技，此处合并后再由原版计算临时加成、比较变化并同步。
            local native = station.components.prototyper ~= nil and station.components.prototyper.trees or nil
            local personal = intellect.components.prototyper.trees
            local trees = builder.accessible_tech_trees
            for _, tech in ipairs(TechTree.AVAILABLE_TECH) do
                if native == nil or ShouldMergePersonalTech(station, native, tech) then
                    trees[tech] = math.max(trees[tech] or 0, personal[tech] or 0)
                end
            end
        end
        return next(self, station)
    end)
    ArkHookFunction(self, "OpenCraftingMenu", function(next, self, ...)
        local builder = self.inst.components.builder
        if builder == nil or not builder._kaltsit_auto_selecting then
            return next(self, ...)
        end
    end)
end)

AddComponentPostInit("builder", function(self)
    if not self.inst:HasTag("kaltsit_esperanta") then
        return
    end
    ArkHookFunction(self, "EvaluateTechTrees", function(next, self)
        local intellect = self.inst.prototyper_ent
        if intellect == nil or not intellect:IsValid() or intellect.components.prototyper == nil then
            return next(self)
        end
        if self.inst.player_classified ~= nil and not self.inst.player_classified.iscraftingenabled:value() then
            return next(self)
        end
        local requested = self.override_current_prototyper
        local automatic = self._kaltsit_auto_selecting == true or not CanUseExternalPrototyper(self, requested)
        local station = automatic and (FindExternalPrototyper(self) or intellect) or requested
        self.override_current_prototyper = station
        local was_evaluating = self._kaltsit_evaluating_tech
        local was_auto_selecting = self._kaltsit_auto_selecting
        self._kaltsit_evaluating_tech = true
        self._kaltsit_auto_selecting = automatic

        local ok, err = xpcall(function()
            return next(self)
        end, debug.traceback)

        self._kaltsit_evaluating_tech = was_evaluating
        self._kaltsit_auto_selecting = was_auto_selecting
        if automatic and self.override_current_prototyper == station then
            self.override_current_prototyper = nil
        end
        if not ok then
            error(err)
        end
    end)
    ArkHookFunction(self, "ActivateCurrentResearchMachine", function(next, self, recipe, ...)
        -- 兼容旧式皮肤制作调用；没有配方时无法交给需要配方内容的设备结算。
        if recipe ~= nil and not UsesIntellectTech(self, recipe) then
            return next(self, recipe, ...)
        end
    end)
end)

-- 随身木工仍可制作批量材料，实体锯台独有的忙碌动画检查只用于实际设备。
for _, name in ipairs({ "boards_bunch", "cutstone_bunch" }) do
    local recipe = AllRecipes[name]
    if recipe ~= nil and recipe.canbuild ~= nil then
        ArkHookFunction(recipe, "canbuild", function(next, recipe, inst, pt, rotation, station, skin)
            local builder = inst.components.builder
            if inst:HasTag("kaltsit_esperanta") and builder ~= nil and UsesIntellectTech(builder, recipe) then
                station = nil
            end
            return next(recipe, inst, pt, rotation, station, skin)
        end)
    end
end

local function AddKaltsitIntellectRecipe(product, ingredients)
    local name = product .. "_k"
    AddRecipe2(
        name,
        ingredients,
        TECH.KALTSIT_INTELLECT_ONE,
        {
            product = product,
            builder_tag = "kaltsit_esperanta",
            station_tag = "kaltsit_esperanta_prototyper",
            nounlock = true,
            numtogive = 1,
        },
        { "MODS", "CRAFTING_STATION" }
    )
end

-- 注册配方
AddRecipe2("kaltsit_esperanta_purebrilliance", {
    Ingredient("cursed_monkey_token", 10, nil, nil, "cursed_beads1.tex"),
}, TECH.KALTSIT_INTELLECT_ONE, {
    builder_tag = "kaltsit_esperanta",
    station_tag = "kaltsit_esperanta_prototyper",
    nounlock = true,
    product = "purebrilliance",
    description = "KALTSIT_ESPERANTA_PUREBRILLIANCE",
    nameoverride = "KALTSIT_ESPERANTA_PUREBRILLIANCE",
    numtogive = 1,
    no_deconstruction = true,
}, { "MODS", "CRAFTING_STATION" })

AddKaltsitIntellectRecipe("greengem", {
    Ingredient("kaltsit_intellect", 10),
    Ingredient("spoiled_food", 400),
})
AddKaltsitIntellectRecipe("opalpreciousgem", {
    Ingredient("kaltsit_intellect", 10),
    Ingredient("redgem", 1),
    Ingredient("bluegem", 1),
    Ingredient("purplegem", 1),
    Ingredient("greengem", 1),
    Ingredient("orangegem", 1),
    Ingredient("yellowgem", 1),
})

AddKaltsitIntellectRecipe("cotl_trinket", {
    Ingredient("kaltsit_intellect", 10),
    Ingredient("redgem", 1),
    Ingredient("dreadstone", 9),
})

AddKaltsitIntellectRecipe("security_pulse_cage", {
    Ingredient("kaltsit_intellect", 20),
    Ingredient("opalpreciousgem", 1),
    Ingredient("moonrocknugget", 9),
    Ingredient("thulecite", 16),
    Ingredient("goldnugget", 25),
})

AddKaltsitIntellectRecipe("chestupgrade_stacksize", {
    Ingredient("kaltsit_intellect", 20),
    Ingredient("hivehat", 1),
    Ingredient("spiderhat", 2),
    Ingredient("bundlewrap", 4),
})

AddKaltsitIntellectRecipe("alterguardianhatshard", {
    Ingredient("kaltsit_intellect", 20),
    Ingredient("opalpreciousgem", 1),
    Ingredient("purebrilliance", 9),
    Ingredient("moonglass", 16),
})

AddKaltsitIntellectRecipe("shadowheart", {
    Ingredient("kaltsit_intellect", 100),
    Ingredient("reviver", 1),
    Ingredient("dreadstone", 9),
    Ingredient("horrorfuel", 16),
    Ingredient("nightmarefuel", 25),
})

AddKaltsitIntellectRecipe("kaltsit_neuro_gel", {
    Ingredient("livinglog", 1),
    Ingredient("moonglass", 10),
    Ingredient("pinecone", 10),
})

AddKaltsitIntellectRecipe("kaltsit_tissue_repair_solvent", {
    Ingredient("reviver", 1),
    Ingredient("forgetmelots", 10),
    Ingredient("pinecone", 10),
})


AddCharacterRecipe(
    "mon3tr_signboard",
    { Ingredient("goldnugget", 3) },
    TECH.NONE,
    { placer = "mon3tr_signboard_placer" },
    { "CHARACTER", "MODS", "STRUCTURES", "LIGHT" }
)

-- 10齿轮, 10绿宝石, 100铥矿
AddCharacterRecipe("life_repairing_units", {
    Ingredient("gears", 10),
    Ingredient("greengem", 10),
    Ingredient("thulecite", 100),
}, TECH.NONE, {
    builder_tag = "kaltsit_esperanta",
    no_deconstruction = true,
})

-- Mon3tr 手持玩偶: 2月球环形山地皮 + 2牛毛 + 2蜘蛛丝
AddCharacterRecipe("mon3tr_handheld_doll", {
    Ingredient("turf_meteor", 2),
    Ingredient("beefalowool", 2),
    Ingredient("silk", 2),
}, TECH.NONE, {
    builder_tag = "kaltsit_esperanta",
})

AddCharacterRecipe("kaltsit_money_power", {
    Ingredient("goldnugget", 99),
}, TECH.NONE, {
    builder_tag = "kaltsit_esperanta",
    no_deconstruction = true,
    atlas = GetInventoryItemAtlas("book_research_station.tex"),
    image = "book_research_station.tex",
}, { "MAGIC" })
