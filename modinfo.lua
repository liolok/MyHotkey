local function T(en, zh, zht) return ChooseTranslationTable({ en, zh = zh, zht = zht or zh }) end

name = T('Hotkey of liolok', '热键：李皓奇')
author = T('liolok', '李皓奇')
version = 'VERSION_PLACEHOLDER'
description = T(
  [[󰀏 Tip:
Enable this mod and click "Apply", its key bindings will be way more easy,
and also adjustable in bottom of Settings > Controls page.]],
  [[󰀏 提示：
启用本模组并点击「应用」，它的按键绑定会变得非常方便，
并且也可以在设置 > 控制页面下方实时调整。]]
) .. '\n󰀰 ' .. T('Version: ', '版本：') .. version
api_version = 10
dst_compatible = true
client_only_mod = true
icon = 'modicon.tex'
icon_atlas = 'modicon.xml'
configuration_options = {}

keys_placeholder = {
  {
    description = T('Please Enable Mod First', '请先启用模组'),
    hover = T('Please "Enable" this mod and click "Apply"', '请「启用」本模组并点击「应用」'),
    data = 'KEY_DISABLED',
  },
}

local keyboard = { -- from STRINGS.UI.CONTROLSSCREEN.INPUTS[1] of strings.lua, need to match constants.lua too.
  { 'F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7', 'F8', 'F9', 'F10', 'F11', 'F12', 'Print', 'ScrolLock', 'Pause' },
  { '1', '2', '3', '4', '5', '6', '7', '8', '9', '0' },
  { 'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M' },
  { 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z' },
  { 'Escape', 'Tab', 'CapsLock', 'LShift', 'LCtrl', 'LSuper', 'LAlt' },
  { 'Space', 'RAlt', 'RSuper', 'RCtrl', 'RShift', 'Enter', 'Backspace' },
  { 'BackQuote', 'Minus', 'Equals', 'LeftBracket', 'RightBracket' },
  { 'Backslash', 'Semicolon', 'Quote', 'Comma', 'Period', 'Slash' }, -- punctuation
  { 'Up', 'Down', 'Left', 'Right', 'Insert', 'Delete', 'Home', 'End', 'PageUp', 'PageDown' }, -- navigation
}
local numpad = { '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'Period', 'Divide', 'Multiply', 'Minus', 'Plus' }
local mouse = { '\238\132\130', '\238\132\131', '\238\132\132' } -- Middle Mouse Button, Mouse Button 4 and 5
local key_disabled = { description = 'Disabled', data = 'KEY_DISABLED' }
keys = { key_disabled }
for i = 1, #mouse do
  keys[#keys + 1] = { description = mouse[i], data = mouse[i] }
end
for i = 1, #keyboard do
  for j = 1, #keyboard[i] do
    local key = keyboard[i][j]
    keys[#keys + 1] = { description = key, data = 'KEY_' .. key:upper() }
  end
  keys[#keys + 1] = key_disabled
end
for i = 1, #numpad do
  local key = numpad[i]
  keys[#keys + 1] = { description = 'Numpad ' .. key, data = 'KEY_KP_' .. key:upper() }
end

local function Header(...)
  configuration_options[#configuration_options + 1] =
    { name = T(...), options = { { description = '', data = 0 } }, default = 0 }
end

local function Config(name, label, hover)
  configuration_options[#configuration_options + 1] =
    { name = name, label = label, hover = hover, options = keys_placeholder, default = 'KEY_DISABLED' }
end

Config(
  'DropLantern',
  T('Drop Lantern', '丢弃提灯'),
  T('Drop Light Bulb if no Lantern', '没有提灯的话会丢弃荧光果')
)
Config(
  'UseLantern',
  T('Equip Lantern', '装备提灯'),
  T(
    'Equip a Lantern or switch back to former hand equipment.',
    '装备一个提灯，或切换回之前的手部装备。'
  )
)
Config(
  'UseBeargerFurSack',
  T('Polar Bearger Bin', '极地熊獾桶'),
  T('Open/Close Polar Bearger Bin', '打开/关闭极地熊獾桶')
)
Config(
  'UseCane',
  T('Walking Cane', '步行手杖'),
  T(
    [[Equip a speed-up hand tool, or switch back to former hand equipment.
Priority: Walking Cane > The Lazy Explorer > King's Staff > Charged Elding Spear
> Wooden Walking Stick > Thulecite Club > Speedy Balloon]],
    [[装备一个加速的手部工具，或切换回之前的手部装备。
优先级：步行手杖 > 懒人魔杖 > 国王魔杖 > 充能奔雷矛 > 木手杖 > 铥矿棒 > 迅捷气球]]
  )
)
Config(
  'UseArmorSnurtleShell',
  T('Snurtle Shell Armor', '蜗壳护甲'),
  T('Equip and Use, or siwtch back to former body equipment.', '装备并使用，或切换回之前的身体装备。')
)
Config(
  'UsePurpleAmulet',
  T('Nightmare Amulet', '梦魇护符'),
  T(
    'Equip one, or switch back to the former body equipment.',
    '装备梦魇护符，或切换回之前的身体装备。'
  )
)
Config(
  'UseOrangeAmulet',
  T('The Lazy Forager', '懒人护符'),
  T(
    'Equip one, or switch back to the former body equipment.',
    '装备懒人护符，或切换回之前的身体装备。'
  )
)
Config(
  'UseYellowAmulet',
  T('Magiluminescence', '魔光护符'),
  T(
    'Equip one, or switch back to the former body equipment.',
    '装备魔光护符，或切换回之前的身体装备。'
  )
)
Config(
  'JumpInOrMigrate',
  T('Jump In / Travel via', '跳入/游历'),
  T(
    'Jump In: Wormhole, Big Slimy Pit, Time Rift\nTravel via: Sinkhole, Stairs',
    '跳入：虫洞、硕大的泥坑、时间裂缝\n游历：洞穴、楼梯'
  )
)
Config('ToggleSteeringWheel', T('Steer/Stop', '掌舵/停止'))
Config('ToggleAnchor', T('Lower/Raise Anchor', '下锚/起锚'))
Config(
  'ToggleUmbrella',
  T('Open/Close Umbralla', '打开/关闭暗影伞'),
  T(
    'If no Umbralla on ground, will try to drop one and open.',
    '如果地上没有暗影伞，会尝试丢下一个并打开。'
  )
)
Config('Dance', T('Dance', '跳舞'), T('For Wendy and Maxwell players', '给温蒂和老麦玩家用'))
Config(
  'Murder',
  T('Murder', '谋杀'),
  T('Will ignore Scorching Sunfish & Ice Bream', '会略过炽热太阳鱼和冰鲷鱼')
)
Config(
  'Read',
  T('Read', '阅读'),
  T(
    'Preserve one last usage, also balance durability in Bookcase.',
    '保留最后一次使用，还会在书架里均衡耐久。'
  )
)
Config(
  'BlinkToMostFar',
  T('Telepoof to Furthest', '最远传送'),
  T(
    [[If equipped The Lazy Explorer or King's Staff socketed with Orange Gem,
Telepoof to furthest passible orange spiral position directed by the mouse cursor.]],
    [[装备懒人魔杖或镶嵌橙宝石的国王魔杖时，
传送到鼠标光标所指方向最远且可以落脚的橙色漩涡位置。]]
  )
)
Config('BatchMove', T('Batch Move', '批量移动'))
Config(
  'ClickContainerButton',
  T('Click Container Button', '点击容器按钮'),
  T('For example Cook/Wrap/Destroy', '比如烹饪/打包/摧毁')
)
Config(
  'SaveGame',
  T('Save Game', '保存游戏'),
  T('Press twice or hold to confirm action!', '双击或按住以确认操作！')
)
Config(
  'ResetGame',
  T('Reset Game', '重置游戏'),
  T(
    'Restart the server from the last save.\nPress twice or hold to confirm action!',
    '从最后的存档重启服务器。\n双击或按住以确认操作！'
  )
)
Config('ToggleMovementPrediction', T('Toggle Movement Prediction', '切换延迟补偿'))

Header('Willow', '薇洛')
Config(
  'UseLighter',
  T('Willow: Lighter', '薇洛：打火机'),
  T('Equip Lighter, or switch back to former hand equipment.', '装备打火机，或切换回之前的手部装备。')
)
Config(
  'ToggleLighterChannelCast',
  T('Willow: Absorb Fire or Stop', '薇洛：吸火/停止'),
  T(
    'Equip Lighter and "Absorb Fire", or "Stop Absorbing Fire".',
    '装备打火机并“吸火”，或者“停止吸火”。'
  )
)
Config('DropBernie', T('Willow: Drop Bernie', '薇洛：丢弃伯尼'))
Config('PickUpBernie', T('Willow: Pick Up Bernie', '薇洛：拾起伯尼'))
Config('FireThrow', T('Willow: Flame Cast (Fast)', '薇洛：火焰投掷（快速）'))
Config('FireThrowIndicator', T('Willow: Flame Cast (Manual)', '薇洛：火焰投掷（手动）'))
Config('FireBurst', T('Willow: Combustion', '薇洛：燃烧术'))
Config('FireBall', T('Willow: Fire Ball (Fast)', '薇洛：火球术（快速）'))
Config('FireBallIndicator', T('Willow: Fire Ball (Manual)', '薇洛：火球术（手动）'))
Config('FireFrenzy', T('Willow: Burning Frenzy', '薇洛：狂热焚烧'))
Config('FireLunar', T('Willow: Lunar Flame', '薇洛：月焰'))
Config('FireShadow', T('Willow: Shadow Fire', '薇洛：暗焰'))

Header('Wolfgang', '沃尔夫冈')
Config(
  'UseDumbBell',
  T('Wolfgang: Dumbbell', '沃尔夫冈：哑铃'),
  T(
    [[Equip Dumbbell, or switch back to former hand equipment.
Priority: Gembell > Marbell > Golden Dumbbell > Dumbbell > Icebell > Firebell > Thermbell]],
    [[装备哑铃，或切换回之前的手部装备。
优先级：宝石 > 大理石 > 黄金 > 石头 > 冰铃 > 火铃 > 热铃]]
  )
)
Config(
  'LiftDumbbellOrStop',
  T('Wolfgang: Lift Dumbbell or Stop', '沃尔夫冈：举重/停止'),
  T(
    [[Equip Dumbbell and "Lift", or "Stop Lifting".
Priority: Gembell > Marbell > Golden Dumbbell > Dumbbell > Icebell > Firebell > Thermbell]],
    [[装备哑铃并“举起”，或者“停止举重”。
优先级：宝石 > 大理石 > 黄金 > 石头 > 冰铃 > 火铃 > 热铃]]
  )
)
Config(
  'ThrowDumbbell',
  T('Wolfgang: Throw Dumbbell', '沃尔夫冈：投掷哑铃'),
  T('Key binding will disable vanilla right-click throw', '键位绑定会禁用原生的右键投掷')
)

Header('Wendy', '温蒂')
Config('WalkToLostToy', T("Wendy: Walk to Pipspook's lost toy", '温蒂：走向小惊吓遗失的玩具'))

Header('Abigail', '阿比盖尔')
Config(
  'UseFastRegenElixir',
  T('Abigail: Apply Spectral Cure-All', '阿比盖尔：使用灵魂万灵药'),
  T('Picnic Casket Supported', '支持野餐盒')
)
Config('SummonOrRecallAbigail', T('Abigail: Summon / Recall', '阿比盖尔：召唤/解除召唤'))
Config('CommuneWithSummoned', T('Abigail: Rile Up / Soothe', '阿比盖尔：激怒/安慰'))
Config('AbigailEscape', T('Abigail: Escape', '阿比盖尔：逃离'))
Config('AbigailAttackAt', T('Abigail: Attack At', '阿比盖尔：攻击'))
Config('AbigailHauntAt', T('Abigail: Haunt At', '阿比盖尔：作祟'))
Config('AbigailScare', T('Abigail: Scare', '阿比盖尔：惊吓'))

Header('WX-78')
Config('ToggleWxScreech', T('WX-78: Initiate/Terminate Sonic Waves', 'WX-78：启动/终止声波'))
Config('ToggleWxShielding', T('WX-78: Activate/Deactivate Block', 'WX-78：激活/关闭格挡'))

Header('Woodie', '伍迪')
Config(
  'UseWereItem',
  T('Woodie: Kitschy Idol', '伍迪：俗气雕像'),
  T(
    'Find first idol in inventory bar then backpack, unequip all except backpack then eat.',
    '在物品栏和背包找到第一个雕像，卸下背包之外所有装备再吃。'
  )
)

Header('Maxwell', '麦斯威尔')
Config(
  'UseMagicianToolOrStop',
  T("Maxwell: Magician's Top Hat", '麦斯威尔：魔术师高礼帽'),
  T("Use Magician's Top Hat, or Stop.", '使用魔术师高礼帽，或者停止。')
)
Config('ShadowWorker', T('Maxwell: Shadow Servant (Fast)', '麦斯威尔：暗影仆人（快速）'))
Config('ShadowWorkerIndicator', T('Maxwell: Shadow Servant (Manual)', '麦斯威尔：暗影仆人（手动）'))
Config('ShadowProtector', T('Maxwell: Shadow Duelist (Fast)', '麦斯威尔：暗影角斗士（快速）'))
Config('ShadowProtectorIndicator', T('Maxwell: Shadow Duelist (Manual)', '麦斯威尔：暗影角斗士（手动）'))
Config('ShadowTrap', T('Maxwell: Shadow Sneak (Fast)', '麦斯威尔：暗影陷阱（快速）'))
Config('ShadowTrapIndicator', T('Maxwell: Shadow Sneak (Manual)', '麦斯威尔：暗影陷阱（手动）'))
Config('ShadowPillars', T('Maxwell: Shadow Prison (Fast)', '麦斯威尔：暗影囚牢（快速）'))
Config('ShadowPillarsIndicator', T('Maxwell: Shadow Prison (Manual)', '麦斯威尔：暗影囚牢（手动）'))
Config('AttackShadowMinion', T('Maxwell: Attack Shadow Puppet', '麦斯威尔：攻击暗影傀儡'))

Header('Wigfrid', '薇格弗德')
Config(
  'UseBattleSong',
  T('Wigfrid: Sing Battle Call', '薇格弗德：吟唱战斗号子'),
  T('Battle Call Canister Supported', '支持战斗号子罐')
)
Config(
  'StrikeOrBlock',
  T('Wigfrid: Lightning Strike / Block', '薇格弗德：闪电突袭/格挡'),
  T(
    'Dash up to 8 walls far, short dash to cursor is also allowed.',
    '冲刺最远可达两格地皮，也可以短距离冲到光标处。'
  )
)

Header('Webber', '韦伯')
Config(
  'UseSpiderWhistle',
  T('Webber: Whistle', '韦伯：口哨'),
  T(
    "Blow to Herd Spiders, or craft a whistle if don't have one.",
    '吹哨召集蜘蛛，如果没有的话会制作一个口哨。'
  )
)

Header('Winona', '薇诺娜')
Config(
  'UseTeleBrella',
  T('Winona: Portasol', '薇诺娜：传送伞'),
  T('Equip a Portasol and Activate it', '装备一个传送伞并激活')
)
Config('CatapultWakeUp', T('Catapult: Arm', '投石机：武装'))
Config('CatapultBoost', T('Catapult: Barrage', '投石机：齐射'), T("Doesn't require skill", '不需要技能'))
Config(
  'CatapultVolley',
  T('Catapult: Target (Fast)', '投石机：瞄准（快速）'),
  T("Doesn't require skill", '不需要技能')
)
Config(
  'CatapultVolleyIndicator',
  T('Catapult: Target (Manual)', '投石机：瞄准（手动）'),
  T("Doesn't require skill", '不需要技能')
)
Config('CatapultElementalVolley', T('Catapult: Planar Strike (Fast)', '投石机：位面袭击（快速）'))
Config(
  'CatapultElementalVolleyIndicator',
  T('Catapult: Planar Strike (Manual)', '投石机：位面袭击（手动）')
)

Header('Wormwood', '沃姆伍德')
Config('MakeLivingLog', T('Wormwood: Grow Living Log', '沃姆伍德：生长活木头'))
Config('MakeLightFlier', T('Wormwood: Transform Bulbous Lightbug', '沃姆伍德：变形球状光虫'))
Config(
  'FertilizeSpoiledFood',
  T('Wormwood: Fertilize self with Rot', '沃姆伍德：用腐烂物给自己施肥'),
  T('Tackle Box Supported', '支持钓具箱')
)

Header('Wurt', '沃特')
Config(
  'HireMermGuard',
  T('Wurt: Hire Loyal Merm Guard', '沃特：雇佣忠诚鱼人守卫'),
  T(
    'Food Priority: Stone Fruit > Kelp Patch > Kelp Fronds > Carrot > Ratatouille > Freshwater Fish',
    '食物优先级：石果 > 海带补丁 > 海带叶 > 胡萝卜 > 蔬菜杂烩 > 淡水鱼'
  )
)

Header('Walter', '沃尔特')
Config('SwitchSlingshot', T('Walter: Switch Slingshots', '沃尔特：切换弹弓'))

Header('Woby', '沃比')
Config('WobyRummage', T('Woby: Open/Close', '沃比：打开/关闭'))
Config('WobyCourier', T('Woby: Deliver', '沃比：运送'))
Config(
  'WobyDash',
  T('Woby: Dash', '沃比：冲刺'),
  T('Key binding will disable vanilla double tapping dash', '键位绑定会禁用原生的双击冲刺')
)

Header('Wanda', '旺达')
Config('UsePocketWatchHeal', T('Wanda: Activate Ageless Watch', '旺达：激活不老表'))
Config('UsePocketWatchWarp', T('Wanda: Activate Backstep Watch', '旺达：激活倒走表'))
Config('UsePocketWatchRevive', T('Wanda: Revive with Second Chance Watch', '旺达：第二次机会表复活队友'))
