local common = require("kaltsit_esperanta_common")
local Targeting = common.Targeting

local function CanDamageTarget(attacker, target)
  return Targeting.CanHit(attacker, target)
    and not common.CanHitSpecialTreatmentHealTarget(attacker, target)
end

RegisterInventoryItemAtlas("images/inventoryimages/special_treatment_bullet.xml", "norm_heal_bullet.tex")
RegisterInventoryItemAtlas("images/inventoryimages/special_treatment_bullet.xml", "potent_heal_bullet.tex")
RegisterInventoryItemAtlas("images/inventoryimages/special_treatment_bullet.xml", "regen_heal_bullet.tex")
RegisterInventoryItemAtlas("images/inventoryimages/special_treatment_bullet.xml", "trait_heal_bullet.tex")

-- ============================================================
-- Assets
-- ============================================================
local assets = {
  Asset("ANIM", "anim/special_treatment_bullet.zip"),
  Asset("ATLAS", "images/inventoryimages/special_treatment_bullet.xml"),
}

local function ApplyBulletSlow(target, key, multiplier, duration)
  local locomotor = target.components.locomotor
  if locomotor == nil then
    return
  end
  local tasks = target._kaltsit_bullet_slow_tasks
  if tasks == nil then
    tasks = {}
    target._kaltsit_bullet_slow_tasks = tasks
  end
  if tasks[key] ~= nil then
    tasks[key]:Cancel()
  end
  locomotor:SetExternalSpeedMultiplier(target, key, multiplier)
  tasks[key] = target:DoTaskInTime(duration, function()
    tasks[key] = nil
    if target.components.locomotor ~= nil then
      target.components.locomotor:RemoveExternalSpeedMultiplier(target, key)
    end
  end)
end

local SpawnHitAllyFx = function(target)
  if target and target:IsValid() then
    local fx = SpawnPrefab("special_treatment_bullet_fx_ally")
    if fx then
      fx.Transform:SetPosition(target.Transform:GetWorldPosition())
    end
  end
end

local PlayHitAllySound = function(target)
  if target and target:IsValid() then
    local sound = "dontstarve/impacts/impact_flesh_med_dull"
    if target.SoundEmitter then
      target.SoundEmitter:PlaySound(sound)
    end
  end
end


local SpawnHitEnemyFx = function(target)
  if target and target:IsValid() then
    local fx = SpawnPrefab("special_treatment_bullet_fx_enemy")
    if fx then
      fx.Transform:SetPosition(target.Transform:GetWorldPosition())
    end
  end
end
-- ============================================================
-- Effect interfaces
-- ============================================================

-- ============================================================
-- Ammo definitions
-- ============================================================
-- 每个弹药定义必须提供 OnHealAlly 回调。
-- OnHarmEnemy 为可选，不提供则对敌人无额外效果。
local ammo_defs = {

  -- 普通治疗弹
  {
    name      = "norm_heal_bullet",
    idle_anim = "norm_idle",
    fly_anim  = "norm_fly_loop",
    damage    = 10,
    OnHealAlly = function(attacker, target)
      if target.components.health then
        common.HealTarget(attacker, target, 15, "norm_heal_bullet", false)
      end
      PlayHitAllySound(target)
    end,
  },

  -- 强效治疗弹
  {
    name      = "potent_heal_bullet",
    idle_anim = "potent_idle",
    fly_anim  = "potent_fly_loop",
    damage    = 15,
    OnHealAlly = function(attacker, target)
      local function DoHealTick(remaining)
        if not target:IsValid() then return end
        if target.components.health and not target.components.health:IsDead() then
          if target.components.health.penalty ~= nil
              and target.components.health.penalty > 0 then
            local max_hp = target.components.health.maxhealth
            if max_hp and max_hp > 0 then
              target.components.health:DeltaPenalty(-15 / max_hp)
            end
          end
          common.HealTarget(attacker, target, 15, "potent_heal_bullet", false)
          PlayHitAllySound(target)
        end
        if remaining > 1 then
          target:DoTaskInTime(1, function() DoHealTick(remaining - 1) end)
        end
      end
      DoHealTick(4)
    end,
    OnHarmEnemy = function(attacker, target)
      local function DoDmgTick(remaining)
        if not CanDamageTarget(attacker, target) or target.components.health == nil then return end
        target.components.combat:GetAttacked(attacker, 0, nil, nil, {
          true_damage = 15,
        })
        if remaining > 1 then
          target:DoTaskInTime(1, function() DoDmgTick(remaining - 1) end)
        end
      end
      target:DoTaskInTime(1, function() DoDmgTick(3) end)
    end,
  },

  -- 缓回治疗弹
  {
    name      = "regen_heal_bullet",
    idle_anim = "regen_idle",
    fly_anim  = "regen_fly_loop",
    damage    = 0,
    OnHealAlly = function(attacker, target)
      local function _AddImmunity()
        target._regen_bullet_stacks = (target._regen_bullet_stacks or 0) + 1
        if target._regen_bullet_stacks == 1 then
          target._regen_bullet_had_sleepimmune = target:HasTag("sleepimmune")
          target._regen_bullet_had_webimmune = target:HasTag("webimmune")
          target:AddTag("sleepimmune")
          target:AddTag("webimmune")
        end
      end
      local function _RemoveImmunity()
        if not target:IsValid() then return end
        target._regen_bullet_stacks = math.max(0, (target._regen_bullet_stacks or 1) - 1)
        if target._regen_bullet_stacks == 0 then
          if not target._regen_bullet_had_sleepimmune then
            target:RemoveTag("sleepimmune")
          end
          if not target._regen_bullet_had_webimmune then
            target:RemoveTag("webimmune")
          end
          target._regen_bullet_had_sleepimmune = nil
          target._regen_bullet_had_webimmune = nil
        end
      end
      _AddImmunity()
      local function DoTick(remaining)
        if not target:IsValid() then
          _RemoveImmunity()
          return
        end
        if target.components.health and not target.components.health:IsDead() then
          common.HealTarget(attacker, target, 2, "regen_heal_bullet", false)
        end
        if remaining > 1 then
          target:DoTaskInTime(2, function() DoTick(remaining - 1) end)
        else
          target:DoTaskInTime(2, _RemoveImmunity)
        end
      end
      DoTick(60)
      PlayHitAllySound(target)
    end,
    OnHarmEnemy = function(attacker, target)
      ApplyBulletSlow(target, "kelshi_regen_slow", 0.6, 10)
      if target.components.sleeper then
        target.components.sleeper:AddSleepiness(40, 10)
      end
    end,
  },

  -- 特制治疗弹
  {
    name      = "trait_heal_bullet",
    idle_anim = "trait_idle",
    fly_anim  = "trait_fly_loop",
    damage    = 20,
    OnHealAlly = function(attacker, target)
      if target.components.health then
        common.HealTarget(attacker, target, 30, "trait_heal_bullet", false)
      end
      if target.components.temperature then
        target.components.temperature:SetTemperature(20)
      end
      PlayHitAllySound(target)
    end,
    OnHarmEnemy = function(attacker, target)
      ApplyBulletSlow(target, "kelshi_trait_slow", 0.7, 3)
    end,
  },
}

local ApplySkill2Pause = require("kaltsit_temporary_control").ApplySkill2Pause

local function GetSkill2TrueDamage(attacker, target)
  local true_damage = 2000
  local skill = attacker and attacker.components.ark_skill
      and attacker.components.ark_skill:GetSkill("kaltsit_esperanta_skill2")
  if skill then
    local levelParams = skill:GetLevelParams()
    true_damage = levelParams.damage or true_damage
    local damage_percent = levelParams.damage_percent or 0
    if damage_percent > 0 and target ~= nil
        and target.components.health ~= nil
        and target.components.combat ~= nil then
      local max_health = target.components.health.maxhealth or 0
      true_damage = true_damage + math.ceil(max_health * damage_percent)
    end
  end
  return true_damage
end

local function SetDestroyDamage(inst, attacker, target)
  local true_damage = GetSkill2TrueDamage(attacker, target)
  inst.components.weapon.true_damage = true_damage
end

local function DoSkill2AreaDamage(inst, attacker, target, center, range)
  local combat = attacker and attacker.components.combat
  if combat == nil then return end

  local primary_damage = inst.components.weapon.true_damage
  local stimuli = inst.components.projectile.stimuli
  local targets = Targeting.FindHitTargets(attacker, {
    center = center,
    radius = range,
    -- 主目标已由 projectile:Hit 结算。
    filter = function(source, ent)
      return ent ~= target and ent.components.health ~= nil
        and not common.CanHitSpecialTreatmentHealTarget(source, ent)
    end,
  })
  for _, ent in ipairs(targets) do
    if CanDamageTarget(attacker, ent) and ent.components.health ~= nil then
      attacker:PushEvent("onareaattackother", { target = ent, weapon = inst, stimuli = stimuli })
      -- 百分比伤害逐个取目标最大生命，沿用直击的伤害计算管线。
      SetDestroyDamage(inst, attacker, ent)
      local damage, spdamage = combat:CalcDamage(ent, inst)
      ent.components.combat:GetAttacked(attacker, damage, inst, stimuli, spdamage)
      if CanDamageTarget(attacker, ent) then
        ApplySkill2Pause(ent)
      end
    end
  end
  inst.components.weapon.true_damage = primary_damage
end

local destroy_projectile_def = {
  name = "special_treatment_destroy_proj",
  fly_anim = "norm_fly_loop",
  OnPreHit = SetDestroyDamage,
}

-- ============================================================
-- OnHit factory
-- ============================================================
-- 通过工厂函数生成命中回调，避免把定义挂在预制体实例上。
local function MakeAmmoOnHit(def)
  return function(inst, attacker, target)
    if attacker == nil or target == nil or not target:IsValid() then
      inst:Remove()
      return
    end
    if common.CanHitSpecialTreatmentHealTarget(attacker, target) then
      if def.OnHealAlly then def.OnHealAlly(attacker, target) end
      SpawnHitAllyFx(target)
    elseif target == inst._kaltsit_damage_target then
      if def.OnHarmEnemy and CanDamageTarget(attacker, target) then
        def.OnHarmEnemy(attacker, target)
      end
      SpawnHitEnemyFx(target)
    end
    if target.components.combat then
      target.components.combat:RemoveShouldAvoidAggro(attacker)
    end
    inst:Remove()
  end
end

local function MakeDestroyProjectileOnHit(def)
  return function(inst, attacker, target)
    if attacker == nil or target == nil or not target:IsValid() then
      inst:Remove()
      return
    end
    local x, y, z = target.Transform:GetWorldPosition()
    if target.SoundEmitter then
      common.PlaySkillSfx(target, "p_imp_khlrftcrd_h")
    else
      common.PlaySkillSfx(attacker, "p_imp_khlrftcrd_h")
    end
    local fx = SpawnPrefab("special_treatment_bullet_fx_enemy")
    if fx then
      fx.Transform:SetPosition(x, y, z)
      fx.Transform:SetScale(1.5, 1.5, 1.5)
    end
    attacker:DoTaskInTime(0.3, function()
      local fx = SpawnPrefab("special_treatment_bullet_fx_ally")
      if fx then
        fx.Transform:SetPosition(x, y, z)
        fx.Transform:SetScale(1.5, 1.5, 1.5)
      end
    end)
    local skill = attacker and attacker.components.ark_skill and attacker.components.ark_skill:GetSkill("kaltsit_esperanta_skill2")
    local levelParams = skill and skill:GetLevelParams() or {}
    local destroy_range = levelParams.aoeRange or 3
    local health = levelParams.health or 80
    local center = Vector3(x, y, z)
    DoSkill2AreaDamage(inst, attacker, target, center, destroy_range)
    local ents = TheSim:FindEntities(x, y, z, destroy_range, nil,
      { "insect", "INLIMBO" }, common.destroyableTags)
    for _, ent in ipairs(ents) do
      if common.IsSpecialTreatmentDestroyableTarget(ent)
          and ent.components.workable and ent.components.workable:CanBeWorked() then
        SpawnPrefab("collapse_small").Transform:SetPosition(ent.Transform:GetWorldPosition())
        -- 工作回调可能恢复工作量或延迟移除实体，限制尝试次数避免卡住服务端。
        for _ = 1, 2 do
          ent.components.workable:Destroy(attacker)
          if not (ent:IsValid() and ent.components.workable and ent.components.workable:CanBeWorked()) then
            break
          end
        end
      end
    end
    local friends = common.FindFriendlyEntities(attacker, center, destroy_range, function(ent)
      return not ent:HasTag("ghost")
    end)
    local healed = false
    for _, friend in ipairs(friends) do
      if friend.components.health then
        common.HealTarget(attacker, friend, health, "special_treatment_destroy_proj", false)
        healed = true
      end
    end
    if healed then
      common.PlaySkillSfx(attacker, "p_imp_khlrftcrh_h")
    end
    if skill then
      skill:CutBullet()
    end
    if target.components.combat then
      target.components.combat:RemoveShouldAvoidAggro(attacker)
    end
    if target == inst._kaltsit_damage_target and CanDamageTarget(attacker, target) then
      ApplySkill2Pause(target)
    end
    inst:Remove()
  end
end

local function OnMiss(inst, owner, target)
  inst:Remove()
end

-- ============================================================
-- Projectile factory
-- ============================================================
local function projectile_fn(def, make_on_hit_fn)
  local inst = CreateEntity()

  inst.entity:AddTransform()
  inst.entity:AddAnimState()
  inst.entity:AddSoundEmitter()
  inst.entity:AddNetwork()

  inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGround)
  MakeProjectilePhysics(inst)

  inst.AnimState:SetBank("special_treatment_bullet")
  inst.AnimState:SetBuild("special_treatment_bullet")
  inst.AnimState:PlayAnimation(def.fly_anim, true)

  inst:AddTag("projectile")
  inst:AddTag("special_treatment_projectile")

  inst.entity:SetPristine()
  if not TheWorld.ismastersim then return inst end

  inst.persists = false

  inst:AddComponent("weapon")
  inst.components.weapon:SetDamage(def.damage or 0)
  inst:AddComponent("projectile")
  inst.components.projectile:SetSpeed(50)
  inst.components.projectile:SetHoming(true)
  inst.components.projectile:SetHitDist(2)
  inst.components.projectile:SetOnPreHitFn(function(projectile, attacker, target)
    projectile._kaltsit_damage_target = CanDamageTarget(attacker, target) and target or nil
    if projectile._kaltsit_damage_target ~= nil and def.OnPreHit ~= nil then
      def.OnPreHit(projectile, attacker, target)
    end
  end)
  inst.components.projectile:SetOnHitFn(make_on_hit_fn(def))
  inst.components.projectile:SetOnMissFn(OnMiss)
  inst.components.projectile:SetLaunchOffset(Vector3(3, 1, 0))
  inst.components.projectile.range = 30
  inst.components.projectile.has_damage_set = true

  return inst
end

-- ============================================================
-- Inventory item factory
-- ============================================================
local function inv_fn(def)
  local inst = CreateEntity()

  inst.entity:AddTransform()
  inst.entity:AddAnimState()
  inst.entity:AddSoundEmitter()
  inst.entity:AddNetwork()

  MakeInventoryPhysics(inst)
  inst.AnimState:SetRayTestOnBB(true)
  inst.AnimState:SetBank("special_treatment_bullet")
  inst.AnimState:SetBuild("special_treatment_bullet")
  inst.AnimState:PlayAnimation(def.idle_anim)
  MakeInventoryFloatable(inst, "small", .2, { .85, .9, .85 })
  inst:AddTag("special_treatment_bullet")
  inst.entity:SetPristine()
  if not TheWorld.ismastersim then return inst end

  inst:AddComponent("stackable")
  inst.components.stackable.maxsize = TUNING.STACK_SIZE_PELLET

  inst:AddComponent("inspectable")
  inst:AddComponent("inventoryitem")
  inst:AddComponent("tradable")
  inst:AddComponent("special_treatment_bullet")
  MakeHauntableLaunch(inst)

  return inst
end

-- ============================================================
-- Register prefabs + recipes
-- ============================================================
local all_prefabs = {}

for _, def in ipairs(ammo_defs) do
  table.insert(all_prefabs,
    Prefab(def.name, function() return inv_fn(def) end, assets, { def.name .. "_proj" }))
  table.insert(all_prefabs, Prefab(def.name .. "_proj", function() return projectile_fn(def, MakeAmmoOnHit) end, assets))
end

table.insert(all_prefabs, Prefab(destroy_projectile_def.name,
  function() return projectile_fn(destroy_projectile_def, MakeDestroyProjectileOnHit) end, assets,
  { "slingshotammo_slow_debuff_fx", "slingshot_shadow_aoe_fx" }))

return unpack(all_prefabs)
