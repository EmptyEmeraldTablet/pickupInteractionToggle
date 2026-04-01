local json = require("json")

local MOD_NAME = "Pickup Interaction Toggle"
local LOG_PREFIX = "[Pickup Toggle] "
local mod = RegisterMod(MOD_NAME, 1)

mod.Settings = {}

mod.Input = {
	PrevPressed = false,
	Cooldown = 0,
}

mod.UI = {
	StatusTimer = 0,
	Font = nil,
}

local function get_ui_font()
	if mod.UI.Font ~= nil then
		return mod.UI.Font
	end
	local font = Font()
	font:Load("font/pftempestasevencondensed.fnt")
	mod.UI.Font = font
	return font
end

local function get_text_width(text)
	local font = get_ui_font()
	if font and font.GetStringWidthUTF8 then
		return font:GetStringWidthUTF8(text)
	end
	if font and font.GetStringWidth then
		return font:GetStringWidth(text)
	end
	return #text * 6
end

local function printlog(string, gameconsole)
	Isaac.DebugString(LOG_PREFIX..string)
	if gameconsole == true then
		print(string)
	end
end

local ConfigDefaults = nil

local function copy_table(source)
	local result = {}
	for key, value in pairs(source) do
		if type(value) == "table" then
			result[key] = copy_table(value)
		else
			result[key] = value
		end
	end
	return result
end

local function build_settings_defaults()
	local defaults = {
		ToggleKey = Keyboard.KEY_N,
		Enabled = false,
		trinkets_blocked = true,
		Debug = false,
		PrimaryMode = 2,
		SecondaryMode = 1,
		SecondaryKey_K = Keyboard.KEY_LEFT_CONTROL,
		SecondaryKey_C = Controller.TRIGGER_RIGHT,
		ShowStatus = true,
		StatusMode = 2,
		StatusDuration = 90,
	}
	for _, vdata in pairs(mod.Pickups) do
		for _, sdata in pairs(vdata.subtypes) do
			defaults[sdata.name.."_blocked"] = sdata.blocked == true
		end
	end
	return defaults
end

local function merge_settings(defaults, saved)
	local merged = copy_table(defaults)
	if type(saved) ~= "table" then
		return merged
	end
	for key, value in pairs(saved) do
		if defaults[key] ~= nil then
			merged[key] = value
		end
	end
	return merged
end

local function save_settings()
	local jsonString = json.encode(mod.Settings)
	mod:SaveData(jsonString)
end

local function load_settings()
	local defaults = build_settings_defaults()
	local merged = defaults
	if mod:HasData() then
		local ok, decoded = pcall(json.decode, mod:LoadData())
		if ok and type(decoded) == "table" then
			merged = merge_settings(defaults, decoded)
		end
	end
	mod.Settings = merged
	ConfigDefaults = copy_table(defaults)
	if ModConfigMenu then
		ModConfigMenu.Config[MOD_NAME] = mod.Settings
	end
end

local function get_setting(key, fallback)
	local value = mod.Settings[key]
	if value == nil then
		return fallback
	end
	return value
end

mod.Pickups = {
	[PickupVariant.PICKUP_COIN] = {
		id = PickupVariant.PICKUP_COIN,
		name = "Coins",
		subtypes = {
			[CoinSubType.COIN_PENNY]        = {name = "Penny",             blocked = true , value = 1 , id = CoinSubType.COIN_PENNY        },
			[CoinSubType.COIN_NICKEL]       = {name = "Nickel",            blocked = true , value = 5 , id = CoinSubType.COIN_NICKEL       },
			[CoinSubType.COIN_DIME]         = {name = "Dime",              blocked = true , value = 10, id = CoinSubType.COIN_DIME         },
			[CoinSubType.COIN_DOUBLEPACK]   = {name = "Double Penny",      blocked = true , value = 2 , id = CoinSubType.COIN_DOUBLEPACK   },
			[CoinSubType.COIN_LUCKYPENNY]   = {name = "Lucky Penny",       blocked = true , value = 1 , id = CoinSubType.COIN_LUCKYPENNY   },
			[CoinSubType.COIN_STICKYNICKEL] = {name = "Sticky Nickel",     blocked = true , value = 5 , id = CoinSubType.COIN_STICKYNICKEL },
			[CoinSubType.COIN_GOLDEN]       = {name = "Golden Penny",      blocked = true , value = 1 , id = CoinSubType.COIN_GOLDEN       },
		},
	},
	[PickupVariant.PICKUP_KEY] = {
		id = PickupVariant.PICKUP_KEY,
		name = "Keys",
		subtypes = {
			[KeySubType.KEY_NORMAL]         = {name = "Key",               blocked = true , value = 1 , id = KeySubType.KEY_NORMAL          },
			[KeySubType.KEY_GOLDEN]         = {name = "Golden Key",        blocked = true , value = 0 , id = KeySubType.KEY_GOLDEN          , golden = true },
			[KeySubType.KEY_DOUBLEPACK]     = {name = "Key-chain",          blocked = true , value = 2 , id = KeySubType.KEY_DOUBLEPACK     },
			[KeySubType.KEY_CHARGED]        = {name = "Charged Key",       blocked = true , value = 1 , id = KeySubType.KEY_CHARGED         , charged = true},
		},
	},
	[PickupVariant.PICKUP_BOMB] = {
		id = PickupVariant.PICKUP_BOMB,
		name = "Bombs",
		subtypes = {
			[BombSubType.BOMB_NORMAL]       = {name = "Bomb",              blocked = true , value = 1 , id = BombSubType.BOMB_NORMAL       },
			[BombSubType.BOMB_DOUBLEPACK]   = {name = "Double Bomb",       blocked = true , value = 2 , id = BombSubType.BOMB_DOUBLEPACK   },
			-- [BombSubType.BOMB_TROLL]        = {name = "Troll Bomb",        blocked = false, value = 0 , id = BombSubType.BOMB_TROLL        },
			[BombSubType.BOMB_GOLDEN]       = {name = "Golden Bomb",       blocked = true , value = 0 , id = BombSubType.BOMB_GOLDEN        , golden = true },
			-- [BombSubType.BOMB_SUPERTROLL]   = {name = "Super Troll Bomb",  blocked = false, value = 0 , id = BombSubType.BOMB_SUPERTROLL   },
			-- [BombSubType.BOMB_GOLDENTROLL]  = {name = "Golden Troll Bomb", blocked = false, value = 0 , id = BombSubType.BOMB_GOLDENTROLL  },
			-- [BombSubType.BOMB_GIGA]         = {name = "Giga-Bomb",         blocked = false, value = 0 , id = BombSubType.BOMB_GIGA         },
		},
	},
	[PickupVariant.PICKUP_POOP] = { --Support for tainted ???
		id = PickupVariant.PICKUP_POOP,
		name = "Poop",
		subtypes = {
			[PoopPickupSubType.POOP_SMALL]  = {name = "Little poop",       blocked = true,  value = 1 , id = PoopPickupSubType.POOP_SMALL  },
			[PoopPickupSubType.POOP_BIG]    = {name = "Poop Nugget",       blocked = true,  value = 3 , id = PoopPickupSubType.POOP_BIG    },
		},
	},
}

local function ResetConfigData()
	if ModConfigMenu then
		if ConfigDefaults == nil then 
			printlog("Error! Unable to reset config data!", true)
			return 
		end

		printlog("Warning! Resetting all config data!", true)

		mod.Settings = copy_table(ConfigDefaults)
		ModConfigMenu.Config[MOD_NAME] = mod.Settings
		save_settings()
	end
end

local function ConfigAddSave(config)
	local OldOnChange = config.OnChange
	config.OnChange = function(...)
		OldOnChange(...)
		save_settings()
	end
end

function mod.BuildConfigMenu()
	if ModConfigMenu then
		ModConfigMenu.Config[MOD_NAME] = mod.Settings
		-- if ModConfigMenu.GetCategoryIDByName(MOD_NAME) then
		-- 	ModConfigMenu.RemoveCategory(MOD_NAME)
		-- end

		--Pickups
		ModConfigMenu.AddSpace(MOD_NAME, "Pickups")

		for vindex, vdata in pairs(mod.Pickups) do
			ModConfigMenu.AddText(MOD_NAME, "Pickups", vdata.name)
			for sindex, sdata in pairs(vdata.subtypes) do
				local configset = ModConfigMenu.AddBooleanSetting(
					MOD_NAME, --category
					"Pickups", --Subcategory
					sdata.name.."_blocked", --attribute in table
					get_setting(sdata.name.."_blocked", sdata.blocked), --default value
					sdata.name, --display text
					{ --value display text
						[true] = "On",
						[false] = "Off"
					},
					"Should this mod interfere with picking up a "..sdata.name.."? This is ignored on the \"Mod off\", \"Push all\", and \"Phase all\" modes."
				)
				ConfigAddSave(configset)
			end
			ModConfigMenu.AddSpace(MOD_NAME, "Pickups")
		end
		ModConfigMenu.AddText(MOD_NAME, "Pickups", "Miscellaneous")
		local configset = ModConfigMenu.AddBooleanSetting(
			MOD_NAME, --category
			"Pickups", --Subcategory
			"trinkets_blocked", --attribute in table
			get_setting("trinkets_blocked", true), --default value
			"Trinkets", --display text
			{ --value display text
				[true] = "On",
				[false] = "Off"
			},
			"Should this mod interfere with picking up Trinkets? This is ignored on the \"Mod off\", \"Push all\", and \"Phase all\" modes."
		)
		ConfigAddSave(configset)

		--Controls
		ModConfigMenu.AddSpace(MOD_NAME, "Controls")

		ModConfigMenu.AddText(MOD_NAME, "Controls", "Keybind")
		local configset = ModConfigMenu.AddKeyboardSetting(
			MOD_NAME, --category
			"Controls", -- subcategory
			"ToggleKey", --attribute in table
			get_setting("ToggleKey", Keyboard.KEY_N), --default value
			"Toggle pickup block", --display text
			true, --if (keyboard) is displayed after the key text
			"Key to toggle pickup blocking on or off."
		)
		ConfigAddSave(configset)

		local configset = ModConfigMenu.AddKeyboardSetting(
			MOD_NAME, --category
			"Controls", -- subcategory
			"SecondaryKey_K", --attribute in table
			get_setting("SecondaryKey_K", 341), --default value (Left ctrl)
			"Alt mode", --display text
			true, --if (keyboard) is displayed after the key text
			"What botton should activate the secondary mode on Keyboard."
		)
		ConfigAddSave(configset)

		local configset = ModConfigMenu.AddControllerSetting(
			MOD_NAME, --category
			"Controls", -- subcategory
			"SecondaryKey_C", --attribute in table
			get_setting("SecondaryKey_C", Controller.TRIGGER_RIGHT), --default value
			"Alt mode", --display text
			true, --if (controller) is displayed after the key text
			"What botton should activate the secondary mode on Controller."
		)
		ConfigAddSave(configset)

		ModConfigMenu.AddSpace(MOD_NAME, "Controls")

		local modes = { --value display text
			[1] = "Mod Off",
			[2] = "Push Unneeded",
			[3] = "Push All",
			[4] = "Phase Unneeded",
			[5] = "Phase All"
		}

		ModConfigMenu.AddText(MOD_NAME, "Controls", "Modes")
		local configset = ModConfigMenu.AddNumberSetting(
			MOD_NAME, --category
			"Controls", -- subcategory
			"PrimaryMode", --attribute in table
			1, --minimum value
			5, --max value
			get_setting("PrimaryMode", 2), --default value (Push Unneeded)
			"Primary mode", --display text
			modes, --value display text
			"The mode this mod will use when the alt mode key is NOT held"
		)
		ConfigAddSave(configset)
		local configset = ModConfigMenu.AddNumberSetting(
			MOD_NAME, --category
			"Controls", -- subcategory
			"SecondaryMode", --attribute in table
			1, --minimum value
			5, --max value
			get_setting("SecondaryMode", 1), --default value (Mod off)
			"Alternate mode", --display text
			modes, --value display text
			"The mode this mod will use when the alt mode key is held"
		)
		ConfigAddSave(configset)

		--Debug
		ModConfigMenu.AddSpace(MOD_NAME, "Debug")

		local configset = ModConfigMenu.AddBooleanSetting(
			MOD_NAME, --category
			"Debug", --Subcategory
			"Debug", --attribute in table
			get_setting("Debug", false), --default value
			"Debug", --display text
			{ --value display text
				[true] = "On",
				[false] = "Off"
			},
			""
		)
		ConfigAddSave(configset)

		ModConfigMenu.AddSpace(MOD_NAME, "Debug")

		local ResetConfig = ModConfigMenu.AddBooleanSetting(
			MOD_NAME, --category
			"Debug", --Subcategory
			"Reset", --attribute in table
			false, --default value
			"Reset Pickups Config" --display text
		)
		ResetConfig.Display = function()
			return "!Reset Pickups Config!"
		end
		ResetConfig.OnChange = function()
			ResetConfigData()
		end

		--UI
		ModConfigMenu.AddSpace(MOD_NAME, "UI")
		ModConfigMenu.AddText(MOD_NAME, "UI", "Status Display")
		local configset = ModConfigMenu.AddBooleanSetting(
			MOD_NAME,
			"UI",
			"ShowStatus",
			get_setting("ShowStatus", true),
			"Show status text",
			{
				[true] = "On",
				[false] = "Off"
			},
			"Show the pickup block status on-screen."
		)
		ConfigAddSave(configset)

		local statusModes = {
			[1] = "Always",
			[2] = "On toggle",
		}
		configset = ModConfigMenu.AddNumberSetting(
			MOD_NAME,
			"UI",
			"StatusMode",
			1,
			2,
			get_setting("StatusMode", 2),
			"Display mode",
			statusModes,
			"When the status text should be visible."
		)
		ConfigAddSave(configset)

		configset = ModConfigMenu.AddNumberSetting(
			MOD_NAME,
			"UI",
			"StatusDuration",
			30,
			300,
			get_setting("StatusDuration", 90),
			"Display time (frames)",
			nil,
			"How long the status text stays visible after toggling."
		)
		ConfigAddSave(configset)

	end
end
load_settings()
mod.BuildConfigMenu()




local function GetModPickupData(Variantid, Subtypeid)
	local vdata
	local sdata
	vdata = mod.Pickups[Variantid]
	if vdata ~= nil then
		sdata = vdata.subtypes[Subtypeid]
	end

	return sdata, vdata
end

local function IsBlocked(Variantid, Subtypeid)
	local Pickup = GetModPickupData(Variantid, Subtypeid)
	if Pickup ~= nil then
		local config = get_setting(Pickup.name.."_blocked", Pickup.blocked)
		return config

	elseif Variantid == PickupVariant.PICKUP_TRINKET then
		local config = get_setting("trinkets_blocked", true)
		return config
	end
end

local function ShouldBlockPickup(Variantid, Subtypeid)
	local blocked = IsBlocked(Variantid, Subtypeid)
	if blocked == nil then
		return true
	end
	return blocked == true
end

function mod.CanHold(Player, EntityPickup, Variantid, Subtype)
	local Consumables = {
    	[PickupVariant.PICKUP_COIN] = {
	    	current = Player:GetNumCoins(),
	    	hasgold = nil,
	    	max = 99,
	    },
    	[PickupVariant.PICKUP_KEY] = {
	    	current = Player:GetNumKeys(),
	    	hasgold = Player:HasGoldenKey(),
	    	max = 99,
	    },
    	[PickupVariant.PICKUP_BOMB] = {
	    	current = Player:GetNumBombs(),
	    	hasgold = Player:HasGoldenBomb(),
	    	max = 99,
	    },
	    [PickupVariant.PICKUP_POOP] = {
	    	current = Player:GetPoopMana(),
	    	hasgold = nil,
	    	max = Player:GetMaxPoopMana(),
		},
	}
	if Player:HasCollectible(CollectibleType.COLLECTIBLE_DEEP_POCKETS) then
		Consumables[PickupVariant.PICKUP_COIN].max = 999
	end

	local Pickup, Variant = GetModPickupData(Variantid, Subtype)

	if Pickup ~= nil and Variant ~= nil then
		if EntityPickup.Timeout ~= -1 then
			return true, "PICKUP_TIMEOUT" -- Pickup is temporary, it would be wasteful to not grab it.
		end
		if Pickup.golden == true then
			if Consumables[Variant.id].hasgold == true then
				return false, "HAS_GOLD" -- Already has gold
			else
				return true, "NEEDS_GOLD" -- Needs the gold, skip other conditions
			end
		end
		if Pickup.charged == true then
			local actives = {}
			local result, reason = nil
			for k, slot in pairs(ActiveSlot) do
				if Player:GetActiveItem(slot) ~= 0 then
					table.insert(actives, Player:GetActiveItem(slot))
					if Player:NeedsCharge(slot) then
						return true, "NEEDS_CHARGE_"..slot -- Needs the charge, skip the rest
					end
				end
			end
			if #actives > 0 then
				return false, "FULL_CHARGE" -- The player has full charge on all held items
			end
		end
		if Pickup.value ~= nil and Pickup.value > 0 then
			if Consumables[Variant.id].current + Pickup.value > Consumables[Variant.id].max then
				return false, "OVERFLOW" -- Amount given will overflow
			end
		end
		return true, "SKIP" -- Is not suitable for any conditions.


	else -- Special cases
		if Variantid == PickupVariant.PICKUP_TRINKET then
			local max = Player:GetMaxTrinkets()
			for i = 0, (max - 1) do
				if Player.GetTrinket(Player, i) == 0 then
					return true, "EMPTY_TRINKET" -- The Player has an open trinket slot
				end
			end
			local trinkets_blocked = false
			if ModConfigMenu then
				trinkets_blocked = ModConfigMenu.Config[MOD_NAME]["trinkets_blocked"]
			end
			if trinkets_blocked then
				return false, "FULL_TRINKETS" -- All trinket slots are full
			else
				return true, "TRINKETS_UNBLOCKED" -- The Player has set trinkets to not be blocked
			end
		end
	end
	return nil, "NOT_LISTED" -- Was not in the preconfigured list, Ignoring.
end

mod.Modes = {
	[1] = function() -- Mod Off
		return nil
	end,
	[2] = function(Player, Pickup) -- Push Unneeded
		if mod.CanHold(Player, Pickup, Pickup.Variant, Pickup.SubType) == false and IsBlocked(Pickup.Variant, Pickup.SubType) == true then
			return false
		end
	end,
	[3] = function() -- Push All
		return false
	end,
	[4] = function(Player, Pickup) -- Phase Unneeded
		if mod.CanHold(Player, Pickup, Pickup.Variant, Pickup.SubType) == false and IsBlocked(Pickup.Variant, Pickup.SubType) == true then
			return true
		end
	end,
	[5] = function() -- Phase All
		return true
	end
}

function mod.onPrePickupCollision(moddata, EntityPickup, EntityPlayer)
	local Pickup = EntityPickup:ToPickup()
	local Player = EntityPlayer:ToPlayer()
	if Player == nil then
		return nil
	end
	if mod.Settings.Enabled then
		if ShouldBlockPickup(Pickup.Variant, Pickup.SubType) then
			return false
		end
	end
end

function mod.onPostUpdate()
	local Player = Isaac.GetPlayer(0)
	if Player == nil then
		return
	end

	local toggleKey = get_setting("ToggleKey", Keyboard.KEY_N)
	local pressed = Input.IsButtonPressed(toggleKey, 0)
	if mod.Input.Cooldown > 0 then
		mod.Input.Cooldown = mod.Input.Cooldown - 1
	end
	if pressed and not mod.Input.PrevPressed and mod.Input.Cooldown == 0 then
		mod.Settings.Enabled = not mod.Settings.Enabled
		mod.Input.Cooldown = 5
		mod.UI.StatusTimer = get_setting("StatusDuration", 90)
		save_settings()
		if mod.Settings.Enabled then
			printlog("Pickup blocking: ON", true)
		else
			printlog("Pickup blocking: OFF", true)
		end
	end
	if mod.UI.StatusTimer > 0 then
		mod.UI.StatusTimer = mod.UI.StatusTimer - 1
	end
	mod.Input.PrevPressed = pressed
end

function mod.onPostRender()
	if get_setting("ShowStatus", true) ~= true then
		return
	end

	local mode = get_setting("StatusMode", 2)
	if mode ~= 1 and mod.UI.StatusTimer <= 0 then
		return
	end

	local game = Game()
	if game and game.IsPaused and game:IsPaused() then
		return
	end
	local hud = game and game.GetHUD and game:GetHUD()
	if hud and hud.IsVisible and not hud:IsVisible() then
		return
	end

	local text = "Pickup Block: "..(mod.Settings.Enabled and "ON" or "OFF")
	local hudOffset = Options.HUDOffset or 0
	local screenW = Isaac.GetScreenWidth()
	local textWidth = get_text_width(text)
	local x = math.max(0, math.floor((screenW - textWidth) / 2))
	local y = 6 + (hudOffset * 12)
	local r, g, b = 1, 0.35, 0.35
	if mod.Settings.Enabled then
		r, g, b = 0.35, 1, 0.35
	end
	Isaac.RenderText(text, x + 1, y + 1, 0, 0, 0, 0.6)
	Isaac.RenderText(text, x, y, r, g, b, 0.9)
end

function mod.onPostGameStart(IsContinued)
	load_settings()
	mod.UI.StatusTimer = 0
end

mod:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, mod.onPrePickupCollision)
mod:AddCallback(ModCallbacks.MC_POST_UPDATE, mod.onPostUpdate)
mod:AddCallback(ModCallbacks.MC_POST_RENDER, mod.onPostRender)

mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, mod.onPostGameStart)
