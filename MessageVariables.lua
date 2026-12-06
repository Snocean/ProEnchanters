-- Extra variables for ProEnchanters' configurable chat messages.
--
-- The message settings (auto invite, welcome, party full, failed invite, trade,
-- tip) already replace the all-caps word CUSTOMER with the customer's name, and
-- MONEY with the tip amount. This file adds, in the same all-caps style:
--
--   LOCATION  Where the player stands, e.g. "Trade District, Stormwind City".
--
--   MAPPIN    A clickable map pin link on the player's position ("[Map Pin
--             Location]"): the customer clicks it and gets a waypoint to the
--             enchanter. The client only builds this link for the player's own
--             map pin, so using MAPPIN moves that pin to the current position.
--             Where no pin can be placed (instances, clients without user
--             waypoints) the location text is used instead. On WoW Forever this
--             replaces the automatic raid icon, which addons may no longer set.
--
--   PROFLINK  A link to the player's Enchanting recipe list, like the one the
--             Professions window's link button inserts. The client only builds
--             it while that window is open, so the last one seen is kept in
--             ProEnchantersCharOptions.EnchantingProfessionLink. It stays empty
--             until Enchanting has been opened once on the character (mainline
--             UI engine only, i.e. WoW Forever).
--
-- ProEnchanters.lua and the Helper files shadow SendChatMessage with
-- PESendChatMessage, so every message the addon sends goes through
-- PEExpandMessageVariables. Text without these words is sent unchanged.

local ENCHANTING_SKILL_LINE_ID = 333

local blizzardSendChatMessage = SendChatMessage
local professionLinkHintShown = false -- the "open Enchanting once" hint, once per session
local altProfessionLinkHintShown = false
local altProfessionLink2HintShown = false

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end

local function GetLocationText()
	local zone = GetZoneText and GetZoneText() or ""
	local subZone = GetSubZoneText and GetSubZoneText() or ""
	if subZone ~= "" and subZone ~= zone then
		return subZone .. ", " .. zone
	end
	return zone
end

-- Places the player's own map pin on their position and returns its chat link,
-- or nil when the client cannot do it here.
local function GetMapPinLink()

	if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.SetUserWaypoint
		and C_Map.GetUserWaypointHyperlink and UiMapPoint) then
		return nil
	end

	local mapId = C_Map.GetBestMapForUnit("player")
	if not mapId or IsSecret(mapId) then
		return nil
	end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapId) then
		return nil
	end

	local position = C_Map.GetPlayerMapPosition(mapId, "player")
	if not position or IsSecret(position.x) or IsSecret(position.y) then
		return nil
	end

	C_Map.SetUserWaypoint(UiMapPoint.CreateFromVector2D(mapId, position))
	
	return C_Map.GetUserWaypointHyperlink()
end

-- Replaces LOCATION, MAPPIN and PROFLINK in text. Function replacements keep any
-- "%" in the inserted text literal.
function PEExpandMessageVariables(text)
	if type(text) ~= "string" then
		return text
	end
	if string.find(text, "MAPPIN", 1, true) then
		local ok, link = pcall(GetMapPinLink)
		local replacement = (ok and link) or GetLocationText()
		text = string.gsub(text, "MAPPIN", function() return replacement end)
	end
	if string.find(text, "LOCATION", 1, true) then
		local replacement = GetLocationText()
		text = string.gsub(text, "LOCATION", function() return replacement end)
	end
	if string.find(text, "PROFLINKALT2", 1, true) then
        local replacement = ProEnchantersCharOptions and ProEnchantersCharOptions["AltProfessionLink2"] or ""
        if replacement == "" and not altProfessionLink2HintShown then
            altProfessionLink2HintShown = true
            print("|cFF800080ProEnchanters|r: PROFLINKALT2 stays empty until you open your second non-Enchanting profession window once on this character.")
        end
        text = string.gsub(text, "PROFLINKALT2", function() return replacement end)
    end
    if string.find(text, "PROFLINKALT", 1, true) then
        local replacement = ProEnchantersCharOptions and ProEnchantersCharOptions["AltProfessionLink"] or ""
        if replacement == "" and not altProfessionLinkHintShown then
            altProfessionLinkHintShown = true
            print("|cFF800080ProEnchanters|r: PROFLINKALT stays empty until you open one of your supported profession windows once on this character.")
        end
        text = string.gsub(text, "PROFLINKALT", function() return replacement end)
    end
	if string.find(text, "PROFLINK", 1, true) then
		local replacement = ProEnchantersCharOptions and ProEnchantersCharOptions["EnchantingProfessionLink"] or ""
		if replacement == "" and not professionLinkHintShown then
			professionLinkHintShown = true
			print("|cFF800080ProEnchanters|r: PROFLINK stays empty until you open your Enchanting window once on this character.")
		end
		text = string.gsub(text, "PROFLINK", function() return replacement end)
	end
	return text
end

-- SendChatMessage with the variables above expanded
function PESendChatMessage(text, ...)
	return blizzardSendChatMessage(PEExpandMessageVariables(text), ...)
end

-- FIFO rate-limit queue for multi-line announcements (e.g. one-item-per-line mode).
-- Sends up to PE_CHAT_BURST_LIMIT lines immediately, then paces remaining lines
-- so multi-item work orders do not hit chat throttling or drop trailing lines.
local PE_CHAT_BURST_LIMIT = 3
local PE_CHAT_LINE_INTERVAL = 0.35
local PE_CHAT_BURST_RESET_DELAY = 1.5
local peChatQueue = {}
local peChatTimerActive = false
local peChatDraining = false
local peChatBurstUsed = 0
local peChatBurstResetGen = 0

-- One queued line. A line that cannot be sent (chat lockdown, a player who went offline) is skipped
-- instead of raising an error inside the timer, which would leave the queue stuck until a /reload.
local function SendQueuedLine(entry)
	local ok, err = pcall(PESendChatMessage, entry.text, entry.chatType, nil, entry.target)
	if not ok and ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 88 then
		print("ProEnchanters: a chat line could not be sent: " .. tostring(err))
	end
end

local function ScheduleBurstReset()
	peChatBurstResetGen = peChatBurstResetGen + 1
	local gen = peChatBurstResetGen
	C_Timer.After(PE_CHAT_BURST_RESET_DELAY, function()
		if gen == peChatBurstResetGen and not peChatTimerActive then
			peChatBurstUsed = 0
		end
	end)
end

local function DrainChatQueue()
	if peChatTimerActive or peChatDraining then
		return
	end
	if not (C_Timer and C_Timer.After) then
		peChatDraining = true
		while #peChatQueue > 0 do
			local entry = table.remove(peChatQueue, 1)
			SendQueuedLine(entry)
		end
		peChatDraining = false
		return
	end

	peChatDraining = true
	while #peChatQueue > 0 and peChatBurstUsed < PE_CHAT_BURST_LIMIT do
		local entry = table.remove(peChatQueue, 1)
		peChatBurstUsed = peChatBurstUsed + 1
		SendQueuedLine(entry)
	end
	peChatDraining = false

	if #peChatQueue > 0 then
		peChatTimerActive = true
		peChatBurstResetGen = peChatBurstResetGen + 1
		local onTick
		onTick = function()
			local entry = table.remove(peChatQueue, 1)
			if entry then
				SendQueuedLine(entry)
			end
			if #peChatQueue > 0 then
				C_Timer.After(PE_CHAT_LINE_INTERVAL, onTick)
			else
				peChatTimerActive = false
				ScheduleBurstReset()
			end
		end
		C_Timer.After(PE_CHAT_LINE_INTERVAL, onTick)
	elseif peChatBurstUsed > 0 then
		ScheduleBurstReset()
	end
end

-- Enqueues a list of chat lines and dispatches them through the paced FIFO queue.
function PESendChatLines(lines, chatType, target)
	if type(lines) ~= "table" then
		return
	end
	for _, line in ipairs(lines) do
		if type(line) == "string" and line ~= "" then
			table.insert(peChatQueue, { text = line, chatType = chatType, target = target })
		end
	end
	if #peChatQueue > 0 then
		DrainChatQueue()
	end
end

local function GetAnnounceSortKey(entry)
	local linked = string.match(entry, "%[(.-)%]")
	return string.lower(linked or entry)
end

-- Returns a clickable chat link for a CombinedEnchants entry, falling back to
-- fallbackText (or the enchant's name) if the client cannot build a spell/recipe link.
function PEGetEnchantLink(enchantID, fallbackText)
	local info = CombinedEnchants and CombinedEnchants[enchantID]
	local spellID = info and tonumber(info.spell_id)
	if spellID then
		if C_Spell and C_Spell.GetSpellLink then
			local ok, link = pcall(C_Spell.GetSpellLink, spellID)
			if ok and type(link) == "string" and link ~= "" and not IsSecret(link) then
				return link
			end
		end
		if GetSpellLink then
			local ok, link = pcall(GetSpellLink, spellID)
			if ok and type(link) == "string" and link ~= "" and not IsSecret(link) then
				return link
			end
		end
		if C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink then
			local ok, link = pcall(C_TradeSkillUI.GetRecipeLink, spellID)
			if ok and type(link) == "string" and link ~= "" and not IsSecret(link) then
				return link
			end
		end
	end
	return fallbackText or (info and info.name) or tostring(enchantID or "")
end

-- Formats one or more { header = "...", items = { ... } } sections, sorting
-- items alphabetically within each section, and dispatches all lines via the
-- paced FIFO queue. Customer name prefix (in party/raid) is placed once on the
-- first emitted header line.
function PESendAnnounceSections(customerName, sections)
	if type(sections) ~= "table" or #sections == 0 then
		return
	end

	local hasName = type(customerName) == "string" and customerName ~= ""
	local chatType, target, namePrefix
	if ProEnchantersOptions and ProEnchantersOptions["WhisperMats"] == true and hasName then
		chatType, target, namePrefix = "WHISPER", customerName, ""
	elseif hasName and CheckIfPartyMember and CheckIfPartyMember(customerName) == true then
		chatType = (IsInRaid and IsInRaid()) and "RAID" or "PARTY"
		target = nil
		namePrefix = (CapFirstLetter and CapFirstLetter(customerName) or customerName) .. " "
	elseif hasName then
		chatType, target, namePrefix = "WHISPER", customerName, ""
	else
		chatType = (IsInRaid and IsInRaid()) and "RAID" or "PARTY"
		target = nil
		namePrefix = ""
	end

	local lines = {}
	local prefixedFirst = false
	for _, section in ipairs(sections) do
		local items = section and section.items
		local sortedItems = {}
		if type(items) == "table" then
			for _, item in ipairs(items) do
				if type(item) == "string" and item ~= "" then
					table.insert(sortedItems, item)
				end
			end
		end
		if #sortedItems > 0 then
			table.sort(sortedItems, function(a, b)
				local keyA = GetAnnounceSortKey(a)
				local keyB = GetAnnounceSortKey(b)
				if keyA ~= keyB then
					return keyA < keyB
				end
				return string.lower(a) < string.lower(b)
			end)
			local header = section.header or ""
			if not prefixedFirst then
				header = namePrefix .. header
				prefixedFirst = true
			end
			if header ~= "" then
				table.insert(lines, header)
			end
			for _, item in ipairs(sortedItems) do
				table.insert(lines, "- " .. item)
			end
		end
	end

	if #lines > 0 then
		PESendChatLines(lines, chatType, target)
	end
end

-- Formats an announcement header + sorted "- <item>" lines and sends via the
-- addon's standard customer routing (WhisperMats > Party/Raid > Whisper > Party/Raid).
function PESendAnnounceList(customerName, headerText, items)
	PESendAnnounceSections(customerName, {
		{ header = headerText, items = items },
	})
end

-- Keeps the link of the player's own Enchanting whenever the Professions window
-- shows it (not a linked profession from chat, not a guild crafter list).
local function RememberProfessionLink()
	if not (C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillListLink and C_TradeSkillUI.GetBaseProfessionInfo) then
		return
	end
	if (C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked())
		or (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild()) then
		return
	end
	local professionInfo = C_TradeSkillUI.GetBaseProfessionInfo()
	if not professionInfo or professionInfo.professionID ~= ENCHANTING_SKILL_LINE_ID then
		return
	end
	local ok, link = pcall(C_TradeSkillUI.GetTradeSkillListLink)
	if ok and type(link) == "string" and link ~= "" and not IsSecret(link) and ProEnchantersCharOptions then
		ProEnchantersCharOptions["EnchantingProfessionLink"] = link
	end
end

-- Keeps the link of the player's own secondary profession whenever the
-- Professions window shows it (not a linked profession from chat or guild).
-- Supports Alchemy, Blacksmithing, Tailoring, Engineering and Leatherworking.
-- Remembers both non-Enchanting profession links independently.
local function RememberProfessionLinkAlt()
    if not (C_TradeSkillUI
        and C_TradeSkillUI.GetTradeSkillListLink
        and C_TradeSkillUI.GetBaseProfessionInfo) then
        return
    end

    if (C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked())
        or (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild()) then
        return
    end

    local professionInfo = C_TradeSkillUI.GetBaseProfessionInfo()
    if not professionInfo then
        return
    end

    local professionID = professionInfo.professionID

    -- Supported non-Enchanting professions.
    local supportedProfessions = {
        [171] = true, -- Alchemy
        [164] = true, -- Blacksmithing
        [197] = true, -- Tailoring
        [202] = true, -- Engineering
        [165] = true, -- Leatherworking
    }

    if not supportedProfessions[professionID] then
        return
    end

    local ok, link = pcall(C_TradeSkillUI.GetTradeSkillListLink)
    if not ok or type(link) ~= "string" or link == "" or IsSecret(link) then
        return
    end

    if not ProEnchantersCharOptions then
        return
    end

    -- Determine which slot already belongs to this profession.
    if ProEnchantersCharOptions["AltProfessionID"] == professionID then
        ProEnchantersCharOptions["AltProfessionLink"] = link
        return
    end

    if ProEnchantersCharOptions["AltProfessionID2"] == professionID then
        ProEnchantersCharOptions["AltProfessionLink2"] = link
        return
    end

    -- Assign the first available slot.
    if not ProEnchantersCharOptions["AltProfessionID"] then
        ProEnchantersCharOptions["AltProfessionID"] = professionID
        ProEnchantersCharOptions["AltProfessionLink"] = link
        return
    end

    if not ProEnchantersCharOptions["AltProfessionID2"] then
        ProEnchantersCharOptions["AltProfessionID2"] = professionID
        ProEnchantersCharOptions["AltProfessionLink2"] = link
        return
    end
end

local eventFrame = CreateFrame("Frame")
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do
	pcall(eventFrame.RegisterEvent, eventFrame, event)
end
eventFrame:SetScript("OnEvent", function(self, event)
    RememberProfessionLink()
    RememberProfessionLinkAlt()
end)

-- ============================================================================
-- ALT PROFESSION LINK RESET

--   /pealtreset        clears both alt slots
--   /pealtreset 1      clears only PROFLINKALT  (slot 1)
--   /pealtreset 2      clears only PROFLINKALT2 (slot 2)
--   /pealtreset show   prints what each slot currently holds
--
-- After a reset, open the profession window you want in that slot once
-- and it is captured again (first free slot wins, as before).
-- ============================================================================

local PE_ALT_PROF_NAMES = {
    [171] = "Alchemy", [164] = "Blacksmithing", [197] = "Tailoring",
    [202] = "Engineering", [165] = "Leatherworking",
}

local function PEAltSlotDescription(n)
    local suffix = (n == 1) and "" or "2"
    local id = ProEnchantersCharOptions["AltProfessionID" .. suffix]
    local link = ProEnchantersCharOptions["AltProfessionLink" .. suffix]
    local tag = (n == 1) and "PROFLINKALT" or "PROFLINKALT2"
    if not id then
        return tag .. ": empty"
    end
    return tag .. ": " .. (PE_ALT_PROF_NAMES[id] or ("profession " .. tostring(id)))
        .. " " .. ((link and link ~= "") and link or "(no link yet)")
end

local function PEResetAltSlot(n)
    local suffix = (n == 1) and "" or "2"
    ProEnchantersCharOptions["AltProfessionID" .. suffix] = nil
    ProEnchantersCharOptions["AltProfessionLink" .. suffix] = nil
    if n == 1 then
        altProfessionLinkHintShown = false
    else
        altProfessionLink2HintShown = false
    end
end

SLASH_PEALTRESET1 = "/pealtreset"
SlashCmdList["PEALTRESET"] = function(msg)
    if not ProEnchantersCharOptions then
        print("|cFF800080ProEnchanters|r: options are not loaded yet.")
        return
    end
    msg = string.lower(strtrim(msg or ""))

    if msg == "show" then
        print("|cFF800080ProEnchanters|r: " .. PEAltSlotDescription(1))
        print("|cFF800080ProEnchanters|r: " .. PEAltSlotDescription(2))
        return
    end

    if msg == "1" or msg == "2" then
        PEResetAltSlot(tonumber(msg))
        print("|cFF800080ProEnchanters|r: " .. (msg == "1" and "PROFLINKALT" or "PROFLINKALT2")
            .. " cleared. Open the profession window you want in that slot once.")
    elseif msg == "" or msg == "all" then
        PEResetAltSlot(1)
        PEResetAltSlot(2)
        print("|cFF800080ProEnchanters|r: PROFLINKALT and PROFLINKALT2 cleared. Open each profession window you want once to set them again.")
    else
        print("|cFF800080ProEnchanters|r: /pealtreset [1|2|all|show]")
    end
end