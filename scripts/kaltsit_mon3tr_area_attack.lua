local Targeting = require("kaltsit_esperanta_common").Targeting

local RADIUS = 4
local EXCLUDE_TAGS = {
  "INLIMBO", "DECOR", "FX", "NOCLICK", "ghost", "playerghost", "companion",
  "notarget", "noattack", "flight", "invisible", "noauradamage",
}

local function GetOwner(inst)
  local behavior = inst.components.kaltsit_mon3tr_behavior
  return behavior ~= nil and behavior:GetOwner() or nil
end

local function Attack(inst, primary, weapon)
  local userid = inst.Network:GetUserID()
  if (userid ~= nil and userid ~= "") or primary == nil or GetOwner(inst) == nil
    or not inst:IsValid() or inst.components.health:IsDead() then
    return 0
  end
  -- 主目标已由原版 ATTACK 结算。仅追加以自身为圆心的范围命中，工作空挥不调用。
  -- 原版 DoAreaAttack 逐目标 CalcDamage/GetAttacked，保留熔毁、真伤与其他模组的修正。
  return inst.components.combat:DoAreaAttack(inst, RADIUS, weapon, function(target)
    return target ~= primary and Targeting.CanHit(inst, target)
      and target.components.health ~= nil and target.components.minigame_participator == nil
      and inst:GetDistanceSqToInst(target) <= RADIUS * RADIUS
  end, nil, EXCLUDE_TAGS)
end

return { Attack = Attack }
