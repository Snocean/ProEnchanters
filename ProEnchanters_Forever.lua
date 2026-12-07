-- Output goes through PEPrint (ChatTab.lua) so it can use the optional
-- ProEnchanters chat tab; plain print if ChatTab.lua is not loaded.
local print = PEPrint or print

-- First Initilizations
local version = "v14.4"
ProEnchantersOptions = ProEnchantersOptions or {}
ProEnchantersCharOptions = ProEnchantersCharOptions or {}
ProEnchantersLog = ProEnchantersLog or {}
ProEnchantersPopupLog = ProEnchantersPopupLog or {}
ProEnchantersSessionLog = ProEnchantersSessionLog or {}
ProEnchantersTradeHistory = ProEnchantersTradeHistory or {}
ProEnchantersOptions.filters = ProEnchantersOptions.filters or {}
ProEnchantersCharOptions.filters = ProEnchantersCharOptions.filters or {}
ProEnchantersWorkOrderFrames = {}
ProEnchantersOptions.favorites = ProEnchantersOptions.favorites or {}
ProEnchantersOptions.reagents = ProEnchantersOptions.reagents or {}
ProEnchantersOptions.favoritecrafts = ProEnchantersOptions.favoritecrafts or {}
ProEnchantersOptions.recentwhispers = {}
ProEnchantersOptions.tempignore = ProEnchantersOptions.tempignore or {}
ProEnchantersOptions.addoninvited = ProEnchantersOptions.addoninvited or {}
ProEnchantersOptions.soundsettings = ProEnchantersOptions.soundsettings or {}
ProEnchantersTables = {} or ProEnchantersTables
ProEnchantersTables.CombinedEnchants = {} or ProEnchantersTables.CombinedEnchants
PELastInvited = "start"

-- Mainline-engine clients (WoW Forever) no longer have GameTooltip:AddSpellByID
function PEAddSpellToTooltip(spellId)
	if GameTooltip.AddSpellByID then
		GameTooltip:AddSpellByID(spellId)
	else
		GameTooltip:SetSpellByID(spellId)
	end
end

-- SetRaidTarget is a protected function on the mainline UI engine (WoW Forever):
-- calling it from addon code raises ADDON_ACTION_FORBIDDEN and the "blocked from
-- an action only available to the Blizzard UI" popup. The raid icon put on the
-- player when a customer joins the group is therefore only set on Classic clients.
function PESetPlayerRaidIcon(iconIndex)
	if WOW_PROJECT_ID == 18 then
		return
	end
	SetRaidTarget(GetUnitName("player"), iconIndex)
end
local enchantButtons = {}
local enchantFilterCheckboxes = {}
PEFilteredWords = {}
PETriggerWords = {}
PEtradeWhoItems = PEtradeWhoItems or {}
PEtradeWhoItems.player = PEtradeWhoItems.player or {}
PEtradeWhoItems.target = PEtradeWhoItems.target or {}
-- local AddonInvite = false
-- Name of a unit in the form ProEnchanters stores and compares names. WoW Forever
-- characters have a first and a last name: UnitName returns only the first name
-- (the last name comes back as the second, normally realm, value), while chat
-- events and GetUnitName(unit, true) give the full "First Last". Work orders and
-- trade history are keyed by the chat name, so the full name is used there.
-- Classic clients keep UnitName, whose result is unchanged.
function PEGetUnitName(unit)
	if WOW_PROJECT_ID == 18 then
		return GetUnitName(unit, true)
	end
	return UnitName(unit)
end

-- Opens the chat edit box ready to whisper playerName. WoW Forever character
-- names contain a space ("First Last"), which "/w First Last " would split into
-- a target ("First") and a message ("Last"), so the whisper target is set
-- directly whenever the client provides a helper for it.
function PEOpenWhisper(playerName)
	if ChatFrameUtil and ChatFrameUtil.SendTell then
		ChatFrameUtil.SendTell(playerName)
	elseif ChatFrame_SendTell then
		ChatFrame_SendTell(playerName)
	else
		ChatFrame_OpenChat("/w " .. playerName .. " ")
	end
end

local selfPlayerName = PEGetUnitName("player")
-- local NonAddonInvite = true
local LocalLanguage = PELocales[GetLocale()]
local FontSize = 12
PEPlayerInvited = {}
useAllMats = false
local maxPartySizeReached = false
local normHeight = 630
local tradeYoffset = 0
local target = ""
local isConnected = true
-- Outgoing messages go through PESendChatMessage (MessageVariables.lua), which
-- expands LOCATION, MAPPIN and PROFLINK; plain SendChatMessage without it.
-- Resolved at call time, so the TOC load order of the two files does not matter.
local SendChatMessage = function(...)
	return (PESendChatMessage or _G.SendChatMessage)(...)
end
local LSM = LibStub("LibSharedMedia-3.0")
local LibDD = LibStub:GetLibrary("LibUIDropDownMenu-4.0")
local mouseFocus = ""
local tempEnchValue = ""
PEcacheCheck = false
PEsettingsWindowCheck = false

-- The Target button pings you instead when the customer box holds your own name.
-- Ping type: "" (plain ping), "assist" (green), "attack", "warning" or "onmyway"
PE_SELF_PING_TYPE = ""
ProEnchantersMsgLogHistory = ProEnchantersMsgLogHistory or {}
ProEnchantersMsgLogHistory["orderedTimes"] = ProEnchantersMsgLogHistory["orderedTimes"] or {}
ProEnchantersMsgLogHistory["loggedPlayers"] = ProEnchantersMsgLogHistory["loggedPlayers"] or {}
ProEnchantersMsgLogHistory["timesTables"] = ProEnchantersMsgLogHistory["timesTables"] or {}
local defchatframelimit = DEFAULT_CHAT_FRAME:GetMaxLines()

-- Minimap Stuff done through Ace ?? NO CLUE WHAT I'M DOIN THO
local addon = LibStub("AceAddon-3.0"):NewAddon("ProEnchanters")
local icon = LibStub("LibDBIcon-1.0", true)
local PELDB = LibStub("LibDataBroker-1.1"):NewDataObject("ProEnchanters", {
	type = "data source",
	text = "Pro Enchanters",
	icon = "Interface\\AddOns\\ProEnchanters\\custom_icon",
	OnClick = function(self, button)
		if button == "LeftButton" then
			if IsControlKeyDown() then
				addon.db.profile.minimap.hide = true
				icon:Hide("ProEnchanters")
				if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.ShowMinimapButton then
					ProEnchantersSettingsFrame.ShowMinimapButton:SetChecked(addon.db.profile.minimap.hide)
				end
			elseif IsAltKeyDown() then
				ProEnchantersCharOptions["PauseInvites"] = not ProEnchantersCharOptions["PauseInvites"]
				print("|cFF800080ProEnchanters|r: \"Pause Invites\" is now " ..
					(ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
				-- Update Tooltip
				GameTooltip:ClearLines()
				GameTooltip:AddLine("|cFF800080ProEnchanters|r")
				GameTooltip:AddLine(" ");
				GameTooltip:AddLine("|cFFFFFFFFLeftclick:|r |cFFFFFF00Open|r")
				local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFShift+Leftclick:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
				local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFAlt+Leftclick:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
				local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFRightclick:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
				GameTooltip:AddLine("|cFFFFFFFFShift-Rightclick:|r |cFFFFFF00Reset Frame Pos and Size|r")
				GameTooltip:AddLine("|cFFFFFFFFCtrl-Leftclick:|r |cFFFFFF00Hide button, /pe minimap to re-enable|r")
				-- Update the checkbox state
				if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.PauseInviteCheckbox then
					ProEnchantersWorkOrderFrame.PauseInviteCheckbox:SetChecked(ProEnchantersCharOptions["PauseInvites"])
				end
			elseif IsShiftKeyDown() then
				ProEnchantersCharOptions["AutoInvite"] = not ProEnchantersCharOptions["AutoInvite"]
				AutoInvite = ProEnchantersCharOptions["AutoInvite"]
				print("|cFF800080ProEnchanters|r: \"Auto Invite\" is now " ..
					(ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
				-- Update Tooltip
				GameTooltip:ClearLines()
				GameTooltip:AddLine("|cFF800080ProEnchanters|r")
				GameTooltip:AddLine(" ");
				GameTooltip:AddLine("|cFFFFFFFFLeftclick:|r |cFFFFFF00Open|r")
				local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFShift+Leftclick:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
				local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFAlt+Leftclick:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
				local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFRightclick:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
				GameTooltip:AddLine("|cFFFFFFFFShift-Rightclick:|r |cFFFFFF00Reset Frame Pos and Size|r")
				GameTooltip:AddLine("|cFFFFFFFFCtrl-Leftclick:|r |cFFFFFF00Hide button, /pe minimap to re-enable|r")
				-- Update the checkbox state
				if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.AutoInviteCheckbox then
					ProEnchantersWorkOrderFrame.AutoInviteCheckbox:SetChecked(ProEnchantersCharOptions["AutoInvite"])
				end
			elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsShown() then
				ProEnchantersWorkOrderFrame:Hide()
				ProEnchantersWorkOrderEnchantsFrame:Hide()
			elseif ProEnchantersWorkOrderFrame then
				ProEnchantersWorkOrderFrame:Show()
				ProEnchantersWorkOrderEnchantsFrame:Show()
				--ResetFrames()
			end
		elseif button == "RightButton" then
			if IsShiftKeyDown() then
				-- Reset frame position and size (also restores a minimized window)
				PEResetFramePositionAndSize()
			else
				ProEnchantersCharOptions["WorkWhileClosed"] = not ProEnchantersCharOptions["WorkWhileClosed"]
				print("|cFF800080ProEnchanters|r: \"Work while closed\" is now " ..
					(ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
				-- Refresh Tooltip
				GameTooltip:ClearLines()
				GameTooltip:AddLine("|cFF800080ProEnchanters|r")
				GameTooltip:AddLine(" ");
				GameTooltip:AddLine("|cFFFFFFFFLeftclick:|r |cFFFFFF00Open|r")
				local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFShift+Leftclick:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
				local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFAlt+Leftclick:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
				local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
				GameTooltip:AddLine("|cFFFFFFFFRightclick:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
				GameTooltip:AddLine("|cFFFFFFFFShift-Rightclick:|r |cFFFFFF00Reset Frame Pos and Size|r")
				GameTooltip:AddLine("|cFFFFFFFFCtrl-Leftclick:|r |cFFFFFF00Hide button, /pe minimap to re-enable|r")
				-- Update the checkbox states
				if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.WorkWhileClosedCheckbox then
					ProEnchantersSettingsFrame.WorkWhileClosedCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
				end
				if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.WWCCheckbox then
					ProEnchantersWorkOrderFrame.WWCCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
				end
			end
		end
	end,
	OnEnter = function(self)
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		local anchor = icon:GetMinimapButton("ProEnchanters")
		GameTooltip:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT")
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFLeftclick:|r |cFFFFFF00Open|r")
		local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
		GameTooltip:AddLine("|cFFFFFFFFShift+Leftclick:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
		local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
		GameTooltip:AddLine("|cFFFFFFFFAlt+Leftclick:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
		local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
		GameTooltip:AddLine("|cFFFFFFFFRightclick:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
		GameTooltip:AddLine("|cFFFFFFFFShift-Rightclick:|r |cFFFFFF00Reset Frame Pos and Size|r")
		GameTooltip:AddLine("|cFFFFFFFFCtrl-Leftclick:|r |cFFFFFF00Hide button, /pe minimap to re-enable|r")
		GameTooltip:Show()
	end,
	OnLeave = function(self)
		GameTooltip:Hide()
	end,
})

function addon:OnInitialize()
	-- Assuming you have a ## SavedVariables: BunniesDB line in your TOC
	self.db = LibStub("AceDB-3.0"):New("ProEnchantersDB", {
		profile = {
			minimap = {
				hide = false,
			},
		},
	})

	if self.db.profile.minimap.hide == nil then
		self.db.profile.minimap.hide = false -- Set default to false
	end

	icon:Register("ProEnchanters", PELDB, self.db.profile.minimap)
end

-- Sound Register
local sounds = {
	{ "Orc Work work",              "workwork.ogg" },
	{ "Orc I can do that",          "icandothat.ogg" },
	{ "Orc Be happy to",            "behappyto.ogg" },
	{ "Orc Me busy",                "mebusyleavemealone.ogg" },
	{ "Orc Ready to work",          "readytowork.ogg" },
	{ "Orc Something need doing",   "somethingneeddoing.ogg" },
	{ "Orc What you want",          "whatyouwant.ogg" },
	{ "Cyberpunk Alert",            "cyberpunkalert.ogg" },
	{ "Druid At once",              "druidatonce.ogg" },
	{ "Druid Ill make short work",  "druidillmakeshortworkofthem.ogg" },
	{ "Druid Im awake",             "druidimawake.ogg" },
	{ "Dwarf Who wants some",       "dwarfalrightwhowantssome.ogg" },
	{ "Dwarf Aye sir",              "dwarfayesir.ogg" },
	{ "Dwarf For Ironforge",        "dwarfforironforge.ogg" },
	{ "Dwarf Give me something",    "dwarfgjvemesomethingtodo.ogg" },
	{ "Dwarf Ill take care of it",  "dwarfilltakecareofit.ogg" },
	{ "Dwarf What do you need",     "dwarftwhatdoyouneed.ogg" },
	{ "Dwarf Whats this",           "dwarfwhatsthis.ogg" },
	{ "Human I guess I can",        "humaniguessican.ogg" },
	{ "Human More work",            "humanmorework.ogg" },
	{ "Human Ready for action",     "humanreadyforaction.ogg" },
	{ "Human Ready to work",        "humanreadytowork.ogg" },
	{ "Human What do you need",     "humanwhatdoyouneed.ogg" },
	{ "Human What is it",           "humanwhatisit.ogg" },
	{ "Human Yes mi lord",          "humanyesmilord.ogg" },
	{ "Human Yes my liege",         "humanyesmyliege.ogg" },
	{ "Tauren Bring it on",         "taurenbringiton.ogg" },
	{ "Tauren For the tribes",      "taurenforthetribes.ogg" },
	{ "Tauren I am able to help",   "taureniamabletohelp.ogg" },
	{ "Troll How may I serve",      "trollhowmayiserve.ogg" },
	{ "Troll I do it now",          "trollidoitnow.ogg" },
	{ "Troll I hear the summons",   "trollihearthesummons.ogg" },
	{ "Troll I may have something", "trollimayhavesomethingforya.ogg" },
	{ "Troll you need me help",     "trollyouneedmehelp.ogg" }
}

for _, sound in ipairs(sounds) do
	LSM:Register("sound", sound[1], "Interface\\AddOns\\ProEnchanters\\Media\\" .. sound[2])
end

local workwork = "Orc Work work"
local icandothat = "Orc I can do that"
local behappyto = "Orc Be happy to"
local mebusy = "Orc Me busy"
local readytowork = "Orc Ready to work"
local somethingneeddoing = "Orc Something need doing"
local whatyouwant = "Orc What you want"

function PESound(soundname)
	if ProEnchantersOptions["EnableSounds"] == true then
		local sound = LSM:Fetch('sound', soundname)
		PlaySoundFile(sound, "Master")
	end
end

-- Fonts
local peFontString = "Interface\\AddOns\\ProEnchanters\\Fonts\\PTSansNarrow.TTF"

if LocalLanguage == "Chinese" or LocalLanguage == "Taiwanese" or LocalLanguage == "Korean" then
	--print("local language returned as chinese or taiwanese or korean")
	peFontString = ""
end

local UIFontBasic = CreateFont("ProEnchantersUIFont")
UIFontBasic:CopyFontObject(GameFontHighlight)
UIFontBasic:SetFont(peFontString, FontSize, "")
UIFontBasic:SetTextColor(1, 1, 1)

--[[function CreatePEMacros()
	if not GetMacroInfo("PEMacro1") then
		CreateMacro("PEMacro1", "Spell_holy_healingaura",
			"/run TradeRecipientItem7ItemButton:Click()\n/click StaticPopup1Button1")
	end
end]]

local function findEnchantByKeyAndLanguage(msg)
	local msglower = string.lower(msg)
	if ProEnchantersOptions["DebugLevel"] == 99 then
		print("msglower set to " .. msglower)
	end
	local msgNoExclamation = msglower:sub(2) -- Remove '!' from the start
	if ProEnchantersOptions["DebugLevel"] == 99 then
		print("msgNoExclamation set to " .. msgNoExclamation)
	end
	local msgProcessed = string.gsub(msgNoExclamation, " ", "") -- Remove spaces
	if ProEnchantersOptions["DebugLevel"] == 99 then
		print("msgProcessed set to " .. msgProcessed)
	end

	for enchID, langs in pairs(ProEnchantersTables.Locales) do
		-- Improved print statement to avoid attempting to concatenate the 'langs' table
		if ProEnchantersOptions["DebugLevel"] == 99 then
			print("checking enchant ID: " .. enchID)
		end
			local nameProcessed = string.gsub(string.lower(langs), " ", "")
			if ProEnchantersOptions["DebugLevel"] == 99 then
				print("Comparing enchant names: " .. nameProcessed .. " with " .. msgProcessed)
			end
			if nameProcessed == msgProcessed then
				local LocalLanguage = PELocales[GetLocale()]
				return enchID, LocalLanguage
			end
		--end
	end

	return nil, nil -- Return nil if no match is found
end


function InviteUnitPEAddon(name, invtype)
	if invtype == nil then
		invtype = "nonexist"
	end
	if ProEnchantersOptions["DebugLevel"] == 50 then
		print("InviteUnitPEAddon name: " .. name)
		print("InviteUnitPEAddon invtype: " .. invtype)
	end
	PELastInvited = name
	local nameCheck = string.lower(name)
	local selfnameCheck = string.lower(selfPlayerName)
	local maxPartySize = tonumber(ProEnchantersOptions["MaxPartySize"]) or 40
	local currentPartySize = 0
	local isInGroup = IsInGroup()
	local raidConvert = false
	local nametrim = string.gsub(name, "%-.*", "")
	local capPlayerName = CapFirstLetter(nametrim)
	if ProEnchantersOptions["DebugLevel"] == 50 then
		print("InviteUnitPEAddon nametrim: " .. nametrim)
		print("InviteUnitPEAddon capPlayerName: " .. capPlayerName)
	end
	--local invtype = "disabled"

	-- Play sound on any invite sent
	PlaySound(SOUNDKIT.MAP_PING)

	-- Check if Whispered invite and if so check if setting to bypass max party size
	if invtype == "whisperinvite" then
		if ProEnchantersOptions["BypassMaxPartySize"] == true then
			maxPartySize = 40
		end
	end

	if isInGroup == true then
		currentPartySize = tonumber(GetNumGroupMembers())
	end

	if ProEnchantersOptions["DebugLevel"] == 40 then
		-- line to add to table
		local debugline = "Current party size is " .. tostring(currentPartySize)
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end

	if ProEnchantersOptions["DelayInviteTime"] > 0 then
		C_Timer.After(ProEnchantersOptions["DelayInviteTime"], function()
			if maxPartySize > currentPartySize then

				if ProEnchantersOptions["DebugLevel"] == 40 then
					-- line to add to table
					local debugline = "maxPartySize is greater than currentPartySize, continuing"
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end

				if not IsInRaid() then

					if ProEnchantersOptions["DebugLevel"] == 40 then
						-- line to add to table
						local debugline = "IsInRaid() returned false, continuing"
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end

					if currentPartySize >= 4 then
						if ProEnchantersOptions["DebugLevel"] == 40 then
							-- line to add to table
							local debugline = "Current party is is greater than 4, converting to raid"
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						--C_PartyInfo.ConvertToRaid()
						C_PartyInfo.ConfirmConvertToRaid() -- maybe?
						--ConvertToRaid()
						print("Converting party to raid")
						raidConvert = true
					end
				end
				if raidConvert == true then
					if not string.find(selfnameCheck, nameCheck, 1, true) then
						if ProEnchantersCharOptions["TrimServerName"] == true then
							C_Timer.After(1, function()
								C_PartyInfo.InviteUnit(nametrim)
								--print(nametrim)
								AddToAddonInvited(capPlayerName, invtype)
							end)
						else
							C_Timer.After(1, function()
								C_PartyInfo.InviteUnit(name)
								--print(name)
								AddToAddonInvited(capPlayerName, invtype)
							end)
						end
					end
				else
					if not string.find(selfnameCheck, nameCheck, 1, true) then
						if ProEnchantersCharOptions["TrimServerName"] == true then
							C_PartyInfo.InviteUnit(nametrim)
							--print(nametrim)
							AddToAddonInvited(capPlayerName, invtype)
						else
							C_PartyInfo.InviteUnit(name)
							--print(name)
							AddToAddonInvited(capPlayerName, invtype)
						end
					end
				end
			elseif maxPartySize <= currentPartySize then
				--PlaySound(SOUNDKIT.MAP_PING)
				local playerName = nametrim
				--PEPlayerInvited[playerName] = msg
				local partyFullMsg = string.gsub(FullInvMsg, "CUSTOMER", playerName)
				if ProEnchantersCharOptions["WorkWhileClosed"] == true then
					if partyFullMsg == "" then
						print("Party full, cannot invite " .. playerName)
					else
						SendChatMessage(partyFullMsg, "WHISPER", nil, playerName)
					end
				elseif playerName and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
					if partyFullMsg == "" then
						print("Party full, cannot invite " .. playerName)
					else
						SendChatMessage(partyFullMsg, "WHISPER", nil, playerName)
					end
				end
			end
		end)
	else
		if maxPartySize > currentPartySize then

				if ProEnchantersOptions["DebugLevel"] == 40 then
					-- line to add to table
					local debugline = "maxPartySize is greater than currentPartySize, continuing"
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end

				if not IsInRaid() then

					if ProEnchantersOptions["DebugLevel"] == 40 then
						-- line to add to table
						local debugline = "IsInRaid() returned false, continuing"
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end

					if currentPartySize >= 4 then
						if ProEnchantersOptions["DebugLevel"] == 40 then
							-- line to add to table
							local debugline = "Current party is is greater than 4, converting to raid"
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
					--ConvertToRaid()
					--C_PartyInfo.ConvertToRaid()
					C_PartyInfo.ConfirmConvertToRaid() -- maybe?
					print("Converting party to raid")
					raidConvert = true
				end
			end
			if raidConvert == true then
				if not string.find(selfnameCheck, nameCheck, 1, true) then
					if ProEnchantersCharOptions["TrimServerName"] == true then
						C_Timer.After(1, function()
							C_PartyInfo.InviteUnit(nametrim)
							--print(nametrim)
							AddToAddonInvited(capPlayerName, invtype)
						end)
					else
						C_Timer.After(1, function()
							C_PartyInfo.InviteUnit(name)
							--print(name)
							AddToAddonInvited(capPlayerName, invtype)
						end)
					end
				end
			else
				if not string.find(selfnameCheck, nameCheck, 1, true) then
					if ProEnchantersCharOptions["TrimServerName"] == true then
						C_PartyInfo.InviteUnit(nametrim)
						--print(nametrim)
						AddToAddonInvited(capPlayerName, invtype)
					else
						C_PartyInfo.InviteUnit(name)
						--print(name)
						AddToAddonInvited(capPlayerName, invtype)
					end
				end
			end
		elseif maxPartySize <= currentPartySize then
			--PlaySound(SOUNDKIT.MAP_PING)
			local playerName = nametrim
			--PEPlayerInvited[playerName] = msg
			local partyFullMsg = string.gsub(FullInvMsg, "CUSTOMER", playerName)
			if ProEnchantersCharOptions["WorkWhileClosed"] == true then
				if partyFullMsg == "" then
					print("Party full, cannot invite " .. playerName)
				else
					SendChatMessage(partyFullMsg, "WHISPER", nil, playerName)
				end
			elseif playerName and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
				if partyFullMsg == "" then
					print("Party full, cannot invite " .. playerName)
				else
					SendChatMessage(partyFullMsg, "WHISPER", nil, playerName)
				end
			end
		end
	end
end

local AllChannels = false

ProEnchantersTradeHistory = ProEnchantersTradeHistory or {}
PEGoldTraded = 0

-- GoldTraded Display
local _, _, sessionGoldTraded = PEGetSessionGoldLogs()

if sessionGoldTraded and sessionGoldTraded > 0 then
	PEGoldTraded = sessionGoldTraded
end


StaticPopupDialogs["INVITE_PLAYER_POPUP"] = {
	text = "Player %s potential customer: %s",
	button1 = "Invite",
	button2 = "Cancel",
	button3 = "Temp Ignore",
	OnAccept = function(self, data)
		local playerName, msg, author2 = unpack(data)
		if ProEnchantersOptions["DebugLevel"] == 50 then
			print("Pop up playerName: " .. playerName)
			print("Pop up author2: " .. author2)
		end
		local nametrim = string.gsub(author2, "%-.*", "")
		local invType = "invitemessage"
		-- AddonInvite = true
		PEPlayerInvited[playerName] = msg
		-- asked through an Enchant Specific Trigger: that enchant's message, and the enchant on the work order
		local specific = PEMatchEnchantTrigger(msg, author2)
		if specific then
			PESetSpecificPending(playerName, specific)
			PEApplySpecificPending(playerName)
		end
		-- Add message to msg logs as well
		if ProEnchantersOptions["PopUpWhispersOnly"] == true then
			local autoInvMsg2 = PEInviteMessageFor(playerName)
			if autoInvMsg2 ~= "" and CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
				ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
				AddWhisperCount()
				if GetWhisperCount() > 60 then
					WarnWhisperCounter()
				end
				-- proceed with whisper strings
				SendChatMessage(autoInvMsg2, "WHISPER", nil, playerName)
				AddToAddonInvited(playerName, "msgsent")
			end
		else
			InviteUnitPEAddon(author2, invType)
            -- Add message to msg logs as well
            PELogMsg(author2, msg, "invitemessage")
		end
	end,
	OnCancel = function(self, data, reason)
		local playerName, msg, author2 = unpack(data)
		print(author2 .. " pop-up canceled for " .. reason)
	end,
	OnAlt = function(self, data)
		local playerName, msg, author2 = unpack(data)
		local nametrim = string.gsub(author2, "%-.*", "")
		AddToTempIgnored(nametrim)
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3, -- Avoid taint issues
}

StaticPopupDialogs["CUS_REQ_POPUP"] = {
	text = "Enter text for custom request",
	button1 = ACCEPT,
	button2 = CANCEL,
	OnShow = function(self)
		self.EditBox:SetText("")
		self.EditBox:SetFocus()
	end,
	OnAccept = function(self)
		local cusreq = (self.EditBox:GetText())
		local cusName = string.lower(ProEnchantersCustomerNameEditBox:GetText())
		local cusreqHyperlink = "|cFFF5F5F5|Haddon:ProEnchanters:" ..
			"cusreq" .. ":" .. cusreq .. ":" .. cusName .. ":1234|h" .. cusreq .. "|h|r"
		AddTradeLine(cusName, MEDIUMSPRINGGREEN .. "Custom Request: " .. ColorClose .. cusreqHyperlink)
	end,
	EditBoxOnEscapePressed = function(self)
		self:GetParent():Hide()
	end,
	hasEditBox = true,
	editBoxWidth = 500,
	maxLetters = 500,
	timeout = 0,
	exclusive = true,
	whileDead = true,
	hideOnEscape = true
}


local function WorkOrderPopup(playerName)
	--StaticPopup_Show("CREATE_WORKORDER_POPUP", playerName).data = playerName
	local index = PEAddToPopUpQueue("delayedwo",playerName)
    PEPopUpLoad(false, index)
end

function PEDelayedWorkOrder(playerName)
	local capPlayerName = CapFirstLetter(playerName)
	if ProEnchantersOptions["WelcomeMsg"] then
		local WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
		local FullWelcomeMsg = string.gsub(WelcomeMsg, "CUSTOMER", capPlayerName)
		if FullWelcomeMsg == "" then
			local playerName = string.lower(playerName)
			if ProEnchantersOptions["DebugLevel"] == 50 then
				-- line to add to table
				local debugline = "DelayedWorkOrder (no welcome message)"
				if playerName then
					debugline = debugline .. " CreateCusWorkOrder for " .. playerName
				else
					debugline = debugline .. " CreateCusWorkOrder for invalid name"
				end
				-- Add to table
				table.insert(ProEnchantersTables["DebugResult"], debugline)
			end
			CreateCusWorkOrder(playerName)
		elseif ProEnchantersOptions["WhisperWelcomeMsg"] == true then
			if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
				local addonInviteCheck, addonInviteType = CheckIfAddonInvited(capPlayerName)
				if addonInviteCheck == true then
					SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
					RemoveFromAddonInvited(capPlayerName)
				end
			else
				SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
			end
			local playerName = string.lower(playerName)
			if ProEnchantersOptions["DebugLevel"] == 50 then
				-- line to add to table
				local debugline = "DelayedWorkOrder (whisperwelcome)"
				if playerName then
					debugline = debugline .. " CreateCusWorkOrder for " .. playerName
				else
					debugline = debugline .. " CreateCusWorkOrder for invalid name"
				end
				-- Add to table
				table.insert(ProEnchantersTables["DebugResult"], debugline)
			end
			CreateCusWorkOrder(playerName)
		else
			if ProEnchantersOptions["NoWelcomeManualInvites"] == true then -- and NonAddonInvite == true then
				-- NonAddonInvite = false
				local addonInviteCheck, addonInviteType = CheckIfAddonInvited(capPlayerName)
				if addonInviteCheck == true then
					SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
					RemoveFromAddonInvited(capPlayerName)
				end
				local playerName = string.lower(playerName)
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "DelayedWorkOrder (nomanualinvite)"
					if playerName then
						debugline = debugline .. " CreateCusWorkOrder for " .. playerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid name"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				CreateCusWorkOrder(playerName)
			else
				SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
				local playerName = string.lower(playerName)

				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "DelayedWorkOrder"
					if playerName then
						debugline = debugline .. " CreateCusWorkOrder for " .. playerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid name"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				
				CreateCusWorkOrder(playerName)
			end
		end
	end
end

StaticPopupDialogs["CREATE_WORKORDER_POPUP"] = {
	text = "Create work order for %s ?",
	button1 = "Create",
	button2 = "Cancel",
	OnAccept = function(self, playerName)
		local playerName = playerName
		PEDelayedWorkOrder(playerName)
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3, -- Avoid taint issues
}

local function RepositionEnchantsFrame(WorkOrderEnchantsFrame)
	if WorkOrderEnchantsFrame then
		WorkOrderEnchantsFrame:ClearAllPoints()
		local _, wofSize = ProEnchantersWorkOrderFrame:GetSize()
		if wofSize < 250 then
			--WorkOrderEnchantsFrame:SetSize(230, 630)
			WorkOrderEnchantsFrame:SetPoint("TOPLEFT", ProEnchantersWorkOrderFrame, "TOPRIGHT", -1, 0)
		else
			WorkOrderEnchantsFrame:SetSize(230, 630)
			WorkOrderEnchantsFrame:SetPoint("TOPLEFT", ProEnchantersWorkOrderFrame, "TOPRIGHT", -1, 0)
			WorkOrderEnchantsFrame:SetPoint("BOTTOMLEFT", ProEnchantersWorkOrderFrame, "BOTTOMRIGHT", -1, 0)
		end
		WorkOrderEnchantsFrame:SetFrameLevel(1)
		-- attached again: the "<" snap button is not needed
		if WorkOrderEnchantsFrame.snapButton then WorkOrderEnchantsFrame.snapButton:Hide() end
		if WorkOrderEnchantsFrame.snapBg then WorkOrderEnchantsFrame.snapBg:Hide() end
	end
end

local function ResetFrames()
	RepositionEnchantsFrame(ProEnchantersWorkOrderEnchantsFrame)
end

-- Settings sub pages (opened from the settings window, which hides while they are open)
function PEAnySettingsPageShown()
	local pages = { "ProEnchantersTriggersFrame", "ProEnchantersIgnoredPlayersFrame", "ProEnchantersEnchantTriggersFrame",
		"ProEnchantersWhisperTriggersFrame", "ProEnchantersImportFrame", "ProEnchantersCreditsFrame",
		"ProEnchantersColorsFrame", "ProEnchantersGoldFrame", "ProEnchantersSoundsFrame" }
	for _, name in ipairs(pages) do
		local page = _G[name]
		if page and page:IsShown() then
			return true
		end
	end
	return false
end

-- Minimap button / addon compartment Shift+Right-click: "Reset Frame Pos and Size".
-- Restores a minimized main window first, so its contents come back with the full size.
function PEResetFramePositionAndSize()
	local mainFrame = ProEnchantersWorkOrderFrame
	if mainFrame then
		if mainFrame:GetHeight() < 240 and toggleWorkOrderFrameMinimize then
			toggleWorkOrderFrameMinimize()
		end
		mainFrame:ClearAllPoints()
		mainFrame:SetPoint("CENTER", UIParent, "CENTER")
		mainFrame:SetSize(455, 630) -- Set to default size
		RepositionEnchantsFrame(ProEnchantersWorkOrderEnchantsFrame)
	end
	PERestoreEnchantsFrame()
	print("|cFF800080ProEnchanters|r: Frame position and size have been reset.")
end

local function FullResetFrames()
	ProEnchantersWorkOrderFrame:ClearAllPoints()
	ProEnchantersWorkOrderFrame:SetPoint("TOP", UIParent, "TOP", 0, -200)
	local ScrollChild = ProEnchantersWorkOrderFrame.ScrollFrame:GetScrollChild()
	ScrollChild.bgTexture:Show()
	ScrollChild:Show()
	ScrollChild.closeBg:Show()
	ScrollChild.ClearAllButton:Show()
	ScrollChild.resizeButton:Show()
	ScrollChild.closeButton:Show()
	ScrollChild.settingsButton:Show()
	ScrollChild.GoldTradedDisplay:Show()
	ScrollChild.DisplayPopupWindow:Show()
	ScrollChild.scrollBg:Show()
	ProEnchantersWorkOrderFrame.ScrollFrame:Show()
	--local currentWidth, currentHeight = ProEnchantersWorkOrderFrame:GetSize()
	--local point, relativeTo, relativePoint, xOfs, yOfs = ProEnchantersWorkOrderFrame:GetPoint()
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	x, y = x / scale, y / scale
	ProEnchantersWorkOrderFrame:SetSize(455, 630)
	RepositionEnchantsFrame(ProEnchantersWorkOrderEnchantsFrame)
end

-- ============================================================================
-- Blizzard's Settings > AddOns list: a ProEnchanters page with a button that opens the main window
-- (the same idea as Pawn's page: the options themselves stay in the addon's own settings window).
-- ============================================================================
function PEOpenMainWindowFromSettings()
	-- close the game menu and Blizzard's settings so the main window is not hidden behind them
	if InterfaceOptionsFrameOkay_OnClick then InterfaceOptionsFrameOkay_OnClick() end
	if GameMenuFrame and GameMenuFrame:IsShown() and HideUIPanel then HideUIPanel(GameMenuFrame) end
	if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
	if not ProEnchantersWorkOrderFrame then
		return
	end
	-- opens it like /pe does (a minimized Enchants window stays minimized)
	if not ProEnchantersWorkOrderFrame:IsShown() then
		ProEnchantersWorkOrderFrame:Show()
		if ProEnchantersWorkOrderEnchantsFrame then
			ProEnchantersWorkOrderEnchantsFrame:Show()
		end
		ResetFrames()
	end
end

function PECreateBlizzardSettingsPage()
	if ProEnchantersBlizzardSettingsPage then
		return ProEnchantersBlizzardSettingsPage
	end
	local metadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local version = metadata and metadata("ProEnchanters", "Version") or ""
	local author = metadata and metadata("ProEnchanters", "Author") or ""

	local page = CreateFrame("Frame", "ProEnchantersBlizzardSettingsPage")
	page:SetSize(500, 409)
	page:Hide()
	page.name = "ProEnchanters"

	local logo = page:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\ProEnchanters\\custom_icon")
	logo:SetSize(64, 64)
	logo:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)

	local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -4)
	title:SetJustifyH("LEFT")
	title:SetText("|cFF800080Pro Enchanters|r" .. ((author ~= "") and (" |cffc0c0c0by " .. author .. "|r") or ""))

	local versionText = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	versionText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
	versionText:SetJustifyH("LEFT")
	versionText:SetText((version ~= "") and ("Version " .. version) or "")

	local header = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	header:SetPoint("TOPLEFT", page, "TOPLEFT", 15, -95)
	header:SetWidth(470)
	header:SetJustifyH("LEFT")
	header:SetText("Pro Enchanters options are found in the Pro Enchanters window.")

	local body = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -8)
	body:SetWidth(470)
	body:SetJustifyH("LEFT")
	body:SetWordWrap(true)
	body:SetText("Click the button below to open it, then use the Settings button on the main window. " ..
		"You can also open it with /pe, the minimap button or the addon compartment button.")

	local openButton = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	openButton:SetSize(180, 26)
	openButton:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -16)
	openButton:SetText("Open Pro Enchanters")
	openButton:SetScript("OnClick", function()
		PEOpenMainWindowFromSettings()
	end)
	page.openButton = openButton

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local category = Settings.RegisterCanvasLayoutCategory(page, page.name)
		Settings.RegisterAddOnCategory(category)
		page.category = category
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(page)
	end

	ProEnchantersBlizzardSettingsPage = page
	return page
end

-- New menu buttons
local function getFullName(contextData)
	local fullName = contextData.name .. (contextData.surname and (" " .. contextData.surname) or "")
	return fullName
end

local function createCusFocusButton(menuButton, contextData)
	menuButton:CreateButton("Focus Player", function()
		ProEnchantersCustomerNameEditBox:SetText(getFullName(contextData))
	end)
end

local function createWorkOrderButton(menuButton, contextData)
	menuButton:CreateButton("Create Work Order", function()
		if ProEnchantersOptions["DebugLevel"] == 50 then
			-- line to add to table
			local debugline = "CreateWorkOrderButton"
			if contextData.name then
				debugline = debugline .. " CreateCusWorkOrder for " .. getFullName(contextData)
			else
				debugline = debugline .. " CreateCusWorkOrder for invalid name"
			end
			-- Add to table
			table.insert(ProEnchantersTables["DebugResult"], debugline)
		end
		CreateCusWorkOrder(getFullName(contextData))
		ProEnchantersCustomerNameEditBox:SetText(getFullName(contextData))
		if ProEnchantersWorkOrderFrame and not ProEnchantersWorkOrderFrame:IsVisible() then
			ProEnchantersWorkOrderFrame:Show()
			ProEnchantersWorkOrderEnchantsFrame:Show()
			ResetFrames()
		end
	end)
end

local function createTempIgnoreButton(menuButton, contextData)
	--recursiveExpand(contextData)
	--DevTools_Dump(contextData)
	menuButton:CreateButton(PEIgnoresArePermanent() and "Add Ignore" or "Add Temp Ignore", function()
		AddToTempIgnored(getFullName(contextData))
	end)
end

local function createTempUnIgnoreButton(menuButton, contextData)
	menuButton:CreateButton(PEIgnoresArePermanent() and "Remove Ignore" or "Remove Temp Ignore", function()
		ClearTempIgnored(getFullName(contextData))
	end)
end

-- New Menu System in Retail 11.0.0
        -- https://warcraft.wiki.gg/wiki/Patch_11.0.0/API_changes
        -- https://www.townlong-yak.com/framexml/latest/Blizzard_Menu/11_0_0_MenuImplementationGuide.lua
        -- Retail 10.0.2 https://wowpedia.fandom.com/wiki/Patch_10.0.2/API_changes#Tooltip_Changes
-- Add custom Pro Enchanters options to various menus
local function addProEnchantersMenu(menuName)
	if ProEnchantersOptions["DisableContextMenu"] == true then
		return
	end
	Menu.ModifyMenu(menuName, function(_, menuButton, contextData)
		menuButton:CreateDivider()
		menuButton:CreateTitle("Pro Enchanters")
		createWorkOrderButton(menuButton, contextData)
		createCusFocusButton(menuButton, contextData)
		if CheckIfTempIgnored(getFullName(contextData)) == true then
			createTempUnIgnoreButton(menuButton, contextData)
		else
			createTempIgnoreButton(menuButton, contextData)
		end
	end)
end

-- Modify menus for different unit types
local function addProEnchantersContextMenus()
	addProEnchantersMenu("MENU_UNIT_SELF")   -- Right-click on Self
	addProEnchantersMenu("MENU_UNIT_PLAYER") -- Right-click on players
	addProEnchantersMenu("MENU_UNIT_PARTY")  -- Right-click on party members
	addProEnchantersMenu("MENU_UNIT_RAID")   -- Right-click on raid members
	addProEnchantersMenu("MENU_UNIT_FRIEND") -- Right-click on friends
	addProEnchantersMenu("MENU_CHAT")        -- Right-click in chat messages
	addProEnchantersMenu("MENU_VEHICLE")     -- Right-click on vehicles
	addProEnchantersMenu("MENU_NAMEPLATE")   -- Right-click on nameplates
end


-- Offsets for frames
local yOffset = -5
local yOffsetoriginal = -80
local enchyOffset = 5
local enchyOffsetoriginal = -40


--Color for Frames
local OpacityAmount = 0.5

local TopBarColor = { 22 / 255, 26 / 255, 48 / 255 }
local r1, g1, b1 = unpack(TopBarColor)
local TopBarColorOpaque = { r1, g1, b1, 1 }
local TopBarColorTrans = { r1, g1, b1, OpacityAmount }

local SecondaryBarColor = { 49 / 255, 48 / 255, 77 / 255 }
local r2, g2, b2 = unpack(SecondaryBarColor)
local SecondaryBarColorOpaque = { r2, g2, b2, 1 }
local SecondaryBarColorTrans = { r2, g2, b2, OpacityAmount }

local MainWindowBackground = { 22 / 255, 26 / 255, 48 / 255 }
local r3, g3, b3 = unpack(MainWindowBackground)
local MainWindowBackgroundOpaque = { r3, g3, b3, 1 }
local MainWindowBackgroundTrans = { r3, g3, b3, OpacityAmount }

local BottomBarColor = { 22 / 255, 26 / 255, 48 / 255 }
local r4, g4, b4 = unpack(BottomBarColor)
local BottomBarColorOpaque = { r4, g4, b4, 1 }
local BottomBarColorTrans = { r4, g4, b4, OpacityAmount }

local EnchantsButtonColor = { 22 / 255, 26 / 255, 48 / 255 }
local r5, g5, b5 = unpack(EnchantsButtonColor)
local EnchantsButtonColorOpaque = { r5, g5, b5, 1 }
local EnchantsButtonColorTrans = { r5, g5, b5, OpacityAmount }

local EnchantsButtonColorInactive = { 71 / 255, 71 / 255, 71 / 255 }
local r6, g6, b6 = unpack(EnchantsButtonColorInactive)
local EnchantsButtonColorInactiveOpaque = { r6, g6, b6, 1 }
local EnchantsButtonColorInactiveTrans = { r6, g6, b6, OpacityAmount }

local BorderColor = { 2 / 255, 2 / 255, 2 / 255 }
local r7, g7, b7 = unpack(BorderColor)
local BorderColorOpaque = { r7, g7, b7, 1 }
local BorderColorTrans = { r7, g7, b7, OpacityAmount }

local MainButtonColor = { 22 / 255, 26 / 255, 48 / 255 }
local r8, g8, b8 = unpack(MainButtonColor)
local MainButtonColorOpaque = { r8, g8, b8, 1 }
local MainButtonColorTrans = { r8, g8, b8, OpacityAmount }

local SettingsWindowBackground = { 49 / 255, 48 / 255, 77 / 255 }
local r9, g9, b9 = unpack(SettingsWindowBackground)
local SettingsWindowBackgroundOpaque = { r9, g9, b9, 1 }
local SettingsWindowBackgroundTrans = { r9, g9, b9, OpacityAmount }

local ScrollBarColors = { 75 / 255, 75 / 255, 120 / 255 }
local r10, g10, b10 = unpack(ScrollBarColors)
local ButtonStandardAndThumb = { r10, g10, b10, 1 }
local r10P, r10DH = ((r10 * 255) / 4) / 255, ((r10 * 255) / 2) / 255
local g10P, g10DH = ((g10 * 255) / 4) / 255, ((g10 * 255) / 2) / 255
local b10P, b10DH = ((b10 * 255) / 4) / 255, ((b10 * 255) / 2) / 255
local ButtonPushed = { r10 + r10P, g10 + g10P, b10 + b10P, 1 }
local ButtonDisabled = { r10 - r10DH, g10 - g10DH, b10 - g10DH, 0.5 }
local ButtonHighlight = { r10 + r10DH, g10 + g10DH, b10 + b10DH, 1 }

-- Color Test
local ColorsTable = {
	GREY = "|cff888888",
	SUBWHITE = "|cffbbbbbb",
	ALICEBLUE = "|cFFF0F8FF",
	ANTIQUEWHITE = "|cFFFAEBD7",
	AQUA = "|cFF00FFFF",
	AQUAMARINE = "|cFF7FFFD4",
	AZURE = "|cFFF0FFFF",
	BEIGE = "|cFFF5F5DC",
	BISQUE = "|cFFFFE4C4",
	BLACK = "|cFF000000",
	BLANCHEDALMOND = "|cFFFFEBCD",
	BLUE = "|cFF0000FF",
	BLUEVIOLET = "|cFF8A2BE2",
	BROWN = "|cFFA52A2A",
	BURLYWOOD = "|cFFDEB887",
	CADETBLUE = "|cFF5F9EA0",
	CHARTREUSE = "|cFF7FFF00",
	CHOCOLATE = "|cFFD2691E",
	CORAL = "|cFFFF7F50",
	CORNFLOWERBLUE = "|cFF6495ED",
	CORNSILK = "|cFFFFF8DC",
	CRIMSON = "|cFFDC143C",
	CYAN = "|cFF00FFFF",
	DARKBLUE = "|cFF00008B",
	DARKCYAN = "|cFF008B8B",
	DARKGOLDENROD = "|cFFB8860B",
	DARKGRAY = "|cFFA9A9A9",
	DARKGREEN = "|cFF006400",
	DARKKHAKI = "|cFFBDB76B",
	DARKMAGENTA = "|cFF8B008B",
	DARKOLIVEGREEN = "|cFF556B2F",
	DARKORANGE = "|cFFFF8C00",
	DARKORCHID = "|cFF9932CC",
	DARKRED = "|cFF8B0000",
	DARKSALMON = "|cFFE9967A",
	DARKSEAGREEN = "|cFF8FBC8B",
	DARKSLATEBLUE = "|cFF483D8B",
	DARKSLATEGRAY = "|cFF2F4F4F",
	DARKTURQUOISE = "|cFF00CED1",
	DARKVIOLET = "|cFF9400D3",
	DEEPPINK = "|cFFFF1493",
	DEEPSKYBLUE = "|cFF00BFFF",
	DIMGRAY = "|cFF696969",
	DODGERBLUE = "|cFF1E90FF",
	FIREBRICK = "|cFFB22222",
	FLORALWHITE = "|cFFFFFAF0",
	FORESTGREEN = "|cFF228B22",
	FUCHSIA = "|cFFFF00FF",
	GAINSBORO = "|cFFDCDCDC",
	GHOSTWHITE = "|cFFF8F8FF",
	GOLD = "|cFFFFD700",
	GOLDENROD = "|cFFDAA520",
	GRAY = "|cFF808080",
	GREEN = "|cFF008000",
	GREENYELLOW = "|cFFADFF2F",
	HONEYDEW = "|cFFF0FFF0",
	HOTPINK = "|cFFFF69B4",
	INDIANRED = "|cFFCD5C5C",
	INDIGO = "|cFF4B0082",
	IVORY = "|cFFFFFFF0",
	KHAKI = "|cFFF0E68C",
	LAVENDER = "|cFFE6E6FA",
	LAVENDERBLUSH = "|cFFFFF0F5",
	LAWNGREEN = "|cFF7CFC00",
	LEMONCHIFFON = "|cFFFFFACD",
	LIGHTBLUE = "|cFFADD8E6",
	LIGHTCORAL = "|cFFF08080",
	LIGHTCYAN = "|cFFE0FFFF",
	LIGHTGRAY = "|cFFD3D3D3",
	LIGHTGREEN = "|cFF90EE90",
	LIGHTPINK = "|cFFFFB6C1",
	LIGHTRED = "|cFFFF6060",
	LIGHTSALMON = "|cFFFFA07A",
	LIGHTSEAGREEN = "|cFF20B2AA",
	LIGHTSKYBLUE = "|cFF87CEFA",
	LIGHTSLATEGRAY = "|cFF778899",
	LIGHTSTEELBLUE = "|cFFB0C4DE",
	LIGHTYELLOW = "|cFFFFFFE0",
	LIME = "|cFF00FF00",
	LIMEGREEN = "|cFF32CD32",
	LINEN = "|cFFFAF0E6",
	MAGENTA = "|cFFFF00FF",
	MAROON = "|cFF800000",
	MEDIUMAQUAMARINE = "|cFF66CDAA",
	MEDIUMBLUE = "|cFF0000CD",
	MEDIUMORCHID = "|cFFBA55D3",
	MEDIUMPURPLE = "|cFF9370DB",
	MEDIUMSEAGREEN = "|cFF3CB371",
	MEDIUMSLATEBLUE = "|cFF7B68EE",
	MEDIUMSPRINGGREEN = "|cFF00FA9A",
	MEDIUMTURQUOISE = "|cFF48D1CC",
	MEDIUMVIOLETRED = "|cFFC71585",
	MIDNIGHTBLUE = "|cFF191970",
	MINTCREAM = "|cFFF5FFFA",
	MISTYROSE = "|cFFFFE4E1",
	MOCCASIN = "|cFFFFE4B5",
	NAVAJOWHITE = "|cFFFFDEAD",
	NAVY = "|cFF000080",
	OLDLACE = "|cFFFDF5E6",
	OLIVE = "|cFF808000",
	OLIVEDRAB = "|cFF6B8E23",
	ORANGE = "|cFFFFA500",
	ORANGERED = "|cFFFF4500",
	ORCHID = "|cFFDA70D6",
	PALEGOLDENROD = "|cFFEEE8AA",
	PALEGREEN = "|cFF98FB98",
	PALETURQUOISE = "|cFFAFEEEE",
	PALEVIOLETRED = "|cFFDB7093",
	PAPAYAWHIP = "|cFFFFEFD5",
	PEACHPUFF = "|cFFFFDAB9",
	PERU = "|cFFCD853F",
	PINK = "|cFFFFC0CB",
	PLUM = "|cFFDDA0DD",
	POWDERBLUE = "|cFFB0E0E6",
	PURPLE = "|cFF800080",
	RED = "|cFFFF0000",
	ROSYBROWN = "|cFFBC8F8F",
	ROYALBLUE = "|cFF4169E1",
	SADDLEBROWN = "|cFF8B4513",
	SALMON = "|cFFFA8072",
	SANDYBROWN = "|cFFF4A460",
	SEAGREEN = "|cFF2E8B57",
	SEASHELL = "|cFFFFF5EE",
	SIENNA = "|cFFA0522D",
	SILVER = "|cFFC0C0C0",
	SKYBLUE = "|cFF87CEEB",
	SLATEBLUE = "|cFF6A5ACD",
	SLATEGRAY = "|cFF708090",
	SNOW = "|cFFFFFAFA",
	SPRINGGREEN = "|cFF00FF7F",
	STEELBLUE = "|cFF4682B4",
	TAN = "|cFFD2B48C",
	TEAL = "|cFF008080",
	THISTLE = "|cFFD8BFD8",
	TOMATO = "|cFFFF6347",
	TRANSPARENT = "|c00FFFFFF",
	TURQUOISE = "|cFF40E0D0",
	VIOLET = "|cFFEE82EE",
	WHEAT = "|cFFF5DEB3",
	WHITE = "|cFFFFFFFF",
	WHITESMOKE = "|cFFF5F5F5",
	YELLOW = "|cFFFFFF00",
	YELLOWGREEN = "|cFF9ACD32"
}

function PEColorTest()
	local line = ""
	for k, v in pairs(ColorsTable) do
		line = line .. v .. k .. ColorClose .. ", "
	end
	print(line)
end

--Color for Text

GREY = "|cff888888"
WHITE = "|cffffffff"
SUBWHITE = "|cffbbbbbb"
MAGENTA = "|cffff00ff"
YELLOW = "|cffffff00"
CYAN = "|cff00ffff"
LIGHTRED = "|cffff6060"
LIGHTBLUE = "|cff00ccff"
BLUE = "|cff0000ff"
GREEN = "|cff00ff00"
RED = "|cffff0000"
GOLD = "|cffffcc00"
ALICEBLUE = "|cFFF0F8FF"
ANTIQUEWHITE = "|cFFFAEBD7"
AQUA = "|cFF00FFFF"
AQUAMARINE = "|cFF7FFFD4"
AZURE = "|cFFF0FFFF"
BEIGE = "|cFFF5F5DC"
BISQUE = "|cFFFFE4C4"
BLACK = "|cFF000000"
BLANCHEDALMOND = "|cFFFFEBCD"
BLUE = "|cFF0000FF"
BLUEVIOLET = "|cFF8A2BE2"
BROWN = "|cFFA52A2A"
BURLYWOOD = "|cFFDEB887"
CADETBLUE = "|cFF5F9EA0"
CHARTREUSE = "|cFF7FFF00"
CHOCOLATE = "|cFFD2691E"
CORAL = "|cFFFF7F50"
CORNFLOWERBLUE = "|cFF6495ED"
CORNSILK = "|cFFFFF8DC"
CRIMSON = "|cFFDC143C"
CYAN = "|cFF00FFFF"
DARKBLUE = "|cFF00008B"
DARKCYAN = "|cFF008B8B"
DARKGOLDENROD = "|cFFB8860B"
DARKGRAY = "|cFFA9A9A9"
DARKGREEN = "|cFF006400"
DARKKHAKI = "|cFFBDB76B"
DARKMAGENTA = "|cFF8B008B"
DARKOLIVEGREEN = "|cFF556B2F"
DARKORANGE = "|cFFFF8C00"
DARKORCHID = "|cFF9932CC"
DARKRED = "|cFF8B0000"
DARKSALMON = "|cFFE9967A"
DARKSEAGREEN = "|cFF8FBC8B"
DARKSLATEBLUE = "|cFF483D8B"
DARKSLATEGRAY = "|cFF2F4F4F"
DARKTURQUOISE = "|cFF00CED1"
DARKVIOLET = "|cFF9400D3"
DEEPPINK = "|cFFFF1493"
DEEPSKYBLUE = "|cFF00BFFF"
DIMGRAY = "|cFF696969"
DODGERBLUE = "|cFF1E90FF"
FIREBRICK = "|cFFB22222"
FLORALWHITE = "|cFFFFFAF0"
FORESTGREEN = "|cFF228B22"
FUCHSIA = "|cFFFF00FF"
GAINSBORO = "|cFFDCDCDC"
GHOSTWHITE = "|cFFF8F8FF"
GOLD = "|cFFFFD700"
GOLDENROD = "|cFFDAA520"
GRAY = "|cFF808080"
GREEN = "|cFF008000"
GREENYELLOW = "|cFFADFF2F"
HONEYDEW = "|cFFF0FFF0"
HOTPINK = "|cFFFF69B4"
INDIANRED = "|cFFCD5C5C"
INDIGO = "|cFF4B0082"
IVORY = "|cFFFFFFF0"
KHAKI = "|cFFF0E68C"
LAVENDER = "|cFFE6E6FA"
LAVENDERBLUSH = "|cFFFFF0F5"
LAWNGREEN = "|cFF7CFC00"
LEMONCHIFFON = "|cFFFFFACD"
LIGHTBLUE = "|cFFADD8E6"
LIGHTCORAL = "|cFFF08080"
LIGHTCYAN = "|cFFE0FFFF"
LIGHTGRAY = "|cFFD3D3D3"
LIGHTGREEN = "|cFF90EE90"
LIGHTPINK = "|cFFFFB6C1"
LIGHTRED = "|cFFFF6060"
LIGHTSALMON = "|cFFFFA07A"
LIGHTSEAGREEN = "|cFF20B2AA"
LIGHTSKYBLUE = "|cFF87CEFA"
LIGHTSLATEGRAY = "|cFF778899"
LIGHTSTEELBLUE = "|cFFB0C4DE"
LIGHTYELLOW = "|cFFFFFFE0"
LIME = "|cFF00FF00"
LIMEGREEN = "|cFF32CD32"
LINEN = "|cFFFAF0E6"
MAGENTA = "|cFFFF00FF"
MAROON = "|cFF800000"
MEDIUMAQUAMARINE = "|cFF66CDAA"
MEDIUMBLUE = "|cFF0000CD"
MEDIUMORCHID = "|cFFBA55D3"
MEDIUMPURPLE = "|cFF9370DB"
MEDIUMSEAGREEN = "|cFF3CB371"
MEDIUMSLATEBLUE = "|cFF7B68EE"
MEDIUMSPRINGGREEN = "|cFF00FA9A"
MEDIUMTURQUOISE = "|cFF48D1CC"
MEDIUMVIOLETRED = "|cFFC71585"
MIDNIGHTBLUE = "|cFF191970"
MINTCREAM = "|cFFF5FFFA"
MISTYROSE = "|cFFFFE4E1"
MOCCASIN = "|cFFFFE4B5"
NAVAJOWHITE = "|cFFFFDEAD"
NAVY = "|cFF000080"
OLDLACE = "|cFFFDF5E6"
OLIVE = "|cFF808000"
OLIVEDRAB = "|cFF6B8E23"
ORANGE = "|cFFFFA500"
ORANGERED = "|cFFFF4500"
ORCHID = "|cFFDA70D6"
PALEGOLDENROD = "|cFFEEE8AA"
PALEGREEN = "|cFF98FB98"
PALETURQUOISE = "|cFFAFEEEE"
PALEVIOLETRED = "|cFFDB7093"
PAPAYAWHIP = "|cFFFFEFD5"
PEACHPUFF = "|cFFFFDAB9"
PERU = "|cFFCD853F"
PINK = "|cFFFFC0CB"
PLUM = "|cFFDDA0DD"
POWDERBLUE = "|cFFB0E0E6"
PURPLE = "|cFF800080"
RED = "|cFFFF0000"
ROSYBROWN = "|cFFBC8F8F"
ROYALBLUE = "|cFF4169E1"
SADDLEBROWN = "|cFF8B4513"
SALMON = "|cFFFA8072"
SANDYBROWN = "|cFFF4A460"
SEAGREEN = "|cFF2E8B57"
SEASHELL = "|cFFFFF5EE"
SIENNA = "|cFFA0522D"
SILVER = "|cFFC0C0C0"
SKYBLUE = "|cFF87CEEB"
SLATEBLUE = "|cFF6A5ACD"
SLATEGRAY = "|cFF708090"
SNOW = "|cFFFFFAFA"
SPRINGGREEN = "|cFF00FF7F"
STEELBLUE = "|cFF4682B4"
TAN = "|cFFD2B48C"
TEAL = "|cFF008080"
THISTLE = "|cFFD8BFD8"
TOMATO = "|cFFFF6347"
TRANSPARENT = "|c00FFFFFF"
TURQUOISE = "|cFF40E0D0"
VIOLET = "|cFFEE82EE"
WHEAT = "|cFFF5DEB3"
WHITE = "|cFFFFFFFF"
WHITESMOKE = "|cFFF5F5F5"
YELLOW = "|cFFFFFF00"
YELLOWGREEN = "|cFF9ACD32"
ColorClose = "|r"

-- At the top of your script file
ProEnchantersWorkOrderFrame = nil
ProEnchantersWorkOrderEnchantsFrame = nil
ProEnchantersOptionsFrame = nil
ProEnchantersTriggersFrame = nil
ProEnchantersWhisperTriggersFrame = nil
ProEnchantersIgnoredPlayersFrame = nil
ProEnchantersImportFrame = nil
ProEnchantersCreditsFrame = nil
ProEnchantersGoldLogFrame = nil

-- Trigger Words Table
PESupporters = {
	"Lurrx",
	"Pen",
	"Braa",
	"Emoree",
	"Sechmann",
	"Okazaki",
	"JR004",
	"CoreOverload",
	"Fichek",
	"Chenice",
	"Ath",
	"Paulallen",
	"Artyrus",
	"Grrgg",
	"John S",
	"NezzKillz",
	"EmptyProfile",
	"Threatco",
	"Tapps",
	"Ratakor",
	"Stanfordlouie",
	"Sativa",
	"Lyssaril",
	"Mimlolz"
}

-- Filtered Words Table
PEFilteredWordsOriginal = {
	"{rt1}",
	"{rt2}",
	"{rt3}",
	"{rt4}",
	"{rt5}",
	"{rt6}",
	"{rt7}",
	"{rt8}",
	"{star}",
	"{circle}",
	"{coin}",
	"{diamond}",
	"{triangle}",
	"{moon}",
	"{square}",
	"{cross}",
	"{skull}",
	"wts",
	"sell",
	"service",
	"needs",
	"lfw",
	"tips",
	"all",
	"free",
	"lfm",
	"lfg",
	"your mats",
	"recipe",
	"formula",
	"every",
	"work",
	"sham",
	"etc",
	"pst",
	"item"
}

-- Trigger Words Table
PETriggerWordsOriginal = {
	"ench",
	"chanter"
}

-- Inv Words Table
PEInvWordsOriginal = {
	"inv"
}

-- Whisper Triggers Table
PEWhisperTriggersOriginal = {
	[1] = {
		["!help"] =
		"Hello! Try using !info or !addon for more infomation. You can also request the mats for an enchant by whispering me the enchant name with a ! infront, example: !enchant boots - stamina"
	},
	[2] = {
		["!info"] =
		"As I am using the Pro Enchanter's add-on (!addon for more info) I am able to create large Enchant lists with required mats quickly to share with you. If you have any questions or requests feel free to ask :) check out !help for some other commands"
	},
	[3] = {
		["!addon"] =
		"I am using the Pro Enchanter's add-on on curseforge: https://www.curseforge.com/wow/addons/pro-enchanters :)"
	}
}

-- Drop enchants whose spell does not exist in this client (e.g. Season of Discovery
-- enchants on WoW Forever), otherwise their localized name is nil and frame creation fails
for key, enchant in pairs(CombinedEnchants) do
	if enchant.spell_id and C_Spell.GetSpellName(enchant.spell_id) == nil then
		CombinedEnchants[key] = nil
	end
end

-- Enchants Names
EnchantsName = {}

for key, enchant in pairs(CombinedEnchants) do
	EnchantsName[key] = enchant.name
end

-- Function to extract stat value and type from enchant stats
local function extractStatValue(stats)
	local value = tonumber(stats:match("(%d+)"))
	local type = stats:match("%+%d+ ([%a%s]+)")
	return value or 0, type or ""
end

-- Function to get sorted keys
local function getSortedKeys(sortFunction)
	local keys = {}
	for key in pairs(CombinedEnchants) do
		table.insert(keys, key)
	end
	table.sort(keys, sortFunction)
	return keys
end

-- Sorting function for slot view
local function slotSort(a, b)
	local slotA, slotB = CombinedEnchants[a].slot, CombinedEnchants[b].slot
	if slotA ~= slotB then return slotA < slotB end

	local valueA, typeA = extractStatValue(CombinedEnchants[a].stats)
	local valueB, typeB = extractStatValue(CombinedEnchants[b].stats)

	if typeA ~= typeB then
		return typeA < typeB
	elseif valueA ~= valueB then
		return valueA > valueB
	else
		return a < b
	end
end

-- Sorting function for stat view
local function statSort(a, b)
	local valueA, typeA = extractStatValue(CombinedEnchants[a].stats)
	local valueB, typeB = extractStatValue(CombinedEnchants[b].stats)

	if typeA ~= typeB then
		return typeA < typeB
	elseif valueA ~= valueB then
		return valueA > valueB
	else
		return a < b
	end
end

-- Table for sorting by slot
EnchantsSortedSlot = getSortedKeys(slotSort)

-- Table for sorting by stat
EnchantsSortedStat = getSortedKeys(statSort)



--- DropDown Menu Creation by Jordan Benge
--- Opts:
---     name (string): Name of the dropdown (lowercase)
---     parent (Frame): Parent frame of the dropdown.
---     items (Table): String table of the dropdown options.
---     defaultVal (String): String value for the dropdown to default to (empty otherwise).
---     changeFunc (Function): A custom function to be called, after selecting a dropdown option.

local function hideTextureRegions(frame)
	local regions = { frame:GetRegions() }
	for _, region in ipairs(regions) do
		if region:IsObjectType("Texture") then
			region:Hide()
		end
	end
end

local function createDropdown(opts)
	local dropdown_name = '$parent_' .. opts['name'] .. '_dropdown'
	local menu_items = opts['items'] or {}
	local title_text = opts['title'] or ''
	local dropdown_width = 0
	local default_val = opts['defaultVal'] or ''
	local change_func = opts['changeFunc'] or function(dropdown_val) end

	local dropdown = LibDD:Create_UIDropDownMenu(dropdown_name, opts['parent'])
	dropdown:SetWidth(120)
	local children = { dropdown:GetChildren() }
	for _, child in ipairs(children) do
		-- Hide textures of the dropdown button itself
		if child:GetName() then
			--hideTextureRegions(child)
			--print(tostring(child:GetName()))
			-- Additionally, if you want to access and modify the child of this button, you can do so here
		end
	end

	-- Hide textures of the dropdown frame
	hideTextureRegions(dropdown)

	-- Create a new background texture
	local bg = dropdown:CreateTexture(nil, "BACKGROUND")
	bg:SetColorTexture(unpack(MainButtonColorOpaque)) -- RGBA color
	bg:SetPoint("TOPLEFT", dropdown, "TOPLEFT", 30, -3)
	bg:SetSize(65, 20)
	local dd_title = dropdown:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	dd_title:SetPoint("TOPLEFT", 20, 10)
	dropdown.bg = bg

	for _, item in pairs(menu_items) do -- Sets the dropdown width to the largest item string width.
		dd_title:SetText(item)
		local text_width = dd_title:GetStringWidth() + 20
		if text_width > dropdown_width then
			dropdown_width = text_width
		end
	end

	LibDD:UIDropDownMenu_SetWidth(dropdown, dropdown_width)
	LibDD:UIDropDownMenu_SetText(dropdown, default_val)
	dd_title:SetText(title_text)

	local selected_val = default_val -- the option in use gets the check mark when the menu opens
	LibDD:UIDropDownMenu_Initialize(dropdown, function(self, level, _)
		local info = LibDD:UIDropDownMenu_CreateInfo()
		for key, val in pairs(menu_items) do
			info.text = val;
			info.checked = tostring(val) == tostring(selected_val)
			info.menuList = key
			info.hasArrow = false
			info.func = function(b)
				selected_val = b.value
				LibDD:UIDropDownMenu_SetSelectedValue(dropdown, b.value, b.value)
				LibDD:UIDropDownMenu_SetText(dropdown, b.value)
				b.checked = true
				change_func(dropdown, b.value)
			end
			LibDD:UIDropDownMenu_AddButton(info)
		end
	end)

	return dropdown
end

local function createScrollableDropdown(opts)
	local dropdown_name = '$parent_' .. opts['name'] .. '_dropdown'
	local menu_items = opts['items'] or {}
	local title_text = opts['title'] or 'Select Option'  -- Default title if none provided
	local default_val = opts['defaultVal'] or menu_items[1] -- Use the first item as default if none provided
	local change_func = opts['changeFunc']
	local itemHeight = 20
	local displayItems = 10
	local scrollFrameHeight = displayItems * itemHeight

	local dropdown = CreateFrame("Frame", dropdown_name, opts['parent'])
	dropdown:SetSize(250, scrollFrameHeight + 30)

	-- Title or Selected Value Display
	local dd_title = dropdown:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	dd_title:SetPoint("TOP", dropdown, "TOP", 15, -8)
	dd_title:SetText(title_text) -- Set to default value or title

	-- Scroll Frame
	local scrollFrame = CreateFrame("ScrollFrame", nil, dropdown, "UIPanelScrollFrameTemplate")
	scrollFrame:SetPoint("TOP", dd_title, "BOTTOM", 0, -4)
	scrollFrame:SetSize(250, scrollFrameHeight)

	-- Access the Scroll Bar
	local scrollBar = scrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed

	local scrollChild = CreateFrame("Frame", nil, scrollFrame)
	scrollFrame:SetScrollChild(scrollChild)
	scrollChild:SetSize(scrollFrame:GetWidth(), #menu_items * itemHeight)

	for i, item in ipairs(menu_items) do
		local buttonBg = scrollChild:CreateTexture(nil, "OVERLAY")
		buttonBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
		buttonBg:SetSize(222, itemHeight - 2)             -- Adjust size as needed
		buttonBg:SetPoint("TOP", scrollChild, "TOP", 10, -(i - 1) * itemHeight)

		local button = CreateFrame("Button", nil, scrollChild)
		button:SetSize(220, itemHeight)
		button:SetPoint("TOP", scrollChild, "TOP", 10, -(i - 1) * itemHeight)
		button:SetText(item)
		local buttonText = button:GetFontString()
		buttonText:SetFont(peFontString, FontSize, "")
		button:SetNormalFontObject("GameFontHighlight")
		button:SetHighlightFontObject("GameFontNormal")
		button:SetScript("OnClick", function()
			dd_title:SetText(item) -- Update title/display to show selected item
			change_func(dropdown, item)
		end)
	end

	return dropdown
end

-- Initialize the ProEnchanters tables
ProEnchanters = {}
ProEnchanters.UIElements = {}
ProEnchanters.frame = CreateFrame("Frame")
ProEnchantersSettings = ProEnchantersSettings or {}

-- Tooltips for Enchants
local function tooltipFormat(enchValue)
	if mouseFocus ~= "" then
		GameTooltip:ClearLines()
	end

	if mouseFocus == "enchantButton1" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		if IsShiftKeyDown() and IsAltKeyDown() and IsControlKeyDown() then
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Shift+Ctrl+Alt|r")
			GameTooltip:AddLine("|cFFFFFF00Un-sync enchant, re-enable in settings|r")
		elseif IsShiftKeyDown() and IsControlKeyDown() then -- force whisper link
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Shift+Ctrl|r")
			GameTooltip:AddLine("|cFFFFFF00Link mats to current focus (Forced Whisper)|r")
		elseif IsShiftKeyDown() then -- Link to player via party or whisper
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Shift|r")
			GameTooltip:AddLine("|cFFFFFF00Link mats to current focus (Party/Raid/Whisper)|r")
		elseif IsControlKeyDown() and IsAltKeyDown() then -- Remove from current trade target
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Ctrl+Alt|r")
			GameTooltip:AddLine("|cFFFFFF00Remove from current trade targets work order|r")
		elseif IsControlKeyDown() then -- Remove from current customer
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Ctrl|r")
			GameTooltip:AddLine("|cFFFFFF00Remove from current focused work order|r")
		elseif IsAltKeyDown() then -- Add to current trade target
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Alt|r")
			GameTooltip:AddLine("|cFFFFFF00Quick add to current trade targets work order|r")
		else
			GameTooltip:AddLine("|cFFFFFFFFLeftclick|r")
			GameTooltip:AddLine("|cFFFFFF00Add to current focused work order|r")
			GameTooltip:AddLine(" ");
			GameTooltip:AddLine("|cFFFFFFFFRightclick|r")
			GameTooltip:AddLine("|cFFFFFF00Add/remove to favorites|r")
		end
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFModifier Key Combos|r");
		GameTooltip:AddLine("|cFFFFFF00Shift,Ctrl,Alt,Shift+Ctrl,Ctrl+Alt,Shift+Ctrl+Alt|r")
		GameTooltip:Show()
	end

	if mouseFocus == "enchantButton2" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFApply " .. enchValue .. " to trade partners item|r")
		GameTooltip:Show()
	end

	if mouseFocus == "enchantButton3" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFLink missing mats for " .. enchValue .. "|r")
		GameTooltip:Show()
	end

	if mouseFocus == "enchantButton4" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFApply " .. enchValue .. " to trade partners item|r")
		GameTooltip:Show()
	end

	if mouseFocus == "enchantButton5" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFLink missing mats for " .. enchValue .. "|r")
		GameTooltip:Show()
	end

	if mouseFocus == "enchantButton6" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFYou need a set of mats for " .. enchValue .. " in your bags to enchant during this trade|r")
		GameTooltip:Show()
	end

	if mouseFocus == "customerAllMats" then
		GameTooltip:ClearLines()
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		if IsShiftKeyDown() then -- Link to player via party or whisper
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Shift|r")
			GameTooltip:AddLine("|cFFFFFF00Msg all enchants requested within work order|r")
		elseif IsControlKeyDown() then -- Remove from current customer
			GameTooltip:AddLine("|cFFFFFFFFLeftclick+Ctrl|r")
			GameTooltip:AddLine("|cFFFFFF00Remove all requested enchants from work order|r")
		else
			GameTooltip:AddLine("|cFFFFFFFFLeftclick|r")
			GameTooltip:AddLine("|cFFFFFF00Msg all required mats for requested enchants (Party/Raid/Whisper)|r")
		end
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFModifier Key Combos|r");
		GameTooltip:AddLine("|cFFFFFF00Shift,Ctrl|r")
		GameTooltip:Show()
	end

	if mouseFocus == "targetButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFTarget focused customer|r")
		GameTooltip:Show()
	end

	if mouseFocus == "createButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		local customerName = ProEnchantersCustomerNameEditBox:GetText()
		if customerName == "" then
			customerName = "customer"
		end
		GameTooltip:AddLine("|cFFFFFFFFCreate a work order for|r " .. STEELBLUE .. customerName .. "|r |cFFFFFFFFor scrolls to the work order if it already exists|r")
		GameTooltip:Show()
	end

	if mouseFocus == "ClearAllButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFMark all work orders as complete and close them|r")
		GameTooltip:Show()
	end

	if mouseFocus == "GoldTradedDisplay" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFLeft Click: Open the Gold Traded Log|r")
		GameTooltip:AddLine("|cFFFFFFFFRight Click: Show/Hide Gold Per Hour tracker|r")
		GameTooltip:Show()
	end

	if mouseFocus == "DisplayPopupWindow" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFOpen the Popup Window|r")
		GameTooltip:Show()
	end

	if mouseFocus == "logsButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFOpen the Msg Logs for focused customer|r")
		GameTooltip:Show()
	end

	if mouseFocus == "titleButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFMinimize/Maximize|r")
		GameTooltip:Show()
	end

	if mouseFocus == "crafttitleButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("Click to Show/Hide Crafts missing required mats")
		GameTooltip:Show()
	end

	if mouseFocus == "cusreqButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFCreate a custom request|r")
		GameTooltip:Show()
	end

	if mouseFocus == "cusExpenseButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFAdd a manual expense|r")
		GameTooltip:Show()
	end

	if mouseFocus == "customerTitleButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFLeft Click: Set as current focused work order|r")
		GameTooltip:AddLine("|cFFFFFFFFRight Click: Generate Auctionator shopping list|r")
		GameTooltip:Show()
	end

	if mouseFocus == "useAllMatsCb" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFInclude all materials in inventory\nin enchant button calculations|r")
		GameTooltip:Show()
	end

	if mouseFocus == "expenseCb" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFEnable the expense field\nAdded to customers work order on Trade Accepted.\nGeneral Format AMTgAMTsAMTc\nExamples: 3g50s10c or 3 gold 50 silver 10 copper or 3.5g or 3.5|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFPure numbers like 10 are treated as 10g\nDoes NOT support 1kg as 1000 gold, will treat 1kg as 1g|r")
		GameTooltip:AddLine("|cFFFFFFFFIf you make a mistake you can correct it in the main window with the expense button|r")
		GameTooltip:Show()
	end

	if mouseFocus == "tradehistoryEditBox" then
		GameTooltip:ClearLines()
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		if IsShiftKeyDown() then
			GameTooltip:AddLine("|cFFFFFFFFEnchant Leftclick+Shift|r")
			GameTooltip:AddLine("|cFFFFFF00Msg required mats (Party/Raid/Whisper|r")
		elseif IsControlKeyDown() then
			GameTooltip:AddLine("|cFFFFFFFFEnchant Leftclick+Ctrl|r")
			GameTooltip:AddLine("|cFFFFFF00Remove requested enchant|r")
		else
			GameTooltip:AddLine("|cFFFFFFFFLeftclick|r")
			GameTooltip:AddLine("|cFFFFFF00Set as focused work order|r")
		end
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFModifier Key Combos|r");
		GameTooltip:AddLine("|cFFFFFF00Shift,Ctrl|r")
		GameTooltip:Show() -- Force tooltip to update and display on enter
	end

	if mouseFocus == "minButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFMinimize/Maximize work order|r")
		GameTooltip:Show()
	end

	if mouseFocus == "closeButton" then
		GameTooltip:AddLine("|cFF800080ProEnchanters|r")
		GameTooltip:AddLine(" ");
		GameTooltip:AddLine("|cFFFFFFFFMark end of work order and close|r")
		GameTooltip:Show()
	end
end

-- Function to check and update tooltip when modifier keys are pressed
local function updateTooltipWithModifier()
	if ProEnchantersOptions["EnableTooltips"] == true then
		-- Clear previous content without hiding the tooltip
		tooltipFormat(tempEnchValue)
		GameTooltip:Show() -- Ensure the tooltip remains visible and updates its content
	end
end


local function ScrollToActiveWorkOrder(customerName)
	local scrollFrame = ProEnchantersWorkOrderScrollFrame

	local cusName
	if customerName ~= nil and customerName ~= "" then
		cusName = string.lower(customerName)
	else
		cusName = string.lower(ProEnchantersCustomerNameEditBox:GetText())
	end

	local scrollPosition = 0
	scrollFrame:SetVerticalScroll(scrollPosition)

	for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
		local cusFrameCheck = string.lower(frameInfo.Frame.customerName)

		if frameInfo.Completed == false then
			if cusName == cusFrameCheck then
				break
				-- Found the active work order, break the loop
			elseif frameInfo.Frame.minimized == false then
				scrollPosition = scrollPosition + 162
			elseif frameInfo.Frame.minimized == true then
				scrollPosition = scrollPosition + 22
			end
		end
	end

	-- Never scroll past the end of the content (this is what showed the blank space)
	local maxScroll = scrollFrame:GetVerticalScrollRange()
	scrollFrame:SetVerticalScroll(math.min(scrollPosition, maxScroll))
end

-- Function to check if the frames are connected
local function CheckIfConnected()
	-- Example condition to check if frames are connected
	-- This is a simplistic check; you might need a more sophisticated method
	local point, relativeTo = ProEnchantersWorkOrderEnchantsFrame:GetPoint()
	if relativeTo == ProEnchantersWorkOrderFrame then
		isConnected = true
	else
		isConnected = false
	end
end

function ProEnchantersCreateWorkOrderFrame()
	local WorkOrderFrame = CreateFrame("Frame", "ProEnchantersWorkOrderFrame", UIParent, "BackdropTemplate")
	WorkOrderFrame:SetFrameStrata("DIALOG")
	WorkOrderFrame:SetSize(455, 630) -- Adjust height as needed
	WorkOrderFrame:SetPoint("TOP", 0, -200)
	WorkOrderFrame:SetResizable(true)
	WorkOrderFrame:SetResizeBounds(455, 250, 455, 2000)
	WorkOrderFrame:SetMovable(true)
	WorkOrderFrame:EnableMouse(true)
	WorkOrderFrame:RegisterForDrag("LeftButton")
	WorkOrderFrame:SetScript("OnDragStart", WorkOrderFrame.StartMoving)
	WorkOrderFrame:SetScript("OnDragStop", function()
		WorkOrderFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	WorkOrderFrame:SetBackdrop(backdrop)
	WorkOrderFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	WorkOrderFrame:Hide()

	-- Create a full background texture
	local bgTexture = WorkOrderFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(440, 545)
	bgTexture:SetPoint("TOPLEFT", WorkOrderFrame, "TOPLEFT", 0, -60)
	bgTexture:SetPoint("BOTTOMRIGHT", WorkOrderFrame, "BOTTOMRIGHT", 0, 25)
	local _, wofSize = WorkOrderFrame:GetSize()
	if wofSize < 240 then
		bgTexture:Hide()
	end

	-- Create a title background
	local titleBg = WorkOrderFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(440, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOPLEFT", WorkOrderFrame, "TOPLEFT", 0, 0)
	titleBg:SetPoint("TOPRIGHT", WorkOrderFrame, "TOPRIGHT", 0, 0)

	

	-- Expand enchants button
	local enchantsShowButton = CreateFrame("Button", nil, WorkOrderFrame) --, "GameMenuButtonTemplate")
	enchantsShowButton:SetSize(15, 25)
	--enchantsShowButton:SetFrameLevel(9001)
	enchantsShowButton:SetPoint("TOPRIGHT", titleBg, "BOTTOMRIGHT", 0, -5)
	enchantsShowButton:SetText(">")
	local enchantsShowButtonText = enchantsShowButton:GetFontString()
	enchantsShowButtonText:SetFont(peFontString, FontSize + 4, "")
	enchantsShowButton:SetNormalFontObject("GameFontHighlight")
	enchantsShowButton:SetHighlightFontObject("GameFontNormal")
	enchantsShowButton:SetScript("OnClick", function()
		ProEnchantersOptions["EnchantsFrameHidden"] = false -- remembered: the Enchants window is back
		enchantsShowButton:Hide()
		ProEnchantersWorkOrderEnchantsFrame:Show()
		RepositionEnchantsFrame(ProEnchantersWorkOrderEnchantsFrame)
	end)
	enchantsShowButton:Hide()

	ProEnchantersWorkOrderFrame.enchantsShowButton = enchantsShowButton

	-- Pause Invite Checkbox
	local pauseInvCb = CreateFrame("CheckButton", nil, WorkOrderFrame, "ChatConfigCheckButtonTemplate")
	pauseInvCb:SetPoint("TOPRIGHT", WorkOrderFrame, "TOPRIGHT", -1, -4)
	--autoInviteCb:SetFrameLevel(9001)
	pauseInvCb:SetSize(20, 20) -- Set the size of the checkbox to 24x24 pixels
	pauseInvCb:SetHitRectInsets(0, 0, 0, 0)
	pauseInvCb:SetChecked(ProEnchantersCharOptions["PauseInvites"])
	pauseInvCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["PauseInvites"] = self:GetChecked()
	end)
	pauseInvCb:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Pause All Addon Invites")
		GameTooltip:Show()
	end)
	pauseInvCb:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Store the checkbox in the settings frame for later reference
	ProEnchantersWorkOrderFrame.PauseInviteCheckbox = pauseInvCb

	-- Auto Invite text
	local pauseInvHeader = WorkOrderFrame:CreateFontString(nil, "OVERLAY")
	pauseInvHeader:SetFontObject(UIFontBasic)
	pauseInvHeader:SetPoint("RIGHT", pauseInvCb, "LEFT", -1, 0)
	pauseInvHeader:SetText("PI")

	-- Auto Invite Checkbox
	local autoInviteCb = CreateFrame("CheckButton", nil, WorkOrderFrame, "ChatConfigCheckButtonTemplate")
	autoInviteCb:SetPoint("RIGHT", pauseInvHeader, "LEFT", -5, 0)
	--autoInviteCb:SetFrameLevel(9001)
	autoInviteCb:SetSize(20, 20) -- Set the size of the checkbox to 24x24 pixels
	autoInviteCb:SetHitRectInsets(0, 0, 0, 0)
	autoInviteCb:SetChecked(ProEnchantersCharOptions["AutoInvite"])
	autoInviteCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["AutoInvite"] = self:GetChecked()
		AutoInvite = ProEnchantersCharOptions["AutoInvite"]
	end)
	autoInviteCb:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Auto Invite")
		GameTooltip:Show()
	end)
	autoInviteCb:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Store the checkbox in the settings frame for later reference
	ProEnchantersWorkOrderFrame.AutoInviteCheckbox = autoInviteCb

	-- Auto Invite text
	local autoinviteHeader = WorkOrderFrame:CreateFontString(nil, "OVERLAY")
	autoinviteHeader:SetFontObject(UIFontBasic)
	autoinviteHeader:SetPoint("RIGHT", autoInviteCb, "LEFT", -1, 0)
	autoinviteHeader:SetText("AI")

	-- Work While Closed CB
	local WWCCb = CreateFrame("CheckButton", nil, WorkOrderFrame, "ChatConfigCheckButtonTemplate")
	WWCCb:SetPoint("RIGHT", autoinviteHeader, "LEFT", -5, 0)
	--autoInviteCb:SetFrameLevel(9001)
	WWCCb:SetSize(20, 20) -- Set the size of the checkbox to 24x24 pixels
	WWCCb:SetHitRectInsets(0, 0, 0, 0)
	WWCCb:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
	WWCCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["WorkWhileClosed"] = self:GetChecked()
		if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.WorkWhileClosedCheckbox then
			ProEnchantersSettingsFrame.WorkWhileClosedCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
	end)
	WWCCb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Work While Closed")
			GameTooltip:Show()
	end)
	WWCCb:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Store the checkbox in the settings frame for later reference
	ProEnchantersWorkOrderFrame.WWCCheckbox = WWCCb
	
	-- WWC Text
	local autoinviteHeader = WorkOrderFrame:CreateFontString(nil, "OVERLAY")
	autoinviteHeader:SetFontObject(UIFontBasic)
	autoinviteHeader:SetPoint("RIGHT", WWCCb, "LEFT", -1, 0)
	autoinviteHeader:SetText("WWC")





	local newcustomerBg = WorkOrderFrame:CreateTexture(nil, "BACKGROUND")
	newcustomerBg:SetColorTexture(unpack(SecondaryBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	newcustomerBg:SetSize(440, 35)                              -- Adjust size as needed
	newcustomerBg:SetPoint("TOPLEFT", WorkOrderFrame, "TOPLEFT", 0, -25)
	newcustomerBg:SetPoint("TOPRIGHT", WorkOrderFrame, "TOPRIGHT", 0, -25)

	local newcustomerBorder = WorkOrderFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	newcustomerBorder:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	newcustomerBorder:SetSize(440, 1)                         -- Adjust size as needed
	newcustomerBorder:SetPoint("BOTTOMLEFT", newcustomerBg, "BOTTOMLEFT", 1, 0)
	newcustomerBorder:SetPoint("BOTTOMRIGHT", newcustomerBg, "BOTTOMRIGHT", -1, 0)

	local targetButton = CreateFrame("Button", "targetbutton", WorkOrderFrame, "SecureActionButtonTemplate")
	targetButton:SetSize(60, 25)
	targetButton:SetPoint("TOPRIGHT", WorkOrderFrame, "TOPRIGHT", -15, -32)
	targetButton:SetText("Target")
	local targetButtonText = targetButton:GetFontString()
	targetButtonText:SetFont(peFontString, FontSize, "")
	targetButton:SetNormalFontObject("GameFontHighlight")
	targetButton:SetHighlightFontObject("GameFontNormal")
	targetButton:RegisterForClicks("AnyUp", "AnyDown")
	targetButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "targetButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
			--print(target)
		end
	end)

	targetButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)
	targetButton:SetAttribute("type", "macro")
	targetButton:SetAttribute('macrotext', '/cleartarget\n/tar ' .. target)

	-- The Target button's macro follows the customer box: "/tar <name>", or a ping on yourself when the
	-- box holds your own name. It is a secure button, so the game does not allow changing its macro in
	-- combat: a change made during combat is applied as soon as combat ends.
	local pendingTargetName
	local function applyTargetMacro(name)
		if InCombatLockdown and InCombatLockdown() then
			pendingTargetName = name
			return
		end
		pendingTargetName = nil
		-- your own name as WoW Forever gives it ("First Last", from GetUnitName) or the plain UnitName
		local key = PEIgnoreKey(name)
		local isMe = key ~= "" and (key == PEIgnoreKey(PEGetUnitName("player") or "")
			or key == PEIgnoreKey(UnitName("player") or "")
			or key == PEIgnoreKey((GetUnitName and GetUnitName("player", true)) or ""))
		if isMe then
			-- the game's own name for /ping, which is translated on some clients (/aviso in Spanish)
			local pingCommand = type(_G.SLASH_PING1) == "string" and _G.SLASH_PING1 or "/ping"
			targetButton:SetAttribute("macrotext", strtrim(pingCommand .. " [@player] " .. PE_SELF_PING_TYPE))
			targetButton:SetText("Ping")
		else
			targetButton:SetAttribute('macrotext', '/cleartarget\n/tar ' .. (name or ""))
			targetButton:SetText("Target")
		end
	end
	local targetCombatFrame = CreateFrame("Frame")
	targetCombatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	targetCombatFrame:SetScript("OnEvent", function()
		if pendingTargetName then
			applyTargetMacro(pendingTargetName)
		end
	end)

	-- Create an EditBox for the customer name
	local customerNameEditBox = CreateFrame("EditBox", "ProEnchantersCustomerNameEditBox", WorkOrderFrame,
		"InputBoxTemplate")
	customerNameEditBox:SetSize(156, 20)
	--customerNameEditBox:SetFrameLevel(9001)
	customerNameEditBox:SetPoint("TOPLEFT", newcustomerBg, "TOPLEFT", 75, -10)
	customerNameEditBox:SetAutoFocus(false)
	customerNameEditBox:SetFontObject("GameFontHighlight")
	customerNameEditBox:SetScript("OnEnterPressed", function()
		OnCreateWorkorderButtonClick() -- Call your existing function
		customerNameEditBox:ClearFocus() -- Remove focus from the edit box
		local customerName = ProEnchantersCustomerNameEditBox:GetText()
		UpdateTradeHistory(customerName)
	end)
	customerNameEditBox:SetScript("OnTextChanged", function()
		target = customerNameEditBox:GetText()
		applyTargetMacro(target)
	end)
	customerNameEditBox:SetMaxLetters(25)

	-- Create a header for the customer name input
	local customerHeader = WorkOrderFrame:CreateFontString(nil, "OVERLAY")
	customerHeader:SetFontObject(UIFontBasic)
	customerHeader:SetPoint("RIGHT", customerNameEditBox, "LEFT", -10, 0)
	customerHeader:SetText("Customer:")

	local createBg = WorkOrderFrame:CreateTexture(nil, "ARTWORK")
	createBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	createBg:SetSize(60, 20)                             -- Adjust size as needed
	createBg:SetPoint("LEFT", customerNameEditBox, "RIGHT", 10, 0)

	-- Create a "Create" button
	local createButton = CreateFrame("Button", nil, WorkOrderFrame) --, "GameMenuButtonTemplate")
	createButton:SetSize(60, 20)
	--createButton:SetFrameLevel(9001)
	createButton:SetPoint("LEFT", customerNameEditBox, "RIGHT", 10, 0)
	createButton:SetText("Create")
	local createButtonText = createButton:GetFontString()
	createButtonText:SetFont(peFontString, FontSize, "")
	createButton:SetNormalFontObject("GameFontHighlight")
	createButton:SetHighlightFontObject("GameFontNormal")
	createButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "createButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	createButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	createButton:SetScript("OnClick", function()
		OnCreateWorkorderButtonClick() -- Call your existing function
		customerNameEditBox:ClearFocus() -- Remove focus from the edit box
		local customerName = ProEnchantersCustomerNameEditBox:GetText()
		UpdateTradeHistory(customerName)
	end)

	--local targetmacro = "/say test"--"/tar " .. customerName

	--local macro2 = string.gsub(macro1, "enchValue", enchValue)

	local targetBg = WorkOrderFrame:CreateTexture(nil, "ARTWORK")
	targetBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	targetBg:SetSize(60, 20)                             -- Adjust size as needed
	targetBg:SetPoint("CENTER", targetButton, "CENTER", 0, 0)

	local msglogBg = WorkOrderFrame:CreateTexture(nil, "ARTWORK")
	msglogBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	msglogBg:SetSize(60, 20)                             -- Adjust size as needed
	msglogBg:SetPoint("RIGHT", targetButton, "LEFT", -10, 0)

	-- Create a "Create" button
	local msglogBtn = CreateFrame("Button", nil, WorkOrderFrame) --, "GameMenuButtonTemplate")
	msglogBtn:SetSize(60, 20)
	--createButton:SetFrameLevel(9001)
	msglogBtn:SetPoint("CENTER", msglogBg, "CENTER", 0, 0)
	msglogBtn:SetText("Msg Logs")
	local msglogBtnText = msglogBtn:GetFontString()
	msglogBtnText:SetFont(peFontString, FontSize, "")
	msglogBtn:SetNormalFontObject("GameFontHighlight")
	msglogBtn:SetHighlightFontObject("GameFontNormal")
	msglogBtn:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "logsButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	msglogBtn:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	msglogBtn:SetScript("OnClick", function()
		customerNameEditBox:ClearFocus() -- Remove focus from the edit box
		local customerName = ProEnchantersCustomerNameEditBox:GetText()
		-- update chat log for this userUpdateTradeHistory(customerName)
		if not ProEnchantersMsgLogFrame:IsShown() then
			ProEnchantersMsgLogFrame:Show()
			PEUpdateMsgLog(customerName)
		else
			ProEnchantersMsgLogFrame:Hide()
		end
	end)


	-- Scroll frame setup...
	local WorkOrderScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersWorkOrderScrollFrame", WorkOrderFrame,
		"UIPanelScrollFrameTemplate")
	WorkOrderScrollFrame:SetSize(415, 545)
	WorkOrderScrollFrame:SetPoint("TOPLEFT", newcustomerBg, "BOTTOMLEFT", 5, -1)
	WorkOrderScrollFrame:SetPoint("BOTTOMRIGHT", WorkOrderFrame, "BOTTOMRIGHT", -23, 25)
	WorkOrderFrame.ScrollFrame = WorkOrderScrollFrame
	if wofSize < 240 then
		WorkOrderScrollFrame:Hide()
	end

	-- Create a scroll background
	local scrollBg = WorkOrderFrame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(18, 545)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", WorkOrderFrame, "TOPRIGHT", 0, -60)
	scrollBg:SetPoint("BOTTOMRIGHT", WorkOrderFrame, "BOTTOMRIGHT", 0, 25)
	if wofSize < 240 then
		scrollBg:Hide()
	end
	-- Access the Scroll Bar
	local scrollBar = WorkOrderScrollFrame.ScrollBar
	--scrollBar:SetFrameLevel(9000)

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set solid color for normal state
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed

	-- Set solid color for pushed state
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed)) -- Replace RGBA values as needed

	-- Set solid color for disabled state
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled)) -- Replace RGBA values as needed

	-- Set solid color for highlight state
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight)) -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set solid color for normal state
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed

	-- Set solid color for pushed state
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed)) -- Adjust colors as needed

	-- Set solid color for disabled state
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled)) -- Adjust colors as needed

	-- Set solid color for highlight state
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight)) -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	--ScrollChild:SetFrameLevel(8890)
	ScrollChild:SetSize(425, 545) -- Adjust height based on the number of elements
	WorkOrderScrollFrame:SetScrollChild(ScrollChild)
	if wofSize < 240 then
		ScrollChild:Hide()
	end

	-- local yOffset = -15

	-- Create a close button background
	local closeBg = WorkOrderFrame:CreateTexture(nil, "BACKGROUND")
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(440, 25)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", WorkOrderFrame, "BOTTOMLEFT", 0, 0)
	closeBg:SetPoint("BOTTOMRIGHT", WorkOrderFrame, "BOTTOMRIGHT", 0, 0)
	if wofSize < 240 then
		closeBg:Hide()
	end

	WorkOrderFrame.closeBg = closeBg

	-- Create a close button at the bottom
	local closeButton = CreateFrame("Button", nil, WorkOrderFrame)
	closeButton:SetSize(35, 25)                                  -- Adjust size as needed
	--closeButton:SetFrameLevel(9001)
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 5, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		WorkOrderFrame:Hide()
	end)
	if wofSize < 240 then
		closeButton:Hide()
	end

	local settingsButton = CreateFrame("Button", nil, WorkOrderFrame)
	settingsButton:SetSize(46, 25)                           -- Adjust size as needed
	--settingsButton:SetFrameLevel(9001)
	settingsButton:SetPoint("LEFT", closeButton, "RIGHT", 2, 0) -- Adjust position as needed
	settingsButton:SetText("Settings")
	local settingsButtonText = settingsButton:GetFontString()
	settingsButtonText:SetFont(peFontString, FontSize, "")
	settingsButton:SetNormalFontObject("GameFontHighlight")
	settingsButton:SetHighlightFontObject("GameFontNormal")
	settingsButton:SetScript("OnClick", function()
		-- Decided from what is actually open: settings (or one of its pages) open = close it all,
		-- nothing open = open settings. A flag alone went stale when settings were closed some other
		-- way (combat, closing the main window), which made the button need two clicks.
		if ProEnchantersOptionsFrame:IsShown() or PEAnySettingsPageShown() then
			ProEnchantersOptionsFrame:Hide()
			PEsettingsWindowCheck = false
		else
			ProEnchantersOptionsFrame:Show()
			PEsettingsWindowCheck = true
		end
		ProEnchantersTriggersFrame:Hide()
		if ProEnchantersIgnoredPlayersFrame then ProEnchantersIgnoredPlayersFrame:Hide() end
		if ProEnchantersEnchantTriggersFrame then ProEnchantersEnchantTriggersFrame:Hide() end
		ProEnchantersWhisperTriggersFrame:Hide()
		ProEnchantersImportFrame:Hide()
		ProEnchantersCreditsFrame:Hide()
		ProEnchantersColorsFrame:Hide()
		ProEnchantersGoldFrame:Hide()
		ProEnchantersSoundsFrame:Hide()
	end)
	if wofSize < 240 then
		settingsButton:Hide()
	end

	local ClearAllButton = CreateFrame("Button", nil, WorkOrderFrame)
	ClearAllButton:SetSize(110, 20)                             -- Adjust size as needed
	--ClearAllButton:SetFrameLevel(9001)
	ClearAllButton:SetPoint("LEFT", settingsButton, "RIGHT", 8, 0) -- Adjust position as needed
	ClearAllButton:SetText("Finish All Work Orders")
	local ClearAllButtonText = ClearAllButton:GetFontString()
	ClearAllButtonText:SetFont(peFontString, FontSize, "")
	ClearAllButton:SetNormalFontObject("GameFontHighlight")
	ClearAllButton:SetHighlightFontObject("GameFontNormal")
	if wofSize < 240 then
		ClearAllButton:Hide()
	end
	ClearAllButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "ClearAllButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	ClearAllButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	ClearAllButton:SetScript("OnClick", function()
		for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
			if frameInfo.Completed == false then
				frameInfo.Completed = true
				frameInfo.Frame:Hide()
				local customerName = frameInfo.Frame.customerName
				PERemoveCustomerShoppingList(customerName)
				--print(customerName)
				local tradeLine = LIGHTGREEN ..
					"---- End of Workorder# " .. frameInfo.Frame.frameID .. " ----" .. ColorClose
				table.insert(ProEnchantersTradeHistory[customerName], tradeLine)
				PEClearPlayerMsgLogs(customerName)
			end
		end
		PEUpdateMsgLog("clearedallworkorders")
		ProEnchantersCustomerNameEditBox:SetText("")
		ProEnchantersCustomerNameEditBox:ClearFocus(ProEnchantersCustomerNameEditBox)
		-- In crafting mode the Enchants filter holds "disabled for crafting mode", which keeps the
		-- enchant buttons hidden behind the craftables; clearing it would show all of them
		if not ProEnchantersOptions["CraftingMode"] then
			ProEnchantersFiltersEditBox:SetText("")
			FilterEnchantButtons()
		end
		ProEnchantersFiltersEditBox:ClearFocus(ProEnchantersFiltersEditBox)
		yOffset = -5
		UpdateScrollChildHeight()
	end)

	-- GoldTraded Display
	local _, _, sessionGoldTraded = PEGetSessionGoldLogs()

	if sessionGoldTraded and sessionGoldTraded > 0 then
		PEGoldTraded = sessionGoldTraded
	end

	local GoldTradedDisplay = CreateFrame("Button", nil, WorkOrderFrame)
	GoldTradedDisplay:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -15, 0)
	GoldTradedDisplay:SetText("Gold Traded: " .. GetMoneyString(PEGoldTraded))
	GoldTradedDisplay:SetSize(string.len(GoldTradedDisplay:GetText()) * 0.4 + 80, 25) -- Adjust size as needed
	local GoldTradedDisplayText = GoldTradedDisplay:GetFontString()
	GoldTradedDisplayText:SetFont(peFontString, FontSize, "")
	GoldTradedDisplay:SetNormalFontObject("GameFontHighlight")
	GoldTradedDisplay:SetHighlightFontObject("GameFontNormal")
	if wofSize < 240 then
		GoldTradedDisplay:Hide()
	end
	local GoldPerHourVisible = false
	GoldTradedDisplay:SetScript("OnEnter", function(self) 
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "GoldTradedDisplay"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
		if GoldPerHourVisible == false then
			ProEnchantersGoldPerHourFrame:Show()
		end
	end)

	GoldTradedDisplay:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
		if GoldPerHourVisible == false then
			ProEnchantersGoldPerHourFrame:Hide()
		end
	end)
	
	GoldTradedDisplay:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	GoldTradedDisplay:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			GoldPerHourVisible = not GoldPerHourVisible
			if GoldPerHourVisible then
				ProEnchantersGoldPerHourFrame:Show()
			elseif not self:IsMouseOver() then
				ProEnchantersGoldPerHourFrame:Hide()
			end
			-- if you un-pin while still hovering, the frame stays up as a hover preview
			-- and OnLeave hides it, because GoldPerHourVisible is false again
		elseif button == "LeftButton" then
			ProEnchantersGoldFrame:Show()
		end
	end)

	WorkOrderFrame.GoldTradedDisplay = GoldTradedDisplay

	local DisplayPopupWindow = CreateFrame("Button", nil, WorkOrderFrame)
	DisplayPopupWindow:SetPoint("RIGHT", GoldTradedDisplay, "LEFT", -10, 0)
	DisplayPopupWindow:SetText("Popup Window")
	DisplayPopupWindow:SetSize(string.len(DisplayPopupWindow:GetText()) + 60, 25) -- Adjust size as needed
	local DisplayPopupWindowText = DisplayPopupWindow:GetFontString()
	DisplayPopupWindowText:SetFont(peFontString, FontSize, "")
	DisplayPopupWindow:SetNormalFontObject("GameFontHighlight")
	DisplayPopupWindow:SetHighlightFontObject("GameFontNormal")
	if wofSize < 240 then
		DisplayPopupWindow:Hide()
	end
	DisplayPopupWindow:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "DisplayPopupWindow"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	DisplayPopupWindow:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	DisplayPopupWindow:SetScript("OnClick", function()
		PEPopupShowHandler(true)
	end)

	WorkOrderFrame.DisplayPopupWindow = DisplayPopupWindow

	WorkOrderFrame:SetScript("OnHide", function()
		ProEnchantersOptionsFrame:Hide()
		ProEnchantersTriggersFrame:Hide()
		if ProEnchantersIgnoredPlayersFrame then ProEnchantersIgnoredPlayersFrame:Hide() end
		if ProEnchantersEnchantTriggersFrame then ProEnchantersEnchantTriggersFrame:Hide() end
		ProEnchantersWhisperTriggersFrame:Hide()
		ProEnchantersImportFrame:Hide()
		ProEnchantersGoldFrame:Hide()
		ProEnchantersCreditsFrame:Hide()
		ProEnchantersColorsFrame:Hide()
		ProEnchantersMsgLogFrame:Hide()
		ProEnchantersMsgLogContextFrame.frame:Hide()
	end)

	local resizeButton = CreateFrame("Button", nil, WorkOrderFrame)
	resizeButton:SetSize(16, 16)
	resizeButton:SetPoint("BOTTOMRIGHT")
	resizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	resizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	resizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	if wofSize < 240 then
		resizeButton:Hide()
	end
	resizeButton:SetScript("OnMouseDown", function(self, button)
		UpdateScrollChildHeight()
		WorkOrderFrame:StartSizing("BOTTOMRIGHT", true)
		WorkOrderFrame:SetUserPlaced(true)
	end)

	resizeButton:SetScript("OnMouseUp", function(self, button)
		WorkOrderFrame:StopMovingOrSizing()
	end)

	function toggleWorkOrderFrameMinimize()
		local currentHeight = WorkOrderFrame:GetHeight()
		local isMinimized = currentHeight < 240
		CheckIfConnected()
		local function maximizeFrame()
			WorkOrderFrame:SetSize(455, normHeight)
			bgTexture:Show()
			ScrollChild:Show()
			closeBg:Show()
			ClearAllButton:Show()
			resizeButton:Show()
			closeButton:Show()
			settingsButton:Show()
			GoldTradedDisplay:Show()
			DisplayPopupWindow:Show()
			scrollBg:Show()
			WorkOrderScrollFrame:Show()

			if isConnected then
				ProEnchantersWorkOrderEnchantsFrame:Show()
			end
		end

		local function minimizeFrame()
			_, normHeight = WorkOrderFrame:GetSize()
			WorkOrderFrame:SetSize(455, 60)
			bgTexture:Hide()
			ScrollChild:Hide()
			closeBg:Hide()
			ClearAllButton:Hide()
			resizeButton:Hide()
			closeButton:Hide()
			settingsButton:Hide()
			GoldTradedDisplay:Hide()
			DisplayPopupWindow:Hide()
			scrollBg:Hide()
			WorkOrderScrollFrame:Hide()

			if isConnected then
				ProEnchantersWorkOrderEnchantsFrame:Hide()
			end
		end

		if isMinimized then
			maximizeFrame()
		else
			minimizeFrame()
		end
	end

	-- Top Title Minimizes Frame
	local titleButton = CreateFrame("Button", nil, WorkOrderFrame)
	titleButton:SetSize(150, 25)                   -- Adjust size as needed
	--titleButton:SetFrameLevel(9001)
	titleButton:SetPoint("TOP", titleBg, "TOP", 0, 0) -- Adjust position as needed
	titleButton:SetText("Pro Enchanters - Work Orders")
	local titleButtonText = titleButton:GetFontString()
	titleButtonText:SetFont(peFontString, FontSize, "")
	titleButton:SetNormalFontObject("GameFontHighlight")
	titleButton:SetHighlightFontObject("GameFontNormal")

	WorkOrderFrame:SetScript("OnShow", function()
		-- The ">" button shows whenever the Enchants window was minimized with its "Enchants" button,
		-- also after closing and re-opening the main window or a /reload
		local showButton = ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.enchantsShowButton
		if showButton then
			if ProEnchantersOptions and ProEnchantersOptions["EnchantsFrameHidden"] == true then
				showButton:Show()
			else
				showButton:Hide()
			end
		end
		local currentHeight = WorkOrderFrame:GetHeight()
		if currentHeight < 240 then -- If the work order frame is minimized, show it maximized
			toggleWorkOrderFrameMinimize()
		end
	end)

	titleButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "titleButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	titleButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	titleButton:SetScript("OnClick", function()
		toggleWorkOrderFrameMinimize()
	end)

	ScrollChild.bgTexture = bgTexture
	ScrollChild.closeBg = closeBg
	ScrollChild.ClearAllButton = ClearAllButton
	ScrollChild.resizeButton = resizeButton
	ScrollChild.closeButton = closeButton
	ScrollChild.settingsButton = settingsButton
	ScrollChild.GoldTradedDisplay = GoldTradedDisplay
	ScrollChild.DisplayPopupWindow = DisplayPopupWindow
	ScrollChild.scrollBg = scrollBg


	return WorkOrderFrame
end

function ProEnchantersCreateWorkOrderEnchantsFrame(ProEnchantersWorkOrderFrame)
	local WorkOrderEnchantsFrame = CreateFrame("Frame", "ProEnchantersWorkOrderEnchantsFrame",
		ProEnchantersWorkOrderFrame, "BackdropTemplate")
	WorkOrderEnchantsFrame:SetSize(230, 630) -- Adjust height as needed
	WorkOrderEnchantsFrame:SetFrameStrata("DIALOG")
	WorkOrderEnchantsFrame:SetFrameLevel(1)
	WorkOrderEnchantsFrame:SetPoint("TOPLEFT", ProEnchantersWorkOrderFrame, "TOPRIGHT", -1, 0)
	WorkOrderEnchantsFrame:SetPoint("BOTTOMLEFT", ProEnchantersWorkOrderFrame, "BOTTOMLEFT", -1, 0)
	WorkOrderEnchantsFrame:SetResizable(true)
	WorkOrderEnchantsFrame:SetResizeBounds(230, 250, 230, 1000)
	WorkOrderEnchantsFrame:SetMovable(true)
	WorkOrderEnchantsFrame:EnableMouse(true)
	WorkOrderEnchantsFrame:RegisterForDrag("LeftButton")
	WorkOrderEnchantsFrame:SetScript("OnDragStart", WorkOrderEnchantsFrame.StartMoving)
	WorkOrderEnchantsFrame:Hide()

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	WorkOrderEnchantsFrame:SetBackdrop(backdrop)
	WorkOrderEnchantsFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	-- Create a full background texture
	local bgTexture = WorkOrderEnchantsFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(230, 570)
	bgTexture:SetPoint("TOP", WorkOrderEnchantsFrame, "TOP", 0, -60)
	bgTexture:SetPoint("BOTTOM", WorkOrderEnchantsFrame, "BOTTOM", 0, 25)

	-- Create a title background
	local titleBg = WorkOrderEnchantsFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(230, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", WorkOrderEnchantsFrame, "TOP", 0, 0)

	local filterBg = WorkOrderEnchantsFrame:CreateTexture(nil, "BACKGROUND")
	filterBg:SetColorTexture(unpack(SecondaryBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	filterBg:SetSize(230, 35)                              -- Adjust size as needed
	filterBg:SetPoint("TOP", WorkOrderEnchantsFrame, "TOP", 0, -25)

	local filterBgBorder = WorkOrderEnchantsFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	filterBgBorder:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	filterBgBorder:SetSize(228, 1)                         -- Adjust size as needed
	filterBgBorder:SetPoint("BOTTOM", filterBg, "BOTTOM", 0, 0)

	-- Create a header for the customer name input
	local filterHeader = WorkOrderEnchantsFrame:CreateFontString(nil, "OVERLAY")
	filterHeader:SetFontObject(UIFontBasic)
	filterHeader:SetPoint("TOPLEFT", filterBg, "TOPLEFT", 10, -15)
	filterHeader:SetText("Filter:")

	local defaultVal = ProEnchantersOptions["SortBy"]

	local sortby_opts = {
		['name'] = 'sortby',
		['parent'] = WorkOrderEnchantsFrame,
		['title'] = '',
		['items'] = { "Default", "Slot View", "Stat View" },
		['defaultVal'] = defaultVal,
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			ProEnchantersOptions["SortBy"] = dropdown_val
			FilterEnchantButtons()
		end
	}

	local SortByDD = createDropdown(sortby_opts)
	-- Don't forget to set your dropdown's points, we don't do this in the creation method for simplicities sake.
	SortByDD:SetPoint("LEFT", filterHeader, "RIGHT", -25, -2)

	-- Create an EditBox for the customer name
	local filterEditBox = CreateFrame("EditBox", "ProEnchantersFiltersEditBox", WorkOrderEnchantsFrame,
		"InputBoxTemplate")
	filterEditBox:SetSize(50, 20)
	filterEditBox:SetPoint("LEFT", SortByDD, "RIGHT", -8, 3)
	filterEditBox:SetAutoFocus(false)
	-- Set Text
	filterEditBox:SetFontObject("GameFontHighlight")
	-- Scripts
	filterEditBox:SetScript("OnEnterPressed", filterEditBox.ClearFocus)
	filterEditBox:SetScript("OnTextChanged", function()
		FilterEnchantButtons()
	end)

	local clearBg = WorkOrderEnchantsFrame:CreateTexture(nil, "OVERLAY")
	clearBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	clearBg:SetSize(40, 20)                             -- Adjust size as needed
	clearBg:SetPoint("LEFT", filterEditBox, "RIGHT", 5, 0)

	-- Create a "Create" button
	local clearButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame) --, "GameMenuButtonTemplate")
	clearButton:SetSize(40, 20)
	clearButton:SetPoint("LEFT", filterEditBox, "RIGHT", 5, 0)
	clearButton:SetText("Clear")
	local clearButtonText = clearButton:GetFontString()
	clearButtonText:SetFont(peFontString, FontSize, "")
	clearButton:SetNormalFontObject("GameFontHighlight")
	clearButton:SetHighlightFontObject("GameFontNormal")
	clearButton:SetScript("OnClick", function()
		filterEditBox:SetText("")
		FilterEnchantButtons()
		filterEditBox.ClearFocus(filterEditBox)
	end)

	-- Setup for the scroll frame
	local WorkOrderEnchantsScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersWorkOrderEnchantsScrollFrame",
		WorkOrderEnchantsFrame, "UIPanelScrollFrameTemplate")
	WorkOrderEnchantsScrollFrame:SetSize(200, 570)
	WorkOrderEnchantsScrollFrame:SetPoint("TOP", filterBg, "BOTTOM", -8, -1)
	WorkOrderEnchantsScrollFrame:SetPoint("BOTTOM", WorkOrderEnchantsFrame, "BOTTOM", -8, 25)

	-- Create a scroll background
	local scrollBg = WorkOrderEnchantsFrame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(18, 570)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", WorkOrderEnchantsFrame, "TOPRIGHT", 0, -60)
	scrollBg:SetPoint("BOTTOMRIGHT", WorkOrderEnchantsFrame, "BOTTOMRIGHT", 0, 25)

	-- Access the Scroll Bar
	local scrollBar = WorkOrderEnchantsScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set solid color for normal state
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed

	-- Set solid color for pushed state
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed)) -- Replace RGBA values as needed

	-- Set solid color for disabled state
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled)) -- Replace RGBA values as needed

	-- Set solid color for highlight state
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight)) -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set solid color for normal state
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed

	-- Set solid color for pushed state
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed)) -- Adjust colors as needed

	-- Set solid color for disabled state
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled)) -- Adjust colors as needed

	-- Set solid color for highlight state
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight)) -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed

	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetSize(200, 565) -- Adjust height based on the number of elements
	WorkOrderEnchantsScrollFrame:SetScrollChild(ScrollChild)

	-- Using "for _, Enchants in ipairs(EnchantsName) do", create a clickable button that is 120x30, uses the key from enchants as the ID of the button and uses the value of the key as the text on the button. When this button is pressed, update the table CusEnchant in the current focus CusWorkOrder ENCHANTS frame by adding +1 to the value of the key. As an example, the start of the CusEnchant table should be ENCH1=0, update this to be ENCH1=1. When pressed again, add +1 again so that it is now ENCH1=2, and so forth as buttons are pressed.
	local enchyOffset = 5 -- Initial vertical offset for the first button

	local function alphanumericSort(a, b)
		-- Extract number from the string
		local numA = tonumber(a:match("%d+"))
		local numB = tonumber(b:match("%d+"))

		if numA and numB then -- If both strings have numbers, then compare numerically
			return numA < numB
		else
			return a < b -- If one or both strings don't have numbers, sort lexicographically
		end
	end

	-- Get and sort the keys
	local keys = {}
	for k in pairs(CombinedEnchants) do
		table.insert(keys, k)
	end
	-- Default order: the Enchanting skill needed to learn the enchant (CombinedEnchants[key].level), highest first,
	-- then alphabetically by name. An enchant without a level goes to the bottom.
	table.sort(keys, function(a, b)
		local levelA = tonumber(CombinedEnchants[a].level) or 0
		local levelB = tonumber(CombinedEnchants[b].level) or 0
		if levelA ~= levelB then
			return levelA > levelB
		end
		local nameA, nameB = CombinedEnchants[a].name or a, CombinedEnchants[b].name or b
		if nameA ~= nameB then
			return nameA < nameB
		end
		return a < b
	end)

	enchantButtons = {}
	function FilterEnchantButtons()
		local sortby = ProEnchantersOptions["SortBy"]
		local filterText = filterEditBox:GetText():lower()
		local enchyOffset = 5
		local enchxOffset = 5
		local keys = keys
		if sortby == "Stat View" then
			keys = EnchantsSortedStat
		elseif sortby == "Slot View" then
			keys = EnchantsSortedSlot
		end

		for _, key in ipairs(keys) do
			if ProEnchantersCharOptions.filters[key] == true then
				if ProEnchantersOptions.favorites[key] == true then
					local enchantInfo = enchantButtons[key]
					local enchantName = CombinedEnchants[key].name:lower()
					local enchantStats1 = CombinedEnchants[key].stats
					local enchantStats2 = string.gsub(enchantStats1, "%(", "")
					local enchantStats3 = string.gsub(enchantStats2, "%)", "")
					local filterCheck = string.lower(enchantName .. enchantStats3)
					if filterText == "" or filterCheck:find(filterText, 1, true) then
						-- Show and position the button
						enchantInfo.background:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)
						enchantInfo.background:Show()
						enchantInfo.inficon:Show()
						enchantInfo.infbtn:Show()
						enchantInfo.button:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)
						enchantInfo.button:Show()
						enchantInfo.favicon:Show()
						enchyOffset = enchyOffset + 35
					else
						-- Hide the button
						enchantInfo.button:Hide()
						enchantInfo.background:Hide()
						enchantInfo.favicon:Hide()
						enchantInfo.inficon:Hide()
						enchantInfo.infbtn:Hide()
					end
				end
			end
		end

		for _, key in ipairs(keys) do
			if ProEnchantersCharOptions.filters[key] == true then
				if ProEnchantersOptions.favorites[key] ~= true then
					local enchantInfo = enchantButtons[key]
					local enchantName = CombinedEnchants[key].name:lower()
					local enchantStats1 = CombinedEnchants[key].stats
					local enchantStats2 = string.gsub(enchantStats1, "%(", "")
					local enchantStats3 = string.gsub(enchantStats2, "%)", "")
					local filterCheck = string.lower(enchantName .. enchantStats3)
					if filterText == "" or filterCheck:find(filterText, 1, true) then
						-- Show and position the button
						enchantInfo.background:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)
						enchantInfo.background:Show()
						enchantInfo.inficon:Show()
						enchantInfo.infbtn:Show()
						enchantInfo.button:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)
						enchantInfo.button:Show()
						enchantInfo.favicon:Hide()
						enchyOffset = enchyOffset + 35
					else
						-- Hide the button
						enchantInfo.button:Hide()
						enchantInfo.background:Hide()
						enchantInfo.favicon:Hide()
						enchantInfo.inficon:Hide()
						enchantInfo.infbtn:Hide()
					end
				end
			end
		end

		-- Adjust the height of ScrollChild based on the yOffset
		ScrollChild:SetHeight(enchyOffset)
	end

	for _, key in ipairs(keys) do
		local value = CombinedEnchants[key].name
		local enchantStats1 = CombinedEnchants[key].stats
		local enchantStats2 = string.gsub(enchantStats1, "%(", "")
		local enchantStats3 = string.gsub(enchantStats2, "%)", "")
		local enchantStats = string.gsub(enchantStats3, "%+", "")
		-- Split the enchantment name at the dash
		local enchantTitleText1 = string.gsub(value, "Enchant ", "")
		local enchantTitleText = enchantTitleText1 .. "\n" .. enchantStats
		local ench = key
		local enchName = value

		-- Create button Bg
		local enchantButtonBg = ScrollChild:CreateTexture(nil, "ARTWORK")
		enchantButtonBg:SetColorTexture(unpack(EnchantsButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
		enchantButtonBg:SetSize(195, 30)                             -- Adjust size as needed
		enchantButtonBg:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)

		-- Create a button
		local spellId = CombinedEnchants[key].spell_id
		local enchantInfoBtnBg =  ScrollChild:CreateTexture(nil, "OVERLAY")
		-- The slot's icon from the character window, in the colour of the enchant's main stat (PEEnchantSlotIcon,
		-- Helper file). Hovering it still shows the enchant's tooltip.
		PEApplyEnchantSlotIcon(enchantInfoBtnBg, key)
		enchantInfoBtnBg:SetSize(20, 20) -- Adjust the size as needed
		enchantInfoBtnBg:SetPoint("BOTTOMLEFT", enchantButtonBg, "BOTTOMLEFT", 0, 0)
		local enchantInfoBtn = CreateFrame("Button", key, ScrollChild)
		enchantInfoBtn:SetSize(20, 30) -- Adjust the size as needed
		enchantInfoBtn:SetPoint("LEFT", enchantButtonBg, "LEFT", 0, 0)
		enchantInfoBtn:Hide()
		enchantInfoBtnBg:Hide()
		-- OnEnter handler
		enchantInfoBtn:SetScript("OnEnter", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then

				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine("Loading, re-hover")
				local spell = Spell:CreateFromSpellID(spellId)
				spell:ContinueOnSpellLoad(function()
					GameTooltip:ClearLines()
					PEAddSpellToTooltip(spellId)
				end)
				--GameTooltip:AddLine("Test")
				GameTooltip:Show()
				
			end
		end)
		-- OnLeave handler
		enchantInfoBtn:SetScript("OnLeave", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				GameTooltip:Hide()
			end
		end)

		-- Create a button
		local enchantButton = CreateFrame("Button", key, ScrollChild)
		enchantButton:SetSize(195, 30) -- Adjust the size as needed
		enchantButton:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", enchxOffset, -enchyOffset)
		enchantButton:SetText(enchantTitleText)
		local enchantButtonText = enchantButton:GetFontString()
		enchantButtonText:SetFont(peFontString, FontSize, "")
		enchantButton:SetNormalFontObject("GameFontHighlight")
		enchantButton:SetHighlightFontObject("GameFontNormal")

		-- Create a Announce icon
		local enchantFavIcon = ScrollChild:CreateTexture(nil, "OVERLAY")
		--enchantMatsMissingDisplay:SetColorTexture(unpack(EnchantsButtonColorOpaque))  -- Set RGBA values for your preferred color and alpha
		enchantFavIcon:SetTexture("Interface\\COMMON\\FavoritesIcon.blp")
		enchantFavIcon:SetSize(24, 24) -- Adjust size as needed
		enchantFavIcon:SetPoint("TOPRIGHT", enchantButtonBg, "TOPRIGHT", 6, 3)
		if ProEnchantersOptions.favorites[ench] == true then
			enchantFavIcon:Show()
		else
			enchantFavIcon:Hide()
		end

		

		local lastModifierState = {}

		enchantButton:EnableKeyboard(true)
		-- Function to get the current state of modifier keys
		local function getModifierState()
			return IsShiftKeyDown(), IsAltKeyDown(), IsControlKeyDown()
		end

		-- OnUpdate handler to continuously check modifier state and update tooltip
		enchantButton:SetScript("OnUpdate", function(self, elapsed)
			local shift, alt, ctrl = getModifierState()

			-- Check if the modifier state has changed
			if lastModifierState.shift ~= shift or lastModifierState.alt ~= alt or lastModifierState.ctrl ~= ctrl then
				lastModifierState.shift = shift
				lastModifierState.alt = alt
				lastModifierState.ctrl = ctrl

				-- Update tooltip if any modifier state has changed
				updateTooltipWithModifier()
			end
		end)

		-- OnEnter handler
		enchantButton:SetScript("OnEnter", function(self)
			--print("Tooltip showing on Enter")
			if ProEnchantersOptions["EnableTooltips"] == true then
				mouseFocus = "enchantButton1"
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				tooltipFormat()
			end
		end)

		-- OnLeave handler
		enchantButton:SetScript("OnLeave", function(self)
			--print("Tooltip hiding on Leave")
			if ProEnchantersOptions["EnableTooltips"] == true then
				mouseFocus = ""
				GameTooltip:Hide()
			end
		end)


		-- Set the script for the button's OnClick event
		enchantButton:RegisterForClicks("RightButtonUp", "LeftButtonUp")
		enchantButton:SetScript("OnMouseUp", function(self, button)
			local customerName = ProEnchantersCustomerNameEditBox:GetText()
			customerName = string.lower(customerName)
			local customerNameLwr = customerName
			customerName = CapFirstLetter(customerName)
			local reqEnchant = ench
			local enchName, enchStats = GetEnchantName(reqEnchant)
			filterEditBox.ClearFocus(filterEditBox)
			if button == "RightButton" then
				if ProEnchantersOptions.favorites[ench] == true then
					ProEnchantersOptions.favorites[ench] = false
					PEOnEnchantUnfavorited(ench)
					enchantFavIcon:Hide()
				else
					ProEnchantersOptions.favorites[ench] = true
					enchantFavIcon:Show()
				end
				FilterEnchantButtons()
			elseif button == "LeftButton" then
				if IsShiftKeyDown() and IsAltKeyDown() and IsControlKeyDown() then
					ProEnchantersCharOptions.filters[reqEnchant] = false
					enchantButton:Hide()
					enchantButtonBg:Hide()
					FilterEnchantButtons()
					UpdateCheckboxesBasedOnFilters()
				elseif IsShiftKeyDown() and IsControlKeyDown() then -- force whisper link
					local matsReq = ProEnchants_GetReagentList(reqEnchant)
					local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
					local cusName = tostring(customerName)
					if cusName and cusName ~= "" then
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
						PEMarkRecentlyWhispered(cusName) -- no invite whispers on top of this one for a while
					else
						print("no whisper target for enchant link")
					end
				elseif IsShiftKeyDown() then -- Link to player via party or whisper
					--local matsReq = ProEnchants_GetReagentListNoLink(reqEnchant)
					local matsReq = ProEnchants_GetReagentList(reqEnchant)
					local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
					local cusName = tostring(customerName)
					if ProEnchantersOptions["WhisperMats"] == true and cusName and cusName ~= "" then
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					elseif CheckIfPartyMember(customerName) == true then
						local capPlayerName = CapFirstLetter(customerName)
						SendChatMessage(capPlayerName .. ": " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif cusName and cusName ~= "" then
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					else
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
					end
					-- the customer has had a message from you: no invite whispers on top of it for a while
					if cusName and cusName ~= "" then
						PEMarkRecentlyWhispered(cusName)
					end
				elseif IsControlKeyDown() and IsAltKeyDown() then -- Remove from current trade target
					local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
					local currentTradeTarget = PEGetUnitName("NPC")
					if currentTradeTarget ~= nil then
						RemoveRequestedEnchant(currentTradeTarget, reqEnchant)
						ProEnchantersCustomerNameEditBox:SetText(currentCusFocus)
					end
					local confirmTradeTarget = PEGetUnitName("NPC")
					if confirmTradeTarget == currentTradeTarget then
						local tItemName = GetTradeTargetItemInfo(7)

						if tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("tItemName returns: " .. tItemName)
							end
							ProEnchantersUpdateTradeWindowButtons(confirmTradeTarget)
						elseif not tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("no item name found")
							end
							ProEnchantersLoadTradeWindowFrame(confirmTradeTarget)
						end
						--ProEnchantersUpdateTradeWindowButtons(confirmTradeTarget)
						ProEnchantersUpdateTradeWindowText(confirmTradeTarget)
					end
				elseif IsControlKeyDown() then -- Remove from current customer
					RemoveRequestedEnchant(customerName, reqEnchant)
					local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
					local currentTradeTarget = PEGetUnitName("NPC")
					if currentCusFocus == currentTradeTarget then
						local tItemName = GetTradeTargetItemInfo(7)

						if tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("tItemName returns: " .. tItemName)
							end
							ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
						elseif not tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("no item name found")
							end
							ProEnchantersLoadTradeWindowFrame(currentTradeTarget)
						end
						--ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
						ProEnchantersUpdateTradeWindowText(currentTradeTarget)
					end
				elseif IsAltKeyDown() then -- Add to current trade target
					local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
					local currentTradeTarget = PEGetUnitName("NPC")
					if currentTradeTarget ~= nil then
						AddRequestedEnchant(currentTradeTarget, reqEnchant)
						ProEnchantersCustomerNameEditBox:SetText(currentCusFocus)
					end
					local confirmTradeTarget = PEGetUnitName("NPC")
					if confirmTradeTarget and confirmTradeTarget ~= "Player" and confirmTradeTarget == currentTradeTarget then
						local tItemName = GetTradeTargetItemInfo(7)

						if tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("tItemName returns: " .. tItemName)
							end
							ProEnchantersUpdateTradeWindowButtons(confirmTradeTarget)
						elseif not tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("no item name found")
							end
							ProEnchantersLoadTradeWindowFrame(confirmTradeTarget)
						end
						--ProEnchantersUpdateTradeWindowButtons(confirmTradeTarget)
						ProEnchantersUpdateTradeWindowText(confirmTradeTarget)
					end
				else
					-- Actions to perform if no modifier is held down
					AddRequestedEnchant(customerName, reqEnchant)
					local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
					local currentTradeTarget = PEGetUnitName("NPC")
					if currentCusFocus == currentTradeTarget then
						local tItemName = GetTradeTargetItemInfo(7)

						if tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("tItemName returns: " .. tItemName)
							end
							ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
						elseif not tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("no item name found")
							end
							ProEnchantersLoadTradeWindowFrame(currentTradeTarget)
						end
						--ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
						ProEnchantersUpdateTradeWindowText(currentTradeTarget)
					end
				end
			end
		end)

		-- Increase yOffset for the next button
		enchyOffset = enchyOffset + 35 -- Adjust the offset increment as needed

		-- Store the button and its background in the table
		enchantButtons[key] = { button = enchantButton, background = enchantButtonBg, favicon = enchantFavIcon, inficon = enchantInfoBtnBg, infbtn = enchantInfoBtn }
		if ProEnchantersCharOptions.filters[key] == false then
			enchantButton:Hide()
			enchantButtonBg:Hide()
		end
	end


	-- Adjust the height of ScrollChild based on the yOffset
	ScrollChild:SetHeight(enchyOffset)

	-- Create a Snap button background
	local snapBg = WorkOrderEnchantsFrame:CreateTexture(nil, "BACKGROUND")
	snapBg:SetColorTexture(0.14, 0.05, 0.2, 0) -- Set RGBA values for your preferred color and alpha
	snapBg:SetSize(25, 25)                  -- Adjust size as needed
	snapBg:SetPoint("TOPRIGHT", WorkOrderEnchantsFrame, "TOPRIGHT", -30, 0)
	snapBg:Hide()
	-- Create a Snap button at the bottom
	local snapButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	snapButton:SetSize(5, 25)                         -- Adjust size as needed
	snapButton:SetPoint("BOTTOM", snapBg, "BOTTOM", 1, 0) -- Adjust position as needed
	snapButton:SetText("<")
	local snapButtonText = snapButton:GetFontString()
	snapButtonText:SetFont(peFontString, FontSize, "")
	snapButton:SetNormalFontObject("GameFontHighlight")
	snapButton:SetHighlightFontObject("GameFontNormal")
	snapButton:Hide()
	WorkOrderEnchantsFrame.snapButton = snapButton
	WorkOrderEnchantsFrame.snapBg = snapBg
	snapButton:SetScript("OnClick", function()
		RepositionEnchantsFrame(WorkOrderEnchantsFrame)
		snapBg:Hide()
		snapButton:Hide()
	end)
	snapButton:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Snap to Main Window")
		GameTooltip:Show()
	end)
	snapButton:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	WorkOrderEnchantsFrame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if not bgTexture:IsVisible() then
			snapBg:Hide()
			snapButton:Hide()
		else
			snapBg:Show()
			snapButton:Show()
		end
	end)

	WorkOrderEnchantsFrame:SetScript("OnShow", function(self)
		-- Minimized with its "Enchants" button: stays hidden whenever the main window opens
		-- (minimap button, /pe, right-click menus, ...) until ">" on the main window brings it back
		if ProEnchantersOptions and ProEnchantersOptions["EnchantsFrameHidden"] == true then
			self:Hide()
			if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.enchantsShowButton then
				ProEnchantersWorkOrderFrame.enchantsShowButton:Show()
			end
			return
		end
		RepositionEnchantsFrame(WorkOrderEnchantsFrame)
	end)

	isConnected = false -- Variable to store connection status



	local resizeButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	resizeButton:SetSize(16, 16)
	resizeButton:SetPoint("BOTTOMRIGHT")
	resizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	resizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	resizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

	resizeButton:SetScript("OnMouseDown", function(self, button)
		CheckIfConnected() -- Check and store the connection status
		WorkOrderEnchantsFrame:StartSizing("BOTTOMRIGHT", true)
		WorkOrderEnchantsFrame:SetUserPlaced(true)
	end)

	resizeButton:SetScript("OnMouseUp", function(self, button)
		WorkOrderEnchantsFrame:StopMovingOrSizing()
		if isConnected then
			RepositionEnchantsFrame(WorkOrderEnchantsFrame)
		end
	end)

	-- Create a close button background
	local closeBg = WorkOrderEnchantsFrame:CreateTexture(nil, "BACKGROUND")
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(230, 25)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", WorkOrderEnchantsFrame, "BOTTOMLEFT", 0, 0)
	closeBg:SetPoint("BOTTOMRIGHT", WorkOrderEnchantsFrame, "BOTTOMRIGHT", 0, 0)

	local enchantingFrameButtonCenter = WorkOrderEnchantsFrame:CreateFontString(nil, "OVERLAY")
	enchantingFrameButtonCenter:SetFontObject(UIFontBasic)
	enchantingFrameButtonCenter:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 6)
	enchantingFrameButtonCenter:SetText(" | ")

	local cusreqButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	cusreqButton:SetPoint("RIGHT", enchantingFrameButtonCenter, "LEFT", 0, 0) -- Adjust position as needed
	cusreqButton:SetText("Custom Request")
	cusreqButton:SetSize(100, 25)
	local cusreqButtonText = cusreqButton:GetFontString()
	cusreqButtonText:SetFont(peFontString, FontSize, "")
	cusreqButton:SetNormalFontObject("GameFontHighlight")
	cusreqButton:SetHighlightFontObject("GameFontNormal")
	cusreqButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "cusreqButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	cusreqButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	cusreqButton:SetScript("OnClick", function()
		--StaticPopup_Show("CUS_REQ_POPUP")
		local name = ProEnchantersCustomerNameEditBox:GetText()
		if name == "" then
			name = PEGetUnitName("player")
		end
		-- already a Custom Request popup for this customer: open that one instead of doing nothing
		local index, existingIndex = PEAddToPopUpQueue("cusreq",name)
		if index == "duplicate" then
			index = existingIndex
		end
		PEPopUpLoad(true, index)
	end)

	local cusExpenseButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	cusExpenseButton:SetPoint("LEFT", enchantingFrameButtonCenter, "RIGHT", 0, 0) -- Adjust position as needed
	cusExpenseButton:SetText("Add Expense")
	cusExpenseButton:SetSize(80, 25)
	local cusExpenseButtonText = cusExpenseButton:GetFontString()
	cusExpenseButtonText:SetFont(peFontString, FontSize, "")
	cusExpenseButton:SetNormalFontObject("GameFontHighlight")
	cusExpenseButton:SetHighlightFontObject("GameFontNormal")
	cusExpenseButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "cusExpenseButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	cusExpenseButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	cusExpenseButton:SetScript("OnClick", function()
		--StaticPopup_Show("CUS_REQ_POPUP")
		local name = ProEnchantersCustomerNameEditBox:GetText()
		if name == "" then
			name = PEGetUnitName("player")
		end
		-- already an Expense popup for this customer: open that one instead of doing nothing
		local index, existingIndex = PEAddToPopUpQueue("expense",name)
		if index == "duplicate" then
			index = existingIndex
		end
		PEPopUpLoad(true, index)
	end)

	local titleButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	titleButton:SetSize(60, 25)                          -- Adjust size as needed
	titleButton:SetPoint("BOTTOM", titleBg, "BOTTOM", 1, 0) -- Adjust position as needed
	titleButton:SetText("Enchants")
	local titleButtonText = titleButton:GetFontString()
	titleButtonText:SetFont(peFontString, FontSize, "")
	titleButton:SetNormalFontObject("GameFontHighlight")
	titleButton:SetHighlightFontObject("GameFontNormal")
	local _, normHeight = WorkOrderEnchantsFrame:GetSize()
	
		--------------------------------------------- Crafting Mode Stuff ----------------------------------------------
	
	---Create Buttons
	---- Button Filtering
	local profCount = #PEProfessionsOrder
	local currentProfShown = 1
	local currentProf = PEProfessionsOrder[currentProfShown]
	local cmProf = currentProf
	local key = PEProfessionsOrder[1]
	local profData = PEProfessionsCombined[key]
	local profLocalizedName = PEGetSkillName(profData.profSpellId)
	local craftablesButtons = {}
	local spellToCastId = 1
	WorkOrderEnchantsFrame:EnableMouse(true)

	-- Kept as a no-op in case anything else in the addon still calls it
	function PEResetCraftMacros() end

	local craftTooltip = "Enter amount, Click craftable name, Click craft button"
	local craftTooltip2 = ""
	local UpdateCraftTooltip -- defined once craftNumBox exists

local craftBg = WorkOrderEnchantsFrame:CreateTexture(nil, "OVERLAY")
	craftBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	craftBg:SetSize(35, 20)                             -- Adjust size as needed
	craftBg:SetPoint("TOPLEFT", filterBg, "TOPLEFT", 10, -10)
	
	-- Create a "Craft" button
	local craftButton = CreateFrame("Button", "ProEnchantersCraftButton", WorkOrderEnchantsFrame)
	craftButton:SetPoint("TOPLEFT", WorkOrderEnchantsFrame, "TOPLEFT", 10, -35)
	craftButton:SetText("Craft")
	craftButton:SetSize(35, 20)
	local craftButtonText = craftButton:GetFontString()
	craftButtonText:SetFont(peFontString, FontSize, "")
	craftButton:SetNormalFontObject("GameFontHighlight")
	craftButton:SetHighlightFontObject("GameFontNormal")
	craftButton:RegisterForClicks("AnyUp")
	craftButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(craftTooltip)
			if craftTooltip2 ~= "" then
				GameTooltip:AddLine(craftTooltip2)
			end
			GameTooltip:Show()
		end
	end)
	craftButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	-- Create an EditBox for the craft amount
	local craftNumBox = CreateFrame("EditBox", "ProEnchantersCraftNumEditBox", WorkOrderEnchantsFrame, "InputBoxTemplate")
	craftNumBox:SetSize(32, 20)
	craftNumBox:SetPoint("LEFT", craftButton, "RIGHT", 10, 0)
	craftNumBox:SetAutoFocus(false)
	craftNumBox:SetMaxLetters(3)
	craftNumBox:SetNumeric(true)
	craftNumBox:SetText("1")
	-- Set Text
	craftNumBox:SetFontObject("GameFontHighlight")
	-- Scripts
	craftNumBox:SetScript("OnMouseUp", function(self) craftNumBox:HighlightText() end)
	craftNumBox:SetScript("OnEnterPressed", craftNumBox.ClearFocus)
	--craftNumBox:SetScript("OnLeave", craftNumBox.ClearFocus)

	-- Refreshes the tooltip line to match the selected craft and amount
	UpdateCraftTooltip = function()
		if spellToCastId == 1 then
			craftTooltip2 = ""
			return
		end
		local name = PETestCastable(spellToCastId)
		if name then
			craftTooltip2 = "Currently set to craft " .. (tonumber(craftNumBox:GetText()) or 1) .. "x " .. name
		else
			craftTooltip2 = ""
		end
	end

	craftNumBox:SetScript("OnTextChanged", function()
		local num = tonumber(craftNumBox:GetText())
		if num == nil or num < 1 then
			craftNumBox:SetText("1")
			return
		end
		if spellToCastId ~= 1 then
			local _, amount = PETestCastable(spellToCastId)
			-- Only clamp when something is craftable, otherwise SetText would loop
			if amount and amount >= 1 and num > amount then
				craftNumBox:SetText(tostring(amount))
				return
			end
		end
		UpdateCraftTooltip()
	end)

	--[[ Craft button click: calls CraftRecipe directly in the click so it keeps the hardware event
	local PECraftBaseSkillLines = {
		Alchemy = 171,
		Blacksmithing = 164,
		Cooking = 185,
		Enchanting = 333,
		Engineering = 202,
		Firstaid = 129,
		--INSCRIPTION = 773,
		--JEWELCRAFTING = 755,
		Leatherworking = 165,
		Tailoring = 197,
		Skinning = 393,
		Mining = 186,
		Herbalism = 182,
		Fishing = 356
	}]]

	craftButton:SetScript("OnClick", function()
		if spellToCastId == 1 then
			return
		end
		local name, amount = PETestCastable(spellToCastId)
		if not name then
			return
		end
		local num = tonumber(craftNumBox:GetText()) or 1
		if amount and num > amount then
			num = amount
		end
		if num < 1 then
			return
		end

		local debug = ProEnchantersOptions["DebugLevel"] == 8

		-- Base profession to open: from the button's profession key first
		local btnInfo = craftablesButtons[spellToCastId]
		local profKey = btnInfo and btnInfo.profType

		-- Enchanting: CraftEnchant works without the window open, one at a time only
		if profKey and string.upper(profKey) == "ENCHANTING" then
			if debug then
				print("CraftEnchant " .. spellToCastId .. " x1 (" .. name .. ")")
			end
			C_TradeSkillUI.CraftEnchant(spellToCastId, 1, nil, nil)
			return
		end

		local profEntry = profKey and PEProfessionsCombined[profKey]
		local openID = profEntry and profEntry.profSpellId
		--local openID = profKey and PECraftBaseSkillLines[string.upper(profKey)]

		-- Fallback: the recipe's line, swapped for its parent if it is a child line
		if not openID and C_TradeSkillUI.GetTradeSkillLineForRecipe then
			local lineID = C_TradeSkillUI.GetTradeSkillLineForRecipe(spellToCastId)
			openID = lineID
			if lineID and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
				local pinfo = C_TradeSkillUI.GetProfessionInfoBySkillLineID(lineID)
				if pinfo and pinfo.parentProfessionID and pinfo.parentProfessionID ~= 0 then
					openID = pinfo.parentProfessionID
				end
			end
		end
		if debug then
			print("Profession key " .. tostring(profKey) .. ", opening ID " .. tostring(openID))
		end

		-- What is currently open?
		local wasOpen = (ProfessionsFrame and ProfessionsFrame:IsShown())
			or (TradeSkillFrame and TradeSkillFrame:IsShown())
			or false
		local info = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
		local prevID = info and info.professionID
		if prevID == 0 then
			prevID = nil
		end

		-- Don't hijack a linked profession from chat or a guild crafter list
		local protectedWindow = wasOpen and (
			(C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked())
			or (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild())
		)

		local switched = false
		if openID and not protectedWindow and prevID ~= openID and C_TradeSkillUI.OpenTradeSkill then
			C_TradeSkillUI.OpenTradeSkill(openID)
			switched = true
			if debug then
				local after = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
				print("Opened " .. tostring(openID) .. " (was " .. tostring(prevID) .. "), now loaded: "
					.. tostring(after and after.professionID)
					.. ", window shown: " .. tostring(ProfessionsFrame and ProfessionsFrame:IsShown()))
			end
		elseif not openID and debug then
			print("Could not work out a profession to open for recipe " .. spellToCastId)
		end

		if debug then
			print("CraftRecipe " .. spellToCastId .. " x" .. num .. " (" .. name .. ")")
		end
		C_TradeSkillUI.CraftRecipe(spellToCastId, num, nil, nil)

		-- Put the window back the way it was
		if switched then
			if wasOpen then
				if prevID then
					C_TradeSkillUI.OpenTradeSkill(prevID)
				end
			elseif C_TradeSkillUI.CloseTradeSkill then
				if num < 2 then
					C_TradeSkillUI.CloseTradeSkill()
				end
			end
		end
	end)
	craftNumBox:Hide()

	-- Craft Mode Filter Header

	local cmFilterHeader = WorkOrderEnchantsFrame:CreateFontString(nil, "OVERLAY")
	cmFilterHeader:SetFontObject(UIFontBasic)
	cmFilterHeader:SetPoint("LEFT", craftNumBox, "RIGHT", 5, 0)
	cmFilterHeader:SetText("Filter:")

	-- Create an EditBox for the customer name
	local cmfilterEditBox = CreateFrame("EditBox", "ProEnchantersCraftEditBox", WorkOrderEnchantsFrame,
		"InputBoxTemplate")
		cmfilterEditBox:SetSize(50, 20)
		cmfilterEditBox:SetPoint("LEFT", cmFilterHeader, "RIGHT", 11, 0)
		cmfilterEditBox:SetAutoFocus(false)
	-- Set Text
	cmfilterEditBox:SetFontObject("GameFontHighlight")
	-- Scripts
	cmfilterEditBox:SetScript("OnEnterPressed", cmfilterEditBox.ClearFocus)
	cmfilterEditBox:SetScript("OnTextChanged", function()
		LoadCraftablesButtons()
	end)

	local cmclearBg = WorkOrderEnchantsFrame:CreateTexture(nil, "OVERLAY")
	cmclearBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	cmclearBg:SetSize(40, 20)                             -- Adjust size as needed
	cmclearBg:SetPoint("LEFT", cmfilterEditBox, "RIGHT", 5, 0)

	-- Create a "Create" button
	local cmclearButton = CreateFrame("Button", nil, WorkOrderEnchantsFrame) --, "GameMenuButtonTemplate")
	cmclearButton:SetSize(40, 20)
	cmclearButton:SetPoint("LEFT", cmfilterEditBox, "RIGHT", 5, 0)
	cmclearButton:SetText("Clear")
	local cmclearButtonText = cmclearButton:GetFontString()
	cmclearButtonText:SetFont(peFontString, FontSize, "")
	cmclearButton:SetNormalFontObject("GameFontHighlight")
	cmclearButton:SetHighlightFontObject("GameFontNormal")
	cmclearButton:SetScript("OnClick", function()
		cmfilterEditBox:SetText("")
		LoadCraftablesButtons()
		cmfilterEditBox.ClearFocus(cmfilterEditBox)
	end)
	cmclearButton:Hide()
	cmclearBg:Hide()
	cmfilterEditBox:Hide()
	cmFilterHeader:Hide()

	craftButton:Hide()
	craftBg:Hide()

	local loadCheck = 1
	function LoadCraftablesButtons()
		local currentProfTable = ProEnchantersOptions.craftables[cmProf]
		local cenchyOffset = 5
		local cenchxOffset = 5
		local filterText = cmfilterEditBox:GetText():lower()
		
		for b, craftableBtnInfo in pairs(craftablesButtons) do
			craftableBtnInfo.button:Hide()
			craftableBtnInfo.background:Hide()
			craftableBtnInfo.favbtn:Hide()
			craftableBtnInfo.favbg:Hide()
		end

		-- Favorites
		for _, spellID in ipairs(currentProfTable.SpellIDs) do
			if ProEnchantersOptions.favoritecrafts[spellID] == true then
				local name, amt = PETestCastable(spellID)
				local craftableBtnInfo = craftablesButtons[spellID]
				local filterCheck = "temporarytext"
				if name ~= nil then
					filterCheck = string.lower(name)
				end
				
				if amt >= loadCheck then
					if filterText == "" or filterCheck:find(filterText, 1, true) then
						if spellToCastId == 1 then
							spellToCastId = spellID
						end
						-- Show and position the button
						craftableBtnInfo.button:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)
						craftableBtnInfo.button:SetText(amt .. "x " .. name)
						local width = craftableBtnInfo.button:GetTextWidth()
						local widthpass = false
						local FontReSize = FontSize
						while widthpass == false and FontReSize > 8 do
							if LocalLanguage == "Chinese" or LocalLanguage == "Taiwanese" or LocalLanguage == "Korean" then
								width = 194
							end
							if width < 195 then
								widthpass = true
							else
								--print(name .. " too long, reducing font size by 1")
								FontReSize = FontReSize - 1
								local craftableButtonText = craftableBtnInfo.button:GetFontString()
								craftableButtonText:SetFont(peFontString, FontReSize, "")
								width = craftableBtnInfo.button:GetTextWidth()
							end
						end
						if spellToCastId == spellID then
							craftableBtnInfo.button:SetNormalFontObject("GameFontNormal")
						else
							craftableBtnInfo.button:SetNormalFontObject("GameFontHighlight")
						end
						craftableBtnInfo.favbtn:Show()
						craftableBtnInfo.favbg:Show()
						craftableBtnInfo.favbg:SetTexture("Interface\\COMMON\\FavoritesIcon.blp") --Fav Icon
						craftableBtnInfo.button:Show()
						craftableBtnInfo.background:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)
						craftableBtnInfo.background:Show()
						cenchyOffset = cenchyOffset + 35
					else
						-- Hide the button
						craftableBtnInfo.button:Hide()
						craftableBtnInfo.background:Hide()
						craftableBtnInfo.favbtn:Hide()
						craftableBtnInfo.favbg:Hide()
					end
				end
			end
		end

		-- Not Favorites
		for _, spellID in ipairs(currentProfTable.SpellIDs) do
			if ProEnchantersOptions.favoritecrafts[spellID] ~= true then
				local name, amt = PETestCastable(spellID)
				local craftableBtnInfo = craftablesButtons[spellID]
				local filterCheck = "temporarytext"
				if name ~= nil then
					filterCheck = string.lower(name)
				end
				
				if amt >= loadCheck then
					if filterText == "" or filterCheck:find(filterText, 1, true) then
						if spellToCastId == 1 then
							spellToCastId = spellID
						end
						-- Show and position the button
						craftableBtnInfo.button:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)
						craftableBtnInfo.button:SetText(amt .. "x " .. name)
						local width = craftableBtnInfo.button:GetTextWidth()
						local widthpass = false
						local FontReSize = FontSize
						while widthpass == false and FontReSize > 8 do
							if LocalLanguage == "Chinese" or LocalLanguage == "Taiwanese" or LocalLanguage == "Korean" then
								width = 194
							end
							if width < 195 then
								widthpass = true
							else
								--print(name .. " too long, reducing font size by 1")
								FontReSize = FontReSize - 1
								local craftableButtonText = craftableBtnInfo.button:GetFontString()
								craftableButtonText:SetFont(peFontString, FontReSize, "")
								width = craftableBtnInfo.button:GetTextWidth()
							end
						end
						if spellToCastId == spellID then
							craftableBtnInfo.button:SetNormalFontObject("GameFontNormal")
						else
							craftableBtnInfo.button:SetNormalFontObject("GameFontHighlight")
						end
						craftableBtnInfo.favbtn:Show()
						craftableBtnInfo.favbg:Show()
						craftableBtnInfo.favbg:SetTexture("Interface\\AddOns\\ProEnchanters\\FavoritesIconDisabled.blp") --NotFav Icon
						craftableBtnInfo.button:Show()
						craftableBtnInfo.background:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)
						craftableBtnInfo.background:Show()
						cenchyOffset = cenchyOffset + 35
					else
						-- Hide the button
						craftableBtnInfo.button:Hide()
						craftableBtnInfo.background:Hide()
						craftableBtnInfo.favbtn:Hide()
						craftableBtnInfo.favbg:Hide()
					end
				end
			end
		end

		-- Adjust the height of ScrollChild based on the yOffset
		ScrollChild:SetHeight(cenchyOffset)
	end
	

	-- Create Buttons
for _, profType in ipairs(PEProfessionsOrder) do -- this one
	local cenchyOffset = 5
	local cenchxOffset = 5
	for _, spellId in ipairs(PEProfessionsCombined[profType].craftIds) do
		
		local spellName = PEGetSpellName(spellId)
		if spellName ~= nil then
			
			-- Create button Bg
			local craftableButtonBg = ScrollChild:CreateTexture(nil, "ARTWORK")
			craftableButtonBg:SetColorTexture(unpack(EnchantsButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
			craftableButtonBg:SetSize(195, 30)                             -- Adjust size as needed
			craftableButtonBg:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)

			-- Create a fav button
			local craftablesFvBg =  ScrollChild:CreateTexture(nil, "OVERLAY")
			if ProEnchantersOptions.favoritecrafts[spellId] == true then
				craftablesFvBg:SetTexture("Interface\\COMMON\\FavoritesIcon.blp")
			else
				craftablesFvBg:SetTexture("Interface\\AddOns\\ProEnchanters\\FavoritesIconDisabled.blp") -- non fav
			end
			craftablesFvBg:SetSize(24, 24) -- Adjust the size as needed
			craftablesFvBg:SetPoint("TOPRIGHT", craftableButtonBg, "TOPRIGHT", 6, 3)
			local craftablesFvBtn = CreateFrame("Button", key, ScrollChild)
			craftablesFvBtn:SetSize(24, 30) -- Adjust the size as needed
			craftablesFvBtn:SetPoint("TOPRIGHT", craftableButtonBg, "TOPRIGHT", 0, 0)
			craftablesFvBtn:Hide()
			craftablesFvBg:Hide()
			-- OnEnter handler
			craftablesFvBtn:SetScript("OnEnter", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine("Click to toggle as a favorite")
				GameTooltip:Show()
			end
			end)
			-- OnLeave handler
			craftablesFvBtn:SetScript("OnLeave", function(self)
				if ProEnchantersOptions["EnableTooltips"] == true then
					GameTooltip:Hide()
				end
			end)
			craftablesFvBtn:SetScript("OnClick", function(self)
				if ProEnchantersOptions.favoritecrafts[spellId] == true then
					ProEnchantersOptions.favoritecrafts[spellId] = nil
					--print(spellId .. " removed from fav")
				else
					ProEnchantersOptions.favoritecrafts[spellId] = true
					--print(spellId .. " added to fav")
				end
				LoadCraftablesButtons()
			end)

			-- Create a button
			local craftableButton = CreateFrame("Button", spellName, ScrollChild)
			craftableButton:SetSize(195, 30) -- Adjust the size as needed
			craftableButton:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", cenchxOffset, -cenchyOffset)
			craftableButton:SetText(spellName)
			local craftableButtonText = craftableButton:GetFontString()
			craftableButtonText:SetFont(peFontString, FontSize, "")
			craftableButton:SetNormalFontObject("GameFontHighlight")
			craftableButton:SetHighlightFontObject("GameFontNormal")
			craftableButtonBg:Hide()
			craftableButton:Hide()
			-- OnEnter handler
			craftableButton:SetScript("OnEnter", function(self)
				if ProEnchantersOptions["EnableTooltips"] == true then

					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					local spell = Spell:CreateFromSpellID(spellId)
					spell:ContinueOnSpellLoad(function()
						PEAddSpellToTooltip(spellId)
					end)
					
				end
			end)

			-- OnLeave handler
			craftableButton:SetScript("OnLeave", function(self)
				if ProEnchantersOptions["EnableTooltips"] == true then
					GameTooltip:Hide()
				end
			end)


			-- Set the script for the button's OnClick event
			craftableButton:RegisterForClicks("RightButtonUp", "LeftButtonUp")
			craftableButton:SetScript("OnMouseUp", function(self, button)
				spellToCastId = spellId
				PECreateItemLocalizations()
				LoadCraftablesButtons()
				craftNumBox:ClearFocus()
				local spellToCast, amount = PETestCastable(spellId)
				local num = tonumber(craftNumBox:GetText())

				if button == "RightButton" then
					if IsShiftKeyDown() then
						if num < amount then
							craftNumBox:SetText(tostring(tonumber(num) + 1))
							num = tonumber(craftNumBox:GetText())
						end
					elseif IsControlKeyDown() then
						if num > 1 then
							craftNumBox:SetText(tostring(tonumber(num) - 1))
							num = tonumber(craftNumBox:GetText())
						end
					elseif IsAltKeyDown() then
						craftNumBox:SetText(1)
						num = 1
					else
						craftNumBox:SetText(tostring(amount))
						num = amount
					end
				elseif button == "LeftButton" then
					local currentFocus = ProEnchantersCustomerNameEditBox:GetText()
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					local craftmsg = ""
					local msg = ""
					local tempitemName = ""
					local amtreq = tonumber(craftNumBox:GetText())
						local spell = Spell:CreateFromSpellID(spellId)
						spell:ContinueOnSpellLoad(function()
							PEAddSpellToTooltip(spellId)
							end)
							msg = PEReplaceItemNamesWithLinks(spellId, amtreq)
							craftmsg = _G["GameTooltipTextLeft"..1]:GetText() .. " x " .. tostring(amtreq)

							if IsShiftKeyDown() and IsControlKeyDown() then
							local currentFocus = ProEnchantersCustomerNameEditBox:GetText()
								if currentFocus and currentFocus ~= "" then
									SendChatMessage(craftmsg .. " mats req:", "WHISPER", nil, currentFocus)
									SendChatMessage(msg, "WHISPER", nil, currentFocus)
								end
							elseif IsShiftKeyDown() then
								if ProEnchantersOptions["WhisperMats"] == true and currentFocus and currentFocus ~= "" then
									SendChatMessage(craftmsg .. " mats req:", "WHISPER", nil, currentFocus)
									SendChatMessage(msg, "WHISPER", nil, currentFocus)
								elseif CheckIfPartyMember(currentFocus) == true then
									SendChatMessage(craftmsg .. " mats req:", IsInRaid() and "RAID" or "PARTY")
									SendChatMessage(msg, IsInRaid() and "RAID" or "PARTY")
								elseif currentFocus and currentFocus ~= "" then
									SendChatMessage(craftmsg .. " mats req:", "WHISPER", nil, currentFocus)
									SendChatMessage(msg, "WHISPER", nil, currentFocus)
								else
									SendChatMessage(craftmsg .. " mats req:", IsInRaid() and "RAID" or "PARTY")
									SendChatMessage(msg, IsInRaid() and "RAID" or "PARTY")
								end
							end
				end

				UpdateCraftTooltip()
			end)

			-- Increase yOffset for the next button
			cenchyOffset = cenchyOffset + 35 -- Adjust the offset increment as needed

			-- Store the button and its background in the table
			craftablesButtons[spellId] = { button = craftableButton, background = craftableButtonBg, profType = profType, favbtn = craftablesFvBtn, favbg = craftablesFvBg }

		end
	end
end

	
	for n, t in pairs(PEProfessionsCombined) do
		if currentProf == n then
			cmProf = PEGetSkillName(t.profSpellId)
		end
	end

	local prevProfBtn = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	prevProfBtn:SetPoint("LEFT", titleButton, "LEFT", 3, 0) -- Adjust position as needed
	prevProfBtn:SetText("| <")
	local prevBtnSize = prevProfBtn:GetTextWidth()
	prevProfBtn:SetSize(prevBtnSize + 15, 25)
	local prevProfBtnText = prevProfBtn:GetFontString()
	prevProfBtnText:SetFont(peFontString, FontSize, "")
	prevProfBtn:SetNormalFontObject("GameFontHighlight")
	prevProfBtn:SetHighlightFontObject("GameFontNormal")
	prevProfBtn:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Prev Profession")
			GameTooltip:Show()
		end
	end)
	prevProfBtn:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)
	

	local nextProfBtn = CreateFrame("Button", nil, WorkOrderEnchantsFrame)
	nextProfBtn:SetPoint("LEFT", prevProfBtn, "LEFT", 2, 0) -- Adjust position as needed
	nextProfBtn:SetText("> |")
	local nextBtnSize = nextProfBtn:GetTextWidth()
	nextProfBtn:SetSize(nextBtnSize + 15, 25) 
	local nextProfBtnText = nextProfBtn:GetFontString()
	nextProfBtnText:SetFont(peFontString, FontSize, "")
	nextProfBtn:SetNormalFontObject("GameFontHighlight")
	nextProfBtn:SetHighlightFontObject("GameFontNormal")
	nextProfBtn:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Next Profession")
			GameTooltip:Show()
		end
	end)
	nextProfBtn:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	local dropdown_items = {}


	for i = 1, #PEProfessionsOrder do
		local key = PEProfessionsOrder[i]
		local profData = PEProfessionsCombined[key]
		local profLocalizedName = profData and PEGetSkillName(profData.profSpellId)
		if profLocalizedName ~= nil and ProEnchantersOptions.craftables[profLocalizedName] then
			table.insert(dropdown_items, profLocalizedName)
		elseif ProEnchantersOptions["DebugLevel"] == 8 then
			print("Dropdown skipped " .. tostring(key))
		end
	end

	if ProEnchantersOptions["DebugLevel"] == 8 then
		print("Craft dropdown has " .. #dropdown_items .. " professions")
	end

	local craftwin_opts = {
		['name'] = 'craftwin',
		['parent'] = WorkOrderEnchantsFrame,
		['title'] = '',
		['items'] = dropdown_items, --{ "None", "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" },
		['defaultVal'] = dropdown_items[1],
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			for i, n in pairs(PEProfessionsOrder) do
				local key = PEProfessionsOrder[i]
				local profData = PEProfessionsCombined[key]
				local profLocalizedName = PEGetSkillName(profData.profSpellId)
                if profLocalizedName == dropdown_val then
					cmProf = profLocalizedName
                    currentProfShown = i
                end
		    end
			LoadCraftablesButtons()
			--local profupper = string.upper(cmProf)
			--profupper = string.gsub(profupper, "%s", "")
			local curProfName = PEProfessionsOrder[currentProfShown]
			local cachedamt = 0
			local noncachedamt = 0
			for n, id in pairs(PEProfessionsCombined[curProfName]["reagentIds"]) do
				local cachedcount, noncachedcount, cached, noncached = PEItemCache(id)
				cachedamt = cachedamt + cachedcount
				noncachedamt = noncachedamt + noncachedcount
			end
			--print("cached: " .. cachedamt .. ", noncached: " .. noncachedamt)
			--print("cmProf: " .. curProfName)

        end
	}

	local CraftWinDD = createDropdown(craftwin_opts)
	-- Don't forget to set your dropdown's points, we don't do this in the creation method for simplicities sake.
	CraftWinDD:SetPoint("LEFT", titleButton, "RIGHT", 0, 0)
	CraftWinDD:Hide()
	CraftWinDD.bg:SetSize(115, 20)

	-- Rebuilds the profession list in place; skill line names may not be loaded on first launch

	-- Rebuilds the menu entries from dropdown_items (the menu may have been built while it was empty)
	local function InitCraftDropdownMenu()
		LibDD:UIDropDownMenu_Initialize(CraftWinDD, function(self, level)
			for _, name in ipairs(dropdown_items) do
				local info = LibDD:UIDropDownMenu_CreateInfo()
				info.text = name
				info.value = name
				info.checked = (name == cmProf)
				info.func = function()
					LibDD:UIDropDownMenu_SetText(CraftWinDD, name)
					craftwin_opts.changeFunc(CraftWinDD, name)
				end
				LibDD:UIDropDownMenu_AddButton(info, level)
			end
		end)
	end

	-- Text-measuring helper (createDropdown's own measuring string is local to it)
	local ddMeasure = CraftWinDD:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	ddMeasure:Hide()

	-- Redoes the sizing and positioning that createDropdown only did once at creation
	local function ResizeCraftDropdown()
		local width = 0
		for _, item in ipairs(dropdown_items) do
			ddMeasure:SetText(item)
			local w = ddMeasure:GetStringWidth() + 20
			if w > width then
				width = w
			end
		end
		LibDD:UIDropDownMenu_SetWidth(CraftWinDD, width)

		-- Put the background back where createDropdown put it, with this dropdown's width
		CraftWinDD.bg:ClearAllPoints()
		CraftWinDD.bg:SetPoint("TOPLEFT", CraftWinDD, "TOPLEFT", 30, -3)
		CraftWinDD.bg:SetSize(115, 20)
		CraftWinDD.bg:Show()

		LibDD:UIDropDownMenu_SetText(CraftWinDD, cmProf or dropdown_items[1])
	end

	local function RefreshCraftDropdown()
		wipe(dropdown_items)
		local rebuilt = false
		for i = 1, #PEProfessionsOrder do
			local profData = PEProfessionsCombined[PEProfessionsOrder[i]]
			local name = profData and PEGetSkillName(profData.profSpellId)
			if name then
				-- craftables may have been built before this name resolved
				if not ProEnchantersOptions.craftables[name] and not rebuilt then
					ProEnchantersOptions.craftables = PECreateLocaleProfessionsTable()
					rebuilt = true
				end
				if ProEnchantersOptions.craftables[name] then
					table.insert(dropdown_items, name)
				end
			end
		end

		-- If the starting profession wasn't resolved at load, pick the first one now
		if (not cmProf or not ProEnchantersOptions.craftables[cmProf]) and dropdown_items[1] then
			cmProf = dropdown_items[1]
			currentProfShown = 1
		end

		if dropdown_items[1] then
			InitCraftDropdownMenu()
			ResizeCraftDropdown()
		end

		if ProEnchantersOptions["DebugLevel"] == 8 then
			print("Craft dropdown has " .. #dropdown_items .. " professions")
		end
	end

	-- Retry for a few seconds in case the data isn't ready yet
	local dropdownTries = 0
	local function TryRefreshCraftDropdown()
		RefreshCraftDropdown()
		dropdownTries = dropdownTries + 1
		if #dropdown_items < #PEProfessionsOrder and dropdownTries < 10 then
			C_Timer.After(1, TryRefreshCraftDropdown)
		end
	end
	TryRefreshCraftDropdown()

	-- Also refresh when the dropdown is shown, if it is still empty
	CraftWinDD:SetScript("OnShow", function()
		RefreshCraftDropdown()
	end)

	

	-- Crafting Mode CB
	local CraftingModeCB = CreateFrame("CheckButton", nil, WorkOrderEnchantsFrame, "ChatConfigCheckButtonTemplate")
	CraftingModeCB:SetPoint("TOPRIGHT", WorkOrderEnchantsFrame, "TOPRIGHT", -1, -4)
	CraftingModeCB:SetSize(20, 20) -- Set the size of the checkbox to 24x24 pixels
	CraftingModeCB:SetHitRectInsets(0, 0, 0, 0)
	CraftingModeCB:SetChecked(ProEnchantersOptions["CraftingMode"])
	CraftingModeCB:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Crafting Mode")
		GameTooltip:Show()
	end)
	CraftingModeCB:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Crafting Mode Cb Header
	local craftingModeHeader = WorkOrderEnchantsFrame:CreateFontString(nil, "OVERLAY")
	craftingModeHeader:SetFontObject(UIFontBasic)
	craftingModeHeader:SetPoint("RIGHT", CraftingModeCB, "LEFT", -1, 0)
	craftingModeHeader:SetText("CM")

	-- Button Scripts
	CraftingModeCB:SetScript("OnClick", function(self)
		ProEnchantersOptions["CraftingMode"] = self:GetChecked()
		if ProEnchantersOptions["CraftingMode"] then
			-- Hide Enchants Stuff
			local fEditBoxText = filterEditBox:GetText()
			cmfilterEditBox:SetText(fEditBoxText)
			filterEditBox:SetText("disabled for crafting mode")
			FilterEnchantButtons()
			filterEditBox.ClearFocus(filterEditBox)
			filterEditBox:Hide()
			clearButton:Hide()
			clearBg:Hide()
			filterEditBox:Hide()
			SortByDD:Hide()
			filterHeader:Hide()
			-- Update Title and Show Craftable Stuff
			if loadCheck == 1 then
				titleButton:SetText("Show") -- .. cmProf)
				local titlewidth = titleButton:GetTextWidth()
				titleButton:SetSize(titlewidth + 5, 25)
				titleButton:ClearAllPoints()
				titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, -1) -- Adjust position as needed
			else
				titleButton:SetText("Hide") -- .. cmProf)
				local titlewidth = titleButton:GetTextWidth()
				titleButton:SetSize(titlewidth + 5, 25)
				titleButton:ClearAllPoints()
				titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, -1) -- Adjust position as needed
			end
			
			CraftWinDD:ClearAllPoints()
			CraftWinDD:SetPoint("RIGHT", craftingModeHeader, "LEFT", 0, -2)
			--nextProfBtn:ClearAllPoints()
			--nextProfBtn:SetPoint("RIGHT", craftingModeHeader, "LEFT", -8, 0) -- Adjust position as needed
			--prevProfBtn:ClearAllPoints()
			--prevProfBtn:SetPoint("RIGHT", nextProfBtn, "LEFT", 0, 0) -- Adjust position as needed
			--nextProfBtn:Show()
			--prevProfBtn:Show()
			craftButton:Show()
			craftBg:Show()
			craftNumBox:Show()
			CraftWinDD:Show()
			cmclearButton:Show()
			cmclearBg:Show()
			cmfilterEditBox:Show()
			cmFilterHeader:Show()
			LoadCraftablesButtons()
			local currentProf = PEProfessionsOrder[currentProfShown]
			local cachedamt = 0
			local noncachedamt = 0
			for n, id in pairs(PEProfessionsCombined[currentProf]["reagentIds"]) do
				local cachedcount, noncachedcount, cached, noncached = PEItemCache(id)
				cachedamt = cachedamt + cachedcount
				noncachedamt = noncachedamt + noncachedcount
			end
			--print("cached: " .. cachedamt .. ", noncached: " .. noncachedamt)
			--print("cmProf: " .. currentProf)
			--print("Beta Crafting Mode Activated")
		else
			-- Show Enchants Stuff
			local cmEditBoxText = cmfilterEditBox:GetText()
			filterEditBox:SetText(cmEditBoxText)
			FilterEnchantButtons()
			filterEditBox.ClearFocus(filterEditBox)
			filterEditBox:Show()
			clearButton:Show()
			clearBg:Show()
			filterEditBox:Show()
			SortByDD:Show()
			filterHeader:Show()
			titleButton:SetText("Enchants")
			titleButton:SetSize(60, 25)  
			titleButton:ClearAllPoints()
			titleButton:SetPoint("BOTTOM", titleBg, "BOTTOM", 1, 0) -- Adjust position as needed
			-- Hide Craftables Stuff
			nextProfBtn:Hide()
			prevProfBtn:Hide()
			craftButton:Hide()
			craftBg:Hide()
			craftNumBox:Hide()
			CraftWinDD:Hide()
			cmclearButton:Hide()
			cmclearBg:Hide()
			cmfilterEditBox:Hide()
			cmFilterHeader:Hide()
			--craftingCountDownHeader:Hide()
			for b, craftableBtnInfo in pairs(craftablesButtons) do
				craftableBtnInfo.button:Hide()
				craftableBtnInfo.background:Hide()
				craftableBtnInfo.favbtn:Hide()
				craftableBtnInfo.favbg:Hide()
			end
			local cachedamt = 0
			local noncachedamt = 0
			for n, id in pairs(PEProfessionsCombined.Enchanting.reagentIds) do
				local cachedcount, noncachedcount, cached, noncached = PEItemCache(id)
				cachedamt = cachedamt + cachedcount
				noncachedamt = noncachedamt + noncachedcount
			end
			--print("cached: " .. cachedamt .. ", noncached: " .. noncachedamt)
			--print("cmProf: " .. "ENCHANTING")
		end
	end)
	nextProfBtn:SetScript("OnClick", function()
			if currentProfShown >= 1 and currentProfShown < profCount then
				currentProfShown = currentProfShown + 1
			else
				currentProfShown = 1
			end
			currentProf = PEProfessionsOrder[currentProfShown]
			for n, t in pairs(PEProfessionsCombined) do
				if currentProf == n then
					cmProf = PEGetSkillName(t.profSpellId)
				end
			end
			titleButton:SetText("CM - " .. cmProf)
			local titlewidth = titleButton:GetTextWidth()
			titleButton:SetSize(titlewidth + 5, 25)
			titleButton:ClearAllPoints()
			titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, 0) -- Adjust position as needed
			LoadCraftablesButtons()
	end)

	prevProfBtn:SetScript("OnClick", function()
			if currentProfShown > 1 and currentProfShown <= profCount then
				currentProfShown = currentProfShown - 1
			else
				currentProfShown = profCount
			end
			currentProf = PEProfessionsOrder[currentProfShown]
			for n, t in pairs(PEProfessionsCombined) do
				if currentProf == n then
					cmProf = PEGetSkillName(t.profSpellId)
				end
			end
			titleButton:SetText("CM - " .. cmProf)
			local titlewidth = titleButton:GetTextWidth()
			titleButton:SetSize(titlewidth + 5, 25)
			titleButton:ClearAllPoints()
			titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, 0) -- Adjust position as needed
			LoadCraftablesButtons()
	end)
	prevProfBtn:Hide()
	nextProfBtn:Hide()
	----------------------------------------------------------------------------------------------------------------
	
	titleButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			if ProEnchantersOptions["CraftingMode"] then
				mouseFocus = "crafttitleButton"
			else
				mouseFocus = "titleButton"
			end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	titleButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	titleButton:SetScript("OnClick", function()
		if ProEnchantersOptions["CraftingMode"] then
			if loadCheck == 1 then
				loadCheck = 0
				titleButton:SetText("Hide") -- .. cmProf)
				local titlewidth = titleButton:GetTextWidth()
				titleButton:SetSize(titlewidth + 5, 25)
				titleButton:ClearAllPoints()
				titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, -1) -- Adjust position as needed
			else
				loadCheck = 1
				titleButton:SetText("Show") -- .. cmProf)
				local titlewidth = titleButton:GetTextWidth()
				titleButton:SetSize(titlewidth + 5, 25)
				titleButton:ClearAllPoints()
				titleButton:SetPoint("LEFT", titleBg, "LEFT", 5, -1) -- Adjust position as needed
			end
			LoadCraftablesButtons()
		else
			ProEnchantersOptions["EnchantsFrameHidden"] = true -- remembered until ">" brings it back
			WorkOrderEnchantsFrame:Hide()
			ProEnchantersWorkOrderFrame.enchantsShowButton:Show()
		end
	end)

	RepositionEnchantsFrame(WorkOrderEnchantsFrame)
	return WorkOrderEnchantsFrame
end

-- Recipe sync for clients running the mainline UI engine (WoW Forever).
-- The Classic sync in the options frame reads the old craft window API
-- (CraftFrame, GetNumCrafts, GetCraftInfo), which does not exist there:
-- Enchanting opens in the modern Professions window instead. These helpers read
-- C_TradeSkillUI and match learned recipes to enchants by spell ID (a recipe ID
-- is the recipe's spell ID), so the result does not depend on localized names.
local ENCHANTING_SKILL_LINE_ID = 333

-- Whether C_TradeSkillUI currently holds the player's own Enchanting recipes.
-- It deliberately does not require ProfessionsFrame to be shown: a first version
-- did, and the sync still reported the window as closed on WoW Forever with it
-- open. The profession data itself is the reliable signal. Returns false plus a
-- short reason for the chat message; the reason is nil on clients without
-- C_TradeSkillUI, so Classic keeps its original message.
local function GetEnchantingProfessionState()
	if not (C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetAllRecipeIDs) then
		return false, nil
	end
	if (C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked())
		or (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild()) then
		return false, "another player's profession is open"
	end
	local professionInfo = C_TradeSkillUI.GetBaseProfessionInfo()
	if not professionInfo or professionInfo.professionID ~= ENCHANTING_SKILL_LINE_ID then
		return false, "open profession: " .. tostring(professionInfo and professionInfo.professionName)
	end
	local recipeIds = C_TradeSkillUI.GetAllRecipeIDs()
	if not recipeIds or #recipeIds == 0 then
		return false, "the recipe list is not loaded yet"
	end
	return true, nil
end

-- Learned recipe spell IDs as the open Professions window reports them
local function GetLearnedSpellIdsFromProfessions()
	local learnedSpellIds = {}
	for _, recipeId in ipairs(C_TradeSkillUI.GetAllRecipeIDs()) do
		local recipeInfo = C_TradeSkillUI.GetRecipeInfo(recipeId)
		if recipeInfo and recipeInfo.learned then
			learnedSpellIds[recipeId] = true
		end
	end
	return learnedSpellIds
end

-- Learned recipe spell IDs without any window. On the mainline engine a learned
-- recipe is a known spell: PEProbe found IsPlayerSpell giving exactly the
-- Professions window's "learned" answer for all 261 WoW Forever Enchanting
-- recipes (11 learned, 250 not).
local function GetLearnedSpellIdsFromSpellbook()
	local learnedSpellIds = {}
	for _, enchant in pairs(CombinedEnchants) do
		if enchant.spell_id and IsPlayerSpell(enchant.spell_id) then
			learnedSpellIds[enchant.spell_id] = true
		end
	end
	return learnedSpellIds
end

-- Can this client sync without the Professions window? (mainline engine only;
-- Classic keeps its craft window based sync)
local function CanSyncFromSpellbook()
	return WOW_PROJECT_ID == 18 and IsPlayerSpell ~= nil
end

-- Same result as the Classic sync: only the enchants the player has learned stay
-- visible, and ProEnchantersCharOptions.filters is rebuilt to match.
-- quiet skips the chat confirmation (automatic syncs).
local function ApplyLearnedEnchants(learnedSpellIds, quiet)
	for key in pairs(ProEnchantersCharOptions.filters) do
		ProEnchantersCharOptions.filters[key] = nil
	end

	local learnedCount = 0
	for enchKey, _ in pairs(EnchantsName) do
		local isLearned = learnedSpellIds[CombinedEnchants[enchKey].spell_id] == true
		ProEnchantersCharOptions.filters[enchKey] = isLearned
		local enchantButton = enchantButtons[enchKey]
		if enchantButton then
			if isLearned then
				enchantButton.button:Show()
				enchantButton.background:Show()
				enchantButton.inficon:Show()
				enchantButton.infbtn:Show()
			else
				enchantButton.button:Hide()
				enchantButton.background:Hide()
				enchantButton.favicon:Hide()
				enchantButton.inficon:Hide()
				enchantButton.infbtn:Hide()
			end
		end
		if isLearned then
			learnedCount = learnedCount + 1
		end
	end
	FilterEnchantButtons()
	UpdateCheckboxesBasedOnFilters()
	if not quiet then
		print("Sync Completed (" .. learnedCount .. " enchants learned)")
	end
end

-- Optional automatic sync (ProEnchantersCharOptions.AutoSyncRecipes, off by
-- default): on the mainline engine, after login and whenever a spell is learned,
-- the enchant list follows the learned recipes without opening any window.
-- It overwrites manual changes to the enchant list checkboxes, which is the
-- point of turning it on.
local autoSyncFrame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "LEARNED_SPELL_IN_SKILL_LINE", "NEW_RECIPE_LEARNED" }) do
	pcall(autoSyncFrame.RegisterEvent, autoSyncFrame, event)
end
autoSyncFrame:SetScript("OnEvent", function()
	if ProEnchantersCharOptions and ProEnchantersCharOptions["AutoSyncRecipes"] == true
		and CanSyncFromSpellbook() and FilterEnchantButtons then
		ApplyLearnedEnchants(GetLearnedSpellIdsFromSpellbook(), true)
	end
end)

-- ---------------------------------------------------------------------------
-- Settings window layout: a tab bar (General, Invites, Messages, Trades & Enchants) and one page per tab.
-- Purely visual. ProEnchantersCreateOptionsFrame builds every checkbox, box and button exactly as before;
-- this only moves them onto the tab pages and lines them up. No script or saved setting is touched.
-- ---------------------------------------------------------------------------
-- (no new file-level locals here: the main file is close to Lua's limit of 200)
function PELayoutSettingsWindow(ui)
	local PE_SETTINGS_WIDTH = 800
	local PE_SETTINGS_HEIGHT = 490
	local PE_SETTINGS_TABBAR = 30
	local PE_SETTINGS_BODY = PE_SETTINGS_HEIGHT - 25 - PE_SETTINGS_TABBAR - 25 -- title, tabs, bottom bar
	local PE_SETTINGS_COL = 24    -- left edge of the rows
	local PE_SETTINGS_INDENT = 28 -- row text starts here, checkboxes sit in front of it
	local PE_SETTINGS_TEXT_WIDTH = 775 - PE_SETTINGS_COL - PE_SETTINGS_INDENT - 40

	local frame, scrollFrame, scrollChild = ui.frame, ui.scrollFrame, ui.scrollChild

	-- Window: a little taller, with room for the tab bar under the title
	frame:SetSize(PE_SETTINGS_WIDTH, PE_SETTINGS_HEIGHT)
	ui.bgTexture:ClearAllPoints()
	ui.bgTexture:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25)
	ui.bgTexture:SetSize(PE_SETTINGS_WIDTH, PE_SETTINGS_HEIGHT - 25)
	scrollFrame:ClearAllPoints()
	scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25 - PE_SETTINGS_TABBAR)
	scrollFrame:SetSize(775, PE_SETTINGS_BODY)
	ui.scrollBg:ClearAllPoints()
	ui.scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25 - PE_SETTINGS_TABBAR)
	ui.scrollBg:SetSize(20, PE_SETTINGS_BODY)
	scrollChild:SetSize(775, PE_SETTINGS_BODY)

	-- Each tab: its rows, top to bottom.
	--   heading: a new section title   check: text with its checkbox   input: text with its box or dropdown
	--   block: something laid out on its own (bottom = the part the next row goes under)
	local tabs = {
		{
			name = "General",
			rows = {
				{ heading = "Working" },
				{ check = ui.WorkWhileClosed },
				{ check = ui.AlwaysNewestPopup },
				{ check = ui.UseTargetForWorkOrder },
				{ heading = "Windows and display" },
				{ check = ui.EscClose },
				{ check = ui.TooltipsEnable },
				{ check = ui.DisableContextMenu },
				{ check = ui.MinimapButtonEnable },
				{ check = ui.ChatTabEnable },
				{ heading = "Sounds" },
				{ check = ui.EnableSounds },
				{ block = ui.soundsButtonBg, x = PE_SETTINGS_INDENT },
			},
		},
		{
			name = "Invites",
			rows = {
				-- the existing orange "Channels to search..." title is this section's heading
				{ block = ui.ChannelsHeader, x = 0, sectionTitle = true, bottom = ui.SayYellChannels,
					bottomX = PE_SETTINGS_INDENT, extra = 27 },
				{ heading = "Inviting" },
				{ input = ui.maxPartySize },
				{ check = ui.BypassMPS },
				{ input = ui.DelayInvite },
				{ input = ui.DelayInviteMsg },
				{ check = ui.DelayWorkOrder },
				{ check = ui.TrimServerName },
				{ check = ui.PopUpWhispersOnly },
				{ input = ui.RaidIcon, extra = 10 },
				{ heading = "Triggers, filters and whispers" },
				{ block = ui.filtersButtonBg, x = PE_SETTINGS_INDENT },
				{ check = ui.DisableWhisperCommands },
				{ check = ui.EnableRecentWhisperedFilter },
				{ check = ui.EnableWhisperSpamWarning },
			},
		},
		{
			name = "Messages",
			rows = {
				{ heading = "Automatic messages" },
				{ block = ui.AutoMsgInstructions, x = 0, wrap = true },
				-- the six messages and the tip emote keep their own spacing; the block ends at "Tip Emote"
				{ block = ui.AutoInviteMsgEditBoxHeader, x = 0, bottom = ui.TipResponses, bottomX = 0, extra = 2 },
				{ block = ui.advertMacroBg, x = 0 },
				{ heading = "How messages are sent" },
				{ check = ui.WhisperWelcomeMsg },
				{ check = ui.NoWelcomeManualInvite },
				{ check = ui.AlwaysWhisperThanksMsg },
				{ check = ui.WhisperMats },
				{ check = ui.OneItemPerLine },
				{ check = ui.SimplifyTips },
			},
			button = ui.resetButton,
		},
		{
			name = "Trades & Enchants",
			rows = {
				{ heading = "Trade window" },
				{ check = ui.DisableTradeStuff },
				{ check = ui.AlwaysShowTradeBtns },
				{ heading = "Enchant list" },
				{ check = ui.AutoSyncRecipes },
				-- the enchant checkboxes are laid out in two columns under this text
				{ block = ui.enchantFilterHeader, x = 0, wrap = true, plainText = true },
			},
			button = ui.syncButton,
		},
	}

	-- Which tab each row belongs to
	local rootTab = {}
	for _, tab in ipairs(tabs) do
		for _, row in ipairs(tab.rows) do
			row.root = row.check or row.input or row.block
			if row.root then
				rootTab[row.root] = tab
			end
		end
	end

	-- Every control in the old list, sorted onto its tab by following its anchors back to its row
	local elements = {}
	for _, region in ipairs({ scrollChild:GetRegions() }) do elements[#elements + 1] = region end
	for _, child in ipairs({ scrollChild:GetChildren() }) do elements[#elements + 1] = child end

	local function tabOf(element)
		local current = element
		for _ = 1, 50 do
			if rootTab[current] then
				return rootTab[current]
			end
			if not current.GetNumPoints or current:GetNumPoints() == 0 then
				return nil
			end
			local _, relativeTo = current:GetPoint(1)
			if relativeTo == nil or relativeTo == scrollChild then
				return nil
			end
			current = relativeTo
		end
	end

	local checkboxOf = {} -- row text -> the checkbox anchored to its right
	for _, element in ipairs(elements) do
		local tab = tabOf(element)
		if tab then
			tab.elements = tab.elements or {}
			table.insert(tab.elements, element)
			if element.GetObjectType and element:GetObjectType() == "CheckButton" and element:GetNumPoints() > 0 then
				local point, relativeTo, relativePoint = element:GetPoint(1)
				if point == "LEFT" and relativePoint == "RIGHT" and relativeTo then
					checkboxOf[relativeTo] = element
				end
			end
		elseif ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 66 then
			print("Settings layout: a control has no tab and stays on every page")
		end
	end

	-- One page per tab
	for _, tab in ipairs(tabs) do
		local page = CreateFrame("Frame", nil, scrollChild)
		page:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
		page:SetSize(775, 1)
		page:Hide()
		tab.page = page
		for _, element in ipairs(tab.elements or {}) do
			element:SetParent(page)
		end
	end

	-- Section titles: orange text with a thin line under it across the page
	local PE_SETTINGS_LINE_WIDTH = 775 - PE_SETTINGS_COL - 34
	local function addDivider(page, title)
		local line = page:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(unpack(ButtonStandardAndThumb))
		line:SetSize(PE_SETTINGS_LINE_WIDTH, 1)
		line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
		return line
	end

	-- Lay out each tab's rows top to bottom
	for _, tab in ipairs(tabs) do
		local page = tab.page
		tab.parts = {}
		local previous -- { bottom = region, bottomX = x of that region in the column, extra = how far the row reaches below it }
		for index, row in ipairs(tab.rows) do
			local root, x, gap
			local titleExtra = 0
			if row.heading then
				titleExtra = 5 -- room for the line under the title
				root = page:CreateFontString(nil, "OVERLAY")
				root:SetFontObject(UIFontBasic)
				root:SetText(DARKORANGE .. row.heading .. ColorClose)
				table.insert(tab.parts, addDivider(page, root))
				x, gap = 0, 18
			elseif row.check then
				root, x, gap = row.check, PE_SETTINGS_INDENT, 10
			elseif row.input then
				root, x, gap = row.input, PE_SETTINGS_INDENT, 12
			else
				root, x, gap = row.block, row.x or 0, 12
			end
			if row.sectionTitle then
				gap = 18
				table.insert(tab.parts, addDivider(page, root)) -- the rows below it start under its channel list
			end
			table.insert(tab.parts, root)

			root:ClearAllPoints()
			if not previous then
				root:SetPoint("TOPLEFT", page, "TOPLEFT", PE_SETTINGS_COL + x, -12)
			else
				root:SetPoint("TOPLEFT", previous.bottom, "BOTTOMLEFT", x - previous.bottomX, -(previous.extra + gap))
			end

			if row.check then
				-- checkbox in front of the text, long text wraps instead of running off the window
				root:SetWidth(PE_SETTINGS_TEXT_WIDTH)
				root:SetJustifyH("LEFT")
				root:SetWordWrap(true)
				local checkbox = checkboxOf[root]
				if checkbox then
					checkbox:ClearAllPoints()
					checkbox:SetPoint("TOPRIGHT", root, "TOPLEFT", -4, 5)
				end
				previous = { bottom = root, bottomX = x, extra = 5 }
			elseif row.input then
				previous = { bottom = root, bottomX = x, extra = row.extra or 6 }
			else
				if row.wrap then
					root:SetWidth(775 - PE_SETTINGS_COL - 40 - x)
					root:SetJustifyH("LEFT")
					root:SetWordWrap(true)
				end
				if row.plainText then
					-- an orange sentence under an orange section title reads as two titles: make it plain help text
					local text = (root:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
					root:SetText(GREY .. text .. ColorClose)
				end
				if row.root == ui.ChannelsHeader then
					-- the channel names and their checkboxes, indented like the other rows
					ui.SayYellChannels:ClearAllPoints()
					ui.SayYellChannels:SetPoint("TOPLEFT", root, "BOTTOMLEFT", PE_SETTINGS_INDENT, -12)
				end
				previous = { bottom = row.bottom or root, bottomX = row.bottomX or x, extra = (row.extra or 0) + titleExtra }
			end
			if index == #tab.rows then
				tab.last = previous.bottom
			end
		end
	end

	-- Tab bar
	-- In BACKGROUND (above the page background, sublevel 1) and 1 pixel in from each side: the window border
	-- is drawn in the BORDER layer, so a full-width bar in BORDER or higher would cover its left and right edges.
	local tabBar = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	tabBar:SetColorTexture(unpack(TopBarColorOpaque))
	tabBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -25)
	tabBar:SetSize(PE_SETTINGS_WIDTH - 2, PE_SETTINGS_TABBAR)

	-- Contextual buttons in the bottom bar: Reset Msgs on Messages, Sync Recipes on Trades & Enchants
	for _, button in ipairs({ ui.resetButton, ui.syncButton }) do
		if button then
			button:ClearAllPoints()
			button:SetPoint("BOTTOMRIGHT", ui.closeBg, "BOTTOMRIGHT", -10, 0)
			button:Hide()
		end
	end

	-- Scroll height: from the top of the page to the lowest thing on it
	local function fitScroll(tab)
		local top = scrollChild:GetTop()
		if not top then return end
		local lowest
		for _, list in ipairs({ tab.elements or {}, tab.parts or {} }) do
			for _, element in ipairs(list) do
				local bottom = element.IsShown and element:IsShown() and element:GetBottom()
				if bottom and (not lowest or bottom < lowest) then
					lowest = bottom
				end
			end
		end
		if lowest then
			scrollChild:SetHeight(math.max(PE_SETTINGS_BODY, top - lowest + 20))
		end
	end

	local function selectTab(selected)
		for _, tab in ipairs(tabs) do
			local isSelected = tab == selected
			tab.page:SetShown(isSelected)
			if tab.button then
				tab.button:SetShown(isSelected)
			end
			local tabButton = tab.tabButton
			tabButton.bg:SetColorTexture(unpack(isSelected and SettingsWindowBackgroundOpaque or ButtonDisabled))
			tabButton.accent:SetShown(isSelected)
			tabButton:SetNormalFontObject(isSelected and "GameFontHighlight" or "GameFontDisable")
		end
		frame.peSettingsTab = selected
		scrollFrame:SetVerticalScroll(0)
		fitScroll(selected)
		C_Timer.After(0, function() fitScroll(selected) end) -- once the page has been drawn
	end

	for index, tab in ipairs(tabs) do
		local tabButton = CreateFrame("Button", nil, frame)
		tabButton:SetSize(160, PE_SETTINGS_TABBAR - 4)
		tabButton:SetPoint("BOTTOMLEFT", tabBar, "BOTTOMLEFT", 10 + (index - 1) * 164, 0)
		local bg = tabButton:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(tabButton)
		tabButton.bg = bg
		local accent = tabButton:CreateTexture(nil, "ARTWORK")
		accent:SetColorTexture(unpack(ButtonHighlight))
		accent:SetPoint("TOPLEFT", tabButton, "TOPLEFT", 0, 0)
		accent:SetPoint("TOPRIGHT", tabButton, "TOPRIGHT", 0, 0)
		accent:SetHeight(2)
		tabButton.accent = accent
		tabButton:SetText(tab.name)
		local text = tabButton:GetFontString()
		text:SetFont(peFontString, FontSize, "")
		tabButton:SetNormalFontObject("GameFontDisable")
		tabButton:SetHighlightFontObject("GameFontNormal")
		tabButton:SetScript("OnClick", function() selectTab(tab) end)
		tab.tabButton = tabButton
	end

	selectTab(tabs[1])
	-- each time the window opens: same tab as last time, scroll height measured again
	frame:HookScript("OnShow", function(self)
		selectTab(self.peSettingsTab or tabs[1])
	end)

	-- Back from a sub page (Sounds, Triggers and Filters, Whisper !Commands): open where that page was
	frame:HookScript("OnShow", function(self)
		local subPage = self.peReturnFrom
		if subPage then
			self.peReturnFrom = nil
			if subPage.peLeft and subPage.peTop then
				self:ClearAllPoints()
				self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", subPage.peLeft, subPage.peTop)
			end
		end
	end)
end

-- The Sounds, Triggers and Filters and Whisper !Commands windows open as pages of the settings window:
-- in the same place, with "Pro Enchanters Settings > ..." as the title and "< Back to Settings" instead of Close.
-- Their own Close buttons already went back to the settings window, so only the look changes.
PE_SETTINGS_SUBPAGE_NAMES = {
	ProEnchantersSoundsFrame = "Sounds",
	ProEnchantersTriggersFrame = "Triggers and Filters",
	ProEnchantersWhisperTriggersFrame = "Whisper !Commands",
	ProEnchantersIgnoredPlayersFrame = "Ignored Players",
	ProEnchantersColorsFrame = "Colors",
}

function PEPrepareSettingsSubPage(subPage)
	if subPage.peSettingsSubPage then return end
	subPage.peSettingsSubPage = true
	local pageName = PE_SETTINGS_SUBPAGE_NAMES[subPage:GetName() or ""]
	if pageName then
		for _, region in ipairs({ subPage:GetRegions() }) do
			if region.GetObjectType and region:GetObjectType() == "FontString" then
				local text = region:GetText()
				if type(text) == "string" and text:find("^Pro Enchanters ") then
					region:SetText("Pro Enchanters Settings  >  " .. pageName)
					break
				end
			end
		end
	end
	for _, child in ipairs({ subPage:GetChildren() }) do
		if child.GetObjectType and child:GetObjectType() == "Button" and child:GetText() == "Close" then
			child:SetText("< Back to Settings")
			child:SetWidth(130)
		end
	end
	-- remember where it was, so the settings window comes back in the same place
	subPage:HookScript("OnHide", function(self)
		self.peLeft, self.peTop = self:GetLeft(), self:GetTop()
	end)
end

function PEOpenSettingsSubPage(subPage)
	local optionsFrame = ProEnchantersOptionsFrame
	PEPrepareSettingsSubPage(subPage)
	local left, top = optionsFrame:GetLeft(), optionsFrame:GetTop()
	if left and top then
		subPage:ClearAllPoints()
		subPage:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
	optionsFrame.peReturnFrom = subPage
	subPage:Show()
	optionsFrame:Hide()
end

function ProEnchantersCreateOptionsFrame()
	local OptionsFrame = CreateFrame("Frame", "ProEnchantersOptionsFrame", UIParent, "BackdropTemplate")
	OptionsFrame:SetFrameStrata("FULLSCREEN")
	OptionsFrame:SetSize(800, 350) -- Adjust height as needed
	OptionsFrame:SetPoint("TOP", 0, -300)
	OptionsFrame:SetMovable(true)
	OptionsFrame:EnableMouse(true)
	OptionsFrame:RegisterForDrag("LeftButton")
	OptionsFrame:SetScript("OnDragStart", OptionsFrame.StartMoving)
	OptionsFrame:SetScript("OnDragStop", function()
		OptionsFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	OptionsFrame:SetBackdrop(backdrop)
	OptionsFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	OptionsFrame:Hide()

	-- Create a full background texture
	local bgTexture = OptionsFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(800, 325)
	bgTexture:SetPoint("TOP", OptionsFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = OptionsFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(800, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", OptionsFrame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader3 = OptionsFrame:CreateFontString(nil, "OVERLAY")
	titleHeader3:SetFontObject(UIFontBasic)
	titleHeader3:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader3:SetText("Pro Enchanters Settings")

	-- Scroll frame setup...
	local OptionsScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersOptionsScrollFrame", OptionsFrame,
		"UIPanelScrollFrameTemplate")
	OptionsScrollFrame:SetSize(775, 300)
	OptionsScrollFrame:SetPoint("TOP", titleBg, "BOTTOM", -12, 0)

	-- Create a scroll background
	local scrollBg = OptionsFrame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(20, 300)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", OptionsFrame, "TOPRIGHT", 0, -25)

	-- Access the Scroll Bar
	local scrollBar = OptionsScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetSize(800, 300) -- Adjust height based on the number of elements
	OptionsScrollFrame:SetScrollChild(ScrollChild)

	-- Scroll child items below

	-- Create a header for Work While Closed
	local WorkWhileClosedHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	WorkWhileClosedHeader:SetFontObject(UIFontBasic)
	WorkWhileClosedHeader:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", 30, -10)
	WorkWhileClosedHeader:SetText("Work while closed? (Auto invite, potential customer alerts, welcome msg's, etc)")

	-- Work While Closed Checkbox
	local WorkWhileClosedCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	WorkWhileClosedCb:SetPoint("LEFT", WorkWhileClosedHeader, "RIGHT", 10, 0)
	WorkWhileClosedCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	WorkWhileClosedCb:SetHitRectInsets(0, 0, 0, 0)
	WorkWhileClosedCb:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
	WorkWhileClosedCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["WorkWhileClosed"] = self:GetChecked()
		WorkWhileClosed = ProEnchantersCharOptions["WorkWhileClosed"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.WWCCheckbox then
			ProEnchantersWorkOrderFrame.WWCCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
	end)
	-- Store the checkbox in the settings frame for later reference
	ProEnchantersSettingsFrame = ProEnchantersSettingsFrame or {}
	ProEnchantersSettingsFrame.WorkWhileClosedCheckbox = WorkWhileClosedCb

	--if ProEnchantersOptions["AlwaysShowTradeButtons"] ~= false then
	-- Create a header for Work While Closed
	local AlwaysShowTradeBtnsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AlwaysShowTradeBtnsHeader:SetFontObject(UIFontBasic)
	AlwaysShowTradeBtnsHeader:SetPoint("TOPLEFT", WorkWhileClosedHeader, "BOTTOMLEFT", 0, -15)
	AlwaysShowTradeBtnsHeader:SetText("Show trade buttons even when WWC and the main window is closed?")

	-- Work While Closed Checkbox
	local AlwaysShowTradeBtnsCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	AlwaysShowTradeBtnsCb:SetPoint("LEFT", AlwaysShowTradeBtnsHeader, "RIGHT", 10, 0)
	AlwaysShowTradeBtnsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	AlwaysShowTradeBtnsCb:SetHitRectInsets(0, 0, 0, 0)
	AlwaysShowTradeBtnsCb:SetChecked(ProEnchantersOptions["AlwaysShowTradeButtons"])
	AlwaysShowTradeBtnsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AlwaysShowTradeButtons"] = self:GetChecked()
	end)


	-- ProEnchantersOptions["AlwaysNewestPopup"]
	local AlwaysNewestPopupHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AlwaysNewestPopupHeader:SetFontObject(UIFontBasic)
	AlwaysNewestPopupHeader:SetPoint("TOPLEFT", AlwaysShowTradeBtnsHeader, "BOTTOMLEFT", 0, -15)
	AlwaysNewestPopupHeader:SetText("Always force newest popup to show?")

	-- Work While Closed Checkbox
	local AlwaysNewestPopupCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	AlwaysNewestPopupCb:SetPoint("LEFT", AlwaysNewestPopupHeader, "RIGHT", 10, 0)
	AlwaysNewestPopupCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	AlwaysNewestPopupCb:SetHitRectInsets(0, 0, 0, 0)
	AlwaysNewestPopupCb:SetChecked(ProEnchantersOptions["AlwaysNewestPopup"])
	AlwaysNewestPopupCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AlwaysNewestPopup"] = self:GetChecked()
	end)

	-- Create a header for Work While Closed
	local EnableSoundsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	EnableSoundsHeader:SetFontObject(UIFontBasic)
	EnableSoundsHeader:SetPoint("TOPLEFT", AlwaysNewestPopupHeader, "BOTTOMLEFT", 0, -15)
	EnableSoundsHeader:SetText("Enable custom sound for when players join your party? (Volume tied to 'Master' channel)")

	-- Work While Closed Checkbox
	local EnableSoundsCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	EnableSoundsCb:SetPoint("LEFT", EnableSoundsHeader, "RIGHT", 10, 0)
	EnableSoundsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnableSoundsCb:SetHitRectInsets(0, 0, 0, 0)
	EnableSoundsCb:SetChecked(ProEnchantersOptions["EnableSounds"])
	EnableSoundsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["EnableSounds"] = self:GetChecked()
	end)

	local soundsButtonBg = ScrollChild:CreateTexture(nil, "BACKGROUND")
	soundsButtonBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	soundsButtonBg:SetSize(150, 25)                            -- Adjust size as needed
	soundsButtonBg:SetPoint("TOPLEFT", EnableSoundsCb, "TOPRIGHT", 10, 2)

	-- Create a Trigger and Filters for invites button
	local soundsButton = CreateFrame("Button", nil, ScrollChild)
	soundsButton:SetSize(150, 25)                                -- Adjust size as needed
	soundsButton:SetPoint("CENTER", soundsButtonBg, "CENTER", 0, 0) -- Adjust position as needed
	soundsButton:SetText("Click here to set sounds")
	local soundsButtonText = soundsButton:GetFontString()
	soundsButtonText:SetFont(peFontString, FontSize, "")
	soundsButton:SetNormalFontObject("GameFontHighlight")
	soundsButton:SetHighlightFontObject("GameFontNormal")
	soundsButton:SetScript("OnClick", function()
		PEOpenSettingsSubPage(ProEnchantersSoundsFrame)
	end)

	-- Create a header for Channel Searches for Customers
	local AutoInviteAllChannelsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AutoInviteAllChannelsHeader:SetFontObject(UIFontBasic)
	AutoInviteAllChannelsHeader:SetPoint("TOPLEFT", EnableSoundsHeader, "BOTTOMLEFT", 0, -15)
	AutoInviteAllChannelsHeader:SetText(DARKORANGE .. "Channels to search for potential customers" .. ColorClose)

	-- Create a header for SAY/YELL
	local SayYellChannelsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	SayYellChannelsHeader:SetFontObject(UIFontBasic)
	SayYellChannelsHeader:SetPoint("TOPLEFT", AutoInviteAllChannelsHeader, "TOPLEFT", 0, -15)
	SayYellChannelsHeader:SetText("Say and Yell")

	-- Create a header for Local City
	local LocalCityChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	LocalCityChannelHeader:SetFontObject(UIFontBasic)
	LocalCityChannelHeader:SetPoint("LEFT", SayYellChannelsHeader, "RIGHT", 15, 0)
	LocalCityChannelHeader:SetText("Current City")

	-- Create a header for Trade - City
	local TradeChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TradeChannelHeader:SetFontObject(UIFontBasic)
	TradeChannelHeader:SetPoint("LEFT", LocalCityChannelHeader, "RIGHT", 15, 0)
	TradeChannelHeader:SetText("Trade Chat")

	-- Create a header for LookingForGroup
	local LFGChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	LFGChannelHeader:SetFontObject(UIFontBasic)
	LFGChannelHeader:SetPoint("LEFT", TradeChannelHeader, "RIGHT", 15, 0)
	LFGChannelHeader:SetText("LFG Chat")

	-- Create a header for Local Defense
	local LocalDefenseChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	LocalDefenseChannelHeader:SetFontObject(UIFontBasic)
	LocalDefenseChannelHeader:SetPoint("LEFT", LFGChannelHeader, "RIGHT", 15, 0)
	LocalDefenseChannelHeader:SetText("Local City Defense")

	-- Create a header for World
	local LocalWorldChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	LocalWorldChannelHeader:SetFontObject(UIFontBasic)
	LocalWorldChannelHeader:SetPoint("LEFT", LocalDefenseChannelHeader, "RIGHT", 15, 0)
	LocalWorldChannelHeader:SetText("World")

	-- Create a header for Services
	local LocalServicesChannelHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	LocalServicesChannelHeader:SetFontObject(UIFontBasic)
	LocalServicesChannelHeader:SetPoint("LEFT", LocalWorldChannelHeader, "RIGHT", 15, 0)
	LocalServicesChannelHeader:SetText("Services")

	-- Checkboxes
	local SayYellChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	SayYellChannelCb:SetPoint("TOP", SayYellChannelsHeader, "TOP", 0, -15)
	SayYellChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	SayYellChannelCb:SetHitRectInsets(0, 0, 0, 0)
	SayYellChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["SayYell"])
	SayYellChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["SayYell"] = self:GetChecked()
	end)

	local LocalCityChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	LocalCityChannelCb:SetPoint("TOP", LocalCityChannelHeader, "TOP", 0, -15)
	LocalCityChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	LocalCityChannelCb:SetHitRectInsets(0, 0, 0, 0)
	LocalCityChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["LocalCity"])
	LocalCityChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["LocalCity"] = self:GetChecked()
	end)

	local TradeChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	TradeChannelCb:SetPoint("TOP", TradeChannelHeader, "TOP", 0, -15)
	TradeChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	TradeChannelCb:SetHitRectInsets(0, 0, 0, 0)
	TradeChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["TradeChannel"])
	TradeChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["TradeChannel"] = self:GetChecked()
	end)

	local LFGChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	LFGChannelCb:SetPoint("TOP", LFGChannelHeader, "TOP", 0, -15)
	LFGChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	LFGChannelCb:SetHitRectInsets(0, 0, 0, 0)
	LFGChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["LFGChannel"])
	LFGChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["LFGChannel"] = self:GetChecked()
	end)

	local LocalDefenseChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	LocalDefenseChannelCb:SetPoint("TOP", LocalDefenseChannelHeader, "TOP", 0, -15)
	LocalDefenseChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	LocalDefenseChannelCb:SetHitRectInsets(0, 0, 0, 0)
	LocalDefenseChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["LocalDefense"])
	LocalDefenseChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["LocalDefense"] = self:GetChecked()
	end)

	local LocalWorldChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	LocalWorldChannelCb:SetPoint("TOP", LocalWorldChannelHeader, "TOP", 0, -15)
	LocalWorldChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	LocalWorldChannelCb:SetHitRectInsets(0, 0, 0, 0)
	LocalWorldChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["World"])
	LocalWorldChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["World"] = self:GetChecked()
	end)

	local LocalServicesChannelCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	LocalServicesChannelCb:SetPoint("TOP", LocalServicesChannelHeader, "TOP", 0, -15)
	LocalServicesChannelCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	LocalServicesChannelCb:SetHitRectInsets(0, 0, 0, 0)
	LocalServicesChannelCb:SetChecked(ProEnchantersOptions["AllChannels"]["Services"])
	LocalServicesChannelCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AllChannels"]["Services"] = self:GetChecked()
	end)


	local maxPartySizeHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	maxPartySizeHeader:SetFontObject(UIFontBasic)
	maxPartySizeHeader:SetPoint("TOPLEFT", SayYellChannelsHeader, "TOPLEFT", 0, -50)
	maxPartySizeHeader:SetText("Party size limit to temporarily stop add-on invites?")

	local maxPartySizeEditBoxBg = ScrollChild:CreateTexture(nil, "OVERLAY")
	maxPartySizeEditBoxBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	maxPartySizeEditBoxBg:SetSize(35, 25)                                 -- Adjust size as needed
	maxPartySizeEditBoxBg:SetPoint("LEFT", maxPartySizeHeader, "RIGHT", 10, 0)

	local maxPartySizeEditBox = CreateFrame("EditBox", nil, ScrollChild)
	maxPartySizeEditBox:SetSize(35, 20)
	maxPartySizeEditBox:SetPoint("LEFT", maxPartySizeHeader, "RIGHT", 14, 0)
	maxPartySizeEditBox:SetAutoFocus(false)
	maxPartySizeEditBox:SetNumeric(true)
	maxPartySizeEditBox:SetMaxLetters(4)
	maxPartySizeEditBox:SetMultiLine(false)
	maxPartySizeEditBox:EnableMouse(true)
	maxPartySizeEditBox:EnableKeyboard(true)
	maxPartySizeEditBox:SetFontObject("GameFontHighlight")
	maxPartySizeEditBox:SetFont(peFontString, FontSize, "")
	maxPartySizeEditBox:SetText(tostring(ProEnchantersOptions["MaxPartySize"]))
	maxPartySizeEditBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	maxPartySizeEditBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	maxPartySizeEditBox:SetScript("OnTextChanged", function()
		local newMaxSize = tonumber(maxPartySizeEditBox:GetText())
		if newMaxSize == nil then
			newMaxSize = 1
		elseif newMaxSize > 40 then
			newMaxSize = 40
		elseif newMaxSize < 0 then
			newMaxSize = 1
		end
		ProEnchantersOptions["MaxPartySize"] = newMaxSize
	end)

	-- 
	local BypassMPSHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	BypassMPSHeader:SetFontObject(UIFontBasic)
	BypassMPSHeader:SetPoint("TOPLEFT", maxPartySizeHeader, "TOPLEFT", 0, -30)
	BypassMPSHeader:SetText("Whispered invite commands bypass the max party size setting? (Still maxes out at 40 max raid hard limit)")

	-- Auto Invite Checkbox
	local BypassMPSCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	BypassMPSCb:SetPoint("LEFT", BypassMPSHeader, "RIGHT", 10, 0)
	BypassMPSCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	BypassMPSCb:SetHitRectInsets(0, 0, 0, 0)
	BypassMPSCb:SetChecked(ProEnchantersOptions["BypassMaxPartySize"])
	BypassMPSCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["BypassMaxPartySize"] = self:GetChecked()
	end)

	local DelayInviteHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DelayInviteHeader:SetFontObject(UIFontBasic)
	DelayInviteHeader:SetPoint("TOPLEFT", BypassMPSHeader, "TOPLEFT", 0, -30)
	DelayInviteHeader:SetText("Time delay before sending invites? (9.999 second max, enter in milliseconds, 1000 is 1 second)")

	local DelayInviteEditBoxBg = ScrollChild:CreateTexture(nil, "OVERLAY")
	DelayInviteEditBoxBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	DelayInviteEditBoxBg:SetSize(35, 25)                                 -- Adjust size as needed
	DelayInviteEditBoxBg:SetPoint("LEFT", DelayInviteHeader, "RIGHT", 10, 0)

	local DelayInviteEditBox = CreateFrame("EditBox", nil, ScrollChild)
	DelayInviteEditBox:SetSize(35, 20)
	DelayInviteEditBox:SetPoint("LEFT", DelayInviteHeader, "RIGHT", 14, 0)
	DelayInviteEditBox:SetAutoFocus(false)
	DelayInviteEditBox:SetNumeric(true)
	DelayInviteEditBox:SetMaxLetters(4)
	DelayInviteEditBox:SetMultiLine(false)
	DelayInviteEditBox:EnableMouse(true)
	DelayInviteEditBox:EnableKeyboard(true)
	DelayInviteEditBox:SetFontObject("GameFontHighlight")
	DelayInviteEditBox:SetFont(peFontString, FontSize, "")
	DelayInviteEditBox:SetText(tostring(ProEnchantersOptions["DelayInviteTime"] * 1000))
	DelayInviteEditBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	DelayInviteEditBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	DelayInviteEditBox:SetScript("OnTextChanged", function()
		local newTime = tonumber(DelayInviteEditBox:GetText())
		if newTime == nil then
			newTime = 0
		elseif newTime > 9999 then
			newTime = 9999
		elseif newTime < 0 then
			newTime = 0
		end
		local convertednewTime = newTime / 1000
		ProEnchantersOptions["DelayInviteTime"] = convertednewTime
	end)

	local DelayInviteMsgHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DelayInviteMsgHeader:SetFontObject(UIFontBasic)
	DelayInviteMsgHeader:SetPoint("TOPLEFT", DelayInviteHeader, "TOPLEFT", 0, -30)
	DelayInviteMsgHeader:SetText("Delay AFTER invite sent before a follow up message is sent?")

	local DelayInviteMsgEditBoxBg = ScrollChild:CreateTexture(nil, "OVERLAY")
	DelayInviteMsgEditBoxBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	DelayInviteMsgEditBoxBg:SetSize(35, 25)                                 -- Adjust size as needed
	DelayInviteMsgEditBoxBg:SetPoint("LEFT", DelayInviteMsgHeader, "RIGHT", 10, 0)

	local DelayInviteMsgEditBox = CreateFrame("EditBox", nil, ScrollChild)
	DelayInviteMsgEditBox:SetSize(35, 20)
	DelayInviteMsgEditBox:SetPoint("LEFT", DelayInviteMsgHeader, "RIGHT", 14, 0)
	DelayInviteMsgEditBox:SetAutoFocus(false)
	DelayInviteMsgEditBox:SetNumeric(true)
	DelayInviteMsgEditBox:SetMaxLetters(4)
	DelayInviteMsgEditBox:SetMultiLine(false)
	DelayInviteMsgEditBox:EnableMouse(true)
	DelayInviteMsgEditBox:EnableKeyboard(true)
	DelayInviteMsgEditBox:SetFontObject("GameFontHighlight")
	DelayInviteMsgEditBox:SetFont(peFontString, FontSize, "")
	DelayInviteMsgEditBox:SetText(tostring(ProEnchantersOptions["DelayInviteMsgTime"] * 1000))
	DelayInviteMsgEditBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	DelayInviteMsgEditBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	DelayInviteMsgEditBox:SetScript("OnTextChanged", function()
		local newTime = tonumber(DelayInviteMsgEditBox:GetText())
		if newTime == nil then
			newTime = 0
		elseif newTime > 9999 then
			newTime = 9999
		elseif newTime < 0 then
			newTime = 0
		end
		local convertednewTime = newTime / 1000
		ProEnchantersOptions["DelayInviteMsgTime"] = convertednewTime
	end)

	-- Create a header for AutoInviteAllChannels
	local DelayWorkOrderHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DelayWorkOrderHeader:SetFontObject(UIFontBasic)
	DelayWorkOrderHeader:SetPoint("TOPLEFT", DelayInviteMsgHeader, "TOPLEFT", 0, -30)
	DelayWorkOrderHeader:SetText("Delay work order creation on non-addon invited players?")

	-- Auto Invite Checkbox
	local DelayWorkOrderCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	DelayWorkOrderCb:SetPoint("LEFT", DelayWorkOrderHeader, "RIGHT", 10, 0)
	DelayWorkOrderCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	DelayWorkOrderCb:SetHitRectInsets(0, 0, 0, 0)
	DelayWorkOrderCb:SetChecked(ProEnchantersOptions["DelayWorkorder"])
	DelayWorkOrderCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["DelayWorkOrder"] = self:GetChecked()
	end)

	-- Create a header for AutoInviteAllChannels
	local DisableContextMenuHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DisableContextMenuHeader:SetFontObject(UIFontBasic)
	DisableContextMenuHeader:SetPoint("TOPLEFT", DelayWorkOrderHeader, "TOPLEFT", 0, -30)
	DisableContextMenuHeader:SetText("Disable right click context menu?")

	-- Auto Invite Checkbox
	local DisableContextMenuCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	DisableContextMenuCb:SetPoint("LEFT", DisableContextMenuHeader, "RIGHT", 10, 0)
	DisableContextMenuCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	DisableContextMenuCb:SetHitRectInsets(0, 0, 0, 0)
	DisableContextMenuCb:SetChecked(ProEnchantersOptions["DisableContextMenu"])
	DisableContextMenuCb:SetScript("OnClick", function(self)
		if ProEnchantersOptions["DisableContextMenu"] == true then 
			print("Context menus loaded")
			ProEnchantersOptions["DisableContextMenu"] = self:GetChecked()
			addProEnchantersContextMenus()
		else
			print("Reload the UI to remove the context menu")
			ProEnchantersOptions["DisableContextMenu"] = self:GetChecked()
		end
	end)

	-- Enable warnings for whisper spam header
	local EnableWhisperSpamWarningHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	EnableWhisperSpamWarningHeader:SetFontObject(UIFontBasic)
	EnableWhisperSpamWarningHeader:SetPoint("TOPLEFT", DisableContextMenuHeader, "TOPLEFT", 0, -30)
	EnableWhisperSpamWarningHeader:SetText("Enable warning message for potential whisper spam? (60 whispers per 5 minutes triggers this)")

	-- Enable warnings for whisper spam CB
	local EnableWhisperSpamWarningCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	EnableWhisperSpamWarningCb:SetPoint("LEFT", EnableWhisperSpamWarningHeader, "RIGHT", 10, 0)
	EnableWhisperSpamWarningCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnableWhisperSpamWarningCb:SetHitRectInsets(0, 0, 0, 0)
	EnableWhisperSpamWarningCb:SetChecked(ProEnchantersOptions["whispercountwarn"])
	EnableWhisperSpamWarningCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["whispercountwarn"] = self:GetChecked()
	end)

	-- Enable recently whispered filter header
	local EnableRecentWhisperedFilterHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	EnableRecentWhisperedFilterHeader:SetFontObject(UIFontBasic)
	EnableRecentWhisperedFilterHeader:SetPoint("TOPLEFT", EnableWhisperSpamWarningHeader, "TOPLEFT", 0, -30)
	EnableRecentWhisperedFilterHeader:SetText("Enable 3 minute delay between whispering the same potential customer for invites? (This does not stop the invite, only the whisper)")

	-- Enable warnings for whisper spam CB
	local EnableRecentWhisperedFilterCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	EnableRecentWhisperedFilterCb:SetPoint("LEFT", EnableRecentWhisperedFilterHeader, "RIGHT", 10, 0)
	EnableRecentWhisperedFilterCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnableRecentWhisperedFilterCb:SetHitRectInsets(0, 0, 0, 0)
	EnableRecentWhisperedFilterCb:SetChecked(ProEnchantersOptions["recentwhisperscheck"])
	EnableRecentWhisperedFilterCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["recentwhisperscheck"] = self:GetChecked()
	end)

	-- Create a header for trim server name
	local TrimServerNameHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TrimServerNameHeader:SetFontObject(UIFontBasic)
	TrimServerNameHeader:SetPoint("TOPLEFT", EnableRecentWhisperedFilterHeader, "TOPLEFT", 0, -30)
	TrimServerNameHeader:SetText("Trim server name when sending invites? (If invites are failing try this)")

	-- trim server name Checkbox
	local TrimServerNameCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	TrimServerNameCb:SetPoint("LEFT", TrimServerNameHeader, "RIGHT", 10, 0)
	TrimServerNameCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	TrimServerNameCb:SetHitRectInsets(0, 0, 0, 0)
	TrimServerNameCb:SetChecked(ProEnchantersCharOptions["TrimServerName"])
	TrimServerNameCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["TrimServerName"] = self:GetChecked()
	end)

	-- Create a header for using the current target as the work order customer
	local UseTargetForWorkOrderHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	UseTargetForWorkOrderHeader:SetFontObject(UIFontBasic)
	UseTargetForWorkOrderHeader:SetPoint("TOPLEFT", TrimServerNameHeader, "TOPLEFT", 0, -30)
	UseTargetForWorkOrderHeader:SetText("Use your current target when creating a work order with an empty customer name?")

	-- Use target for work order Checkbox
	local UseTargetForWorkOrderCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	UseTargetForWorkOrderCb:SetPoint("LEFT", UseTargetForWorkOrderHeader, "RIGHT", 10, 0)
	UseTargetForWorkOrderCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	UseTargetForWorkOrderCb:SetHitRectInsets(0, 0, 0, 0)
	UseTargetForWorkOrderCb:SetChecked(ProEnchantersOptions["UseTargetForWorkOrder"])
	UseTargetForWorkOrderCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["UseTargetForWorkOrder"] = self:GetChecked()
	end)

	-- Create a header for Whisper forced for mats
	local WhisperMatsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	WhisperMatsHeader:SetFontObject(UIFontBasic)
	WhisperMatsHeader:SetPoint("TOPLEFT", UseTargetForWorkOrderHeader, "TOPLEFT", 0, -30)
	WhisperMatsHeader:SetText("Always whisper the players mats and requested enchants instead of party chat?")

	local WhisperMatsCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	WhisperMatsCb:SetPoint("LEFT", WhisperMatsHeader, "RIGHT", 10, 0)
	WhisperMatsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	WhisperMatsCb:SetHitRectInsets(0, 0, 0, 0)
	WhisperMatsCb:SetChecked(ProEnchantersOptions["WhisperMats"])
	WhisperMatsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["WhisperMats"] = self:GetChecked()
	end)

	-- Create a header for listing each mat/enchant on its own chat line
	local OneItemPerLineHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	OneItemPerLineHeader:SetFontObject(UIFontBasic)
	OneItemPerLineHeader:SetPoint("TOPLEFT", WhisperMatsHeader, "TOPLEFT", 0, -30)
	OneItemPerLineHeader:SetText("List each mat / enchant on its own chat line when announcing lists?")

	local OneItemPerLineCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	OneItemPerLineCb:SetPoint("LEFT", OneItemPerLineHeader, "RIGHT", 10, 0)
	OneItemPerLineCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	OneItemPerLineCb:SetHitRectInsets(0, 0, 0, 0)
	OneItemPerLineCb:SetChecked(ProEnchantersOptions["OneItemPerLine"])
	OneItemPerLineCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["OneItemPerLine"] = self:GetChecked()
	end)

	-- Escape closes main window toggle
	local EscCloseHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	EscCloseHeader:SetFontObject(UIFontBasic)
	EscCloseHeader:SetPoint("TOPLEFT", OneItemPerLineHeader, "TOPLEFT", 0, -30)
	EscCloseHeader:SetText("Close main window on Escape press?")


	local EscCloseCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	EscCloseCb:SetPoint("LEFT", EscCloseHeader, "RIGHT", 10, 0)
	EscCloseCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EscCloseCb:SetHitRectInsets(0, 0, 0, 0)
	EscCloseCb:SetChecked(ProEnchantersOptions["CloseOnEscape"])
	EscCloseCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["CloseOnEscape"] = self:GetChecked()
		-- Add or Remove from the UISpecialFrames table
		if ProEnchantersOptions["CloseOnEscape"] == true then
			tinsert(UISpecialFrames, "ProEnchantersWorkOrderFrame")
		elseif ProEnchantersOptions["CloseOnEscape"] == false then
			for i, v in ipairs(UISpecialFrames) do
				if v == "ProEnchantersWorkOrderFrame" then
					table.remove(UISpecialFrames, i)
					break
				end
			end
		end
	end)

	-- Create a header for the automatic recipe sync (mainline engine only)
	local AutoSyncRecipesHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AutoSyncRecipesHeader:SetFontObject(UIFontBasic)
	AutoSyncRecipesHeader:SetPoint("TOPLEFT", EscCloseHeader, "TOPLEFT", 0, -30)
	AutoSyncRecipesHeader:SetText("Automatically sync the enchant list to your learned recipes? (WoW Forever, no window needed)")

	local AutoSyncRecipesCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	AutoSyncRecipesCb:SetPoint("LEFT", AutoSyncRecipesHeader, "RIGHT", 10, 0)
	AutoSyncRecipesCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	AutoSyncRecipesCb:SetHitRectInsets(0, 0, 0, 0)
	AutoSyncRecipesCb:SetChecked(ProEnchantersCharOptions["AutoSyncRecipes"])
	AutoSyncRecipesCb:SetScript("OnClick", function(self)
		ProEnchantersCharOptions["AutoSyncRecipes"] = self:GetChecked()
		if self:GetChecked() and CanSyncFromSpellbook() then
			ApplyLearnedEnchants(GetLearnedSpellIdsFromSpellbook())
		end
	end)

	-- Create a header for Minimap toggle
	local MinimapButtonEnableHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	MinimapButtonEnableHeader:SetFontObject(UIFontBasic)
	MinimapButtonEnableHeader:SetPoint("TOPLEFT", AutoSyncRecipesHeader, "TOPLEFT", 0, -30)
	MinimapButtonEnableHeader:SetText("Hide Minimap Button?")

	local MinimapButtonEnableCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	MinimapButtonEnableCb:SetPoint("LEFT", MinimapButtonEnableHeader, "RIGHT", 10, 0)
	MinimapButtonEnableCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	MinimapButtonEnableCb:SetHitRectInsets(0, 0, 0, 0)
	MinimapButtonEnableCb:SetChecked(addon.db.profile.minimap.hide)
	MinimapButtonEnableCb:SetScript("OnClick", function(self)
		addon.db.profile.minimap.hide = self:GetChecked()
		if addon.db.profile.minimap.hide == true then
			icon:Hide("ProEnchanters")
		else
			icon:Show("ProEnchanters")
		end
	end)

	ProEnchantersSettingsFrame = ProEnchantersSettingsFrame or {}
	ProEnchantersSettingsFrame.ShowMinimapButton = MinimapButtonEnableCb

	-- Create a header for the ProEnchanters chat tab (see ChatTab.lua)
	local ChatTabEnableHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	ChatTabEnableHeader:SetFontObject(UIFontBasic)
	ChatTabEnableHeader:SetPoint("TOPLEFT", MinimapButtonEnableHeader, "TOPLEFT", 0, -30)
	ChatTabEnableHeader:SetText("Show ProEnchanters messages in their own chat tab? (flashes on new messages, keeps history)")

	local ChatTabEnableCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	ChatTabEnableCb:SetPoint("LEFT", ChatTabEnableHeader, "RIGHT", 10, 0)
	ChatTabEnableCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	ChatTabEnableCb:SetHitRectInsets(0, 0, 0, 0)
	ChatTabEnableCb:SetChecked(ProEnchantersCharOptions["UseChatTab"])
	ChatTabEnableCb:SetScript("OnClick", function(self)
		if PEChatTabSetEnabled then
			PEChatTabSetEnabled(self:GetChecked())
		end
	end)

	-- Create a header for Tooltips
	local TooltipsEnableHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TooltipsEnableHeader:SetFontObject(UIFontBasic)
	TooltipsEnableHeader:SetPoint("TOPLEFT", ChatTabEnableHeader, "TOPLEFT", 0, -30)
	TooltipsEnableHeader:SetText("Enable tooltips?")

	local TooltipsEnableCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	TooltipsEnableCb:SetPoint("LEFT", TooltipsEnableHeader, "RIGHT", 10, 0)
	TooltipsEnableCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	TooltipsEnableCb:SetHitRectInsets(0, 0, 0, 0)
	TooltipsEnableCb:SetChecked(ProEnchantersOptions["EnableTooltips"])
	TooltipsEnableCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["EnableTooltips"] = self:GetChecked()
	end)


	local filtersButtonBg = ScrollChild:CreateTexture(nil, "BACKGROUND")
	filtersButtonBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	filtersButtonBg:SetSize(270, 24)                            -- Adjust size as needed
	filtersButtonBg:SetPoint("TOPLEFT", TooltipsEnableHeader, "TOPLEFT", -4, -25)

	-- Create a Trigger and Filters for invites button
	local filtersButton2 = CreateFrame("Button", nil, ScrollChild)
	filtersButton2:SetSize(270, 25)                                 -- Adjust size as needed
	filtersButton2:SetPoint("CENTER", filtersButtonBg, "CENTER", 0, 0) -- Adjust position as needed
	filtersButton2:SetText("Click here to set triggered words and filtered words")
	local filtersButtonText2 = filtersButton2:GetFontString()
	filtersButtonText2:SetFont(peFontString, FontSize, "")
	filtersButton2:SetNormalFontObject("GameFontHighlight")
	filtersButton2:SetHighlightFontObject("GameFontNormal")
	filtersButton2:SetScript("OnClick", function()
		PEOpenSettingsSubPage(ProEnchantersTriggersFrame)
	end)

	local whisperTriggersBg = ScrollChild:CreateTexture(nil, "BACKGROUND")
	whisperTriggersBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	whisperTriggersBg:SetSize(250, 24)                            -- Adjust size as needed
	whisperTriggersBg:SetPoint("TOPLEFT", filtersButtonBg, "TOPRIGHT", 15, 0)

	-- Create a Trigger and Filters for invites button
	local whisperTriggersButton = CreateFrame("Button", nil, ScrollChild)
	whisperTriggersButton:SetSize(250, 25)                                   -- Adjust size as needed
	whisperTriggersButton:SetPoint("CENTER", whisperTriggersBg, "CENTER", 0, 0) -- Adjust position as needed
	whisperTriggersButton:SetText("Click here to set custom whisper !commands")
	local whisperTriggersButtonText = whisperTriggersButton:GetFontString()
	whisperTriggersButtonText:SetFont(peFontString, FontSize, "")
	whisperTriggersButton:SetNormalFontObject("GameFontHighlight")
	whisperTriggersButton:SetHighlightFontObject("GameFontNormal")
	whisperTriggersButton:SetScript("OnClick", function()
		PEOpenSettingsSubPage(ProEnchantersWhisperTriggersFrame)
	end)

	local ignoredPlayersBg = ScrollChild:CreateTexture(nil, "BACKGROUND")
	ignoredPlayersBg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	ignoredPlayersBg:SetSize(120, 24)                            -- Adjust size as needed
	ignoredPlayersBg:SetPoint("TOPLEFT", whisperTriggersBg, "TOPRIGHT", 15, 0)

	-- Ignored Players button
	local ignoredPlayersButton = CreateFrame("Button", nil, ScrollChild)
	ignoredPlayersButton:SetSize(120, 25)                                   -- Adjust size as needed
	ignoredPlayersButton:SetPoint("CENTER", ignoredPlayersBg, "CENTER", 0, 0) -- Adjust position as needed
	ignoredPlayersButton:SetText("Ignored Players")
	local ignoredPlayersButtonText = ignoredPlayersButton:GetFontString()
	ignoredPlayersButtonText:SetFont(peFontString, FontSize, "")
	ignoredPlayersButton:SetNormalFontObject("GameFontHighlight")
	ignoredPlayersButton:SetHighlightFontObject("GameFontNormal")
	ignoredPlayersButton:SetScript("OnClick", function()
		PEOpenSettingsSubPage(ProEnchantersIgnoredPlayersFrame)
	end)

	-- Create a header for Disable !commands
	local DisableWhisperCommandsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DisableWhisperCommandsHeader:SetFontObject(UIFontBasic)
	DisableWhisperCommandsHeader:SetPoint("TOPLEFT", filtersButtonBg, "BOTTOMLEFT", 4, -10)
	DisableWhisperCommandsHeader:SetText("Disable whisper !commands? (Stops any commands that start with a !)")

	-- Auto Invite Checkbox
	local DisableWhisperCommandsCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	DisableWhisperCommandsCb:SetPoint("LEFT", DisableWhisperCommandsHeader, "RIGHT", 10, 0)
	DisableWhisperCommandsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	DisableWhisperCommandsCb:SetHitRectInsets(0, 0, 0, 0)
	DisableWhisperCommandsCb:SetChecked(ProEnchantersOptions["DisableWhisperCommands"])
	DisableWhisperCommandsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["DisableWhisperCommands"] = self:GetChecked()
	end)

	-- Create a header for forced whisper of party welcome msg
	local WhisperWelcomeMsgHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	WhisperWelcomeMsgHeader:SetFontObject(UIFontBasic)
	WhisperWelcomeMsgHeader:SetPoint("TOPLEFT", DisableWhisperCommandsHeader, "TOPLEFT", 0, -30)
	WhisperWelcomeMsgHeader:SetText("Send the Party Welcome Msg in a whisper instead of party/raid chat?")

	-- forced whisper of party welcome msg checkbox
	local WhisperWelcomeMsgCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	WhisperWelcomeMsgCb:SetPoint("LEFT", WhisperWelcomeMsgHeader, "RIGHT", 10, 0)
	WhisperWelcomeMsgCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	WhisperWelcomeMsgCb:SetHitRectInsets(0, 0, 0, 0)
	WhisperWelcomeMsgCb:SetChecked(ProEnchantersOptions["WhisperWelcomeMsg"])
	WhisperWelcomeMsgCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["WhisperWelcomeMsg"] = self:GetChecked()
	end)

	-- Create a header for no welcome msg to manually invited players
	local NoWelcomeManualInviteHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	NoWelcomeManualInviteHeader:SetFontObject(UIFontBasic)
	NoWelcomeManualInviteHeader:SetPoint("TOPLEFT", WhisperWelcomeMsgHeader, "TOPLEFT", 0, -30)
	NoWelcomeManualInviteHeader:SetText("Do not send a message when a player is manually invited?")

	-- 
	local NoWelcomeManualInviteCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	NoWelcomeManualInviteCb:SetPoint("LEFT", NoWelcomeManualInviteHeader, "RIGHT", 10, 0)
	NoWelcomeManualInviteCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	NoWelcomeManualInviteCb:SetHitRectInsets(0, 0, 0, 0)
	NoWelcomeManualInviteCb:SetChecked(ProEnchantersOptions["NoWelcomeManualInvites"])
	NoWelcomeManualInviteCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["NoWelcomeManualInvites"] = self:GetChecked()
	end)

	-- Create a header for Whisper Only on Invite Pop up - ProEnchantersOptions["PopUpWhispersOnly"]
	local PopUpWhispersOnlyHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	PopUpWhispersOnlyHeader:SetFontObject(UIFontBasic)
	PopUpWhispersOnlyHeader:SetPoint("TOPLEFT", NoWelcomeManualInviteHeader, "TOPLEFT", 0, -30)
	PopUpWhispersOnlyHeader:SetText("Pop Up Invite button to ONLY send whisper and disable the invite functionality?")

	local PopUpWhispersOnlyCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	PopUpWhispersOnlyCb:SetPoint("LEFT", PopUpWhispersOnlyHeader, "RIGHT", 10, 0)
	PopUpWhispersOnlyCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	PopUpWhispersOnlyCb:SetHitRectInsets(0, 0, 0, 0)
	PopUpWhispersOnlyCb:SetChecked(ProEnchantersOptions["PopUpWhispersOnly"])
	PopUpWhispersOnlyCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["PopUpWhispersOnly"] = self:GetChecked()
	end)

	-- Disable Trade Window Stuff
	local DisableTradeStuffHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	DisableTradeStuffHeader:SetFontObject(UIFontBasic)
	DisableTradeStuffHeader:SetPoint("TOPLEFT", PopUpWhispersOnlyHeader, "TOPLEFT", 0, -30)
	DisableTradeStuffHeader:SetText("Fully Disable the trade window PE buttons and lower display? (Overrules the show trade buttons when wwc is off and main window is closed)")

	local PopUpWhispersOnlyCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	PopUpWhispersOnlyCb:SetPoint("LEFT", DisableTradeStuffHeader, "RIGHT", 10, 0)
	PopUpWhispersOnlyCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	PopUpWhispersOnlyCb:SetHitRectInsets(0, 0, 0, 0)
	PopUpWhispersOnlyCb:SetChecked(ProEnchantersOptions["disabletradestuff"])
	PopUpWhispersOnlyCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["disabletradestuff"] = self:GetChecked()
	end)

	-- Create a header for simple tip money
	local SimplifyTipsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	SimplifyTipsHeader:SetFontObject(UIFontBasic)
	SimplifyTipsHeader:SetPoint("TOPLEFT", DisableTradeStuffHeader, "TOPLEFT", 0, -30)
	SimplifyTipsHeader:SetText("Format the tip value as 123g, 456s, 789c instead of Gold, Silver, Copper?")

	-- Create cb for simple tip moneycheckbox
	local SimplifyTipsCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	SimplifyTipsCb:SetPoint("LEFT", SimplifyTipsHeader, "RIGHT", 10, 0)
	SimplifyTipsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	SimplifyTipsCb:SetHitRectInsets(0, 0, 0, 0)
	SimplifyTipsCb:SetChecked(ProEnchantersOptions["SimplifyTips"])
	SimplifyTipsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["SimplifyTips"] = self:GetChecked()
	end)

	-- Create a header for simple tip money
	local AlwaysWhisperThanksMsgHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AlwaysWhisperThanksMsgHeader:SetFontObject(UIFontBasic)
	AlwaysWhisperThanksMsgHeader:SetPoint("TOPLEFT", SimplifyTipsHeader, "TOPLEFT", 0, -30)
	AlwaysWhisperThanksMsgHeader:SetText("Always whisper the thank you message?")

	-- Create cb for simple tip moneycheckbox
	local AlwaysWhisperThanksMsgCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
	AlwaysWhisperThanksMsgCb:SetPoint("LEFT", AlwaysWhisperThanksMsgHeader, "RIGHT", 10, 0)
	AlwaysWhisperThanksMsgCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	AlwaysWhisperThanksMsgCb:SetHitRectInsets(0, 0, 0, 0)
	AlwaysWhisperThanksMsgCb:SetChecked(ProEnchantersOptions["AlwaysWhisperThanks"])
	AlwaysWhisperThanksMsgCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["AlwaysWhisperThanks"] = self:GetChecked()
	end)

	-- Instructions for MSG Variables
	local AutoMsgInstructions = ScrollChild:CreateFontString(nil, "OVERLAY")
	AutoMsgInstructions:SetFontObject(UIFontBasic)
	AutoMsgInstructions:SetPoint("TOPLEFT", AlwaysWhisperThanksMsgHeader, "TOPLEFT", 0, -20)
	AutoMsgInstructions:SetText(GREY .. "Auto messages below you can add the following: CUSTOMER replaces with the targets name, MAPPIN replaces with a waypoint to your location\nPROFLINK or PROFLINKALT replaces with your profession links (Enchanting and Other), LOCATION replaces with your Area, these also work with /peadvert" .. ColorClose)

	-- Create a header for AutoInv Msg
	local AutoInviteMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	AutoInviteMsgEditBoxHeader:SetFontObject(UIFontBasic)
	AutoInviteMsgEditBoxHeader:SetPoint("TOPLEFT", AutoMsgInstructions, "TOPLEFT", 0, -30)
	AutoInviteMsgEditBoxHeader:SetText("Auto Invite Msg:")

	-- Create an EditBox for AutoInv Msg
	local AutoInviteMsgEditBox = CreateFrame("EditBox", "ProEnchantersAutoInviteMsgEditBox", ScrollChild,
		"InputBoxTemplate")
	AutoInviteMsgEditBox:SetSize(600, 20)
	AutoInviteMsgEditBox:SetPoint("TOPLEFT", AutoInviteMsgEditBoxHeader, "TOPRIGHT", 30, 5)
	AutoInviteMsgEditBox:SetAutoFocus(false)
	AutoInviteMsgEditBox:SetFontObject("GameFontHighlight")
	AutoInviteMsgEditBox:SetText("")
	AutoInviteMsgEditBox:SetScript("OnTextChanged", function()
		local newAutoInvMsg = AutoInviteMsgEditBox:GetText()
		ProEnchantersOptions["AutoInviteMsg"] = newAutoInvMsg
		AutoInviteMsg = newAutoInvMsg
	end)
	AutoInviteMsgEditBox:SetScript("OnEnterPressed", function()
		AutoInviteMsgEditBox:ClearFocus()
	end)

	-- Create a header for Failed Inv Msg
	local FailInviteMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	FailInviteMsgEditBoxHeader:SetFontObject(UIFontBasic)
	FailInviteMsgEditBoxHeader:SetPoint("TOPLEFT", AutoInviteMsgEditBoxHeader, "TOPLEFT", 0, -30)
	FailInviteMsgEditBoxHeader:SetText("Failed Invite Msg:")

	-- Create an EditBox for Failed Inv Msg
	local FailInviteMsgEditBox = CreateFrame("EditBox", "ProEnchantersAutoInviteMsgEditBox", ScrollChild,
		"InputBoxTemplate")
	FailInviteMsgEditBox:SetSize(600, 20)
	FailInviteMsgEditBox:SetPoint("TOP", AutoInviteMsgEditBox, "TOP", 0, -30)
	FailInviteMsgEditBox:SetAutoFocus(false)
	FailInviteMsgEditBox:SetFontObject("GameFontHighlight")
	FailInviteMsgEditBox:SetText("")
	FailInviteMsgEditBox:SetScript("OnTextChanged", function()
		local newFailInvMsg = FailInviteMsgEditBox:GetText()
		ProEnchantersOptions["FailInvMsg"] = newFailInvMsg
		FailInvMsg = newFailInvMsg
	end)
	FailInviteMsgEditBox:SetScript("OnEnterPressed", function()
		FailInviteMsgEditBox:ClearFocus()
	end)

	-- Create a header for Full Inv Msg
	local FullInviteMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	FullInviteMsgEditBoxHeader:SetFontObject(UIFontBasic)
	FullInviteMsgEditBoxHeader:SetPoint("TOPLEFT", FailInviteMsgEditBoxHeader, "TOPLEFT", 0, -30)
	FullInviteMsgEditBoxHeader:SetText("Full Group Inv Msg:")

	-- Create an EditBox for Full Inv Msg
	local FullInviteMsgEditBox = CreateFrame("EditBox", "ProEnchantersAutoInviteMsgEditBox", ScrollChild,
		"InputBoxTemplate")
	FullInviteMsgEditBox:SetSize(600, 20)
	FullInviteMsgEditBox:SetPoint("TOP", FailInviteMsgEditBox, "TOP", 0, -30)
	FullInviteMsgEditBox:SetAutoFocus(false)
	FullInviteMsgEditBox:SetFontObject("GameFontHighlight")
	FullInviteMsgEditBox:SetText("")
	FullInviteMsgEditBox:SetScript("OnTextChanged", function()
		local newFullInvMsg = FullInviteMsgEditBox:GetText()
		ProEnchantersOptions["FullInvMsg"] = newFullInvMsg
		FullInvMsg = newFullInvMsg
	end)
	FullInviteMsgEditBox:SetScript("OnEnterPressed", function()
		FullInviteMsgEditBox:ClearFocus()
	end)

	-- Create a header for Welcome Msg
	local WelcomeMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	WelcomeMsgEditBoxHeader:SetFontObject(UIFontBasic)
	WelcomeMsgEditBoxHeader:SetPoint("TOPLEFT", FullInviteMsgEditBoxHeader, "TOPLEFT", 0, -30)
	WelcomeMsgEditBoxHeader:SetText("Party Welcome Msg:")

	-- Create an EditBox for Welcome Msg
	local WelcomeMsgEditBox = CreateFrame("EditBox", "ProEnchantersWelcomeMsgEditBox", ScrollChild, "InputBoxTemplate")
	WelcomeMsgEditBox:SetSize(600, 20)
	WelcomeMsgEditBox:SetPoint("TOP", FullInviteMsgEditBox, "TOP", 0, -30)
	WelcomeMsgEditBox:SetAutoFocus(false)
	WelcomeMsgEditBox:SetFontObject("GameFontHighlight")
	WelcomeMsgEditBox:SetText("")
	WelcomeMsgEditBox:SetScript("OnTextChanged", function()
		local newWelcomeMsg = WelcomeMsgEditBox:GetText()
		ProEnchantersOptions["WelcomeMsg"] = newWelcomeMsg
		WelcomeMsg = newWelcomeMsg
	end)
	WelcomeMsgEditBox:SetScript("OnEnterPressed", function()
		WelcomeMsgEditBox:ClearFocus()
	end)

	-- Create a header for Trade msg
	local TradeMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TradeMsgEditBoxHeader:SetFontObject(UIFontBasic)
	TradeMsgEditBoxHeader:SetPoint("TOPLEFT", WelcomeMsgEditBoxHeader, "TOPLEFT", 0, -30)
	TradeMsgEditBoxHeader:SetText("Trade Started Msg:")

	-- Create an EditBox for Trade msg
	local TradeMsgEditBox = CreateFrame("EditBox", "ProEnchantersTradeMsgEditBox", ScrollChild, "InputBoxTemplate")
	TradeMsgEditBox:SetSize(600, 20)
	TradeMsgEditBox:SetPoint("TOP", WelcomeMsgEditBox, "TOP", 0, -30)
	TradeMsgEditBox:SetAutoFocus(false)
	TradeMsgEditBox:SetFontObject("GameFontHighlight")
	TradeMsgEditBox:SetText("")
	TradeMsgEditBox:SetScript("OnTextChanged", function()
		local newtradeMsg = TradeMsgEditBox:GetText()
		ProEnchantersOptions["TradeMsg"] = newtradeMsg
	end)
	TradeMsgEditBox:SetScript("OnEnterPressed", function()
		TradeMsgEditBox:ClearFocus()
	end)

	-- Create a header for Tip Msg
	local TipMsgEditBoxHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TipMsgEditBoxHeader:SetFontObject(UIFontBasic)
	TipMsgEditBoxHeader:SetPoint("TOPLEFT", TradeMsgEditBoxHeader, "TOPLEFT", 0, -30)
	TipMsgEditBoxHeader:SetText("Tip Received Msg:")

	-- Create an EditBox for Tip Msg
	local TipMsgEditBox = CreateFrame("EditBox", "ProEnchantersTipMsgEditBox", ScrollChild, "InputBoxTemplate")
	TipMsgEditBox:SetSize(600, 20)
	TipMsgEditBox:SetPoint("TOP", TradeMsgEditBox, "TOP", 0, -30)
	TipMsgEditBox:SetAutoFocus(false)
	TipMsgEditBox:SetFontObject("GameFontHighlight")
	TipMsgEditBox:SetText("")
	TipMsgEditBox:SetScript("OnTextChanged", function()
		local newTipMsg = TipMsgEditBox:GetText()
		ProEnchantersOptions["TipMsg"] = newTipMsg
		TipMsg = newTipMsg
	end)
	TipMsgEditBox:SetScript("OnEnterPressed", function()
		TipMsgEditBox:ClearFocus()
	end)

	-- Create a header for Tip Msg
	local TipResponsesHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	TipResponsesHeader:SetFontObject(UIFontBasic)
	TipResponsesHeader:SetPoint("TOPLEFT", TipMsgEditBoxHeader, "TOPLEFT", 0, -30)
	TipResponsesHeader:SetText("Tip Emote:\n(Blank to Disable)")

	-- Create an EditBox for Tip Msg
	local TipResponseEditBox = CreateFrame("EditBox", "ProEnchantersTipResponseEditBox", ScrollChild, "InputBoxTemplate")
	TipResponseEditBox:SetSize(120, 20)
	TipResponseEditBox:SetPoint("TOPLEFT", TipMsgEditBox, "TOPLEFT", 0, -30)
	TipResponseEditBox:SetAutoFocus(false)
	TipResponseEditBox:SetFontObject("GameFontHighlight")
	TipResponseEditBox:SetText(ProEnchantersOptions["TipEmote"])
	TipResponseEditBox:SetScript("OnTextChanged", function()
		local newEmote = TipResponseEditBox:GetText()
		ProEnchantersOptions["TipEmote"] = newEmote
	end)
	TipResponseEditBox:SetScript("OnEnterPressed", function()
		TipResponseEditBox:ClearFocus()
	end)

	-- Advert macro button (under Tip Emote)
	local advertMacroBg = ScrollChild:CreateTexture(nil, "BACKGROUND")
	advertMacroBg:SetColorTexture(unpack(MainButtonColorOpaque))
	advertMacroBg:SetSize(150, 25)
	advertMacroBg:SetPoint("TOPLEFT", TipResponsesHeader, "BOTTOMLEFT", 0, -12)

	local advertMacroButton = CreateFrame("Button", nil, ScrollChild)
	advertMacroButton:SetSize(150, 25)
	advertMacroButton:SetPoint("CENTER", advertMacroBg, "CENTER", 0, 0)
	advertMacroButton:SetText("Create advert macro")
	local advertMacroButtonText = advertMacroButton:GetFontString()
	advertMacroButtonText:SetFont(peFontString, FontSize, "")
	advertMacroButton:SetNormalFontObject("GameFontHighlight")
	advertMacroButton:SetHighlightFontObject("GameFontNormal")
	advertMacroButton:SetScript("OnClick", function()
		PECreateAdvertMacro()
	end)

	local advertMacroHint = ScrollChild:CreateFontString(nil, "OVERLAY")
	advertMacroHint:SetFontObject(UIFontBasic)
	advertMacroHint:SetPoint("LEFT", advertMacroBg, "RIGHT", 10, 0)
	advertMacroHint:SetText(GREY .. "Makes a \"" .. PE_ADVERT_MACRO_NAME ..
		"\" macro that posts your ad in Trade with your favorite enchants (click again after changing favorites)" .. ColorClose)

	-- Create a header for Tip Msg
	local RaidIconHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	RaidIconHeader:SetFontObject(UIFontBasic)
	RaidIconHeader:SetPoint("TOPLEFT", TipResponsesHeader, "TOPLEFT", 0, -45)
	RaidIconHeader:SetText("Auto Raid Icon:")

	local defaultVal = "None"
	if ProEnchantersOptions["RaidIcon"] == 0 then
		defaultVal = "None"
	elseif ProEnchantersOptions["RaidIcon"] == 1 then
		defaultVal = "Star"
	elseif ProEnchantersOptions["RaidIcon"] == 2 then
		defaultVal = "Circle"
	elseif ProEnchantersOptions["RaidIcon"] == 3 then
		defaultVal = "Diamond"
	elseif ProEnchantersOptions["RaidIcon"] == 4 then
		defaultVal = "Triangle"
	elseif ProEnchantersOptions["RaidIcon"] == 5 then
		defaultVal = "Moon"
	elseif ProEnchantersOptions["RaidIcon"] == 6 then
		defaultVal = "Square"
	elseif ProEnchantersOptions["RaidIcon"] == 7 then
		defaultVal = "Cross"
	elseif ProEnchantersOptions["RaidIcon"] == 8 then
		defaultVal = "Skull"
	end

	local raidicon_opts = {
		['name'] = 'raidicon',
		['parent'] = ScrollChild,
		['title'] = '',
		['items'] = { "None", "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" },
		['defaultVal'] = defaultVal,
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			local seticon = 0
			if dropdown_val == "None" then
				seticon = 0
			elseif dropdown_val == "Star" then
				seticon = 1
			elseif dropdown_val == "Circle" then
				seticon = 2
			elseif dropdown_val == "Diamond" then
				seticon = 3
			elseif dropdown_val == "Triangle" then
				seticon = 4
			elseif dropdown_val == "Moon" then
				seticon = 5
			elseif dropdown_val == "Square" then
				seticon = 6
			elseif dropdown_val == "Cross" then
				seticon = 7
			elseif dropdown_val == "Skull" then
				seticon = 8
			end
			ProEnchantersOptions["RaidIcon"] = seticon
		end
	}

	local RaidIconDD = createDropdown(raidicon_opts)
	-- Don't forget to set your dropdown's points, we don't do this in the creation method for simplicities sake.
	RaidIconDD:SetPoint("LEFT", RaidIconHeader, "RIGHT", 3, 0)


	-- Create checkboxes for every available enchant to hard filter them out from being available
	-- Create a header for enchant filter
	local enchantFilterHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	enchantFilterHeader:SetFontObject(UIFontBasic)
	enchantFilterHeader:SetPoint("TOPLEFT", RaidIconHeader, "TOPLEFT", 30, -30)
	enchantFilterHeader:SetText(DARKORANGE ..
		"Filter the below enchants by unchecking them to stop them from displaying in other parts of the add-on" ..
		ColorClose)

	local enchantToggleYoffset = 60
	local enchantFilterIndex = 0 -- position in the two-column list

	local function alphanumericSort(a, b)
		-- Extract number from the string
		local numA = tonumber(a:match("%d+"))
		local numB = tonumber(b:match("%d+"))

		if numA and numB then -- If both strings have numbers, then compare numerically
			return numA < numB
		else
			return a < b -- If one or both strings don't have numbers, sort lexicographically
		end
	end

	local keys = {}
	for k in pairs(EnchantsName) do
		table.insert(keys, k)
	end
	table.sort(keys, alphanumericSort) -- Sorts the keys in natural alphanumeric order

	for _, sortedKey in ipairs(keys) do
		local key = sortedKey
		local enchantName = CombinedEnchants[sortedKey].name
		local enchantStats = CombinedEnchants[sortedKey].stats
		-- Create a header for enchant filter
		local enchantFilterName = ScrollChild:CreateFontString(nil, "OVERLAY")
		enchantFilterName:SetFontObject(UIFontBasic)
		enchantFilterName:SetText(enchantName .. enchantStats)

		-- Create a checkbox for enchant filter
		local enchantFilterCb = CreateFrame("CheckButton", nil, ScrollChild, "ChatConfigCheckButtonTemplate")
		-- two columns under the list's header: checkbox, then the enchant name
		enchantFilterCb:SetPoint("TOPLEFT", enchantFilterHeader, "BOTTOMLEFT",
			(enchantFilterIndex % 2) * 370, -8 - math.floor(enchantFilterIndex / 2) * 26)
		enchantFilterName:SetPoint("LEFT", enchantFilterCb, "RIGHT", 4, 0)
		enchantFilterName:SetWidth(335)
		enchantFilterName:SetJustifyH("LEFT")
		enchantFilterName:SetWordWrap(false)
		enchantFilterIndex = enchantFilterIndex + 1
		enchantFilterCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
		enchantFilterCb:SetHitRectInsets(0, 0, 0, 0)
		enchantFilterCb:SetChecked(ProEnchantersCharOptions.filters[key])
		enchantFilterCb:SetScript("OnClick", function(self)
			ProEnchantersCharOptions.filters[key] = self:GetChecked()
			local enchantButton = enchantButtons[key]
			if ProEnchantersCharOptions.filters[key] == false then
				enchantButton.button:Hide()
				enchantButton.background:Hide()
				enchantButton.favicon:Hide()
				enchantButton.inficon:Hide()
				enchantButton.infbtn:Hide()
				FilterEnchantButtons()
			else
				enchantButton.inficon:Show()
				enchantButton.infbtn:Show()
				enchantButton.button:Show()
				enchantButton.background:Show()
				--enchantButton.favicon:Hide()
				
				FilterEnchantButtons()
			end
		end)
		enchantFilterCheckboxes[key] = enchantFilterCb
		enchantToggleYoffset = enchantToggleYoffset + 30
	end


	-- Create a close button background
	local closeBg = OptionsFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(800 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", OptionsFrame, "BOTTOMLEFT", 1, 1)


	-- Create a reset button at the bottom
	local resetButton = CreateFrame("Button", nil, OptionsFrame)
	resetButton:SetSize(80, 25)                                      -- Adjust size as needed
	resetButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	resetButton:SetText("Reset Msgs")
	local resetButtonText = resetButton:GetFontString()
	resetButtonText:SetFont(peFontString, FontSize, "")
	resetButton:SetNormalFontObject("GameFontHighlight")
	resetButton:SetHighlightFontObject("GameFontNormal")
	resetButton:SetScript("OnClick", function()
		local AutoInvMsg = "Enchanter here! Let me know what you need, sending an invite now :)"
		local WelcomeMsg = "Hello there CUSTOMER o/, feel free to trade when ready!"
		local TipMsg = "Thanks for the MONEY tip CUSTOMER <3"
		local TradeMsg = "Now trading with CUSTOMER"
		local FailInvMsg = "Enchanter here! Let me know what you need :)"
		local FullInvMsg = "Hey CUSTOMER, my group seems to be full at the moment, I'll invite you once I am able to :)"
		FailInviteMsgEditBox:SetText(FailInvMsg)
		FullInviteMsgEditBox:SetText(FullInvMsg)
		AutoInviteMsgEditBox:SetText(AutoInvMsg)
		WelcomeMsgEditBox:SetText(WelcomeMsg)
		TipMsgEditBox:SetText(TipMsg)
		TradeMsgEditBox:SetText(TradeMsg)
	end)

	-- Create a sync skills button at the bottom
	local syncButton = CreateFrame("Button", nil, OptionsFrame)
	syncButton:SetSize(80, 25)                             -- Adjust size as needed
	syncButton:SetPoint("RIGHT", resetButton, "LEFT", -10, 0) -- Adjust position as needed
	syncButton:SetText("Sync Recipes")
	local syncButtonText = syncButton:GetFontString()
	syncButtonText:SetFont(peFontString, FontSize, "")
	syncButton:SetNormalFontObject("GameFontHighlight")
	syncButton:SetHighlightFontObject("GameFontNormal")
	syncButton:SetScript("OnClick", function()
		if CraftFrame and CraftFrame:IsVisible() then
			local name, _, _ = IsCurrentTradeSkillEnchanting()
			if LocalLanguage == nil then
				LocalLanguage = "English"
			end
			local localEnchantingName = PEenchantingLocales["Enchanting"][LocalLanguage]
			if name == localEnchantingName then
				-- Clear previous table
				if ProEnchantersOptions and ProEnchantersCharOptions.filters then
					-- Iterate over the table and remove all key-value pairs
					for key in pairs(ProEnchantersCharOptions.filters) do
						ProEnchantersCharOptions.filters[key] = nil
					end
				end

				-- Assume all enchantments are not available initially
				for enchKey, _ in pairs(EnchantsName) do
					ProEnchantersCharOptions.filters[enchKey] = false
					local enchantButton = enchantButtons[enchKey]
					if enchantButton then
						enchantButton.button:Hide()
						enchantButton.background:Hide()
						enchantButton.favicon:Hide()
						enchantButton.inficon:Hide()
						enchantButton.infbtn:Hide()
						FilterEnchantButtons()
					end
				end

				local count = GetNumCrafts()
				for i = 1, count do
					local skillName = GetCraftInfo(i)
					local enchantCheck = PEenchantingLocales["EnchantSearch"][LocalLanguage]
					if string.find(skillName, enchantCheck, 1, true) then
						for enchKey, _ in pairs(EnchantsName) do
							local enchValue = ProEnchantersTables.Locales[enchKey] -- PEenchantingLocales["Enchants"][enchKey][LocalLanguage]
							if enchValue == skillName then
								--print(enchValue .. " found, setting to true")
								ProEnchantersCharOptions.filters[enchKey] = true
								local enchantButton = enchantButtons[enchKey]
								if enchantButton then
									enchantButton.inficon:Show()
									enchantButton.infbtn:Show()
									enchantButton.button:Show()
									enchantButton.background:Show()
									FilterEnchantButtons()
								end
								break -- Stop checking once a match is found
							end
						end
					end
				end

				-- Print out enchantments that are set to false (not found)
				for enchKey, isVisible in pairs(ProEnchantersCharOptions.filters) do
					if not isVisible then
						if enchKey  then
							local enchValue = ProEnchantersTables.Locales[enchKey] -- PEenchantingLocales["Enchants"][enchKey][LocalLanguage]
							--print(enchValue .. " not found, set to false")
						end
					end
				end
				print("Sync Completed")
			else
				print(RED .. "Enchanting Trade Skill Window needs to be open to sync to skill list." .. ColorClose)
			end
		else
			-- Mainline engine (WoW Forever): no CraftFrame. Use the Professions data
			-- when Enchanting is open, the spellbook otherwise (no window needed).
			local canSync, reason = GetEnchantingProfessionState()
			if canSync then
				ApplyLearnedEnchants(GetLearnedSpellIdsFromProfessions())
			elseif CanSyncFromSpellbook() then
				ApplyLearnedEnchants(GetLearnedSpellIdsFromSpellbook())
			else
				print(RED .. "Enchanting Trade Skill Window needs to be open to sync to skill list." ..
					(reason and (" (" .. reason .. ")") or "") .. ColorClose)
			end
		end
		UpdateCheckboxesBasedOnFilters()
	end)

	local closeButton = CreateFrame("Button", nil, OptionsFrame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		if OptionsFrame:IsShown() then
			OptionsFrame:Hide()
			PEsettingsWindowCheck = false
		elseif not OptionsFrame:IsShown() then
			if PEsettingsWindowCheck == false then
				OptionsFrame:Show()
				PEsettingsWindowCheck = true
			else
				PEsettingsWindowCheck = false
			end
		end
		ProEnchantersTriggersFrame:Hide()
		if ProEnchantersIgnoredPlayersFrame then ProEnchantersIgnoredPlayersFrame:Hide() end
		if ProEnchantersEnchantTriggersFrame then ProEnchantersEnchantTriggersFrame:Hide() end
		ProEnchantersWhisperTriggersFrame:Hide()
		ProEnchantersImportFrame:Hide()
		ProEnchantersCreditsFrame:Hide()
		ProEnchantersColorsFrame:Hide()
		ProEnchantersGoldFrame:Hide()
		ProEnchantersSoundsFrame:Hide()
	end)

	local creditsButton = CreateFrame("Button", nil, OptionsFrame)
	creditsButton:SetSize(60, 25)                            -- Adjust size as needed
	creditsButton:SetPoint("LEFT", closeButton, "RIGHT", 10, 0) -- Adjust position as needed
	creditsButton:SetText("Credits")
	local creditsButtonText = creditsButton:GetFontString()
	creditsButtonText:SetFont(peFontString, FontSize, "")
	creditsButton:SetNormalFontObject("GameFontHighlight")
	creditsButton:SetHighlightFontObject("GameFontNormal")
	creditsButton:SetScript("OnClick", function()
		ProEnchantersCreditsFrame:Show()
	end)

	local colorsButton = CreateFrame("Button", nil, OptionsFrame)
	colorsButton:SetSize(60, 25)                              -- Adjust size as needed
	colorsButton:SetPoint("LEFT", creditsButton, "RIGHT", 10, 0) -- Adjust position as needed
	colorsButton:SetText("Colors")
	local colorsButtonText = colorsButton:GetFontString()
	colorsButtonText:SetFont(peFontString, FontSize, "")
	colorsButton:SetNormalFontObject("GameFontHighlight")
	colorsButton:SetHighlightFontObject("GameFontNormal")
	colorsButton:SetScript("OnClick", function()
		PEOpenSettingsSubPage(ProEnchantersColorsFrame)
	end)

	-- Help Reminder
	local helpReminderHeader = OptionsFrame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject("GameFontGreen")
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Use /pehelp for more info" .. ColorClose)
	helpReminderHeader:SetFont(peFontString, FontSize, "")

	-- OptionsFrame On Show Script
	OptionsFrame:SetScript("OnShow", function()
		local AutoInvMsg = ProEnchantersOptions["AutoInviteMsg"]
		local welcomeMsg = ProEnchantersOptions["WelcomeMsg"]
		local tipMsg = ProEnchantersOptions["TipMsg"]
		local tradeMsg = ProEnchantersOptions["TradeMsg"]
		local failMsg = ProEnchantersOptions["FailInvMsg"]
		local fullMsg = ProEnchantersOptions["FullInvMsg"]
		FailInviteMsgEditBox:SetText(failMsg)
		FullInviteMsgEditBox:SetText(fullMsg)
		AutoInviteMsgEditBox:SetText(AutoInvMsg)
		WelcomeMsgEditBox:SetText(welcomeMsg)
		TipMsgEditBox:SetText(tipMsg)
		TradeMsgEditBox:SetText(tradeMsg)
		AutoInviteMsg = AutoInvMsg
		WelcomeMsg = welcomeMsg
		TipMsg = tipMsg
		TradeMsg = tradeMsg
		FailInvMsg = failMsg
		FullInvMsg = fullMsg
		ProEnchantersTriggersFrame:Hide()
		if ProEnchantersIgnoredPlayersFrame then ProEnchantersIgnoredPlayersFrame:Hide() end
		if ProEnchantersEnchantTriggersFrame then ProEnchantersEnchantTriggersFrame:Hide() end
		ProEnchantersWhisperTriggersFrame:Hide()
		ProEnchantersImportFrame:Hide()
		ProEnchantersCreditsFrame:Hide()
		ProEnchantersColorsFrame:Hide()
		ProEnchantersGoldFrame:Hide()
		ProEnchantersSoundsFrame:Hide()
	end)

	-- Tabs and layout (purely visual: every control above keeps its scripts and saved setting)
	PELayoutSettingsWindow({
		frame = OptionsFrame,
		scrollFrame = OptionsScrollFrame,
		scrollChild = ScrollChild,
		bgTexture = bgTexture,
		scrollBg = scrollBg,
		closeBg = closeBg,
		resetButton = resetButton,
		syncButton = syncButton,
		-- each row's text; its checkbox, box or button is anchored to it and moves with it
		WorkWhileClosed = WorkWhileClosedHeader,
		AlwaysShowTradeBtns = AlwaysShowTradeBtnsHeader,
		AlwaysNewestPopup = AlwaysNewestPopupHeader,
		EnableSounds = EnableSoundsHeader,
		soundsButtonBg = soundsButtonBg,
		ChannelsHeader = AutoInviteAllChannelsHeader,
		SayYellChannels = SayYellChannelsHeader,
		maxPartySize = maxPartySizeHeader,
		BypassMPS = BypassMPSHeader,
		DelayInvite = DelayInviteHeader,
		DelayInviteMsg = DelayInviteMsgHeader,
		DelayWorkOrder = DelayWorkOrderHeader,
		DisableContextMenu = DisableContextMenuHeader,
		EnableWhisperSpamWarning = EnableWhisperSpamWarningHeader,
		EnableRecentWhisperedFilter = EnableRecentWhisperedFilterHeader,
		TrimServerName = TrimServerNameHeader,
		UseTargetForWorkOrder = UseTargetForWorkOrderHeader,
		WhisperMats = WhisperMatsHeader,
		OneItemPerLine = OneItemPerLineHeader,
		EscClose = EscCloseHeader,
		AutoSyncRecipes = AutoSyncRecipesHeader,
		MinimapButtonEnable = MinimapButtonEnableHeader,
		ChatTabEnable = ChatTabEnableHeader,
		TooltipsEnable = TooltipsEnableHeader,
		filtersButtonBg = filtersButtonBg,
		DisableWhisperCommands = DisableWhisperCommandsHeader,
		WhisperWelcomeMsg = WhisperWelcomeMsgHeader,
		NoWelcomeManualInvite = NoWelcomeManualInviteHeader,
		PopUpWhispersOnly = PopUpWhispersOnlyHeader,
		DisableTradeStuff = DisableTradeStuffHeader,
		SimplifyTips = SimplifyTipsHeader,
		AlwaysWhisperThanksMsg = AlwaysWhisperThanksMsgHeader,
		AutoMsgInstructions = AutoMsgInstructions,
		AutoInviteMsgEditBoxHeader = AutoInviteMsgEditBoxHeader,
		TipResponses = TipResponsesHeader,
		advertMacroBg = advertMacroBg,
		RaidIcon = RaidIconHeader,
		enchantFilterHeader = enchantFilterHeader,
	})

	return OptionsFrame
end

function ProEnchantersCreateCreditsFrame()
	local CreditsFrame = CreateFrame("Frame", "ProEnchantersCreditsFrame", UIParent, "BackdropTemplate")
	CreditsFrame:SetFrameStrata("TOOLTIP")
	CreditsFrame:SetSize(400, 400) -- Adjust height as needed
	CreditsFrame:SetPoint("TOP", 0, -300)
	CreditsFrame:SetMovable(true)
	CreditsFrame:EnableMouse(true)
	CreditsFrame:RegisterForDrag("LeftButton")
	CreditsFrame:SetScript("OnDragStart", CreditsFrame.StartMoving)
	CreditsFrame:SetScript("OnDragStop", function()
		CreditsFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	CreditsFrame:SetBackdrop(backdrop)
	CreditsFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	CreditsFrame:Hide()

	-- Create a full background texture
	local bgTexture = CreditsFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(400, 375)
	bgTexture:SetPoint("TOP", CreditsFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = CreditsFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(400 - 2, 24)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", CreditsFrame, "TOP", 0, -1)

	local PFP = CreditsFrame:CreateTexture(nil, "OVERLAY")
	--PFP:SetColorTexture(unpack(TopBarColorOpaque))  -- Set RGBA values for your preferred color and alpha
	PFP:SetTexture("Interface\\AddOns\\ProEnchanters\\Media\\PFP.tga")
	PFP:SetSize(128, 128) -- Adjust size as needed
	PFP:SetPoint("TOP", titleBg, "BOTTOM", 0, -5)

	-- Create a title for Options
	local titleHeader = CreditsFrame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Credits")

	local MainCreditsHeader = CreditsFrame:CreateFontString(nil, "OVERLAY")
	MainCreditsHeader:SetFontObject("GameFontHighlight")
	MainCreditsHeader:SetPoint("TOP", PFP, "BOTTOM", 0, -10)
	MainCreditsHeader:SetText("Pro Enchanters add-on created by" ..
		STEELBLUE .. " EffinOwen" .. ColorClose .. ".\nCome say Hello on discord!")
	MainCreditsHeader:SetFont(peFontString, FontSize + 2, "")

	local discordButton = CreateFrame("Button", nil, CreditsFrame)
	discordButton:SetSize(150, 25)                                 -- Adjust size as needed
	discordButton:SetPoint("TOP", MainCreditsHeader, "BOTTOM", 0, -2) -- Adjust position as needed
	discordButton:SetText("https://discord.gg/qT6bRk4eUa")
	local discordButtonText = discordButton:GetFontString()
	discordButtonText:SetFont(peFontString, FontSize, "")
	discordButton:SetNormalFontObject("GameFontHighlight")
	discordButton:SetHighlightFontObject("GameFontNormal")
	discordButton:SetScript("OnClick", function()
		ChatFrame1EditBox:Show()
		ChatFrame1EditBox:SetFocus()
		print(SEAGREEN ..
			"Highlight and hit control+C to copy the discord link and then paste it into any web browser" .. ColorClose)
		ChatFrame1EditBox:SetText("https://discord.gg/qT6bRk4eUa")
	end)

	local SupportersHeader = CreditsFrame:CreateFontString(nil, "OVERLAY")
	SupportersHeader:SetFontObject("GameFontHighlight")
	SupportersHeader:SetPoint("TOP", discordButton, "BOTTOM", 0, -10)
	SupportersHeader:SetText(SEAGREEN ..
		"~" .. ColorClose .. DARKGOLDENROD .. " Those who've helped along the way " .. ColorClose .. SEAGREEN .. "~" .. ColorClose)
	SupportersHeader:SetFont(peFontString, FontSize + 4, "")

	-- Create a close button background
	local CreditsScrollBg = CreditsFrame:CreateTexture(nil, "OVERLAY")
	CreditsScrollBg:SetSize(380, 110)
	CreditsScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	CreditsScrollBg:SetPoint("TOP", SupportersHeader, "TOP", 0, -25)

	local CreditsScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersCreditsScrollFrame", CreditsFrame,
		"UIPanelScrollFrameTemplate")
	CreditsScrollFrame:SetSize(372, 102)
	CreditsScrollFrame:SetPoint("TOPLEFT", CreditsScrollBg, "TOPLEFT", 4, -4)

	local scrollChild = CreateFrame("Frame", nil, CreditsScrollFrame)
	scrollChild:SetSize(372, 102) -- Adjust height dynamically based on content
	CreditsScrollFrame:SetScrollChild(scrollChild)

	local scrollBar = CreditsScrollFrame.ScrollBar
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	--thumbTexture:SetColorTexture(0.3, 0.1, 0.4, 0.8)
	local upButton = scrollBar.ScrollUpButton
	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)
	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton
	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Create an EditBox for Filtered Words
	local SupportersEditBox = CreateFrame("EditBox", "ProEnchantersSupportersEditBox", scrollChild)
	SupportersEditBox:SetSize(372, 20)
	SupportersEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	SupportersEditBox:SetPoint("BOTTOMRIGHT", scrollChild, "BOTTOMRIGHT", 0, 0)
	SupportersEditBox:SetAutoFocus(false)
	SupportersEditBox:SetMultiLine(true)
	SupportersEditBox:EnableMouse(false)
	SupportersEditBox:EnableKeyboard(false)
	SupportersEditBox:SetFontObject("GameFontHighlight")
	SupportersEditBox:SetFont(peFontString, FontSize + 4, "")
	SupportersEditBox:SetText(SetSupportersEditBox())



	-- Create a close button background
	local closeBg = CreditsFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(400 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOM", CreditsFrame, "BOTTOM", 0, 1)

	local closeButton = CreateFrame("Button", nil, CreditsFrame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		CreditsFrame:Hide()
	end)

	-- Help Reminder
	local helpReminderHeader = CreditsFrame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject("GameFontGreen")
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 6)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)
	helpReminderHeader:SetFont(peFontString, FontSize, "")

	-- version number
	local versionHeader = CreditsFrame:CreateFontString(nil, "OVERLAY")
	versionHeader:SetFontObject("GameFontGreen")
	versionHeader:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 6)
	versionHeader:SetText(STEELBLUE .. version .. ColorClose)
	versionHeader:SetFont(peFontString, FontSize, "")

	return CreditsFrame
end


-- ---------------------------------------------------------------------------
-- Colors
--
-- The theme presets. "Default" is the addon's own color scheme: a new install starts with it
-- (LoadColorTables) and the Default button puts it back. Values are 0-255, opacity is a percent.
-- ---------------------------------------------------------------------------
PE_COLOR_PRESETS = {
	{ name = "Default", opacity = 50, colors = { TopBarColor = { 22, 26, 48 }, SecondaryBarColor = { 49, 48, 77 }, MainWindowBackground = { 22, 26, 48 }, BottomBarColor = { 22, 26, 48 }, EnchantsButtonColor = { 22, 26, 48 }, EnchantsButtonColorInactive = { 70, 70, 70 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 22, 26, 48 }, SettingsWindowBackground = { 49, 48, 77 }, ScrollBarColors = { 75, 75, 120 } } },
	{ name = "Red", opacity = 50, colors = { TopBarColor = { 100, 2, 2 }, SecondaryBarColor = { 140, 48, 48 }, MainWindowBackground = { 80, 26, 22 }, BottomBarColor = { 80, 2, 2 }, EnchantsButtonColor = { 80, 2, 2 }, EnchantsButtonColorInactive = { 70, 70, 70 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 100, 26, 22 }, SettingsWindowBackground = { 140, 48, 50 }, ScrollBarColors = { 150, 2, 2 } } },
	{ name = "Green", opacity = 50, colors = { TopBarColor = { 2, 100, 2 }, SecondaryBarColor = { 48, 140, 48 }, MainWindowBackground = { 22, 80, 22 }, BottomBarColor = { 2, 80, 2 }, EnchantsButtonColor = { 2, 80, 2 }, EnchantsButtonColorInactive = { 70, 70, 70 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 22, 100, 22 }, SettingsWindowBackground = { 50, 140, 50 }, ScrollBarColors = { 2, 150, 2 } } },
	{ name = "Blue", opacity = 50, colors = { TopBarColor = { 2, 2, 100 }, SecondaryBarColor = { 50, 50, 140 }, MainWindowBackground = { 22, 22, 80 }, BottomBarColor = { 2, 2, 80 }, EnchantsButtonColor = { 2, 2, 80 }, EnchantsButtonColorInactive = { 70, 70, 70 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 22, 22, 100 }, SettingsWindowBackground = { 50, 50, 140 }, ScrollBarColors = { 2, 2, 150 } } },
	{ name = "Purple", opacity = 80, colors = { TopBarColor = { 50, 0, 50 }, SecondaryBarColor = { 30, 0, 30 }, MainWindowBackground = { 0, 0, 0 }, BottomBarColor = { 30, 0, 30 }, EnchantsButtonColor = { 70, 0, 70 }, EnchantsButtonColorInactive = { 20, 20, 20 }, BorderColor = { 90, 0, 90 }, MainButtonColor = { 90, 0, 90 }, SettingsWindowBackground = { 20, 0, 20 }, ScrollBarColors = { 140, 0, 140 } } },
	{ name = "Light", opacity = 50, colors = { TopBarColor = { 160, 160, 160 }, SecondaryBarColor = { 190, 190, 190 }, MainWindowBackground = { 255, 255, 255 }, BottomBarColor = { 140, 140, 140 }, EnchantsButtonColor = { 160, 160, 160 }, EnchantsButtonColorInactive = { 70, 70, 70 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 160, 160, 160 }, SettingsWindowBackground = { 190, 190, 190 }, ScrollBarColors = { 180, 180, 180 } } },
	{ name = "Dark", opacity = 75, colors = { TopBarColor = { 25, 25, 25 }, SecondaryBarColor = { 40, 40, 40 }, MainWindowBackground = { 0, 0, 0 }, BottomBarColor = { 10, 10, 10 }, EnchantsButtonColor = { 25, 25, 25 }, EnchantsButtonColorInactive = { 0, 0, 0 }, BorderColor = { 2, 2, 2 }, MainButtonColor = { 25, 25, 25 }, SettingsWindowBackground = { 40, 40, 40 }, ScrollBarColors = { 75, 75, 75 } } },
	-- Blizzard: dark wood and gold. Royal, Emerald and Arcane are Blizzard with the hue turned
	-- (same lightness and saturation, so the same contrast), keeping the gold border.
	{ name = "Blizzard", opacity = 80, colors = { TopBarColor = { 30, 13, 0 }, SecondaryBarColor = { 51, 44, 39 }, MainWindowBackground = { 22, 10, 0 }, BottomBarColor = { 30, 13, 0 }, EnchantsButtonColor = { 64, 43, 23 }, EnchantsButtonColorInactive = { 23, 23, 23 }, BorderColor = { 135, 97, 54 }, MainButtonColor = { 64, 43, 23 }, SettingsWindowBackground = { 43, 22, 0 }, ScrollBarColors = { 116, 0, 0 } } },
	{ name = "Royal", opacity = 80, colors = { TopBarColor = { 0, 11, 30 }, SecondaryBarColor = { 39, 43, 51 }, MainWindowBackground = { 0, 7, 22 }, BottomBarColor = { 0, 11, 30 }, EnchantsButtonColor = { 23, 35, 64 }, EnchantsButtonColorInactive = { 23, 23, 23 }, BorderColor = { 135, 97, 54 }, MainButtonColor = { 23, 35, 64 }, SettingsWindowBackground = { 0, 12, 43 }, ScrollBarColors = { 0, 91, 116 } } },
	{ name = "Emerald", opacity = 80, colors = { TopBarColor = { 0, 30, 12 }, SecondaryBarColor = { 39, 51, 44 }, MainWindowBackground = { 0, 22, 9 }, BottomBarColor = { 0, 30, 12 }, EnchantsButtonColor = { 23, 64, 42 }, EnchantsButtonColorInactive = { 23, 23, 23 }, BorderColor = { 135, 97, 54 }, MainButtonColor = { 23, 64, 42 }, SettingsWindowBackground = { 0, 43, 21 }, ScrollBarColors = { 4, 116, 0 } } },
	{ name = "Arcane", opacity = 80, colors = { TopBarColor = { 17, 0, 30 }, SecondaryBarColor = { 46, 39, 51 }, MainWindowBackground = { 13, 0, 22 }, BottomBarColor = { 17, 0, 30 }, EnchantsButtonColor = { 48, 23, 64 }, EnchantsButtonColorInactive = { 23, 23, 23 }, BorderColor = { 135, 97, 54 }, MainButtonColor = { 48, 23, 64 }, SettingsWindowBackground = { 28, 0, 43 }, ScrollBarColors = { 15, 0, 116 } } },
	-- Slate: a calm, low-saturation blue-grey with a silver border, same lightness steps as Blizzard
	{ name = "Slate", opacity = 80, colors = { TopBarColor = { 10, 15, 20 }, SecondaryBarColor = { 43, 45, 47 }, MainWindowBackground = { 8, 11, 14 }, BottomBarColor = { 10, 15, 20 }, EnchantsButtonColor = { 37, 43, 50 }, EnchantsButtonColorInactive = { 23, 23, 23 }, BorderColor = { 140, 146, 156 }, MainButtonColor = { 37, 43, 50 }, SettingsWindowBackground = { 15, 21, 28 }, ScrollBarColors = { 52, 74, 98 } } },
}

-- Default colors, 0-1 like ProEnchantersOptions.Colors stores them (from the "Default" preset)
function PEDefaultColor(key)
	local rgb = PE_COLOR_PRESETS[1].colors[key]
	if rgb then
		return { rgb[1] / 255, rgb[2] / 255, rgb[3] / 255 }
	end
end

-- The color settings, in the order the Colors page lists them
PE_COLOR_SLOTS = {
	{ key = "TopBarColor", name = "Title bars", desc = "The bar at the top of each window." },
	{ key = "SecondaryBarColor", name = "Secondary bars", desc = "Customer and section bars." },
	{ key = "MainWindowBackground", name = "Main window background", desc = "Behind the work orders." },
	{ key = "BottomBarColor", name = "Bottom bars", desc = "The bar at the bottom of windows." },
	{ key = "EnchantsButtonColor", name = "Enchant buttons", desc = "Enchant buttons you can use." },
	{ key = "EnchantsButtonColorInactive", name = "Unavailable enchant buttons", desc = "Enchant buttons you can't use yet." },
	{ key = "BorderColor", name = "Window borders", desc = "The thin outline around windows." },
	{ key = "MainButtonColor", name = "Buttons", desc = "Regular buttons, like in Settings." },
	{ key = "SettingsWindowBackground", name = "Settings background", desc = "Behind Settings and its pages." },
	{ key = "ScrollBarColors", name = "Scroll bars and highlights", desc = "Scroll bars and their shades." },
}

-- Opens the game's color picker (color wheel). onChange runs while picking, onCancel with the old color.
local function PEOpenColorPicker(r, g, b, onChange, onCancel)
	if not ColorPickerFrame then return end
	-- above the ProEnchanters windows
	ColorPickerFrame:SetFrameStrata("FULLSCREEN_DIALOG")
	if ColorPickerFrame.SetupColorPickerAndShow then
		ColorPickerFrame:SetupColorPickerAndShow({
			r = r, g = g, b = b,
			hasOpacity = false,
			swatchFunc = function()
				onChange(ColorPickerFrame:GetColorRGB())
			end,
			cancelFunc = function(previous)
				if previous then onCancel(previous.r, previous.g, previous.b) end
			end,
		})
	else
		-- older color picker
		ColorPickerFrame.hasOpacity = false
		ColorPickerFrame.previousValues = { r, g, b }
		ColorPickerFrame.func = function() onChange(ColorPickerFrame:GetColorRGB()) end
		ColorPickerFrame.cancelFunc = function(previous)
			previous = previous or ColorPickerFrame.previousValues
			if previous then onCancel(previous.r or previous[1], previous.g or previous[2], previous.b or previous[3]) end
		end
		ColorPickerFrame:SetColorRGB(r, g, b)
		ColorPickerFrame:Hide()
		ColorPickerFrame:Show()
	end
end

function ProEnchantersCreateColorsFrame()
	local WIDTH, HEIGHT = 800, 615
	local colors = ProEnchantersOptions.Colors

	local ColorsFrame = CreateFrame("Frame", "ProEnchantersColorsFrame", UIParent, "BackdropTemplate")
	ColorsFrame:SetFrameStrata("FULLSCREEN")
	ColorsFrame:SetToplevel(true)
	ColorsFrame:SetSize(WIDTH, HEIGHT)
	ColorsFrame:SetPoint("TOP", 0, -300)
	ColorsFrame:SetMovable(true)
	ColorsFrame:EnableMouse(true)
	ColorsFrame:RegisterForDrag("LeftButton")
	ColorsFrame:SetScript("OnDragStart", ColorsFrame.StartMoving)
	ColorsFrame:SetScript("OnDragStop", function() ColorsFrame:StopMovingOrSizing() end)
	ColorsFrame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
	ColorsFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))
	ColorsFrame:Hide()

	local bgTexture = ColorsFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque))
	bgTexture:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", 0, -25)
	bgTexture:SetPoint("BOTTOMRIGHT", ColorsFrame, "BOTTOMRIGHT", 0, 0)

	local titleBg = ColorsFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque))
	titleBg:SetSize(WIDTH, 25)
	titleBg:SetPoint("TOP", ColorsFrame, "TOP", 0, 0)

	local titleHeader = ColorsFrame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Settings  >  Colors")

	local intro = ColorsFrame:CreateFontString(nil, "OVERLAY")
	intro:SetFontObject(UIFontBasic)
	intro:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", 20, -35)
	intro:SetWidth(WIDTH - 40)
	intro:SetJustifyH("LEFT")
	intro:SetText(GREY .. "Click a color to pick it, right-click to reset it, or type the numbers. " ..
		"The addon updates after a reload." .. ColorClose)

	local function to255(v) return math.floor((v or 0) * 255 + 0.5) end

	-- -----------------------------------------------------------------------
	-- Preview: a small mock of the addon's windows in the chosen colors
	-- -----------------------------------------------------------------------
	local PX = 470
	local previewHeader = ColorsFrame:CreateFontString(nil, "OVERLAY")
	previewHeader:SetFontObject(UIFontBasic)
	previewHeader:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", PX, -66)
	previewHeader:SetText(DARKORANGE .. "Preview" .. ColorClose)

	local preview = CreateFrame("Frame", nil, ColorsFrame, "BackdropTemplate")
	preview:SetSize(310, 330)
	preview:SetPoint("TOPLEFT", previewHeader, "BOTTOMLEFT", 0, -8)
	preview:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })

	local function box(layer, r, g, b, a)
		local t = preview:CreateTexture(nil, layer or "ARTWORK")
		if r then t:SetColorTexture(r, g, b, a or 1) end
		return t
	end
	local function label(text, anchorTo, point, x, y)
		local fs = preview:CreateFontString(nil, "OVERLAY")
		fs:SetFontObject(UIFontBasic)
		fs:SetPoint(point or "CENTER", anchorTo, point or "CENTER", x or 0, y or 0)
		fs:SetText(text)
		return fs
	end

	local world = box("BACKGROUND", 0.24, 0.33, 0.22) -- "the game world", so the transparency shows
	world:SetPoint("TOPLEFT", preview, "TOPLEFT", 1, -1)
	world:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", -1, 1)
	local worldStripe = box("BACKGROUND", 0.42, 0.38, 0.27)
	worldStripe:SetPoint("TOPLEFT", preview, "TOPLEFT", 1, -150)
	worldStripe:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", -1, 90)

	local p = {}
	p.top = box("BORDER") p.top:SetPoint("TOPLEFT", preview, "TOPLEFT", 1, -1) p.top:SetSize(308, 26)
	label("Pro Enchanters", p.top)
	p.body = box("BORDER") p.body:SetPoint("TOPLEFT", p.top, "BOTTOMLEFT", 0, 0) p.body:SetSize(308, 270)
	p.secondary = box("ARTWORK") p.secondary:SetPoint("TOPLEFT", p.body, "TOPLEFT", 10, -12) p.secondary:SetSize(262, 24)
	label("Newo Thiek - Work Order #12", p.secondary)
	p.enchant = box("ARTWORK") p.enchant:SetPoint("TOPLEFT", p.secondary, "BOTTOMLEFT", 0, -16) p.enchant:SetSize(124, 44)
	label("Boots -\nMinor Speed", p.enchant)
	p.inactive = box("ARTWORK") p.inactive:SetPoint("LEFT", p.enchant, "RIGHT", 14, 0) p.inactive:SetSize(124, 44)
	label(GREY .. "Chest -\nMajor Health" .. ColorClose, p.inactive)
	p.button = box("ARTWORK") p.button:SetPoint("TOPLEFT", p.enchant, "BOTTOMLEFT", 0, -16) p.button:SetSize(150, 26)
	label("Create Work Order", p.button)
	p.settings = box("ARTWORK") p.settings:SetPoint("TOPLEFT", p.button, "BOTTOMLEFT", 0, -16) p.settings:SetSize(262, 80)
	label("Settings window", p.settings, "TOPLEFT", 8, -8)
	p.tab = box("OVERLAY") p.tab:SetPoint("BOTTOMLEFT", p.settings, "BOTTOMLEFT", 8, 10) p.tab:SetSize(80, 22)
	label("Tab", p.tab)
	p.tabAccent = box("OVERLAY") p.tabAccent:SetPoint("TOPLEFT", p.tab, "TOPLEFT") p.tabAccent:SetSize(80, 2)
	p.scrollTrack = box("ARTWORK") p.scrollTrack:SetPoint("TOPRIGHT", p.body, "TOPRIGHT", -6, -12) p.scrollTrack:SetSize(14, 246)
	p.scrollThumb = box("OVERLAY") p.scrollThumb:SetPoint("TOP", p.scrollTrack, "TOP", 0, -30) p.scrollThumb:SetSize(14, 40)
	p.bottom = box("BORDER") p.bottom:SetPoint("TOPLEFT", p.body, "BOTTOMLEFT", 0, 0) p.bottom:SetSize(308, 32)
	label("Close", p.bottom, "LEFT", 10, 0)
	label("Settings", p.bottom, "RIGHT", -10, 0)

	local function rgb(key)
		local c = colors[key] or PEDefaultColor(key) or { 0, 0, 0 }
		return c[1], c[2], c[3]
	end

	local function UpdatePreview()
		local opacity = tonumber(colors.OpacityAmount) or 0.5
		preview:SetBackdropBorderColor(rgb("BorderColor"))
		p.top:SetColorTexture(rgb("TopBarColor"))
		local r, g, b = rgb("MainWindowBackground")
		p.body:SetColorTexture(r, g, b, opacity)
		p.secondary:SetColorTexture(rgb("SecondaryBarColor"))
		p.enchant:SetColorTexture(rgb("EnchantsButtonColor"))
		p.inactive:SetColorTexture(rgb("EnchantsButtonColorInactive"))
		p.button:SetColorTexture(rgb("MainButtonColor"))
		p.settings:SetColorTexture(rgb("SettingsWindowBackground"))
		p.bottom:SetColorTexture(rgb("BottomBarColor"))
		-- the scroll bar shades are worked out the same way as LoadColorVariables3
		local sr, sg, sb = rgb("ScrollBarColors")
		p.scrollThumb:SetColorTexture(sr, sg, sb, 1)
		p.scrollTrack:SetColorTexture(sr - sr / 2, sg - sg / 2, sb - sg / 2, 0.5)
		p.tab:SetColorTexture(sr - sr / 2, sg - sg / 2, sb - sg / 2, 0.5)
		p.tabAccent:SetColorTexture(math.min(1, sr + sr / 2), math.min(1, sg + sg / 2), math.min(1, sb + sb / 2), 1)
	end

	-- -----------------------------------------------------------------------
	-- The color list: a swatch per color, click for the color wheel
	-- -----------------------------------------------------------------------
	local changedText -- bottom bar note, set further down
	local rows = {}

	local function Changed()
		UpdatePreview()
		if changedText then
			changedText:SetText(YELLOW .. "Changed: click Reload to apply" .. ColorClose)
		end
	end

	local skipBox -- the box being typed in is not rewritten while you type
	local function SetColor(key, r, g, b)
		colors[key] = { r, g, b }
		local row = rows[key]
		if row then
			row.swatch.color:SetColorTexture(r, g, b, 1)
			for i, v in ipairs({ r, g, b }) do
				if row.boxes[i] ~= skipBox then
					row.boxes[i]:SetText(tostring(to255(v)))
				end
			end
		end
		Changed()
	end

	local BOXES_X = 290 -- where the R G B boxes start
	local previousRow
	local y = -66
	for _, slot in ipairs(PE_COLOR_SLOTS) do
		local key = slot.key
		local row = {}

		local swatch = CreateFrame("Button", nil, ColorsFrame, "BackdropTemplate")
		swatch:SetSize(40, 24)
		swatch:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", 20, y)
		swatch:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
		swatch:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
		swatch.color = swatch:CreateTexture(nil, "ARTWORK")
		swatch.color:SetPoint("TOPLEFT", swatch, "TOPLEFT", 2, -2)
		swatch.color:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", -2, 2)
		swatch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		swatch:SetScript("OnEnter", function(self)
			self:SetBackdropBorderColor(1, 0.82, 0, 1)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(slot.name)
			GameTooltip:AddLine(slot.desc, 1, 1, 1, true)
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Left-click: pick a color", 0.6, 0.6, 0.6)
			GameTooltip:AddLine("Right-click: back to the default", 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		swatch:SetScript("OnLeave", function(self)
			self:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
			GameTooltip:Hide()
		end)
		swatch:SetScript("OnClick", function(_, mouseButton)
			if mouseButton == "RightButton" then
				local d = PEDefaultColor(key)
				SetColor(key, d[1], d[2], d[3])
				return
			end
			local r, g, b = rgb(key)
			PEOpenColorPicker(r, g, b,
				function(nr, ng, nb) SetColor(key, nr, ng, nb) end,
				function(or_, og, ob) SetColor(key, or_, og, ob) end)
		end)
		row.swatch = swatch

		local name = ColorsFrame:CreateFontString(nil, "OVERLAY")
		name:SetFontObject(UIFontBasic)
		name:SetPoint("TOPLEFT", swatch, "TOPRIGHT", 10, 1)
		name:SetText(slot.name)
		row.name = name

		local desc = ColorsFrame:CreateFontString(nil, "OVERLAY")
		desc:SetFontObject("GameFontDisableSmall")
		desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
		desc:SetWidth(BOXES_X - 80)
		desc:SetJustifyH("LEFT")
		desc:SetText(slot.desc)

		-- R G B boxes (0-255) for fine tuning; they follow the color wheel and the wheel's result follows them
		row.boxes = {}
		for i, channel in ipairs({ "R", "G", "B" }) do
			local letter = ColorsFrame:CreateFontString(nil, "OVERLAY")
			letter:SetFontObject("GameFontDisableSmall")
			letter:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", BOXES_X + (i - 1) * 54, y - 6)
			letter:SetText(channel)

			local boxBg = ColorsFrame:CreateTexture(nil, "ARTWORK")
			boxBg:SetColorTexture(unpack(MainWindowBackgroundTrans))
			boxBg:SetSize(38, 22)
			boxBg:SetPoint("LEFT", letter, "RIGHT", 4, 0)

			local editBox = CreateFrame("EditBox", nil, ColorsFrame)
			editBox:SetSize(34, 20)
			editBox:SetPoint("CENTER", boxBg, "CENTER", 0, 0)
			editBox:SetAutoFocus(false)
			editBox:SetNumeric(true)
			editBox:SetMaxLetters(3)
			editBox:SetJustifyH("CENTER")
			editBox:SetFontObject("GameFontHighlight")
			editBox:SetFont(peFontString, FontSize, "")
			editBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
			editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
			editBox:SetScript("OnTabPressed", function(self)
				-- Tab: next box in the row, then the first box of the next row
				local nextBox = row.boxes[i + 1] or (row.nextRow and row.nextRow.boxes[1]) or rows[PE_COLOR_SLOTS[1].key].boxes[1]
				nextBox:SetFocus()
				nextBox:HighlightText()
			end)
			editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
			editBox:SetScript("OnTextChanged", function(self, userInput)
				if not userInput then return end
				local value = tonumber(self:GetText())
				if not value then return end -- empty while typing: leave the color alone
				if value > 255 then
					value = 255
					self:SetText("255")
				end
				local r, g, b = rgb(key)
				local channels = { r, g, b }
				channels[i] = value / 255
				skipBox = self
				SetColor(key, channels[1], channels[2], channels[3])
				skipBox = nil
			end)
			editBox:SetScript("OnEditFocusLost", function(self)
				-- an empty box goes back to the saved number
				local r, g, b = rgb(key)
				self:SetText(tostring(to255(({ r, g, b })[i])))
			end)
			row.boxes[i] = editBox
		end

		if previousRow then previousRow.nextRow = row end
		previousRow = row
		rows[key] = row
		y = y - 44
	end

	-- -----------------------------------------------------------------------
	-- Transparency (OpacityAmount): a slider instead of typing a percent
	-- -----------------------------------------------------------------------
	local opacityHeader = ColorsFrame:CreateFontString(nil, "OVERLAY")
	opacityHeader:SetFontObject(UIFontBasic)
	opacityHeader:SetPoint("TOPLEFT", ColorsFrame, "TOPLEFT", 20, y - 6)
	opacityHeader:SetText("Main window transparency")

	local slider = CreateFrame("Slider", nil, ColorsFrame)
	slider:SetOrientation("HORIZONTAL")
	slider:SetSize(200, 16)
	slider:SetPoint("LEFT", opacityHeader, "RIGHT", 14, 0)
	slider:SetMinMaxValues(0, 100)
	slider:SetValueStep(1)
	if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
	slider:EnableMouse(true)
	local track = slider:CreateTexture(nil, "BACKGROUND")
	track:SetColorTexture(unpack(ButtonDisabled))
	track:SetPoint("LEFT", slider, "LEFT", 0, 0)
	track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
	track:SetHeight(6)
	slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
	local thumb = slider:GetThumbTexture()
	thumb:SetSize(10, 16)
	thumb:SetVertexColor(unpack(ButtonHighlight))
	local opacityValue = ColorsFrame:CreateFontString(nil, "OVERLAY")
	opacityValue:SetFontObject(UIFontBasic)
	opacityValue:SetPoint("LEFT", slider, "RIGHT", 10, 0)
	slider:SetScript("OnValueChanged", function(_, value, userInput)
		value = math.floor(value + 0.5)
		opacityValue:SetText(value .. "%")
		local newOpacity = value / 100
		if math.abs((tonumber(colors.OpacityAmount) or 0.5) - newOpacity) > 0.001 then
			colors.OpacityAmount = newOpacity
			Changed()
		end
	end)

	-- -----------------------------------------------------------------------
	-- Presets
	-- -----------------------------------------------------------------------
	local presetHeader = ColorsFrame:CreateFontString(nil, "OVERLAY")
	presetHeader:SetFontObject(UIFontBasic)
	presetHeader:SetPoint("TOPLEFT", preview, "BOTTOMLEFT", 0, -14)
	presetHeader:SetText(DARKORANGE .. "Presets" .. ColorClose)

	local function ApplyPreset(preset)
		for key, v in pairs(preset.colors) do
			SetColor(key, v[1] / 255, v[2] / 255, v[3] / 255)
		end
		slider:SetValue(preset.opacity)
	end

	-- A preset button in the preset's own title bar color (dark text on a light bar)
	local function PresetButton(index, text)
		local col, line = (index - 1) % 4, math.floor((index - 1) / 4)
		local presetButton = CreateFrame("Button", nil, ColorsFrame, "BackdropTemplate")
		presetButton:SetSize(72, 24)
		presetButton:SetPoint("TOPLEFT", presetHeader, "BOTTOMLEFT", col * 78, -8 - line * 30)
		presetButton:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
		presetButton:SetBackdropBorderColor(0, 0, 0, 0.6)
		presetButton.bg = presetButton:CreateTexture(nil, "BACKGROUND")
		presetButton.bg:SetPoint("TOPLEFT", presetButton, "TOPLEFT", 1, -1)
		presetButton.bg:SetPoint("BOTTOMRIGHT", presetButton, "BOTTOMRIGHT", -1, 1)
		presetButton:SetText(text)
		presetButton:GetFontString():SetFont(peFontString, FontSize, "")
		presetButton:SetNormalFontObject("GameFontHighlight")
		presetButton.label = text
		-- color: { r, g, b } 0-255, the preset's title bar
		function presetButton:SetBarColor(color)
			local r, g, b = color[1], color[2], color[3]
			self.bg:SetColorTexture(r / 255, g / 255, b / 255, 1)
			local light = (0.299 * r + 0.587 * g + 0.114 * b) > 140
			self:SetText((light and "|cff111111" or "|cffffffff") .. self.label .. "|r")
		end
		presetButton:HookScript("OnEnter", function(self)
			self:SetBackdropBorderColor(1, 0.82, 0, 1)
		end)
		presetButton:HookScript("OnLeave", function(self)
			self:SetBackdropBorderColor(0, 0, 0, 0.6)
		end)
		return presetButton
	end

	for i, preset in ipairs(PE_COLOR_PRESETS) do
		local presetButton = PresetButton(i, preset.name)
		presetButton:SetBarColor(preset.colors.TopBarColor)
		presetButton:SetScript("OnClick", function() ApplyPreset(preset) end)
	end

	-- Custom, on its own row under the presets: left-click applies your own saved colors,
	-- right-click saves the current colors as them
	local customButton = PresetButton(1, "Custom  (right-click to save)")
	local presetRows = math.ceil(#PE_COLOR_PRESETS / 4)
	customButton:ClearAllPoints()
	customButton:SetPoint("TOPLEFT", presetHeader, "BOTTOMLEFT", 0, -8 - presetRows * 30 - 6)
	customButton:SetWidth(4 * 78 - 6)
	customButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local function UpdateCustomButton()
		local custom = ProEnchantersOptions.CustomColors
		customButton:SetBarColor(custom and custom.colors and custom.colors.TopBarColor or { 70, 70, 70 })
	end
	customButton:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			local saved = { name = "Custom", opacity = math.floor((tonumber(colors.OpacityAmount) or 0.5) * 100 + 0.5), colors = {} }
			for _, slot in ipairs(PE_COLOR_SLOTS) do
				local r, g, b = rgb(slot.key)
				saved.colors[slot.key] = { to255(r), to255(g), to255(b) }
			end
			ProEnchantersOptions.CustomColors = saved
			UpdateCustomButton()
			print("|cFF800080ProEnchanters|r: saved your current colors as your Custom colors.")
		elseif ProEnchantersOptions.CustomColors then
			ApplyPreset(ProEnchantersOptions.CustomColors)
		else
			print("|cFF800080ProEnchanters|r: no Custom colors yet. Right-click Custom to save the current colors as them.")
		end
	end)
	customButton:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Custom")
		GameTooltip:AddLine("Left-click: use your saved Custom colors", 1, 1, 1)
		GameTooltip:AddLine("Right-click: save the current colors as your Custom colors", 1, 1, 1)
		if not ProEnchantersOptions.CustomColors then
			GameTooltip:AddLine("Nothing saved yet.", 0.6, 0.6, 0.6)
		end
		GameTooltip:Show()
	end)
	customButton:HookScript("OnLeave", function() GameTooltip:Hide() end)
	UpdateCustomButton()

	-- -----------------------------------------------------------------------
	-- Bottom bar
	-- -----------------------------------------------------------------------
	-- 1 pixel in from the edges, so the window border stays visible around the bar
	local closeBg = ColorsFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque))
	closeBg:SetSize(WIDTH - 2, 24)
	closeBg:SetPoint("BOTTOMLEFT", ColorsFrame, "BOTTOMLEFT", 1, 1)

	local backButton = CreateFrame("Button", nil, ColorsFrame)
	backButton:SetSize(130, 25)
	backButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0)
	backButton:SetText("< Back to Settings")
	backButton:GetFontString():SetFont(peFontString, FontSize, "")
	backButton:SetNormalFontObject("GameFontHighlight")
	backButton:SetHighlightFontObject("GameFontNormal")
	backButton:SetScript("OnClick", function()
		ColorsFrame:Hide()
		if ProEnchantersOptionsFrame then
			ProEnchantersOptionsFrame:Show()
		end
	end)

	local reloadBg = ColorsFrame:CreateTexture(nil, "OVERLAY", nil, 1)
	reloadBg:SetColorTexture(unpack(ButtonStandardAndThumb))
	reloadBg:SetSize(130, 21)
	reloadBg:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 2)
	local reloadButton = CreateFrame("Button", nil, ColorsFrame)
	reloadButton:SetSize(130, 21)
	reloadButton:SetPoint("CENTER", reloadBg, "CENTER", 0, 0)
	reloadButton:SetText("Reload to apply")
	reloadButton:GetFontString():SetFont(peFontString, FontSize, "")
	reloadButton:SetNormalFontObject("GameFontHighlight")
	reloadButton:SetHighlightFontObject("GameFontNormal")
	reloadButton:SetScript("OnClick", function() ReloadUI() end)

	changedText = ColorsFrame:CreateFontString(nil, "OVERLAY")
	changedText:SetFontObject(UIFontBasic)
	changedText:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 6)

	-- Every time it opens: show the saved colors
	ColorsFrame:SetScript("OnShow", function()
		colors = ProEnchantersOptions.Colors
		for _, slot in ipairs(PE_COLOR_SLOTS) do
			local r, g, b = rgb(slot.key)
			rows[slot.key].swatch.color:SetColorTexture(r, g, b, 1)
			for i, v in ipairs({ r, g, b }) do
				rows[slot.key].boxes[i]:SetText(tostring(to255(v)))
			end
		end
		slider:SetValue(math.floor((tonumber(colors.OpacityAmount) or 0.5) * 100 + 0.5))
		UpdatePreview()
		changedText:SetText(STEELBLUE .. "Colors apply to the addon after a reload" .. ColorClose)
	end)
	ColorsFrame:SetScript("OnHide", function()
		if ColorPickerFrame and ColorPickerFrame:IsShown() then
			ColorPickerFrame:Hide()
		end
	end)

	return ColorsFrame
end

function ProEnchantersCreateSoundsFrame()
	local SoundsFrame = CreateFrame("Frame", "ProEnchantersSoundsFrame", UIParent, "BackdropTemplate")
	SoundsFrame:SetFrameStrata("FULLSCREEN")
	SoundsFrame:SetSize(800, 350) -- Adjust height as needed
	SoundsFrame:SetPoint("TOP", 0, -300)
	SoundsFrame:SetMovable(true)
	SoundsFrame:EnableMouse(true)
	SoundsFrame:RegisterForDrag("LeftButton")
	SoundsFrame:SetScript("OnDragStart", SoundsFrame.StartMoving)
	SoundsFrame:SetScript("OnDragStop", function()
		SoundsFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	SoundsFrame:SetBackdrop(backdrop)
	SoundsFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))
	SoundsFrame:Hide()

	-- Create a full background texture
	local bgTexture = SoundsFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(800, 325)
	bgTexture:SetPoint("TOP", SoundsFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = SoundsFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(800, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", SoundsFrame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Sound Settings")

	local InstructionsHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", titleBg, "BOTTOM", 0, -10)
	InstructionsHeader:SetText(DARKORANGE .. "All sounds are played through the 'Master' channel." .. ColorClose)

	local PartyJoinHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	PartyJoinHeader:SetFontObject(UIFontBasic)
	PartyJoinHeader:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 85, -40)
	PartyJoinHeader:SetText("Party Join Sound")

	-- Work While Closed Checkbox
	local EnablePartyJoinSoundCb = CreateFrame("CheckButton", nil, SoundsFrame, "ChatConfigCheckButtonTemplate")
	EnablePartyJoinSoundCb:SetPoint("LEFT", PartyJoinHeader, "RIGHT", 10, 0)
	EnablePartyJoinSoundCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnablePartyJoinSoundCb:SetHitRectInsets(0, 0, 0, 0)
	EnablePartyJoinSoundCb:SetChecked(ProEnchantersOptions["EnablePartyJoinSound"])
	EnablePartyJoinSoundCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["EnablePartyJoinSound"] = self:GetChecked()
	end)

	local PotentialCustomerHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	PotentialCustomerHeader:SetFontObject(UIFontBasic)
	PotentialCustomerHeader:SetPoint("LEFT", PartyJoinHeader, "RIGHT", 150, 0)
	PotentialCustomerHeader:SetText("Potential Customer Sound")

	-- Work While Closed Checkbox
	local EnablePotentialCustomerSoundCb = CreateFrame("CheckButton", nil, SoundsFrame, "ChatConfigCheckButtonTemplate")
	EnablePotentialCustomerSoundCb:SetPoint("LEFT", PotentialCustomerHeader, "RIGHT", 10, 0)
	EnablePotentialCustomerSoundCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnablePotentialCustomerSoundCb:SetHitRectInsets(0, 0, 0, 0)
	EnablePotentialCustomerSoundCb:SetChecked(ProEnchantersOptions["EnablePotentialCustomerSound"])
	EnablePotentialCustomerSoundCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["EnablePotentialCustomerSound"] = self:GetChecked()
	end)

	local NewTradeHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	NewTradeHeader:SetFontObject(UIFontBasic)
	NewTradeHeader:SetPoint("LEFT", PotentialCustomerHeader, "RIGHT", 150, 0)
	NewTradeHeader:SetText("New Trade Sound")

	-- Work While Closed Checkbox
	local EnableNewTradeSoundCb = CreateFrame("CheckButton", nil, SoundsFrame, "ChatConfigCheckButtonTemplate")
	EnableNewTradeSoundCb:SetPoint("LEFT", NewTradeHeader, "RIGHT", 10, 0)
	EnableNewTradeSoundCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	EnableNewTradeSoundCb:SetHitRectInsets(0, 0, 0, 0)
	EnableNewTradeSoundCb:SetChecked(ProEnchantersOptions["EnableNewTradeSound"])
	EnableNewTradeSoundCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["EnableNewTradeSound"] = self:GetChecked()
	end)

	-- Create drop down selector for sound

	local allSounds = LSM:List('sound')

	local defaultValPartyJoin = ProEnchantersOptions["PartyJoinSound"]

	local partyjoin_opts = {
		['name'] = 'partyjoinsound',
		['parent'] = SoundsFrame,
		['title'] = defaultValPartyJoin,
		['items'] = allSounds,
		['defaultVal'] = defaultValPartyJoin,
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			ProEnchantersOptions["PartyJoinSound"] = dropdown_val
			PESound(ProEnchantersOptions["PartyJoinSound"])
		end
	}

	local PartyJoinDD = createScrollableDropdown(partyjoin_opts)
	PartyJoinDD:SetPoint("TOP", PartyJoinHeader, "BOTTOM", -20, -5)

	local defaultValPotentialCustomer = ProEnchantersOptions["PotentialCustomerSound"]

	local potentialcustomer_opts = {
		['name'] = 'partyjoinsound',
		['parent'] = SoundsFrame,
		['title'] = defaultValPotentialCustomer,
		['items'] = allSounds,
		['defaultVal'] = defaultValPotentialCustomer,
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			ProEnchantersOptions["PotentialCustomerSound"] = dropdown_val
			PESound(ProEnchantersOptions["PotentialCustomerSound"])
		end
	}

	local PotentialCustomerDD = createScrollableDropdown(potentialcustomer_opts)
	PotentialCustomerDD:SetPoint("TOP", PotentialCustomerHeader, "BOTTOM", -10, -5)

	local defaultValNewTrade = ProEnchantersOptions["NewTradeSound"]

	local newtrade_opts = {
		['name'] = 'newtradesound',
		['parent'] = SoundsFrame,
		['title'] = defaultValNewTrade,
		['items'] = allSounds,
		['defaultVal'] = defaultValNewTrade,
		['changeFunc'] = function(dropdown_frame, dropdown_val)
			ProEnchantersOptions["NewTradeSound"] = dropdown_val
			PESound(ProEnchantersOptions["NewTradeSound"])
		end
	}

	local NewTradeDD = createScrollableDropdown(newtrade_opts)
	NewTradeDD:SetPoint("TOP", NewTradeHeader, "BOTTOM", 0, -5)


	-- Create a close button background
	local closeBg = SoundsFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(800 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", SoundsFrame, "BOTTOMLEFT", 1, 1)


	local closeButton2 = CreateFrame("Button", nil, SoundsFrame)
	closeButton2:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton2:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton2:SetText("Close")
	local closeButtonText2 = closeButton2:GetFontString()
	closeButtonText2:SetFont(peFontString, FontSize, "")
	closeButton2:SetNormalFontObject("GameFontHighlight")
	closeButton2:SetHighlightFontObject("GameFontNormal")
	closeButton2:SetScript("OnClick", function()
		SoundsFrame:Hide()
		ProEnchantersOptionsFrame:Show()
	end)

	-- Help Reminder
	local helpReminderHeader = SoundsFrame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	-- SoundsFrame On Show Script
	SoundsFrame:SetScript("OnShow", function()
	end)

	SoundsFrame:SetScript("OnHide", function()
	end)

	return SoundsFrame
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--- Pop up Frame Creation

function ProEnchantersCreatePopupFrame()
	local PopupFrame = CreateFrame("Frame", "ProEnchantersPopupFrame", UIParent, "BackdropTemplate")
	PopupFrame:SetFrameStrata("TOOLTIP")
	PopupFrame:SetSize(600, 140) -- Adjust height as needed
	PopupFrame:SetPoint("TOP", 0, -200)
	PopupFrame:SetMovable(true)
	PopupFrame:EnableMouse(true)
	PopupFrame:RegisterForDrag("LeftButton")
	PopupFrame:SetScript("OnDragStart", PopupFrame.StartMoving)
	PopupFrame:SetScript("OnDragStop", function()
		PopupFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	PopupFrame:SetBackdrop(backdrop)
	PopupFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	PopupFrame:Hide()

	-- Create a full background texture
	local bgTexture = PopupFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(600, 115)
	bgTexture:SetPoint("TOP", PopupFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = PopupFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(600 - 2, 24)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", PopupFrame, "TOP", 0, -1)

	-- Create a title
	local popupName = PopupFrame:CreateFontString(nil, "OVERLAY")
	popupName:SetFontObject(UIFontBasic)
	popupName:SetPoint("TOP", titleBg, "TOP", 0, -8)
	popupName:SetText("No Popups - Pro Enchanters")
	PopupFrame.popupName = popupName

	-- Create a Popup number display
	local popupNumber = PopupFrame:CreateFontString(nil, "OVERLAY")
	popupNumber:SetFontObject(UIFontBasic)
	popupNumber:SetPoint("TOPRIGHT", titleBg, "TOPRIGHT", -5, -8)
	popupNumber:SetText("0")
	PopupFrame.popupNumber = popupNumber

	------- No Popup
	local NoPopupsText = PopupFrame:CreateFontString(nil, "OVERLAY")
	NoPopupsText:SetFontObject("GameFontHighlight")
	NoPopupsText:SetPoint("TOP", bgTexture, "TOP", 0, -10)
	NoPopupsText:SetText("No pop up to display")
	NoPopupsText:SetFont(peFontString, FontSize + 2, "")
	PopupFrame.NoPopupsText = NoPopupsText
	NoPopupsText:Show() -- Hide during testing for now

	------- Invite
	local playerToInvite = PopupFrame:CreateFontString(nil, "OVERLAY")
	playerToInvite:SetFontObject("GameFontHighlight")
	playerToInvite:SetPoint("TOP", bgTexture, "TOP", 0, -10)
	playerToInvite:SetText("Players Name")
	playerToInvite:SetFont(peFontString, FontSize + 2, "")
	playerToInvite:Hide()
	PopupFrame.playerToInvite = playerToInvite

	local playerToInviteMsg = PopupFrame:CreateFontString(nil, "OVERLAY")
	playerToInviteMsg:SetFontObject("GameFontHighlight")
	playerToInviteMsg:SetPoint("TOP", playerToInvite, "BOTTOM", 0, -10)
	playerToInviteMsg:SetText("msg")
	playerToInviteMsg:SetWidth(590)
	playerToInviteMsg:SetFont(peFontString, FontSize + 2, "")
	playerToInviteMsg:Hide()
	PopupFrame.playerToInviteMsg = playerToInviteMsg

	local inviteFrames = {playerToInvite, playerToInviteMsg}

	local function popupHideInvFrames(show)
		if show == "Show" then 
			for i, f in ipairs(inviteFrames) do
				f:Show()
			end
		else
			for i, f in ipairs(inviteFrames) do
				f:Hide()
			end
		end
	end

	PopupFrame.HideInvFrames = popupHideInvFrames

	------- Custom Request

	local customRequestCenter = PopupFrame:CreateFontString(nil, "OVERLAY")
	customRequestCenter:SetFontObject("GameFontHighlight")
	customRequestCenter:SetPoint("TOP", bgTexture, "TOP", 0, -10)
	customRequestCenter:SetText(":")
	customRequestCenter:SetFont(peFontString, FontSize + 2, "")
	customRequestCenter:Hide()
	PopupFrame.customRequestCenter = customRequestCenter
	
	local customRequestHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	customRequestHeader:SetFontObject("GameFontHighlight")
	customRequestHeader:SetPoint("RIGHT", customRequestCenter, "LEFT", -2, 0)
	customRequestHeader:SetText("Custom request for")
	customRequestHeader:SetFont(peFontString, FontSize + 2, "")
	customRequestHeader:Hide()
	PopupFrame.customRequestHeader = customRequestHeader

	local customerNameCusReq = PopupFrame:CreateFontString(nil, "OVERLAY")
	customerNameCusReq:SetFontObject("GameFontHighlight")
	customerNameCusReq:SetPoint("LEFT", customRequestCenter, "RIGHT", 5, 0)
	customerNameCusReq:SetText("Players Name")
	customerNameCusReq:SetFont(peFontString, FontSize + 2, "")
	customerNameCusReq:Hide()
	PopupFrame.customerNameCusReq = customerNameCusReq

	local customRequestEditBox = CreateFrame("EditBox", nil, PopupFrame)
	customRequestEditBox:SetSize(580, 20)
	customRequestEditBox:SetPoint("TOP", customRequestCenter, "BOTTOM", 0, -8)
	customRequestEditBox:SetAutoFocus(false)
	customRequestEditBox:SetNumeric(false)
	--customRequestEditBox:SetMaxLetters(3)
	--customRequestEditBox:SetMultiLine(false)
	customRequestEditBox:EnableMouse(true)
	customRequestEditBox:EnableKeyboard(true)
	customRequestEditBox:SetFontObject("GameFontHighlight")
	customRequestEditBox:SetFont(peFontString, FontSize, "")
	customRequestEditBox:SetText("")
	customRequestEditBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	customRequestEditBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	--customRequestEditBox:SetScript("OnTextChanged", function() end)
	PopupFrame.customRequestEditBox = customRequestEditBox

	local customRequestEditBoxBg = PopupFrame:CreateTexture(nil, "OVERLAY")
	customRequestEditBoxBg:SetColorTexture(unpack(BorderColorTrans)) -- Set RGBA values for your preferred color and alpha                             -- Adjust size as needed
	customRequestEditBoxBg:SetPoint("TOPLEFT", customRequestEditBox, "TOPLEFT", -2, 2)
	customRequestEditBoxBg:SetPoint("BOTTOMRIGHT", customRequestEditBox, "BOTTOMRIGHT", 2, -2)

	local cusReqFrames = {customRequestCenter, customRequestHeader, customerNameCusReq, customRequestEditBox, customRequestEditBoxBg}

	local function popupHideCusReqFrames(show)
		if show == "Show" then 
			for i, f in ipairs(cusReqFrames) do
				f:Show()
			end
		else
			for i, f in ipairs(cusReqFrames) do
				f:Hide()
			end
		end
	end

	PopupFrame.HideCusReqFrames = popupHideCusReqFrames
	popupHideCusReqFrames()


	------- Delayed Work Order

	local playerForDelayedWO = PopupFrame:CreateFontString(nil, "OVERLAY")
	playerForDelayedWO:SetFontObject("GameFontHighlight")
	playerForDelayedWO:SetPoint("TOP", bgTexture, "TOP", 0, -10)
	playerForDelayedWO:SetText("Players Name")
	playerForDelayedWO:SetFont(peFontString, FontSize + 2, "")
	playerForDelayedWO:Hide()
	PopupFrame.playerForDelayedWO = playerForDelayedWO

	local playerForDelayedWOMsg = PopupFrame:CreateFontString(nil, "OVERLAY")
	playerForDelayedWOMsg:SetFontObject("GameFontHighlight")
	playerForDelayedWOMsg:SetPoint("TOP", playerForDelayedWO, "BOTTOM", 0, -10)
	playerForDelayedWOMsg:SetText("Create work order?")
	playerForDelayedWOMsg:SetWidth(590)
	playerForDelayedWOMsg:SetFont(peFontString, FontSize + 2, "")
	playerForDelayedWOMsg:Hide()
	PopupFrame.playerForDelayedWOMsg = playerForDelayedWOMsg

	local delayedWOFrames = {playerForDelayedWO, playerForDelayedWOMsg}

	local function popupHideDelayedWOFrames(show)
		if show == "Show" then 
			for i, f in ipairs(delayedWOFrames) do
				f:Show()
			end
		else
			for i, f in ipairs(delayedWOFrames) do
				f:Hide()
			end
		end
	end

	PopupFrame.HideDelayedWOFrames = popupHideDelayedWOFrames


	------- Expense 
	
	local expenseFrameCenter = PopupFrame:CreateFontString(nil, "OVERLAY")
	expenseFrameCenter:SetFontObject("GameFontHighlight")
	expenseFrameCenter:SetPoint("TOP", bgTexture, "TOP", 0, -10)
	expenseFrameCenter:SetText(":")
	expenseFrameCenter:SetFont(peFontString, FontSize + 2, "")
	expenseFrameCenter:Hide()
	PopupFrame.expenseFrameCenter = expenseFrameCenter
	
	local expenseFrameHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	expenseFrameHeader:SetFontObject("GameFontHighlight")
	expenseFrameHeader:SetPoint("RIGHT", expenseFrameCenter, "LEFT", -2, 0)
	expenseFrameHeader:SetText("Add Expense For")
	expenseFrameHeader:SetFont(peFontString, FontSize + 2, "")
	expenseFrameHeader:Hide()
	PopupFrame.expenseFrameHeader = expenseFrameHeader

	local customerNameExpense = PopupFrame:CreateFontString(nil, "OVERLAY")
	customerNameExpense:SetFontObject("GameFontHighlight")
	customerNameExpense:SetPoint("LEFT", expenseFrameCenter, "RIGHT", 5, 0)
	customerNameExpense:SetText("Players Name")
	customerNameExpense:SetFont(peFontString, FontSize + 2, "")
	customerNameExpense:Hide()
	PopupFrame.customerNameExpense = customerNameExpense

	local expenseEditBoxS = CreateFrame("EditBox", nil, PopupFrame)
	expenseEditBoxS:SetSize(30, 20)
	expenseEditBoxS:SetPoint("TOP", expenseFrameCenter, "BOTTOM", 0, -8)
	expenseEditBoxS:SetAutoFocus(false)
	expenseEditBoxS:SetNumeric(true)
	expenseEditBoxS:SetMaxLetters(2)
	expenseEditBoxS:SetMultiLine(false)
	expenseEditBoxS:EnableMouse(true)
	expenseEditBoxS:EnableKeyboard(true)
	expenseEditBoxS:SetFontObject("GameFontHighlight")
	expenseEditBoxS:SetFont(peFontString, FontSize, "")
	expenseEditBoxS:SetText("")
	expenseEditBoxS:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	expenseEditBoxS:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	--expenseEditBox:SetScript("OnTextChanged", function() end)
	PopupFrame.expenseEditBoxS = expenseEditBoxS

	local expenseSilverHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	expenseSilverHeader:SetFontObject("GameFontHighlight")
	expenseSilverHeader:SetPoint("RIGHT", expenseEditBoxS, "LEFT", -2, 0)
	expenseSilverHeader:SetText("Silver:")
	expenseSilverHeader:SetFont(peFontString, FontSize + 2, "")
	expenseSilverHeader:Hide()
	PopupFrame.expenseSilverHeader = expenseSilverHeader

	local expenseEditBoxSBg = PopupFrame:CreateTexture(nil, "OVERLAY")
	expenseEditBoxSBg:SetColorTexture(unpack(BorderColorTrans)) -- Set RGBA values for your preferred color and alpha                             -- Adjust size as needed
	expenseEditBoxSBg:SetPoint("TOPLEFT", expenseEditBoxS, "TOPLEFT", -2, 2)
	expenseEditBoxSBg:SetPoint("BOTTOMRIGHT", expenseEditBoxS, "BOTTOMRIGHT", 2, -2)

	local expenseEditBoxG = CreateFrame("EditBox", nil, PopupFrame)
	expenseEditBoxG:SetSize(30, 20)
	expenseEditBoxG:SetPoint("RIGHT", expenseSilverHeader, "LEFT", -15, 0)
	expenseEditBoxG:SetAutoFocus(false)
	expenseEditBoxG:SetNumeric(true)
	expenseEditBoxG:SetMaxLetters(4)
	expenseEditBoxG:SetMultiLine(false)
	expenseEditBoxG:EnableMouse(true)
	expenseEditBoxG:EnableKeyboard(true)
	expenseEditBoxG:SetFontObject("GameFontHighlight")
	expenseEditBoxG:SetFont(peFontString, FontSize, "")
	expenseEditBoxG:SetText("")
	expenseEditBoxG:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	expenseEditBoxG:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	--expenseEditBox:SetScript("OnTextChanged", function() end)
	PopupFrame.expenseEditBoxG = expenseEditBoxG

	local expenseGoldHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	expenseGoldHeader:SetFontObject("GameFontHighlight")
	expenseGoldHeader:SetPoint("RIGHT", expenseEditBoxG, "LEFT", -2, 0)
	expenseGoldHeader:SetText("Gold:")
	expenseGoldHeader:SetFont(peFontString, FontSize + 2, "")
	expenseGoldHeader:Hide()
	PopupFrame.expenseGoldHeader = expenseGoldHeader

	local expenseEditBoxGBg = PopupFrame:CreateTexture(nil, "OVERLAY")
	expenseEditBoxGBg:SetColorTexture(unpack(BorderColorTrans)) -- Set RGBA values for your preferred color and alpha                             -- Adjust size as needed
	expenseEditBoxGBg:SetPoint("TOPLEFT", expenseEditBoxG, "TOPLEFT", -2, 2)
	expenseEditBoxGBg:SetPoint("BOTTOMRIGHT", expenseEditBoxG, "BOTTOMRIGHT", 2, -2)

	local expenseCopperHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	expenseCopperHeader:SetFontObject("GameFontHighlight")
	expenseCopperHeader:SetPoint("LEFT", expenseEditBoxS, "RIGHT", 15, 0)
	expenseCopperHeader:SetText("Copper:")
	expenseCopperHeader:SetFont(peFontString, FontSize + 2, "")
	expenseCopperHeader:Hide()
	PopupFrame.expenseCopperHeader = expenseCopperHeader

	local expenseEditBoxC = CreateFrame("EditBox", nil, PopupFrame)
	expenseEditBoxC:SetSize(30, 20)
	expenseEditBoxC:SetPoint("LEFT", expenseCopperHeader, "RIGHT", 1, 0)
	expenseEditBoxC:SetAutoFocus(false)
	expenseEditBoxC:SetNumeric(true)
	expenseEditBoxC:SetMaxLetters(2)
	expenseEditBoxC:SetMultiLine(false)
	expenseEditBoxC:EnableMouse(true)
	expenseEditBoxC:EnableKeyboard(true)
	expenseEditBoxC:SetFontObject("GameFontHighlight")
	expenseEditBoxC:SetFont(peFontString, FontSize, "")
	expenseEditBoxC:SetText("")
	expenseEditBoxC:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	expenseEditBoxC:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	--expenseEditBox:SetScript("OnTextChanged", function() end)
	PopupFrame.expenseEditBoxC = expenseEditBoxC

	local expenseEditBoxCBg = PopupFrame:CreateTexture(nil, "OVERLAY")
	expenseEditBoxCBg:SetColorTexture(unpack(BorderColorTrans)) -- Set RGBA values for your preferred color and alpha                             -- Adjust size as needed
	expenseEditBoxCBg:SetPoint("TOPLEFT", expenseEditBoxC, "TOPLEFT", -2, 2)
	expenseEditBoxCBg:SetPoint("BOTTOMRIGHT", expenseEditBoxC, "BOTTOMRIGHT", 2, -2)

	local expenseFrames = {expenseFrameCenter, expenseFrameHeader, customerNameExpense, expenseEditBoxS, expenseSilverHeader, expenseEditBoxSBg, expenseEditBoxG, expenseGoldHeader, expenseEditBoxGBg,expenseEditBoxC, expenseCopperHeader, expenseEditBoxCBg}

	local function popupHideExpenseFrames(show)
		if show == "Show" then 
			for i, f in ipairs(expenseFrames) do
				f:Show()
			end
		else
			for i, f in ipairs(expenseFrames) do
				f:Hide()
			end
		end
	end

	PopupFrame.HideExpenseFrames = popupHideExpenseFrames
	popupHideExpenseFrames()

	-- Create a close button background
	local closeBg = PopupFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(600 - 2, 24)  -- Adjust size as needed
	closeBg:SetPoint("BOTTOM", PopupFrame, "BOTTOM", 0, 1)

	local button1 = CreateFrame("Button", nil, PopupFrame)
	button1:SetSize(60, 15)                                 -- Adjust size as needed
	button1:SetPoint("BOTTOM", closeBg, "TOP", -70, 5) -- Adjust position as needed
	button1:SetText("Accept")
	button1:SetNormalFontObject("GameFontHighlight")
	button1:SetHighlightFontObject("GameFontNormal")
	button1:SetScript("OnClick", function()
		local index = tonumber(popupNumber:GetText())
		PEPopupButtonHandler(index, 1)
	end)

	PopupFrame.button1 = button1

	local button1Bg = PopupFrame:CreateTexture(nil, "OVERLAY")
	button1Bg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	button1Bg:SetSize(150, 25)                            -- Adjust size as needed
	button1Bg:SetPoint("TOPLEFT", button1, "TOPLEFT", 0, 0)
	button1Bg:SetPoint("BOTTOMRIGHT", button1, "BOTTOMRIGHT", 0, 0)
	PopupFrame.button1Bg = button1Bg

	local button2 = CreateFrame("Button", nil, PopupFrame)
	button2:SetSize(60, 15)                                 -- Adjust size as needed
	button2:SetPoint("LEFT", button1, "RIGHT", 10, 0) -- Adjust position as needed
	button2:SetText("Cancel")
	button2:SetNormalFontObject("GameFontHighlight")
	button2:SetHighlightFontObject("GameFontNormal")
	button2:SetScript("OnClick", function()
		local index = tonumber(popupNumber:GetText())
		PEPopupButtonHandler(index, 2)
	end)
	PopupFrame.button2 = button2

	local button2Bg = PopupFrame:CreateTexture(nil, "OVERLAY")
	button2Bg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	button2Bg:SetSize(150, 25)                            -- Adjust size as needed
	button2Bg:SetPoint("TOPLEFT", button2, "TOPLEFT", 0, 0)
	button2Bg:SetPoint("BOTTOMRIGHT", button2, "BOTTOMRIGHT", 0, 0)
	PopupFrame.button2Bg = button2Bg

	local button3 = CreateFrame("Button", nil, PopupFrame)
	button3:SetSize(60, 15)                                 -- Adjust size as needed
	button3:SetPoint("LEFT", button2, "RIGHT", 10, 0) -- Adjust position as needed
	button3:SetText("Other")
	button3:SetNormalFontObject("GameFontHighlight")
	button3:SetHighlightFontObject("GameFontNormal")
	button3:SetScript("OnClick", function()
		local index = tonumber(popupNumber:GetText())
		PEPopupButtonHandler(index, 3)
	end)
	PopupFrame.button3 = button3

	local button3Bg = PopupFrame:CreateTexture(nil, "OVERLAY")
	button3Bg:SetColorTexture(unpack(MainButtonColorOpaque)) -- Set RGBA values for your preferred color and alpha
	button3Bg:SetSize(150, 25)                            -- Adjust size as needed
	button3Bg:SetPoint("TOPLEFT", button3, "TOPLEFT", 0, 0)
	button3Bg:SetPoint("BOTTOMRIGHT", button3, "BOTTOMRIGHT", 0, 0)
	PopupFrame.button3Bg = button3Bg

	local buttonFrames = {button1, button1Bg, button2, button2Bg, button3, button3Bg}

	local function popupHideButtonFrames(show)
		if show == "Show" then 
			for i, f in ipairs(buttonFrames) do
				f:Show()
			end
		else
			for i, f in ipairs(buttonFrames) do
				f:Hide()
			end
		end
	end
	popupHideButtonFrames()

	PopupFrame.HideButtonFrames = popupHideButtonFrames

	local function popupChangeButtonFrames(popupType)
		if popupType == "invite" then
			popupHideButtonFrames("Show")
			button1:SetText("Invite")
			button2:SetText("Cancel")
			button3:SetText("Ignore")

		elseif popupType == "cusreq" then
			popupHideButtonFrames("Show")
			button1:SetText("Accept")
			button3:SetText("Cancel")
			button2:Hide()
			button2Bg:Hide()

		elseif popupType == "expense" then
			popupHideButtonFrames("Show")
			button1:SetText("Expense")
			button2:SetText("Addition")
			button3:SetText("Cancel")

		elseif popupType == "delayedwo" then
			popupHideButtonFrames("Show")
			button1:SetText("Create")
			button3:SetText("Cancel")
			button2:Hide()
			button2Bg:Hide()

		else
			popupHideButtonFrames()
		end
	end

	PopupFrame.ChangeButtonFrames = popupChangeButtonFrames

	local closeButton = CreateFrame("Button", nil, PopupFrame)
	closeButton:SetSize(45, 25) -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 5, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		PopupFrame:Hide()
	end)


	-- Queue Info
	local queueHeader = PopupFrame:CreateFontString(nil, "OVERLAY")
	queueHeader:SetFontObject(UIFontBasic)
	queueHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 7)
	queueHeader:SetText(GREY .. "Popups in Queue: " .. ColorClose)
	PopupFrame.queueHeader = queueHeader

	local queueAmt = PopupFrame:CreateFontString(nil, "OVERLAY")
	queueAmt:SetFontObject(UIFontBasic)
	queueAmt:SetPoint("LEFT", queueHeader, "RIGHT", 5, 0)
	queueAmt:SetText("0")
	PopupFrame.queueAmt = queueAmt
	
	local nextPopup = CreateFrame("Button", nil, PopupFrame)
	nextPopup:SetSize(60, 25) -- Adjust size as needed
	nextPopup:SetPoint("LEFT", queueAmt, "RIGHT", 0, 0) -- Adjust position as needed
	nextPopup:SetText("Next")
	local nextPopupText = nextPopup:GetFontString()
	nextPopupText:SetFont(peFontString, FontSize, "")
	nextPopup:SetNormalFontObject("GameFontHighlight")
	nextPopup:SetHighlightFontObject("GameFontNormal")
	nextPopup:SetScript("OnClick", function()
		
		local popupNum = tonumber(popupNumber:GetText())

		if #ProEnchantersPopupLog == 0 then
			popupNumber:SetText("0")
			PEPopUpLoad(true)
		elseif popupNum == #ProEnchantersPopupLog then
			popupNumber:SetText("1")
			PEPopUpLoad(true, 1)
		else
			popupNumber:SetText(popupNum + 1)
			PEPopUpLoad(true, popupNum + 1)
		end
	end)

	local prevPopup = CreateFrame("Button", nil, PopupFrame)
	prevPopup:SetSize(60, 25) -- Adjust size as needed
	prevPopup:SetPoint("RIGHT", queueHeader, "LEFT", 0, 0) -- Adjust position as needed
	prevPopup:SetText("Prev")
	local prevPopupText = prevPopup:GetFontString()
	prevPopupText:SetFont(peFontString, FontSize, "")
	prevPopup:SetNormalFontObject("GameFontHighlight")
	prevPopup:SetHighlightFontObject("GameFontNormal")
	prevPopup:SetScript("OnClick", function()
		
		local popupNum = tonumber(popupNumber:GetText())

		if #ProEnchantersPopupLog == 0 then
			popupNumber:SetText("0")
			PEPopUpLoad(true)
		elseif popupNum - 1 == 0 then
			popupNumber:SetText(#ProEnchantersPopupLog)
			PEPopUpLoad(true, #ProEnchantersPopupLog)
		else
			popupNumber:SetText(popupNum - 1)
			PEPopUpLoad(true, popupNum - 1)
		end
	end)

	
	local clearQButton = CreateFrame("Button", nil, PopupFrame)
	clearQButton:SetSize(65, 25) -- Adjust size as needed
	clearQButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT",-5, 0) -- Adjust position as needed
	clearQButton:SetText("Clear Queue")
	local clearQButtonText = clearQButton:GetFontString()
	clearQButtonText:SetFont(peFontString, FontSize, "")
	clearQButton:SetNormalFontObject("GameFontHighlight")
	clearQButton:SetHighlightFontObject("GameFontNormal")
	clearQButton:SetScript("OnClick", function()
		ProEnchantersPopupLog = {}
		PEPopUpLoad(true)
	end)

	local function PopupResetSize()
		PopupFrame:SetSize(600, 140)
		titleBg:SetSize(600 - 2, 24) -- 1 px inside the window border
		closeBg:SetSize(600 - 2, 24) -- 1 px inside the window border
		bgTexture:SetSize(600, 115)
	end
	PopupFrame.PopupResetSize = PopupResetSize

	local function PopupFrameSetInvMsg(msg)
		playerToInviteMsg:SetText(msg)
		local h = playerToInviteMsg:GetHeight()
		--print(tostring(h))
		if h > 30 then
			PopupFrame:SetSize(600, h + 115)
			titleBg:SetSize(600 - 2, 24) -- 1 px inside the window border
			closeBg:SetSize(600 - 2, 24) -- 1 px inside the window border
			bgTexture:SetSize(600, h + 90)
		else
			PopupResetSize()
		end
	end
	PopupFrame.SetPopUpInvMsg = PopupFrameSetInvMsg

	return PopupFrame
end

--- End Popup Frame
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function SetSupportersEditBox()
	local line = ""
	for _, name in ipairs(PESupporters) do
		if line ~= "" then
			line = line .. ", " .. DARKGOLDENROD .. name .. ColorClose
		else
			line = DARKGOLDENROD .. name .. ColorClose
		end
	end
	return line
end

function SetTriggerEditBox()
	local concatTriggers = ""
	for _, word in ipairs(ProEnchantersOptions.triggerwords) do
		if word ~= "" then
			if concatTriggers ~= "" then
				concatTriggers = concatTriggers .. ", " .. word
			else
				concatTriggers = word
			end
		end
	end
	return concatTriggers
end

function SetInvEditBox()
	local concatTriggers = ""
	for _, word in ipairs(ProEnchantersOptions.invwords) do
		if word ~= "" then
			if concatTriggers ~= "" then
				concatTriggers = concatTriggers .. ", " .. word
			else
				concatTriggers = word
			end
		end
	end
	return concatTriggers
end

function SetFilteredEditBox()
	local concatFilters = ""
	for _, word in ipairs(ProEnchantersOptions.filteredwords) do
		if word ~= "" then
			if concatFilters ~= "" then
				concatFilters = concatFilters .. ", " .. word
			else
				concatFilters = word
			end
		end
	end
	return concatFilters
end

function ResetTriggers()
	ProEnchantersOptions.triggerwords = {}
	for _, word in ipairs(PETriggerWordsOriginal) do
		table.insert(ProEnchantersOptions.triggerwords, word)
	end
end

function ResetInvs()
	ProEnchantersOptions.invwords = {}
	for _, word in ipairs(PEInvWordsOriginal) do
		table.insert(ProEnchantersOptions.invwords, word)
	end
end

function ResetFiltered()
	ProEnchantersOptions.filteredwords = {}
	for _, word in ipairs(PEFilteredWordsOriginal) do
		table.insert(ProEnchantersOptions.filteredwords, word)
	end
end

function ProEnchantersCreateTriggersFrame()
	local TriggersFrame = CreateFrame("Frame", "ProEnchantersTriggersFrame", UIParent, "BackdropTemplate")
	TriggersFrame:SetFrameStrata("FULLSCREEN")
	TriggersFrame:SetSize(800, 578) -- Adjust height as needed
	TriggersFrame:SetPoint("TOP", 0, -300)
	TriggersFrame:SetMovable(true)
	TriggersFrame:EnableMouse(true)
	TriggersFrame:RegisterForDrag("LeftButton")
	TriggersFrame:SetScript("OnDragStart", TriggersFrame.StartMoving)
	TriggersFrame:SetScript("OnDragStop", function()
		TriggersFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	TriggersFrame:SetBackdrop(backdrop)
	TriggersFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	TriggersFrame:Hide()

	-- Create a full background texture
	local bgTexture = TriggersFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(800, 553)
	bgTexture:SetPoint("TOP", TriggersFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = TriggersFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(800, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", TriggersFrame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Triggers and Filters")

	-- Experimental filter options (off by default); what they add shows under the Filtered Words
	local expCityCb = CreateFrame("CheckButton", nil, TriggersFrame, "ChatConfigCheckButtonTemplate")
	expCityCb:SetPoint("TOPLEFT", titleBg, "TOPLEFT", 110, -74)
	expCityCb:SetSize(24, 24)
	expCityCb:SetHitRectInsets(0, 0, 0, 0)
	local expCityText = TriggersFrame:CreateFontString(nil, "OVERLAY")
	expCityText:SetFontObject(UIFontBasic)
	expCityText:SetPoint("LEFT", expCityCb, "RIGHT", 4, 1)
	expCityText:SetText("Experimental: Filter requests that are likely from other cities")
	expCityCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["ExpCityFilters"] = self:GetChecked() and true or false
		PEUpdateCurrentCity()
		PEUpdateExperimentalText()
	end)
	TriggersFrame.expCityCb = expCityCb

	local expEnchantCb = CreateFrame("CheckButton", nil, TriggersFrame, "ChatConfigCheckButtonTemplate")
	expEnchantCb:SetPoint("TOPLEFT", expCityCb, "BOTTOMLEFT", 0, -2)
	expEnchantCb:SetSize(24, 24)
	expEnchantCb:SetHitRectInsets(0, 0, 0, 0)
	local expEnchantText = TriggersFrame:CreateFontString(nil, "OVERLAY")
	expEnchantText:SetFontObject(UIFontBasic)
	expEnchantText:SetPoint("LEFT", expEnchantCb, "RIGHT", 4, 1)
	expEnchantText:SetText("Experimental: Filter requests from enchants I do not have learned")
	expEnchantCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["ExpUnlearnedFilters"] = self:GetChecked() and true or false
		PEUpdateExperimentalText()
	end)
	TriggersFrame.expEnchantCb = expEnchantCb

	local InstructionsHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", titleBg, "BOTTOM", 0, -5)
	InstructionsHeader:SetText(
		"Add words below separated by commas to enable new triggers/filters. Filters can be typed in any case, they are always compared in lower-case." ..
		"\nTriggers tell the addon you want to invite a player, Filters tell the addon you want to ignore a message. Filters over-rule Triggers." .. 
		--"\nYou can add filters inside of brackets (example: [word] ) to be more explicit in its search. Supports * wildcard. (example [sw] would filter 'sw' but not 'swell')" ..
		"\nFilters search the entire text, Triggers search the start of each word. To ignore a player, use Ignored Players in the settings.")

	local FilteredWordsHeader = CreateFrame("Button", nil, TriggersFrame)
	FilteredWordsHeader:SetPoint("TOPLEFT", titleBg, "TOPLEFT", 30, -127)
	FilteredWordsHeader:SetText("Filtered Words:")
	FilteredWordsHeader:SetSize(70, 30)
	local FilteredWordsHeaderText = FilteredWordsHeader:GetFontString()
	FilteredWordsHeaderText:SetFont(peFontString, FontSize, "")
	FilteredWordsHeader:SetNormalFontObject("GameFontHighlight")
	FilteredWordsHeader:SetHighlightFontObject("GameFontHighlight")
	FilteredWordsHeader:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Filter Examples")
		GameTooltip:AddDoubleLine("Example: if","Filters: '" .. RED .. "if" .. ColorClose .. " i was able to fly', 'lf l" .. RED .. "if" .. ColorClose .. "esteal enchant'")
		GameTooltip:AddDoubleLine("Example: [if]","Filters: '" .. RED .. "if" .. ColorClose .. " i was able to fly', 'anyone know --" .. RED .. "-if-" .. ColorClose .. "-- i can fly?', WILL NOT filter: 'lf lifesteal enchant'")
		GameTooltip:AddDoubleLine("Example: t*b*[org*]","Filters: 'lf port tb -> org', 'lf port thunderbluff to orgrimmar'")
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("The [] around a filter will tell the add-on to only consider the word if does not start or end with another letter.")
		GameTooltip:AddLine("Examples for [org]: '-->org<--', ' >  org  <', 'org.' would all get filtered, 'orgrimmar' or 'borg' would not.")
		GameTooltip:Show()
	end)
	FilteredWordsHeader:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	local FilteredWordsHeaderHint = TriggersFrame:CreateFontString(nil, "OVERLAY")
	FilteredWordsHeaderHint:SetFontObject(UIFontBasic)
	FilteredWordsHeaderHint:SetPoint("TOP", FilteredWordsHeader, "BOTTOM", 0, 10)
	FilteredWordsHeaderHint:SetText(GREY .. "hover me" .. ColorClose)


	-- Create a close button background
	local FilteredScrollBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	FilteredScrollBg:SetSize(610, 80)
	FilteredScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	FilteredScrollBg:SetPoint("TOPLEFT", FilteredWordsHeader, "TOPRIGHT", 15, -5)

	local FilteredScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersFilteredScrollFrame", TriggersFrame,
		"UIPanelScrollFrameTemplate")
	FilteredScrollFrame:SetSize(602, 72)
	FilteredScrollFrame:SetPoint("TOPLEFT", FilteredScrollBg, "TOPLEFT", 4, -4)

	local scrollChild = CreateFrame("Frame", nil, FilteredScrollFrame)
	scrollChild:SetSize(602, 70) -- Adjust height dynamically based on content
	FilteredScrollFrame:SetScrollChild(scrollChild)

	local scrollBar = FilteredScrollFrame.ScrollBar
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	--thumbTexture:SetColorTexture(0.3, 0.1, 0.4, 0.8)
	local upButton = scrollBar.ScrollUpButton
	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)
	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton
	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Create an EditBox for Filtered Words
	local FilteredWordsEditBox = CreateFrame("EditBox", "ProEnchantersFilteredWordsEditBox", scrollChild)
	FilteredWordsEditBox:SetSize(602, 20)
	FilteredWordsEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	FilteredWordsEditBox:SetPoint("BOTTOMRIGHT", scrollChild, "BOTTOMRIGHT", 0, 0)
	FilteredWordsEditBox:SetAutoFocus(false)
	FilteredWordsEditBox:SetMultiLine(true)
	FilteredWordsEditBox:EnableMouse(true)
	FilteredWordsEditBox:SetFontObject("GameFontHighlight")
	FilteredWordsEditBox:SetText(SetFilteredEditBox())
	FilteredWordsEditBox:SetScript("OnTextChanged", function()
		scrollChild:SetHeight(FilteredWordsEditBox:GetHeight())
		local newFiltered = FilteredWordsEditBox:GetText()
		if newFiltered == "" then
			newFiltered = "potential customer filters disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.filteredwords = {}
		for word in newFiltered:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.filteredwords, word)
			end
		end
	end)
	FilteredWordsEditBox:SetScript("OnEnterPressed", function()
		local newFiltered = FilteredWordsEditBox:GetText()
		if newFiltered == "" then
			newFiltered = "potential customer filters disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.filteredwords = {}
		for word in newFiltered:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.filteredwords, word)
			end
		end
		FilteredWordsEditBox:ClearFocus()
	end)
	FilteredWordsEditBox:SetScript("OnEscapePressed", function()
		local newFiltered = FilteredWordsEditBox:GetText()
		if newFiltered == "" then
			newFiltered = "potential customer filters disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.filteredwords = {}
		for word in newFiltered:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.filteredwords, word)
			end
		end
		FilteredWordsEditBox:ClearFocus()
	end)

	ProEnchantersTriggersFrame.FilteredWords = FilteredWordsEditBox

	-- Experimental filters: read only, worked out by the addon, not saved into the Filtered Words
	local ExpFiltersHeader = CreateFrame("Button", nil, TriggersFrame)
	ExpFiltersHeader:SetPoint("TOPLEFT", FilteredWordsHeader, "BOTTOMLEFT", 0, -70)
	ExpFiltersHeader:SetText("Generated\nFilters")
	ExpFiltersHeader:SetSize(70, 30)
	local ExpFiltersHeaderText = ExpFiltersHeader:GetFontString()
	ExpFiltersHeaderText:SetFont(peFontString, FontSize, "")
	ExpFiltersHeader:SetNormalFontObject("GameFontHighlight")
	ExpFiltersHeader:SetHighlightFontObject("GameFontHighlight")
	ExpFiltersHeader:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Generated Filters")
		GameTooltip:AddLine("Added by the two Experimental options above, read only.", 1, 1, 1)
		GameTooltip:AddLine("They are not saved into your Filtered Words: unticking an option takes away only these.", 1, 1, 1)
		GameTooltip:AddLine("They match whole words: 'in uc' filters 'lf ench in UC!' but not 'join ucla'.", 1, 1, 1)
		GameTooltip:Show()
	end)
	ExpFiltersHeader:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	local ExpScrollBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	ExpScrollBg:SetSize(610, 55)
	ExpScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans))
	ExpScrollBg:SetPoint("TOP", FilteredScrollFrame, "BOTTOM", 0, -25)

	local ExpScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersExpFiltersScrollFrame", TriggersFrame,
		"UIPanelScrollFrameTemplate")
	ExpScrollFrame:SetSize(602, 47)
	ExpScrollFrame:SetPoint("TOPLEFT", ExpScrollBg, "TOPLEFT", 4, -4)
	local expScrollChild = CreateFrame("Frame", nil, ExpScrollFrame)
	expScrollChild:SetSize(602, 45)
	ExpScrollFrame:SetScrollChild(expScrollChild)
	local expScrollBar = ExpScrollFrame.ScrollBar
	expScrollBar:GetThumbTexture():SetTexture(nil)
	for _, button in ipairs({ expScrollBar.ScrollUpButton, expScrollBar.ScrollDownButton }) do
		button:GetNormalTexture():SetTexture(nil)
		button:GetPushedTexture():SetTexture(nil)
		button:GetDisabledTexture():SetTexture(nil)
		button:GetHighlightTexture():SetTexture(nil)
	end
	local ExpFiltersText = expScrollChild:CreateFontString(nil, "OVERLAY")
	ExpFiltersText:SetFontObject("GameFontHighlight")
	ExpFiltersText:SetPoint("TOPLEFT", expScrollChild, "TOPLEFT", 0, 0)
	ExpFiltersText:SetWidth(595)
	ExpFiltersText:SetJustifyH("LEFT")
	ExpFiltersText:SetJustifyV("TOP")
	ExpFiltersText:SetWordWrap(true)
	TriggersFrame.ExpFiltersText = ExpFiltersText
	TriggersFrame.expScrollChild = expScrollChild
	TriggersFrame.expParts = { ExpFiltersHeader, ExpScrollBg, ExpScrollFrame }

	local TriggerWordsHeader = CreateFrame("Button", nil, TriggersFrame)
	TriggerWordsHeader:SetPoint("TOPLEFT", ExpFiltersHeader, "BOTTOMLEFT", 0, -45)
	TriggerWordsHeader:SetText("Trigger Words:")
	TriggerWordsHeader:SetSize(70, 30)
	local TriggerWordsHeaderText = TriggerWordsHeader:GetFontString()
	TriggerWordsHeaderText:SetFont(peFontString, FontSize, "")
	TriggerWordsHeader:SetNormalFontObject("GameFontHighlight")
	TriggerWordsHeader:SetHighlightFontObject("GameFontHighlight")
	TriggerWordsHeader:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Trigger Examples")
		GameTooltip:AddDoubleLine("Example: ench","Triggers: 'lf " .. GREEN .. "ench" .. ColorClose .. "anter', 'lf 42 str to boots " .. GREEN .. "ench" .. ColorClose .. "antment', 'lf major " .. GREEN .. "ench" .. ColorClose .. "antingpowers'")
		GameTooltip:AddDoubleLine("Example: [lf enchanter]","Triggers: '" .. GREEN .. "lf enchanter!" .. ColorClose .. "', 'I am " .. GREEN .. "lf enchanter" .. ColorClose .. " in org', WILL NOT trigger 'lf gigaenchanter'")
		GameTooltip:AddDoubleLine("Example: ^lf enchanter$","Triggers: '" .. GREEN .. "lf enchanter" .. ColorClose .. "', WILL NOT trigger: 'im lf enchanter', 'lf enchanter pls'")
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("The ^ denotes the very beginning of a message, $ denotes the very end of a message.")
		GameTooltip:Show()
	end)
	TriggerWordsHeader:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Create a close button background
	local TriggerScrollBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	TriggerScrollBg:SetSize(610, 60)
	TriggerScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	TriggerScrollBg:SetPoint("TOP", ExpScrollFrame, "BOTTOM", 0, -25)

	local TriggerScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersFilteredScrollFrame", TriggersFrame,
		"UIPanelScrollFrameTemplate")
	TriggerScrollFrame:SetSize(602, 52)
	TriggerScrollFrame:SetPoint("TOPLEFT", TriggerScrollBg, "TOPLEFT", 4, -4)

	local scrollChild2 = CreateFrame("Frame", nil, TriggerScrollFrame)
	scrollChild2:SetSize(602, 50) -- Adjust height dynamically based on content
	TriggerScrollFrame:SetScrollChild(scrollChild2)

	local scrollBar2 = TriggerScrollFrame.ScrollBar
	local thumbTexture2 = scrollBar2:GetThumbTexture()
	thumbTexture2:SetTexture(nil) -- Clear existing texture
	--thumbTexture:SetColorTexture(0.3, 0.1, 0.4, 0.8)
	local upButton2 = scrollBar2.ScrollUpButton
	-- Clear existing textures
	upButton2:GetNormalTexture():SetTexture(nil)
	upButton2:GetPushedTexture():SetTexture(nil)
	upButton2:GetDisabledTexture():SetTexture(nil)
	upButton2:GetHighlightTexture():SetTexture(nil)
	-- Repeat for Scroll Down Button
	local downButton2 = scrollBar2.ScrollDownButton
	-- Clear existing textures
	downButton2:GetNormalTexture():SetTexture(nil)
	downButton2:GetPushedTexture():SetTexture(nil)
	downButton2:GetDisabledTexture():SetTexture(nil)
	downButton2:GetHighlightTexture():SetTexture(nil)

	-- Create an EditBox for Filtered Words
	local TriggerWordsEditBox = CreateFrame("EditBox", "ProEnchantersTriggerWordsEditBox", scrollChild2)
	TriggerWordsEditBox:SetSize(602, 20)
	TriggerWordsEditBox:SetPoint("TOPLEFT", scrollChild2, "TOPLEFT", 0, 0)
	TriggerWordsEditBox:SetPoint("BOTTOMRIGHT", scrollChild2, "BOTTOMRIGHT", 0, 0)
	TriggerWordsEditBox:SetAutoFocus(false)
	TriggerWordsEditBox:SetMultiLine(true)
	TriggerWordsEditBox:EnableMouse(true)
	TriggerWordsEditBox:SetFontObject("GameFontHighlight")
	TriggerWordsEditBox:SetText(SetTriggerEditBox())
	TriggerWordsEditBox:SetScript("OnTextChanged", function()
		scrollChild2:SetHeight(TriggerWordsEditBox:GetHeight())
		local newTriggers = TriggerWordsEditBox:GetText()
		if newTriggers == "" then
			newTriggers = "potential customer triggers disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.triggerwords = {}
		for word in newTriggers:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.triggerwords, word)
			end
		end
	end)
	TriggerWordsEditBox:SetScript("OnEnterPressed", function()
		local newTriggers = TriggerWordsEditBox:GetText()
		if newTriggers == "" then
			newTriggers = "potential customer triggers disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.triggerwords = {}
		for word in newTriggers:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.triggerwords, word)
			end
		end
		TriggerWordsEditBox:ClearFocus()
	end)
	TriggerWordsEditBox:SetScript("OnEscapePressed", function()
		local newTriggers = TriggerWordsEditBox:GetText()
		if newTriggers == "" then
			newTriggers = "potential customer triggers disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.triggerwords = {}
		for word in newTriggers:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.triggerwords, word)
			end
		end
		TriggerWordsEditBox:ClearFocus()
	end)

	-- Experimental triggers (off by default): requests for enchants this character has learned
	-- Experimental (off by default): Enchant Specific Triggers generated for favorite enchants.
	-- The second checkbox sits right above the Trigger Words box, the first one above it.
	local expFavCb = CreateFrame("CheckButton", nil, TriggersFrame, "ChatConfigCheckButtonTemplate")
	expFavCb:SetPoint("BOTTOMLEFT", TriggerScrollBg, "TOPLEFT", -5, 2)
	expFavCb:SetSize(24, 24)
	expFavCb:SetHitRectInsets(0, 0, 0, 0)
	local expFavText = TriggersFrame:CreateFontString(nil, "OVERLAY")
	expFavText:SetFontObject(UIFontBasic)
	expFavText:SetPoint("LEFT", expFavCb, "RIGHT", 4, 1)
	expFavText:SetText("Experimental: Build specific triggers list for favorite enchants.")
	expFavCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["ExpFavoriteTriggers"] = self:GetChecked() and true or false
		PE_FAV_TRIGGER_CACHE.checkedAt = nil
		PEUpdateExperimentalText()
		if ProEnchantersEnchantTriggersFrame and ProEnchantersEnchantTriggersFrame:IsShown() then
			ProEnchantersEnchantTriggersFrame.Refresh()
		end
	end)
	TriggersFrame.expFavCb = expFavCb

	local expTrigCb = CreateFrame("CheckButton", nil, TriggersFrame, "ChatConfigCheckButtonTemplate")
	expTrigCb:SetPoint("BOTTOMLEFT", expFavCb, "TOPLEFT", 0, 2)
	expTrigCb:SetSize(24, 24)
	expTrigCb:SetHitRectInsets(0, 0, 0, 0)
	local expTrigText = TriggersFrame:CreateFontString(nil, "OVERLAY")
	expTrigText:SetFontObject(UIFontBasic)
	expTrigText:SetPoint("LEFT", expTrigCb, "RIGHT", 4, 1)
	expTrigText:SetText("Experimental: Trigger on requests for enchants I have learned")
	expTrigCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["ExpLearnedTriggers"] = self:GetChecked() and true or false
		PEUpdateExperimentalText()
	end)
	TriggersFrame.expTrigCb = expTrigCb

	local ExpTrigHeader = CreateFrame("Button", nil, TriggersFrame)
	ExpTrigHeader:SetPoint("TOPLEFT", TriggerWordsHeader, "BOTTOMLEFT", 0, -50)
	ExpTrigHeader:SetText("Generated\nTriggers")
	ExpTrigHeader:SetSize(70, 30)
	local ExpTrigHeaderText = ExpTrigHeader:GetFontString()
	ExpTrigHeaderText:SetFont(peFontString, FontSize, "")
	ExpTrigHeader:SetNormalFontObject("GameFontHighlight")
	ExpTrigHeader:SetHighlightFontObject("GameFontHighlight")
	ExpTrigHeader:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Generated Triggers")
		GameTooltip:AddLine("Requests for enchants this character has learned, read only, checked after your own Trigger Words.", 1, 1, 1)
		GameTooltip:AddLine("With 'Build specific triggers list for favorite enchants' on, your favorites are in Enchant Specific Triggers instead.", 1, 1, 1)
		GameTooltip:AddLine("Only phrases that cannot also mean an enchant you have not learned: if it is not sure, it does not trigger.", 1, 1, 1)
		GameTooltip:AddLine("They are not saved into your Trigger Words, and your Filtered Words still win.", 1, 1, 1)
		GameTooltip:Show()
	end)
	ExpTrigHeader:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	local ExpTrigScrollBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	ExpTrigScrollBg:SetSize(610, 55)
	ExpTrigScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans))
	ExpTrigScrollBg:SetPoint("TOP", TriggerScrollFrame, "BOTTOM", 0, -25)
	local ExpTrigScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersExpTriggersScrollFrame", TriggersFrame,
		"UIPanelScrollFrameTemplate")
	ExpTrigScrollFrame:SetSize(602, 47)
	ExpTrigScrollFrame:SetPoint("TOPLEFT", ExpTrigScrollBg, "TOPLEFT", 4, -4)
	local expTrigChild = CreateFrame("Frame", nil, ExpTrigScrollFrame)
	expTrigChild:SetSize(602, 45)
	ExpTrigScrollFrame:SetScrollChild(expTrigChild)
	local expTrigBar = ExpTrigScrollFrame.ScrollBar
	expTrigBar:GetThumbTexture():SetTexture(nil)
	for _, button in ipairs({ expTrigBar.ScrollUpButton, expTrigBar.ScrollDownButton }) do
		button:GetNormalTexture():SetTexture(nil)
		button:GetPushedTexture():SetTexture(nil)
		button:GetDisabledTexture():SetTexture(nil)
		button:GetHighlightTexture():SetTexture(nil)
	end
	local ExpTrigText = expTrigChild:CreateFontString(nil, "OVERLAY")
	ExpTrigText:SetFontObject("GameFontHighlight")
	ExpTrigText:SetPoint("TOPLEFT", expTrigChild, "TOPLEFT", 0, 0)
	ExpTrigText:SetWidth(595)
	ExpTrigText:SetJustifyH("LEFT")
	ExpTrigText:SetJustifyV("TOP")
	ExpTrigText:SetWordWrap(true)
	TriggersFrame.ExpTrigText = ExpTrigText
	TriggersFrame.expTrigChild = expTrigChild
	TriggersFrame.expTrigParts = { ExpTrigHeader, ExpTrigScrollBg, ExpTrigScrollFrame }

	local InvWordsHeader = CreateFrame("Button", nil, TriggersFrame)
	InvWordsHeader:SetPoint("TOPLEFT", TriggerWordsHeader, "BOTTOMLEFT", 0, -50)
	InvWordsHeader:SetText("Inv Words:")
	InvWordsHeader:SetSize(70, 30)
	local InvWordsHeaderText = InvWordsHeader:GetFontString()
	InvWordsHeaderText:SetFont(peFontString, FontSize, "")
	InvWordsHeader:SetNormalFontObject("GameFontHighlight")
	InvWordsHeader:SetHighlightFontObject("GameFontHighlight")
	InvWordsHeader:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Inv Examples")
		GameTooltip:AddDoubleLine("Example: inv","Triggers: 'inv me pls', 'invite please'")
		GameTooltip:AddDoubleLine("Example: !inv","Triggers: '!inv pls, '!invite me please'")
		GameTooltip:AddDoubleLine("Example: potatosoup","Triggers: 'id like some potatosoup ;)', 'potatosoup me'")
		GameTooltip:Show()
	end)
	InvWordsHeader:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	-- Create a close button background
	local InvScrollBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	InvScrollBg:SetSize(610, 40)
	InvScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	InvScrollBg:SetPoint("TOP", TriggerScrollFrame, "BOTTOM", 0, -25)

	local InvScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersInvScrollFrame", TriggersFrame,
		"UIPanelScrollFrameTemplate")
	InvScrollFrame:SetSize(602, 32)
	InvScrollFrame:SetPoint("TOPLEFT", InvScrollBg, "TOPLEFT", 4, -4)

	local scrollChild3 = CreateFrame("Frame", nil, InvScrollFrame)
	scrollChild3:SetSize(602, 30) -- Adjust height dynamically based on content
	InvScrollFrame:SetScrollChild(scrollChild3)

	local scrollBar2 = InvScrollFrame.ScrollBar
	local thumbTexture2 = scrollBar2:GetThumbTexture()
	thumbTexture2:SetTexture(nil) -- Clear existing texture
	--thumbTexture:SetColorTexture(0.3, 0.1, 0.4, 0.8)
	local upButton2 = scrollBar2.ScrollUpButton
	-- Clear existing textures
	upButton2:GetNormalTexture():SetTexture(nil)
	upButton2:GetPushedTexture():SetTexture(nil)
	upButton2:GetDisabledTexture():SetTexture(nil)
	upButton2:GetHighlightTexture():SetTexture(nil)
	-- Repeat for Scroll Down Button
	local downButton2 = scrollBar2.ScrollDownButton
	-- Clear existing textures
	downButton2:GetNormalTexture():SetTexture(nil)
	downButton2:GetPushedTexture():SetTexture(nil)
	downButton2:GetDisabledTexture():SetTexture(nil)
	downButton2:GetHighlightTexture():SetTexture(nil)

	-- Create an EditBox for Filtered Words
	local InvWordsEditBox = CreateFrame("EditBox", "ProEnchantersInvWordsEditBox", scrollChild3)
	InvWordsEditBox:SetSize(602, 20)
	InvWordsEditBox:SetPoint("TOPLEFT", scrollChild3, "TOPLEFT", 0, 0)
	InvWordsEditBox:SetPoint("BOTTOMRIGHT", scrollChild3, "BOTTOMRIGHT", 0, 0)
	InvWordsEditBox:SetAutoFocus(false)
	InvWordsEditBox:SetMultiLine(true)
	InvWordsEditBox:EnableMouse(true)
	InvWordsEditBox:SetFontObject("GameFontHighlight")
	InvWordsEditBox:SetText(SetInvEditBox())
	-- Saves the invite words from the box (same rules as Enter: comma separated, an empty box turns invites off)
	local function saveInvWords()
		local newInvs = InvWordsEditBox:GetText()
		if newInvs == "" then
			newInvs = "whisper invites disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.invwords = {}
		for word in newInvs:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.invwords, word)
			end
		end
	end
	InvWordsEditBox:SetScript("OnTextChanged", function(self, userInput)
		scrollChild3:SetHeight(InvWordsEditBox:GetHeight())
		-- every change typed by the player is saved right away, so a /reload before pressing Enter keeps it
		if userInput then
			saveInvWords()
		end
	end)
	InvWordsEditBox:SetScript("OnEnterPressed", function()
		local newInvs = InvWordsEditBox:GetText()
		if newInvs == "" then
			newInvs = "whisper invites disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.invwords = {}
		for word in newInvs:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.invwords, word)
			end
		end
		InvWordsEditBox:ClearFocus()
	end)
	InvWordsEditBox:SetScript("OnEscapePressed", function()
		local newInvs = InvWordsEditBox:GetText()
		if newInvs == "" then
			newInvs = "whisper invites disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.invwords = {}
		for word in newInvs:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			if word ~= "" then
				table.insert(ProEnchantersOptions.invwords, word)
			end
		end
		InvWordsEditBox:ClearFocus()
	end)

	local TestHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	TestHeader:SetFontObject(UIFontBasic)
	TestHeader:SetPoint("TOPLEFT", InvWordsHeader, "TOPLEFT", 0, -80)
	TestHeader:SetText("Test:")

	local TestPlayerBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	TestPlayerBg:SetSize(135, 25)
	TestPlayerBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	TestPlayerBg:SetPoint("LEFT", TestHeader, "RIGHT", 5, 0)

	local TestPlayerHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	TestPlayerHeader:SetFontObject(UIFontBasic)
	TestPlayerHeader:SetPoint("BOTTOM", TestPlayerBg, "TOP", 0, 2)
	TestPlayerHeader:SetText("Player Name")

	-- Create an EditBox for Filtered Words
	local TestPlayerEditBox = CreateFrame("EditBox", "ProEnchantersTestPlayerEditBox", TriggersFrame)
	TestPlayerEditBox:SetSize(130, 20)
	TestPlayerEditBox:SetPoint("LEFT", TestHeader, "RIGHT", 10, 0)
	TestPlayerEditBox:SetAutoFocus(false)
	TestPlayerEditBox:EnableMouse(true)
	TestPlayerEditBox:SetFontObject("GameFontHighlight")
	TestPlayerEditBox:SetText("Player")
	TestPlayerEditBox:SetMaxLetters(12)
	TestPlayerEditBox:SetScript("OnEnterPressed", function()
		local testPlayer = TestPlayerEditBox:GetText()
		TestPlayerEditBox:ClearFocus()
	end)

	TestPlayerEditBox:SetScript("OnEscapePressed", function()
		local testPlayer = TestPlayerEditBox:GetText()
		TestPlayerEditBox:ClearFocus()
	end)

	local TestMsgBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	TestMsgBg:SetSize(465, 25)
	TestMsgBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	TestMsgBg:SetPoint("LEFT", TestPlayerBg, "RIGHT", 10, 0)

	local TestMsgHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	TestMsgHeader:SetFontObject(UIFontBasic)
	TestMsgHeader:SetPoint("BOTTOM", TestMsgBg, "TOP", 0, 2)
	TestMsgHeader:SetText("Test Message")

	-- Create an EditBox for Filtered Words
	local TestMsgEditBox = CreateFrame("EditBox", "ProEnchantersTestMsgEditBox", TriggersFrame)
	TestMsgEditBox:SetSize(460, 20)
	TestMsgEditBox:SetPoint("LEFT", TestMsgBg, "LEFT", 10, 0)
	TestMsgEditBox:SetAutoFocus(false)
	TestMsgEditBox:EnableMouse(true)
	TestMsgEditBox:SetFontObject("GameFontHighlight")
	TestMsgEditBox:SetText("LF Enchanter!! I need 42 Enchants! Help!")
	TestMsgEditBox:SetMaxLetters(255)
	TestMsgEditBox:SetScript("OnEnterPressed", function()
		local TestMsg = TestMsgEditBox:GetText()
		TestMsgEditBox:ClearFocus()
	end)

	TestMsgEditBox:SetScript("OnEscapePressed", function()
		local TestMsg = TestMsgEditBox:GetText()
		TestMsgEditBox:ClearFocus()
	end)

	local TestBtnBg = TriggersFrame:CreateTexture(nil, "OVERLAY")
	TestBtnBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	TestBtnBg:SetSize(47, 25)                           -- Adjust size as needed
	TestBtnBg:SetPoint("LEFT", TestMsgBg, "RIGHT", 10, 0)

	local TestResponseTxt = TriggersFrame:CreateFontString(nil, "OVERLAY")
	TestResponseTxt:SetFontObject(UIFontBasic)
	TestResponseTxt:SetPoint("TOPLEFT", TestHeader, "BOTTOMLEFT", 0, -5)
	TestResponseTxt:SetText("")
	TestResponseTxt:SetWordWrap(true)
	TestResponseTxt:SetSize(700, 80)

	local function TestFilterMsg()
		local author2 = TestPlayerEditBox:GetText()
		local msg = TestMsgEditBox:GetText()
		local msg2 = string.lower(msg)
		local breakloop = false
		local author = string.gsub(author2, "%-.*", "")
		local finalcheck = ""
		local printout = ""
		local tfound = ""
		local trigger = ""
		local filtercheck = ""
		
		filtercheck, printout = PEfilterCheck(msg, author2)

		if filtercheck == "nofilter" then
			for _, tword in ipairs(PEGetTriggerWordList()) do
				trigger = tword
				finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

				if finalcheck == "inword" then
					if ProEnchantersOptions["DebugLevel"] < 1 then
						print(printout)
					end
				end

				if breakloop == true then
					break
				end

			end
		end

		--print(finalcheck)
		if finalcheck == "passed" and (trigger == PE_SPECIFIC_TRIGGER_WORD or trigger == PE_EXP_TRIGGER_WORD) then
			-- Enchant Specific Triggers / Generated Triggers: tfound names the word (and the enchant)
			local text = "All checks passed on " .. tfound .. "\nContinuing with potential customer invite or pop-up"
			if trigger == PE_SPECIFIC_TRIGGER_WORD then
				local row = PEMatchEnchantTrigger(msg, author2)
				if row then
					local shownName = (author ~= "" and author) or "Customer"
					text = text .. "\n" .. GREY .. "They are whispered: " .. ColorClose ..
						PEFillEnchantTriggerMessage(row.message, shownName, row.enchant) .. "\n" .. GREY ..
						"and " .. CombinedEnchants[row.enchant].name .. " is added to their work order." .. ColorClose
				end
			end
			TestResponseTxt:SetText(text)
		elseif finalcheck == "passed" then
			msg2 = string.gsub(msg2, trigger, GREEN .. "*" .. ColorClose .. trigger, 1)
			TestResponseTxt:SetText("All checks passed on trigger: " .. GREEN .. trigger .. ColorClose .. ", continuing with potential customer invite or pop-up\n".. GREY .. "--\n" .. ColorClose .. msg2)
		elseif filtercheck == "senderfound" then
			TestResponseTxt:SetText(printout)
		elseif filtercheck == "filterfound" then
			TestResponseTxt:SetText(printout)
		elseif finalcheck == "notrigger" then
			TestResponseTxt:SetText("No successful triggers found")
		else
			TestResponseTxt:SetText(tfound .. GREY .. "--\n" .. ColorClose .. printout)
		end
	end

	-- Create a reset button at the bottom
	local TestBtn = CreateFrame("Button", nil, TriggersFrame)
	TestBtn:SetSize(150, 25)                                     -- Adjust size as needed
	TestBtn:SetPoint("CENTER", TestBtnBg, "CENTER", 0, 0) -- Adjust position as needed
	TestBtn:SetText("Test")
	local TestBtnText = TestBtn:GetFontString()
	TestBtnText:SetFont(peFontString, FontSize, "")
	TestBtn:SetNormalFontObject("GameFontHighlight")
	TestBtn:SetHighlightFontObject("GameFontNormal")
	TestBtn:SetScript("OnClick", function()
		TestFilterMsg()
	end)

	-- Create a close button background
	local closeBg = TriggersFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(800 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", TriggersFrame, "BOTTOMLEFT", 1, 1)


	-- Create a reset button at the bottom
	local resetButton2 = CreateFrame("Button", nil, TriggersFrame)
	resetButton2:SetSize(150, 25)                                     -- Adjust size as needed
	resetButton2:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	resetButton2:SetText("Reset Triggers and Filters?")
	local resetButtonText2 = resetButton2:GetFontString()
	resetButtonText2:SetFont(peFontString, FontSize, "")
	resetButton2:SetNormalFontObject("GameFontHighlight")
	resetButton2:SetHighlightFontObject("GameFontNormal")
	resetButton2:SetScript("OnClick", function()
		ResetTriggers()
		ResetFiltered()
		ResetInvs()
		TriggerWordsEditBox:SetText(SetTriggerEditBox())
		FilteredWordsEditBox:SetText(SetFilteredEditBox())
		InvWordsEditBox:SetText(SetInvEditBox())
	end)


	-- Enchant Specific Triggers: opens its own window (its back button returns here).
	-- Sits above the right end of the Trigger Words box, on the first experimental triggers checkbox's line.
	local enchantTriggersButton = CreateFrame("Button", nil, TriggersFrame)
	enchantTriggersButton:SetSize(170, 22)
	enchantTriggersButton:SetPoint("BOTTOMRIGHT", TriggerScrollBg, "TOPRIGHT", 0, 29)
	local enchantTriggersButtonBg = enchantTriggersButton:CreateTexture(nil, "BACKGROUND")
	enchantTriggersButtonBg:SetColorTexture(unpack(ButtonStandardAndThumb))
	enchantTriggersButtonBg:SetAllPoints(enchantTriggersButton)
	enchantTriggersButton:SetText("Enchant Specific Triggers")
	enchantTriggersButton:GetFontString():SetFont(peFontString, FontSize, "")
	enchantTriggersButton:SetNormalFontObject("GameFontHighlight")
	enchantTriggersButton:SetHighlightFontObject("GameFontNormal")
	enchantTriggersButton:SetScript("OnClick", function()
		PEOpenEnchantTriggers()
	end)
	TriggersFrame.enchantTriggersButton = enchantTriggersButton

	local closeButton2 = CreateFrame("Button", nil, TriggersFrame)
	closeButton2:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton2:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton2:SetText("Close")
	local closeButtonText2 = closeButton2:GetFontString()
	closeButtonText2:SetFont(peFontString, FontSize, "")
	closeButton2:SetNormalFontObject("GameFontHighlight")
	closeButton2:SetHighlightFontObject("GameFontNormal")
	closeButton2:SetScript("OnClick", function()
		local newTriggers = TriggerWordsEditBox:GetText()
		if newTriggers == "" then
			newTriggers = "potential customer triggers disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.triggerwords = {}
		for word in newTriggers:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.triggerwords, word)
		end
		local newFiltered = FilteredWordsEditBox:GetText()
		if newFiltered == "" then
			newFiltered = "potential customer filters disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.filteredwords = {}
		for word in newFiltered:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.filteredwords, word)
		end
		local newInvs = InvWordsEditBox:GetText()
		if newInvs == "" then
			newInvs = "whisper invites disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.invwords = {}
		for word in newInvs:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.invwords, word)
		end
		TriggersFrame:Hide()
		ProEnchantersOptionsFrame:Show()
	end)

	-- Help Reminder
	local helpReminderHeader = TriggersFrame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	-- Layout: the two Experimental boxes show only when their options are on, the rest moves up when hidden.
	-- Heights: 450 the original window, +52 the two triggers checkbox rows, +128 the filters box, +76 the triggers box.
	function TriggersFrame.Relayout()
		local filtersOn = ProEnchantersOptions["ExpCityFilters"] == true or ProEnchantersOptions["ExpUnlearnedFilters"] == true
		local triggersOn = ProEnchantersOptions["ExpLearnedTriggers"] == true or ProEnchantersOptions["ExpFavoriteTriggers"] == true
		for _, part in ipairs(TriggersFrame.expParts) do
			part:SetShown(filtersOn)
		end
		for _, part in ipairs(TriggersFrame.expTrigParts) do
			part:SetShown(triggersOn)
		end
		TriggerWordsHeader:ClearAllPoints()
		TriggerScrollBg:ClearAllPoints()
		if filtersOn then
			TriggerWordsHeader:SetPoint("TOPLEFT", ExpFiltersHeader, "BOTTOMLEFT", 0, -97)
			TriggerScrollBg:SetPoint("TOP", ExpScrollFrame, "BOTTOM", 0, -77)
		else
			TriggerWordsHeader:SetPoint("TOPLEFT", FilteredWordsHeader, "BOTTOMLEFT", 0, -122)
			TriggerScrollBg:SetPoint("TOP", FilteredScrollFrame, "BOTTOM", 0, -77)
		end
		InvWordsHeader:ClearAllPoints()
		InvScrollBg:ClearAllPoints()
		if triggersOn then
			InvWordsHeader:SetPoint("TOPLEFT", ExpTrigHeader, "BOTTOMLEFT", 0, -45)
			InvScrollBg:SetPoint("TOP", ExpTrigScrollFrame, "BOTTOM", 0, -25)
		else
			InvWordsHeader:SetPoint("TOPLEFT", TriggerWordsHeader, "BOTTOMLEFT", 0, -50)
			InvScrollBg:SetPoint("TOP", TriggerScrollFrame, "BOTTOM", 0, -25)
		end
		local height = 450 + 52 + (filtersOn and 128 or 0) + (triggersOn and 76 or 0)
		TriggersFrame:SetHeight(height)
		bgTexture:SetHeight(height - 25)
	end

	-- TriggersFrame On Show Script
	TriggersFrame:SetScript("OnShow", function()
		expCityCb:SetChecked(ProEnchantersOptions["ExpCityFilters"] == true)
		expEnchantCb:SetChecked(ProEnchantersOptions["ExpUnlearnedFilters"] == true)
		expTrigCb:SetChecked(ProEnchantersOptions["ExpLearnedTriggers"] == true)
		expFavCb:SetChecked(ProEnchantersOptions["ExpFavoriteTriggers"] == true)
		PEUpdateExperimentalText()
		TriggerWordsEditBox:SetText(SetTriggerEditBox())
		FilteredWordsEditBox:SetText(SetFilteredEditBox())
		InvWordsEditBox:SetText(SetInvEditBox()) -- was missing: the box kept whatever was typed last (blank after clearing it)
	end)

	TriggersFrame:SetScript("OnHide", function()
		local newTriggers = TriggerWordsEditBox:GetText()
		if newTriggers == "" then
			newTriggers = "potential customer triggers disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.triggerwords = {}
		for word in newTriggers:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.triggerwords, word)
		end
		local newFiltered = FilteredWordsEditBox:GetText()
		if newFiltered == "" then
			newFiltered = "potential customer filters disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.filteredwords = {}
		for word2 in newFiltered:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word2 = word2:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.filteredwords, word2)
		end
		local newInvs = InvWordsEditBox:GetText()
		if newInvs == "" then
			newInvs = "whisper invites disabled - remove this sentence and add a word to re-enable"
		end
		ProEnchantersOptions.invwords = {}
		for word in newInvs:gmatch("[^,]+") do
			-- Trim spaces from the beginning and end of the item
			word = word:match("^%s*(.-)%s*$")
			table.insert(ProEnchantersOptions.invwords, word)
		end
		InvWordsEditBox:ClearFocus()
		-- words with an unfinished special character are skipped when checking messages: say so
		PEWarnBadWords("trigger", ProEnchantersOptions.triggerwords)
		PEWarnBadWords("filter", ProEnchantersOptions.filteredwords)
	end)

	return TriggersFrame
end

-- The read-only Experimental filters box in the Triggers and Filters window
function PEUpdateExperimentalText()
	local frame = ProEnchantersTriggersFrame
	if not (frame and frame.ExpFiltersText) then
		return
	end
	local cityOn = ProEnchantersOptions["ExpCityFilters"] == true
	local enchantOn = ProEnchantersOptions["ExpUnlearnedFilters"] == true
	local lines = {}
	if frame.Relayout then
		frame.Relayout()
	end
	-- experimental triggers box
	if frame.ExpTrigText then
		local learnedOn = ProEnchantersOptions["ExpLearnedTriggers"] == true
		local favoritesOn = ProEnchantersOptions["ExpFavoriteTriggers"] == true
		if favoritesOn then
			-- favorites are in Enchant Specific Triggers; the box lists only the other learned enchants
			PE_FAV_TRIGGER_CACHE.checkedAt = nil
			local favorites = PEGetLearnedFavoriteKeys()
			if learnedOn then
				local skip = {}
				for _, key in ipairs(favorites) do
					skip[key] = true
				end
				local list, covered = PEBuildLearnedTriggerPhrases(skip)
				frame.ExpTrigText:SetText(ORANGE .. "Check Enchant Specific Triggers for favorited enchants, other learned (" ..
					covered .. " enchants):" .. ColorClose .. " " .. table.concat(list, ", "))
			else
				frame.ExpTrigText:SetText(ORANGE .. "Check Enchant Specific Triggers for favorited enchants (" ..
					#favorites .. " enchants)." .. ColorClose)
			end
			frame.expTrigChild:SetHeight(math.max(45, (frame.ExpTrigText:GetStringHeight() or 0) + 4))
		elseif learnedOn then
			PE_EXT_CACHE.checkedAt = nil
			local triggers = PEGetExperimentalTriggers()
			if #triggers.list == 0 then
				frame.ExpTrigText:SetText(ORANGE .. "Learned:" .. ColorClose .. GREY ..
					" no enchants known yet on this character." .. ColorClose)
			else
				frame.ExpTrigText:SetText(ORANGE .. "Learned (" .. triggers.covered .. " enchants):" .. ColorClose ..
					" " .. table.concat(triggers.list, ", "))
			end
			frame.expTrigChild:SetHeight(math.max(45, (frame.ExpTrigText:GetStringHeight() or 0) + 4))
		else
			frame.ExpTrigText:SetText("")
		end
	end
	if not cityOn and not enchantOn then
		frame.ExpFiltersText:SetText("")
		return
	else
		PE_EXP_CACHE.checkedAt = nil -- the window always shows the current filters
		local cache = PEGetExperimentalFilters()
		if cityOn then
			if not cache.here then
				table.insert(lines, ORANGE .. "Other cities:" .. ColorClose .. GREY ..
					" waiting until you are in a major city." .. ColorClose)
			else
				local names = {}
				for _, city in ipairs(cache.others or {}) do
					table.insert(names, city.name)
				end
				table.insert(lines, ORANGE .. "Other cities (you are in " .. cache.here.name .. ", filtering " ..
					table.concat(names, ", ") .. "):" .. ColorClose .. " " .. table.concat(cache.cityList, ", "))
			end
		end
		if enchantOn then
			if #cache.enchantList == 0 then
				table.insert(lines, ORANGE .. "Not learned:" .. ColorClose .. GREY ..
					" this character knows every enchant." .. ColorClose)
			else
				table.insert(lines, ORANGE .. "Not learned (" .. cache.covered .. " enchants):" .. ColorClose .. " " ..
					table.concat(cache.enchantList, ", "))
			end
		end
	end
	frame.ExpFiltersText:SetText(table.concat(lines, "\n"))
	frame.expScrollChild:SetHeight(math.max(45, (frame.ExpFiltersText:GetStringHeight() or 0) + 4))
end

-- Ignored Players window: one box of player names, separated by commas
function ProEnchantersCreateIgnoredPlayersFrame()
	local IgnoredFrame = CreateFrame("Frame", "ProEnchantersIgnoredPlayersFrame", UIParent, "BackdropTemplate")
	IgnoredFrame:SetFrameStrata("FULLSCREEN")
	IgnoredFrame:SetSize(800, 360)
	IgnoredFrame:SetPoint("TOP", 0, -300)
	IgnoredFrame:SetMovable(true)
	IgnoredFrame:EnableMouse(true)
	IgnoredFrame:RegisterForDrag("LeftButton")
	IgnoredFrame:SetScript("OnDragStart", IgnoredFrame.StartMoving)
	IgnoredFrame:SetScript("OnDragStop", function()
		IgnoredFrame:StopMovingOrSizing()
	end)
	IgnoredFrame:SetBackdrop({
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	})
	IgnoredFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))
	IgnoredFrame:Hide()

	local bgTexture = IgnoredFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque))
	bgTexture:SetSize(800, 335)
	bgTexture:SetPoint("TOP", IgnoredFrame, "TOP", 0, -25)

	local titleBg = IgnoredFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque))
	titleBg:SetSize(800, 25)
	titleBg:SetPoint("TOP", IgnoredFrame, "TOP", 0, 0)

	local titleHeader = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Ignored Players")

	local InstructionsHeader = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", titleBg, "BOTTOM", 0, -5)
	InstructionsHeader:SetText(
		"Add player names below separated by commas, example: Effin Sham, Tree Boggler" ..
		"\nMessages from these players are never treated as potential customers, and whispering you an invite word does not invite them." ..
		"\nNames can be typed in any case, \"EFFIN SHAM\", \"Effin Sham\" and \"effin sham\" are the same player. Temp ignored players also show here until your next login.")

	-- Use Global Ignore List (off by default)
	local useGilCb = CreateFrame("CheckButton", nil, IgnoredFrame, "ChatConfigCheckButtonTemplate")
	useGilCb:SetPoint("TOPLEFT", titleBg, "TOPLEFT", 126, -191)
	useGilCb:SetSize(24, 24)
	useGilCb:SetHitRectInsets(0, 0, 0, 0)
	local useGilText = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	useGilText:SetFontObject(UIFontBasic)
	useGilText:SetPoint("LEFT", useGilCb, "RIGHT", 4, 1)
	useGilText:SetText("Use Global Ignore List (players on its ignore list are ignored here too)")
	IgnoredFrame.useGilCb = useGilCb

	-- Make temp ignores permanent (off by default)
	local permanentCb = CreateFrame("CheckButton", nil, IgnoredFrame, "ChatConfigCheckButtonTemplate")
	permanentCb:SetPoint("TOPLEFT", useGilCb, "BOTTOMLEFT", 0, -2)
	permanentCb:SetSize(24, 24)
	permanentCb:SetHitRectInsets(0, 0, 0, 0)
	local permanentText = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	permanentText:SetFontObject(UIFontBasic)
	permanentText:SetPoint("LEFT", permanentCb, "RIGHT", 4, 1)
	permanentText:SetText("Make temp ignores permanent (right-click menu, popup Ignore and /peignore add players here for good)")
	IgnoredFrame.permanentCb = permanentCb

	-- Global Ignore List's players (read only: edit them in Global Ignore List)
	local gilNamesText = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	gilNamesText:SetFontObject(UIFontBasic)
	gilNamesText:SetPoint("TOPLEFT", permanentCb, "BOTTOMLEFT", 6, -8)
	gilNamesText:SetWidth(610)
	gilNamesText:SetJustifyH("LEFT")
	gilNamesText:SetWordWrap(true)
	IgnoredFrame.gilNamesText = gilNamesText

	useGilCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["UseGlobalIgnoreList"] = self:GetChecked() and true or false
		PEUpdateGlobalIgnoreText()
	end)
	permanentCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["PermanentIgnores"] = self:GetChecked() and true or false
	end)

	local IgnoredHeader = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	IgnoredHeader:SetFontObject(UIFontBasic)
	IgnoredHeader:SetPoint("TOPLEFT", titleBg, "TOPLEFT", 30, -85)
	IgnoredHeader:SetText("Ignored Players:")

	local IgnoredScrollBg = IgnoredFrame:CreateTexture(nil, "OVERLAY")
	IgnoredScrollBg:SetSize(610, 110)
	IgnoredScrollBg:SetColorTexture(unpack(MainWindowBackgroundTrans))
	IgnoredScrollBg:SetPoint("TOPLEFT", titleBg, "TOPLEFT", 130, -75)

	local IgnoredScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersIgnoredPlayersScrollFrame", IgnoredFrame,
		"UIPanelScrollFrameTemplate")
	IgnoredScrollFrame:SetSize(602, 102)
	IgnoredScrollFrame:SetPoint("TOPLEFT", IgnoredScrollBg, "TOPLEFT", 4, -4)

	local scrollChild = CreateFrame("Frame", nil, IgnoredScrollFrame)
	scrollChild:SetSize(602, 100)
	IgnoredScrollFrame:SetScrollChild(scrollChild)

	local scrollBar = IgnoredScrollFrame.ScrollBar
	scrollBar:GetThumbTexture():SetTexture(nil)
	for _, button in ipairs({ scrollBar.ScrollUpButton, scrollBar.ScrollDownButton }) do
		button:GetNormalTexture():SetTexture(nil)
		button:GetPushedTexture():SetTexture(nil)
		button:GetDisabledTexture():SetTexture(nil)
		button:GetHighlightTexture():SetTexture(nil)
	end

	local IgnoredEditBox = CreateFrame("EditBox", "ProEnchantersIgnoredPlayersEditBox", scrollChild)
	IgnoredEditBox:SetSize(602, 20)
	IgnoredEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	IgnoredEditBox:SetPoint("BOTTOMRIGHT", scrollChild, "BOTTOMRIGHT", 0, 0)
	IgnoredEditBox:SetAutoFocus(false)
	IgnoredEditBox:SetMultiLine(true)
	IgnoredEditBox:EnableMouse(true)
	IgnoredEditBox:SetFontObject("GameFontHighlight")
	IgnoredEditBox:SetText(SetIgnoredPlayersEditBox())
	-- saves as you type, like the other word lists
	IgnoredEditBox:SetScript("OnTextChanged", function(self, userInput)
		scrollChild:SetHeight(IgnoredEditBox:GetHeight())
		if userInput then
			PESetIgnoredPlayersFromText(IgnoredEditBox:GetText())
		end
	end)
	IgnoredEditBox:SetScript("OnEnterPressed", function()
		PESetIgnoredPlayersFromText(IgnoredEditBox:GetText())
		IgnoredEditBox:ClearFocus()
	end)
	IgnoredEditBox:SetScript("OnEscapePressed", function()
		PESetIgnoredPlayersFromText(IgnoredEditBox:GetText())
		IgnoredEditBox:ClearFocus()
	end)
	IgnoredFrame.IgnoredPlayers = IgnoredEditBox

	local closeBg = IgnoredFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque))
	closeBg:SetSize(800 - 2, 24)
	closeBg:SetPoint("BOTTOMLEFT", IgnoredFrame, "BOTTOMLEFT", 1, 1)

	local closeButton = CreateFrame("Button", nil, IgnoredFrame)
	closeButton:SetSize(50, 25)
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0)
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		IgnoredFrame:Hide()
		ProEnchantersOptionsFrame:Show()
	end)

	local helpReminderHeader = IgnoredFrame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	IgnoredFrame:SetScript("OnShow", function()
		IgnoredEditBox:SetText(SetIgnoredPlayersEditBox())
		useGilCb:SetChecked(ProEnchantersOptions["UseGlobalIgnoreList"] == true)
		permanentCb:SetChecked(ProEnchantersOptions["PermanentIgnores"] == true)
		PEUpdateGlobalIgnoreText()
	end)
	IgnoredFrame:SetScript("OnHide", function()
		PESetIgnoredPlayersFromText(IgnoredEditBox:GetText())
		IgnoredEditBox:ClearFocus()
	end)

	return IgnoredFrame
end

-- The read-only Global Ignore List line under the checkboxes
function PEUpdateGlobalIgnoreText()
	local frame = ProEnchantersIgnoredPlayersFrame
	if not (frame and frame.gilNamesText) then
		return
	end
	local _, names = PEGetGlobalIgnoreNames()
	if not names then
		frame.gilNamesText:SetText(GREY .. "Global Ignore List is not installed." .. ColorClose)
		return
	end
	if ProEnchantersOptions["UseGlobalIgnoreList"] ~= true then
		frame.gilNamesText:SetText(GREY .. "Global Ignore List has " .. #names .. " player" .. (#names == 1 and "" or "s") ..
			" ignored, tick the box above to ignore them here too." .. ColorClose)
		return
	end
	-- as many names as fit in a few lines, then "+N more"
	local shown, length = {}, 0
	for _, name in ipairs(names) do
		if length + #name + 2 > 330 then
			break
		end
		table.insert(shown, name)
		length = length + #name + 2
	end
	local more = #names - #shown
	frame.gilNamesText:SetText("From Global Ignore List (" .. #names .. ", edit them there): " ..
		(#names == 0 and "none" or table.concat(shown, ", ")) ..
		(more > 0 and (" +" .. more .. " more") or ""))
end

-- ---------------------------------------------------------------------------
-- Enchant Specific Triggers window (button in Triggers and Filters)
-- One row per enchant: the learned enchant, the message the customer gets, and the words that ask for it.
-- The rows live in ProEnchantersOptions.enchantTriggers, the matching is in the Helper file
-- (PEMatchEnchantTrigger, PEInviteMessageFor, PEApplySpecificPending).
-- ---------------------------------------------------------------------------
PE_SPECIFIC_SUGGEST_MAX = 8

-- The search list under an enchant box: learned enchants containing the typed words, click one to fill it in
function PECreateEnchantSuggestFrame()
	local list = CreateFrame("Frame", "ProEnchantersEnchantSuggestFrame", UIParent, "BackdropTemplate")
	list:SetFrameStrata("TOOLTIP")
	list:SetSize(300, 10)
	list:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
	list:SetBackdropBorderColor(unpack(BorderColorOpaque))
	local bg = list:CreateTexture(nil, "BACKGROUND")
	bg:SetColorTexture(unpack(TopBarColorOpaque))
	bg:SetAllPoints(list)
	list:Hide()
	list.buttons = {}
	for i = 1, PE_SPECIFIC_SUGGEST_MAX do
		local button = CreateFrame("Button", nil, list)
		button:SetSize(296, 18)
		button:SetPoint("TOPLEFT", list, "TOPLEFT", 2, -2 - (i - 1) * 18)
		-- hover colour behind the name (a HIGHLIGHT layer texture would be drawn over the text)
		local highlight = button:CreateTexture(nil, "BACKGROUND")
		highlight:SetColorTexture(unpack(ButtonHighlight))
		highlight:SetAllPoints(button)
		highlight:Hide()
		button.highlight = highlight
		button:SetScript("OnEnter", function()
			highlight:Show()
		end)
		button:SetScript("OnLeave", function()
			highlight:Hide()
		end)
		local text = button:CreateFontString(nil, "OVERLAY")
		text:SetFontObject("GameFontHighlight")
		text:SetFont(peFontString, FontSize, "")
		text:SetPoint("LEFT", button, "LEFT", 4, 0)
		text:SetJustifyH("LEFT")
		button.text = text
		button:SetScript("OnClick", function(self)
			local owner = list.owner
			highlight:Hide()
			list:Hide()
			if owner and self.key then
				owner:SetText(CombinedEnchants[self.key].name)
				owner:ClearFocus()
				if owner.onPick then
					owner.onPick(self.key)
				end
			end
		end)
		button:Hide()
		list.buttons[i] = button
	end
	function list.ShowFor(box)
		local keys = PESearchLearnedEnchants(box:GetText(), PE_SPECIFIC_SUGGEST_MAX)
		if #keys == 0 then
			list:Hide()
			return
		end
		list.owner = box
		for i, button in ipairs(list.buttons) do
			local key = keys[i]
			button.key = key
			if key then
				button.text:SetText(CombinedEnchants[key].name)
				button:Show()
			else
				button:Hide()
			end
		end
		list:SetHeight(4 + #keys * 18)
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -5, -2)
		list:Show()
	end
	return list
end

-- Colours an enchant box: green for a learned enchant, red for anything else
function PEColorEnchantBox(box)
	local key = PEFindEnchantKeyByName(box:GetText())
	if key and PEIsEnchantLearned(key) then
		box:SetTextColor(0.4, 1, 0.4)
		return key
	end
	if box:GetText() == "" then
		box:SetTextColor(1, 1, 1)
	else
		box:SetTextColor(1, 0.35, 0.35)
	end
	return nil
end

-- Checks a row before saving. Returns the enchant key, or nil and why not.
function PECheckEnchantTriggerRow(enchantText, skipIndex)
	local key = PEFindEnchantKeyByName(enchantText)
	if not key then
		return nil, "\"" .. tostring(enchantText) .. "\" is not an enchant, type part of its name and pick it from the list"
	end
	if not PEIsEnchantLearned(key) then
		return nil, CombinedEnchants[key].name .. " is not learned on this character"
	end
	for i, row in ipairs(PEGetEnchantTriggers()) do
		if i ~= skipIndex and row.enchant == key then
			return nil, CombinedEnchants[key].name .. " already has a line, change that one instead"
		end
	end
	return key
end

-- Whispers are capped at 255 characters: warn when the message, filled in, would be longer
function PEWarnEnchantTriggerLength(message, key)
	local filled = PEFillEnchantTriggerMessage(message, "Longername Lastname", key)
	if string.len(filled) > 255 then
		print(YELLOW .. "Pro Enchanters: the message for " .. CombinedEnchants[key].name .. " is " ..
			string.len(filled) .. " characters once filled in, whispers stop at 255. Shorten it a little." .. ColorClose)
	end
end

-- Words with an unfinished special character are skipped when matching: say so every time one is saved
function PEWarnBadEnchantTriggerWords(words)
	for _, word in ipairs(words or {}) do
		if PEIsBadTriggerWord(word) then
			PE_BAD_WORD_WARNED["trigger|" .. word] = nil
			PEWarnBadWord("trigger", word)
		end
	end
end

function ProEnchantersCreateEnchantTriggersFrame()
	local W, H = 800, 430
	local frame = CreateFrame("Frame", "ProEnchantersEnchantTriggersFrame", UIParent, "BackdropTemplate")
	frame:SetFrameStrata("FULLSCREEN")
	frame:SetSize(W, H)
	frame:SetPoint("TOP", 0, -300)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
	end)
	frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
	frame:SetBackdropBorderColor(unpack(BorderColorOpaque))
	frame:Hide()

	local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque))
	bgTexture:SetSize(W, H - 25)
	bgTexture:SetPoint("TOP", frame, "TOP", 0, -25)

	local titleBg = frame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque))
	titleBg:SetSize(W, 25)
	titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

	local titleHeader = frame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Settings  >  Triggers and Filters  >  Enchant Specific Triggers")

	local instructions = frame:CreateFontString(nil, "OVERLAY")
	instructions:SetFontObject(UIFontBasic)
	instructions:SetPoint("TOP", titleBg, "BOTTOM", 0, -6)
	instructions:SetWidth(W - 40)
	instructions:SetText(DARKORANGE ..
		"Type part of a learned enchant's name and click it in the list, then the message and the trigger words (separated by commas).\n" ..
		"In the message CUSTOMER becomes their name and ENCHANT the enchant's link. These words are checked before your Trigger Words,\n" ..
		"and the enchant is added to the customer's work order when it opens. Right-click it in the trade window to take it off again." ..
		ColorClose)

	-- Column headers
	local columns = { { x = 15, w = 220, text = "Enchant (learned)" }, { x = 250, w = 290, text = "Message" },
		{ x = 555, w = 160, text = "Trigger Words" } }
	local headerY = -88
	for _, column in ipairs(columns) do
		local header = frame:CreateFontString(nil, "OVERLAY")
		header:SetFontObject(UIFontBasic)
		header:SetPoint("TOPLEFT", frame, "TOPLEFT", column.x, headerY)
		header:SetText(column.text)
	end

	local suggest = ProEnchantersEnchantSuggestFrame or PECreateEnchantSuggestFrame()
	frame:HookScript("OnHide", function()
		suggest:Hide()
	end)

	-- An enchant box lost focus: close its search list a moment later (not while the mouse is on the list,
	-- so a slow click on a name still counts), then run after()
	local function whenListDone(box, after)
		C_Timer.After(0.2, function()
			if box:HasFocus() then
				return
			end
			if suggest:IsShown() and suggest.owner == box and suggest:IsMouseOver() == true then
				whenListDone(box, after)
				return
			end
			if suggest.owner == box then
				suggest:Hide()
			end
			if after then
				after()
			end
		end)
	end

	-- Edit box with the template's look; enchant boxes get the search list
	local function makeBox(parent, x, y, width, anchor)
		local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
		box:SetSize(width, 20)
		box:SetPoint("TOPLEFT", anchor or parent, "TOPLEFT", x, y)
		box:SetAutoFocus(false)
		box:SetFontObject("GameFontHighlight")
		box:SetMaxLetters(255)
		return box
	end
	local function makeEnchantBox(parent, x, y, anchor)
		local box = makeBox(parent, x, y, columns[1].w, anchor)
		box:SetScript("OnTextChanged", function(self, userInput)
			PEColorEnchantBox(self)
			if userInput and self:HasFocus() then
				suggest.ShowFor(self)
			end
		end)
		box:SetScript("OnEditFocusGained", function(self)
			suggest.ShowFor(self)
		end)
		box:SetScript("OnEscapePressed", function(self)
			suggest:Hide()
			self:ClearFocus()
		end)
		return box
	end
	local function makeButton(parent, text, width)
		local button = CreateFrame("Button", nil, parent)
		button:SetSize(width, 20)
		local bg = button:CreateTexture(nil, "BACKGROUND")
		bg:SetColorTexture(unpack(ButtonStandardAndThumb))
		bg:SetAllPoints(button)
		button:SetText(text)
		button:GetFontString():SetFont(peFontString, FontSize, "")
		button:SetNormalFontObject("GameFontHighlight")
		button:SetHighlightFontObject("GameFontNormal")
		return button
	end

	-- New line
	local newEnchant = makeEnchantBox(frame, columns[1].x + 5, headerY - 18)
	local newMsg = makeBox(frame, columns[2].x + 5, headerY - 18, columns[2].w)
	local newTrig = makeBox(frame, columns[3].x + 5, headerY - 18, columns[3].w)
	newMsg:SetText(PE_SPECIFIC_DEFAULT_MSG)
	local addButton = makeButton(frame, "Add", 45)
	addButton:SetPoint("LEFT", newTrig, "RIGHT", 8, 0)
	frame.newEnchant, frame.newMsg, frame.newTrig, frame.addButton = newEnchant, newMsg, newTrig, addButton

	local existingHeader = frame:CreateFontString(nil, "OVERLAY")
	existingHeader:SetFontObject(UIFontBasic)
	existingHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, headerY - 52)
	existingHeader:SetText("Existing Enchant Triggers (Enter saves a line, clearing its enchant and trigger words or X removes it)")

	-- Scroll frame for the saved lines
	local scrollTop = headerY - 70
	local scrollHeight = H + scrollTop - 30
	local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scrollFrame:SetSize(W - 25, scrollHeight)
	scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, scrollTop)
	local scrollBg = frame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled))
	scrollBg:SetSize(20, scrollHeight)
	scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, scrollTop)
	local scrollBar = scrollFrame.ScrollBar
	if scrollBar then
		local thumb = scrollBar.GetThumbTexture and scrollBar:GetThumbTexture()
		if thumb then
			thumb:SetTexture(nil)
			thumb:SetColorTexture(unpack(ButtonStandardAndThumb))
			thumb:SetSize(18, 27)
		end
		for _, arrow in ipairs({ scrollBar.ScrollUpButton, scrollBar.ScrollDownButton }) do
			if arrow then
				arrow:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb))
				arrow:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))
				arrow:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))
				arrow:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))
				local arrowText = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
				arrowText:SetText("-")
				arrowText:SetFont(peFontString, FontSize, "")
				arrowText:SetPoint("CENTER", arrow, "CENTER", 0, 0)
			end
		end
	end
	local scrollChild = CreateFrame("Frame")
	scrollChild:SetSize(W - 25, scrollHeight)
	scrollFrame:SetScrollChild(scrollChild)
	frame.scrollChild = scrollChild

	local emptyText = scrollChild:CreateFontString(nil, "OVERLAY")
	emptyText:SetFontObject(UIFontBasic)
	emptyText:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 15, -8)
	emptyText:SetText(GRAY .. "None yet. Example: Enchant Weapon - Fiery Weapon, the message above, trigger words: fiery, firey weap" .. ColorClose)
	frame.emptyText = emptyText

	-- Lines generated for your favorites (Experimental option in Triggers and Filters): read only
	local generatedText = scrollChild:CreateFontString(nil, "OVERLAY")
	generatedText:SetFontObject("GameFontHighlight")
	generatedText:SetFont(peFontString, FontSize, "")
	generatedText:SetWidth(W - 70)
	generatedText:SetJustifyH("LEFT")
	generatedText:SetJustifyV("TOP")
	generatedText:SetWordWrap(true)
	generatedText:Hide()
	frame.generatedText = generatedText

	frame.rows = {}

	-- Saved line -> its boxes
	local function fillRow(widgets, row)
		local info = row.enchant and CombinedEnchants[row.enchant]
		widgets.enchant:SetText(info and info.name or tostring(row.enchant or ""))
		widgets.msg:SetText(row.message or PE_SPECIFIC_DEFAULT_MSG)
		widgets.trig:SetText(table.concat(row.triggers or {}, ", "))
		widgets.enchant:SetCursorPosition(0)
		widgets.msg:SetCursorPosition(0)
		widgets.trig:SetCursorPosition(0)
	end

	-- Boxes -> saved line i. quiet: no messages (focus left the box). Returns true when saved.
	local function saveRow(i, quiet)
		local data = PEGetEnchantTriggers()
		local row, widgets = data[i], frame.rows[i]
		if not row or not widgets then
			return false
		end
		local enchantText = widgets.enchant:GetText()
		local triggers = PEParseEnchantTriggerWords(widgets.trig:GetText())
		if string.match(enchantText, "^%s*$") and #triggers == 0 then
			if not quiet then
				table.remove(data, i)
				frame.Refresh()
			end
			return false
		end
		local key, why = PECheckEnchantTriggerRow(enchantText, i)
		if not key then
			if not quiet then
				print(YELLOW .. "Pro Enchanters: " .. why .. ColorClose)
			end
			return false
		end
		local message = widgets.msg:GetText()
		if string.match(message, "^%s*$") then
			message = PE_SPECIFIC_DEFAULT_MSG
		end
		local changed = row.enchant ~= key or row.message ~= message
			or table.concat(row.triggers or {}, ",") ~= table.concat(triggers, ",")
		row.enchant, row.message, row.triggers = key, message, triggers
		if changed then
			PEWarnEnchantTriggerLength(message, key)
			PEWarnBadEnchantTriggerWords(triggers)
		end
		if not quiet then
			fillRow(widgets, row)
		end
		return true
	end

	local function makeRow(i)
		local y = -8 - (i - 1) * 26
		local widgets = {}
		widgets.enchant = makeEnchantBox(scrollChild, columns[1].x + 5, y)
		widgets.msg = makeBox(scrollChild, columns[2].x + 5, y, columns[2].w)
		widgets.trig = makeBox(scrollChild, columns[3].x + 5, y, columns[3].w)
		widgets.delete = makeButton(scrollChild, "X", 24)
		widgets.delete:SetPoint("LEFT", widgets.trig, "RIGHT", 8, 0)
		widgets.delete:SetScript("OnClick", function()
			local data = PEGetEnchantTriggers()
			if data[widgets.index] then
				table.remove(data, widgets.index)
			end
			frame.Refresh()
		end)
		widgets.enchant.onPick = function()
			saveRow(widgets.index)
		end
		local order = { widgets.enchant, widgets.msg, widgets.trig }
		for n, box in ipairs(order) do
			box:SetScript("OnEnterPressed", function(self)
				suggest:Hide()
				self:ClearFocus()
				saveRow(widgets.index)
			end)
			box:SetScript("OnTabPressed", function()
				order[n % 3 + 1]:SetFocus()
			end)
		end
		widgets.msg:SetScript("OnEditFocusLost", function()
			saveRow(widgets.index, true)
		end)
		widgets.trig:SetScript("OnEditFocusLost", function()
			saveRow(widgets.index, true)
		end)
		-- the enchant box waits a moment, so a click in the search list still counts
		widgets.enchant:SetScript("OnEditFocusLost", function(self)
			whenListDone(self, function()
				if not saveRow(widgets.index, true) then
					local row = PEGetEnchantTriggers()[widgets.index]
					if row then
						fillRow(widgets, row) -- not a learned enchant: back to the saved one
					end
				end
			end)
		end)
		return widgets
	end

	function frame.Refresh()
		local data = PEGetEnchantTriggers()
		for i, row in ipairs(data) do
			local widgets = frame.rows[i] or makeRow(i)
			frame.rows[i] = widgets
			widgets.index = i
			fillRow(widgets, row)
			for _, part in pairs({ widgets.enchant, widgets.msg, widgets.trig, widgets.delete }) do
				part:Show()
			end
		end
		for i = #data + 1, #frame.rows do
			local widgets = frame.rows[i]
			for _, part in pairs({ widgets.enchant, widgets.msg, widgets.trig, widgets.delete }) do
				part:Hide()
			end
		end
		emptyText:SetShown(#data == 0)
		local used = 16 + math.max(#data, 1) * 26
		if PEFavoriteTriggersOn() then
			PE_FAV_TRIGGER_CACHE.checkedAt = nil
			local cache = PEGetFavoriteTriggers()
			local lines = { ORANGE .. "Generated for your favorite enchants (Experimental, read only, default message)." ..
				" To change one, add your own line for it above:" .. ColorClose }
			for _, row in ipairs(cache.rows) do
				local words = #row.triggers > 0 and table.concat(row.triggers, ", ")
					or (GREY .. "no words that only mean this enchant, add your own line for it" .. ColorClose)
				table.insert(lines, GREEN .. CombinedEnchants[row.enchant].name .. ":" .. ColorClose .. " " .. words)
			end
			for _, key in ipairs(cache.own) do
				table.insert(lines, GREEN .. CombinedEnchants[key].name .. ":" .. ColorClose .. GREY ..
					" your own line above is used" .. ColorClose)
			end
			if #cache.rows + #cache.own == 0 then
				table.insert(lines, GREY .. "No learned favorites yet: right-click enchants in the Enchants window to favorite them." .. ColorClose)
			end
			generatedText:SetText(table.concat(lines, "\n"))
			generatedText:ClearAllPoints()
			generatedText:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 15, -used)
			generatedText:Show()
			used = used + (generatedText:GetStringHeight() or 0) + 12
		else
			generatedText:Hide()
		end
		scrollChild:SetHeight(math.max(scrollHeight, used))
	end

	-- Adds the new line. Returns true when added.
	function frame.AddNew()
		suggest:Hide()
		local key, why = PECheckEnchantTriggerRow(newEnchant:GetText())
		if not key then
			print(YELLOW .. "Pro Enchanters: " .. why .. ColorClose)
			return false
		end
		local triggers = PEParseEnchantTriggerWords(newTrig:GetText())
		if #triggers == 0 then
			print(YELLOW .. "Pro Enchanters: add at least one trigger word for " .. CombinedEnchants[key].name .. ColorClose)
			newTrig:SetFocus()
			return false
		end
		local message = newMsg:GetText()
		if string.match(message, "^%s*$") then
			message = PE_SPECIFIC_DEFAULT_MSG
		end
		table.insert(PEGetEnchantTriggers(), { enchant = key, message = message, triggers = triggers })
		PEWarnEnchantTriggerLength(message, key)
		PEWarnBadEnchantTriggerWords(triggers)
		newEnchant:SetText("")
		newMsg:SetText(PE_SPECIFIC_DEFAULT_MSG)
		newTrig:SetText("")
		newEnchant:ClearFocus()
		newMsg:ClearFocus()
		newTrig:ClearFocus()
		frame.Refresh()
		return true
	end
	addButton:SetScript("OnClick", function()
		frame.AddNew()
	end)
	newEnchant.onPick = function()
		newTrig:SetFocus()
	end
	local newOrder = { newEnchant, newMsg, newTrig }
	for n, box in ipairs(newOrder) do
		box:SetScript("OnEnterPressed", function()
			frame.AddNew()
		end)
		box:SetScript("OnTabPressed", function()
			newOrder[n % 3 + 1]:SetFocus()
		end)
	end
	newEnchant:SetScript("OnEditFocusLost", function(self)
		whenListDone(self)
	end)

	-- Bottom bar
	local closeBg = frame:CreateTexture(nil, "OVERLAY")
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque))
	closeBg:SetSize(W - 2, 24)
	closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)

	local backButton = CreateFrame("Button", nil, frame)
	backButton:SetSize(200, 25)
	backButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0)
	backButton:SetText("< Back to Triggers and Filters")
	backButton:GetFontString():SetFont(peFontString, FontSize, "")
	backButton:SetNormalFontObject("GameFontHighlight")
	backButton:SetHighlightFontObject("GameFontNormal")
	backButton:SetScript("OnClick", function()
		PECloseEnchantTriggers()
	end)
	frame.backButton = backButton

	local helpReminderHeader = frame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	frame:SetScript("OnShow", function()
		newEnchant:SetText("")
		newMsg:SetText(PE_SPECIFIC_DEFAULT_MSG)
		newTrig:SetText("")
		frame.Refresh()
	end)

	return frame
end

-- From Triggers and Filters: opens in the same place, Back returns there
function PEOpenEnchantTriggers()
	local page = ProEnchantersEnchantTriggersFrame
	local from = ProEnchantersTriggersFrame
	if not page then
		return
	end
	local left, top = from and from:GetLeft(), from and from:GetTop()
	if left and top then
		page:ClearAllPoints()
		page:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
	page:Show()
	if from then
		from:Hide()
	end
end

function PECloseEnchantTriggers()
	local page = ProEnchantersEnchantTriggersFrame
	local back = ProEnchantersTriggersFrame
	if not page then
		return
	end
	local left, top = page:GetLeft(), page:GetTop()
	page:Hide()
	if back then
		if left and top then
			back:ClearAllPoints()
			back:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		back:Show()
	end
end

function ProEnchantersCreateWhisperTriggersFrame()
	local frame = CreateFrame("Frame", "ProEnchantersWhisperTriggersFrame", UIParent, "BackdropTemplate")
	frame:SetFrameStrata("FULLSCREEN")
	frame:SetSize(800, 350) -- Adjust height as needed
	frame:SetPoint("TOP", 0, -300)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	frame:SetBackdrop(backdrop)
	frame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	frame:Hide()

	-- Create a full background texture
	local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(800, 325)
	bgTexture:SetPoint("TOP", frame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = frame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(800, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader = frame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Whisper Trigger Commands")


	-- Scroll frame setup...
	local WhisperTriggerScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersOptionsScrollFrame", frame,
		"UIPanelScrollFrameTemplate")
	WhisperTriggerScrollFrame:SetSize(775, 300)
	WhisperTriggerScrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)

	--Create a scroll background
	local scrollBg = frame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(20, 300)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)

	-- Access the Scroll Bar
	local scrollBar = WhisperTriggerScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	thumbTexture:SetSize(18, 27)
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetSize(800, 300) -- Adjust height based on the number of elements
	WhisperTriggerScrollFrame:SetScrollChild(ScrollChild)

	-- Scroll child items below

	-- Create a title for Options

	local InstructionsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", ScrollChild, "TOP", 0, -10)
	InstructionsHeader:SetText(DARKORANGE ..
		"Add !commands and their responses below, hit enter on a line to save the line.\nBoth lines must have information. Commands do have to start with a ! to work.\nResponses need to be under 256 characters to fit within WoW's character limitations, character counter is on the right beside each line.\nYou can include item links in your message by adding the items ID encased in [], example: [11083] will return as Soul Dust (max 5 item links in a message)\nLook up item ID's on wowhead, soul dust as an example: https://www.wowhead.com/classic/item=" ..
		ColorClose ..
		YELLOWGREEN ..
		11083 ..
		ColorClose ..
		DARKORANGE ..
		"/soul-dust\nTo modify a command, change either its command box and hit enter or its response box and hit enter.\nTo delete a line, delete BOTH fields before hitting enter, blank commands with blank responses are removed.\nPlayer's can also whisper you for the required mats by whispering you the !enchant, it must match the enchant name exactly.\nExample - Player whispers: !enchant boots - stamina" ..
		ColorClose)

	-- Create a reset button at the bottom
	local hideButton = CreateFrame("Button", nil, ScrollChild)
	hideButton:SetSize(100, 25)                                  -- Adjust size as needed
	hideButton:SetPoint("TOP", InstructionsHeader, "BOTTOM", 0, -2) -- Adjust position as needed
	hideButton:SetText(GRAY .. "Hide Instructions" .. ColorClose)
	local hideButtonText = hideButton:GetFontString()
	hideButtonText:SetFont(peFontString, FontSize, "")
	hideButton:SetNormalFontObject("GameFontHighlight")
	hideButton:SetHighlightFontObject("GameFontNormal")
	local hideButtonStatus = false
	hideButton:SetScript("OnClick", function()
		if hideButtonStatus == true then
			hideButtonStatus = false
			hideButton:SetText(GRAY .. "Hide Instructions" .. ColorClose)
			InstructionsHeader:SetText(DARKORANGE ..
				"Add !commands and their responses below, hit enter on a line to save the line.\nBoth lines must have information. Commands do have to start with a ! to work.\nResponses need to be under 250 characters to fit within WoW's character limitations, character counter is on the right beside each line.\nYou can include item links in your message by adding the items ID encased in [], example: [11083] will return as Soul Dust (max 5 item links in a message)\nLook up item ID's on wowhead, soul dust as an example: https://www.wowhead.com/classic/item=" ..
				ColorClose ..
				YELLOWGREEN ..
				11083 ..
				ColorClose ..
				DARKORANGE ..
				"/soul-dust\nTo modify a command, change either its command box and hit enter or its response box and hit enter.\nTo delete a line, delete BOTH fields before hitting enter, blank commands with blank responses are removed.\nPlayer's can also whisper you for the required mats by whispering you the !enchant, it must match the enchant name exactly.\nExample - Player whispers: !enchant boots - stamina" ..
				ColorClose)
		elseif hideButtonStatus == false then
			hideButtonStatus = true
			hideButton:SetText(GRAY .. "Show Instructions" .. ColorClose)
			InstructionsHeader:SetText(DARKORANGE ..
				"Add !commands and their responses below, hit enter on a line to save the line." .. ColorClose)
		end
	end)


	local scrollHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	scrollHeader:SetFontObject(UIFontBasic)
	scrollHeader:SetPoint("TOP", hideButton, "BOTTOM", -230, -5)
	scrollHeader:SetText("Enter new Command name and Command response")

	-- Initialize the buttons table if it doesn't exist
	if not frame.fieldscmd then
		frame.fieldscmd = {}
		frame.fieldsmsg = {}
	end

	local wtYvalue = wtYvalue or 0


	local function createWhisperTriggers()
		RemoveWhisperTriggers()
		wtYvalue = -25

		for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
			for cmd, msg in pairs(v) do
				-- Create Cmd Box
				local cmdBox = CreateFrame("EditBox", "cmdBox" .. i, ScrollChild, "InputBoxTemplate")
				cmdBox:SetSize(100, 20)
				cmdBox:SetPoint("TOPLEFT", cmdBoxMain, "BOTTOMLEFT", 0, wtYvalue - 15)
				cmdBox:SetAutoFocus(false)
				cmdBox:SetFontObject("GameFontHighlight")
				cmdBox:SetText(tostring(cmd))
				local defaultCmd = tostring(cmd)

				-- Create Cmd Box
				local msgBox = CreateFrame("EditBox", "msgBox" .. i, ScrollChild, "InputBoxTemplate")
				msgBox:SetSize(550, 20)
				msgBox:SetPoint("TOPLEFT", cmdBox, "TOPRIGHT", 20, 0)
				msgBox:SetAutoFocus(false)
				msgBox:SetFontObject("GameFontHighlight")
				msgBox:SetText(tostring(msg))
				msgBox:SetScript("OnTabPressed", function() cmdBox:SetFocus() end)
				cmdBox:SetScript("OnTabPressed", function() msgBox:SetFocus() end)
				local defaultMsg = tostring(msg)

				local charLimit = CreateFrame("EditBox", "charLimitBox" .. i, ScrollChild)
				charLimit:SetSize(40, 20)
				charLimit:SetPoint("TOPLEFT", msgBox, "TOPRIGHT", 15, 0)
				charLimit:SetAutoFocus(false)
				charLimit:EnableMouse(false)
				charLimit:EnableKeyboard(false)
				charLimit:SetFontObject("GameFontHighlight")
				local msgLength = string.len(tostring(msgBox:GetText()))
				local msgLengthText = GRAY .. tostring(msgLength) .. ColorClose
				if msgLength >= 256 then
					msgLengthText = RED .. tostring(msgLength) .. ColorClose
				end
				charLimit:SetText(msgLengthText)

				table.insert(frame.fieldscmd, cmdBox)
				table.insert(frame.fieldsmsg, msgBox)
				table.insert(frame.fieldsmsg, charLimit)

				msgBox:SetScript("OnEnterPressed", function(Self)
					local newcmdBox = cmdBox:GetText()
					local newmsgBox = msgBox:GetText()
					local startPos, endPos = string.find(newcmdBox, "!")
					if newmsgBox == "" then
						if newcmdBox == "" then
							ProEnchantersOptions.whispertriggers[i] = nil

							-- Create a new table to hold the reordered elements
							local reorderedTriggers = {}
							for _, v in pairs(ProEnchantersOptions.whispertriggers) do
								table.insert(reorderedTriggers, v)
							end

							-- Replace the old table with the new, reordered table
							ProEnchantersOptions.whispertriggers = reorderedTriggers

							createWhisperTriggers()
							Self:ClearFocus()
						else
							createWhisperTriggers()
							Self:ClearFocus()
						end
					elseif newmsgBox ~= "" then
						if startPos then
							if startPos == 1 then
								ProEnchantersOptions.whispertriggers[i] = { [newcmdBox] = newmsgBox }
								createWhisperTriggers()
								Self:ClearFocus()
							else
								print("Command must start with !")
							end
						else
							print("Command must start with !")
						end
					end
				end)

				cmdBox:SetScript("OnEnterPressed", function(Self)
					local newcmdBox = cmdBox:GetText()
					local newmsgBox = msgBox:GetText()
					local startPos, endPos = string.find(newcmdBox, "!")
					if newcmdBox == "" then
						if newmsgBox == "" then
							ProEnchantersOptions.whispertriggers[i] = nil

							-- Create a new table to hold the reordered elements
							local reorderedTriggers = {}
							for _, v in pairs(ProEnchantersOptions.whispertriggers) do
								table.insert(reorderedTriggers, v)
							end

							-- Replace the old table with the new, reordered table
							ProEnchantersOptions.whispertriggers = reorderedTriggers

							createWhisperTriggers()
							Self:ClearFocus()
						else
							createWhisperTriggers()
							Self:ClearFocus()
						end
					elseif newcmdBox ~= "" then
						if startPos then
							if startPos == 1 then
								ProEnchantersOptions.whispertriggers[i] = { [newcmdBox] = newmsgBox }
								createWhisperTriggers()
								Self:ClearFocus()
							else
								print("Command must start with !")
							end
						else
							print("Command must start with !")
						end
					end
				end)
			end
			wtYvalue = wtYvalue - 25
		end
	end

	-- Create Cmd Box
	local cmdBoxMain = CreateFrame("EditBox", "cmdBoxMain", ScrollChild, "InputBoxTemplate")
	cmdBoxMain:SetSize(100, 20)
	cmdBoxMain:SetPoint("TOPLEFT", scrollHeader, "BOTTOMLEFT", 10, wtYvalue - 10)
	cmdBoxMain:SetAutoFocus(false)
	cmdBoxMain:SetFontObject("GameFontHighlight")
	cmdBoxMain:SetText("")
	cmdBoxMain:SetScript("OnTextChanged", function()
		local newcmdBox = cmdBoxMain:GetText()
		--stuff
	end)
	cmdBoxMain:SetScript("OnEnterPressed", function(Self)
		local newcmdBox = cmdBoxMain:GetText()
		local newmsgBox = msgBoxMain:GetText()
		local startPos, endPos = string.find(newcmdBox, "!")
		if newcmdBox == "" then
			return
		elseif newmsgBox == "" then
			return
		end
		for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
			for cmd, msg in pairs(v) do
				if tostring(newcmdBox) == tostring(cmd) then
					print("Duplicate found")
					Self:ClearFocus()
					return
				end
			end
		end
		if startPos then
			if startPos == 1 then
				table.insert(ProEnchantersOptions.whispertriggers, { [newcmdBox] = newmsgBox })
				createWhisperTriggers()
				cmdBoxMain:SetText("")
				msgBoxMain:SetText("")
				Self:ClearFocus()
			else
				print("Command must start with !")
			end
		else
			print("Command must start with !")
		end
	end)

	-- Create Cmd Box
	local msgBoxMain = CreateFrame("EditBox", "msgBoxMain", ScrollChild, "InputBoxTemplate")
	msgBoxMain:SetSize(550, 20)
	msgBoxMain:SetPoint("TOPLEFT", cmdBoxMain, "TOPRIGHT", 20, 0)
	msgBoxMain:SetAutoFocus(false)
	msgBoxMain:SetFontObject("GameFontHighlight")
	msgBoxMain:SetText("")
	msgBoxMain:SetScript("OnEnterPressed", function(Self)
		local newcmdBox = cmdBoxMain:GetText()
		local newmsgBox = msgBoxMain:GetText()
		local startPos, endPos = string.find(newcmdBox, "!")
		if newcmdBox == "" then
			return
		elseif newmsgBox == "" then
			return
		end
		for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
			for cmd, msg in pairs(v) do
				if tostring(newcmdBox) == tostring(cmd) then
					print("Duplicate found")
					Self:ClearFocus()
					return
				end
			end
		end
		if startPos then
			if startPos == 1 then
				table.insert(ProEnchantersOptions.whispertriggers, { [newcmdBox] = newmsgBox })
				createWhisperTriggers()
				cmdBoxMain:SetText("")
				msgBoxMain:SetText("")
				Self:ClearFocus()
			else
				print("Command must start with !")
			end
		else
			print("Command must start with !")
		end
	end)

	msgBoxMain:SetScript("OnTabPressed", function() cmdBoxMain:SetFocus() end)
	cmdBoxMain:SetScript("OnTabPressed", function() msgBoxMain:SetFocus() end)

	local existingHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	existingHeader:SetFontObject(UIFontBasic)
	existingHeader:SetPoint("TOPLEFT", cmdBoxMain, "BOTTOMLEFT", -10, -15)
	existingHeader:SetText("Existing Commands")

	createWhisperTriggers()

	-- Create a close button background
	local closeBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(800 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)


	-- Create a reset button at the bottom
	local clearAllButton = CreateFrame("Button", nil, frame)
	clearAllButton:SetSize(100, 25)                                     -- Adjust size as needed
	clearAllButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	clearAllButton:SetText("Reset commands?")
	local clearAllButtonText = clearAllButton:GetFontString()
	clearAllButtonText:SetFont(peFontString, FontSize, "")
	clearAllButton:SetNormalFontObject("GameFontHighlight")
	clearAllButton:SetHighlightFontObject("GameFontNormal")
	clearAllButton:SetScript("OnClick", function()
		for k, v in ipairs(ProEnchantersOptions.whispertriggers) do
			wipe(ProEnchantersOptions.whispertriggers)
		end
		for _, t in ipairs(PEWhisperTriggersOriginal) do
			table.insert(ProEnchantersOptions.whispertriggers, t)
		end
		createWhisperTriggers()
	end)

	local importButton = CreateFrame("Button", nil, frame)
	importButton:SetSize(80, 25)                                -- Adjust size as needed
	importButton:SetPoint("RIGHT", clearAllButton, "LEFT", -10, 0) -- Adjust position as needed
	importButton:SetText("Import/Export")
	local importButtonText = importButton:GetFontString()
	importButtonText:SetFont(peFontString, FontSize, "")
	importButton:SetNormalFontObject("GameFontHighlight")
	importButton:SetHighlightFontObject("GameFontNormal")
	importButton:SetScript("OnClick", function()
		frame:Hide()
		ProEnchantersImportFrame:Show()
	end)


	local closeButton = CreateFrame("Button", nil, frame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		frame:Hide()
		ProEnchantersOptionsFrame:Show()
	end)

	-- Help Reminder
	local helpReminderHeader = frame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	-- frame On Show Script
	frame:SetScript("OnShow", function()
		RemoveWhisperTriggers()
		createWhisperTriggers()
	end)

	frame:SetScript("OnHide", function()
		-- Stuff
	end)

	return frame
end

function ProEnchantersCreateImportFrame()
	local frame = CreateFrame("Frame", "ProEnchantersImportFrame", UIParent, "BackdropTemplate")
	frame:SetFrameStrata("FULLSCREEN")
	frame:SetSize(800, 700) -- Adjust height as needed
	frame:SetPoint("TOP", 0, -300)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	frame:SetBackdrop(backdrop)
	frame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	frame:Hide()

	-- Create a full background texture
	local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(800, 675)
	bgTexture:SetPoint("TOP", frame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = frame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(800, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader = frame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Commands Import/Export")


	-- Scroll frame setup...
	local ImportScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersImportScrollFrame", frame,
		"UIPanelScrollFrameTemplate")
	ImportScrollFrame:SetSize(775, 650)
	ImportScrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)

	--Create a scroll background
	local scrollBg = frame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(20, 650)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)

	-- Access the Scroll Bar
	local scrollBar = ImportScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	thumbTexture:SetSize(18, 27)
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetSize(800, 650) -- Adjust height based on the number of elements
	ImportScrollFrame:SetScrollChild(ScrollChild)

	-- Scroll child items below

	-- Create a title for Options

	local InstructionsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", ScrollChild, "TOP", 0, -10)
	InstructionsHeader:SetText(DARKORANGE ..
		"Copy the text below and save it to a file for exporting.\nAdd or replace the text below and hit import to bulk change commands." ..
		ColorClose)

	-- Create a reset button at the bottom
	local hideButton = CreateFrame("Button", nil, ScrollChild)
	hideButton:SetSize(100, 25)                                  -- Adjust size as needed
	hideButton:SetPoint("TOP", InstructionsHeader, "BOTTOM", 0, -2) -- Adjust position as needed
	hideButton:SetText(GRAY .. "Show Instructions" .. ColorClose)
	local hideButtonText = hideButton:GetFontString()
	hideButtonText:SetFont(peFontString, FontSize, "")
	hideButton:SetNormalFontObject("GameFontHighlight")
	hideButton:SetHighlightFontObject("GameFontNormal")
	local hideButtonStatus = true
	hideButton:SetScript("OnClick", function()
		if hideButtonStatus == true then
			hideButtonStatus = false
			hideButton:SetText(GRAY .. "Hide Instructions" .. ColorClose)
			InstructionsHeader:SetText(DARKORANGE ..
				"Copy the text below and save it to a file for exporting.\nAdd or replace the text below and hit import to bulk change commands.\nFormat needs to stay the same where it is a '!command,response' and then a new line.\nThis will overwrite your commands so make sure you backup first by copying the text and saving it somewhere.\nUse Ctrl+A, Ctrl+C, and Ctrl+V to Select All, Copy, and Paste text into the box easily.\nPre-made import lists can be found on the Supporters discord channel: https://discord.gg/9CMhszeJfu" ..
				ColorClose)
		elseif hideButtonStatus == false then
			hideButtonStatus = true
			hideButton:SetText(GRAY .. "Show Instructions" .. ColorClose)
			InstructionsHeader:SetText(DARKORANGE ..
				"Copy the text below and save it to a file for exporting.\nAdd or replace the text below and hit import to bulk change commands." ..
				ColorClose)
		end
	end)


	local scrollHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	scrollHeader:SetFontObject(UIFontBasic)
	scrollHeader:SetPoint("TOP", hideButton, "BOTTOM", -230, -5)
	scrollHeader:SetText("Modify the text below in the same format presented")

	-- Initialize the buttons table if it doesn't exist
	if not frame.fieldscmd then
		frame.fieldscmd = {}
		frame.fieldsmsg = {}
	end

	local function getWhisperTriggers()
		local lines = {} -- Table to hold each cmd,msg pair
		for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
			for cmd, msg in pairs(v) do
				-- Insert the cmd,msg pair as a string into the lines table
				table.insert(lines, cmd .. "," .. msg)
			end
		end
		-- Concatenate all the lines with a newline separator
		local whisperTriggersLine = table.concat(lines, "\n")
		return whisperTriggersLine
	end

	-- Create Cmd Box
	local cmdBoxMain = CreateFrame("EditBox", "cmdBoxMain", ScrollChild)
	cmdBoxMain:SetSize(700, 625)
	cmdBoxMain:SetPoint("TOPLEFT", scrollHeader, "BOTTOMLEFT", -15, -10)
	cmdBoxMain:SetAutoFocus(false)
	cmdBoxMain:SetMultiLine(true)
	cmdBoxMain:SetFontObject("GameFontHighlight")
	cmdBoxMain:SetText(getWhisperTriggers())
	cmdBoxMain:SetScript("OnTextChanged", function()
		--stuff
	end)
	cmdBoxMain:SetScript("OnEscapePressed", function(Self)
		Self:ClearFocus()
	end)

	-- Create a close button background
	local cmdBoxMainBg = ScrollChild:CreateTexture(nil, "OVERLAY")
	cmdBoxMainBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	cmdBoxMainBg:SetPoint("TOPLEFT", cmdBoxMain, "TOPLEFT", -5, 5)
	cmdBoxMainBg:SetPoint("BOTTOMRIGHT", cmdBoxMain, "BOTTOMRIGHT", 5, -20)

	local function importWhisperTriggers()
		ProEnchantersOptions.whispertriggers = {}
		local newTriggers = cmdBoxMain:GetText()
		-- Iterate over each line in the input string
		for line in string.gmatch(newTriggers, "[^\n]+") do
			-- Split the line by a comma to separate the command and the message
			local cmd, msg = line:match("([^,]+),(.+)")
			if cmd and msg then
				-- Insert the command and message into the table
				table.insert(ProEnchantersOptions.whispertriggers, { [cmd] = msg })
			end
		end
	end


	-- Create a close button background
	local closeBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(800 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)


	local importButton = CreateFrame("Button", nil, frame)
	importButton:SetSize(80, 25)                                      -- Adjust size as needed
	importButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	importButton:SetText("Import/Export")
	local importButtonText = importButton:GetFontString()
	importButtonText:SetFont(peFontString, FontSize, "")
	importButton:SetNormalFontObject("GameFontHighlight")
	importButton:SetHighlightFontObject("GameFontNormal")
	importButton:SetScript("OnClick", function()
		importWhisperTriggers()
		print(YELLOWGREEN .. "Commands Imported." .. ColorClose)
	end)


	local closeButton = CreateFrame("Button", nil, frame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		frame:Hide()
		ProEnchantersWhisperTriggersFrame:Show()
	end)

	-- Help Reminder
	local helpReminderHeader = frame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	-- frame On Show Script
	frame:SetScript("OnShow", function()
		print(RED .. "Make sure you copy the text and save it somewhere first to act as a backup before doing an import!")
		cmdBoxMain:SetText(getWhisperTriggers())
	end)

	frame:SetScript("OnHide", function()
		-- Stuff
	end)

	return frame
end

function ProEnchantersCreateGoldFrame()
	local frame = CreateFrame("Frame", "ProEnchantersGoldFrame", UIParent, "BackdropTemplate")
	frame:SetFrameStrata("FULLSCREEN")
	frame:SetSize(500, 600) -- Adjust height as needed
	frame:SetPoint("TOP", 0, -300)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	frame:SetBackdrop(backdrop)
	frame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	frame:Hide()

	-- Create a full background texture
	local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(500, 575)
	bgTexture:SetPoint("TOP", frame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = frame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(500, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader = frame:CreateFontString(nil, "OVERLAY")
	titleHeader:SetFontObject(UIFontBasic)
	titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader:SetText("Pro Enchanters Gold Log")


	-- Scroll frame setup...
	local GoldScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersGoldScrollFrame", frame,
		"UIPanelScrollFrameTemplate")
	GoldScrollFrame:SetSize(475, 550)
	GoldScrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)

	--Create a scroll background
	local scrollBg = frame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(20, 550)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)

	-- Access the Scroll Bar
	local scrollBar = GoldScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	thumbTexture:SetSize(18, 27)
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetSize(475, 550) -- Adjust height based on the number of elements
	GoldScrollFrame:SetScrollChild(ScrollChild)

	-- Scroll child items below

	-- Create a title for Options

	local InstructionsHeader = ScrollChild:CreateFontString(nil, "OVERLAY")
	InstructionsHeader:SetFontObject(UIFontBasic)
	InstructionsHeader:SetPoint("TOP", ScrollChild, "TOP", 0, -10)
	InstructionsHeader:SetText(DARKORANGE ..
		"Gold traded to your by players while you have the add-on window open.\nThis number may be slightly inaccurate but should give a rough idea\nof how much gold has been made while enchanting." ..
		ColorClose)



	-- Create Cmd Box
	local goldLogEditBox = CreateFrame("EditBox", "cmdBoxMain", ScrollChild)
	goldLogEditBox:SetSize(450, 525)
	goldLogEditBox:SetPoint("TOP", ScrollChild, "TOP", 0, -65)
	goldLogEditBox:SetAutoFocus(false)
	goldLogEditBox:SetMultiLine(true)
	goldLogEditBox:EnableMouse(false)
	goldLogEditBox:EnableKeyboard(false)
	goldLogEditBox:SetFontObject("GameFontHighlight")
	goldLogEditBox:SetText("Temp text, you should not be seeing this")
	goldLogEditBox:SetScript("OnTextChanged", function()
		--stuff
	end)
	goldLogEditBox:SetScript("OnEscapePressed", function(Self)
		Self:ClearFocus()
	end)

	ProEnchantersGoldFrame.goldLogEditBox = goldLogEditBox
	-- ProEnchantersGoldFrame.goldLogEditBox:SetText(PEGoldSessionLogText())

	-- Create a close button background
	local goldLogEditBoxBg = ScrollChild:CreateTexture(nil, "OVERLAY")
	goldLogEditBoxBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	goldLogEditBoxBg:SetPoint("TOPLEFT", goldLogEditBox, "TOPLEFT", -5, 5)
	goldLogEditBoxBg:SetPoint("BOTTOMRIGHT", goldLogEditBox, "BOTTOMRIGHT", 5, -20)


	-- Create a close button background
	local closeBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(500 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)


	local closeButton = CreateFrame("Button", nil, frame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		frame:Hide()
	end)

	local loadFlag = "first"

	---- Reset Button
	local nextButton = CreateFrame("Button", nil, frame)
	nextButton:SetSize(75, 25)                                      -- Adjust size as needed
	nextButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	nextButton:SetText("Load Top 100")
	local nextButtonText = nextButton:GetFontString()
	nextButtonText:SetFont(peFontString, FontSize, "")
	nextButton:SetNormalFontObject("GameFontHighlight")
	nextButton:SetHighlightFontObject("GameFontNormal")
	nextButton:SetScript("OnClick", function()
		if loadFlag == "first" then
			goldLogEditBox:SetText(PEGoldLogText100()) --PEGoldLogText100()
			loadFlag = "second"
			--print(YELLOWGREEN .. "Top 100 gold logs loaded." .. ColorClose)
			nextButton:SetText("Load All")
		elseif loadFlag == "second" then
			goldLogEditBox:SetText(PEGoldLogText()) --PEGoldLogText100()
			loadFlag = "third"
			--print(YELLOWGREEN .. "All gold logs loaded." .. ColorClose)
			nextButton:SetText("Load Session")
		else
			goldLogEditBox:SetText(PEGoldSessionLogText())
			loadFlag = "first"
			--print(YELLOWGREEN .. "Session gold logs loaded." .. ColorClose)
			nextButton:SetText("Load Top 100")
		end
	end)

	---- Reset Button
	local resetButton = CreateFrame("Button", nil, frame)
	resetButton:SetSize(60, 25)                                      -- Adjust size as needed
	resetButton:SetPoint("RIGHT", nextButton, "LEFT", -5, 0) -- Adjust position as needed
	resetButton:SetText("Reset Session")
	local resetButtonText = resetButton:GetFontString()
	resetButtonText:SetFont(peFontString, FontSize, "")
	resetButton:SetNormalFontObject("GameFontHighlight")
	resetButton:SetHighlightFontObject("GameFontNormal")
	resetButton:SetScript("OnClick", function()
		ProEnchantersOptions["GoldSessionDate"] = PEGetSessionDate()
		ProEnchantersSessionLog = {}
		ResetGoldTraded()
		goldLogEditBox:SetText(PEGoldSessionLogText())
		loadFlag = "first"
		print(YELLOWGREEN .. "Session gold logs reset." .. ColorClose)
		nextButton:SetText("Load Top 100")
	end)

	-- Help Reminder
	local helpReminderHeader = frame:CreateFontString(nil, "OVERLAY")
	helpReminderHeader:SetFontObject(UIFontBasic)
	helpReminderHeader:SetPoint("BOTTOM", closeBg, "BOTTOM", 0, 5)
	helpReminderHeader:SetText(STEELBLUE .. "Thanks for using Pro Enchanters!" .. ColorClose)

	-- frame On Show Script
	frame:SetScript("OnShow", function()
		goldLogEditBox:SetText(PEGoldSessionLogText())
		nextButton:SetText("Load Top 100")
		loadFlag = "first"
	end)

	frame:SetScript("OnHide", function()
		goldLogEditBox:SetText(PEGoldSessionLogText())
		nextButton:SetText("Load Top 100")
		loadFlag = "first"
	end)

	return frame
end

function ProEnchantersCreateGoldPerHourFrame()
	local GoldPerHourFrame = CreateFrame("Frame", "ProEnchantersGoldPerHourFrame", UIParent, "BackdropTemplate")
	GoldPerHourFrame:SetFrameStrata("TOOLTIP")
	GoldPerHourFrame:SetSize(280, 88) -- 5 lines + room for the Reset button
	GoldPerHourFrame:SetPoint("TOP", 0, -100)
	GoldPerHourFrame:SetMovable(true)
	GoldPerHourFrame:EnableMouse(true)
	GoldPerHourFrame:RegisterForDrag("LeftButton")
	GoldPerHourFrame:SetScript("OnDragStart", GoldPerHourFrame.StartMoving)
	GoldPerHourFrame:SetScript("OnDragStop", function()
		GoldPerHourFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	GoldPerHourFrame:SetBackdrop(backdrop)
	GoldPerHourFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	GoldPerHourFrame:Hide()

	-- Create a full background texture
	local bgTexture = GoldPerHourFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetAllPoints(GoldPerHourFrame)

		-- Create Edit Box
	local editBox = CreateFrame("EditBox", "GoldPerHourEditBox", GoldPerHourFrame)
	editBox:SetSize(300, 88)
	editBox:SetPoint("TOPLEFT", GoldPerHourFrame, "TOPLEFT", 5, -5)
	editBox:SetPoint("BOTTOMRIGHT", GoldPerHourFrame, "BOTTOMRIGHT", -5, 5)
	editBox:SetAutoFocus(false)
	editBox:SetMultiLine(true)
	editBox:EnableMouse(false)
	editBox:EnableKeyboard(false)
	editBox:SetFontObject("GameFontHighlight")
	editBox:SetText("")
	GoldPerHourFrame.goldLogEditBox = editBox

	-- Size the window to the text: as wide as the widest line, as tall as the lines.
	-- Runs every time the text changes, so it always fits exactly.
	local PADDING = 5        -- same gap as the edit box anchors above
	local CARET_SLACK = 6    -- an edit box wraps a line that exactly fills it, keep a little room
	local RESET_ROOM = 48    -- the Reset button sits over the right end of the last line
	local measure = GoldPerHourFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	measure:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 100, -100) -- off screen, unconstrained width
	measure:SetAlpha(0)
	local function FitToText()
		local text = editBox:GetText() or ""
		if text == "" then return end
		local widest, lastWidth, lines = 0, 0, 0
		for line in (text .. "\n"):gmatch("(.-)\n") do
			lines = lines + 1
			measure:SetText(line ~= "" and line or " ")
			lastWidth = measure:GetStringWidth() or 0
			widest = math.max(widest, lastWidth)
		end
		measure:SetText("X")
		local lineHeight = measure:GetStringHeight() or 12
		local width = math.max(widest, lastWidth + RESET_ROOM)
		width = math.ceil(width + PADDING * 2 + CARET_SLACK)
		local height = math.ceil(lines * lineHeight + PADDING * 2 + 2)
		if math.abs(width - GoldPerHourFrame:GetWidth()) >= 1 or math.abs(height - GoldPerHourFrame:GetHeight()) >= 1 then
			GoldPerHourFrame:SetSize(width, height)
		end
	end
	GoldPerHourFrame.FitToText = FitToText
	-- every SetText (the 1 second refresh, a tip, /pegph, a reset) resizes straight away
	editBox:SetScript("OnTextChanged", function() FitToText() end)

	-- Reset button (bottom right). Its own session: the Gold Log reset does not touch it and it never
	-- resets by itself. First click asks, a second click within 3 seconds resets.
	local resetButton = CreateFrame("Button", nil, GoldPerHourFrame)
	resetButton:SetSize(40, 18)
	resetButton:SetPoint("BOTTOMRIGHT", GoldPerHourFrame, "BOTTOMRIGHT", -3, 3)
	resetButton:SetText("Reset")
	local resetButtonText = resetButton:GetFontString()
	resetButtonText:SetFont(peFontString, FontSize, "")
	resetButtonText:SetJustifyH("RIGHT")
	resetButton:SetNormalFontObject("GameFontHighlight")
	resetButton:SetHighlightFontObject("GameFontNormal")
	local confirmUntil = 0
	resetButton:SetScript("OnClick", function(self)
		if GetTime() <= confirmUntil then
			confirmUntil = 0
			PEResetGoldTracking()
			PEUpdateGoldPerHourFrame()
			self:SetText("Reset")
			print(YELLOWGREEN .. "Gold per hour session reset." .. ColorClose)
		else
			confirmUntil = GetTime() + 3
			self:SetText(RED .. "Confirm" .. ColorClose)
			C_Timer.After(3, function()
				if GetTime() > confirmUntil then
					self:SetText("Reset")
				end
			end)
		end
	end)

	-- Refresh once a second, only while the frame is up (a hidden frame gets no OnUpdate).
	local elapsedSinceUpdate = 0
	GoldPerHourFrame:SetScript("OnShow", function()
		elapsedSinceUpdate = 0
		PEUpdateGoldPerHourFrame()
	end)
	GoldPerHourFrame:SetScript("OnUpdate", function(self, elapsed)
		elapsedSinceUpdate = elapsedSinceUpdate + elapsed
		if elapsedSinceUpdate >= 1 then
			elapsedSinceUpdate = 0
			PEUpdateGoldPerHourFrame()
		end
	end)
	
	GoldPerHourFrame.goldLogEditBox = editBox

	return GoldPerHourFrame
end

function ProEnchantersCreateMsgLogContextFrame()
	local MsgLogContextFrame = CreateFrame("Frame", "ProEnchantersMsgLogContextFrame", UIParent, "BackdropTemplate")
	MsgLogContextFrame:SetFrameStrata("TOOLTIP")
	MsgLogContextFrame:SetSize(110, 115) -- Adjust height as needed
	MsgLogContextFrame:SetPoint("TOP", 0, -300)
	MsgLogContextFrame:SetMovable(false)
	--MsgLogFrame:SetResizable(true) -- we'll see about this.
	--MsgLogFrame:SetResizeBounds(455, 250, 455, 2000)
	MsgLogContextFrame:EnableMouse(true)
	MsgLogContextFrame:RegisterForDrag("LeftButton")

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	local clickCatcher = CreateFrame("Button", nil, UIParent)
    clickCatcher:SetAllPoints(UIParent)
    clickCatcher:Hide()
    clickCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
    clickCatcher:SetToplevel(true)
    clickCatcher:EnableMouse(true)
	clickCatcher:RegisterForClicks("AnyUp", "AnyDown")
    clickCatcher:SetScript("OnClick", function()
        ProEnchantersMsgLogContextFrame:Hide()
        clickCatcher:Hide()
    end)
	ProEnchantersMsgLogContextFrame.clickCatcher = clickCatcher

	-- Create a full background texture
	local bgTexture = MsgLogContextFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(0, 0, 0, .9)--unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	--bgTexture:SetSize(450, 325)
	bgTexture:SetPoint("TOPLEFT", MsgLogContextFrame)
	bgTexture:SetPoint("BOTTOMRIGHT", MsgLogContextFrame)
	-- Apply the backdrop to the WorkOrderFrame

	MsgLogContextFrame:SetBackdrop(backdrop)
	MsgLogContextFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	-- Create a title for Options
	local titleHeader3 = MsgLogContextFrame:CreateFontString(nil, "OVERLAY")
	titleHeader3:SetFontObject(UIFontBasic)
	titleHeader3:SetPoint("TOPLEFT", MsgLogContextFrame, "TOPLEFT", 10, -8)
	titleHeader3:SetText("ContextMenu")
	ProEnchantersMsgLogContextFrame.title = titleHeader3

	local whisperButton = CreateFrame("Button", nil, MsgLogContextFrame)
	whisperButton:SetPoint("TOPLEFT", titleHeader3, "BOTTOMLEFT", 0, -3) -- Adjust position as needed
	whisperButton:SetText("- Whisper Inv Msg")
	whisperButton:SetSize(50, 20)
	local whisperButtonText = whisperButton:GetFontString()
	whisperButtonText:SetFont(peFontString, FontSize, "")
	whisperButton:SetNormalFontObject("GameFontHighlight")
	whisperButton:SetHighlightFontObject("GameFontNormal")
	whisperButton:SetScript("OnClick", function()
	end)

	local inviteButton = CreateFrame("Button", nil, MsgLogContextFrame)
	inviteButton:SetPoint("TOPLEFT", whisperButton, "BOTTOMLEFT", 0, -3) -- Adjust position as needed
	inviteButton:SetText("- Invite")
	inviteButton:SetSize(50, 20)
	local inviteButtonText = inviteButton:GetFontString()
	inviteButtonText:SetFont(peFontString, FontSize, "")
	inviteButton:SetNormalFontObject("GameFontHighlight")
	inviteButton:SetHighlightFontObject("GameFontNormal")
	inviteButton:SetScript("OnClick", function()
	end)

	local createWOButton = CreateFrame("Button", nil, MsgLogContextFrame)
	createWOButton:SetPoint("TOPLEFT", inviteButton, "BOTTOMLEFT", 0, -3) -- Adjust position as needed
	createWOButton:SetText("- Create Work Order")
	createWOButton:SetSize(50, 20)
	local createWOButtonText = createWOButton:GetFontString()
	createWOButtonText:SetFont(peFontString, FontSize, "")
	createWOButton:SetNormalFontObject("GameFontHighlight")
	createWOButton:SetHighlightFontObject("GameFontNormal")
	createWOButton:SetScript("OnClick", function()
	end)

	local tempIgnoreButton = CreateFrame("Button", nil, MsgLogContextFrame)
	tempIgnoreButton:SetPoint("TOPLEFT", createWOButton, "BOTTOMLEFT", 0, -3) -- Adjust position as needed
	tempIgnoreButton:SetText("- Temp Ignore")
	tempIgnoreButton:SetSize(50, 20)
	local tempIgnoreButtonText = tempIgnoreButton:GetFontString()
	tempIgnoreButtonText:SetFont(peFontString, FontSize, "")
	tempIgnoreButton:SetNormalFontObject("GameFontHighlight")
	tempIgnoreButton:SetHighlightFontObject("GameFontNormal")
	tempIgnoreButton:SetScript("OnClick", function()
	end)

	MsgLogContextFrame:SetScript("OnShow", function()
		clickCatcher:Show()
	end)

	MsgLogContextFrame:SetScript("OnHide", function()
		clickCatcher:Hide()
	end)

	MsgLogContextFrame:SetScript("OnLeave", function()
		--MsgLogContextFrame:Hide()
	end)

	MsgLogContextFrame:Hide()
	MsgLogContextFrame.frame = MsgLogContextFrame
	MsgLogContextFrame.whisperButton = whisperButton
	MsgLogContextFrame.inviteButton = inviteButton
	MsgLogContextFrame.createWOButton = createWOButton
	MsgLogContextFrame.tempIgnoreButton = tempIgnoreButton
	return MsgLogContextFrame
end

function ProEnchantersCreateMsgLogFrame()
	local MsgLogFrame = CreateFrame("Frame", "ProEnchantersMsgLogFrame", UIParent, "BackdropTemplate")
	MsgLogFrame:SetFrameStrata("FULLSCREEN")
	MsgLogFrame:SetSize(450, 350) -- Adjust height as needed
	MsgLogFrame:SetPoint("TOP", 0, -300)
	MsgLogFrame:SetMovable(true)
	--MsgLogFrame:SetResizable(true) -- we'll see about this.
	--MsgLogFrame:SetResizeBounds(455, 250, 455, 2000)
	MsgLogFrame:EnableMouse(true)
	MsgLogFrame:RegisterForDrag("LeftButton")
	MsgLogFrame:SetScript("OnDragStart", MsgLogFrame.StartMoving)
	MsgLogFrame:SetScript("OnDragStop", function()
		MsgLogFrame:StopMovingOrSizing()
	end)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	MsgLogFrame:SetBackdrop(backdrop)
	MsgLogFrame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	MsgLogFrame:Hide()

	-- Create a full background texture
	local bgTexture = MsgLogFrame:CreateTexture(nil, "BACKGROUND")
	bgTexture:SetColorTexture(.1, .1, .1, .99)--unpack(SettingsWindowBackgroundOpaque)) -- Set RGBA values for your preferred color and alpha
	bgTexture:SetSize(450, 325)
	bgTexture:SetPoint("TOP", MsgLogFrame, "TOP", 0, -25)

	-- Create a title background
	local titleBg = MsgLogFrame:CreateTexture(nil, "BACKGROUND")
	titleBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	titleBg:SetSize(450, 25)                        -- Adjust size as needed
	titleBg:SetPoint("TOP", MsgLogFrame, "TOP", 0, 0)

	-- Create a title for Options
	local titleHeader3 = MsgLogFrame:CreateFontString(nil, "OVERLAY")
	titleHeader3:SetFontObject(UIFontBasic)
	titleHeader3:SetPoint("TOP", titleBg, "TOP", 0, -8)
	titleHeader3:SetText("Pro Enchanters Customer Chat Log")
	ProEnchantersMsgLogFrame.title = titleHeader3

	-- Scroll frame setup...
	local MsgLogScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersMsgLogScrollFrame", MsgLogFrame,
		"UIPanelScrollFrameTemplate")
	MsgLogScrollFrame:SetSize(425, 300)
	MsgLogScrollFrame:SetPoint("TOP", titleBg, "BOTTOM", -12, 0)

	-- Create a scroll background
	local scrollBg = MsgLogFrame:CreateTexture(nil, "ARTWORK")
	scrollBg:SetColorTexture(unpack(ButtonDisabled)) -- Set RGBA values for your preferred color and alpha
	scrollBg:SetSize(20, 300)                     -- Adjust size as needed
	scrollBg:SetPoint("TOPRIGHT", MsgLogFrame, "TOPRIGHT", 0, -25)

	-- Access the Scroll Bar
	local scrollBar = MsgLogScrollFrame.ScrollBar

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	thumbTexture:SetColorTexture(unpack(ButtonStandardAndThumb))
	--thumbTexture:SetAllPoints(thumbTexture)

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Customize Scroll Up Button Textures with Solid Colors
	local upButton = scrollBar.ScrollUpButton

	-- Set colors
	upButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Replace RGBA values as needed
	upButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Replace RGBA values as needed
	upButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Replace RGBA values as needed
	upButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Replace RGBA values as needed

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	-- Set colors
	downButton:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb)) -- Adjust colors as needed
	downButton:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))        -- Adjust colors as needed
	downButton:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))    -- Adjust colors as needed
	downButton:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))  -- Adjust colors as needed

	local upButtonText = upButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	upButtonText:SetText("-")                              -- Set the text for the up button
	upButtonText:SetFont(peFontString, FontSize, "")
	upButtonText:SetPoint("CENTER", upButton, "CENTER", 0, 0) -- Adjust position as needed

	local downButtonText = downButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	downButtonText:SetText("-")                                -- Set the text for the down button
	downButtonText:SetFont(peFontString, FontSize, "")
	downButtonText:SetPoint("CENTER", downButton, "CENTER", 0, 0) -- Adjust position as needed


	-- Scroll child frame where elements are actually placed
	local ScrollChild = CreateFrame("Frame")
	ScrollChild:SetWidth(450) -- Adjust height based on the number of elements
	MsgLogScrollFrame:SetScrollChild(ScrollChild)

	-- Scroll child items below

	-- Create a header for Work While Closed
	local textLogHeader = ScrollChild:CreateFontString(nil, "OVERLAY") -- change to editbox so you can highlight the text but set to not editable? maybe doesnt matter?
	textLogHeader:SetFontObject(UIFontBasic)
	textLogHeader:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", 15, -10)
	textLogHeader:SetJustifyH("LEFT")
	textLogHeader:SetWidth(400)
	textLogHeader:SetWordWrap(true)
	textLogHeader:SetText("temp")
	textLogHeader:Hide()

	local textLogHeaderEditBox = CreateFrame("EditBox", "ProEnchantersMsgLogEditBox", ScrollChild)
	textLogHeaderEditBox:SetWidth(400) -- Adjust size as needed
	textLogHeaderEditBox:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", 15, -10)
	textLogHeaderEditBox:SetMultiLine(true)
	textLogHeaderEditBox:SetAutoFocus(false)
	local textLogHeaderEditBoxText = textLogHeaderEditBox:GetFontObject()
	textLogHeaderEditBoxText:SetFontObject(UIFontBasic)
	textLogHeaderEditBoxText:SetJustifyH("LEFT")
	--textLogHeaderEditBox:SetSpacing(2)
	textLogHeaderEditBox:EnableMouse(true)
	textLogHeaderEditBox:SetHyperlinksEnabled(true)
	--textLogHeaderEditBox:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	textLogHeaderEditBox:SetFontObject("GameFontHighlight")
	--textLogHeaderEditBox:SetPoint("TOPLEFT", ScrollChild, "TOPLEFT", 0, 0)
	--textLogHeaderEditBox:SetPoint("BOTTOMRIGHT", ScrollChild, "BOTTOMRIGHT", 0, 0) -- Anchor bottom right to scrollChild
	textLogHeaderEditBox:SetText("temp")
	-- Make EditBox non-editable
	textLogHeaderEditBox:EnableKeyboard(false)
	textLogHeaderEditBox:SetScript("OnHyperlinkClick", function(self, linkData, link, button)
		local linkType, addon, param1, param2, param3 = strsplit(":", linkData)
		if button == "LeftButton" then
			if linkType == "addon" and addon == "ProEnchanters" then
				local hlType = param1 -- type = msglog
				local hlInfo = param2 -- info = line
				local customerName = param3 -- name
				PEOpenWhisper(customerName)
				--print("hyplink leftclicked: " .. customerName .. " " .. hlInfo)
			end
		elseif button == "RightButton" then
			if linkType == "addon" and addon == "ProEnchanters" then
				local hlType = param1 -- type = msglog
				local hlInfo = param2 -- info = msgtype
				local customerName = param3 -- name
				-- print("rightclicked")
				local scale = UIParent:GetEffectiveScale()
				local x, y = GetCursorPosition()
				x = x / scale
				y = y / scale
				ProEnchantersMsgLogContextFrame.frame:Show()
				ProEnchantersMsgLogContextFrame.frame:ClearAllPoints()
				ProEnchantersMsgLogContextFrame.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x - 20, y + 20)
				ProEnchantersMsgLogContextFrame.title:SetText(CYAN .. customerName .. ColorClose)
				-- Button Setup
				local inviteW = ProEnchantersMsgLogContextFrame.inviteButton:GetTextWidth()
				ProEnchantersMsgLogContextFrame.inviteButton:SetSize(inviteW, 20)
				ProEnchantersMsgLogContextFrame.inviteButton:SetScript("OnClick", function()
					local realmName = GetNormalizedRealmName()
                	local inviteName = customerName .. "-" .. realmName
					InviteUnitPEAddon(customerName)
					ProEnchantersMsgLogContextFrame.frame:Hide()
				end)

				local whisperW = ProEnchantersMsgLogContextFrame.whisperButton:GetTextWidth()
				ProEnchantersMsgLogContextFrame.whisperButton:SetSize(whisperW, 20)
				ProEnchantersMsgLogContextFrame.whisperButton:SetScript("OnClick", function()
					local autoInvMsg2 = PEInviteMessageFor(customerName)
						if autoInvMsg2 == "" then
							PEOpenWhisper(customerName)
						else
							SendChatMessage(autoInvMsg2, "WHISPER", nil, customerName)
							UpdateAddonInvited(customerName, "msgsent")
						end
						ProEnchantersMsgLogContextFrame.frame:Hide()
				end)

				local workorderW = ProEnchantersMsgLogContextFrame.createWOButton:GetTextWidth()
				ProEnchantersMsgLogContextFrame.createWOButton:SetSize(workorderW, 20)
				ProEnchantersMsgLogContextFrame.createWOButton:SetScript("OnClick", function()
					CreateCusWorkOrder(customerName)
					ProEnchantersCustomerNameEditBox:SetText(customerName)
					if ProEnchantersWorkOrderFrame and not ProEnchantersWorkOrderFrame:IsVisible() then
						ProEnchantersWorkOrderFrame:Show()
						ProEnchantersWorkOrderEnchantsFrame:Show()
					end
					ProEnchantersMsgLogContextFrame.frame:Hide()
				end)

				ProEnchantersMsgLogContextFrame.tempIgnoreButton:SetText(PEIgnoresArePermanent() and "- Ignore" or "- Temp Ignore")
				local ignoreW = ProEnchantersMsgLogContextFrame.tempIgnoreButton:GetTextWidth()
				ProEnchantersMsgLogContextFrame.tempIgnoreButton:SetSize(ignoreW, 20)
				ProEnchantersMsgLogContextFrame.tempIgnoreButton:SetScript("OnClick", function()
					if CheckIfTempIgnored(customerName) == true then
						ClearTempIgnored(customerName)
						print(CYAN .. customerName .. ColorClose .. " " .. LIGHTGREEN .. "removed " .. ColorClose .. "from " .. PEIgnoreListWord())
					else
						AddToTempIgnored(customerName)
						print(CYAN .. customerName .. ColorClose .. " " .. LIGHTRED .. "added " .. ColorClose .. "to " .. PEIgnoreListWord())
					end
					ProEnchantersMsgLogContextFrame.frame:Hide()
				end)
				
			end
		end
	end)
	

	ProEnchantersMsgLogFrame.textLogHeader = textLogHeaderEditBox
	ProEnchantersMsgLogFrame.textLogHeaderSize = textLogHeader
	ProEnchantersMsgLogFrame.ScrollChild = ScrollChild
	ProEnchantersMsgLogFrame.currentLogs = "all"
	--PEUpdateMsgLog()

	-- Create a close button background
	local closeBg = MsgLogFrame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	closeBg:SetColorTexture(unpack(BottomBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	closeBg:SetSize(450 - 2, 24)                           -- Adjust size as needed
	closeBg:SetPoint("BOTTOMLEFT", MsgLogFrame, "BOTTOMLEFT", 1, 1)

	local closeButton = CreateFrame("Button", nil, MsgLogFrame)
	closeButton:SetSize(50, 25)                                   -- Adjust size as needed
	closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0) -- Adjust position as needed
	closeButton:SetText("Close")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")
	closeButton:SetScript("OnClick", function()
		MsgLogFrame:Hide()
	end)

	local ClearButton = CreateFrame("Button", nil, MsgLogFrame)
	ClearButton:SetSize(80, 25)                             -- Adjust size as needed
	--ClearAllButton:SetFrameLevel(9001)
	ClearButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0) -- Adjust position as needed
	ClearButton:SetText("Cleanse Logs")
	local ClearButtonText = ClearButton:GetFontString()
	ClearButtonText:SetFont(peFontString, FontSize, "")
	ClearButton:SetNormalFontObject("GameFontHighlight")
	ClearButton:SetHighlightFontObject("GameFontNormal")
	ClearButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Clear all logged messages not tied to an open work order")
			GameTooltip:Show()
		end
	end)

	ClearButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	ClearButton:SetScript("OnClick", function()
		local cleartable = {}
		local safetable = {}
		
		for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
			local customerName = frameInfo.Frame.customerName
			if frameInfo.Completed == false then
				table.insert(safetable, customerName)
				--print(customerName .. " added to safe table")
			end
		end

		for id, n in ipairs(ProEnchantersMsgLogHistory["loggedPlayers"]) do
			-- check if safe
			local safe = false
			for i, s in ipairs(safetable) do
				if s == n then
					safe = true
					--print(n .. " found, set safe to true")
					break
				end
			end
			if not safe then
				table.insert(cleartable, n)
				--print(n .. " added to clear table")
			end
		end

		for _, clear in ipairs(cleartable) do
			--print("clearing " .. clear)
			PEClearPlayerMsgLogs(clear)
		end
		PEUpdateMsgLog(ProEnchantersMsgLogFrame.currentLogs)
	end)

	local refreshButton = CreateFrame("Button", nil, MsgLogFrame)
	refreshButton:SetSize(60, 25)                             -- Adjust size as needed
	--ClearAllButton:SetFrameLevel(9001)
	refreshButton:SetPoint("RIGHT", ClearButton, "LEFT", -5, 0) -- Adjust position as needed
	refreshButton:SetText("Refresh")
	local refreshButtonText = refreshButton:GetFontString()
	refreshButtonText:SetFont(peFontString, FontSize, "")
	refreshButton:SetNormalFontObject("GameFontHighlight")
	refreshButton:SetHighlightFontObject("GameFontNormal")
	refreshButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Refresh displayed logs")
			GameTooltip:Show()
		end
	end)

	refreshButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	refreshButton:SetScript("OnClick", function()
		local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
		PEUpdateMsgLog(currentCusFocus)
	end)

	-- MsgLogFrame On Show Script
	MsgLogFrame:SetScript("OnShow", function()
		-- Run Function that sets text on show?
	end)

	return MsgLogFrame
end

function UpdateCheckboxesBasedOnFilters()
	for key, checkbox in pairs(enchantFilterCheckboxes) do
		local isChecked = ProEnchantersCharOptions.filters[key]
		if isChecked ~= nil then
			checkbox:SetChecked(isChecked)
		end
	end
end

function IsCurrentTradeSkillEnchanting()
	if CreateFrame then
		local name, clevel, mlevel = GetCraftSkillLine(1)
		return name, clevel, mlevel
	end
end

-- Function to create a CusWorkOrder frame
function CreateCusWorkOrder(customerName, bypass)
	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "CreateCusWorkOrder"
		if customerName then
			debugline = debugline .. " received customerName: " .. customerName
		else
			debugline = debugline .. " received invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end
	local customerName = string.lower(customerName)
	--customerName = string.utf8upper2(string.sub(customerName2, 1, 1)) .. string.sub(customerName2, 2)
	if customerName == "" or customerName == nil then
		print(RED .. "Invalid customer name" .. ColorClose)
		if ProEnchantersOptions["DebugLevel"] == 50 then
			-- line to add to table
			local line = "CreateCusWorkOrder: invalid name check returned true, return triggered"--   " .. customerName
			-- Add to table
			table.insert(ProEnchantersTables["DebugResult"], line)
		end
		return
	end
	local frameID = #ProEnchantersWorkOrderFrames + 1
	local framename = "CusWorkOrder" .. frameID
	if bypass ~= true then
		for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
			local lowerFrameCheck = string.lower(frameInfo.Frame.customerName)
			local lowerCusName = string.lower(customerName)
			if lowerFrameCheck == lowerCusName and frameInfo.Completed == false then
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local line = "CreateCusWorkOrder: existing work order found, return triggered for  " .. customerName
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], line)
				end
				if frameInfo.ExistingWOWarning == nil then
					--print(YELLOW .. "A work order for " .. customerName .. " is already open." .. ColorClose)
					frameInfo.ExistingWOWarning = true
				end
				PEApplySpecificPending(frameInfo.Frame.customerName) -- Enchant Specific Trigger waiting for this customer
				if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
					ScrollToActiveWorkOrder(customerName)
					UpdateTradeHistory(customerName)
				end
				return frameInfo.Frame
			end
		end
	end

	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "CreateCusWorkOrder"
		if customerName then
			debugline = debugline .. " creating work order frame for : " .. customerName
		else
			debugline = debugline .. " creating work order frame for invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end

	local frame = CreateFrame("Frame", framename, ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "BackdropTemplate")
	frame.customerName = customerName
	frame.frameID = frameID
	frame:SetSize(410, 160)
	frame.yOffset = yOffset
	frame:SetPoint("TOP", ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "TOP", 0, frame.yOffset)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	frame:SetBackdrop(backdrop)
	frame:SetBackdropBorderColor(unpack(BorderColorOpaque))

	local customerBg = frame:CreateTexture(nil, "BACKGROUND")
	customerBg:SetColorTexture(unpack(SecondaryBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	customerBg:SetSize(410, 160)
	customerBg:SetPoint("TOP", frame, "TOP", 0, 0)

	local customerTextBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
	customerTextBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	customerTextBg:SetSize(410 - 2, 19)                        -- Adjust size as needed
	customerTextBg:SetPoint("TOP", frame, "TOP", 0, -1)

	local customerTitleButton = CreateFrame("Button", nil, frame)
	customerTitleButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, 0)
	customerTitleButton:SetText(customerName .. " - Work Order#" .. frameID)
	local customerTitleButtonText = customerTitleButton:GetFontString()
	customerTitleButtonText:SetFont(peFontString, FontSize, "")
	frame.TitleText = customerName .. " - Work Order#" .. frameID
	customerTitleButton:SetNormalFontObject("GameFontHighlight")
	customerTitleButton:SetHighlightFontObject("GameFontNormal")
	-- Measure the text width
	local textWidth = customerTitleButton:GetFontString():GetStringWidth()
	-- Add some padding to the width for aesthetics
	customerTitleButton:SetSize(textWidth + 10, 20) -- Adjust the height as needed and add some padding to width
	customerTitleButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "customerTitleButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	customerTitleButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	customerTitleButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	customerTitleButton:SetScript("OnClick", function(self, button) --bookmark
		if button == "RightButton" then
			PECreateCustomerShoppingList(customerName)
		elseif button == "LeftButton" then
			ProEnchantersCustomerNameEditBox:SetText(CapFirstLetter(string.lower(customerName)))
		end
	end)

	-- All Mats Msg Button
	local customerAllMats = CreateFrame("Button", nil, frame)
	customerAllMats:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -50, 0)
	customerAllMats:SetText("Req Mats")
	local customerAllMatsText = customerAllMats:GetFontString()
	customerAllMatsText:SetFont(peFontString, FontSize, "")
	customerAllMats:SetNormalFontObject("GameFontHighlight")
	customerAllMats:SetHighlightFontObject("GameFontNormal")
	customerAllMats:SetSize(50, 20) -- Adjust the height as needed and add some padding to width
	-- Tooltips for All Mats button


	local lastModifierState = {}

	customerAllMats:EnableKeyboard(true)

	-- Function to get the current state of modifier keys
	local function getModifierState()
		return IsShiftKeyDown(), IsAltKeyDown(), IsControlKeyDown()
	end

	-- OnUpdate handler to continuously check modifier state and update tooltip
	customerAllMats:SetScript("OnUpdate", function(self, elapsed)
		local shift, alt, ctrl = getModifierState()

		-- Check if the modifier state has changed
		if lastModifierState.shift ~= shift or lastModifierState.alt ~= alt or lastModifierState.ctrl ~= ctrl then
			lastModifierState.shift = shift
			lastModifierState.alt = alt
			lastModifierState.ctrl = ctrl

			-- Update tooltip if any modifier state has changed
			updateTooltipWithModifier()
		end
	end)

	customerAllMats:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "customerAllMats"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	customerAllMats:SetScript("OnLeave", function(self)
		mouseFocus = ""
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	customerAllMats:SetScript("OnClick", function()
		local cusName = tostring(customerName)
		local lowercusName = string.lower(cusName)
		if IsShiftKeyDown() then -- Link All Enchants Requested to player via party or whisper
			local allEnchReq = GetAllReqEnchNoLink(customerName)
			-- One item per line (setting): each requested enchant on its own chat line
			if ProEnchantersOptions["OneItemPerLine"] == true and PESendAnnounceList then
				PESendAnnounceList(cusName, "All Enchants Req:", allEnchReq)
				return
			end
			if ProEnchantersOptions["WhisperMats"] == true and cusName and cusName ~= "" then
				for i, enchsString in ipairs(allEnchReq) do
					if i == 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					elseif i > 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, cusName)
					end
				end
			elseif CheckIfPartyMember(customerName) == true then
				local capPlayerName = CapFirstLetter(customerName)
				for i, enchsString in ipairs(allEnchReq) do
					if i == 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif i > 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					end
				end
			elseif cusName and cusName ~= "" then
				for i, enchsString in ipairs(allEnchReq) do
					if i == 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					elseif i > 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, cusName)
					end
				end
			else
				for i, enchsString in ipairs(allEnchReq) do
					if i == 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif i > 1 then
						local msgReq = "All Enchants Req: " .. enchsString
						SendChatMessage("Cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					end
				end
			end
		elseif IsControlKeyDown() then -- delete all requested enchants
			for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
				if frameInfo.Completed == false and frameInfo.Frame.customerName == lowercusName then
					RemoveAllRequestedEnchant(customerName)
				end
			end
			local currentCusFocus = ProEnchantersCustomerNameEditBox:GetText()
			local currentTradeTarget = PEGetUnitName("NPC")
			if currentCusFocus == currentTradeTarget then
				local tItemName = GetTradeTargetItemInfo(7)

				if tItemName then
					if ProEnchantersOptions["DebugLevel"] == 66 then
						print("tItemName returns: " .. tItemName)
					end
					ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
				elseif not tItemName then
					if ProEnchantersOptions["DebugLevel"] == 66 then
						print("no item name found")
					end
					ProEnchantersLoadTradeWindowFrame(currentTradeTarget)
				end
				--ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
				ProEnchantersUpdateTradeWindowText(currentTradeTarget)
			end
		else -- Link All Mats Requested to player via party or whisper
			local allmatsReq = GetAllReqMats(customerName)
			if allmatsReq == "" then
				return
			end
			-- One item per line (setting): the requested enchants, then each mat on its own chat line
			if ProEnchantersOptions["OneItemPerLine"] == true and (PESendAnnounceSections or PESendAnnounceList) then
				if #allmatsReq == 0 then
					return
				end
				if PESendAnnounceSections then
					local allEnchReq = GetAllReqEnchNoLink and GetAllReqEnchNoLink(customerName) or {}
					PESendAnnounceSections(cusName, {
						{ header = "All Enchants Req:", items = allEnchReq },
						{ header = "All Mats Needed:", items = allmatsReq },
					})
				else
					PESendAnnounceList(cusName, "All Mats Needed:", allmatsReq)
				end
				return
			end
			if ProEnchantersOptions["WhisperMats"] == true and cusName and cusName ~= "" then
				for i, matsString in ipairs(allmatsReq) do
					if i == 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					elseif i > 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, cusName)
					end
				end
			elseif CheckIfPartyMember(customerName) == true then
				local capPlayerName = CapFirstLetter(customerName)
				for i, matsString in ipairs(allmatsReq) do
					if i == 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif i > 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					end
				end
			elseif cusName and cusName ~= "" then
				for i, matsString in ipairs(allmatsReq) do
					if i == 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage(msgReq, "WHISPER", nil, cusName)
					elseif i > 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, cusName)
					end
				end
			else
				for i, matsString in ipairs(allmatsReq) do
					if i == 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif i > 1 then
						local msgReq = "All Mats Needed: " .. matsString
						SendChatMessage("Cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					end
				end
			end
		end
	end)

	-- Create Scroll Frame for trade history
	local tradeHistoryScrollFrame = CreateFrame("ScrollFrame", framename .. "ScrollFrame", frame,
		"UIPanelScrollFrameTemplate")
	tradeHistoryScrollFrame:SetSize(400, 130)
	tradeHistoryScrollFrame:SetPoint("TOPLEFT", customerTextBg, "BOTTOMLEFT", 10, -5)

	-- Access the Scroll Bar
	local scrollBar = tradeHistoryScrollFrame.ScrollBar
	--scrollBar:SetFrameLevel(9000)

	-- Customize Thumb Texture
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture

	-- Customize Scroll Up Button Textures
	local upButton = scrollBar.ScrollUpButton

	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)

	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton

	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)


	local scrollChild = CreateFrame("Frame", nil, tradeHistoryScrollFrame)
	scrollChild:SetSize(400, 130) -- Adjust height dynamically based on content
	tradeHistoryScrollFrame:SetScrollChild(scrollChild)

	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "CreateCusWorkOrder"
		if customerName then
			debugline = debugline .. " creating trade history edit box for customerName: " .. customerName
		else
			debugline = debugline .. " creating trade history edit box for invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end

	local tradehistoryEditBox = CreateFrame("EditBox", frameID .. "TradeHistory", scrollChild)
	tradehistoryEditBox:SetSize(380, 110) -- Adjust size as needed
	tradehistoryEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	tradehistoryEditBox:SetMultiLine(true)
	tradehistoryEditBox:SetAutoFocus(false)
	tradehistoryEditBox:SetHyperlinksEnabled(true)
	tradehistoryEditBox:EnableMouse(true)
	tradehistoryEditBox:SetFontObject("GameFontHighlight")
	tradehistoryEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	tradehistoryEditBox:SetPoint("BOTTOMRIGHT", scrollChild, "BOTTOMRIGHT", 0, 0) -- Anchor bottom right to scrollChild
	-- Make EditBox non-editable
	tradehistoryEditBox:EnableKeyboard(false)

	-- Tooltips for trade history within work order

	-- tradehistoryEditBox:EnableKeyboard(true)



	-- OnUpdate handler to continuously check modifier state and update tooltip
	tradehistoryEditBox:SetScript("OnUpdate", function(self, elapsed)
		local shift, alt, ctrl = getModifierState()

		-- Check if the modifier state has changed
		if lastModifierState.shift ~= shift or lastModifierState.alt ~= alt or lastModifierState.ctrl ~= ctrl then
			lastModifierState.shift = shift
			lastModifierState.alt = alt
			lastModifierState.ctrl = ctrl

			-- Update tooltip if any modifier state has changed
			updateTooltipWithModifier()
		end
	end)

	-- Tooltips for trade history within work order
	tradehistoryEditBox:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "tradehistoryEditBox"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	tradehistoryEditBox:SetScript("OnLeave", function(self)
		mouseFocus = ""
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)

	tradehistoryEditBox:SetScript("OnEditFocusGained", function(self)
		customerName = string.lower(customerName)
		customerName = CapFirstLetter(customerName)
		ProEnchantersCustomerNameEditBox:SetText(customerName)
	end)
	tradehistoryEditBox:SetScript("OnTextChanged", function(self)
		scrollChild:SetHeight(self:GetHeight())
	end)
	tradehistoryEditBox:SetScript("OnHyperlinkClick", function(self, linkData, link, button)
		local linkType, addon, param1, param2, param3 = strsplit(":", linkData)
		if linkType == "addon" and addon == "ProEnchanters" then
			local hlType = param1 -- type
			local hlInfo = param2 -- info
			local customerName = param3 -- name
			if IsControlKeyDown() then
				if hlType == "cusreq" then
					RemoveRequestedTradeLine(customerName, hlInfo)
					return
				end
				RemoveRequestedEnchant(customerName, hlInfo)
					local currentTradeTarget = PEGetUnitName("NPC")
					if customerName == currentTradeTarget then
						local tItemName = GetTradeTargetItemInfo(7)

						if tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("tItemName returns: " .. tItemName)
							end
							ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
						elseif not tItemName then
							if ProEnchantersOptions["DebugLevel"] == 66 then
								print("no item name found")
							end
							ProEnchantersLoadTradeWindowFrame(currentTradeTarget)
						end
					--ProEnchantersUpdateTradeWindowButtons(currentTradeTarget)
					ProEnchantersUpdateTradeWindowText(currentTradeTarget)
				end
			elseif IsShiftKeyDown() then
				if hlType == "cusreq" then
					local msgReq = "Custom Request: " .. hlInfo
					if ProEnchantersOptions["WhisperMats"] == true and customerName and customerName ~= "" then
						SendChatMessage(msgReq, "WHISPER", nil, customerName)
					elseif CheckIfPartyMember(customerName) == true then
						local capPlayerName = CapFirstLetter(customerName)
						SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
					elseif customerName and customerName ~= "" then
						SendChatMessage(msgReq, "WHISPER", nil, customerName)
					else
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
					end
					return
				end
				local reqEnchant = hlInfo
				local enchName, enchStats = GetEnchantName(reqEnchant)
				local matsReq = ProEnchants_GetReagentList(reqEnchant)
				local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
				local cusName = tostring(customerName)
				if ProEnchantersOptions["WhisperMats"] == true and cusName and cusName ~= "" then
					SendChatMessage(msgReq, "WHISPER", nil, cusName)
				elseif CheckIfPartyMember(customerName) == true then
					local cusName = string.lower(customerName)
					local capPlayerName = CapFirstLetter(cusName)
					SendChatMessage(capPlayerName .. ": " .. msgReq, IsInRaid() and "RAID" or "PARTY")
				elseif cusName and cusName ~= "" then
					SendChatMessage(msgReq, "WHISPER", nil, cusName)
				else
					SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
				end
			end
		end
	end)

	

	-- Store the trade history EditBox in the frame
	frame.tradeHistoryEditBox = tradehistoryEditBox

	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "CreateCusWorkOrder"
		if customerName then
			debugline = debugline .. " initializing trade history for customerName: " .. customerName
		else
			debugline = debugline .. " initializing trade history for invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end

	-- Initialize the customer's trade history table
	ProEnchantersTradeHistory[customerName] = ProEnchantersTradeHistory[customerName] or {}
	--Input auto invite message if applicable
	if PEPlayerInvited[customerName] then
		if ProEnchantersOptions["DebugLevel"] == 50 then
			-- line to add to table
			local debugline = "CreateCusWorkOrder"
			if customerName then
				debugline = debugline .. " PEPlayerinvite existed for customerName: " .. customerName
			else
				debugline = debugline .. " PEPlayerinvite existed for invalid name (wtf?)"
			end
			-- Add to table
			table.insert(ProEnchantersTables["DebugResult"], debugline)
		end
		--print(customerName)
		local firstline = PEPlayerInvited[customerName]
		firstline = ORANGE .. "Invited from message: " .. ColorClose .. firstline
		local formattedLine = string.gsub(firstline, "%[", "") -- Remove '['
		formattedLine = string.gsub(formattedLine, "%]", "")
		table.insert(ProEnchantersTradeHistory[customerName], formattedLine)
		PEPlayerInvited[customerName] = nil
	end

	local minButton = CreateFrame("Button", nil, frame)
	minButton:SetSize(80, 25)
	minButton:SetPoint("TOP", frame, "TOP", 70, 2)
	minButton:SetText("Minimize")
	local minButtonText = minButton:GetFontString()
	minButtonText:SetFont(peFontString, FontSize, "")
	minButton:SetNormalFontObject("GameFontHighlight")
	minButton:SetHighlightFontObject("GameFontNormal")
	local minimized = false
	frame.minimized = minimized
	minButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "minButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	minButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	minButton:SetScript("OnClick", function()
		if minimized == false then
			tradehistoryEditBox:SetText("")
			tradeHistoryScrollFrame:SetSize(400, 0)
			scrollChild:SetSize(400, 0)
			customerBg:SetSize(410, 20)
			frame:SetSize(410, 20)
			-- Move all existing frames up if they are lower than the frame being deleted
			for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
				if id > frameID and frameInfo.Completed == false then
					local newYOffset = frameInfo.Frame.yOffset + 140
					frameInfo.Frame:SetPoint("TOP", ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "TOP", 0,
						newYOffset)
					frameInfo.Frame.yOffset = newYOffset
				end
			end

			yOffset = yOffset + 140 -- Increase for the next frame
			UpdateScrollChildHeight() -- Call a function to update the height of ScrollChild
			minButton:SetText("Maximize")
			minimized = true
			frame.minimized = minimized
		elseif minimized == true then
			tradeHistoryScrollFrame:SetSize(400, 130)
			scrollChild:SetSize(400, 130)
			customerBg:SetSize(410, 160)
			frame:SetSize(410, 160)


			-- Move all existing frames up if they are lower than the frame being deleted
			for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
				if id > frameID and frameInfo.Completed == false then
					local newYOffset = frameInfo.Frame.yOffset - 140
					frameInfo.Frame:SetPoint("TOP", ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "TOP", 0,
						newYOffset)
					frameInfo.Frame.yOffset = newYOffset
				end
			end

			yOffset = yOffset - 140 -- Increase for the next frame
			UpdateScrollChildHeight() -- Call a function to update the height of ScrollChild
			customerName = string.lower(customerName)
			customerName = CapFirstLetter(customerName)
			ProEnchantersCustomerNameEditBox:SetText(customerName)
			ProEnchantersCustomerNameEditBox:ClearFocus(ProEnchantersCustomerNameEditBox)
			minButton:SetText("Minimize")
			minimized = false
			frame.minimized = minimized
			UpdateTradeHistory(customerName)
		end
	end)


	-- close Button
	local closeButton = CreateFrame("Button", nil, frame)
	closeButton:SetSize(25, 25)
	closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, 2)
	closeButton:SetText("X")
	local closeButtonText = closeButton:GetFontString()
	closeButtonText:SetFont(peFontString, FontSize, "")
	closeButton:SetNormalFontObject("GameFontHighlight")
	closeButton:SetHighlightFontObject("GameFontNormal")

	--Close Frame Functions
	closeButton:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "closeButton"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	closeButton:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	local tradeLine = LIGHTGREEN .. "---- End of Workorder# " .. frameID .. " ----" .. ColorClose
	closeButton:SetScript("OnClick", function()
		if minimized == true then
			tradeHistoryScrollFrame:SetSize(400, 130)
			scrollChild:SetSize(400, 130)
			customerBg:SetSize(410, 160)
			frame:SetSize(410, 160)

			-- Move all existing frames up if they are lower than the frame being deleted
			for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
				if id > frameID and frameInfo.Completed == false then
					local newYOffset = frameInfo.Frame.yOffset - 140
					frameInfo.Frame:SetPoint("TOP", ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "TOP", 0,
						newYOffset)
					frameInfo.Frame.yOffset = newYOffset
				end
			end

			yOffset = yOffset - 140 -- Increase for the next frame
			UpdateScrollChildHeight() -- Call a function to update the height of ScrollChild
			local CurrentCustomer = ProEnchantersCustomerNameEditBox:GetText()
			if CurrentCustomer == customerName then
				ProEnchantersCustomerNameEditBox:SetText("")
				ProEnchantersCustomerNameEditBox:ClearFocus(ProEnchantersCustomerNameEditBox)
			end
			minButton:SetText("Minimize")
			minimized = false
			frame.minimized = minimized
			UpdateTradeHistory(customerName)
		end

		frame:Hide()
		local customerNameLower = string.lower(customerName)
		table.insert(ProEnchantersTradeHistory[customerNameLower], tradeLine)
		ProEnchantersWorkOrderFrames[frameID].Completed = true
		PERemoveCustomerShoppingList(customerName)
		PEPlayerInvited[customerName] = nil
		PEClearPlayerMsgLogs(customerNameLower)
		PEUpdateMsgLog("clearedworkorder")

		-- Move all existing frames up if they are lower than the frame being deleted
		for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
			if id > frameID and frameInfo.Completed == false then
				local newYOffset = frameInfo.Frame.yOffset + 162
				frameInfo.Frame:SetPoint("TOP", ProEnchantersWorkOrderScrollFrame:GetScrollChild(), "TOP", 0, newYOffset)
				frameInfo.Frame.yOffset = newYOffset
			end
		end

		yOffset = yOffset + 162 -- Increase for the next frame
		UpdateScrollChildHeight() -- Call a function to update the height of ScrollChild
		local CurrentCustomer = ProEnchantersCustomerNameEditBox:GetText()
		if CurrentCustomer == customerName then
			ProEnchantersCustomerNameEditBox:SetText("")
			ProEnchantersCustomerNameEditBox:ClearFocus(ProEnchantersCustomerNameEditBox)
		end
		
	end)

	yOffset = yOffset - 162 -- Decrease for a new frame
	ProEnchantersWorkOrderFrames[frameID] = { Frame = frame, Completed = false, Enchants = {} }
	UpdateScrollChildHeight()
	-- asked through an Enchant Specific Trigger: that enchant goes on the requested enchants
	PEApplySpecificPending(frame.customerName)
	UpdateTradeHistory(customerName)
	if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
		customerName = string.lower(customerName)
		customerName = CapFirstLetter(customerName)
		ProEnchantersCustomerNameEditBox:SetText(customerName)
	end
	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "CreateCusWorkOrder"
		if customerName then
			debugline = debugline .. " work order should now be created for customerName: " .. customerName
		else
			debugline = debugline .. " work order should now be created for invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end
	if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
		ScrollToActiveWorkOrder(customerName)
		UpdateTradeHistory(customerName)
	end
	return frame
end

function ShowOpenWorkOrders()
	for i, t in ipairs(ProEnchantersWorkOrderFrames) do
		if t.Completed == false then
			t.Completed = true
			PERemoveCustomerShoppingList(t.Frame.customerName)
			AddTradeLine(t.Frame.customerName, "--Work order closed on session end--")
			AddTradeLine(t.Frame.customerName, "--Work order# " .. (t.Frame.frameID or i) .. " closed on session end--")
			--local cusName = t.Frame.customerName  -- Use the correct case and remove :Show()
			--local bypass = true
			--CreateCusWorkOrder(cusName, bypass)
		end
	end
end

-- Create Trade Order on Trade Frame
-- Function to update the height of ScrollChild based on the number of CusWorkOrder frames
function UpdateScrollChildHeight()
	local totalHeight = 0
	for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
		if not frameInfo.Completed then
			if frameInfo.Frame.minimized == false then
				totalHeight = totalHeight + 162 -- Add height of each frame
			elseif frameInfo.Frame.minimized == true then
				totalHeight = totalHeight + 20
			end
		end
	end
	ProEnchantersWorkOrderScrollFrame:GetScrollChild():SetHeight(totalHeight)
end

-- Function to handle "Create Workorder" button press
function OnCreateWorkorderButtonClick()
	local customerName = ProEnchantersCustomerNameEditBox:GetText()
	-- Optional (UseTargetForWorkOrder, off by default): an empty name box falls
	-- back to the current target when it is a player, so "target someone, then
	-- Create Workorder" works without typing the name. The name is written back
	-- into the box because the callers read it again afterwards (UpdateTradeHistory).
	if customerName == "" and ProEnchantersOptions["UseTargetForWorkOrder"] == true and UnitIsPlayer("target") then
		-- PEGetUnitName (forever/character-names) gives WoW Forever's full "First Last"
		-- name; UnitName alone would return the first name only there.
		local targetName = PEGetUnitName and PEGetUnitName("target") or UnitName("target")
		-- Mainline-engine clients (WoW Forever) can return "secret" values that
		-- addon code is not allowed to read; skip those instead of erroring.
		if targetName and not (issecretvalue and issecretvalue(targetName)) then
			customerName = targetName
			ProEnchantersCustomerNameEditBox:SetText(customerName)
		end
	end
	customerName = string.lower(customerName)
	if ProEnchantersOptions["DebugLevel"] == 50 then
		-- line to add to table
		local debugline = "OnCreateWorkOrderButtonClick"
		if customerName then
			debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
		else
			debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
		end
		-- Add to table
		table.insert(ProEnchantersTables["DebugResult"], debugline)
	end
	CreateCusWorkOrder(customerName)
end

-- Trade Window Frame Stuff
function ProEnchantersTradeWindowCreateFrame()
	local customerName = "temp"
	--local tradeFrame = TradeFrame
	--local tradeFrameSlot7 = TradeRecipientItem7ItemButton
	--local tradeFrameTradeButton = TradeFrameTradeButton
	-- local tradewindowHeight = tradeFrame:GetHeight()
	local tradewindowWidth, tradewindowHeight = TradeFrame:GetSize()
	local frame = CreateFrame("Frame", "ProEnchantersTradeWindowFrame", UIParent)
	frame:SetFrameStrata("DIALOG")
	frame:SetSize(180, tradewindowHeight)
	frame:SetPoint("BOTTOMLEFT", TradeFrame, "BOTTOMRIGHT", 0, 0)

	local lowerframe = CreateFrame("Frame", "ProEnchantersTradeWindowLowerFrame", UIParent, "BackdropTemplate")
	lowerframe:SetFrameStrata("DIALOG")
	lowerframe:SetSize(tradewindowWidth, 180)
	lowerframe:SetPoint("TOPRIGHT", frame, "BOTTOMLEFT", 0, 0)

	local backdrop = {
		edgeFile = "Interface\\Buttons\\WHITE8x8", -- Path to a 1x1 white pixel texture
		edgeSize = 1,                        -- Border thickness
	}

	-- Apply the backdrop to the WorkOrderFrame
	lowerframe:SetBackdrop(backdrop)
	lowerframe:SetBackdropBorderColor(unpack(BorderColorOpaque))

	

	local customerBg = frame:CreateTexture(nil, "BACKGROUND")
	customerBg:SetColorTexture(unpack(MainWindowBackgroundTrans)) -- Set RGBA values for your preferred color and alpha
	customerBg:SetSize(tradewindowWidth, 180)
	customerBg:SetPoint("TOPRIGHT", frame, "BOTTOMLEFT", 0, 0)

	local customerTextBg = frame:CreateTexture(nil, "BACKGROUND")
	customerTextBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	customerTextBg:SetSize(tradewindowWidth, 20)           -- Adjust size as needed
	customerTextBg:SetPoint("TOPRIGHT", frame, "BOTTOMLEFT", 0, 0)

	local minButton = CreateFrame("Button", nil, frame)
	minButton:SetSize(30, 25)
	minButton:SetPoint("TOPLEFT", customerTextBg, "TOPLEFT", 5, 2)
	minButton:SetText("Min")
	local minButtonText = minButton:GetFontString()
	minButtonText:SetFont(peFontString, FontSize, "")
	minButton:SetNormalFontObject("GameFontHighlight")
	minButton:SetHighlightFontObject("GameFontNormal")
	local minimized = false
	frame.minimized = minimized

	frame.customerTitleButton = CreateFrame("Button", nil, frame)
	frame.customerTitleButton:SetPoint("LEFT", minButton, "RIGHT", 10, 0)
	frame.customerTitleButton:SetText("Placeholder")
	local customerTitleButtonText = frame.customerTitleButton:GetFontString()
	customerTitleButtonText:SetFont(peFontString, FontSize, "")
	frame.customerTitleButton:SetNormalFontObject("GameFontHighlight")
	frame.customerTitleButton:SetHighlightFontObject("GameFontNormal")
	frame.customerTitleButton:SetSize(100, 20) -- Adjust the height as needed and add some padding to width
	frame.customerTitleButton:SetScript("OnClick", function()
		customerName = string.lower(customerName)
		customerName = CapFirstLetter(customerName)
		ProEnchantersCustomerNameEditBox:SetText(customerName)
	end)

	

	local announceMissingButtonBg = frame:CreateTexture(nil, "BACKGROUND")
	announceMissingButtonBg:SetColorTexture(unpack(TopBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	announceMissingButtonBg:SetSize(tradewindowWidth, 20)           -- Adjust size as needed
	announceMissingButtonBg:SetPoint("TOPRIGHT", customerBg, "BOTTOMRIGHT", 0, 0)

	frame.announceMissingButton = CreateFrame("Button", nil, frame)
	frame.announceMissingButton:SetPoint("TOP", announceMissingButtonBg, "TOP", 0, 0)
	frame.announceMissingButton:SetText("Announce current missing mats")
	local announceMissingButtonText = frame.announceMissingButton:GetFontString()
	announceMissingButtonText:SetFont(peFontString, FontSize, "")
	frame.announceMissingButton:SetNormalFontObject("GameFontHighlight")
	frame.announceMissingButton:SetHighlightFontObject("GameFontNormal")
	frame.announceMissingButton:SetSize(175, 20) -- Adjust the height as needed and add some padding to width
	frame.announceMissingButton:SetScript("OnClick", function()
		customerName = string.lower(customerName)
		LinkAllMissingMats(customerName)
	end)


	-- Use Mats from Inventory Checkbox
	frame.useAllMatsCb = CreateFrame("CheckButton", nil, frame, "ChatConfigCheckButtonTemplate")
	frame.useAllMatsCb:SetPoint("TOPRIGHT", customerTextBg, "TOPRIGHT", -6, 0)
	--frame.useAllMatsCb:SetFrameLevel(9001)
	frame.useAllMatsCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	frame.useAllMatsCb:SetHitRectInsets(0, 0, 0, 0)
	frame.useAllMatsCb:SetChecked(ProEnchantersOptions["UseAllMats"])
	frame.useAllMatsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["UseAllMats"] = self:GetChecked()
		useAllMats = ProEnchantersOptions["UseAllMats"]
		ProEnchantersUpdateTradeWindowText(customerName)
		local tItemName = GetTradeTargetItemInfo(7)

		if tItemName then
			if ProEnchantersOptions["DebugLevel"] == 66 then
				print("tItemName returns: " .. tItemName)
			end
			ProEnchantersUpdateTradeWindowButtons(customerName)
		elseif not tItemName then
			if ProEnchantersOptions["DebugLevel"] == 66 then
				print("no item name found")
			end
			ProEnchantersLoadTradeWindowFrame(customerName)
		end
		--ProEnchantersUpdateTradeWindowButtons(customerName)
	end)

	frame.useAllMatsCb:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "useAllMatsCb" -- "expenseCb"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	frame.useAllMatsCb:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	-- Use Mats from Inventory Text
	local useAllMatsHeader = frame:CreateFontString(nil, "OVERLAY")
	useAllMatsHeader:SetFontObject(UIFontBasic)
	useAllMatsHeader:SetPoint("RIGHT", frame.useAllMatsCb, "LEFT", 0, 2)
	useAllMatsHeader:SetText("Use all mats?")

		-- Use Mats from Inventory Checkbox
	frame.expenseCb = CreateFrame("CheckButton", nil, frame, "ChatConfigCheckButtonTemplate")
	frame.expenseCb:SetPoint("RIGHT", useAllMatsHeader, "LEFT", -10, 0)
	--frame.useAllMatsCb:SetFrameLevel(9001)
	frame.expenseCb:SetSize(24, 24) -- Set the size of the checkbox to 24x24 pixels
	frame.expenseCb:SetHitRectInsets(0, 0, 0, 0)
	frame.expenseCb:SetChecked(ProEnchantersOptions["ExpenseCheckbox"])
	

	-- Use Mats from Inventory Text
	local expenseHeader = frame:CreateFontString(nil, "OVERLAY")
	expenseHeader:SetFontObject(UIFontBasic)
	expenseHeader:SetPoint("RIGHT", frame.expenseCb, "LEFT", 0, 0)
	expenseHeader:SetText("Expense?")

	local ScrollFrame = CreateFrame("ScrollFrame", "ProEnchantersTradeWindowFrameScrollFrame", frame,
		"UIPanelScrollFrameTemplate")
	ScrollFrame:SetSize(tradewindowWidth - 10, 155)
	ScrollFrame:SetPoint("TOP", customerTextBg, "BOTTOM", 0, -3)

	local scrollBar = ScrollFrame.ScrollBar
	local thumbTexture = scrollBar:GetThumbTexture()
	thumbTexture:SetTexture(nil) -- Clear existing texture
	--thumbTexture:SetColorTexture(0.3, 0.1, 0.4, 0.8)
	local upButton = scrollBar.ScrollUpButton
	-- Clear existing textures
	upButton:GetNormalTexture():SetTexture(nil)
	upButton:GetPushedTexture():SetTexture(nil)
	upButton:GetDisabledTexture():SetTexture(nil)
	upButton:GetHighlightTexture():SetTexture(nil)
	-- Repeat for Scroll Down Button
	local downButton = scrollBar.ScrollDownButton
	-- Clear existing textures
	downButton:GetNormalTexture():SetTexture(nil)
	downButton:GetPushedTexture():SetTexture(nil)
	downButton:GetDisabledTexture():SetTexture(nil)
	downButton:GetHighlightTexture():SetTexture(nil)

	local scrollChild = CreateFrame("Frame", nil, ScrollFrame)
	scrollChild:SetSize(tradewindowWidth - 10, 155) -- Adjust height dynamically based on content
	ScrollFrame:SetScrollChild(scrollChild)

	local tradewindowEditBox = CreateFrame("EditBox", customerName .. "TradeWindow", scrollChild)
	tradewindowEditBox:SetSize(tradewindowWidth - 10, 155) -- Adjust size as needed
	tradewindowEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	tradewindowEditBox:SetMultiLine(true)
	tradewindowEditBox:SetAutoFocus(false)
	tradewindowEditBox:EnableMouse(true)
	tradewindowEditBox:SetFontObject("GameFontHighlight")
	tradewindowEditBox:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, 0)
	tradewindowEditBox:SetPoint("BOTTOMRIGHT", scrollChild, "BOTTOMRIGHT", 0, 0) -- Anchor bottom right to scrollChild
	tradewindowEditBox:SetScript("OnTextChanged", function(self)
		scrollChild:SetHeight(self:GetHeight())
	end)

	local expenseBox = CreateFrame("EditBox", "ExpenseTradeWindow", frame)
	expenseBox:SetSize(70, 20) -- Adjust size as needed
	expenseBox:SetPoint("BOTTOMRIGHT", announceMissingButtonBg, "TOPRIGHT", -2, 0)
	expenseBox:SetMultiLine(false)
	expenseBox:SetAutoFocus(false)
	expenseBox:EnableMouse(true)
	expenseBox:EnableKeyboard(true)
	expenseBox:SetFontObject("GameFontHighlight")
	expenseBox:SetScript("OnShow", function(self)
		expenseBox:SetText("")
	end)
	frame.expenseBox = expenseBox -- ProEnchantersTradeWindowFrame.expenseBox

	tradewindowEditBox:SetFrameLevel(1)
	expenseBox:SetFrameLevel(tradewindowEditBox:GetFrameLevel() + 5)

	local expenseBg = frame:CreateTexture(nil, "BACKGROUND")
	expenseBg:SetColorTexture(unpack(SecondaryBarColorOpaque)) -- Set RGBA values for your preferred color and alpha
	expenseBg:SetPoint("TOPRIGHT", expenseBox, "TOPRIGHT", 0, 0)
	expenseBg:SetSize(120, 20) -- Adjust size as needed

	local expenseEBHeader = frame:CreateFontString(nil, "OVERLAY")
	expenseEBHeader:SetFontObject(UIFontBasic)
	expenseEBHeader:SetPoint("RIGHT", expenseBox, "LEFT", -5, 0)
	expenseEBHeader:SetText("Expense:")

	local function expenseFieldShow()
		if ProEnchantersOptions["ExpenseCheckbox"] == true then
			-- show
			expenseBox:Show()
			expenseBg:Show()
			expenseEBHeader:Show()
		else
			-- hide
			expenseBox:Hide()
			expenseBg:Hide()
			expenseEBHeader:Hide()
		end
	end

	frame.expenseCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["ExpenseCheckbox"] = self:GetChecked()
		expenseFieldShow()
	end)

	frame.expenseCb:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = "expenseCb"
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			tooltipFormat()
		end
	end)

	frame.expenseCb:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			mouseFocus = ""
			GameTooltip:Hide()
		end
	end)

	-- Make EditBox non-editable
	tradewindowEditBox:EnableKeyboard(false)

	-- Store the trade history EditBox in the frame
	frame.tradewindowEditBox = tradewindowEditBox

		-- Create All Buttons
	-- ONE button per enchant (frame.tradeButtons[key]). The same button is the "ready" button and the
	-- "missing mats" button: ProEnchantersUpdateTradeWindowButtons works out which one it is, stores it
	-- through button.setState(ready, reason) and positions it (see PETradeWindowLayout in the Helper file).
	local enchyOffset = 0
	local convertyOffset = -10
	local enchxOffset = 15
	local frame = _G["ProEnchantersTradeWindowFrame"]

	if not frame.buttons then
		frame.buttons = {}
		frame.buttonBgs = {}
	end

	if not frame.namedButtons then
		frame.namedButtons = {}
	end

	frame.tradeButtons = {}

	local function alphanumericSort(a, b)
		-- Extract number from the string
		local numA = tonumber(a:match("%d+"))
		local numB = tonumber(b:match("%d+"))

		if numA and numB then -- If both strings have numbers, then compare numerically
			return numA < numB
		else
			return a < b
		end
	end

	-- Get and sort the keys
	local keys = {}
	for k in pairs(EnchantsName) do
		table.insert(keys, k)
	end
	table.sort(keys, alphanumericSort) -- Sorts the keys in natural alphanumeric order

	for _, key in ipairs(keys) do
		local enchantName = CombinedEnchants[key].name
		local enchantTitleText1 = enchantName:gsub(" %- ", "\n")
		local enchantStats1 = CombinedEnchants[key].stats
		local enchantStats2 = string.gsub(enchantStats1, "%(", "")
		local enchantStats3 = string.gsub(enchantStats2, "%)", "")
		local enchantStats = string.gsub(enchantStats3, "%+", "")
		local enchantTitleText = enchantTitleText1 .. "\n" .. enchantStats
		local enchValue = ProEnchantersTables.Locales[key]
		local enchSpellID = CombinedEnchants[key].spell_id

		-- Create button background
		local enchantButtonBg = frame:CreateTexture(nil, "OVERLAY")
		enchantButtonBg:SetColorTexture(unpack(EnchantsButtonColorOpaque))
		enchantButtonBg:SetSize(145, 45)
		enchantButtonBg:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
		enchantButtonBg:Hide()

		-- Create a button
		local enchantButton = CreateFrame("Button", nil, frame)
		enchantButton:SetSize(145, 45)
		enchantButton:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
		enchantButton:SetText(enchantTitleText)
		local enchantButtonText = enchantButton:GetFontString()
		enchantButtonText:SetFont(peFontString, FontSize, "")
		enchantButton:SetNormalFontObject("GameFontHighlight")
		enchantButton:SetHighlightFontObject("GameFontNormal")
		enchantButton:SetMouseClickEnabled(true)
		enchantButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown", "RightButtonUp")

		-- Announce icon, only shown while the customer is missing mats
		local enchantMatsMissingDisplay = frame:CreateTexture(nil, "OVERLAY", nil, 7)
		enchantMatsMissingDisplay:SetTexture("Interface\\COMMON\\VOICECHAT-SPEAKER.BLP")
		enchantMatsMissingDisplay:SetSize(16, 16)
		enchantMatsMissingDisplay:SetPoint("TOPRIGHT", enchantButton, "TOPRIGHT", 4, 0)
		enchantMatsMissingDisplay:Hide()

		-- What the search box looks through: the same text the main window filter uses
		-- (lower case name followed by the stats without brackets)
		enchantButton.searchText = string.lower(enchantName .. enchantStats3)
		enchantButton.ready = false
		enchantButton.reason = "customer"

		-- ready = true: enchant button. ready = false: "missing mats" button, with reason
		-- "customer" (the customer has not given enough mats) or "bags" (the enchanter has no set in the bags)
		function enchantButton.setState(ready, reason)
			enchantButton.ready = ready and true or false
			enchantButton.reason = reason
			if ready then
				enchantButtonBg:SetColorTexture(unpack(EnchantsButtonColorOpaque))
			else
				enchantButtonBg:SetColorTexture(unpack(EnchantsButtonColorInactiveOpaque))
			end
			enchantMatsMissingDisplay:SetShown(not ready and reason ~= "bags")
		end

		enchantButton:SetScript("OnEnter", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				if self.ready then
					mouseFocus = "enchantButton2"
				elseif self.reason == "bags" then
					mouseFocus = "enchantButton6"
				else
					mouseFocus = "enchantButton3"
				end
				tempEnchValue = enchValue
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				tooltipFormat(enchValue)
				if PETradeIsRequested(key) or PETradeIsOther(key) then
					GameTooltip:AddLine(" ")
					GameTooltip:AddLine("|cFFFFFFFFRightclick|r")
					if PETradeIsRequested(key) then
						GameTooltip:AddLine("|cFFFFFF00Remove from this customer's work order|r")
					else
						GameTooltip:AddLine("|cFFFFFF00Add to this customer's work order|r")
					end
					GameTooltip:Show()
				end
			end
		end)

		enchantButton:SetScript("OnLeave", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				mouseFocus = ""
				tempEnchValue = ""
				GameTooltip:Hide()
			end
		end)

		enchantButton:SetScript("OnClick", function(self, mouseButton, down)
			if mouseButton == "RightButton" then
				-- requested enchant: off the work order (moves up); any other: onto the work order (moves down)
				if not down then
					PETradeToggleRequestedEnchant(key)
				end
				return
			end
			if self.ready then
				C_TradeSkillUI.CraftEnchant(enchSpellID, 1, nil, nil)
				TradeRecipientItem7ItemButton:Click()
			elseif not down then
				if self.reason == "bags" then
					print("|cFF800080ProEnchanters|r: You need a set of mats for " .. tostring(enchValue) ..
						" in your bags to enchant during this trade: " .. PETradeBagMissingText(key))
				else
					local customerName = string.lower(PEGetUnitName("NPC"))
					LinkMissingMats(key, customerName)
				end
			end
		end)

		enchantButton:Hide()

		frame.tradeButtons[key] = {
			button = enchantButton,
			bg = enchantButtonBg,
			icon = enchantMatsMissingDisplay,
		}
		-- Registered by name too, so RemoveTradeWindowInfo hides them with everything else
		frame.namedButtons[key .. "tradebutton"] = enchantButton
		frame.namedButtons[key .. "tradebuttonbg"] = enchantButtonBg
		frame.namedButtons[key .. "tradebuttonicon"] = enchantMatsMissingDisplay
	end

	-- Search box: sits between the customer's requested enchants (below) and all other enchants (above).
	-- Type something like "agi" and the buttons above it are re-sorted to the ones whose name or stats contain it.
	local searchBg = frame:CreateTexture(nil, "OVERLAY")
	searchBg:SetColorTexture(unpack(TopBarColorOpaque))
	searchBg:SetSize(140, 20)
	searchBg:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
	searchBg:Hide()

	local searchBox = CreateFrame("EditBox", nil, frame)
	searchBox:SetSize(132, 18)
	searchBox:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset + 1)
	searchBox:SetAutoFocus(false)
	searchBox:SetMaxLetters(30)
	searchBox:SetFontObject("GameFontHighlight")
	searchBox:SetFont(peFontString, FontSize, "")
	searchBox:EnableMouse(true)
	searchBox:EnableKeyboard(true)
	searchBox:SetTextInsets(4, 4, 0, 0)
	searchBox:Hide()

	local searchHint = searchBox:CreateFontString(nil, "OVERLAY")
	searchHint:SetFont(peFontString, FontSize, "")
	searchHint:SetPoint("LEFT", searchBox, "LEFT", 4, 0)
	searchHint:SetTextColor(0.5, 0.5, 0.5, 1)
	searchHint:SetText("Search enchants...")

	local function updateSearchHint()
		searchHint:SetShown(searchBox:GetText() == "" and not searchBox:HasFocus())
	end
	searchBox:SetScript("OnTextChanged", function(self)
		updateSearchHint()
		PETradeWindowLayout()
	end)
	searchBox:SetScript("OnEditFocusGained", updateSearchHint)
	searchBox:SetScript("OnEditFocusLost", updateSearchHint)
	searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	searchBox:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	searchBox:SetScript("OnEnter", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("|cFF800080ProEnchanters|r")
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("|cFFFFFFFFType part of an enchant name or stat, like agi|r")
			GameTooltip:Show()
		end
	end)
	searchBox:SetScript("OnLeave", function(self)
		if ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:Hide()
		end
	end)
	frame.searchBg = searchBg
	frame.searchBox = searchBox

	-- A new trade window starts without the last search
	frame:HookScript("OnHide", function()
		searchBox:SetText("")
	end)

	-- Starting offset for the convert buttons below
	enchyOffset = 0

	for i, name in ipairs(PEConvertablesName) do
		-- Create button background
		local convertButtonBg = frame:CreateTexture(nil, "BACKGROUND")
		local buttonNameBg = name .. "bg"
		convertButtonBg:SetColorTexture(unpack(EnchantsButtonColorOpaque))
		convertButtonBg:SetSize(145, 30)
		convertButtonBg:SetPoint("TOP", frame, "BOTTOM", -enchxOffset, convertyOffset)
		convertButtonBg:Hide()
		-- Create a button
		local buttonName = name .. "button"
		local convertButton = CreateFrame("Button", buttonName, frame, "SecureActionButtonTemplate")
		convertButton:SetSize(145, 30)
		convertButton:SetPoint("TOP", frame, "BOTTOM", -enchxOffset, convertyOffset)
		convertButton:SetText("Convert \n" .. name)
		local convertButtonText = convertButton:GetFontString()
		convertButtonText:SetFont(peFontString, FontSize, "")
		convertButton:SetNormalFontObject("GameFontHighlight")
		convertButton:SetHighlightFontObject("GameFontNormal")
		convertButton:SetMouseClickEnabled(true)
		convertButton:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
		convertButton:SetScript("OnEnter", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				mouseFocus = "enchantButton"
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine("|cFF800080ProEnchanters|r")
				GameTooltip:AddLine(" ");
				GameTooltip:AddLine("|cFFFFFFFFConvert essence|r")
				GameTooltip:Show()
			end
		end)

		convertButton:SetScript("OnLeave", function(self)
			if ProEnchantersOptions["EnableTooltips"] == true then
				mouseFocus = ""
				GameTooltip:Hide()
			end
		end)
		convertButton:SetAttribute("type", "item")
		convertButton:SetAttribute("item", name)
		convertButton:Hide()

		-- Increase yOffset for the next button
		convertyOffset = convertyOffset - 35

		frame.namedButtons[buttonName] = convertButton
		frame.namedButtons[buttonNameBg] = convertButtonBg
		--table.insert(frame.buttons, convertButton)
		--table.insert(frame.buttonBgs, convertButtonBg)
	end


	frame:SetScript("OnHide", function()
		--acceptButtonBg:Hide()
		--macroButton:Hide()
	end)
	frame:SetScript("OnShow", function()
		expenseFieldShow()
	end)

minButton:SetScript("OnClick", function()
		if frame.minimized == false then
			ScrollFrame:Hide()
			--ScrollFrame:SetSize(tradewindowWidth - 10, 155)
			announceMissingButtonBg:Hide()
			frame.announceMissingButton:Hide()
			expenseBg:Hide()
			expenseBox:Hide()
			expenseEBHeader:Hide()
			customerBg:SetSize(tradewindowWidth, 20)
			lowerframe:SetSize(tradewindowWidth, 20)
			minButton:SetText("Max")
			minimized = true
			frame.minimized = minimized
			--UpdateTradeHistory(customerName)
		elseif frame.minimized == true then
			ScrollFrame:Show()
			--ScrollFrame:SetSize(tradewindowWidth - 10, 155)
			announceMissingButtonBg:Show()
			expenseFieldShow()
			frame.announceMissingButton:Show()
			customerBg:SetSize(tradewindowWidth, 180)
			lowerframe:SetSize(tradewindowWidth, 180)
			minButton:SetText("Min")
			minimized = false
			frame.minimized = minimized
			--UpdateTradeHistory(customerName)
		end
	end)

	

	--hide frames on creation
	frame:Hide()
	lowerframe:Hide()

	return frame
end

function ProEnchantersLoadTradeWindowFrame(PEtradeWho)
	RemoveTradeWindowInfo()
	local PEtradeWho = string.lower(PEtradeWho)
	local frame = _G["ProEnchantersTradeWindowFrame"]
	local customerName = PEtradeWho or ""
	frame.customerTitleButton:SetText(PEtradeWho)
	frame.customerTitleButton:SetScript("OnClick", function()
		local customerName = PEtradeWho
		customerName = string.lower(customerName)
		if not ProEnchantersTradeHistory[customerName] then
			ProEnchantersTradeHistory[customerName] = {}
			if ProEnchantersOptions["DebugLevel"] == 50 then
				local debugline = "LoadTradeWindowFrame (no trade history)"
				if customerName then
					debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
				else
					debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
				end
				table.insert(ProEnchantersTables["DebugResult"], debugline)
			end
			CreateCusWorkOrder(customerName)
			if ProEnchantersTradeHistory[customerName] then
				ProEnchantersLoadTradeWindowFrame(customerName)
			end
		end
		-- Both paths now run the same refresh; it looks at trade slot 7 itself
		ProEnchantersUpdateTradeWindowButtons(customerName)
		customerName = CapFirstLetter(customerName)
		ProEnchantersCustomerNameEditBox:SetText(customerName)
	end)
	frame.announceMissingButton:SetScript("OnClick", function()
		local customerName = PEtradeWho
		customerName = string.lower(customerName)
		ProEnchantersUpdateTradeWindowButtons(customerName)
		LinkAllMissingMats(customerName)
	end)
	frame.useAllMatsCb:SetScript("OnClick", function(self)
		ProEnchantersOptions["UseAllMats"] = self:GetChecked()
		useAllMats = ProEnchantersOptions["UseAllMats"]
		ProEnchantersUpdateTradeWindowButtons(customerName)
	end)

	-- Convert buttons: after pressing one the mats are converted and the window refreshes
	for i, id in ipairs(PEConvertablesId) do
		local name = PEConvertablesName[i]
		local buttonName = name .. "button"
		local buttonNameBg = name .. "bg"
		frame.namedButtons[buttonName]:SetScript("PostClick", function(self, btn, down)
			if (down) then
				frame.namedButtons[buttonName]:Hide()
				frame.namedButtons[buttonNameBg]:Hide()
				local customerName = PEtradeWho
				customerName = string.lower(customerName)
				print("Pressed: " .. name)
				-- how many of this essence are in the bags now, before the game converts them
				local _, bagsBefore = PESearchInventoryForItems()
				local countBefore = tonumber(bagsBefore and bagsBefore[tonumber(id)]) or 0
				C_Timer.After(1.2, function()
					ProEnchantersConvertMats(customerName, i, countBefore)
					ProEnchantersUpdateTradeWindowButtons(customerName)
				end)
			end
		end)
	end

	-- Text box, work order buttons and the search box
	ProEnchantersUpdateTradeWindowButtons(customerName)
end

--[[ Forwarded Scan to Parse entire area (like AH, but more frequent in idle)
function PESearchInventoryForItems()
	local availableMats = {}
	local availableMatsIds = {}
	for bag = 0, NUM_BAG_SLOTS do -- Start from 0 to include the backpack
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local itemID = C_Container.GetContainerItemID(bag, slot)
			if itemID then
				for nickname, idString in pairs(ProEnchantersItemCacheTable) do
					if tostring(itemID) == idString then
						local info = C_Container.GetContainerItemInfo(bag, slot)
						if info and info.stackCount then
							local quantity = info.stackCount
							local itemName = select(2, C_Item.GetItemInfo(itemID)) or "Unknown Item"
							if availableMats[itemName] then
								availableMats[itemName] = availableMats[itemName] + quantity
								availableMatsIds[itemID] = availableMatsIds[itemID] + quantity
							else
								availableMats[itemName] = quantity
								availableMatsIds[itemID] = quantity
							end
						end
					end
				end
			end
		end
	end
	return availableMats, availableMatsIds
end]]

local function LoadColorTables()
	-- Initialize ProEnchantersOptions as a table if it's nil
	if not ProEnchantersOptions then
		ProEnchantersOptions = {}
	end

	-- Ensure ProEnchantersOptions["Colors"] is a table
	if type(ProEnchantersOptions["Colors"]) ~= "table" then
		ProEnchantersOptions["Colors"] = {}
	end

	-- Now safely initialize Colors if it hasn't been done
	if not ProEnchantersOptions.Colors then
		ProEnchantersOptions.Colors = {}
	end

	-- Function to safely initialize color tables if they aren't already set
	local function initializeColorTable(colorPropertyName, defaultColor)
		if type(ProEnchantersOptions.Colors[colorPropertyName]) ~= "table" or next(ProEnchantersOptions.Colors[colorPropertyName]) == nil then
			ProEnchantersOptions.Colors[colorPropertyName] = defaultColor
		end
	end

	-- A new install starts with the Default preset (PE_COLOR_PRESETS). This used to list its own values,
	-- which had lavender window borders (49, 48, 77) instead of the default near-black (2, 2, 2).
	initializeColorTable("TopBarColor", PEDefaultColor("TopBarColor"))
	initializeColorTable("SecondaryBarColor", PEDefaultColor("SecondaryBarColor"))
	initializeColorTable("MainWindowBackground", PEDefaultColor("MainWindowBackground"))
	initializeColorTable("BottomBarColor", PEDefaultColor("BottomBarColor"))
	initializeColorTable("EnchantsButtonColor", PEDefaultColor("EnchantsButtonColor"))
	initializeColorTable("EnchantsButtonColorInactive", PEDefaultColor("EnchantsButtonColorInactive"))
	initializeColorTable("BorderColor", PEDefaultColor("BorderColor"))
	initializeColorTable("MainButtonColor", PEDefaultColor("MainButtonColor"))
	initializeColorTable("SettingsWindowBackground", PEDefaultColor("SettingsWindowBackground"))
	initializeColorTable("ScrollBarColors", PEDefaultColor("ScrollBarColors"))

	if ProEnchantersOptions.Colors.OpacityAmount == nil then
		ProEnchantersOptions.Colors.OpacityAmount = 0.5
	end
end

local function LoadColorVariables1()
	--Color for Frames
	OpacityAmount = ProEnchantersOptions.Colors.OpacityAmount or 0.5

	TopBarColor = ProEnchantersOptions.Colors.TopBarColor or { 22 / 255, 26 / 255, 48 / 255 }
	r1, g1, b1 = unpack(TopBarColor)
	TopBarColorOpaque = { r1, g1, b1, 1 }
	TopBarColorTrans = { r1, g1, b1, OpacityAmount }

	SecondaryBarColor = ProEnchantersOptions.Colors.SecondaryBarColor or { 49 / 255, 48 / 255, 77 / 255 }
	r2, g2, b2 = unpack(SecondaryBarColor)
	SecondaryBarColorOpaque = { r2, g2, b2, 1 }
	SecondaryBarColorTrans = { r2, g2, b2, OpacityAmount }

	MainWindowBackground = ProEnchantersOptions.Colors.MainWindowBackground or { 22 / 255, 26 / 255, 48 / 255 }
	r3, g3, b3 = unpack(MainWindowBackground)
	MainWindowBackgroundOpaque = { r3, g3, b3, 1 }
	MainWindowBackgroundTrans = { r3, g3, b3, OpacityAmount }
end
local function LoadColorVariables2()
	OpacityAmount = ProEnchantersOptions.Colors.OpacityAmount or 0.5

	BottomBarColor = ProEnchantersOptions.Colors.BottomBarColor or { 22 / 255, 26 / 255, 48 / 255 }
	r4, g4, b4 = unpack(BottomBarColor)
	BottomBarColorOpaque = { r4, g4, b4, 1 }
	BottomBarColorTrans = { r4, g4, b4, OpacityAmount }

	EnchantsButtonColor = ProEnchantersOptions.Colors.EnchantsButtonColor or { 22 / 255, 26 / 255, 48 / 255 }
	r5, g5, b5 = unpack(EnchantsButtonColor)
	EnchantsButtonColorOpaque = { r5, g5, b5, 1 }
	EnchantsButtonColorTrans = { r5, g5, b5, OpacityAmount }

	EnchantsButtonColorInactive = ProEnchantersOptions.Colors.EnchantsButtonColorInactive or { 71 / 255, 71 / 255, 71 /
	255 }
	r6, g6, b6 = unpack(EnchantsButtonColorInactive)
	EnchantsButtonColorInactiveOpaque = { r6, g6, b6, 1 }
	EnchantsButtonColorInactiveTrans = { r6, g6, b6, OpacityAmount }

	BorderColor = ProEnchantersOptions.Colors.BorderColor or { 2 / 255, 2 / 255, 2 / 255 }
	r7, g7, b7 = unpack(BorderColor)
	BorderColorOpaque = { r7, g7, b7, 1 }
	BorderColorTrans = { r7, g7, b7, OpacityAmount }
end

local function LoadColorVariables3()
	OpacityAmount = ProEnchantersOptions.Colors.OpacityAmount or 0.5

	MainButtonColor = ProEnchantersOptions.Colors.MainButtonColor or { 22 / 255, 26 / 255, 48 / 255 }
	r8, g8, b8 = unpack(MainButtonColor)
	MainButtonColorOpaque = { r8, g8, b8, 1 }
	MainButtonColorTrans = { r8, g8, b8, OpacityAmount }

	SettingsWindowBackground = ProEnchantersOptions.Colors.SettingsWindowBackground or { 49 / 255, 48 / 255, 77 / 255 }
	r9, g9, b9 = unpack(SettingsWindowBackground)
	SettingsWindowBackgroundOpaque = { r9, g9, b9, 1 }
	SettingsWindowBackgroundTrans = { r9, g9, b9, OpacityAmount }

	ScrollBarColors = ProEnchantersOptions.Colors.ScrollBarColors or { 75 / 255, 75 / 255, 120 / 255 }
	r10, g10, b10 = unpack(ScrollBarColors)
	ButtonStandardAndThumb = { r10, g10, b10, 1 }
	r10P, r10DH = ((r10 * 255) / 4) / 255, ((r10 * 255) / 2) / 255
	g10P, g10DH = ((g10 * 255) / 4) / 255, ((g10 * 255) / 2) / 255
	b10P, b10DH = ((b10 * 255) / 4) / 255, ((b10 * 255) / 2) / 255
	ButtonPushed = { r10 + r10P, g10 + g10P, b10 + b10P, 1 }
	ButtonDisabled = { r10 - r10DH, g10 - g10DH, b10 - g10DH, 0.5 }
	ButtonHighlight = { r10 + r10DH, g10 + g10DH, b10 + b10DH, 1 }
end

local function OnAddonLoaded()
	-- Cache Items


	-- Ensure the ProEnchantersOptions and its filters sub-table are properly initialized
	ProEnchantersOptions = ProEnchantersOptions or {}
	ProEnchantersOptions.filters = ProEnchantersOptions.filters or {}
	ProEnchantersCharOptions.filters = ProEnchantersCharOptions.filters or {}
	ProEnchantersOptions.favorites = ProEnchantersOptions.favorites or {}
	ProEnchantersOptions.favoritecrafts = ProEnchantersOptions.favoritecrafts or {}
	ProEnchantersOptions.whispertriggers = ProEnchantersOptions.whispertriggers or {}

	LoadColorTables()
	LoadColorVariables1()
	LoadColorVariables2()
	LoadColorVariables3()

	if ProEnchantersOptions.Colors.ScrollBarColors[1] == 22 / 255 then
		ProEnchantersOptions.Colors.ScrollBarColors = { 75 / 255, 75 / 255, 120 / 255}
	end

	if ProEnchantersOptions.Colors.SettingsWindowBackground[1] == 22 / 255 then
		ProEnchantersOptions.Colors.SettingsWindowBackground = { 49 / 255, 48 / 255, 77 / 255}
	end

	-- Now safe to register the events that use ProEnchantersWorkOrderFrame
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_SAY")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_YELL")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_CHANNEL")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_GUILD")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_PARTY")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_RAID")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_PARTY_LEADER")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_RAID_LEADER")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_SYSTEM")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_WHISPER")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
	ProEnchanters.frame:RegisterEvent("TRADE_SHOW")
	ProEnchanters.frame:RegisterEvent("TRADE_CLOSED")
	ProEnchanters.frame:RegisterEvent("TRADE_REQUEST")
	ProEnchanters.frame:RegisterEvent("TRADE_MONEY_CHANGED")
	ProEnchanters.frame:RegisterEvent("TRADE_ACCEPT_UPDATE")
	ProEnchanters.frame:RegisterEvent("TRADE_REQUEST_CANCEL")
	ProEnchanters.frame:RegisterEvent("TRADE_UPDATE")
	ProEnchanters.frame:RegisterEvent("TRADE_PLAYER_ITEM_CHANGED")
	ProEnchanters.frame:RegisterEvent("TRADE_TARGET_ITEM_CHANGED")
	ProEnchanters.frame:RegisterEvent("UI_INFO_MESSAGE")
	ProEnchanters.frame:RegisterEvent("UI_ERROR_MESSAGE")
	ProEnchanters.frame:RegisterEvent("CHAT_MSG_LOOT")
	ProEnchanters.frame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
	ProEnchanters.frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	-- Create Filter Enchants Options Table
	for key, _ in pairs(EnchantsName) do
		-- Create Default Filters Table
		if ProEnchantersOptions.filters[key] == nil or ProEnchantersOptions.filters[key] == "" then
			ProEnchantersOptions.filters[key] = true
		else
			ProEnchantersOptions.filters[key] = ProEnchantersOptions.filters[key]
		end
		-- Create Character Specific Filter Table
		if ProEnchantersCharOptions.filters[key] == nil or ProEnchantersCharOptions.filters[key] == "" then
			local flag = ProEnchantersOptions.filters[key]
			ProEnchantersCharOptions.filters[key] = flag
		end
		-- Create Favorites table
		if ProEnchantersOptions.favorites[key] == nil or ProEnchantersOptions.favorites[key] == "" then
			ProEnchantersOptions.favorites[key] = false
		else
			ProEnchantersOptions.favorites[key] = ProEnchantersOptions.favorites[key]
		end
	end

	-- Ensure ProEnchantersOptions.invwords is initialized as a table
	if type(ProEnchantersOptions.invwords) ~= "table" then
		ProEnchantersOptions.invwords = {}
	end

	-- Check if the table is empty by attempting to iterate over it
	local isEmpty = true
	for _ in pairs(ProEnchantersOptions.invwords) do
		isEmpty = false
		break
	end

	-- If the table is empty, fill it with words from PEFilteredWordsOriginal
	if isEmpty then
		for _, word in ipairs(PEInvWordsOriginal) do
			table.insert(ProEnchantersOptions.invwords, word)
		end
	end

	-- Ensure ProEnchantersOptions.whispertriggers is initialized as a table
	if type(ProEnchantersOptions.whispertriggers) ~= "table" then
		ProEnchantersOptions.whispertriggers = {}
	end

	-- Check if the table is empty by attempting to iterate over it
	local isEmpty = true
	for _ in pairs(ProEnchantersOptions.whispertriggers) do
		isEmpty = false
		break
	end

	-- If the table is empty, fill it with words from PEFilteredWordsOriginal
	if isEmpty then
		for _, t in ipairs(PEWhisperTriggersOriginal) do
			table.insert(ProEnchantersOptions.whispertriggers, t)
		end
	end

	-- Ensure ProEnchantersOptions.filteredwords is initialized as a table
	if type(ProEnchantersOptions.filteredwords) ~= "table" then
		ProEnchantersOptions.filteredwords = {}
	end

	-- Check if the table is empty by attempting to iterate over it
	local isEmpty = true
	for _ in pairs(ProEnchantersOptions.filteredwords) do
		isEmpty = false
		break
	end

	-- If the table is empty, fill it with words from PEFilteredWordsOriginal
	if isEmpty then
		for _, word in ipairs(PEFilteredWordsOriginal) do
			-- Adding word to ProEnchantersOptions.filteredwords with the word as both the key and the value
			-- This is a common pattern for quick lookups to check if a word exists in the table
			table.insert(ProEnchantersOptions.filteredwords, word)
		end
	end

	-- Ignored Players (separate from the filters since 14.0)
	if type(ProEnchantersOptions.ignoredplayers) ~= "table" then
		ProEnchantersOptions.ignoredplayers = {}
	end
	-- Experimental filters: off unless the player ticks them in the Triggers and Filters window
	if ProEnchantersOptions["ExpCityFilters"] ~= true then
		ProEnchantersOptions["ExpCityFilters"] = false
	end
	if ProEnchantersOptions["ExpUnlearnedFilters"] ~= true then
		ProEnchantersOptions["ExpUnlearnedFilters"] = false
	end
	if ProEnchantersOptions["ExpFavoriteTriggers"] ~= true then
		ProEnchantersOptions["ExpFavoriteTriggers"] = false
	end
	if ProEnchantersOptions["ExpLearnedTriggers"] ~= true then
		ProEnchantersOptions["ExpLearnedTriggers"] = false
	end

	-- both off unless the player turns them on in the Ignored Players window
	if ProEnchantersOptions["UseGlobalIgnoreList"] ~= true then
		ProEnchantersOptions["UseGlobalIgnoreList"] = false
	end
	if ProEnchantersOptions["PermanentIgnores"] ~= true then
		ProEnchantersOptions["PermanentIgnores"] = false
	end
	-- once: player names that were kept in the filter words (starting with a capital letter) move over
	-- Enchant Specific Triggers (none until you add some)
	if type(ProEnchantersOptions.enchantTriggers) ~= "table" then
		ProEnchantersOptions.enchantTriggers = {}
	end
	if ProEnchantersOptions["IgnoredPlayersMoved"] ~= true then
		PEMoveNamesFromFilters()
		ProEnchantersOptions["IgnoredPlayersMoved"] = true
	end

	-- Ensure ProEnchantersOptions.triggerwords is initialized as a table
	if type(ProEnchantersOptions.triggerwords) ~= "table" then
		ProEnchantersOptions.triggerwords = {}
	end

	-- Check if the table is empty by attempting to iterate over it
	local isEmpty = true
	for _ in pairs(ProEnchantersOptions.triggerwords) do
		isEmpty = false
		break
	end

	-- If the table is empty, fill it with words from PETriggerWordsOriginal
	if isEmpty then
		for _, word in ipairs(PETriggerWordsOriginal) do
			-- Adding word to ProEnchantersOptions.triggerwords with the word as both the key and the value
			-- This is a common pattern for quick lookups to check if a word exists in the table
			table.insert(ProEnchantersOptions.triggerwords, word)
		end
	end

	-- Setting Font Size
	if ProEnchantersOptions["FontSize"] == nil or ProEnchantersOptions["FontSize"] == "" then
		ProEnchantersOptions["FontSize"] = 12
		FontSize = 12
	else
		ProEnchantersOptions["FontSize"] = ProEnchantersOptions["FontSize"]
		FontSize = ProEnchantersOptions["FontSize"]
	end

	-- Setting max party size
	if ProEnchantersOptions["MaxPartySize"] == nil or ProEnchantersOptions["MaxPartySize"] == "" then
		ProEnchantersOptions["MaxPartySize"] = 40
	end

	if ProEnchantersOptions["BypassMaxPartySize"] == nil then
		ProEnchantersOptions["BypassMaxPartySize"] = false
	end

	-- Setting Invite Delays
	if ProEnchantersOptions["DelayInviteTime"] == nil or ProEnchantersOptions["DelayInviteTime"] == "" then
		ProEnchantersOptions["DelayInviteTime"] = 0
	end

	if ProEnchantersOptions["DelayInviteMsgTime"] == nil or ProEnchantersOptions["DelayInviteMsgTime"] == "" then
		ProEnchantersOptions["DelayInviteMsgTime"] = 0
	end

	if ProEnchantersOptions["TrimServerName"] ~= true then
		ProEnchantersOptions["TrimServerName"] = false
	end

	if ProEnchantersCharOptions["TrimServerName"] == nil then
		ProEnchantersCharOptions["TrimServerName"] = ProEnchantersOptions["TrimServerName"]
	end

	-- Off by default: Create Workorder only uses the target when the player opts in
	if ProEnchantersOptions["UseTargetForWorkOrder"] ~= true then
		ProEnchantersOptions["UseTargetForWorkOrder"] = false
	end

	-- Setting AutoInviteOptions
	if ProEnchantersOptions["RaidIcon"] == nil or ProEnchantersOptions["RaidIcon"] == "" then
		ProEnchantersOptions["RaidIcon"] = 0
		PESetRaidIcon = ProEnchantersOptions["RaidIcon"]
	else
		ProEnchantersOptions["RaidIcon"] = ProEnchantersOptions["RaidIcon"]
		PESetRaidIcon = ProEnchantersOptions["RaidIcon"]
	end


	if ProEnchantersOptions["AcceptGoldPopups"] ~= true then
		ProEnchantersOptions["AcceptGoldPopups"] = false
	end

	if ProEnchantersOptions["CloseOnEscape"] == nil then
		ProEnchantersOptions["CloseOnEscape"] = true
		tinsert(UISpecialFrames, "ProEnchantersWorkOrderFrame")
	elseif ProEnchantersOptions["CloseOnEscape"] == true then
		tinsert(UISpecialFrames, "ProEnchantersWorkOrderFrame")
	end

	if ProEnchantersOptions["EnableTooltips"] ~= false then
		ProEnchantersOptions["EnableTooltips"] = true
	end

	if ProEnchantersOptions["PartyJoinSound"] == nil then
		ProEnchantersOptions["PartyJoinSound"] = workwork
	end

	if ProEnchantersOptions["PotentialCustomerSound"] == nil then
		ProEnchantersOptions["PotentialCustomerSound"] = somethingneeddoing
	end

	if ProEnchantersOptions["NewTradeSound"] == nil then
		ProEnchantersOptions["NewTradeSound"] = whatyouwant
	end

	if ProEnchantersOptions["EnableSounds"] == nil then
		ProEnchantersOptions["EnableSounds"] = true
	end

	if ProEnchantersOptions["DebugLevel"] ~= 0 then
		ProEnchantersOptions["DebugLevel"] = 0
	end

	if ProEnchantersOptions["EnablePartyJoinSound"] == nil then
		ProEnchantersOptions["EnablePartyJoinSound"] = true
	end

	if ProEnchantersOptions["EnablePotentialCustomerSound"] == nil then
		ProEnchantersOptions["EnablePotentialCustomerSound"] = true
	end

	if ProEnchantersOptions["EnableNewTradeSound"] == nil then
		ProEnchantersOptions["EnableNewTradeSound"] = false
	end

	if ProEnchantersCharOptions["WorkWhileClosed"] ~= true then
		ProEnchantersCharOptions["WorkWhileClosed"] = false
	end

	if ProEnchantersOptions["AlwaysShowTradeButtons"] ~= false then
		ProEnchantersOptions["AlwaysShowTradeButtons"] = true
	end

	if ProEnchantersCharOptions["WorkWhileClosed"] ~= true then
		WorkWhileClosed = false
		ProEnchantersCharOptions["WorkWhileClosed"] = WorkWhileClosed
	else
		WorkWhileClosed = ProEnchantersCharOptions["WorkWhileClosed"]
	end

	if ProEnchantersOptions["UseAllMats"] ~= true then
		useAllMats = false
		ProEnchantersOptions["UseAllMats"] = useAllMats
	else
		useAllMats = ProEnchantersOptions["UseAllMats"]
	end

	if ProEnchantersOptions["ExpenseCheckbox"] ~= true then
		ProEnchantersOptions["ExpenseCheckbox"] = false
	end

	if ProEnchantersOptions["DelayWorkOrder"] ~= true then
		ProEnchantersOptions["DelayWorkOrder"] = false
	end

	if ProEnchantersOptions["DisableContextMenu"] ~= true then
		ProEnchantersOptions["DisableContextMenu"] = false
	end

	if ProEnchantersOptions["WhisperMats"] ~= true then
		ProEnchantersOptions["WhisperMats"] = false
	else
		ProEnchantersOptions["WhisperMats"] = ProEnchantersOptions["WhisperMats"]
	end

	-- Off by default: announce lists one item per line only when the player opts in
	if ProEnchantersOptions["OneItemPerLine"] ~= true then
		ProEnchantersOptions["OneItemPerLine"] = false
	end

	if ProEnchantersOptions["SimplifyTips"] ~= false then
		ProEnchantersOptions["SimplifyTips"] = true
	end

	if ProEnchantersOptions["AlwaysWhisperThanks"] ~= true then
		ProEnchantersOptions["AlwaysWhisperThanks"] = false
	end

	if ProEnchantersOptions["WhisperWelcomeMsg"] ~= true then
		ProEnchantersOptions["WhisperWelcomeMsg"] = false
	end

	if ProEnchantersOptions["NoWelcomeManualInvites"] ~= true then
		ProEnchantersOptions["NoWelcomeManualInvites"] = false
	end

	if ProEnchantersCharOptions["PauseInvites"] ~= true then
		ProEnchantersCharOptions["PauseInvites"] = false
	end

	ProEnchantersOptions["CraftingMode"] = false

	if ProEnchantersOptions["DisableWhisperCommands"] ~= true then
		ProEnchantersOptions["DisableWhisperCommands"] = false
	else
		ProEnchantersOptions["DisableWhisperCommands"] = ProEnchantersOptions["DisableWhisperCommands"]
	end

	if ProEnchantersCharOptions["AutoInvite"] ~= true then
		AutoInvite = false
		ProEnchantersCharOptions["AutoInvite"] = AutoInvite
	else
		AutoInvite = ProEnchantersCharOptions["AutoInvite"]
	end

	if ProEnchantersOptions["AutoInviteMsg"] == nil then
		AutoInviteMsg = "Enchanter here! Let me know what you need, sending an invite now :)"
		if AutoInviteMsg then
			ProEnchantersOptions["AutoInviteMsg"] = AutoInviteMsg
		end
	else
		AutoInviteMsg = ProEnchantersOptions["AutoInviteMsg"]
	end

	if ProEnchantersOptions["FailInvMsg"] == nil then
		FailInvMsg = "Enchanter here! Let me know what you need :)"
		if FailInvMsg then
			ProEnchantersOptions["FailInvMsg"] = FailInvMsg
		end
	else
		FailInveMsg = ProEnchantersOptions["FailInvMsg"]
	end

	if ProEnchantersOptions["FullInvMsg"] == nil then
		FullInvMsg = "Hey CUSTOMER, my group seems to be full at the moment, I'll invite you once I am able to :)"
		if FullInvMsg then
			ProEnchantersOptions["FullInvMsg"] = FullInvMsg
		end
	else
		FullInvMsg = ProEnchantersOptions["FullInvMsg"]
	end

	if ProEnchantersOptions["WelcomeMsg"] == nil then
		WelcomeMsg = "Hello there CUSTOMER o/, feel free to trade when ready!"
		if WelcomeMsg then
			ProEnchantersOptions["WelcomeMsg"] = WelcomeMsg
		end
	else
		WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
		-- WelcomeMsg = "Hello there " .. playerName .. " o/, feel free to trade when ready!"
	end

	if ProEnchantersOptions["TradeMsg"] == nil then
		TradeMsg = "Now trading CUSTOMER"
		if TradeMsg then
			ProEnchantersOptions["TradeMsg"] = TradeMsg
		end
	else
		TradeMsg = ProEnchantersOptions["TradeMsg"]
	end

	if ProEnchantersOptions["TipMsg"] == nil then
		TipMsg = "Thanks for the MONEY tip CUSTOMER <3"
		if TipMsg then
			ProEnchantersOptions["TipMsg"] = TipMsg
		end
	else
		-- TipMsg = "Enchanter here! Let me know what you need, sending an invite now :)"
		TipMsg = ProEnchantersOptions["TipMsg"]
	end

	if ProEnchantersOptions["TipEmote"] == nil then
		ProEnchantersOptions["TipEmote"] = "thank"
	end

	-- Ensure ProEnchantersOptions["AllChannels"] is a table
	if type(ProEnchantersOptions["AllChannels"]) ~= "table" then
		ProEnchantersOptions["AllChannels"] = {}
	end

	if ProEnchantersOptions["recentwhisperscheck"] ~= false then
		ProEnchantersOptions["recentwhisperscheck"] = true
	end

	if type(ProEnchantersOptions["recentwhispers"]) ~= "table" then
		ProEnchantersOptions.recentwhispers = {}
	end

	if type(ProEnchantersOptions["recentwhispers"]) == "table" then
		ProEnchantersOptions.recentwhispers = {}
	end

	if type(ProEnchantersOptions["whispercount"]) ~= "table" then
		ProEnchantersOptions.whispercount = {}
	end

	if ProEnchantersOptions["PopUpWhispersOnly"] ~= true then
		ProEnchantersOptions["PopUpWhispersOnly"] = false
	end

	if type(ProEnchantersOptions["whispercount"]) == "table" then
		ProEnchantersOptions.whispercount = {}
	end

	if ProEnchantersOptions["whispercountwarn"] == nil then
		ProEnchantersOptions["whispercountwarn"] = true
	end

	if ProEnchantersOptions["disabletradestuff"] == nil then
		ProEnchantersOptions["disabletradestuff"] = false
	end

	-- Check if ProEnchantersOptions.AllChannels is empty
	local allChannelsIsEmpty = true
	for _ in pairs(ProEnchantersOptions.AllChannels) do
		allChannelsIsEmpty = false
		break
	end

	-- If the table is empty, initialize it with default settings
	if allChannelsIsEmpty then
		ProEnchantersOptions.AllChannels["SayYell"] = true
		ProEnchantersOptions.AllChannels["LocalCity"] = true
		ProEnchantersOptions.AllChannels["TradeChannel"] = true
		ProEnchantersOptions.AllChannels["LFGChannel"] = true
		ProEnchantersOptions.AllChannels["LocalDefense"] = true
	end

	if ProEnchanters["AllChannels"] then
		if ProEnchantersOptions.AllChannels["Services"] == nil then
			ProEnchantersOptions.AllChannels["Services"] = true
		end
		if ProEnchantersOptions.AllChannels["World"] == nil then
			ProEnchantersOptions.AllChannels["World"] = true
		end
	end

	if ProEnchantersOptions["SortBy"] == nil then
		ProEnchantersOptions["SortBy"] = "Default"
	end

	ProEnchantersOptions["DevMode"] = false
	if ProEnchantersOptions["AlwaysNewestPopup"] == nil then
		ProEnchantersOptions["AlwaysNewestPopup"] = false
	end
	-- Check if WWC and AI is on during load and disable AI if it is
	if ProEnchantersCharOptions["WorkWhileClosed"] == true then
		if ProEnchantersCharOptions["AutoInvite"] == true then
			AutoInvite = false
			ProEnchantersCharOptions["AutoInvite"] = AutoInvite
			print(ORANGE .. "Work While Closed and Auto Invited were left enabled last session, turning Auto Invite off" .. ColorClose)
		end
	end

	-- Create Craftables Tables
	ProEnchantersOptions.craftables = PECreateLocaleProfessionsTable()


	PECreateLocalesAllEnchants()



	-- Now safe to create the frames
	ProEnchantersWorkOrderFrame = ProEnchantersCreateWorkOrderFrame()
	ProEnchantersTradeWindowFrame = ProEnchantersTradeWindowCreateFrame()
	ProEnchantersOptionsFrame = ProEnchantersCreateOptionsFrame()
	ProEnchantersTriggersFrame = ProEnchantersCreateTriggersFrame()
	ProEnchantersIgnoredPlayersFrame = ProEnchantersCreateIgnoredPlayersFrame()
	ProEnchantersEnchantTriggersFrame = ProEnchantersCreateEnchantTriggersFrame()
	ProEnchantersWhisperTriggersFrame = ProEnchantersCreateWhisperTriggersFrame()
	ProEnchantersImportFrame = ProEnchantersCreateImportFrame()
	ProEnchantersCreditsFrame = ProEnchantersCreateCreditsFrame()
	ProEnchantersPopupFrame = ProEnchantersCreatePopupFrame()
	ProEnchantersColorsFrame = ProEnchantersCreateColorsFrame()
	ProEnchantersGoldFrame = ProEnchantersCreateGoldFrame()
	ProEnchantersWorkOrderEnchantsFrame = ProEnchantersCreateWorkOrderEnchantsFrame(ProEnchantersWorkOrderFrame)
	ProEnchantersSoundsFrame = ProEnchantersCreateSoundsFrame()
	ProEnchantersMsgLogContextFrame = ProEnchantersCreateMsgLogContextFrame()
	ProEnchantersMsgLogFrame = ProEnchantersCreateMsgLogFrame()
	ProEnchantersGoldPerHourFrame = ProEnchantersCreateGoldPerHourFrame()
	PECreateBlizzardSettingsPage() -- Settings > AddOns > ProEnchanters (a button that opens the main window)
	
	--ProEnchantersCustomerNameEditBox:SetText("tempdisabled") -- 
	FilterEnchantButtons()

	print("|cff00ff00Thank's for using Pro Enchanters! Type /pe to start or /pehelp for more info!|r")
	if ProEnchantersWoWFlavor == "Vanilla" then
		if not ProEnchantersTables.ItemCache then
			print("|cff00ff00Version updated to " .. version .. ", running table update.|r")
			PETestItemCacheTimed()
			ProEnchantersOptions["CurrentVersion"] = version
		end
	end

	-- One time run after a new version of the add-on is detected to be installed
	if ProEnchantersOptions["CurrentVersion"] ~= version then
		print("|cff00ff00Version updated to " .. version .. ", running table update.|r")
		PETestItemCacheTimed()
		ProEnchantersOptions["CurrentVersion"] = version
	end
	
	--ProEnchantersWoWFlavor = "Vanilla"
	-- Modify menus for different unit types
	addProEnchantersContextMenus()--[[
	addProEnchantersMenu("MENU_UNIT_SELF")   -- Right-click on Self
	addProEnchantersMenu("MENU_UNIT_PLAYER") -- Right-click on players
	addProEnchantersMenu("MENU_UNIT_PARTY")  -- Right-click on party members
	addProEnchantersMenu("MENU_UNIT_RAID")   -- Right-click on raid members
	addProEnchantersMenu("MENU_UNIT_FRIEND") -- Right-click on friends
	addProEnchantersMenu("MENU_CHAT")        -- Right-click in chat messages
	addProEnchantersMenu("MENU_VEHICLE")     -- Right-click on vehicles
	addProEnchantersMenu("MENU_NAMEPLATE")   -- Right-click on nameplates]]

	ShowOpenWorkOrders()
	ClearAllTempIgnored()
	ClearAllAddonInvited()
	PEClearMsgLogs()
	PEUpdateMsgLog("addonloaded")

	-- cache Enchanting items on load
	local cachedamt = 0
	local noncachedamt = 0
	for n, id in pairs(PEProfessionsCombined.Enchanting.reagentIds) do
		local cachedcount, noncachedcount, cached, noncached = PEItemCache(id)
		cachedamt = cachedamt + cachedcount
		noncachedamt = noncachedamt + noncachedcount
	end

end

-- Move the ADDON_LOADED event registration to the top
ProEnchanters.frame:RegisterEvent("ADDON_LOADED")

ProEnchanters.frame:SetScript("OnEvent", function(self, event, ...)
	if event == "ADDON_LOADED" and select(1, ...) == "ProEnchanters" then
		--print("ProEnchanters Addon Loaded Event Registered")
		OnAddonLoaded()
	elseif event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" or event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_GUILD" or event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" or event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_SYSTEM" or event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then
		ProEnchanters_OnChatEvent(self, event, ...)
	elseif event == "TRADE_SHOW" or event == "TRADE_CLOSED" or event == "TRADE_REQUEST" or event == "TRADE_MONEY_CHANGED" or event == "TRADE_ACCEPT_UPDATE" or event == "TRADE_REQUEST_CANCEL" or event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" or event == "TRADE_UPDATE" or event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED" or event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
		ProEnchanters_OnTradeEvent(self, event, ...)
		--print(event .. " triggered detected")
	elseif event == "CHAT_MSG_LOOT" then -- `text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile, isSubtitle, hideSenderInLetterbox, supressRaidIcons`
		ProEnchanters_OnLootEvent(self, event, ...)
		--print(event .. " triggered detected")
	end
end)

-- Slash Command Registration
SLASH_PROENCHANTERS1 = "/proenchanters"
SLASH_PROENCHANTERS2 = "/pe"
SLASH_PROENCHANTERSHELP1 = "/pehelp"
SLASH_PROENCHANTERSHELP2 = "/proenchantershelp"
SLASH_PROENCHANTERSFS1 = "/pefontsize"
SLASH_PROENCHANTERSFS2 = "/proenchantersfontsize"
SLASH_PROENCHANTERSDBG1 = "/pedebug"
SLASH_PROENCHANTERSDBG2 = "/proenchantersdebug"
SLASH_PROENCHANTERSCLEAR1 = "/peclearhistory"
SLASH_PROENCHANTERSTEMPIGN1 = "/peignore"
SLASH_PROENCHANTERSAFKMODE1 = "/peafkmode"

-- Ensure ProEnchantersWorkOrderFrame is not nil before accessing it in your functions
SlashCmdList["PROENCHANTERS"] = function(msg)
	if msg == "reset" then
		FullResetFrames()
		PERestoreEnchantsFrame()
	elseif msg == "debugresult" then
		DEFAULT_CHAT_FRAME:SetMaxLines(1000)
		print("Chat frame line limit changed to 1000, reload to reset")
		for i = #ProEnchantersTables["DebugResult"], 1, -1 do
			local line = ProEnchantersTables["DebugResult"][i]
			print(i .. ": " .. line)
		end
	elseif msg == "msglogclear" then
		PEClearMsgLogs()
	elseif msg == "cacheitems" then
		--ProEnchantersTables.ItemCache = {}
		PETestItemCacheTimed()
	elseif msg == "gphreset" then
		PEResetGoldTracking()
		if PEUpdateGoldPerHourFrame then PEUpdateGoldPerHourFrame() end
		print(YELLOWGREEN .. "Gold per hour session reset." .. ColorClose)
	elseif msg == "goldreset" then
		ResetGoldTraded()
		ProEnchantersOptions["GoldSessionDate"] = PEGetSessionDate()
		ProEnchantersSessionLog = {}
		if ProEnchantersGoldFrame:IsShown() then
			ProEnchantersGoldFrame:Hide()
			ProEnchantersGoldFrame:Show()
		end
	elseif msg == "devmode" then
		ProEnchantersOptions["DevMode"] = not ProEnchantersOptions["DevMode"]
		print("DevMode turned to " .. tostring(ProEnchantersOptions["DevMode"]))
	elseif msg == "minimap" then
		if addon.db.profile.minimap.hide then
			icon:Show("ProEnchanters")
			addon.db.profile.minimap.hide = false
		else
			icon:Hide("ProEnchanters")
			addon.db.profile.minimap.hide = true
		end
		if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.ShowMinimapButton then
			ProEnchantersSettingsFrame.ShowMinimapButton:SetChecked(addon.db.profile.minimap.hide)
		end
	elseif msg == "cleartempignores" then
		ClearAllTempIgnored()
	elseif msg == "wwc" then
		ProEnchantersCharOptions["WorkWhileClosed"] = not ProEnchantersCharOptions["WorkWhileClosed"]
		if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.WorkWhileClosedCheckbox then
			ProEnchantersSettingsFrame.WorkWhileClosedCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.WWCCheckbox then
			ProEnchantersWorkOrderFrame.WWCCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
	elseif msg == "workwhileclosed" then
		ProEnchantersCharOptions["WorkWhileClosed"] = not ProEnchantersCharOptions["WorkWhileClosed"]
		if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.WorkWhileClosedCheckbox then
			ProEnchantersSettingsFrame.WorkWhileClosedCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.WWCCheckbox then
			ProEnchantersWorkOrderFrame.WWCCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
		end
	elseif msg == "ai" then
		ProEnchantersCharOptions["AutoInvite"] = not ProEnchantersCharOptions["AutoInvite"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.AutoInviteCheckbox then
			ProEnchantersWorkOrderFrame.AutoInviteCheckbox:SetChecked(ProEnchantersCharOptions["AutoInvite"])
		end
	elseif msg == "autoinvite" then
		ProEnchantersCharOptions["AutoInvite"] = not ProEnchantersCharOptions["AutoInvite"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.AutoInviteCheckbox then
			ProEnchantersWorkOrderFrame.AutoInviteCheckbox:SetChecked(ProEnchantersCharOptions["AutoInvite"])
		end
	elseif msg == "pi" then
		ProEnchantersCharOptions["PauseInvites"] = not ProEnchantersCharOptions["PauseInvites"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.PauseInviteCheckbox then
			ProEnchantersWorkOrderFrame.PauseInviteCheckbox:SetChecked(ProEnchantersCharOptions["PauseInvites"])
		end
	elseif msg == "pauseinvites" then
		ProEnchantersCharOptions["PauseInvites"] = not ProEnchantersCharOptions["PauseInvites"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.PauseInviteCheckbox then
			ProEnchantersWorkOrderFrame.PauseInviteCheckbox:SetChecked(ProEnchantersCharOptions["PauseInvites"])
		end
	elseif msg == "pause" then
		ProEnchantersCharOptions["PauseInvites"] = not ProEnchantersCharOptions["PauseInvites"]
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.PauseInviteCheckbox then
			ProEnchantersWorkOrderFrame.PauseInviteCheckbox:SetChecked(ProEnchantersCharOptions["PauseInvites"])
		end
	elseif msg == "proflink" then
		local profl = PEExpandMessageVariables("PROFLINK")
		print(profl)
		ChatEdit_ActivateChat(DEFAULT_CHAT_FRAME.editBox)
		DEFAULT_CHAT_FRAME.editBox:SetText(profl)
	elseif msg == "" then
		if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsShown() then
			ProEnchantersWorkOrderFrame:Hide()
			ProEnchantersWorkOrderEnchantsFrame:Hide()
		elseif ProEnchantersWorkOrderFrame then
			ProEnchantersWorkOrderFrame:Show()
			ProEnchantersWorkOrderEnchantsFrame:Show()
			ResetFrames()
		end
	elseif msg == "msgtest" or string.find(msg, "^msgtest ") then
		-- Whispers yourself a text through the same path as the addon's automatic
		-- messages, to check LOCATION, MAPPIN and PROFLINK (MessageVariables.lua).
		-- Typing the words in the chat box would not work: only addon messages
		-- are expanded.
		-- No bare "|" in the default text: chat treats it as an escape code and
		-- rejects the message ("Invalid escape code in chat message")
		local text = string.match(msg, "^msgtest%s+(.+)$") or "Test: LOCATION - MAPPIN - PROFLINK"
		-- Shown locally first, so what was sent can be compared with the whisper
		-- received (links the server drops, the 255 character limit)
		local expanded = PEExpandMessageVariables and PEExpandMessageVariables(text) or text
		print("|cFF800080ProEnchanters|r msgtest (" .. string.len(expanded) .. "/255 characters): " .. expanded)
		if ProEnchantersCharOptions["EnchantingProfessionLink"] then
			print("|cFF800080ProEnchanters|r msgtest: PROFLINK is remembered for this character.")
		end
		SendChatMessage(expanded, "WHISPER", nil, GetUnitName("player", true))
	else
		print("/pe " .. msg .. " cmd not found, minimap/wwc/ai/pi/goldreset/gphreset/reset/cleartempignores available as options, /pehelp for more info")
	end
end

SlashCmdList["PROENCHANTERSAFKMODE"] = function(msg)
	if msg ~= "" then
		PEafkMode(msg)
	else
		PEafkMode()
	end
end

SlashCmdList["PROENCHANTERSTEMPIGN"] = function(msg)
	local lowermsg = string.lower(msg)
	local capmsg = CapFirstLetter(lowermsg)
	if CheckIfTempIgnored(capmsg) == true then
		ClearTempIgnored(capmsg)
		print(CYAN .. capmsg .. ColorClose .. " " .. LIGHTGREEN .. "removed " .. ColorClose .. "from " .. PEIgnoreListWord())
	else
		AddToTempIgnored(capmsg)
		print(CYAN .. capmsg .. ColorClose .. " " .. LIGHTRED .. "added " .. ColorClose .. "to " .. PEIgnoreListWord())
	end
end

SlashCmdList["PROENCHANTERSCLEAR"] = function(msg)
	if msg == "yes" then
		ProEnchantersTradeHistory = {}
		print(GREEN .. "Trade history has been cleared." .. ColorClose)
	else
		print(RED ..
			"This will completely NUKE your trade history and is not reversible. Please back up the ProEnchanters.lua and ProEnchanters.lua.bak in the WTF Account folder before continuing if you wish to be able to revert." ..
			ColorClose)
		print(RED ..
			"This will wipe currently open work order information as well and may cause issues, please do this before or after you are finished your work orders and a /reload is highly recommended after doing this." ..
			ColorClose)
		print(RED ..
			"To proceed with the data wipe, please do: /peclearhistory yes" ..
			ColorClose)
	end
end

SlashCmdList["PROENCHANTERSFS"] = function(msg)
	local NewFontSize = 12
	local convertedNumber = tonumber(msg)
	if convertedNumber then
		NewFontSize = convertedNumber
		ProEnchantersOptions["FontSize"] = NewFontSize
		FontSize = NewFontSize
		print(RED .. "Please do a /reload to enable the new font size" .. ColorClose)
	else
		print("Please use a regular number when trying to set a font size, default is 12")
	end
end

SlashCmdList["PROENCHANTERSDBG"] = function(msg)
	local convertedNumber = tonumber(msg)
	ProEnchantersTables["DebugResult"] = {}
	if type(convertedNumber) == "number" then
		ProEnchantersOptions["DebugLevel"] = convertedNumber
		if convertedNumber == 0 then
			print(GREENYELLOW .. "Debugging disabled. Set to 1 or higher to re-enable." .. ColorClose)
		elseif convertedNumber == 50 then
			ProEnchantersTables["DebugResult"] = {}
			print(ORANGE ..
				"Debugging set to 50, use /pe debugresult to print results, either /reload or do /pedebug 0 to disable." ..
				ColorClose)
		elseif convertedNumber == 40 then
			ProEnchantersTables["DebugResult"] = {}
			print(ORANGE ..
				"Debugging set to 40, use /pe debugresult to print results, either /reload or do /pedebug 0 to disable." ..
				ColorClose)
		elseif convertedNumber == 77 then
			print(ORANGE ..
				"Debugging set to 77, either /reload or do /pedebug 0 to disable." ..
				ColorClose)
		elseif convertedNumber == 88 then
			print(ORANGERED ..
				"Debugging set to 88 (craftables), either /reload or do /pedebug 0 to disable." ..
				ColorClose)
		elseif convertedNumber == 99 then
			print(RED ..
				"Debugging set to 99 (misc), either /reload or do /pedebug 0 to disable." ..
				ColorClose)
		else
			print(ORANGE ..
				"Debugging set to " .. ColorClose .. convertedNumber)
		end
	else
		print(ORANGE .. "Current debugging set to " .. ColorClose .. tostring(ProEnchantersOptions["DebugLevel"] or 0))
		print("Please input a number, e.g. /pedebug 0 to disable")
	end
end

SlashCmdList["PROENCHANTERSHELP"] = function(msg)
	local msg = string.lower(msg)
	if msg == nil or msg == "" then
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "Use /pe or /proenchanters to open the main window" .. ColorClose)
		print(ORANGE .. "You can also make a macro with the command as /pe to bind it to a key" .. ColorClose)
		print(ORANGE ..
			"Use /pe reset if you manage to get the main window completely off screen and need to reset its position" ..
			ColorClose)
		print(ORANGE ..
			"Use /pe goldreset if you want to reset the current sessions displayed gold traded in the main window to 0" ..
			ColorClose)
		print(ORANGE .. "Available help sections: main, enchants, trade, settings, credits" .. ColorClose)
		print(ORANGE .. "use '/pehelp section' for more specific information" .. ColorClose)
		print(ORANGE ..
			"If this is your first time loading the addon it is recommended to do a recipe sync, check out the setings section for more info " ..
			ColorClose)
		print(ORANGE .. "~ Generic Info ~" .. ColorClose)
		print(ORANGE .. "Right click on a player to create a work order without using the main window" .. ColorClose)
		print(ORANGE ..
			"If auto invite is disabled, hitting Invite on the pop up will invite them to your party and create a work order for them" ..
			ColorClose)
		print(ORANGE ..
			"Any text that you hover that goes from white to yellow is a button, and some buttons have multiple functions based on if a modifier key (Alt, Ctrl, Shift) is held" ..
			ColorClose)
		print(ORANGE .. "Top of the main windows when clicked will minimize the window to a smaller bar" .. ColorClose)
		print(ORANGE ..
			"You can disconnect the Enchants window and drag it to a different portion of your screen, click the < in the top right corner to rejoin to main window" ..
			ColorClose)
		print(ORANGE ..
			"Whenever you invite a player to your party through an Addons Action it will send a message to the potential customer. Manually inviting players does not send any messages" ..
			ColorClose)
	elseif msg == "main" then
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "~ Main Window Info ~" .. ColorClose)
		print(ORANGE .. "Enter a customer into the top text field and hit create to start a work order" .. ColorClose)
		print(ORANGE ..
			"The customer name in the top text field is considered the Focused customer, adding or removing enchants from the side panel will do so for the Focused customers work order" ..
			ColorClose)
		print(ORANGE ..
			"Work orders will log enchant requests when added or removed, any currency traded, items traded, and enchants completed" ..
			ColorClose)
		print(ORANGE ..
			"If you have many work orders open and need to find one quickly enter the customers name and his Create one more time, it will focus an open work order if one exists" ..
			ColorClose)
		print(ORANGE ..
			"Clicking on the work orders Customer Name will set that work order as the Focused work order" .. ColorClose)
		print(ORANGE ..
			"Clicking the Req Mats button will send a message with all the required mats added together for the requested enchants" ..
			ColorClose)
		print(ORANGE ..
			"Shift+Clicking the Req Mats button will send a message with all the requested enchants in short form" ..
			ColorClose)
		print(ORANGE .. "Ctrl+Clicking will remove all requested enchants so you can start fresh if needed" .. ColorClose)
		print(ORANGE ..
			"Clicking the X will mark the work order as completed, it is recommended to close work orders after your service is done and the player has left" ..
			ColorClose)
		print(ORANGE ..
			"The 'Auto Invite' Checkbox will automatically invite players that are found to be potential customers, if unchecked you will receive a popup notification instead" ..
			ColorClose)
		print(ORANGE ..
			"The Gold Traded readout is for your current active session, if you do a /reload, close the game, or change zones with a loading screen it will reset" ..
			ColorClose)
		print(ORANGE .. "Settings button opens the options" .. ColorClose)
		print(ORANGE ..
			"Hitting the Close button will close the window, hitting escape will close the window as well" .. ColorClose)
	elseif msg == "enchants" then
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "~ Enchants Info ~" .. ColorClose)
		print(ORANGE ..
			"Type into the Filter box to search for a specific enchant, any letters or numbers on the enchant button can be used for the search (ie Stam will show all enchants with Stam in the name)" ..
			ColorClose)
		print(ORANGE .. "Clicking on an enchant will add it as a request to the current Focused work order" .. ColorClose)
		print(ORANGE ..
			"You can add multiple of the same enchant as well (ie player wants 2x 1H weapon enchants, adding both will allow the rest of the addon to do the math for required mats, etc)" ..
			ColorClose)
		print(ORANGE .. "Shift+Clicking on an enchant will send the enchants name and mats required" .. ColorClose)
		print(ORANGE ..
			"Ctrl+Clicking on an enchant will remove it as a request from the current Focused work order" .. ColorClose)
		print(ORANGE ..
			"Alt+Clicking on an enchant will add it as a requested enchant to your current trade partners open work order (This allows you to add enchants on the fly without having to change your Focused work order)" ..
			ColorClose)
		print(ORANGE ..
			"Ctrl+Alt+Clicking on an enchant will remove it as a requested enchant from your current trade partner" ..
			ColorClose)
		print(ORANGE ..
			"Ctrl+Alt+Shift+Clicking on an enchant will remove it from the enchants window in the same way that unchecking it in the Settings window does, will have to re-check it off in the settings if you want it back" ..
			ColorClose)
	elseif msg == "trade" then
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "~ Trade Info ~" .. ColorClose)
		print(ORANGE .. "Requested enchants will show in the small window below the trade screen" .. ColorClose)
		print(ORANGE ..
			"Clicking the customers name on the small window below the trade screen will set the work order as the focus in the main window" ..
			ColorClose)
		print(ORANGE ..
			"Enchant buttons for the requested enchants will populate on the right hand side of the trade window, clicking on them will 'cast' the enchant spell for that enchant" ..
			ColorClose)
		print(ORANGE ..
			"When a player puts an item into the trade window, if it is in the Non Trade slot for enchanting, the enchant buttons will filter the buttons to match the gear slot type and prioritize the requested enchants as the first button at the bottom" ..
			ColorClose)
		print(ORANGE ..
			"When a trade is successful it will record any money traded, any items traded, and it will mark any enchants as completed to remove them from the outstanding requested enchants" ..
			ColorClose)
	elseif msg == "settings" then
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "~ Settings Info ~" .. ColorClose)
		print(ORANGE .. "use /pefontsize to set a new font size for most text within the addon" .. ColorClose)
		print(ORANGE ..
			"Alert potential customers while closed: If this is checked off you will still get notified of potential customers or auto invite them if you have the main window closed, otherwise the main window must be open for features to work" ..
			ColorClose)
		print(ORANGE ..
			"Include all channels: By default only the current City's chat and any /say or /yell messages will trigger potential customers, however checking this off will search all chat channels for potential customers such as Trade or LFG" ..
			ColorClose)
		print(ORANGE ..
			"Msg Settings: Setup the automatic messages based on the listed event (player invited, trade started, tip received, etc)" ..
			ColorClose)
		print(ORANGE ..
			"Msg Settings: Adding the word CUSTOMER in all caps will be replaced by the relevant customers name" ..
			ColorClose)
		print(ORANGE ..
			"Tip Msg Settings: Adding the word MONEY will be replaced by the amount of money received from a trade" ..
			ColorClose)
		print(ORANGE ..
			"Msg Settings: LOCATION is replaced by where you stand, MAPPIN by a clickable map pin on your position (it moves your own map pin), " ..
			"PROFLINK by a link to your Enchanting recipes (remembered each time you open Enchanting). " ..
			"Try them with /pe msgtest [text], which whispers you the result" ..
			ColorClose)
		print(ORANGE ..
			"Auto Raid Icon: When a player joins your party it will set your raid icon to the selected icon so customers can spot you easier" ..
			ColorClose)
		print(ORANGE ..
			"Enchant List Check Boxes: Checking an enchant off will display it in the main enchants window, unchecking will hide it" ..
			ColorClose)
		print(ORANGE ..
			"This way if you want to hide irrelevant enchants to lower the amount of buttons in the enchants window you can (ie hide minor striking weapon enchant so that when filtering for striking you only see lesser and above)" ..
			ColorClose)
		print(ORANGE ..
			"Reset Msgs button: This will reset all of the Msg text to their originals included with the addon" ..
			ColorClose)
		print(ORANGE ..
			"Sync Recipes button: With the default Enchanting window open, this will allow you to sync the available enchant buttons to your learned recipes (Really handy for season of discovery as available recipes are limited per phase)" ..
			ColorClose)
		print(ORANGE ..
			"It's recommended to start off by doing a recipe sync so that you can see only valid available enchants, and then modifying the remaining checked off recipes to meet your goals and preferences" ..
			ColorClose)
	elseif msg == "credits" then
		ProEnchantersCreditsFrame:Show()
	else
		print(ORANGE .. "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~" .. ColorClose)
		print(ORANGE .. "Help section not recognized" .. ColorClose)
		print(ORANGE .. "Available help sections: main, enchants, trade, settings, credits" .. ColorClose)
	end
end

function ProEnchanters_OnLootEvent(self, event, ...)
	if IsInInstance() == true then
		return
	end
	if event == "CHAT_MSG_LOOT" then
		local text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile, isSubtitle, hideSenderInLetterbox, supressRaidIcons = ...
		if ProEnchantersOptions["CraftingMode"] then
		local playerSelf = PEGetUnitName("player")
			if ProEnchantersOptions["DebugLevel"] == 8 then
				print("Crafting mode is on, comparing " .. playerName2 .. " against " .. playerSelf .. " for loot message")
			end
			if playerName2 == playerSelf then
				if ProEnchantersOptions["DebugLevel"] == 8 then
					print("player self match found, refreshing craftable buttons")
				end
				C_Timer.After(1, function() LoadCraftablesButtons() end)
			end
		end
	end
end

-- Event handler function for chat and TRADES
function ProEnchanters_OnChatEvent(self, event, ...)
	if IsInInstance() == true then
		return
	end
	local cmdFound = false
	if event == "CHAT_MSG_SYSTEM" then
		local text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile, isSubtitle, hideSenderInLetterbox, supressRaidIcons = ...
		if LocalLanguage == nil then
			LocalLanguage = "English"
		end
		local localInvitedText = PEenchantingLocales["PlayerInvitedText"][LocalLanguage]
		local localInvitedTextSpecific = PEenchantingLocales["PlayerInvitedSpecificText"][LocalLanguage]
		local localPlayerJoinsParty = PEenchantingLocales["PlayerJoinsPartyText"][LocalLanguage]
		local localPlayerJoinsRaid = PEenchantingLocales["PlayerJoinsRaidText"][LocalLanguage]
		local localPlayerInGroup = PEenchantingLocales["PlayerAlreadyInGroupText"][LocalLanguage]
		if string.find(text, localInvitedText, 1, true) then
			

				local matchString = string.gsub(localInvitedTextSpecific, "PLAYER", "(.+)")
				local playerName = string.match(text, matchString)
				-- the Auto Invite Msg, or the enchant's own message when they asked through an Enchant Specific Trigger
				local autoInvMsg2 = PEInviteMessageFor(playerName)

				if ProEnchantersCharOptions["WorkWhileClosed"] == true then
					if autoInvMsg2 == "" then
						print("Inviting " .. playerName)
					else
						if ProEnchantersOptions["DelayInviteMsgTime"] > 0 then
							C_Timer.After(ProEnchantersOptions["DelayInviteMsgTime"], function()
								if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
									ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
									AddWhisperCount()
									if GetWhisperCount() > 60 then
										WarnWhisperCounter()
									end
									-- proceed with whisper strings
									local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
									if addonInviteCheck == true and addonInviteType == "invitemessage" then
										SendChatMessage(autoInvMsg2, "WHISPER", nil, playerName)
										UpdateAddonInvited(playerName, "msgsent")
									end
								end
							end)
						else
							if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
								ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
								AddWhisperCount()
								if GetWhisperCount() > 60 then
									WarnWhisperCounter()
								end
								-- proceed with whisper strings
								local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
								if addonInviteCheck == true and addonInviteType == "invitemessage" then
									SendChatMessage(autoInvMsg2, "WHISPER", nil, playerName)
									UpdateAddonInvited(playerName, "msgsent")
								end
							end
						end
					end
				elseif playerName and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
					if autoInvMsg2 == "" then
						print("Inviting " .. playerName)
					else
						if ProEnchantersOptions["DelayInviteMsgTime"] > 0 then
							C_Timer.After(ProEnchantersOptions["DelayInviteMsgTime"], function()
								if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
									ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
									AddWhisperCount()
									if GetWhisperCount() > 60 then
										WarnWhisperCounter()
									end
									-- proceed with whisper strings
									local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
									if addonInviteCheck == true and addonInviteType == "invitemessage" then
										SendChatMessage(autoInvMsg2, "WHISPER", nil, playerName)
										UpdateAddonInvited(playerName, "msgsent")
									end
								end
							end)
						else
							if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
								ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
								AddWhisperCount()
								if GetWhisperCount() > 60 then
									WarnWhisperCounter()
								end

								-- proceed with whisper strings
								local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
								if addonInviteCheck == true and addonInviteType == "invitemessage" then
									SendChatMessage(autoInvMsg2, "WHISPER", nil, playerName)
									UpdateAddonInvited(playerName, "msgsent")
								end
							end
						end
					end
				end
			--end
		elseif string.find(text, localPlayerJoinsParty, 1, true) then

			if GroupLeaderCheck() == false then
				return
			end
			
			local matchString = ""
			if LocalLanguage == "Korean" or LocalLanguage == "Taiwanese" or LocalLanguage == "Chinese" then
				matchString = "(.+)" .. localPlayerJoinsParty
			else
				matchString = "(.+) " .. localPlayerJoinsParty
			end
			local playerName = string.match(text, matchString)
			-- Create Msg Logging for player if doesn't exist
			local name = string.lower(playerName)
			PECheckIfMsgShouldLog(name, "groupjoin")

			if ProEnchantersCharOptions["WorkWhileClosed"] == true then
				PESetPlayerRaidIcon(PESetRaidIcon)
				if ProEnchantersOptions["EnablePartyJoinSound"] == true then
					PESound(ProEnchantersOptions["PartyJoinSound"])
				end
				if ProEnchantersOptions["DelayWorkOrder"] == true then --and NonAddonInvite == true then
					WorkOrderPopup(playerName)
				elseif ProEnchantersOptions["WelcomeMsg"] then
					local WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
					local capPlayerName = CapFirstLetter(playerName)
					local FullWelcomeMsg = string.gsub(WelcomeMsg, "CUSTOMER", capPlayerName)
					if FullWelcomeMsg == "" then
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty (wwc no welcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					elseif ProEnchantersOptions["WhisperWelcomeMsg"] == true then
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							--NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
								RemoveFromAddonInvited(capPlayerName)
							end
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty (wwc whisperwelcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					else
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
								RemoveFromAddonInvited(capPlayerName)
							end
						else
							SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty (wwc)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					end
				else
					local capPlayerName = CapFirstLetter(playerName)
					SendChatMessage(
						"Hello there " .. capPlayerName .. " o/, feel free to trade when ready!",
						IsInRaid() and "RAID" or "PARTY")
					local playerName = string.lower(playerName)
					if ProEnchantersOptions["DebugLevel"] == 50 then
						-- line to add to table
						local debugline = "LocalPlayerJoinsParty (wwc)"
						if playerName then
							debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
						else
							debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
						end
						-- Add to table
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end
					CreateCusWorkOrder(playerName)
				end
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local playerName = string.lower(playerName)
					playerName = CapFirstLetter(playerName)
					ProEnchantersCustomerNameEditBox:SetText(playerName)
				end
			elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
				PESetPlayerRaidIcon(PESetRaidIcon)
				if ProEnchantersOptions["EnablePartyJoinSound"] == true then
					PESound(ProEnchantersOptions["PartyJoinSound"])
				end
				if ProEnchantersOptions["DelayWorkOrder"] == true then-- and NonAddonInvite == true then
					WorkOrderPopup(playerName)
				elseif ProEnchantersOptions["WelcomeMsg"] then
					local WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
					local capPlayerName = CapFirstLetter(playerName)
					local FullWelcomeMsg = string.gsub(WelcomeMsg, "CUSTOMER", capPlayerName)
					if FullWelcomeMsg == "" then
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty (blank welcome msg)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					elseif ProEnchantersOptions["WhisperWelcomeMsg"] == true then
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then-- and NonAddonInvite == true then
							-- NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
								RemoveFromAddonInvited(capPlayerName)
							end
						else
							SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty (whisper welcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					else
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
								RemoveFromAddonInvited(capPlayerName)
							end
						else
							SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsParty"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					end
				else
					local capPlayerName = CapFirstLetter(playerName)
					SendChatMessage(
						"Hello there " .. capPlayerName .. " o/, feel free to trade when ready!",
						IsInRaid() and "RAID" or "PARTY")
					local playerName = string.lower(playerName)
					if ProEnchantersOptions["DebugLevel"] == 50 then
						-- line to add to table
						local debugline = "LocalPlayerJoinsParty"
						if playerName then
							debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
						else
							debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
						end
						-- Add to table
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end
					CreateCusWorkOrder(playerName)
				end
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local playerName = string.lower(playerName)
					playerName = CapFirstLetter(playerName)
					ProEnchantersCustomerNameEditBox:SetText(playerName)
				end
			end
			--NonAddonInvite = false
		elseif string.find(text, localPlayerJoinsRaid, 1, true) then
			if GroupLeaderCheck() == false then
				return
			end

			local matchString = ""
			if LocalLanguage == "Korean" or LocalLanguage == "Taiwanese" or LocalLanguage == "Chinese" then
				matchString = "(.+)" .. localPlayerJoinsRaid
			else
				matchString = "(.+) " .. localPlayerJoinsRaid
			end
			local playerName = string.match(text, matchString)
			-- Create Msg Logging for player if doesn't exist
			local name = string.lower(playerName)
			PECheckIfMsgShouldLog(name, "groupjoin")

			if ProEnchantersCharOptions["WorkWhileClosed"] == true then
				PESetPlayerRaidIcon(PESetRaidIcon)
				if ProEnchantersOptions["EnablePartyJoinSound"] == true then
					PESound(ProEnchantersOptions["PartyJoinSound"])
				end
				if ProEnchantersOptions["DelayWorkOrder"] == true then --and NonAddonInvite == true then
					WorkOrderPopup(playerName)
				elseif ProEnchantersOptions["WelcomeMsg"] then
					local WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
					local capPlayerName = CapFirstLetter(playerName)
					local FullWelcomeMsg = string.gsub(WelcomeMsg, "CUSTOMER", capPlayerName)
					if FullWelcomeMsg == "" then
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid (wwc no welcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					elseif ProEnchantersOptions["WhisperWelcomeMsg"] == true then
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							--NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
								RemoveFromAddonInvited(capPlayerName)
							end
						else
							SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid (wwc whisperwelcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					else
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then -- and NonAddonInvite == true then
							--NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
								RemoveFromAddonInvited(capPlayerName)
							end
						else
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid (wwc)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					end
				else
					local capPlayerName = CapFirstLetter(playerName)
					SendChatMessage(
						"Hello there " .. capPlayerName .. " o/, feel free to trade when ready!",
						IsInRaid() and "RAID" or "PARTY")
					local playerName = string.lower(playerName)
					if ProEnchantersOptions["DebugLevel"] == 50 then
						-- line to add to table
						local debugline = "LocalPlayerJoinsRaid (wwc)"
						if playerName then
							debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
						else
							debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
						end
						-- Add to table
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end
					CreateCusWorkOrder(playerName)
				end
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local playerName = string.lower(playerName)
					playerName = CapFirstLetter(playerName)
					ProEnchantersCustomerNameEditBox:SetText(playerName)
				end
			elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
				PESetPlayerRaidIcon(PESetRaidIcon)
				if ProEnchantersOptions["EnablePartyJoinSound"] == true then
					PESound(ProEnchantersOptions["PartyJoinSound"])
				end
				if ProEnchantersOptions["DelayWorkOrder"] == true then --and NonAddonInvite == true then
					WorkOrderPopup(playerName)
				elseif ProEnchantersOptions["WelcomeMsg"] then
					local WelcomeMsg = ProEnchantersOptions["WelcomeMsg"]
					local capPlayerName = CapFirstLetter(playerName)
					local FullWelcomeMsg = string.gsub(WelcomeMsg, "CUSTOMER", capPlayerName)
					if FullWelcomeMsg == "" then
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid (no welcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					elseif ProEnchantersOptions["WhisperWelcomeMsg"] == true then
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							--NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
								RemoveFromAddonInvited(capPlayerName)
							end
						else
							SendChatMessage(FullWelcomeMsg, "WHISPER", nil, playerName)
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid (whisperwelcome)"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					else
						if ProEnchantersOptions["NoWelcomeManualInvites"] == true then --and NonAddonInvite == true then
							--NonAddonInvite = false
							if CheckIfAddonInvited(capPlayerName) == true then
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
								RemoveFromAddonInvited(capPlayerName)
							end
						else
								SendChatMessage(FullWelcomeMsg, IsInRaid() and "RAID" or "PARTY")
						end
						local playerName = string.lower(playerName)
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "LocalPlayerJoinsRaid"
							if playerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(playerName)
					end
				else
					local capPlayerName = CapFirstLetter(playerName)
					SendChatMessage(
						"Hello there " .. capPlayerName .. " o/, feel free to trade when ready!",
						IsInRaid() and "RAID" or "PARTY")
					local playerName = string.lower(playerName)
					if ProEnchantersOptions["DebugLevel"] == 50 then
						-- line to add to table
						local debugline = "LocalPlayerJoinsRaid"
						if playerName then
							debugline = debugline .. " CreateCusWorkOrder for : " .. playerName
						else
							debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
						end
						-- Add to table
						table.insert(ProEnchantersTables["DebugResult"], debugline)
					end
					CreateCusWorkOrder(playerName)
				end
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local playerName = string.lower(playerName)
					playerName = CapFirstLetter(playerName)
					ProEnchantersCustomerNameEditBox:SetText(playerName)
				end
			end
			--NonAddonInvite = false
		elseif string.find(text, localPlayerInGroup, 1, true) then
			--if AddonInvite == false then -- Not sure if this is still needed with the new NoWelcomeManualInvites setting
			--	NonAddonInvite = true
			--end
			--if AddonInvite == true then
				--AddonInvite = false
				if ProEnchantersOptions["DebugLevel"] == 50 then
					print("Player already in a group - test 1")
					print("localPlayerInGroup text to check: " .. localPlayerInGroup)
					print("Comparing to text: " .. text)
				end

				local matchString = ""
				if LocalLanguage == "Korean" or LocalLanguage == "Taiwanese" or LocalLanguage == "Chinese" then
					matchString = "(.+)" .. localPlayerInGroup
				else
					matchString = "(.+) " .. localPlayerInGroup
				end

				local playerName = string.match(text, matchString)
				if ProEnchantersOptions["DebugLevel"] == 50 then
					print("playerName listed as: " .. playerName)
				end
				playerName = PELastInvited
				-- asked through an Enchant Specific Trigger: their enchant's message, otherwise the Failed Invite Msg
				local FailInvMsg2
				if PEGetSpecificPending(playerName) then
					FailInvMsg2 = PEInviteMessageFor(playerName)
				else
					FailInvMsg2 = string.gsub(ProEnchantersOptions["FailInvMsg"] or "", "CUSTOMER", playerName)
				end

				if ProEnchantersCharOptions["WorkWhileClosed"] == true then
					if FailInvMsg2 == "" then
						print("Invite failed for " .. playerName)
					else
						if ProEnchantersOptions["DelayInviteMsgTime"] > 0 then
							C_Timer.After(ProEnchantersOptions["DelayInviteMsgTime"], function()
								if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
									ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
									AddWhisperCount()
									if GetWhisperCount() > 60 then
										WarnWhisperCounter()
									end
									-- proceed with whisper strings
									local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
									if addonInviteCheck == true and addonInviteType == "invitemessage" then
										SendChatMessage(FailInvMsg2, "WHISPER", nil, playerName)
										UpdateAddonInvited(playerName, "msgsent")
									end
									
								end
							end)
						else
							if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
								ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
								AddWhisperCount()
								if GetWhisperCount() > 60 then
									WarnWhisperCounter()
								end
								-- proceed with whisper strings

								local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
								if addonInviteCheck == true and addonInviteType == "invitemessage" then
									SendChatMessage(FailInvMsg2, "WHISPER", nil, playerName)
									UpdateAddonInvited(playerName, "msgsent")
								end
							end
						end
					end
				elseif playerName and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
					if FailInvMsg2 == "" then
						if ProEnchantersOptions["DebugLevel"] == 50 then
							print("Player: " .. playerName .. " already in a group - test 1")
						end
						print("Invite failed for " .. playerName)
					else
						if ProEnchantersOptions["DelayInviteMsgTime"] > 0 then
							C_Timer.After(ProEnchantersOptions["DelayInviteMsgTime"], function()
								if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
									ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
									AddWhisperCount()
									if GetWhisperCount() > 60 then
										WarnWhisperCounter()
									end
									-- proceed with whisper strings
									local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
									if addonInviteCheck == true and addonInviteType == "invitemessage" then
										SendChatMessage(FailInvMsg2, "WHISPER", nil, playerName)
										UpdateAddonInvited(playerName, "msgsent")
									end
								end
							end)
						else
							if ProEnchantersOptions["DebugLevel"] == 50 then
								print("test 2")
							end
								if ProEnchantersOptions["DebugLevel"] == 50 then
									print("Recently whispered?: " .. tostring(CheckRecentlyWhispered(playerName)))
								end
							if CheckRecentlyWhispered(playerName) ~= true then -- proceed with sending message
								if ProEnchantersOptions["DebugLevel"] == 50 then
									print("test 3")
								end
								ProEnchantersOptions["recentwhispers"][playerName]=GetTime()
								AddWhisperCount()
								if ProEnchantersOptions["DebugLevel"] == 50 then
									print("Get whisper count: " .. tostring(GetWhisperCount()))
								end
								if GetWhisperCount() > 60 then
									WarnWhisperCounter()
								end
								-- proceed with whisper strings
								local addonInviteCheck, addonInviteType = CheckIfAddonInvited(playerName)
								if ProEnchantersOptions["DebugLevel"] == 50 then
									print("test 4")
									print("Invite Check: " .. tostring(addonInviteCheck))
									print("Invite Type: " .. tostring(addonInviteType))
								end
								if addonInviteCheck == true and addonInviteType == "invitemessage" then
									if ProEnchantersOptions["DebugLevel"] == 50 then
										print("test 5")
									end
									SendChatMessage(FailInvMsg2, "WHISPER", nil, playerName)
									UpdateAddonInvited(playerName, "msgsent")
								end
							end
						end
					end
				end
			--end
		end
	elseif event == "CHAT_MSG_SAY" or event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_YELL" then
		
		-- Check for matching Emote
		local msg, author2, language, channelNameWithNumber, target, flags, unknown, channelNumber, channelName = ...
		local msg2 = string.lower(msg)
		local city = GetZoneText()
		local author = string.gsub(author2, "%-.*", "")
		local author3 = string.lower(author)
		local finalcheck = false
		local filtercheck = ""
		local printout = ""
		local tfound = ""
		local breakloop = false
		if LocalLanguage == nil then
			LocalLanguage = "English"
		end
		local localGeneralChannel = PEenchantingLocales["GeneralChannelName"][LocalLanguage]
		local localLFGChannel = PEenchantingLocales["LFGChannelName"][LocalLanguage]
		local localTradeChannel = PEenchantingLocales["TradeChannelName"][LocalLanguage]
		local localDefenseChannel = PEenchantingLocales["DefenseChannelName"][LocalLanguage]
		local localWorldChannel = PEenchantingLocales["WorldChannelName"][LocalLanguage]
		local localServicesChannel = PEenchantingLocales["ServicesChannelName"][LocalLanguage]
		local channelCheck = "General - " .. city
		local defenseCheck = "LocalDefense - " .. city
		local guildrecruitCheck = "GuildRecruitment - City"

		-- Add check if msg should get logged such as if player was invited or work order exists
		-- if ProEnchantersMsgLogHistory["loggedPlayers"] maybe
		if channelName == "" or channelName == nil then
			if event == "CHAT_MSG_SAY" then
				local msgtype ="say"
				local checktolog = PECheckIfMsgShouldLog(author3, "sayyell")
				if checktolog then
					PELogMsg(author3, msg, msgtype)
				end
				if ProEnchantersOptions["DebugLevel"] == 69 then
					PELogMsg(author3, msg, msgtype)
					--print("Adding say message")
				end
			elseif event == "CHAT_MSG_YELL" then
				local msgtype ="yell"
				local checktolog = PECheckIfMsgShouldLog(author3, "sayyell")
				if checktolog then
					--print("Adding yell message")
					PELogMsg(author3, msg, msgtype)
				end
				if ProEnchantersOptions["DebugLevel"] == 69 then
					PELogMsg(author3, msg, msgtype)
				end
			end
		end

		if ProEnchantersOptions["DebugLevel"] == 99 then
			print("channelName/channelNumber/channelNameWithNumber from " ..
				author2 .. ": " .. channelName .. "/" .. channelNumber .. "/" .. channelNameWithNumber)
		end

		if ProEnchantersOptions.AllChannels["TradeChannel"] == true and string.find(channelName, localTradeChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["LFGChannel"] == true and string.find(channelName, localLFGChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["World"] == true and string.find(channelName, localWorldChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["Services"] == true and string.find(channelName, localServicesChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["LocalDefense"] == true and string.find(channelName, localDefenseChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["LocalCity"] == true and string.find(channelName, localGeneralChannel, 1, true) then
			local msgtype = "invitemessage"
			filtercheck, printout = PEfilterCheck(msg, author2)

			if ProEnchantersOptions["DebugLevel"] == 69 then
				PELogMsg(author3, msg, msgtype)
				print("Adding local city message")
			end

			if filtercheck == "nofilter" then
				for _, tword in ipairs(PEGetTriggerWordList()) do

					if breakloop == true then
						break
					end

					finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

					if finalcheck == "passed" then

						msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
					
						if ProEnchantersCharOptions["PauseInvites"] == true then
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("Pause invites enabled, ending loop")
							end
							return
						end

						PEPotentialCustomerInvite(author3, author2, msg, msgtype)

						break
					end
				end
			end

			-- Debug Printing
			if ProEnchantersOptions["DebugLevel"] == 1 then
				if finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 2 then
				if filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				elseif finalcheck == "passed" then
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end
			if ProEnchantersOptions["DebugLevel"] == 3 then
				if finalcheck == "notrigger" then
					print("No successful triggers found" .. " - " .. channelName)
				elseif filtercheck == "senderfound" then
					print(printout .. " - " .. channelName)
				elseif filtercheck == "filterfound" then
					print(printout .. " - " .. channelName)
				else
					print(tfound .. "\n" .. printout .. " - " .. channelName)
				end
			end

		elseif ProEnchantersOptions.AllChannels["SayYell"] == true then
			if channelName == "" or channelName == nil then

				local msgtype = "invitemessage"
				filtercheck, printout = PEfilterCheck(msg, author2)

				if filtercheck == "nofilter" then
					for _, tword in ipairs(PEGetTriggerWordList()) do
	
						if breakloop == true then
							break
						end
	
						finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)
	
						if finalcheck == "passed" then
	
							msg2 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
						
							if ProEnchantersCharOptions["PauseInvites"] == true then
								if ProEnchantersOptions["DebugLevel"] == 88 then
									print("Pause invites enabled, ending loop")
								end
								return
							end
	
							PEPotentialCustomerInvite(author3, author2, msg, msgtype)
	
							break
						end
					end
				end
	
				-- Debug Printing
				if ProEnchantersOptions["DebugLevel"] == 1 then
					if finalcheck == "passed" then
						print(tfound .. "\n" .. printout .. " - " .. channelName)
					end
				end
				if ProEnchantersOptions["DebugLevel"] == 2 then
					if filtercheck == "senderfound" then
						print(printout .. " - " .. channelName)
					elseif filtercheck == "filterfound" then
						print(printout .. " - " .. channelName)
					elseif finalcheck == "passed" then
						print(tfound .. "\n" .. printout .. " - " .. channelName)
					end
				end
				if ProEnchantersOptions["DebugLevel"] == 3 then
					if finalcheck == "notrigger" then
						print("No successful triggers found" .. " - " .. channelName)
					elseif filtercheck == "senderfound" then
						print(printout .. " - " .. channelName)
					elseif filtercheck == "filterfound" then
						print(printout .. " - " .. channelName)
					else
						print(tfound .. "\n" .. printout .. " - " .. channelName)
					end
				end
			end
		end
	elseif event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_GUILD" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
		local msg, author2 = ...
		local msgLower = string.lower(msg)
		local author = string.gsub(author2, "%-.*", "")
		local author3 = string.lower(author)
		cmdFound = false
		local startPos, endPos = string.find(msg, "!")
		local enchantKey = ""
		local languageId = ""

		-- Add to message logs
		if event == "CHAT_MSG_PARTY" then
			local msgtype ="party"
			PELogMsg(author3, msg, msgtype)
		elseif event == "CHAT_MSG_RAID" then
			local msgtype ="raid"
			PELogMsg(author3, msg, msgtype)
		elseif event == "CHAT_MSG_PARTY_LEADER" then
			local msgtype ="party"
			PELogMsg(author3, msg, msgtype)
		elseif event == "CHAT_MSG_RAID_LEADER" then
			local msgtype ="raid"
			PELogMsg(author3, msg, msgtype)
		end

		if string.find(msg, "!", 1, true) then
			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("Possible !command found from " .. author2 .. ": ! found within " .. msg)
			end

			if startPos then
				if ProEnchantersOptions["DebugLevel"] == 99 then
					print("startPos listed as: " .. tostring(startPos))
				end
				if startPos == 1 or string.sub(msg, startPos - 1, startPos - 1) == " " then
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("found at start of message, setting cmdFound to true")
					end
					cmdFound = true
				else
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("! is not at the start of the sentence, ignoring")
					end
				end
			end
		end
		local customcmdFound = 0
		if cmdFound == true then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!commands currently disabled, ending checks")
				end
				return
			end
			customcmdFound = 1
			for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
				for cmd, rmsg in pairs(v) do
					local cmd = string.lower(cmd)
					local wmsg = tostring(rmsg)
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("comparing: " .. msgLower .. " to " .. cmd)
					end
					if tostring(msgLower) == tostring(cmd) then
						if ProEnchantersOptions["DebugLevel"] == 88 then
							print("Found matching !command")
						end
						for itemID, _ in string.gmatch(wmsg, "%[(%d+)%]") do
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("itemID returned as " .. itemID)
							end
							local newitemLink = select(2, C_Item.GetItemInfo(itemID))
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print(newitemLink)
							end
							-- Escape the square brackets in the replacement pattern
							wmsg = string.gsub(wmsg, "%[" .. itemID .. "%]", newitemLink)
						end
						if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
							SendChatMessage(wmsg, IsInRaid() and "RAID" or "PARTY")
							customcmdFound = 2
							return
						elseif event == "CHAT_MSG_GUILD" then
							SendChatMessage(wmsg, "GUILD")
							customcmdFound = 2
							return
						end
					end
				end
			end
		end

		if ProEnchantersOptions["DebugLevel"] == 88 then
			print("No matching command found, continuing to possible enchant lookup")
		end

		if customcmdFound == 1 then
			enchantKey, languageId = findEnchantByKeyAndLanguage(msg)
		end

		if cmdFound == true and customcmdFound == 1 then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!commands currently disabled, ending checks")
				end
				return
			end
			if enchantKey then
				--enchantKey, languageId
				if ProEnchantersCharOptions.filters[enchantKey] == true then
					local enchName, enchStats = GetEnchantName(enchantKey, languageId)
					local matsReq = ProEnchants_GetReagentList(enchantKey)
					local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
					if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
						customcmdFound = 2
						return
					elseif event == "CHAT_MSG_GUILD" then
						SendChatMessage(msgReq, "GUILD")
						customcmdFound = 2
						return
					end
				elseif ProEnchantersCharOptions.filters[enchantKey] == false then
					local enchName, enchStats = GetEnchantName(enchantKey)
					local enchNameLocalized, _ = GetEnchantName(enchantKey)
					local enchType = string.match(enchName, "%-%s*(.+)")
					local enchTypeSpecific = string.match(enchType, ".+%s(%w+)$")
					local enchSlot = string.match(enchName, "^Enchant%s+([%w%s-]-)%s-%s")
					local recommendations = {} -- Use a table to store unique recommendations

					for k, v in pairs(EnchantsName) do
						if string.find(v, enchSlot, 1, true) then
							if string.find(v, enchTypeSpecific, 1, true) then
								local eName, eStats = GetEnchantName(k)
								local enchKey = k
								local eType = string.match(eName, "%-%s*(.+)")
								local recommendation = eType ..
									eStats -- Create a unique identifier for the recommendation
								if not recommendations[k] and ProEnchantersCharOptions.filters[k] == true then
									-- Only add if not already in the table and filter is true
									recommendations[k] = eStats
								end
							end
						end
					end

					local sortableRecommendations = {}
					for rec, k in pairs(recommendations) do
						local numPart = tonumber(k:match("(%d+)"))
						if numPart then
							table.insert(sortableRecommendations, { key = numPart, rec = rec })
						end
					end

					-- Sort the table based on the numerical part of the enchKey
					table.sort(sortableRecommendations, function(a, b) return a.key > b.key end)

					-- Now, build your enchRecommends string in sorted order
					local enchRecommends = ""
					for _, t in ipairs(sortableRecommendations) do
						local enchKey = t
							.rec                                      -- This should be t.rec based on your table structure
						local numPart = t
							.key                                      -- This is not directly used below but corrected for clarity
						local enchName, enchStats = GetEnchantName(enchKey, languageId) -- Assuming GetEnchantName function uses enchKey correctly
						if enchRecommends == "" then
							enchRecommends = enchName .. enchStats
						else
							enchRecommends = enchRecommends .. ", " .. enchName .. enchStats
						end
					end

					if enchRecommends ~= "" then
						local msgReq = enchNameLocalized ..
							enchStats .. " not available, here's some similar enchants for " .. enchSlot .. "'s:"
						local msgRecs = enchRecommends
						if string.len(msgRecs) <= 255 then
							if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
								SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs, IsInRaid() and "RAID" or "PARTY")
								customcmdFound = 2
								return
							elseif event == "CHAT_MSG_GUILD" then
								SendChatMessage(msgReq, "GUILD")
								SendChatMessage(msgRecs, "GUILD")
								customcmdFound = 2
								return
							end
						elseif string.len(msgRecs) >= 256 and string.len(msgRecs) <= 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
								SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs1, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs2, IsInRaid() and "RAID" or "PARTY")
								customcmdFound = 2
								return
							elseif event == "CHAT_MSG_GUILD" then
								SendChatMessage(msgReq, "GUILD")
								SendChatMessage(msgRecs1, "GUILD")
								SendChatMessage(msgRecs2, "GUILD")
								customcmdFound = 2
								return
							end
						elseif string.len(msgRecs) > 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							local msgRecs3 = string.sub(msgRecs, 511, 765)
							if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
								SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs1, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs2, IsInRaid() and "RAID" or "PARTY")
								SendChatMessage(msgRecs3, IsInRaid() and "RAID" or "PARTY")
								customcmdFound = 2
								return
							elseif event == "CHAT_MSG_GUILD" then
								SendChatMessage(msgReq, "GUILD")
								SendChatMessage(msgRecs1, "GUILD")
								SendChatMessage(msgRecs2, "GUILD")
								SendChatMessage(msgRecs3, "GUILD")
								customcmdFound = 2
								return
							end
						end
					else
						local msgReq = enchNameLocalized ..
							enchStats ..
							" not available and I couldn't find anything similar, would you like something else?"
						if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
							SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
							customcmdFound = 2
							return
						elseif event == "CHAT_MSG_GUILD" then
							SendChatMessage(msgReq, "GUILD")
							customcmdFound = 2
							return
						end
					end
				else
					local msgReq =
					"No Enchant with that name found, please make sure you're using the specific enchant name such as !enchant chest - lesser stats"
					if event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" then
						SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
						customcmdFound = 2
						return
					elseif event == "CHAT_MSG_GUILD" then
						SendChatMessage(msgReq, "GUILD")
						customcmdFound = 2
						return
					end
				end
				cmdFound = true
				return
			end
			cmdFound = false
			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("cmdFound is false, end of check")
			end
		end
	elseif event == "CHAT_MSG_WHISPER" then
		local msg, author2 = ...
		local msgLower = string.lower(msg)
		local msg2 = "Whispered: " .. msgLower
		local author = string.gsub(author2, "%-.*", "")
		local author3 = string.lower(author)
		cmdFound = false
		local startPos, endPos = string.find(msg, "!")
		local isPartyFull = MaxPartySizeCheck()
		local enchantKey = ""
		local languageId = ""

		-- add to msg log
		PELogMsg(author3, msg, "whisper")


		if ProEnchantersOptions["DebugLevel"] == 88 then
			print("Whisper received")
		end
		if string.find(msg, "!", 1, true) then
			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("Possible whisper command found from " .. author2 .. ": ! found within " .. msg)
			end

			if startPos then
				if ProEnchantersOptions["DebugLevel"] == 99 then
					print("startPos listed as: " .. tostring(startPos))
				end
				if startPos == 1 or string.sub(msg, startPos - 1, startPos - 1) == " " then
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("found at start of message, setting cmdFound to true")
					end
					cmdFound = true
				else
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("! is not at the start of the sentence, ignoring")
					end
				end
			end
		end
		local customcmdFound = 0
		if cmdFound == true then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!whisper commands currently disabled, ending checks")
				end
				return
			end
			customcmdFound = 1
			for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
				for cmd, rmsg in pairs(v) do
					local cmd = string.lower(cmd)
					local wmsg = tostring(rmsg)
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("comparing: " .. msgLower .. " to " .. cmd)
					end
					if tostring(msgLower) == tostring(cmd) then
						if ProEnchantersOptions["DebugLevel"] == 88 then
							print("Found matching !command")
						end
						for itemID, _ in string.gmatch(wmsg, "%[(%d+)%]") do
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("itemID returned as " .. itemID)
							end
							local newitemLink = select(2, C_Item.GetItemInfo(itemID))
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print(newitemLink)
							end
							-- Escape the square brackets in the replacement pattern
							wmsg = string.gsub(wmsg, "%[" .. itemID .. "%]", newitemLink)
						end
						SendChatMessage(wmsg, "WHISPER", nil, author2)
						customcmdFound = 2
						return
					end
				end
			end
		end

		if ProEnchantersOptions["DebugLevel"] == 88 then
			print("No matching command found, continuing to possible enchant lookup")
		end

		if customcmdFound == 1 then
			enchantKey, languageId = findEnchantByKeyAndLanguage(msg)
		end

		if cmdFound == true and customcmdFound == 1 then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!whisper commands currently disabled, ending checks")
				end
				return
			end
			if enchantKey then
				--enchantKey, languageId
				if ProEnchantersCharOptions.filters[enchantKey] == true then
					local enchName, enchStats = GetEnchantName(enchantKey, languageId)
					local matsReq = ProEnchants_GetReagentList(enchantKey)
					local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
					SendChatMessage(msgReq, "WHISPER", nil, author2)
					return
				elseif ProEnchantersCharOptions.filters[enchantKey] == false then
					local enchName, enchStats = GetEnchantName(enchantKey)
					local enchNameLocalized, _ = GetEnchantName(enchantKey)
					local enchType = string.match(enchName, "%-%s*(.+)")
					local enchTypeSpecific = string.match(enchType, ".+%s(%w+)$")
					local enchSlot = string.match(enchName, "^Enchant%s+([%w%s-]-)%s-%s")
					local recommendations = {} -- Use a table to store unique recommendations

					for k, v in pairs(EnchantsName) do
						if string.find(v, enchSlot, 1, true) then
							if string.find(v, enchTypeSpecific, 1, true) then
								local eName, eStats = GetEnchantName(k)
								local enchKey = k
								local eType = string.match(eName, "%-%s*(.+)")
								local recommendation = eType ..
									eStats -- Create a unique identifier for the recommendation
								if not recommendations[k] and ProEnchantersCharOptions.filters[k] == true then
									-- Only add if not already in the table and filter is true
									recommendations[k] = eStats
								end
							end
						end
					end

					local sortableRecommendations = {}
					for rec, k in pairs(recommendations) do
						local numPart = tonumber(k:match("(%d+)"))
						if numPart then
							table.insert(sortableRecommendations, { key = numPart, rec = rec })
						end
					end

					-- Sort the table based on the numerical part of the enchKey
					table.sort(sortableRecommendations, function(a, b) return a.key > b.key end)

					-- Now, build your enchRecommends string in sorted order
					local enchRecommends = ""
					for _, t in ipairs(sortableRecommendations) do
						local enchKey = t
							.rec                                      -- This should be t.rec based on your table structure
						local numPart = t
							.key                                      -- This is not directly used below but corrected for clarity
						local enchName, enchStats = GetEnchantName(enchKey, languageId) -- Assuming GetEnchantName function uses enchKey correctly
						if enchRecommends == "" then
							enchRecommends = enchName .. enchStats
						else
							enchRecommends = enchRecommends .. ", " .. enchName .. enchStats
						end
					end

					if enchRecommends ~= "" then
						local msgReq = enchNameLocalized ..
							enchStats .. " not available, here's some similar enchants for " .. enchSlot .. "'s:"
						local msgRecs = enchRecommends
						if string.len(msgRecs) <= 255 then
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs, "WHISPER", nil, author2)
						elseif string.len(msgRecs) >= 256 and string.len(msgRecs) <= 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs1, "WHISPER", nil, author2)
							SendChatMessage(msgRecs2, "WHISPER", nil, author2)
						elseif string.len(msgRecs) > 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							local msgRecs3 = string.sub(msgRecs, 511, 765)
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs1, "WHISPER", nil, author2)
							SendChatMessage(msgRecs2, "WHISPER", nil, author2)
							SendChatMessage(msgRecs3, "WHISPER", nil, author2)
						end
					else
						local msgReq = enchNameLocalized ..
							enchStats ..
							" not available and I couldn't find anything similar, would you like something else?"
						SendChatMessage(msgReq, "WHISPER", nil, author2)
					end
				else
					local msgReq =
					"No Enchant with that name found, please make sure you're using the specific enchant name such as !enchant chest - lesser stats"
					SendChatMessage(msgReq, "WHISPER", nil, author2)
				end
				cmdFound = true
				return
			end
			cmdFound = false

			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("cmdFound is false, end of check")
			end
		end

		if cmdFound == false then
			-- If pauseinvites is on, do not check for an invite word
			if ProEnchantersCharOptions["PauseInvites"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("Pause invites enabled, ending loop")
				end
				return
			end

			-- Ignored Players never get invited by whispering an invite word
			if PEIsIgnoredPlayer(author2) then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print(tostring(author2) .. " is on the Ignored Players list, no whisper invite")
				end
				return
			end

			for _, tword in pairs(ProEnchantersOptions.invwords) do
				local check1 = false
				local check2 = false
				-- the invite word has to start a word in the whisper ("need invite" yes, "binv" or "!inv" no)
				if PEInviteWordMatches(msgLower, tword) then
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print(tword .. " found in msg: " .. msgLower)
					end
					check1 = true
				end

				if check1 == true then -- and check2 == true then
					local playerName = author3
					local AutoInviteFlag = ProEnchantersCharOptions["AutoInvite"]
					local invtype = "whisperinvite"
					if ProEnchantersCharOptions["WorkWhileClosed"] == true then
						--if AutoInviteFlag == true then
						-- AddonInvite = true
						InviteUnitPEAddon(author2, invtype)
						--PEPlayerInvited[playerName] = msg
						--PlaySound(SOUNDKIT.MAP_PING)
						--elseif AutoInviteFlag == false then
						--	StaticPopup_Show("INVITE_PLAYER_POPUP", playerName, msg).data = {playerName, msg, author2}
						--end
					elseif playerName and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
						--if AutoInviteFlag == true then
						-- AddonInvite = true
						InviteUnitPEAddon(author2, invtype)
						--PlaySound(SOUNDKIT.MAP_PING)
						--PEPlayerInvited[playerName] = msg
						--elseif AutoInviteFlag == false then
						--	StaticPopup_Show("INVITE_PLAYER_POPUP", playerName, msg).data = {playerName, msg, author2}
						--end
					end

					return
				end
			end
		end
	elseif event == "CHAT_MSG_WHISPER_INFORM" then
		local msg, author2 = ...
		local msgLower = string.lower(msg)
		local msg2 = "Whispered: " .. msgLower
		local author = string.gsub(author2, "%-.*", "")
		local author3 = string.lower(author)
		cmdFound = false
		local startPos, endPos = string.find(msg, "!")
		local isPartyFull = MaxPartySizeCheck()
		local enchantKey = ""
		local languageId = ""
		if ProEnchantersOptions["DebugLevel"] == 88 then
			print("Whisper received")
		end
		if string.find(msg, "!", 1, true) then
			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("Possible whisper command found from " .. author2 .. ": ! found within " .. msg)
			end

			if startPos then
				if ProEnchantersOptions["DebugLevel"] == 99 then
					print("startPos listed as: " .. tostring(startPos))
				end
				if startPos == 1 or string.sub(msg, startPos - 1, startPos - 1) == " " then
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("found at start of message, setting cmdFound to true")
					end
					cmdFound = true
				else
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("! is not at the start of the sentence, ignoring")
					end
				end
			end
		end
		local customcmdFound = 0
		if cmdFound == true then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!whisper commands currently disabled, ending checks")
				end
				return
			end
			customcmdFound = 1
			for i, v in ipairs(ProEnchantersOptions.whispertriggers) do
				for cmd, rmsg in pairs(v) do
					local cmd = string.lower(cmd)
					local wmsg = tostring(rmsg)
					if ProEnchantersOptions["DebugLevel"] == 88 then
						print("comparing: " .. msgLower .. " to " .. cmd)
					end
					if tostring(msgLower) == tostring(cmd) then
						if ProEnchantersOptions["DebugLevel"] == 88 then
							print("Found matching !command")
						end
						for itemID, _ in string.gmatch(wmsg, "%[(%d+)%]") do
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print("itemID returned as " .. itemID)
							end
							local newitemLink = select(2, C_Item.GetItemInfo(itemID))
							if ProEnchantersOptions["DebugLevel"] == 88 then
								print(newitemLink)
							end
							-- Escape the square brackets in the replacement pattern
							wmsg = string.gsub(wmsg, "%[" .. itemID .. "%]", newitemLink)
						end
						SendChatMessage(wmsg, "WHISPER", nil, author2)
						customcmdFound = 2
						return
					end
				end
			end
		end

		if ProEnchantersOptions["DebugLevel"] == 88 then
			print("No matching command found, continuing to possible enchant lookup")
		end

		if customcmdFound == 1 then
			enchantKey, languageId = findEnchantByKeyAndLanguage(msg)
		end

		if cmdFound == true and customcmdFound == 1 then
			if ProEnchantersOptions["DisableWhisperCommands"] == true then
				if ProEnchantersOptions["DebugLevel"] == 88 then
					print("!whisper commands currently disabled, ending checks")
				end
				return
			end
			if enchantKey then
				--enchantKey, languageId
				if ProEnchantersCharOptions.filters[enchantKey] == true then
					local enchName, enchStats = GetEnchantName(enchantKey, languageId)
					local matsReq = ProEnchants_GetReagentList(enchantKey)
					local msgReq = enchName .. enchStats .. " Mats Required: " .. matsReq
					SendChatMessage(msgReq, "WHISPER", nil, author2)
					return
				elseif ProEnchantersCharOptions.filters[enchantKey] == false then
					local enchName, enchStats = GetEnchantName(enchantKey)
					local enchNameLocalized, _ = GetEnchantName(enchantKey)
					local enchType = string.match(enchName, "%-%s*(.+)")
					local enchTypeSpecific = string.match(enchType, ".+%s(%w+)$")
					local enchSlot = string.match(enchName, "^Enchant%s+([%w%s-]-)%s-%s")
					local recommendations = {} -- Use a table to store unique recommendations

					for k, v in pairs(EnchantsName) do
						if string.find(v, enchSlot, 1, true) then
							if string.find(v, enchTypeSpecific, 1, true) then
								local eName, eStats = GetEnchantName(k)
								local enchKey = k
								local eType = string.match(eName, "%-%s*(.+)")
								local recommendation = eType ..
									eStats -- Create a unique identifier for the recommendation
								if not recommendations[k] and ProEnchantersCharOptions.filters[k] == true then
									-- Only add if not already in the table and filter is true
									recommendations[k] = eStats
								end
							end
						end
					end

					local sortableRecommendations = {}
					for rec, k in pairs(recommendations) do
						local numPart = tonumber(k:match("(%d+)"))
						if numPart then
							table.insert(sortableRecommendations, { key = numPart, rec = rec })
						end
					end

					-- Sort the table based on the numerical part of the enchKey
					table.sort(sortableRecommendations, function(a, b) return a.key > b.key end)

					-- Now, build your enchRecommends string in sorted order
					local enchRecommends = ""
					for _, t in ipairs(sortableRecommendations) do
						local enchKey = t
							.rec                                      -- This should be t.rec based on your table structure
						local numPart = t
							.key                                      -- This is not directly used below but corrected for clarity
						local enchName, enchStats = GetEnchantName(enchKey, languageId) -- Assuming GetEnchantName function uses enchKey correctly
						if enchRecommends == "" then
							enchRecommends = enchName .. enchStats
						else
							enchRecommends = enchRecommends .. ", " .. enchName .. enchStats
						end
					end

					if enchRecommends ~= "" then
						local msgReq = enchNameLocalized ..
							enchStats .. " not available, here's some similar enchants for " .. enchSlot .. "'s:"
						local msgRecs = enchRecommends
						if string.len(msgRecs) <= 255 then
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs, "WHISPER", nil, author2)
						elseif string.len(msgRecs) >= 256 and string.len(msgRecs) <= 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs1, "WHISPER", nil, author2)
							SendChatMessage(msgRecs2, "WHISPER", nil, author2)
						elseif string.len(msgRecs) > 510 then
							local msgRecs1 = string.sub(msgRecs, 1, 255)
							local msgRecs2 = string.sub(msgRecs, 256, 510)
							local msgRecs3 = string.sub(msgRecs, 511, 765)
							SendChatMessage(msgReq, "WHISPER", nil, author2)
							SendChatMessage(msgRecs1, "WHISPER", nil, author2)
							SendChatMessage(msgRecs2, "WHISPER", nil, author2)
							SendChatMessage(msgRecs3, "WHISPER", nil, author2)
						end
					else
						local msgReq = enchNameLocalized ..
							enchStats ..
							" not available and I couldn't find anything similar, would you like something else?"
						SendChatMessage(msgReq, "WHISPER", nil, author2)
					end
				else
					local msgReq =
					"No Enchant with that name found, please make sure you're using the specific enchant name such as !enchant chest - lesser stats"
					SendChatMessage(msgReq, "WHISPER", nil, author2)
				end
				cmdFound = true
				return
			end
			cmdFound = false

			if ProEnchantersOptions["DebugLevel"] == 88 then
				print("cmdFound is false, end of check")
			end
		end
	end
	cmdFound = false
end

---- OnTradeEventCurrent
function ProEnchanters_OnTradeEvent(self, event, ...)
	local frame = _G["ProEnchantersTradeWindowFrame"]
	local lowerframe = _G["ProEnchantersTradeWindowLowerFrame"]
	if event == "TRADE_REQUEST" then
		local playerName = ...
		--: Get players name that requested the trade
		--: Target Player and update WorkOrderFrame
	elseif event == "TRADE_SHOW" then

		-- Disable trade window stuff here
		if ProEnchantersOptions["disabletradestuff"] == false then
			if IsInInstance() ~= true then
				if UnitAffectingCombat("player") ~= true then
					if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
						frame:Show()
						lowerframe:Show()
					elseif ProEnchantersCharOptions["WorkWhileClosed"] == true then
						frame:Show()
						lowerframe:Show()
					elseif ProEnchantersOptions["AlwaysShowTradeButtons"] == true then --default true
						frame:Show()
						lowerframe:Show()
					end
				end
			end
		end

		PEStartTradeSession() -- forgets the last trade and reads who this one is with
		local customerName = PEtradeWho
		customerName = string.lower(customerName)
		-- AddTradeLine() to generate a work order for all trades? Optional
		if ProEnchantersCharOptions["WorkWhileClosed"] == true then
			if ProEnchantersOptions["EnableNewTradeSound"] == true then
				PESound(ProEnchantersOptions["NewTradeSound"])
			end
			if not ProEnchantersTradeHistory[customerName] then
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "TRADE_SHOW (wwc no history)"
					if customerName then
						debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				CreateCusWorkOrder(customerName)
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local capCustomerName = CapFirstLetter(customerName)
					ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
				end
			elseif ProEnchantersTradeHistory[customerName] then
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "TRADE_SHOW (wwc)"
					if customerName then
						debugline = debugline .. " Checking for existing history (why?) : " .. customerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
					local lowerFrameCheck = string.lower(frameInfo.Frame.customerName)
					local lowerCusName = string.lower(customerName)
					if lowerFrameCheck == lowerCusName then
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "TRADE_SHOW (wwc open or closed work order found)"
							if customerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(customerName)
						if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
							local capCustomerName = CapFirstLetter(customerName)
							ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
						end
						break
					end
				end
				CreateCusWorkOrder(customerName)
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local capCustomerName = CapFirstLetter(customerName)
					ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
				end
			end
			if ProEnchantersOptions["TradeMsg"] then
				if ProEnchantersOptions["TradeMsg"] == "" then
					--print("Now trading " .. customerName)
				else
					local tradeMsg = ProEnchantersOptions["TradeMsg"]
					local capPlayerName = CapFirstLetter(customerName)
					local newtradeMsg = string.gsub(tradeMsg, "CUSTOMER", capPlayerName)
					SendChatMessage(newtradeMsg, IsInRaid() and "RAID" or "PARTY")
				end
			else
				local capPlayerName = CapFirstLetter(customerName)
				SendChatMessage("Now trading with " .. capPlayerName, IsInRaid() and "RAID" or "PARTY")
			end
		elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
			if ProEnchantersOptions["EnableNewTradeSound"] == true then
				PESound(ProEnchantersOptions["NewTradeSound"])
			end
			if not ProEnchantersTradeHistory[customerName] then
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "TRADE_SHOW (no trade history)"
					if customerName then
						debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				CreateCusWorkOrder(customerName)
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local capCustomerName = CapFirstLetter(customerName)
					ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
				end
			elseif ProEnchantersTradeHistory[customerName] then
				if ProEnchantersOptions["DebugLevel"] == 50 then
					-- line to add to table
					local debugline = "TRADE_SHOW"
					if customerName then
						debugline = debugline .. " Checking for existing history (why?) : " .. customerName
					else
						debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
					end
					-- Add to table
					table.insert(ProEnchantersTables["DebugResult"], debugline)
				end
				for id, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
					local lowerFrameCheck = string.lower(frameInfo.Frame.customerName)
					local lowerCusName = string.lower(customerName)
					if lowerFrameCheck == lowerCusName then
						if ProEnchantersOptions["DebugLevel"] == 50 then
							-- line to add to table
							local debugline = "TRADE_SHOW (open or closed work order found)"
							if customerName then
								debugline = debugline .. " CreateCusWorkOrder for : " .. customerName
							else
								debugline = debugline .. " CreateCusWorkOrder for invalid customerName"
							end
							-- Add to table
							table.insert(ProEnchantersTables["DebugResult"], debugline)
						end
						CreateCusWorkOrder(customerName)
						if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
							local capCustomerName = CapFirstLetter(customerName)
							ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
						end
						break
					end
				end
				CreateCusWorkOrder(customerName)
				if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
					local capCustomerName = CapFirstLetter(customerName)
					ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
				end
			end
			if ProEnchantersOptions["TradeMsg"] then
				if ProEnchantersOptions["TradeMsg"] == "" then
					--print("Now trading " .. customerName)
				else
					local tradeMsg = ProEnchantersOptions["TradeMsg"]
					local capPlayerName = CapFirstLetter(customerName)
					local newtradeMsg = string.gsub(tradeMsg, "CUSTOMER", capPlayerName)
					SendChatMessage(newtradeMsg, IsInRaid() and "RAID" or "PARTY")
				end
			else
				local capPlayerName = CapFirstLetter(customerName)
				SendChatMessage("Now trading with " .. capPlayerName, IsInRaid() and "RAID" or "PARTY")
			end
		end
		CreateCusWorkOrder(customerName)
		if ProEnchantersCustomerNameEditBox:GetText() == nil or ProEnchantersCustomerNameEditBox:GetText() == "" then
			local capCustomerName = CapFirstLetter(customerName)
			ProEnchantersCustomerNameEditBox:SetText(capCustomerName)
		end
		if ProEnchantersOptions["DebugLevel"] == 66 then
			print("Loading trade window buttons - not slot specific")
		end

		local tItemName = GetTradeTargetItemInfo(7)

		if tItemName then
			if ProEnchantersOptions["DebugLevel"] == 67 then
				print("tItemName returns: " .. tItemName)
			end
			ProEnchantersUpdateTradeWindowButtons(customerName)
		elseif not tItemName then
			if ProEnchantersOptions["DebugLevel"] == 67 then
				print("no item name found")
			end
			ProEnchantersLoadTradeWindowFrame(customerName)
		end
		ProEnchantersUpdateTradeWindowText(customerName)
	elseif (event == "TRADE_MONEY_CHANGED") then
		PECaptureTradeWho()
		-- once both have accepted or the window has closed, the gold in the trade is final
		if PETradeSnapshotAllowed() then
			PlayerMoney = GetPlayerTradeMoney()
			TargetMoney = GetTargetTradeMoney()
		end
		--Items Traded Start
	elseif (event == "TRADE_PLAYER_ITEM_CHANGED") or (event == "TRADE_TARGET_ITEM_CHANGED") then
		local eventSlot = ...
		PECaptureTradeWho()
		local customerName = PEtradeWho
		customerName = string.lower(customerName)
		local target = customerName
		local player = PEGetUnitName("player")
		player = string.lower(player)
		local SlotTypeInput = ""

		-- once both have accepted or the window has closed, the items in the trade are final:
		-- this event's reading goes into a scratch copy and the recorded items are put back afterwards
		local keptItems, keptTraded
		if not PETradeSnapshotAllowed() then
			keptItems, keptTraded = PEtradeWhoItems, ItemsTraded
			PEtradeWhoItems = { player = {}, target = {} }
		end
		PEtradeWhoItems.player = {}
		PEtradeWhoItems.target = {}
		ItemsTraded = false

		-- Slot 7 is the enchantable item slot; its enchant information is
		-- constant during this loop, so read it once rather than seven times.
		local _, _, _, _, _, targetEnchant = GetTradeTargetItemInfo(7)
		local _, _, _, _, playerEnchant = GetTradePlayerItemInfo(7)

		for slot = 1, 7 do
			local _, _, playerQuantity = GetTradePlayerItemInfo(slot)
			local playerItemLink = GetTradePlayerItemLink(slot)
			local _, _, targetQuantity = GetTradeTargetItemInfo(slot)
			local targetItemLink = GetTradeTargetItemLink(slot)

			-- Self Items Traded

			-- slots 1-6 are traded items; only slot 7 ("will not be traded") carries the enchant
			if slot < 7 then
				PEtradeWhoItems.player[slot] = { link = playerItemLink, quantity = playerQuantity }
				ItemsTraded = true
			elseif playerEnchant ~= nil then
				PEtradeWhoItems.player[slot] = {
					link = playerItemLink,
					quantity = playerQuantity,
					enchant =
						playerEnchant
				}
				ItemsTraded = true
			end

			-- Target Items Traded
			if slot < 7 then
				PEtradeWhoItems.target[slot] = { link = targetItemLink, quantity = targetQuantity }
				ItemsTraded = true
			elseif targetEnchant ~= nil then
				PEtradeWhoItems.target[slot] = {
					link = targetItemLink,
					quantity = targetQuantity,
					enchant =
						targetEnchant
				}
				ItemsTraded = true
			end
		end
		if keptItems then
			PEtradeWhoItems, ItemsTraded = keptItems, keptTraded
		end

		local function refreshTradeButtons()
			if not TradeFrame or not TradeFrame:IsShown() then
				return
			end
			local tItemName = GetTradeTargetItemInfo(7)
			if tItemName then
				if ProEnchantersOptions["DebugLevel"] == 67 then
					print("tItemName returns: " .. tItemName)
				end
				ProEnchantersUpdateTradeWindowButtons(customerName)
			else
				if ProEnchantersOptions["DebugLevel"] == 67 then
					print("no item name found")
				end
				ProEnchantersLoadTradeWindowFrame(customerName)
			end
		end

		if eventSlot == 7 then
			-- Slot 7 item data may not be available until the trade event settles.
			-- One delayed refresh replaces the previous immediate + delayed pair.
			C_Timer.After(0.3, refreshTradeButtons)
			if ProEnchantersOptions["DebugLevel"] == 67 then
				print("Slot 7 changed; scheduling trade-button refresh")
			end
		else
			refreshTradeButtons()
		end
		--ProEnchantersUpdateTradeWindowButtons(customerName)
		ProEnchantersUpdateTradeWindowText(customerName)

		-- ItemsTraded = true
		-- Items Traded End
	elseif (event == "TRADE_ACCEPT_UPDATE") then
		local playerAccepted, targetAccepted = ...
		PECaptureTradeWho()
		-- once both have accepted or the window has closed, the money and items in the trade are final:
		-- this event's reading goes into a scratch copy and the recorded trade is put back afterwards
		local keptTrade
		if not PETradeSnapshotAllowed() then
			keptTrade = { items = PEtradeWhoItems, traded = ItemsTraded, playerMoney = PlayerMoney, targetMoney = TargetMoney }
			PEtradeWhoItems = { player = {}, target = {} }
		end
		local customerName = PEtradeWho
		customerName = string.lower(customerName)
		local target = customerName
		local player = PEGetUnitName("player")
		player = string.lower(player)
		PlayerMoney = GetPlayerTradeMoney()
		TargetMoney = GetTargetTradeMoney()
		local SlotTypeInput = ""

		PEtradeWhoItems.player = {}
		PEtradeWhoItems.target = {}
		ItemsTraded = false

		-- Slot 7 enchant information is constant throughout this seven-slot scan.
		local _, _, _, _, _, targetEnchant = GetTradeTargetItemInfo(7)
		local _, _, _, _, playerEnchant = GetTradePlayerItemInfo(7)

		for slot = 1, 7 do
			local _, _, playerQuantity = GetTradePlayerItemInfo(slot)
			local playerItemLink = GetTradePlayerItemLink(slot)
			local _, _, targetQuantity = GetTradeTargetItemInfo(slot)
			local targetItemLink = GetTradeTargetItemLink(slot)

			-- Self Items Traded
			-- slots 1-6 are traded items; only slot 7 ("will not be traded") carries the enchant
			if slot < 7 then
				PEtradeWhoItems.player[slot] = { link = playerItemLink, quantity = playerQuantity }
				ItemsTraded = true
			elseif playerEnchant ~= nil then
				PEtradeWhoItems.player[slot] = {
					link = playerItemLink,
					quantity = playerQuantity,
					enchant =
						playerEnchant
				}
				ItemsTraded = true
			end

			-- Target Items Traded
			if slot < 7 then
				PEtradeWhoItems.target[slot] = { link = targetItemLink, quantity = targetQuantity }
				ItemsTraded = true
			elseif targetEnchant ~= nil then
				PEtradeWhoItems.target[slot] = {
					link = targetItemLink,
					quantity = targetQuantity,
					enchant = targetEnchant
				}
				ItemsTraded = true
			end
		end
		if keptTrade then
			PEtradeWhoItems, ItemsTraded = keptTrade.items, keptTrade.traded
			PlayerMoney, TargetMoney = keptTrade.playerMoney, keptTrade.targetMoney
		end
		if playerAccepted == 1 and targetAccepted == 1 then
			PETradeLocked = true
		end

		local tItemName = GetTradeTargetItemInfo(7)

		if tItemName then
			if ProEnchantersOptions["DebugLevel"] == 66 then
				print("tItemName returns: " .. tItemName)
			end
			ProEnchantersUpdateTradeWindowButtons(customerName)
		elseif not tItemName then
			if ProEnchantersOptions["DebugLevel"] == 66 then
				print("no item name found")
			end
			ProEnchantersLoadTradeWindowFrame(customerName)
		end
		--ProEnchantersUpdateTradeWindowButtons(customerName)
		ProEnchantersUpdateTradeWindowText(customerName)


		-- ItemsTraded = true
		-- Items Traded End
	elseif (event == "TRADE_REQUEST_CANCEL") then
		PEresetCurrentTradeData();
		PETradeOpen = false
	elseif (event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE") then
		local type, msg = ...;
		if (msg == ERR_TRADE_BAG_FULL or msg == ERR_TRADE_TARGET_BAG_FULL or msg == ERR_TRADE_CANCELLED
				or msg == ERR_TRADE_TARGET_MAX_LIMIT_CATEGORY_COUNT_EXCEEDED_IS) then
			PEresetCurrentTradeData()
			if msg == ERR_TRADE_CANCELLED then
				PETradeOpen = false
			else
				PECaptureTradeWho() -- the window stays open after a bag full error: keep who it is with
			end
		elseif (msg == ERR_TRADE_COMPLETE) then
			local expense = ProEnchantersTradeWindowFrame.expenseBox:GetText()
			PEdoTrade(expense)
		end
	elseif event == "TRADE_CLOSED" then
		-- the recorded trade is kept: "Trade complete" can arrive after the window has closed
		PETradeOpen = false
		RemoveTradeWindowInfo()
		frame:Hide()
		lowerframe:Hide()
	elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
		if ProEnchantersOptions["DebugLevel"] == 67 then
			local itemID, success = ...
			local eventType = "unknown"

			if event == "GET_ITEM_INFO_RECEIVED" then
				eventType = "GET_ITEM_INFO_RECEIVED"
			elseif event == "ITEM_DATA_LOAD_RESULT" then
				eventType = "ITEM_DATA_LOAD_RESULT"
			end

			if itemID then
				print(eventType)
				print(itemID .. " returned during item info received event")
				print(tostring(success) .. " returned for success")
			end
		end
	end
end

-- Function to hide all frames
local function HideAllFrames()
	ProEnchantersWorkOrderFrame:Hide()
	ProEnchantersWorkOrderEnchantsFrame:Hide()
	ProEnchantersOptionsFrame:Hide()
	ProEnchantersTriggersFrame:Hide()
	if ProEnchantersIgnoredPlayersFrame then ProEnchantersIgnoredPlayersFrame:Hide() end
	if ProEnchantersEnchantTriggersFrame then ProEnchantersEnchantTriggersFrame:Hide() end
	ProEnchantersWhisperTriggersFrame:Hide()
	ProEnchantersImportFrame:Hide()
	ProEnchantersGoldFrame:Hide()
	ProEnchantersCreditsFrame:Hide()
	ProEnchantersColorsFrame:Hide()
end

-- Register the PLAYER_REGEN_DISABLED event
ProEnchanters.frame:RegisterEvent("PLAYER_REGEN_DISABLED")

-- Add the event handler
ProEnchanters.frame:SetScript("OnEvent", function(self, event, ...)
	if event == "PLAYER_REGEN_DISABLED" then
		HideAllFrames()
	elseif event == "ADDON_LOADED" and select(1, ...) == "ProEnchanters" then
		--print("ProEnchanters Addon Loaded Event Registered")
		OnAddonLoaded()
	elseif event == "CHAT_MSG_PARTY_LEADER" or event == "CHAT_MSG_RAID_LEADER" or event == "CHAT_MSG_PARTY" or event == "CHAT_MSG_RAID" or event == "CHAT_MSG_GUILD" or event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" or event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_SYSTEM" or event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_WHISPER_INFORM" then
		ProEnchanters_OnChatEvent(self, event, ...)
	elseif event == "TRADE_SHOW" or event == "TRADE_CLOSED" or event == "TRADE_REQUEST" or event == "TRADE_MONEY_CHANGED" or event == "TRADE_ACCEPT_UPDATE" or event == "TRADE_REQUEST_CANCEL" or event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" or event == "TRADE_UPDATE" or event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED" or event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
		ProEnchanters_OnTradeEvent(self, event, ...)
		if PETradeTrace then PETradeTrace(event, ...) end -- /petradedebug: what is recorded after the event
	elseif event == "CHAT_MSG_LOOT" then 
		ProEnchanters_OnLootEvent(self, event, ...)
		--print(event .. " triggered detected")
	end
end)

----------------------------------------------------------------------
-- ADDON CHANNEL MONITORING (LayerCake etc.)
-- Treats chat relayed by other addons like a normal channel: same
-- PEfilterCheck / PEMsgCheck / trigger word loop / PEPotentialCustomerInvite.
----------------------------------------------------------------------

-- Which sources are active. Add a name here once a matching entry exists below.
PEAddonChannelsToWatch = { "layercake" }

-- LayerCake line format, on the LCakerelay / LCakezone chat channels or as an addon whisper:
--   LCR~layer~origin~channelKey~zone~text     (the whisper version starts with MSG~ instead)
local function PEParseLayerCake(payload)
	if type(payload) ~= "string" then return nil end
	local tag, _, origin, key, _, text = strsplit("~", payload, 6)
	if (tag ~= "LCR" and tag ~= "MSG") or not origin or not key or not text or text == "" then
		return nil
	end
	return text, origin, key
end

PEAddonChannelSources = {
	layercake = {
		chatChannels = { "lcakerelay", "lcakezone" },  -- lowercase parts of the custom channel names
		ignoreChannels = { "lcakebcn" },               -- pings: never treated as chat
		addonPrefix = "LayerCakeComms",
		parse = PEParseLayerCake,                      -- returns text, origin, channelKey
		-- LayerCake channel key -> the matching ProEnchantersOptions.AllChannels setting
		channelMap = {
			trade = "TradeChannel",
			tradelocal = "TradeChannel",
			general = "LocalCity",
			localdefense = "LocalDefense",
			services = "Services",
		},
	},
}

-- Optional on/off per source: ProEnchantersOptions.AddonChannels = { layercake = false }
local function PEAddonSourceEnabled(sourceName)
	local toggles = ProEnchantersOptions and ProEnchantersOptions.AddonChannels
	return not (toggles and toggles[sourceName] == false)
end

---------------------------------------------------------------- text helpers
local PE_LINK_COLOUR = { enchant = "|cffffd000", trade = "|cffffd000", spell = "|cff71d5ff", quest = "|cffffff00", currency = "|cff00aa00" }

-- Relayed text came from another player: remove control characters and every | escape
local function PEAddonCleanWire(text)
	return (string.gsub(string.gsub(text, "%c", ""), "|", ""))
end

-- <i2589:Linen Cloth> and <L~type~data~Name> tokens back into clickable links
local function PEAddonDecodeTokens(text)
	text = string.gsub(text, "<i(%d+):([^>]+)>", function(id, name)
		return string.format("|cffffffff|Hitem:%s|h[%s]|h|r", id, name)
	end)
	text = string.gsub(text, "<L~(%a+)~([^~>]*)~([^>]*)>", function(typ, data, name)
		local colour = PE_LINK_COLOUR[typ]
		if not colour or string.find(data, "[^%w:%-%+/=_%.,]") then return "[" .. name .. "]" end
		return string.format("%s|H%s:%s|h[%s]|h|r", colour, typ, data, name)
	end)
	return text
end

-- One comparable form of a line (real links, tokens and plain text all become [Name])
local function PEAddonFlatten(text)
	text = string.gsub(text, "|c[^|]*|H.-|h(%[.-%])|h|r", "%1")
	text = string.gsub(text, "|H.-|h(%[.-%])|h", "%1")
	text = string.gsub(text, "<i%d+:([^>]+)>", "[%1]")
	text = string.gsub(text, "<L~%a+~[^~>]*~([^>]*)>", "[%1]")
	text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|cn[^:|]*:", "")
	text = string.gsub(text, "|T.-|t", "")
	text = string.gsub(text, "|", "")
	return string.lower(text)
end

---------------------------------------------------------------- duplicate guard
-- Lines heard in normal channels are recorded here, so the same line arriving again
-- through a relay (same layer) or through two routes (channel + whisper) is skipped.
local PE_SEEN_WINDOW = 30
local PEAddonSeenLines = {}

local function PEAddonRecordSeen(author, text)
	local now = GetTime()
	PEAddonSeenLines[#PEAddonSeenLines + 1] = { a = string.lower(author), t = PEAddonFlatten(text), time = now }
	while PEAddonSeenLines[1] and (now - PEAddonSeenLines[1].time > PE_SEEN_WINDOW or #PEAddonSeenLines > 300) do
		table.remove(PEAddonSeenLines, 1)
	end
end

local function PEAddonWasSeen(author, text)
	local a = string.lower(author)
	local want = string.gsub(PEAddonFlatten(text), "%.%.%.$", "")  -- relays can be cut off with "..."
	local now = GetTime()
	for _, e in ipairs(PEAddonSeenLines) do
		if e.a == a and now - e.time <= PE_SEEN_WINDOW then
			local have = string.gsub(e.t, "%.%.%.$", "")
			if have == want then return true end
			local n = math.min(#have, #want)
			if n >= 20 and string.sub(have, 1, n) == string.sub(want, 1, n) then return true end
		end
	end
	return false
end

-- A relaying player may not flood us: 20 lines per 10 seconds
local PEAddonRelayerCounts = {}
local function PEAddonRelayerLimited(name)
	local now = GetTime()
	local r = PEAddonRelayerCounts[name]
	if not r or now > r.reset then
		r = { n = 0, reset = now + 10 }
		PEAddonRelayerCounts[name] = r
	end
	r.n = r.n + 1
	return r.n > 20
end

---------------------------------------------------------------- main processing
-- Same steps as the per-channel blocks in the existing handler
-- Cleans a name from the wire: removes control characters and |, drops a realm suffix,
-- keeps spaces so "First Last" stays whole
local function PEAddonCleanName(name)
	name = string.gsub(tostring(name), "%c", "")
	name = string.gsub(name, "|", "")
	name = string.gsub(name, "%-.*", "")
	name = string.gsub(name, "%s+", " ")
	return strtrim(name)
end

-- Same steps as the per-channel blocks in the existing handler
local function PEProcessAddonChannelLine(sourceName, source, rawText, rawOrigin, key, relayer)
	local options = ProEnchantersOptions
	if not options or not options.AllChannels then return end

	-- only if the equivalent normal channel is ticked in ProEnchanters
	local settingKey = source.channelMap[string.lower(tostring(key))]
	if not settingKey or options.AllChannels[settingKey] ~= true then return end

	-- the origin comes from the wire: letters, spaces and apostrophes only, 2 to 48 characters
	local origin = PEAddonCleanName(rawOrigin)
	if #origin < 2 or #origin > 48 or not string.find(origin, "^[%a\128-\255][%a\128-\255 ']*$") then return end
	local author2 = origin                 -- "First Last", case kept, no realm
	local author3 = string.lower(origin)   -- "first last"
	if options["DebugLevel"] == 99 then
		print("Addon channel origin: [" .. author2 .. "] relayed by [" .. tostring(relayer) .. "]")
	end

	-- skip my own lines
	local me1 = string.lower(PEAddonCleanName(UnitName("player") or ""))
	local me2 = string.lower(PEAddonCleanName((GetUnitName and GetUnitName("player", true)) or ""))
	if author3 == me1 or author3 == me2 then return end
	if PEAddonRelayerLimited(relayer or origin) then return end

	local msg = PEAddonDecodeTokens(PEAddonCleanWire(rawText))
	if msg == "" then return end
	if PEAddonWasSeen(origin, msg) then return end
	PEAddonRecordSeen(origin, msg)

	local msgtype = "invitemessage"
	local label = sourceName .. "/" .. tostring(key)
	local finalcheck, printout, tfound, breakloop = "", "", "", false
	local filtercheck
	filtercheck, printout = PEfilterCheck(msg, author2)

	if filtercheck == "nofilter" then
		for _, tword in ipairs(PEGetTriggerWordList()) do
			if breakloop == true then
				break
			end

			finalcheck, printout, tfound, breakloop = PEMsgCheck(msg, author2, tword)

			if finalcheck == "passed" then
				if ProEnchantersCharOptions["PauseInvites"] == true then
					if options["DebugLevel"] == 88 then
						print("Pause invites enabled, ending loop")
					end
					return
				end
				--print("Potential customer fired for: " .. author3 .. " " .. author2 .. " "  .. msg .. " "  .. msgtype)
				PEPotentialCustomerInvite(author3, author2, msg, msgtype)
				break
			end
		end
	end

	-- Debug printing (same levels as the normal channels)
	local dbg = options["DebugLevel"]
	if dbg == 1 then
		if finalcheck == "passed" then
			print(tfound .. "\n" .. printout .. " - " .. label)
		end
	elseif dbg == 2 then
		if filtercheck == "senderfound" or filtercheck == "filterfound" then
			print(printout .. " - " .. label)
		elseif finalcheck == "passed" then
			print(tfound .. "\n" .. printout .. " - " .. label)
		end
	elseif dbg == 3 then
		if finalcheck == "notrigger" then
			print("No successful triggers found" .. " - " .. label)
		elseif filtercheck == "senderfound" or filtercheck == "filterfound" then
			print(printout .. " - " .. label)
		else
			print(tfound .. "\n" .. printout .. " - " .. label)
		end
	end
end

---------------------------------------------------------------- events
local function PEAddonMatchChatChannel(chanName)
	for _, sourceName in ipairs(PEAddonChannelsToWatch) do
		local source = PEAddonChannelSources[sourceName]
		if source and PEAddonSourceEnabled(sourceName) then
			for _, part in ipairs(source.chatChannels or {}) do
				if string.find(chanName, part, 1, true) then return sourceName, source end
			end
		end
	end
	return nil
end

local function PEAddonIsIgnoredChannel(chanName)
	for _, sourceName in ipairs(PEAddonChannelsToWatch) do
		local source = PEAddonChannelSources[sourceName]
		for _, part in ipairs((source and source.ignoreChannels) or {}) do
			if string.find(chanName, part, 1, true) then return true end
		end
	end
	return false
end

for _, sourceName in ipairs(PEAddonChannelsToWatch) do
	local source = PEAddonChannelSources[sourceName]
	if source and source.addonPrefix and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, source.addonPrefix)
	end
end

local PEAddonChannelFrame = CreateFrame("Frame")
PEAddonChannelFrame:RegisterEvent("CHAT_MSG_CHANNEL")
PEAddonChannelFrame:RegisterEvent("CHAT_MSG_ADDON")
PEAddonChannelFrame:SetScript("OnEvent", function(self, event, ...)
	if not ProEnchantersOptions then return end

	if event == "CHAT_MSG_CHANNEL" then
		local msg, author, _, channelString, _, _, _, _, baseName = ...
		if type(msg) ~= "string" or type(author) ~= "string" then return end
		local chanName = string.lower((type(baseName) == "string" and baseName ~= "" and baseName)
			or (type(channelString) == "string" and channelString) or "")
		if chanName == "" then return end
		local cleanAuthor = (string.gsub(author, "%-.*", ""))

		local sourceName, source = PEAddonMatchChatChannel(chanName)
		if source then
			local text, origin, key = source.parse(msg)
			if text then
				PEProcessAddonChannelLine(sourceName, source, text, origin, key, cleanAuthor)
			end
		elseif not PEAddonIsIgnoredChannel(chanName) then
			PEAddonRecordSeen(cleanAuthor, msg)  -- a normal channel line: remember it for the duplicate check
		end

	elseif event == "CHAT_MSG_ADDON" then
		local prefix, payload, _, sender = ...
		if type(prefix) ~= "string" or type(payload) ~= "string" then return end
		for _, sourceName in ipairs(PEAddonChannelsToWatch) do
			local source = PEAddonChannelSources[sourceName]
			if source and source.addonPrefix == prefix and PEAddonSourceEnabled(sourceName) then
				local text, origin, key = source.parse(payload)
				if text then
					PEProcessAddonChannelLine(sourceName, source, text, origin, key, (string.gsub(tostring(sender), "%-.*", "")))
				end
			end
		end
	end
end)

-- Flips a source on or off and saves the choice in ProEnchantersOptions.AddonChannels
function PEToggleAddonChannel(sourceName)
	if not PEAddonChannelSources[sourceName] then
		print("|cFF800080ProEnchanters|r: unknown addon channel source '" .. tostring(sourceName) .. "'")
		return
	end
	ProEnchantersOptions.AddonChannels = ProEnchantersOptions.AddonChannels or {}
	local nowEnabled = not PEAddonSourceEnabled(sourceName)
	ProEnchantersOptions.AddonChannels[sourceName] = nowEnabled
	print("|cFF800080ProEnchanters|r: " .. sourceName .. " addon channel is now " .. (nowEnabled and "ON" or "OFF"))
end

SLASH_PEADDONCHANNEL1 = "/peaddonchannel"
SlashCmdList["PEADDONCHANNEL"] = function(msg)
	PEToggleAddonChannel(strtrim(string.lower(msg or "")))
end