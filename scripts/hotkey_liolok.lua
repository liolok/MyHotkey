local fn = {}

local T = TUNING.HOTKEY_LIOLOK or {}

--------------------------------------------------------------------------------
-- Utility Function | 工具函数

local is_in_cd = {} -- cooldown | 冷却
local function IsInCD(key, cooldown)
  if is_in_cd[key] then return true end
  is_in_cd[key] = ThePlayer and ThePlayer:DoTaskInTime(cooldown or 1, function() is_in_cd[key] = false end)
end

-- shortcut for code like `ThePlayer and ThePlayer.replica and ThePlayer.replica.inventory`
local function Get(head_node, ...)
  local current_node = head_node
  for _, key in ipairs({ ... }) do
    if type(current_node) ~= 'table' and type(current_node) ~= 'userdata' then return end

    local next_node = current_node[key]
    if type(next_node) == 'function' then -- for code like `ThePlayer.replica.inventory:GetActiveItem()`
      current_node = next_node(current_node) -- this could be `false`/`nil` so avoid assigning with `and or`
    else
      current_node = next_node
    end
  end
  return current_node
end

local function IsThirdPartyModPanelShown()
  return Get(ThePlayer, 'HUD', 'controls', 'TMI', 'IsTooManyItemsMenuShow') -- Too Many Items
    or Get(T, 'CONTROLS', 'CPMAPanel', 'IsShow') -- 圆形摆放：https://steamcommunity.com/sharedfiles/filedetails/?id=2914336761
    or (type(rawget(_G, 'IsBSPJPlayHelperReady')) == 'function' and _G.IsBSPJPlayHelperReady()) -- 基地投影：https://steamcommunity.com/sharedfiles/filedetails/?id=2928652892
end

local function IsPlaying(character)
  if not (TheWorld and ThePlayer) then return end -- in game, yeah
  if character and ThePlayer.prefab ~= character then return end -- optionally check for right character
  if ThePlayer.HUD and ThePlayer.HUD:HasInputFocus() then return end -- typing or in some menu
  if IsThirdPartyModPanelShown() then return end
  return true -- it's all good, man
end

local function HasSkill(skill)
  if not skill then return true end

  local skill_tree = Get(ThePlayer, 'components', 'skilltreeupdater')
  if not skill_tree then return end

  if type(skill) == 'string' then return skill_tree:IsActivated(skill) end

  for _, v in ipairs(type(skill) == 'table' and skill or {}) do
    if skill_tree:IsActivated(v) then return true end
  end
end

local function IsRiding() return Get(ThePlayer, 'replica', 'rider', 'IsRiding') end

local function IsFollowing(inst, player) return Get(inst, 'replica', 'follower', 'GetLeader') == player end

--------------------------------------------------------------------------------
-- Inventory Item | 格子物品

local function Inv() return Get(ThePlayer, 'replica', 'inventory') end

local function FindInvItemBy(IsRight, skip_equips) -- find right item in inventory | 在所有格子里找正确的物品
  local inventory = Inv()
  if not (inventory and type(IsRight) == 'function') then return end

  -- try to put item on cursor back into slot | 尝试将光标上的物品放回格子里
  if inventory:GetActiveItem() then inventory:ReturnActiveItem() end

  -- all equipped items | 所有已装备物品
  for _, item in pairs(skip_equips and {} or inventory:GetEquips()) do
    if IsRight(item) then return item end
  end

  -- all slots of all opened containers | 所有打开的容器的所有格子
  for open_container in pairs(inventory:GetOpenContainers()) do
    local container = Get(open_container, 'replica', 'container')
    if container then
      for slot = 1, container:GetNumSlots() do
        local item = container:GetItemInSlot(slot)
        if IsRight(item) then return item end
      end
    end
  end

  -- all slots of inventory bar | 物品栏的所有格子
  for slot = 1, inventory:GetNumSlots() do
    local item = inventory:GetItemInSlot(slot)
    if IsRight(item) then return item end
  end
end

local function Find(prefab, filter)
  return FindInvItemBy(function(item)
    if not (item and item.prefab == prefab) then return end
    if not filter then return true end -- optional extra filter
    if type(filter) == 'function' then return filter(item) end
    if type(filter) == 'string' then return item:HasTag(filter) end
    if type(filter) == 'table' then
      if filter.no_tags and item:HasOneOfTags(filter.no_tags) then return end
      return true
    end
  end)
end

local function FindFueled(prefab) return Find(prefab, { no_tags = 'fueldepleted' }) end

local function FindPrefabs(...)
  for _, prefab in ipairs({ ... }) do
    local item = Find(prefab)
    if item then return item end
  end
end

local function IsRecharging(item) return Get(item, 'replica', 'inventoryitem', 'classified', 'recharge', 'value') ~= 180 end

--------------------------------------------------------------------------------
-- Inventory Item Action | 格子物品操作

local function ComInv() return Get(ThePlayer, 'components', 'inventory') end

local function Ctl() return Get(ThePlayer, 'components', 'playercontroller') end

local function Drop(item)
  if item then
    local is_single = true
    if Get(TheWorld, 'ismastersim') and Inv() then -- local forest-only world
      Inv():DropItemFromInvTile(item, is_single)
    elseif Ctl() then
      Ctl():RemoteDropItemFromInvTile(item, is_single)
    end
    return true
  end
end

local function Use(item, action)
  if item then
    local act = BufferedAction(ThePlayer, nil, ACTIONS[action], item)
    if ComInv() and Get(TheWorld, 'ismastersim') then -- ThePlayer has inventory component in local forest-only world
      ComInv():UseItemFromInvTile(item, act.action.code, act.action.mod_name)
    elseif Ctl() then
      Ctl():RemoteUseItemFromInvTile(act, item)
    end
    return true
  end
end

local function UseOnScene(item, action, target)
  if not (item and action) then return end

  local act = BufferedAction(ThePlayer, target, ACTIONS[action], item)
  if ComInv() and Get(TheWorld, 'ismastersim') then -- ThePlayer has inventory component in local forest-only world
    ComInv():ControllerUseItemOnSceneFromInvTile(item, target, act.action.code, act.action.mod_name)
  elseif Ctl() then
    Ctl():RemoteControllerUseItemOnSceneFromInvTile(act, item)
  end
  return true
end

local former_equipment = { [EQUIPSLOTS.HANDS] = {}, [EQUIPSLOTS.BODY] = {} }
local function SwitchEquipment(slot, item)
  if not item then return end

  local current_item = Inv() and Inv():GetEquippedItem(slot)
  if current_item == item then
    if former_equipment[slot][item] then return Use(former_equipment[slot][item], 'EQUIP') end
  else
    former_equipment[slot][item] = current_item
    Use(item, 'EQUIP')
  end

  return true -- item equipped to slot
end

local function SwitchHand(item) return SwitchEquipment(EQUIPSLOTS.HANDS, item) end
local function SwitchBody(item) return SwitchEquipment(EQUIPSLOTS.BODY, item) end

local function TryTaskTwice(callback, container)
  if type(callback) == 'function' and not callback() then -- task not done, open container and retry.
    if container and not Get(container, 'replica', 'container', '_isopen') then -- not opened yet
      Use(container, 'RUMMAGE') -- open
      return ThePlayer:DoTaskInTime(0.5, callback) -- wait a little then retry
    end
  end
end

--------------------------------------------------------------------------------
-- Other Actions | 其他操作

local function Do(buffered_action, rpc_name, ...)
  local action = Get(buffered_action, 'action', 'code')
  if Get(Ctl(), 'CanLocomote') then
    local other_args = { ... }
    buffered_action.preview_cb = function() return SendRPCToServer(RPC[rpc_name], action, unpack(other_args)) end
    return Ctl() and Ctl():DoAction(buffered_action)
  else
    return SendRPCToServer(RPC[rpc_name], action, ...)
  end
end

local function DoControllerAction(target, action)
  return target and Do(BufferedAction(ThePlayer, target, ACTIONS[action]), 'ControllerActionButton', target)
end

local function DoRightClickOnPlayer(action)
  local x, _, z = ThePlayer.Transform:GetWorldPosition()
  return Do(BufferedAction(ThePlayer, ThePlayer, ACTIONS[action]), 'RightClick', x, z, ThePlayer)
end

local function Make(prefab) return SendRPCToServer(RPC.MakeRecipeFromMenu, Get(AllRecipes, prefab, 'rpc_id')) end

local function Tip(message)
  local talker, time, no_anim, force = Get(ThePlayer, 'components', 'talker'), nil, true, true
  return talker and talker:Say(message, time, no_anim, force)
end

--------------------------------------------------------------------------------
-- Cast Spell | 施法

local function GetTargetPosition(distance, allow_closer)
  local player = Get(ThePlayer, 'GetPosition')
  local cursor = Get(TheInput, 'GetWorldPosition')
  if not (player and cursor) then return end

  local dx, dz = cursor.x - player.x, cursor.z - player.z
  local d = math.sqrt(dx ^ 2 + dz ^ 2)
  if allow_closer and d < distance then return cursor end

  local x, z = player.x + dx / d * distance, player.z + dz / d * distance
  return Vector3(x, 0, z)
end

local function SetSpell(inst, spell_name)
  local book = Get(inst, 'components', 'spellbook')
  for id, item in pairs(Get(book, 'items') or {}) do
    if item.label == spell_name then return book and book:SelectSpell(id) and id end
  end
end

local function CastFromInv(inst, spell_name)
  return SetSpell(inst, spell_name) and Inv() and Inv():CastSpellBookFromInv(inst)
end

local function CastAOE(inst, spell_name, param)
  local spell_id = SetSpell(inst, spell_name)
  if not spell_id then return end

  if Get(param, 'is_target_only') then return Ctl() and Ctl():StartAOETargetingUsing(inst) end

  local pos = Get(param, 'position') or Get(TheInput, 'GetWorldPosition')
  local act = BufferedAction(ThePlayer, nil, ACTIONS.CASTAOE, inst, pos, nil, Get(param, 'distance') or 8)
  return Do(act, 'LeftClick', Get(pos, 'x'), Get(pos, 'z'), nil, nil, nil, nil, nil, nil, nil, inst, spell_id)
end

--------------------------------------------------------------------------------
-- General Hotkey | 通用热键

fn.DropLantern = function() return IsPlaying() and Drop(FindFueled('lantern') or Find('lightbulb')) end

fn.UseLantern = function() return IsPlaying() and SwitchHand(FindFueled('lantern')) end

fn.UseBeargerFurSack = function()
  return (not IsInCD('Polar Bearger Bin') and IsPlaying()) and Use(Find('beargerfur_sack'), 'RUMMAGE')
end

fn.UseCane = function()
  return IsPlaying()
    and SwitchHand(
      FindPrefabs(
        'cane',
        'orangestaff',
        'king_cane',
        'spear_wathgrithr_lightning_charged',
        'walking_stick',
        'ruins_bat'
      ) or FindFueled('balloonspeed')
    )
end

fn.UseArmorSnurtleShell = function()
  if not IsPlaying() then return end

  local armor = Find('armorsnurtleshell')
  return SwitchBody(armor) and ThePlayer:DoTaskInTime(0.1, function() return Use(armor, 'USEITEM') end)
end

fn.UsePurpleAmulet = function() return IsPlaying() and SwitchBody(Find('purpleamulet')) end
fn.UseOrangeAmulet = function() return IsPlaying() and SwitchBody(Find('orangeamulet')) end
fn.UseYellowAmulet = function() return IsPlaying() and SwitchBody(Find('yellowamulet')) end

fn.JumpInOrMigrate = function()
  if not IsPlaying() or Get(ThePlayer, 'GetCurrentPlatform') then return end

  local radius, ignore_height, must_tags = 40, true, {}
  local cant_tags, must_one_of_tags = { 'channeling' }, { 'teleporter', 'migrator' }
  local target = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags, must_one_of_tags)
  return target and DoControllerAction(target, target:HasTag('teleporter') and 'JUMPIN' or 'MIGRATE')
end

local function StopSteering()
  local x, _, z = ThePlayer.Transform:GetWorldPosition()
  return Do(BufferedAction(ThePlayer, nil, ACTIONS.STOP_STEERING_BOAT), 'RightClick', x, z)
end

fn.ToggleSteeringWheel = function() -- credit: Tony workshop-2111412487/main/modules/easy_boat_stuff_using.lua
  if not IsPlaying() then return end
  if ThePlayer:HasTag('steeringboat') then return StopSteering() end

  local radius, ignore_height = 8, true
  local must_tags, cant_tags = { 'steeringwheel' }, { 'INLIMBO', 'burnt', 'occupied', 'fire' }
  local target = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags)
  return DoControllerAction(target, 'STEER_BOAT')
end

fn.ToggleAnchor = function() -- credit: Tony workshop-2111412487/main/modules/easy_boat_stuff_using.lua
  if not IsPlaying() then return end

  local radius, ignore_height, must_tags = 8, true, {}
  local cant_tags, must_one_of_tags = { 'INLIMBO', 'burnt' }, { 'anchor_raised', 'anchor_lowered' }
  local target = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags, must_one_of_tags)
  if not target then return end

  local action
  if not target:HasTag('anchor_raised') or target:HasTag('anchor_transitioning') then
    action = 'RAISE_ANCHOR'
  elseif target:HasTag('anchor_raised') then
    action = 'LOWER_ANCHOR'
  end
  if not action then return end

  if ThePlayer:HasTag('steeringboat') then
    StopSteering()
    return ThePlayer:DoTaskInTime(10 * FRAMES, function() DoControllerAction(target, action) end)
  else
    return DoControllerAction(target, action)
  end
end

fn.ToggleUmbrella = function()
  if not IsPlaying() then return end

  local radius, ignore_height, cant_tags = 12, true, { 'fueldepleted' } -- broken
  local must_tags = { 'shadow_item', 'umbrella', 'acidrainimmune', 'lunarhailprotection' }
  local target = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags)
  if target then -- toggle the nearby Umbralla
    return DoControllerAction(target, target:HasTag('turnedon') and 'TURNOFF' or 'TURNON')
  else -- drop inventory Umbralla then open it
    return Drop(FindFueled('voidcloth_umbrella')) and ThePlayer:DoTaskInTime(0.1, fn.ToggleUmbrella)
  end
end

fn.Dance = function() return IsPlaying() and require('usercommands').RunUserCommand('dance', {}, ThePlayer) end

local BLOCK_MURDER = { oceanfish_small_8_inv = true, oceanfish_medium_8_inv = true } -- Scorching Sunfish & Ice Bream | 炽热太阳鱼和冰鲷鱼
local function CanMurder(item) -- murderable and health of componentactions.lua
  return (item and not BLOCK_MURDER[item.prefab])
    and (item:HasTag('murderable') or Get(item, 'replica', 'health', 'CanMurder'))
end
fn.Murder = function() return IsPlaying() and Use(FindInvItemBy(CanMurder), 'MURDER') end

local IS_SMALL_USAGE_BOOK = {
  book_birds = true,
  book_horticulture_upgraded = true,
  book_fire = true,
  book_light = true,
  book_moon = true,
  book_bees = true,
  book_research_station = true,
}
local function CanRead(item)
  if not (item and item:HasTags('book', 'bookcabinet_item')) then return end

  local prefab = Get(item, 'prefab')
  local percent = Get(item, 'replica', 'inventoryitem', 'classified', 'percentused', 'value') -- (0, 100]
  local threshold_percent = IS_SMALL_USAGE_BOOK[prefab] and 33 or 20 -- last one usage of 3 or 5
  return (type(percent) == 'number' and percent > threshold_percent), percent
end
fn.Read = function()
  local inventory = Inv()
  if not (IsPlaying() and ThePlayer:HasTag('reader') and inventory) then return end

  local max_book_in_station, max_percent = nil, 0 -- find maximum durability book in bookstation
  for open_container in pairs(inventory:GetOpenContainers()) do
    local container = Get(open_container, 'replica', 'container')
    if Get(open_container, 'prefab') == 'bookstation' and container then
      for slot = 1, container:GetNumSlots() do
        local item = container:GetItemInSlot(slot)
        local can_read, percent = CanRead(item)
        if can_read and type(percent) == 'number' and percent > max_percent then
          max_book_in_station = item
          max_percent = percent
        end
      end
    end
  end
  local book = max_book_in_station or FindInvItemBy(CanRead)
  return Use(book, 'READ')
end

--------------------------------------------------------------------------------
-- Telepoof to Furthest | 最远传送

local function CanBlink()
  local hand = Inv() and Inv():GetEquippedItem(EQUIPSLOTS.HANDS)
  return (hand and hand:HasActionComponent('blinkstaff'))
    and not Inv():GetActiveItem() -- nothing is blocking mouse cursor
    and not TheInput:GetHUDEntityUnderMouse() -- cursor not hovering HUD like clock or inventory bar
    and not (ThePlayer:HasTag('steeringboat') or ThePlayer:HasTag('rotatingboat')) -- messing with shitty boat
end

local function CanBlinkTo(x, z)
  local map = Get(TheWorld, 'Map')
  if not map then return false end
  if not (map:IsAboveGroundAtPoint(x, 0, z) or map:GetPlatformAtPoint(x, z) ~= nil) then return false end

  local from = Get(ThePlayer, 'GetPosition') or Vector3(0, 0, 0)
  local to = Vector3(x, 0, z)
  return IsTeleportingPermittedFromPointToPoint(from.x, from.y, from.z, to.x, to.y, to.z)
end

local function GetMostFarPosition()
  if not CanBlink() then return end

  local player_x, player_z = Get(ThePlayer, 'GetPosition', 'x'), Get(ThePlayer, 'GetPosition', 'z')
  local cursor_x, cursor_z = Get(TheInput, 'GetWorldPosition', 'x'), Get(TheInput, 'GetWorldPosition', 'z')
  if not (player_x and player_z and cursor_x and cursor_z) then return end

  local dx, dz = cursor_x - player_x, cursor_z - player_z
  local distance = math.sqrt(dx ^ 2 + dz ^ 2) -- distance between player and cursor
  local dist_max = ACTIONS.BLINK.distance or 36
  if distance > dist_max / 9 then -- dead zone
    for dist = dist_max, dist_max / 3, -0.1 do
      local ratio = dist / distance
      local x, z = player_x + dx * ratio, player_z + dz * ratio
      if CanBlinkTo(x, z) then return x, z end
    end
  end
end

fn.BlinkToMostFar = function()
  local x, z = GetMostFarPosition()
  return x and z and SendRPCToServer(RPC.RightClick, ACTIONS.BLINK.code, x, z)
end

fn.RefreshBlinkMarker = function(self) -- inject playercontroller component
  local OldOnUpdate = self.OnUpdate
  function self:OnUpdate(...)
    local marker = 'generic_blink_marker_to_furthest'
    if Get(T, 'handler', 'BlinkToMostFar') then -- key binding enabled
      self[marker] = self[marker] or SpawnPrefab('generic_blink_marker')
      self[marker]:Refresh(GetMostFarPosition())
    elseif self[marker] then -- key binding disabled in game
      self[marker]:Remove()
      self[marker] = nil
    end

    return OldOnUpdate(self, ...)
  end
end

--------------------------------------------------------------------------------
-- Batch Move | 批量移动

local function CanMove(item, to_container)
  if not (item and to_container) then return end
  if not to_container:IsFull() then return true end -- got empty slot so good to go
  if not Get(item, 'replica', 'stackable') then return end -- item not stackable so negative
  for slot = 1, to_container:GetNumSlots() do
    local it = to_container:GetItemInSlot(slot)
    if Get(it, 'prefab') == Get(item, 'prefab') then
      if not Get(it, 'replica', 'stackable', 'IsFull') then return true end -- item already inside not fully stacked yet so good to go
    end
  end
end

local function MoveItem(from_container, slot, to_container)
  if not (from_container and type(slot) == 'number' and to_container) then return end
  if not CanMove(from_container:GetItemInSlot(slot), to_container) then return end

  local from_inst = Get(from_container, 'inst')
  local to_inst = Get(to_container, 'inst')
  if not (from_inst and to_inst) then return end

  if from_inst == ThePlayer then -- from inventory bar to somewhere else
    SendRPCToServer(RPC.MoveInvItemFromAllOfSlot, slot, to_inst)
  else
    SendRPCToServer(RPC.MoveItemFromAllOfSlot, slot, from_inst, to_inst)
  end
  return true
end

local function CanTake(item, to_container)
  if not (item and to_container) then return end

  for slot = 1, to_container:GetNumSlots() do
    if to_container:CanTakeItemInSlot(item, slot) then return true end
  end
end

local function FindDestinationContainer(from_container, item)
  local candidate_containers = {}
  for k, v in pairs(Get(ThePlayer, 'HUD', 'controls', 'containers') or {}) do
    local container = Get(k, 'replica', 'container')
    if
      (v ~= nil and Get(v, 'inst', 'entity', 'IsVisible') and Get(k, 'IsValid')) -- taken from GetOpenContainers()
      and (container and container ~= from_container)
      and CanTake(item, container) -- only means item can go into container theoretically rather than actually
      and CanMove(item, container)
    then
      if Get(container, 'GetWidget', 'buttoninfo') then return container end -- got a button to click? move to it!
      table.insert(candidate_containers, container)
    end
  end

  for _, container in ipairs(candidate_containers) do -- already containing? move to it!
    if container:FindItem(function(it) return Get(it, 'prefab') == Get(item, 'prefab') end) then return container end
  end
  if candidate_containers[1] then return candidate_containers[1] end

  -- if no other container found, move item to inventory bar if not full, or to optional backpack
  local bar = Inv() -- inventory bar
  return (bar and bar ~= from_container and not bar:IsFull()) and bar or Get(bar, 'GetOverflowContainer')
end

local IS_GEM = { redgem = true, bluegem = true, purplegem = true, orangegem = true, yellowgem = true, greengem = true }
local SAME_PREFAB_PREFIX = { 'trinket_', 'winter_food', 'winter_ornament_', 'halloween_ornament_', 'halloweencandy_' }
local function IsTheSame(item_x, item_y)
  if not (item_x and item_y) then return false end
  if item_x == item_y then return true end
  local a, b = Get(item_x, 'prefab') or 'prefab_a', Get(item_y, 'prefab') or 'prefab_b'
  if a == b or IS_GEM[a] and IS_GEM[b] then return true end
  for _, prefix in ipairs(SAME_PREFAB_PREFIX) do
    if a:match('^' .. prefix) and b:match('^' .. prefix) then return true end
  end
end

local RPC_QUEUE_RATE_LIMIT = 20 -- scripts/networkclientrpc.lua

fn.BatchMove = function()
  local inventory_bar = Inv()
  if not (inventory_bar and IsPlaying()) then return end

  local item_slot = Get(TheInput, 'GetHUDEntityUnderMouse', 'widget', 'parent', 'parent')
  local from_container = Get(item_slot, 'container')
  local item_hovered = Get(item_slot, 'tile', 'item') or Get(item_slot, 'item')
  local to_container = FindDestinationContainer(from_container, item_hovered)
  if not (from_container and item_hovered and to_container) then return end

  local backpack = Get(inventory_bar, 'GetOverflowContainer')
  local is_to_body = to_container == inventory_bar and from_container ~= backpack

  local is_from_body = from_container == inventory_bar and to_container ~= backpack
    or from_container == backpack and to_container ~= inventory_bar

  local how_many_rpc_sent = 0
  local function IsReachingRpcRateLimit()
    how_many_rpc_sent = how_many_rpc_sent + 1
    return how_many_rpc_sent >= RPC_QUEUE_RATE_LIMIT
  end

  for _, from in ipairs(is_from_body and { inventory_bar, backpack } or { from_container }) do
    for slot = 1, from:GetNumSlots() do
      local item = from:GetItemInSlot(slot)
      if IsTheSame(item_hovered, item) then
        if to_container:AcceptsStacks() and not Get(item, 'replica', 'stackable', 'IsOverStacked') then
          if not MoveItem(from, slot, to_container) then break end
          if IsReachingRpcRateLimit() then return end
        else -- destination container doesn't accept stack (one item in one slot) or has infinite stack size
          for _ = 1, to_container:GetNumSlots() do
            if not MoveItem(from, slot, to_container) then break end
            if IsReachingRpcRateLimit() then return end
          end
          if is_to_body and backpack then
            for _ = 1, backpack:GetNumSlots() do
              if not MoveItem(from, slot, backpack) then break end
              if IsReachingRpcRateLimit() then return end
            end
          end
        end
      end
    end
  end
end

--------------------------------------------------------------------------------

fn.ClickContainerButton = function() -- credit: Tony workshop-2111412487/main/modules/quick_wrap.lua
  if not (IsPlaying() and Inv()) then return end

  for container in pairs(Inv():GetOpenContainers()) do
    local button = Get(container, 'replica', 'container', 'GetWidget', 'buttoninfo')
    if button and (type(button.validfn) ~= 'function' or button.validfn(container)) then
      if button.text ~= Get(STRINGS, 'MEDAL_UI', 'SLOTSSORT') then
        return type(button.fn) == 'function' and button.fn(container, ThePlayer)
      end
    end
  end
end

fn.SaveGame = function() return IsPlaying() and IsInCD('Confirm Save') and not IsInCD('Save Game', 5) and c_save() end

fn.ResetGame = function()
  if IsPlaying() and IsInCD('Confirm Reset') and not IsInCD('Reset Game', 5) then
    TheNet:SetServerPaused(false) -- unpause server
    Tip(Get(STRINGS, 'UI', 'BUILTINCOMMANDS', 'RESET', 'PRETTYNAME') or 'Reset')
    ThePlayer:DoTaskInTime(1, function() return c_reset() end)
  end
end

fn.ToggleMovementPrediction = function()
  if not IsPlaying() then return end

  local is_enabled = not Get(ThePlayer, 'components', 'locomotor', 'is_prediction_enabled')
  ThePlayer:EnableMovementPrediction(is_enabled)

  local PREDICTION = Get(STRINGS, 'UI', 'OPTIONS', 'MOVEMENTPREDICTION') or 'Lag Compensation:'
  local SEPARATION = PREDICTION:sub(-1) == ':' and ' ' or ''
  local ENABLED = Get(STRINGS, 'UI', 'OPTIONS', 'MOVEMENTPREDICTION_ENABLED') or 'Predictive'
  local DISABLED = Get(STRINGS, 'UI', 'OPTIONS', 'MOVEMENTPREDICTION_DISABLED') or 'None'
  return Tip(PREDICTION .. SEPARATION .. (is_enabled and ENABLED or DISABLED))
end

--------------------------------------------------------------------------------
-- Willow | 薇洛

fn.UseLighter = function() return IsPlaying('willow') and SwitchHand(Find('lighter')) end

fn.ToggleLighterChannelCast = function()
  if not IsPlaying('willow') then return end

  local lighter = Find('lighter')
  local action = ThePlayer:IsChannelCasting() and 'STOP_CHANNELCAST' or 'START_CHANNELCAST'
  return Use(lighter, 'EQUIP') and Use(lighter, action)
end

fn.DropBernie = function() return IsPlaying('willow') and Drop(FindFueled('bernie_inactive')) end

fn.PickUpBernie = function()
  if not IsPlaying('willow') then return end

  local x, y, z = ThePlayer.Transform:GetWorldPosition()
  for _, v in ipairs(TheSim:FindEntities(x, y, z, 4, { '_inventoryitem' }, { 'INLIMBO' })) do
    local prefab = Get(v, 'prefab')
    if prefab == 'bernie_inactive' or prefab == 'bernie_active' then return DoControllerAction(v, 'PICKUP') end
  end
end

local FIRE_SKILL = {
  THROW = 'willow_embers',
  BURST = 'willow_fire_burst',
  BALL = 'willow_fire_ball',
  FRENZY = 'willow_fire_frenzy',
  LUNAR = 'willow_allegiance_lunar_fire',
  SHADOW = 'willow_allegiance_shadow_fire',
}
local IS_FIRE_ON_CURSOR = { THROW = true, BALL = true }

local function Fire(name, is_target_only)
  if not (IsPlaying('willow') and HasSkill(FIRE_SKILL[name])) then return end
  if not (Inv() and Inv():Has('willow_ember', TUNING['WILLOW_EMBER_' .. name])) then return end

  if name == 'LUNAR' then -- don't cancel Lunar Flame!
    local percent = Get(ThePlayer, 'components', 'spellbookcooldowns'):GetSpellCooldownPercent('lunar_fire') or 0
    local cooldown = TUNING.WILLOW_LUNAR_FIRE_COOLDOWN or 13
    local fire_time = TUNING.WILLOW_LUNAR_FIRE_TIME or 5
    local time_spent = (1 - percent) * cooldown
    if time_spent <= fire_time + 0.1 then return end
  end

  return CastAOE(
    Find('willow_ember'),
    Get(STRINGS, 'PYROMANCY', 'FIRE_' .. name) or Get(STRINGS, 'PYROMANCY', name .. '_FIRE'),
    { is_target_only = is_target_only, position = not IS_FIRE_ON_CURSOR[name] and GetTargetPosition(6.5) } -- 6.5 from line_reticule_mouse_target_function of prefabs/willow_ember.lua
  )
end

fn.FireThrow = function() return Fire('THROW') end
fn.FireThrowIndicator = function() return Fire('THROW', true) end
fn.FireBurst = function() return Fire('BURST') end
fn.FireBall = function() return Fire('BALL') end
fn.FireBallIndicator = function() return Fire('BALL', true) end
fn.FireFrenzy = function() return Fire('FRENZY') end
fn.FireLunar = function() return Fire('LUNAR') end
fn.FireShadow = function() return Fire('SHADOW') end

--------------------------------------------------------------------------------
-- Wolfgang | 沃尔夫冈

local function FindDumbbell()
  return FindPrefabs(
    'dumbbell_gem',
    'dumbbell_marble',
    'dumbbell_golden',
    'dumbbell',
    'dumbbell_bluegem',
    'dumbbell_redgem',
    'dumbbell_heat'
  )
end

fn.UseDumbBell = function() return IsPlaying('wolfgang') and SwitchHand(FindDumbbell()) end

fn.LiftDumbbellOrStop = function()
  if not IsPlaying('wolfgang') then return end

  local bell = FindDumbbell()
  return (Use(bell, 'EQUIP') and not IsRiding())
    and Use(bell, bell:HasTag('lifting') and 'STOP_LIFT_DUMBBELL' or 'LIFT_DUMBBELL')
end

fn.ThrowDumbbell = function()
  if not (IsPlaying('wolfgang') and ThePlayer:HasTag('mightiness_mighty')) then return end -- only Mighty Wolfgang can throw
  if ThePlayer:HasTag('steeringboat') or ThePlayer:HasTag('rotatingboat') then return end -- vanilla TOSS is not offered while steering
  if TheInput:GetHUDEntityUnderMouse() then return end -- cursor over HUD, no valid world position

  local bell = FindDumbbell()
  if not bell then return end
  if bell ~= (Inv() and Inv():GetEquippedItem(EQUIPSLOTS.HANDS)) then Use(bell, 'EQUIP') end -- equip in need

  local pos = Get(TheInput, 'GetWorldPosition')
  return Do(BufferedAction(ThePlayer, nil, ACTIONS.TOSS, bell, pos), 'RightClick', pos.x, pos.z)
end

fn.HookPlayerActionPicker = function(self) -- inject playeractionpicker component
  if self._hotkey_throw_dumbbell_filter then return end
  self._hotkey_throw_dumbbell_filter = true

  local OldGetRightClickActions = self.GetRightClickActions
  function self:GetRightClickActions(position, target, spellbook)
    local actions = OldGetRightClickActions(self, position, target, spellbook)
    local top = actions and actions[1]
    if
      Get(T, 'handler', 'ThrowDumbbell') -- key binding enabled: disable vanilla right-click throw to prevent accidental throws
      and top
      and top.action == ACTIONS.TOSS
      and top.invobject
      and top.invobject:HasTag('dumbbell')
    then
      return {} -- server would pick TOSS as top action, so don't promote next action (e.g. Mount) which server would reject anyway
    end
    return actions
  end
end

--------------------------------------------------------------------------------
-- Wendy | 温蒂

local IS_TOY_PREFAB = {
  lost_toy_1 = true,
  lost_toy_2 = true,
  lost_toy_7 = true,
  lost_toy_10 = true,
  lost_toy_11 = true,
  lost_toy_14 = true,
  lost_toy_18 = true,
  lost_toy_19 = true,
  lost_toy_42 = true,
  lost_toy_43 = true,
}

local function IsToyPrefab(inst) return IS_TOY_PREFAB[Get(inst, 'prefab')] end

fn.WalkToLostToy = function()
  if not IsPlaying('wendy') then return end

  local radius, ignore_height, must_tags, cant_tags, must_one_of_tags = 49, true, { 'haunted' }, { 'INLIMBO' }, {}
  local toy = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags, must_one_of_tags, IsToyPrefab)
  local pos = Get(toy, 'GetPosition')
  return pos and Do(BufferedAction(ThePlayer, nil, ACTIONS.WALKTO, nil, pos), 'LeftClick', pos.x, pos.z)
end

--------------------------------------------------------------------------------
-- Abigail | 阿比盖尔

fn.UseFastRegenElixir = function()
  return IsPlaying('wendy')
    and TryTaskTwice(
      function() return Use(Find('ghostlyelixir_fastregen'), 'APPLYELIXIR') end,
      HasSkill('wendy_potion_container') and Find('elixir_container') -- Picnic Casket
    )
end

local GHOST_CMD_SKILL = {
  ESCAPE = 'wendy_ghostcommand_1',
  ATTACK_AT = 'wendy_ghostcommand_2',
  HAUNT_AT = 'wendy_ghostcommand_3',
  SCARE = 'wendy_ghostcommand_3',
}
local IS_GHOST_CMD_AOE = { ATTACK_AT = true, HAUNT_AT = true }

local function GhostCommand(name)
  local flower = Find('abigail_flower')
  if not (flower and HasSkill(GHOST_CMD_SKILL[name])) then return end

  if ThePlayer:HasTag('ghostfriend_notsummoned') then return Use(flower, 'CASTSUMMON') end

  local spell_name = Get(STRINGS, 'GHOSTCOMMANDS', name) or Get(STRINGS, 'ACTIONS', 'COMMUNEWITHSUMMONED', name)
  if IS_GHOST_CMD_AOE[name] then
    local param = { distance = 20 }
    if name == 'ATTACK_AT' then param.position = GetTargetPosition(19.99, true) end
    return CastAOE(flower, spell_name, param)
  else
    return CastFromInv(flower, spell_name)
  end
end

fn.SummonOrRecallAbigail = function()
  if not IsPlaying('wendy') then return end

  if ThePlayer:HasTag('ghostfriend_notsummoned') then
    return Use(Find('abigail_flower'), 'CASTSUMMON')
  elseif ThePlayer:HasTag('ghostfriend_summoned') then
    return GhostCommand('UNSUMMON')
  end
end

fn.CommuneWithSummoned = function()
  return IsPlaying('wendy')
    and GhostCommand(ThePlayer:HasTag('has_aggressive_follower') and 'MAKE_DEFENSIVE' or 'MAKE_AGGRESSIVE')
end

fn.AbigailEscape = function() return IsPlaying('wendy') and GhostCommand('ESCAPE') end
fn.AbigailAttackAt = function() return IsPlaying('wendy') and GhostCommand('ATTACK_AT') end
fn.AbigailHauntAt = function() return IsPlaying('wendy') and GhostCommand('HAUNT_AT') end
fn.AbigailScare = function() return IsPlaying('wendy') and GhostCommand('SCARE') end

--------------------------------------------------------------------------------
-- WX-78

fn.ToggleWxScreech = function() return IsPlaying('wx78') and DoRightClickOnPlayer('TOGGLEWXSCREECH') end
fn.ToggleWxShielding = function() return IsPlaying('wx78') and DoRightClickOnPlayer('TOGGLEWXSHIELDING') end

--------------------------------------------------------------------------------
-- Woodie | 伍迪

local IS_WERE_ITEM = { wereitem_beaver = true, wereitem_goose = true, wereitem_moose = true }

local function FindFirstWereItem()
  local bar = Inv() -- inventory bar
  if not bar then return end

  for slot = 1, bar:GetNumSlots() do
    local item = bar:GetItemInSlot(slot)
    if IS_WERE_ITEM[Get(item, 'prefab')] then return item end
  end

  local backpack = Get(bar, 'GetOverflowContainer')
  if not backpack then return end

  for slot = 1, backpack:GetNumSlots() do
    local item = backpack:GetItemInSlot(slot)
    if IS_WERE_ITEM[Get(item, 'prefab')] then return item end
  end
end

local function UnequipAll() -- credit: 川小胖 workshop-3020497678
  for _, item in pairs(Inv() and Inv():GetEquips() or {}) do
    if item and not item:HasTag('backpack') then
      if ComInv() then
        ComInv():ControllerUseItemOnSelfFromInvTile(item)
      else -- 川小胖: skip the inventory_classified and send rpc directly to ignore the stupid busy time (see inventory_classified:IsBusy)
        SendRPCToServer(RPC.ControllerUseItemOnSelfFromInvTile, ACTIONS.UNEQUIP.code, item)
      end
    end
  end
  return true
end

fn.UseWereItem = function()
  if not IsPlaying('woodie') then return end

  local idol = FindFirstWereItem()
  return idol and UnequipAll() and Use(idol, 'EAT')
end

--------------------------------------------------------------------------------
-- Maxwell | 麦斯威尔

fn.UseMagicianToolOrStop = function()
  if IsInCD("Magician's Top Hat") or not IsPlaying('waxwell') then return end

  if ThePlayer:HasTag('usingmagiciantool') then return DoRightClickOnPlayer('STOPUSINGMAGICTOOL') end -- already opened, close it.

  local hat = Find('tophat', 'magiciantool') -- find one to open
  return hat and Do(BufferedAction(ThePlayer, nil, ACTIONS.USEMAGICTOOL, hat), 'UseItemFromInvTile', hat, 1)
end

local function Spell(name, is_target_only)
  if IsPlaying('waxwell') then
    return CastAOE(FindFueled('waxwelljournal'), Get(STRINGS, 'SPELLS', name), { is_target_only = is_target_only })
  end
end

fn.ShadowWorker = function() return Spell('SHADOW_WORKER') end
fn.ShadowWorkerIndicator = function() return Spell('SHADOW_WORKER', true) end
fn.ShadowProtector = function() return Spell('SHADOW_PROTECTOR') end
fn.ShadowProtectorIndicator = function() return Spell('SHADOW_PROTECTOR', true) end
fn.ShadowTrap = function() return Spell('SHADOW_TRAP') end
fn.ShadowTrapIndicator = function() return Spell('SHADOW_TRAP', true) end
fn.ShadowPillars = function() return Spell('SHADOW_PILLARS') end
fn.ShadowPillarsIndicator = function() return Spell('SHADOW_PILLARS', true) end

fn.AttackShadowMinion = function()
  if not IsPlaying('waxwell') then return end

  local radius, ignore_height, must_tags, cant_tags, must_one_of_tags = 12, true, { 'shadowminion' }, {}, {}
  local minion =
    FindClosestEntity(ThePlayer, radius, ignore_height, must_tags, cant_tags, must_one_of_tags, IsFollowing)

  return minion
    and Do(
      BufferedAction(ThePlayer, minion, ACTIONS.ATTACK),
      'LeftClick',
      Get(ThePlayer, 'GetPosition', 'x'),
      Get(ThePlayer, 'GetPosition', 'z'),
      minion,
      false, -- is_released
      10, -- control_mods
      true -- no_force
    )
end

--------------------------------------------------------------------------------
-- Wigfrid | 薇格弗德

local function IsValidBattleSong(item) -- function `singable` from componentactions.lua
  if not (item and item:HasTag('battlesong')) then return end -- not battle song at all

  local data = item.songdata
  if not (data and HasSkill(data.REQUIRE_SKILL)) then return end

  if data.INSTANT then -- Battle Stinger
    if IsRecharging(item) then return end -- Battle Stinger in CD | 战吼正在冷却
  else -- Battle Song
    for _, v in ipairs(Get(ThePlayer, 'player_classified', 'inspirationsongs') or {}) do
      if v:value() == data.battlesong_netid then return end -- Battle Song already activated
    end
  end

  return true
end

fn.UseBattleSong = function()
  return IsPlaying('wathgrithr')
    and TryTaskTwice(
      function() return Use(FindInvItemBy(IsValidBattleSong), 'SING') end,
      HasSkill('wathgrithr_songs_container') and Find('battlesong_container') -- Battle Call Canister
    )
end

local function IsWalkButtonDown()
  return TheInput:IsControlPressed(CONTROL_MOVE_UP)
    or TheInput:IsControlPressed(CONTROL_MOVE_DOWN)
    or TheInput:IsControlPressed(CONTROL_MOVE_LEFT)
    or TheInput:IsControlPressed(CONTROL_MOVE_RIGHT)
end

local function GetStrikeTargetPosition()
  if not (TheWorld and TheWorld.Map) then return end

  local furthest = 7.99
  if not Get(ThePlayer, 'components', 'locomotor', 'is_prediction_enabled') then
    if IsWalkButtonDown() then furthest = 7 end -- to avoid turning back during walking
  end
  for distance = furthest, 0.1, -0.1 do
    local p = GetTargetPosition(distance, true) -- allow_closer
    if p and TheWorld.Map:IsPassableAtPoint(p.x, 0, p.z) then return p end
  end
end

fn.StrikeOrBlock = function()
  if not IsPlaying('wathgrithr') or IsRiding() then return end

  local item = FindPrefabs('spear_wathgrithr_lightning_charged', 'spear_wathgrithr_lightning', 'wathgrithr_shield')
  if item == (Inv() and Inv():GetEquippedItem(EQUIPSLOTS.HANDS)) then -- already equipped on hand slot
    if IsRecharging(item) then return end
  else -- not equipped yet
    return Use(item, 'EQUIP')
  end

  local pos = GetStrikeTargetPosition()
  return pos and Do(BufferedAction(ThePlayer, nil, ACTIONS.CASTAOE, item, pos), 'LeftClick', pos.x, pos.z)
end

--------------------------------------------------------------------------------
-- Webber | 韦伯

fn.UseSpiderWhistle = function()
  return IsPlaying('webber') and (Use(Find('spider_whistle'), 'HERD_FOLLOWERS') or Make('spider_whistle'))
end

--------------------------------------------------------------------------------
-- Winona | 薇诺娜

fn.UseTeleBrella = function()
  if not IsPlaying('winona') then return end

  local brella = FindFueled('winona_telebrella')
  return Use(brella, 'EQUIP') and Use(brella, 'REMOTE_TELEPORT')
end

local REMOTE_SKILL = {
  WAKEUP = 'winona_portable_structures',
  -- VOLLEY = 'winona_catapult_volley_1',
  -- BOOST = 'winona_catapult_boost_1',
  ELEMENTAL_VOLLEY = { 'winona_shadow_3', 'winona_lunar_3' },
}
local function EngineerRemote(name, is_target_only)
  if IsPlaying('winona') and HasSkill(REMOTE_SKILL[name]) then
    local remote = FindFueled('winona_remote')
    local spell_name = Get(STRINGS, 'ENGINEER_REMOTE', name)
    return CastAOE(remote, spell_name, { is_target_only = is_target_only, distance = Get(TUNING.WINONA_REMOTE_RANGE) })
  end
end

fn.CatapultWakeUp = function() return EngineerRemote('WAKEUP') end
fn.CatapultBoost = function() return EngineerRemote('BOOST') end
fn.CatapultVolley = function() return EngineerRemote('VOLLEY') end
fn.CatapultVolleyIndicator = function() return EngineerRemote('VOLLEY', true) end
fn.CatapultElementalVolley = function() return EngineerRemote('ELEMENTAL_VOLLEY') end
fn.CatapultElementalVolleyIndicator = function() return EngineerRemote('ELEMENTAL_VOLLEY', true) end

--------------------------------------------------------------------------------
-- Wormwood | 沃姆伍德

fn.MakeLivingLog = function() return IsPlaying('wormwood') and Make('livinglog') end
fn.MakeLightFlier = function() return IsPlaying('wormwood') and Make('wormwood_lightflier') end

local function FertilizeSpoiledFoodTask()
  if Get(ThePlayer, 'replica', 'health', 'GetPercent') == 1 then return true end
  return not ThePlayer:HasOneOfTags('busy', 'moving')
    and Use(Find('spoiled_food'), 'FERTILIZE')
    and ThePlayer:DoTaskInTime(4.1, FertilizeSpoiledFoodTask)
end
fn.FertilizeSpoiledFood = function()
  return IsPlaying('wormwood')
    and TryTaskTwice(FertilizeSpoiledFoodTask, FindPrefabs('supertacklecontainer', 'tacklecontainer')) -- Spectackler Box or Tackle Box
end

--------------------------------------------------------------------------------
-- Wurt | 沃特

---@param inst Instance
local function RefreshHirable(inst)
  local AS = Get(inst, 'AnimState')
  if not AS then return end

  local is_hired = AS:IsCurrentAnimation('eat') or AS:IsCurrentAnimation('buff')
  local is_hungry = AS:IsCurrentAnimation('hungry') -- state "funnyidle" from stategraphs/SGmerm.lua
  if inst:HasTag('hirable') then
    if is_hired then inst:RemoveTag('hirable') end
  elseif (Get(inst, 'replica', 'follower', 'GetLeader') ~= ThePlayer) or is_hungry then
    inst:AddTag('hirable')
  end
end

---@param inst Instance
fn.HookMermGuard = function(inst) return Get(ThePlayer, 'prefab') == 'wurt' and inst:DoPeriodicTask(1, RefreshHirable) end

fn.HireMermGuard = function()
  if not IsPlaying('wurt') then return end

  local food = FindPrefabs(
    'rock_avocado_fruit_ripe_cooked', -- Cooked Stone Fruit | 熟石果
    'rock_avocado_fruit_ripe', -- Ripe Stone Fruit | 成熟石果
    'boatpatch_kelp', -- Kelp Patch | 海带补丁
    'kelp_cooked', -- Cooked Kelp Fronds | 熟海带叶
    'kelp', -- Kelp Fronds | 海带叶
    'carrot_cooked', -- Roasted Carrot | 烤胡萝卜
    'carrot', -- Carrot | 胡萝卜
    'ratatouille', -- Ratatouille | 蔬菜杂烩
    'pondfish' -- Freshwater Fish | 淡水鱼
  )
  if not food then return end

  local radius, ignore_height, must_tags = 20, true, { 'mermguard', 'hirable' }
  local merm = FindClosestEntity(ThePlayer, radius, ignore_height, must_tags)
  return merm and UseOnScene(food, 'GIVE', merm)
end

--------------------------------------------------------------------------------
-- Walter | 沃尔特

local IS_SLINGSHOT = {
  slingshot = true,
  slingshotex = true,
  slingshot999ex = true,
  slingshot2 = true,
  slingshot2ex = true,
}

fn.SwitchSlingshot = function()
  return IsPlaying('walter')
    and SwitchHand(FindInvItemBy(function(item) return IS_SLINGSHOT[Get(item, 'prefab')] end, true)) -- skip_equips
end

--------------------------------------------------------------------------------
-- Woby | 沃比

fn.WobyRummage = function()
  if IsInCD('Rummage Woby') or not IsPlaying('walter') then return end

  local woby = Get(ThePlayer, 'woby_commands_classified', 'GetWoby')
  if woby == Get(ThePlayer, 'replica', 'rider', 'GetMount') then -- is riding on Woby
    return CastFromInv(ThePlayer, Get(STRINGS, 'ACTIONS', 'RUMMAGE', 'GENERIC'))
  elseif ThePlayer:IsNear(woby, 16) then -- Woby is nearby
    return DoControllerAction(woby, 'RUMMAGE')
  end
end

fn.WobyCourier = function()
  if Get(ThePlayer, 'woby_commands_classified', 'IsOutForDelivery') then return end
  if not (IsPlaying('walter') and HasSkill('walter_camp_wobycourier')) then return end

  local woby = Get(ThePlayer, 'woby_commands_classified', 'GetWoby')
  return ThePlayer:IsNear(woby, 16)
    and SetSpell(woby, Get(STRINGS, 'WOBY_COMMANDS', 'COURIER'))
    and (Ctl() and Ctl():PullUpMap(woby, ACTIONS.DIRECTCOURIER_MAP))
end

fn.WobyDash = function() -- credit: 川小胖 workshop-3460815078 from DoDoubleTapDir() in components/playercontroller.lua
  if not (IsPlaying('walter') and HasSkill('walter_woby_dash')) then return end

  local cursor, player = Get(TheInput, 'GetWorldPosition'), Get(ThePlayer, 'GetPosition')
  if not (cursor and player) then return end

  local picker = Get(ThePlayer, 'components', 'playeractionpicker')
  local dir = Get(cursor - player, 'GetNormalized')
  local act = Get(picker and picker:GetDoubleClickActions(nil, dir), 1)
  if Get(act, 'action') ~= ACTIONS.DASH then return end

  local x, z = Get(act, 'pos', 'local_pt', 'x'), Get(act, 'pos', 'local_pt', 'z')
  local no_force, mod_name = Get(act, 'action', 'canforce'), Get(act, 'action', 'mod_name')
  local platform = Get(act, 'pos', 'walkable_platform')
  local platform_relative = platform ~= nil
  return Do(act, 'DoubleTapAction', x, z, no_force, mod_name, platform, platform_relative)
end

--------------------------------------------------------------------------------
-- Wanda | 旺达

local function FindWatch(name) return Find('pocketwatch_' .. name, 'pocketwatch_inactive') end

fn.UsePocketWatchHeal = function() return IsPlaying('wanda') and Use(FindWatch('heal'), 'CAST_POCKETWATCH') end
fn.UsePocketWatchWarp = function() return IsPlaying('wanda') and Use(FindWatch('warp'), 'CAST_POCKETWATCH') end

fn.UsePocketWatchRevive = function() -- credit: RICK workshop-2895442474/scripts/CharacterKeybinds.lua:L650
  if not IsPlaying('wanda') then return end

  local watch = FindWatch('revive')
  local ghost = watch and ThePlayer:GetNearestPlayer(false) -- isalive
  return ghost and ThePlayer:IsNear(ghost, 40) and UseOnScene(watch, 'CAST_POCKETWATCH', ghost)
end

--------------------------------------------------------------------------------

return fn
