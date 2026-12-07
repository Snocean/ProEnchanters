-- Output goes through PEPrint (ChatTab.lua) so it can use the optional
-- ProEnchanters chat tab; plain print if ChatTab.lua is not loaded.
local print = PEPrint or print

--- Game Flavor
ProEnchantersWoWFlavor = "Vanilla"

-- Outgoing messages go through PESendChatMessage (MessageVariables.lua), which
-- expands LOCATION, MAPPIN and PROFLINK; plain SendChatMessage without it.
-- Resolved at call time, so the TOC load order of the two files does not matter.
local SendChatMessage = function(...)
	return (PESendChatMessage or _G.SendChatMessage)(...)
end

-- ============================================================================
-- Ignored Players (Settings > Invites > "Ignored Players")
--
-- ProEnchantersOptions.ignoredplayers keeps the names as they were typed (for the edit box). Names are
-- compared without realm and in lower case, so "EFFIN SHAM", "Effin Sham" and "effin sham-Realm" are
-- the same player. An ignored player's chat messages are never potential customers and their whispered
-- invite words do not invite them.
-- ============================================================================
function PEIgnoreKey(name)
    if type(name) ~= "string" then
        return ""
    end
    name = string.gsub(name, "%-.*", "")
    name = string.match(name, "^%s*(.-)%s*$") or ""
    if string.utf8lower then
        return string.utf8lower(name)
    end
    return string.lower(name)
end

-- On Pro Enchanters' own Ignored Players list (the box in the Ignored Players window)
function PEIsOnOwnIgnoreList(name)
    local key = PEIgnoreKey(name)
    if key == "" or not ProEnchantersOptions or type(ProEnchantersOptions.ignoredplayers) ~= "table" then
        return false
    end
    for _, ignored in ipairs(ProEnchantersOptions.ignoredplayers) do
        if PEIgnoreKey(ignored) == key then
            return true
        end
    end
    return false
end

-- Global Ignore List (another addon): its player ignores are read from its saved list, GlobalIgnoreDB,
-- never copied, so adding, removing or an ignore running out there counts here.
-- The lookup is rebuilt when its list changes size, or once a minute (a change that keeps the same size),
-- and only when a chat line needs it, so even a long list costs about a millisecond now and then.
-- Sorting the names is only needed for the Ignored Players window, so it happens there.
PE_GIL_REFRESH_SECONDS = 60
PE_GIL_CACHE = { list = nil, count = -1, builtAt = -1000, keys = {}, names = {}, sorted = true }

function PEGlobalIgnoreListInstalled()
    return type(GlobalIgnoreDB) == "table" and type(GlobalIgnoreDB.ignoreList) == "table"
end

-- lower-case names without realm -> true (rebuilt only when needed)
function PEGetGlobalIgnoreKeys()
    if not PEGlobalIgnoreListInstalled() then
        return nil
    end
    local list = GlobalIgnoreDB.ignoreList
    local types = type(GlobalIgnoreDB.typeList) == "table" and GlobalIgnoreDB.typeList or {}
    local now = GetTime and GetTime() or 0
    local cache = PE_GIL_CACHE
    if cache.list ~= list or cache.count ~= #list or now - cache.builtAt > PE_GIL_REFRESH_SECONDS then
        local keys, names = {}, {}
        for i, entry in ipairs(list) do
            local entryType = types[i]
            -- player ignores only (GIL also keeps whole servers and NPCs)
            if type(entry) == "string" and (entryType == nil or entryType == "player") then
                local key = PEIgnoreKey(entry)
                if key ~= "" and not keys[key] then
                    keys[key] = true
                    names[#names + 1] = (string.gsub(entry, "%-.*", ""))
                end
            end
        end
        cache.list, cache.count, cache.builtAt, cache.keys, cache.names, cache.sorted = list, #list, now, keys, names, false
    end
    return cache.keys
end

-- keys, and the names as GIL shows them (no realm) sorted, for the Ignored Players window
function PEGetGlobalIgnoreNames()
    local keys = PEGetGlobalIgnoreKeys()
    if not keys then
        return nil, nil
    end
    local cache = PE_GIL_CACHE
    if not cache.sorted then
        table.sort(cache.names, function(a, b) return string.lower(a) < string.lower(b) end)
        cache.sorted = true
    end
    return keys, cache.names
end

-- On Global Ignore List's player ignores, when "Use Global Ignore List" is ticked
function PEIsOnGlobalIgnoreList(name)
    if not (ProEnchantersOptions and ProEnchantersOptions["UseGlobalIgnoreList"] == true) then
        return false
    end
    local keys = PEGetGlobalIgnoreKeys()
    return keys ~= nil and keys[PEIgnoreKey(name)] == true
end

-- Ignored for invites: on our own list, or on Global Ignore List's (when used).
-- The second value says where: "pe" or "gil".
function PEIsIgnoredPlayer(name)
    if PEIsOnOwnIgnoreList(name) then
        return true, "pe"
    end
    if PEIsOnGlobalIgnoreList(name) then
        return true, "gil"
    end
    return false
end

-- Returns true when the name was added (false: empty, or already on our list)
function PEAddIgnoredPlayer(name)
    if type(name) ~= "string" then
        return false
    end
    name = string.match(name, "^%s*(.-)%s*$") or ""
    if name == "" or PEIsOnOwnIgnoreList(name) then
        return false
    end
    if type(ProEnchantersOptions.ignoredplayers) ~= "table" then
        ProEnchantersOptions.ignoredplayers = {}
    end
    table.insert(ProEnchantersOptions.ignoredplayers, name)
    return true
end

function PERemoveIgnoredPlayer(name)
    local key = PEIgnoreKey(name)
    local list = ProEnchantersOptions and ProEnchantersOptions.ignoredplayers
    if key == "" or type(list) ~= "table" then
        return
    end
    for i = #list, 1, -1 do
        if PEIgnoreKey(list[i]) == key then
            table.remove(list, i)
        end
    end
end

-- Text for the Ignored Players box: "Name One, Name Two"
function SetIgnoredPlayersEditBox()
    local names = {}
    for _, name in ipairs((ProEnchantersOptions and ProEnchantersOptions.ignoredplayers) or {}) do
        if name ~= "" then
            table.insert(names, name)
        end
    end
    return table.concat(names, ", ")
end

-- The Ignored Players box -> the saved list (an empty box ignores nobody)
function PESetIgnoredPlayersFromText(text)
    ProEnchantersOptions.ignoredplayers = {}
    for name in tostring(text or ""):gmatch("[^,]+") do
        PEAddIgnoredPlayer(name)
    end
end

-- Redraw the Filtered Words and Ignored Players boxes after the lists changed somewhere else
function PERefreshIgnoreBoxes()
    if ProEnchantersTriggersFrame and ProEnchantersTriggersFrame.FilteredWords then
        ProEnchantersTriggersFrame.FilteredWords:SetText(SetFilteredEditBox())
    end
    if ProEnchantersIgnoredPlayersFrame and ProEnchantersIgnoredPlayersFrame.IgnoredPlayers then
        ProEnchantersIgnoredPlayersFrame.IgnoredPlayers:SetText(SetIgnoredPlayersEditBox())
    end
    if PEUpdateGlobalIgnoreText then
        PEUpdateGlobalIgnoreText()
    end
end

-- "Make temp ignores permanent" (Ignored Players window): the right-click menu, popup Ignore button
-- and /peignore then add to the Ignored Players list for good instead of until the next login
function PEIgnoresArePermanent()
    return ProEnchantersOptions ~= nil and ProEnchantersOptions["PermanentIgnores"] == true
end

-- For messages: "temp ignore list" or "Ignored Players list"
function PEIgnoreListWord()
    return PEIgnoresArePermanent() and "Ignored Players list" or "temp ignore list"
end

-- Before 14.0, a filter word starting with a capital letter was a player name. Those names move to
-- Ignored Players once, on the first load of this version. All-capital words ("LFG", "WTS") and words
-- with filter symbols ([ ] * ^ $ % { }) stay filters: they were never matched as names anyway.
function PELooksLikeOldFilterName(word)
    if type(word) ~= "string" or not string.find(word, "^%u") then
        return false
    end
    if string.find(word, "[%[%]%*%^%$%%{}]") then
        return false
    end
    return string.find(word, "%l") ~= nil
end

function PEMoveNamesFromFilters()
    local filters = ProEnchantersOptions.filteredwords
    if type(filters) ~= "table" then
        return 0
    end
    local tempIgnored = {}
    for _, name in ipairs(ProEnchantersOptions.tempignore or {}) do
        tempIgnored[PEIgnoreKey(name)] = true
    end
    local kept, moved = {}, {}
    local removedAny = false
    for _, word in ipairs(filters) do
        if PELooksLikeOldFilterName(word) then
            removedAny = true
            -- temp ignores are cleared on every load anyway, they do not become permanent
            if not tempIgnored[PEIgnoreKey(word)] and PEAddIgnoredPlayer(word) then
                table.insert(moved, word)
            end
        else
            table.insert(kept, word)
        end
    end
    if removedAny then
        if #kept == 0 then
            -- the list only held names: keep it from refilling with the default filters
            table.insert(kept, "potential customer filters disabled - remove this sentence and add a word to re-enable")
        end
        ProEnchantersOptions.filteredwords = kept
    end
    if #moved > 0 then
        print("|cFF800080ProEnchanters|r: moved " .. #moved .. " player name" .. (#moved == 1 and "" or "s") ..
            " from your Filtered Words to the new Ignored Players list (Settings > Invites): " ..
            table.concat(moved, ", "))
    end
    return #moved
end

-- Filters are compared with the message in lower case, so "LFG" or "Wts" in the Filtered Words box work
-- the same as "lfg" / "wts". Pattern codes like %S or %W stay as typed.
function PELowerFilterWord(word)
    return (string.gsub(word, "(%%?)(%a)", function(escape, letter)
        if escape ~= "" then
            return escape .. letter
        end
        return string.lower(letter)
    end))
end

-- Chat links down to the words the player sees, so triggers and filters check what is on screen:
--   "lf|cff71d5ff|Hspell:13898|h[Enchant Weapon - Fiery Weapon]|h|r"  ->  "lf Enchant Weapon - Fiery Weapon"
-- Profession links ([Enchanting] from another enchanter's ad) are dropped entirely.
-- Colour codes (|cffxxxxxx, |cnIQ3:, |r) and icons (|T...|t) go, each link keeps only its text without the
-- [ ], with a space before and after it only where there is not one already (start/end of the message,
-- or a space typed next to the link). Messages without links come back exactly as they were.
-- A profession book link: "|Htrade:...|h[Enchanting]|h", or any link shown as just "[Enchanting]"
-- (in the client's language too)
function PEIsProfessionLink(linkData, shown)
    if type(linkData) == "string" and string.find(linkData, "^trade:") then
        return true
    end
    local lowered = string.lower(tostring(shown or ""))
    if lowered == "enchanting" then
        return true
    end
    local localName = PEenchantingLocales and PEenchantingLocales["Enchanting"]
        and PEenchantingLocales["Enchanting"][LocalLanguage or "English"]
    return type(localName) == "string" and lowered == string.lower(localName)
end

function PEStripChatLinks(msg)
    if type(msg) ~= "string" or not string.find(msg, "|", 1, true) then
        return msg
    end
    local text = msg
    text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|cn[^:|]*:", "")
    text = string.gsub(text, "|r", "")
    text = string.gsub(text, "|T.-|t", "\1")
    text = string.gsub(text, "|H(.-)|h(.-)|h", function(linkData, shown)
        shown = string.match(shown, "^%[(.*)%]$") or shown
        -- profession links ("[Enchanting]" from another enchanter advertising) are not customer words
        if PEIsProfessionLink(linkData, shown) then
            return "\1"
        end
        return "\1" .. shown .. "\1"
    end)
    -- the added spaces: none at the very start/end, none next to a space already there
    text = string.gsub(text, "^\1+", "")
    text = string.gsub(text, "\1+$", "")
    text = string.gsub(text, "(%s)\1+", "%1")
    text = string.gsub(text, "\1+(%s)", "%1")
    text = string.gsub(text, "\1+", " ")
    return text
end

-- ============================================================================
-- Experimental filters (Triggers and Filters window, both off by default)
--   * "Filter requests that are likely from other cities": phrases naming the other major cities of your
--     faction ("in uc", "lf tb", "undercity"), based on the last major city you were in
--   * "Filter requests from enchants I do not have learned": phrases for enchants that are not synced on
--     this character ("crusader", "lesser agility cloak", "cloak 3 agi"), only those that cannot also
--     describe an enchant you DO have
-- They are worked out when needed and never saved into your Filtered Words, so turning an option off
-- takes away only these. Matching is on whole words, after links and punctuation are taken out.
-- ============================================================================

-- "Lf [Enchant Cloak - Lesser Agility]!!" -> " lf enchant cloak lesser agility "
function PEPhraseNormalize(text)
    text = string.lower(PEStripChatLinks(tostring(text or "")))
    text = string.gsub(text, "'", "")
    text = string.gsub(text, "[%p%s]+", " ")
    return " " .. strtrim(text) .. " "
end

local function PEPhraseKey(text)
    return strtrim(PEPhraseNormalize(text))
end

PE_EXP_CITIES = {
    { key = "orgrimmar", name = "Orgrimmar", faction = "Horde", maps = { 1454 },
      abbrevs = { "org" }, full = { "orgrimmar", "orgrimar" } },
    { key = "undercity", name = "Undercity", faction = "Horde", maps = { 1458 },
      abbrevs = { "uc" }, full = { "undercity", "under city" } },
    { key = "thunderbluff", name = "Thunder Bluff", faction = "Horde", maps = { 1456 },
      abbrevs = { "tb" }, full = { "thunder bluff", "thunderbluff" } },
    { key = "stormwind", name = "Stormwind", faction = "Alliance", maps = { 1453 },
      abbrevs = { "sw" }, full = { "stormwind", "storm wind", "stormwind city" } },
    { key = "ironforge", name = "Ironforge", faction = "Alliance", maps = { 1455 },
      -- "if" is an everyday word: only the combinations that cannot be read another way
      abbrevs = { "if" }, safeOnly = true, full = { "ironforge", "iron forge" } },
    { key = "darnassus", name = "Darnassus", faction = "Alliance", maps = { 1457 },
      abbrevs = { "darn" }, full = { "darnassus", "darnasus" } },
}

-- The phrases that point at one city
function PECityPhrases(city)
    local list = {}
    for _, word in ipairs(city.full) do
        table.insert(list, word)
    end
    for _, abbrev in ipairs(city.abbrevs) do
        local forms = city.safeOnly and { "in %s", "%s ench", "%s enchanter", "%s enchant" }
            or { "in %s", "lf %s", "%s ench", "%s enchanter", "%s enchant", "ench %s", "enchanter %s" }
        for _, form in ipairs(forms) do
            table.insert(list, string.format(form, abbrev))
        end
    end
    return list
end

-- The major city you are standing in, nil outside them
function PEGetCurrentMajorCity()
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if mapID then
        for _, city in ipairs(PE_EXP_CITIES) do
            for _, id in ipairs(city.maps) do
                if id == mapID then
                    return city
                end
            end
        end
    end
    -- by name too (English clients), in case the map numbers differ
    local zone = string.lower((GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "")
    for _, city in ipairs(PE_EXP_CITIES) do
        for _, word in ipairs(city.full) do
            if zone == word then
                return city
            end
        end
    end
    return nil
end

local function PECityByKey(key)
    for _, city in ipairs(PE_EXP_CITIES) do
        if city.key == key then
            return city
        end
    end
end

-- The other cities of your faction, based on the last major city you were in (nil before you have been in one)
function PEOtherCities()
    local here = ProEnchantersCharOptions and PECityByKey(ProEnchantersCharOptions["LastMajorCity"])
    if not here then
        return nil, nil
    end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local others = {}
    for _, city in ipairs(PE_EXP_CITIES) do
        if city ~= here and (faction == nil or city.faction == faction) then
            table.insert(others, city)
        end
    end
    return here, others
end

-- ---- enchants you have not learned ----

local PE_EXP_SLOT_WORDS = {
    ["Bracer"] = { "bracer", "bracers", "wrist" },
    ["Boots"] = { "boots", "boot", "feet" },
    ["Chest"] = { "chest" },
    ["Cloak"] = { "cloak", "back" },
    ["Gloves"] = { "gloves", "glove", "hands" },
    ["Shield"] = { "shield" },
    ["Weapon"] = { "weapon", "wep", "1h" },
    ["2H Weapon"] = { "2h", "2h weapon", "two hand" },
    ["Off-Hand"] = { "offhand", "off hand" },
    ["Necklace"] = { "necklace", "neck" },
}
local PE_EXP_STAT_WORDS = {
    agi = { "agi", "agility" }, str = { "str", "strength" }, stam = { "stam", "stamina" },
    int = { "int", "intellect" }, spirit = { "spirit", "spi" }, ["all stats"] = { "all stats", "stats" },
    def = { "def", "defense" }, armor = { "armor" }, dmg = { "dmg", "damage" },
    ["spell power"] = { "spell power" }, ["spell dmg"] = { "spell dmg", "spell damage" },
}
-- names that are only a stat ("Lesser Agility") never stand alone; neither do everyday words
local PE_EXP_NOT_ALONE = {
    agility = true, strength = true, stamina = true, intellect = true, spirit = true, stats = true,
    deflection = true, deflect = true, defense = true, protection = true, striking = true, impact = true,
    resistance = true, regeneration = true, speed = true, haste = true, threat = true, dodge = true,
    block = true, stealth = true, recovery = true, insight = true, revelation = true, wisdom = true,
    absorption = true, power = true,
}

-- Every phrase a request for this enchant could use
function PEEnchantPhrases(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    if not info or type(info.name) ~= "string" then
        return {}, {}
    end
    local slot, short = string.match(info.name, "^Enchant (.-) %- (.+)$")
    if not slot then
        return {}, {}
    end
    local slotWords = PE_EXP_SLOT_WORDS[slot] or { string.lower(slot) }
    local name = PEPhraseKey(short)
    local names = { name }
    local withoutWeapon = string.match(name, "^(.+) weapon$")
    if withoutWeapon then
        table.insert(names, withoutWeapon) -- "fiery weapon" -> "fiery"
    end
    if name == "winters might" then
        table.insert(names, "winter might")
    elseif name == "lifestealing" then
        table.insert(names, "lifesteal")
    end
    local phrases, alone = {}, {}
    for _, n in ipairs(names) do
        for _, w in ipairs(slotWords) do
            -- not "weapon fiery weapon": the slot word is already in the name
            if not string.find(" " .. n .. " ", " " .. w .. " ", 1, true) then
                table.insert(phrases, w .. " " .. n)
                table.insert(phrases, n .. " " .. w)
            end
        end
        local lastWord = string.match(n, "(%S+)$")
        if not PE_EXP_NOT_ALONE[lastWord] and #n >= 4 then
            table.insert(alone, n)
        end
    end
    -- single stat enchants: "cloak 3 agi", "3 agi cloak"
    local value, stat = string.match(info.stats or "", "^%s*%(%+?(%d+)%%?%s+([^,%(%)]+)%)%s*$")
    stat = stat and PEPhraseKey(stat)
    -- one plain stat only ("+7 Agi", "+12 Fire Res"), not "+40 Fire Dmg On Melee Hit"
    if value and select(2, string.gsub(stat, "%S+", "")) <= 2 then
        local statWords = PE_EXP_STAT_WORDS[stat]
        if not statWords then
            statWords = { stat }
            local element = string.match(stat, "^(%a+) res$")
            if element then
                statWords = { stat, element .. " resist", element .. " resistance" }
            end
        end
        for _, w in ipairs(slotWords) do
            for _, sw in ipairs(statWords) do
                table.insert(phrases, w .. " " .. value .. " " .. sw)
                table.insert(phrases, value .. " " .. sw .. " " .. w)
            end
        end
    end
    return phrases, alone
end

-- Shorter ways people name an enchant: its slot with the end of its name ("Superior Stamina" bracer ->
-- "bracer stamina", "stamina bracer"). Such a request could mean any stamina bracer, so these only ever
-- count as "might be this enchant", never as "surely this enchant".
function PEEnchantLooseForms(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    local slot, short = string.match(info and info.name or "", "^Enchant (.-) %- (.+)$")
    if not slot then
        return {}
    end
    local slotWords = PE_EXP_SLOT_WORDS[slot] or { string.lower(slot) }
    local words = {}
    for word in string.gmatch(PEPhraseKey(short), "%S+") do
        table.insert(words, word)
    end
    local forms = {}
    for i = 2, #words do
        local tail = table.concat(words, " ", i)
        for _, w in ipairs(slotWords) do
            table.insert(forms, w .. " " .. tail)
            table.insert(forms, tail .. " " .. w)
        end
    end
    return forms
end

-- Every run of whole words inside a phrase: "greater agility gloves" -> "greater", "agility gloves", ...
local function PEAddWordRuns(set, phrase)
    local words = {}
    for word in string.gmatch(phrase, "%S+") do
        table.insert(words, word)
    end
    for i = 1, #words do
        local run = words[i]
        set[run] = true
        for j = i + 1, #words do
            run = run .. " " .. words[j]
            set[run] = true
        end
    end
end

-- Learned = what the character actually knows, not the enchant buttons that are showing: on WoW Forever
-- a learned recipe is a known spell (IsPlayerSpell, the same check the recipe sync uses), so a new player
-- whose buttons all still show can filter the enchants they do not know yet. Clients without that check
-- fall back to the synced enchant list.
function PECanReadLearnedEnchants()
    return WOW_PROJECT_ID == 18 and IsPlayerSpell ~= nil
end

function PEIsEnchantLearned(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    if PECanReadLearnedEnchants() then
        return info ~= nil and info.spell_id ~= nil and IsPlayerSpell(info.spell_id) == true
    end
    return not (ProEnchantersCharOptions and ProEnchantersCharOptions.filters
        and ProEnchantersCharOptions.filters[key] == false)
end

-- Phrases for the enchants this character has not learned, each one checked against everything
-- the learned enchants could be called. Returns the phrases and how many enchants they cover.
function PEBuildUnlearnedPhrases()
    local learned, unlearned = {}, {}
    for key in pairs(CombinedEnchants or {}) do
        if PEIsEnchantLearned(key) then
            table.insert(learned, key)
        else
            table.insert(unlearned, key)
        end
    end
    if #unlearned == 0 then
        return {}, 0
    end
    -- what a request for something you CAN do might contain
    local taken = {}
    for _, key in ipairs(learned) do
        local phrases, alone = PEEnchantPhrases(key)
        for _, phrase in ipairs(phrases) do PEAddWordRuns(taken, phrase) end
        for _, phrase in ipairs(alone) do PEAddWordRuns(taken, phrase) end
        for _, phrase in ipairs(PEEnchantLooseForms(key)) do PEAddWordRuns(taken, phrase) end
        local info = CombinedEnchants[key]
        PEAddWordRuns(taken, PEPhraseKey(info.name))
        PEAddWordRuns(taken, PEPhraseKey(info.stats or ""))
    end
    -- a name standing alone must not be part of any other enchant's name or stats either
    local everyName = {}
    for key, info in pairs(CombinedEnchants) do
        local short = string.match(info.name or "", " %- (.+)$")
        everyName[key] = " " .. PEPhraseKey(short or "") .. " " .. PEPhraseKey(info.stats or "") .. " "
    end
    local result, seen, covered = {}, {}, 0
    table.sort(unlearned)
    for _, key in ipairs(unlearned) do
        local phrases, alone = PEEnchantPhrases(key)
        local any = false
        for _, phrase in ipairs(phrases) do
            if not taken[phrase] and not seen[phrase] then
                seen[phrase] = true
                table.insert(result, phrase)
                any = true
            end
        end
        for _, phrase in ipairs(alone) do
            local unique = not taken[phrase] and not seen[phrase]
            if unique then
                for otherKey, text in pairs(everyName) do
                    if otherKey ~= key and string.find(text, " " .. phrase .. " ", 1, true) then
                        unique = false
                        break
                    end
                end
            end
            if unique then
                seen[phrase] = true
                table.insert(result, phrase)
                any = true
            end
        end
        if any then
            covered = covered + 1
        end
    end
    return result, covered
end

-- What is in use right now: { phrase -> "city"/"enchant" }, the longest phrase in words, and the lists
-- for the window. Rebuilt when the options, the city or the synced enchants change.
PE_EXP_CACHE = { signature = nil }

local function PEExpSignature()
    local parts = {}
    local options = ProEnchantersOptions or {}
    parts[1] = tostring(options["ExpCityFilters"] == true) .. tostring(options["ExpUnlearnedFilters"] == true)
    parts[2] = tostring(ProEnchantersCharOptions and ProEnchantersCharOptions["LastMajorCity"])
    parts[3] = tostring(UnitFactionGroup and UnitFactionGroup("player"))
    if options["ExpUnlearnedFilters"] == true then
        -- which enchants are unlearned right now (a recipe learned since changes this)
        local off = {}
        for key in pairs(CombinedEnchants or {}) do
            if not PEIsEnchantLearned(key) then
                table.insert(off, key)
            end
        end
        table.sort(off)
        parts[4] = table.concat(off, ",")
    end
    return table.concat(parts, "|")
end

function PEGetExperimentalFilters()
    local now = GetTime and GetTime() or 0
    local cache = PE_EXP_CACHE
    if cache.signature and cache.checkedAt and now - cache.checkedAt < 5 then
        return cache
    end
    cache.checkedAt = now
    local signature = PEExpSignature()
    if signature == cache.signature then
        return cache
    end
    local lookup, maxWords = {}, 0
    local cityList, enchantList, covered = {}, {}, 0
    local options = ProEnchantersOptions or {}
    local here, others
    if options["ExpCityFilters"] == true then
        here, others = PEOtherCities()
        for _, city in ipairs(others or {}) do
            for _, phrase in ipairs(PECityPhrases(city)) do
                if not lookup[phrase] then
                    lookup[phrase] = "city"
                    table.insert(cityList, phrase)
                end
            end
        end
    end
    if options["ExpUnlearnedFilters"] == true then
        enchantList, covered = PEBuildUnlearnedPhrases()
        for _, phrase in ipairs(enchantList) do
            lookup[phrase] = lookup[phrase] or "enchant"
        end
    end
    for phrase in pairs(lookup) do
        local words = select(2, string.gsub(phrase, "%S+", ""))
        if words > maxWords then
            maxWords = words
        end
    end
    cache.signature = signature
    cache.lookup, cache.maxWords = lookup, maxWords
    cache.here, cache.others = here, others
    cache.cityList, cache.enchantList, cache.covered = cityList, enchantList, covered
    return cache
end

-- The first phrase of lookup (phrase -> kind) found as whole words in msg, and its kind
function PEPhraseLookupMatch(msg, lookup, maxWords)
    if not lookup or not maxWords or maxWords == 0 then
        return nil
    end
    local words = {}
    for word in string.gmatch(PEPhraseNormalize(msg), "%S+") do
        table.insert(words, word)
    end
    for i = 1, #words do
        local run = words[i]
        local kind = lookup[run]
        if kind then
            return run, kind
        end
        for j = i + 1, math.min(#words, i + maxWords - 1) do
            run = run .. " " .. words[j]
            kind = lookup[run]
            if kind then
                return run, kind
            end
        end
    end
    return nil
end

-- The experimental phrase found in a message (and "city"/"enchant"), or nil
function PEExperimentalFilterMatch(msg)
    local options = ProEnchantersOptions or {}
    if options["ExpCityFilters"] ~= true and options["ExpUnlearnedFilters"] ~= true then
        return nil
    end
    local cache = PEGetExperimentalFilters()
    return PEPhraseLookupMatch(msg, cache.lookup, cache.maxWords)
end

-- ---- experimental triggers: enchants you HAVE learned ----
-- The other way round from the filters: a phrase for a learned enchant is only used when it cannot be
-- part of how someone would ask for an enchant you have NOT learned, so it only triggers when the request
-- is surely for something you can do ("lf crusader", "lesser agility cloak", "bracer 9 stam").
-- skip (optional): enchant keys left out of the result (they still count as learned, so they are not "taken")
function PEBuildLearnedTriggerPhrases(skip)
    local learned, unlearned = {}, {}
    for key in pairs(CombinedEnchants or {}) do
        if PEIsEnchantLearned(key) then
            table.insert(learned, key)
        else
            table.insert(unlearned, key)
        end
    end
    if #learned == 0 then
        return {}, 0
    end
    -- what a request for something you CANNOT do might contain
    local taken = {}
    for _, key in ipairs(unlearned) do
        local phrases, alone = PEEnchantPhrases(key)
        for _, phrase in ipairs(phrases) do PEAddWordRuns(taken, phrase) end
        for _, phrase in ipairs(alone) do PEAddWordRuns(taken, phrase) end
        for _, phrase in ipairs(PEEnchantLooseForms(key)) do PEAddWordRuns(taken, phrase) end
        local info = CombinedEnchants[key]
        PEAddWordRuns(taken, PEPhraseKey(info.name))
        PEAddWordRuns(taken, PEPhraseKey(info.stats or ""))
    end
    local result, seen, covered = {}, {}, 0
    table.sort(learned)
    for _, key in ipairs(learned) do
        local phrases, alone = PEEnchantPhrases(key)
        if skip and skip[key] then
            phrases, alone = {}, {}
        end
        local any = false
        for _, list in ipairs({ phrases, alone }) do
            for _, phrase in ipairs(list) do
                if not taken[phrase] and not seen[phrase] then
                    seen[phrase] = true
                    table.insert(result, phrase)
                    any = true
                end
            end
        end
        if any then
            covered = covered + 1
        end
    end
    return result, covered
end

PE_EXT_CACHE = { signature = nil }

function PEGetExperimentalTriggers()
    local now = GetTime and GetTime() or 0
    local cache = PE_EXT_CACHE
    if cache.signature and cache.checkedAt and now - cache.checkedAt < 5 then
        return cache
    end
    cache.checkedAt = now
    local off = {}
    for key in pairs(CombinedEnchants or {}) do
        if not PEIsEnchantLearned(key) then
            table.insert(off, key)
        end
    end
    table.sort(off)
    local signature = table.concat(off, ",")
    if signature == cache.signature then
        return cache
    end
    local list, covered = PEBuildLearnedTriggerPhrases()
    local lookup, maxWords = {}, 0
    for _, phrase in ipairs(list) do
        lookup[phrase] = "learned"
        local words = select(2, string.gsub(phrase, "%S+", ""))
        if words > maxWords then
            maxWords = words
        end
    end
    cache.signature, cache.list, cache.covered, cache.lookup, cache.maxWords = signature, list, covered, lookup, maxWords
    return cache
end

function PEExperimentalTriggerMatch(msg)
    if not (ProEnchantersOptions and ProEnchantersOptions["ExpLearnedTriggers"] == true) then
        return nil
    end
    local cache = PEGetExperimentalTriggers()
    return PEPhraseLookupMatch(msg, cache.lookup, cache.maxWords)
end

-- Your trigger words, plus one entry for the experimental triggers when that option is on
-- (checked last, by PEMsgCheck, after your own words)
PE_EXP_TRIGGER_WORD = "experimental learned enchant triggers"
-- ---------------------------------------------------------------------------
-- Enchant Specific Triggers (Triggers and Filters > Enchant Specific Triggers)
--
-- Rows in ProEnchantersOptions.enchantTriggers:
--   { enchant = "ENCH...", message = "Hey CUSTOMER, I have ENCHANT ready to go, sending an invite now",
--     triggers = { "fiery", "firey weap" } }
-- They are checked before the Trigger Words and the experimental triggers. When one matches:
--   * the customer is whispered the row's message instead of the Auto Invite Msg
--     (CUSTOMER = their name, ENCHANT = the enchant's spell link), with auto invite and with the pop up;
--   * the enchant is added to the requested enchants of their work order when it opens.
-- Only rows for enchants this character has learned are used.
-- ---------------------------------------------------------------------------
PE_SPECIFIC_TRIGGER_WORD = "enchant specific triggers"
PE_SPECIFIC_DEFAULT_MSG = "Hey CUSTOMER, I have ENCHANT ready to go, sending an invite now"
PE_SPECIFIC_PENDING_SECONDS = 900 -- a matched request is remembered for 15 minutes (or until its work order opens)
PE_SPECIFIC_PENDING = {}

function PEGetEnchantTriggers()
    if not ProEnchantersOptions then
        return {}
    end
    if type(ProEnchantersOptions.enchantTriggers) ~= "table" then
        ProEnchantersOptions.enchantTriggers = {}
    end
    return ProEnchantersOptions.enchantTriggers
end

-- "fiery, Firey Weap" -> { "fiery", "firey weap" } (lower case the same way as the other word lists)
function PEParseEnchantTriggerWords(text)
    local words = {}
    for word in string.gmatch(text or "", "[^,]+") do
        word = word:match("^%s*(.-)%s*$")
        if word ~= "" then
            table.insert(words, PELowerFilterWord(word))
        end
    end
    return words
end

function PEHasEnchantTriggers()
    if not ProEnchantersOptions then
        return false
    end
    if type(ProEnchantersOptions.enchantTriggers) == "table" then
        for _, row in ipairs(ProEnchantersOptions.enchantTriggers) do
            if row.enchant and type(row.triggers) == "table" and #row.triggers > 0 then
                return true
            end
        end
    end
    if PEFavoriteTriggersOn() then
        return PEGetFavoriteTriggers().maxWords > 0
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Generated Enchant Specific Triggers for favorite enchants
-- ("Experimental: Build specific triggers list for favorite enchants", off by default)
--
-- Every favorite this character has learned gets a line with the default message and the phrases that
-- can only mean that one enchant (no other enchant, learned or not, has the same words in its name,
-- stats or short forms). Your own lines are never changed: a favorite with a line of yours uses yours.
-- Worked out from the current favorites, not saved; checked after your own lines.
-- ---------------------------------------------------------------------------
PE_FAV_TRIGGER_CACHE = { signature = nil }
PE_ENCHANT_RUN_OWNERS = nil

function PEFavoriteTriggersOn()
    return ProEnchantersOptions ~= nil and ProEnchantersOptions["ExpFavoriteTriggers"] == true
end

-- How many enchants each run of words could mean (the enchant list does not change, so worked out once)
function PEGetEnchantRunOwners()
    if PE_ENCHANT_RUN_OWNERS then
        return PE_ENCHANT_RUN_OWNERS
    end
    local owners = {}
    for key, info in pairs(CombinedEnchants or {}) do
        local runs = {}
        local phrases, alone = PEEnchantPhrases(key)
        for _, phrase in ipairs(phrases) do PEAddWordRuns(runs, phrase) end
        for _, phrase in ipairs(alone) do PEAddWordRuns(runs, phrase) end
        for _, phrase in ipairs(PEEnchantLooseForms(key)) do PEAddWordRuns(runs, phrase) end
        PEAddWordRuns(runs, PEPhraseKey(info.name or ""))
        PEAddWordRuns(runs, PEPhraseKey(info.stats or ""))
        for run in pairs(runs) do
            owners[run] = (owners[run] or 0) + 1
        end
    end
    PE_ENCHANT_RUN_OWNERS = owners
    return owners
end

-- Favorites this character has learned, by name
function PEGetLearnedFavoriteKeys()
    local keys = {}
    for key, isFavorite in pairs((ProEnchantersOptions and ProEnchantersOptions.favorites) or {}) do
        if isFavorite == true and CombinedEnchants and CombinedEnchants[key] and PEIsEnchantLearned(key) then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(a, b)
        return CombinedEnchants[a].name < CombinedEnchants[b].name
    end)
    return keys
end

-- cache.rows: one per learned favorite without a line of yours ({ enchant, message, triggers, generated = true })
-- cache.own: learned favorites that use your own line instead
function PEGetFavoriteTriggers()
    local now = GetTime and GetTime() or 0
    local cache = PE_FAV_TRIGGER_CACHE
    if cache.signature and cache.checkedAt and now - cache.checkedAt < 5 then
        return cache
    end
    cache.checkedAt = now
    local favorites = PEGetLearnedFavoriteKeys()
    local own = {}
    for _, row in ipairs(PEGetEnchantTriggers()) do
        if row.enchant then
            own[row.enchant] = true
        end
    end
    local parts = {}
    for _, key in ipairs(favorites) do
        parts[#parts + 1] = key .. (own[key] and "*" or "")
    end
    local signature = table.concat(parts, ",")
    if signature == cache.signature then
        return cache
    end
    local owners = PEGetEnchantRunOwners()
    local rows, ownKeys, lookup, maxWords = {}, {}, {}, 0
    for _, key in ipairs(favorites) do
        if own[key] then
            ownKeys[#ownKeys + 1] = key
        else
            local phrases, alone = PEEnchantPhrases(key)
            local words, seen = {}, {}
            for _, list in ipairs({ alone, phrases }) do
                for _, phrase in ipairs(list) do
                    if owners[phrase] == 1 and not seen[phrase] then
                        seen[phrase] = true
                        words[#words + 1] = phrase
                    end
                end
            end
            local row = { enchant = key, message = PE_SPECIFIC_DEFAULT_MSG, triggers = words, generated = true }
            rows[#rows + 1] = row
            for _, phrase in ipairs(words) do
                lookup[phrase] = row
                local count = select(2, string.gsub(phrase, "%S+", ""))
                if count > maxWords then
                    maxWords = count
                end
            end
        end
    end
    cache.signature, cache.rows, cache.own, cache.lookup, cache.maxWords = signature, rows, ownKeys, lookup, maxWords
    return cache
end

local function PESpecificNameKey(name)
    name = string.lower(name or "")
    name = string.gsub(name, "^enchant ", "")
    return name
end

-- Typed text -> enchant key: the full name in any letter case, with or without "Enchant " in front.
-- When two enchants share a name, the learned one wins.
function PEFindEnchantKeyByName(text)
    if type(text) ~= "string" then
        return nil
    end
    local want = PESpecificNameKey(text:match("^%s*(.-)%s*$"))
    if want == "" then
        return nil
    end
    local found
    for key, info in pairs(CombinedEnchants or {}) do
        if PESpecificNameKey(info.name) == want then
            if PEIsEnchantLearned(key) then
                return key
            end
            found = found or key
        end
    end
    return found
end

-- Learned enchants whose name or stats contain every typed word, by name. For the search list.
function PESearchLearnedEnchants(text, limit)
    local words = {}
    for word in string.gmatch(string.lower(text or ""), "%S+") do
        words[#words + 1] = word
    end
    local results = {}
    for key, info in pairs(CombinedEnchants or {}) do
        if info.name and PEIsEnchantLearned(key) then
            local haystack = string.lower(info.name .. " " .. (info.stats or ""))
            local ok = true
            for _, word in ipairs(words) do
                if not string.find(haystack, word, 1, true) then
                    ok = false
                    break
                end
            end
            if ok then
                results[#results + 1] = key
            end
        end
    end
    table.sort(results, function(a, b)
        return CombinedEnchants[a].name < CombinedEnchants[b].name
    end)
    if limit then
        for i = #results, limit + 1, -1 do
            results[i] = nil
        end
    end
    return results
end

-- The row whose trigger word is found in msg (same rules as the Trigger Words). When words from
-- several rows are found the longest word wins ("crusader weapon" before "weapon"). Your own lines
-- first; only when none matches, the lines generated for your favorites (when that option is on).
function PEMatchEnchantTrigger(msg, author2)
    if not PEHasEnchantTriggers() or type(msg) ~= "string" then
        return nil
    end
    local best, bestWord
    for _, row in ipairs(PEGetEnchantTriggers()) do
        if row.enchant and CombinedEnchants and CombinedEnchants[row.enchant] and PEIsEnchantLearned(row.enchant) then
            for _, word in ipairs(row.triggers or {}) do
                if word ~= "" and word ~= PE_SPECIFIC_TRIGGER_WORD and (not bestWord or #word > #bestWord) then
                    if PEMsgCheck(msg, author2 or "", word) == "passed" then
                        best, bestWord = row, word
                    end
                end
            end
        end
    end
    -- none of your own lines: the lines generated for your favorites
    if not best and PEFavoriteTriggersOn() then
        local cache = PEGetFavoriteTriggers()
        local phrase, row = PEPhraseLookupMatch(msg, cache.lookup, cache.maxWords)
        if phrase and type(row) == "table" then
            return row, phrase
        end
    end
    return best, bestWord
end

-- What a matched customer is waiting for, by name without realm
function PESetSpecificPending(name, row)
    local key = PEIgnoreKey(name)
    if key == "" then
        return
    end
    if row and row.enchant then
        PE_SPECIFIC_PENDING[key] = { enchant = row.enchant, message = row.message, at = GetTime() }
    else
        PE_SPECIFIC_PENDING[key] = nil
    end
end

function PEGetSpecificPending(name)
    local key = PEIgnoreKey(name)
    local pending = PE_SPECIFIC_PENDING[key]
    if pending and GetTime() - (pending.at or 0) > PE_SPECIFIC_PENDING_SECONDS then
        PE_SPECIFIC_PENDING[key] = nil
        return nil
    end
    return pending
end

-- The row's message with CUSTOMER and ENCHANT filled in
function PEFillEnchantTriggerMessage(template, shownName, enchantKey)
    if not template or template == "" then
        template = PE_SPECIFIC_DEFAULT_MSG
    end
    local text = string.gsub(template, "CUSTOMER", (string.gsub(tostring(shownName or ""), "%%", "%%%%")))
    local link = PEGetEnchantLink(enchantKey)
    text = string.gsub(text, "ENCHANT%f[^%u]", (string.gsub(tostring(link), "%%", "%%%%")))
    return text
end

-- The whisper a customer gets when invited: their enchant's message when they asked through an
-- Enchant Specific Trigger, otherwise the Auto Invite Msg. shownName is what CUSTOMER becomes.
function PEInviteMessageFor(name, shownName)
    shownName = shownName or name
    local pending = PEGetSpecificPending(name)
    if pending then
        return PEFillEnchantTriggerMessage(pending.message, shownName, pending.enchant)
    end
    return (string.gsub(AutoInviteMsg or "", "CUSTOMER", (string.gsub(tostring(shownName or ""), "%%", "%%%%"))))
end

-- Adds the waiting enchant to the customer's open work order (once). Without an open work order the
-- request keeps waiting; CreateCusWorkOrder calls this when it opens one (or finds one already open).
function PEApplySpecificPending(customerName)
    if not customerName then
        return
    end
    local pending = PEGetSpecificPending(customerName)
    if not pending then
        return
    end
    local key = pending.enchant
    if not (CombinedEnchants and CombinedEnchants[key]) then
        PE_SPECIFIC_PENDING[PEIgnoreKey(customerName)] = nil
        return
    end
    if pending.applied then
        return
    end
    local wanted = PEIgnoreKey(customerName)
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        local woName = frameInfo.Frame and frameInfo.Frame.customerName
        if not frameInfo.Completed and woName and PEIgnoreKey(woName) == wanted then
            -- kept (marked applied) so the invite whisper that may still be on its way uses this enchant's message
            pending.applied = true
            for _, enchantID in ipairs(frameInfo.Enchants or {}) do
                if enchantID == key then
                    return
                end
            end
            AddRequestedEnchant(woName, key)
            return true
        end
    end
end

-- Trigger word lists for the trade/LFG/... loops: the Enchant Specific Triggers first (when there are
-- any), then your own Trigger Words, then the experimental triggers when that option is on.
-- PEMsgCheck turns the two placeholder words into those checks.
function PEGetTriggerWordList()
    local words = ProEnchantersOptions and ProEnchantersOptions.triggerwords or {}
    local specific = PEHasEnchantTriggers()
    local experimental = ProEnchantersOptions and ProEnchantersOptions["ExpLearnedTriggers"] == true
    if not specific and not experimental then
        return words
    end
    local list = {}
    if specific then
        list[1] = PE_SPECIFIC_TRIGGER_WORD
    end
    for _, word in ipairs(words) do
        list[#list + 1] = word
    end
    if experimental then
        list[#list + 1] = PE_EXP_TRIGGER_WORD
    end
    return list
end

-- Arriving in a major city: remember it, and warn about your own filters that would now
-- filter customers asking for the city you are in
PE_EXP_WARNED = {}
function PEUpdateCurrentCity()
    if not ProEnchantersCharOptions then
        return
    end
    local city = PEGetCurrentMajorCity()
    if not city then
        return
    end
    local changed = ProEnchantersCharOptions["LastMajorCity"] ~= city.key
    ProEnchantersCharOptions["LastMajorCity"] = city.key
    if PEUpdateExperimentalText then
        PEUpdateExperimentalText()
    end
    if not (ProEnchantersOptions and ProEnchantersOptions["ExpCityFilters"] == true) then
        return
    end
    if PE_EXP_WARNED[city.key] and not changed then
        return
    end
    PE_EXP_WARNED[city.key] = true
    local hits, seen = {}, {}
    for _, phrase in ipairs(PECityPhrases(city)) do
        local result, printout = PEfilterCheck("lf enchanter " .. phrase .. " pst", "", true)
        if result == "filterfound" then
            local word = string.match(printout or "", "^filter: (.-) found within")
            word = word and strtrim((string.gsub(string.gsub(word, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")))
            if word and not seen[word] then
                seen[word] = true
                table.insert(hits, word)
            end
        end
    end
    if #hits > 0 then
        print("|cFF800080ProEnchanters|r: you are in " .. city.name .. ", but your own Filtered Words may filter out customers here: " ..
            table.concat(hits, ", "))
    end
end

local peCityFrame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }) do
    pcall(peCityFrame.RegisterEvent, peCityFrame, event)
end
peCityFrame:SetScript("OnEvent", function()
    PEUpdateCurrentCity()
end)

-- ownOnly: check only your own Filtered Words (used for the city warning above)
function PEfilterCheck(msg, author2, ownOnly) -- Need to sort this

    local author = string.gsub(author2, "%-.*", "")
    -- filters read the raw text, link codes included: "item" or "recipe" filters every item / recipe link
    local msg2 = string.lower(msg)
	local finalcheck = "nofilter"
	local printout = "Filter Check Passed"
    --[[local filterspatterns = {
        "^WORD%s",
        "^WORD%p",
        "%sWORD%s",
        "%pWORD%s",
        "%sWORD%p",
        "%pWORD%p",
        "%sWORD$",
        "%pWORD$"
    }]]

    local filterspatterns = {
        "^WORD[%s%p]",
        "[%s%p]WORD[%s%p]",
        "[%s%p]WORD$",
        "^WORD$"
    }

	if LocalLanguage == nil then
		LocalLanguage = "English"
	end

    -- Ignored Players (and Global Ignore List when used): every message from them is skipped
    local ignored, ignoredBy = PEIsIgnoredPlayer(author2)
    if ignored then
        printout = "Sender: " .. author2 .. " is on your " ..
            (ignoredBy == "gil" and "Global Ignore List" or "Ignored Players list")
        finalcheck = "senderfound"
        return finalcheck, printout
    end

    -- Check for Filtered words within message - move this OUT OF the for loop and into it's own function maybe?
    -- one filter word; a word with an unfinished special character is skipped (see PEWarnBadWord)
    local function checkFilterWord(word)

        local filteredWord = PELowerFilterWord(word)

        if string.find(filteredWord, "%[.-%]") then

            for _, filter in ipairs(filterspatterns) do -- fix this
                local filteredWordFinal = ""
                local filtersubbed = ""
                local filter1 = ""
                local filter2 = ""
                local filter3 = ""
                filter1, filter2, filter3 = string.match(filteredWord, "(.*)%[(.-)%](.*)")

                filtersubbed = string.gsub(filter, "WORD", filter2, 1)
                --filtersubbed = string.gsub(filtersubbed, "*", ".-")

                if filter1 ~= "" then
                    --remove trailing whitespace if it exists
                    filter1 = string.gsub(filter1, "%s$", "")
                    filteredWordFinal = filter1
                end
                if filter2 ~= "" then
                    filteredWordFinal = filteredWordFinal .. filtersubbed
                end
                if filter3 ~= "" then
                    --remove starting whitespace if it exists
                    filter3 = string.gsub(filter3, "^%s", "")
                    filteredWordFinal = filteredWordFinal .. filter3
                end

                filteredWordFinal = string.gsub(filteredWordFinal, "*", ".-")

                if string.find(msg2, filteredWordFinal) then
                    local msg4 = string.gsub(msg2, filter, RED .. "*" .. ColorClose .. filter, 1)
                    printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                    finalcheck = "filterfound"
                    return finalcheck, printout
                end
            end

        elseif string.find(filteredWord, "%", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. filteredWord, 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        elseif string.find(filteredWord, "^", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. filteredWord, 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        elseif string.find(filteredWord, "$", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. filteredWord, 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        else

            if string.find(msg2, filteredWord, 1, true) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. filteredWord, 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        end
    end
    for _, word in pairs(ProEnchantersOptions.filteredwords) do
        local ok, result, out = pcall(checkFilterWord, word)
        if not ok then
            PEWarnBadWord("filter", word)
        elseif result then
            return result, out
        end
   end

   -- (player names used to be filter words starting with a capital letter, they are Ignored Players now)

   -- Experimental filters (other cities, enchants you have not learned)
   if not ownOnly then
       local phrase, kind = PEExperimentalFilterMatch(msg)
       if phrase then
           printout = "generated filter (" .. (kind == "city" and "other city" or "not learned") .. "): " ..
               RED .. phrase .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg2
           finalcheck = "filterfound"
           return finalcheck, printout
       end
   end
   return finalcheck, printout
end

-- Trigger, filter and Enchant Specific Trigger words are Lua patterns: a word with an unfinished special
-- character ("fiery (weap", "[fiery", "lf ench%") would raise an error on every chat message. Such a word is
-- skipped instead, with one chat warning per word per session.
PE_BAD_WORD_WARNED = {}
function PEWarnBadWord(kind, word)
    local key = kind .. "|" .. tostring(word)
    if PE_BAD_WORD_WARNED[key] then
        return
    end
    PE_BAD_WORD_WARNED[key] = true
    print("|cFF800080ProEnchanters|r: skipping the " .. kind .. " word \"" .. tostring(word) ..
        "\": ( [ and % are special characters and this one is unfinished. Put a % in front of it to use it as plain text, like %( .")
end

-- true when the word cannot be used as a trigger or filter word (see above). Whether the game errors
-- depends on the message, so the word itself is checked: a % at the very end, a [ without a ] after it,
-- or ( and ) that do not pair up (a % in front of any of them makes it plain text).
function PEIsBadTriggerWord(word)
    if type(word) ~= "string" then
        return false
    end
    local depth, i, n = 0, 1, #word
    while i <= n do
        local c = string.sub(word, i, i)
        if c == "%" then
            if i == n then
                return true
            end
            i = i + 1
        elseif c == "(" then
            depth = depth + 1
        elseif c == ")" then
            depth = depth - 1
            if depth < 0 then
                return true
            end
        elseif c == "[" and not string.find(word, "]", i + 1, true) then
            return true
        end
        i = i + 1
    end
    return depth ~= 0
end

-- Warns (once a session) about every unusable word in a list; for the windows when words are saved.
-- Filter words without [ % ^ $ are compared as plain text (":)" is fine there), so only those are checked.
function PEWarnBadWords(kind, words)
    for _, word in ipairs(words or {}) do
        local isPattern = kind ~= "filter" or string.find(word, "[%[%%%^%$]") ~= nil
        if isPattern and PEIsBadTriggerWord(word) then
            PEWarnBadWord(kind, word)
        end
    end
end

function PEMsgCheck(msg, author2, tword)
    local ok, finalcheck, printout, tfound, breakloop = pcall(PEMsgCheckUnsafe, msg, author2, tword)
    if ok then
        return finalcheck, printout, tfound, breakloop
    end
    PEWarnBadWord("trigger", tword)
    return "notrigger", "", "", false
end

function PEMsgCheckUnsafe(msg, author2, tword) -- To be worked on
    -- the Enchant Specific Triggers, see PEGetTriggerWordList
    if tword == PE_SPECIFIC_TRIGGER_WORD then
        local row, word = PEMatchEnchantTrigger(msg, author2)
        if row then
            return "passed", "All checks passed, proceeding with invites/messages",
                "enchant trigger: " .. GREEN .. word .. ColorClose .. " (" .. tostring(CombinedEnchants[row.enchant].name) ..
                ") found within " .. LIGHTBLUE .. tostring(author2) .. ColorClose .. ": " .. string.lower(msg), true
        end
        return "notrigger", "", "", false
    end
    -- the experimental triggers (enchants you have learned), see PEGetTriggerWordList
    if tword == PE_EXP_TRIGGER_WORD then
        local phrase = PEExperimentalTriggerMatch(msg)
        if phrase then
            return "passed", "All checks passed, proceeding with invites/messages",
                "generated trigger: " .. GREEN .. phrase .. ColorClose .. " found within " .. LIGHTBLUE ..
                tostring(author2) .. ColorClose .. ": " .. string.lower(msg), true
        end
        return "notrigger", "", "", false
    end
    --print("checking tword: " .. tword)

	local check1 = false
	local check2 = false
	local check3 = false
	local check4 = false
    local author = string.gsub(author2, "%-.*", "")
    local msg2 = string.lower(PEStripChatLinks(msg)) -- links checked by their shown words
	local finalcheck = "notrigger"
	local printout = ""
    local tfound = ""
    local breakloop = false

    local filterspatterns = {
        "^WORD[%s%p]",
        "[%s%p]WORD[%s%p]",
        "[%s%p]WORD$",
        "^WORD$"
    }

	if LocalLanguage == nil then
		LocalLanguage = "English"
	end

    local filteredWord = tword

    if string.find(filteredWord, "%[.*%]") then
        for _, filter in ipairs(filterspatterns) do -- fix this
            local filteredWordFinal = ""
            local filtersubbed = ""
            local filter1 = ""
            local filter2 = ""
            local filter3 = ""
            filter1, filter2, filter3 = string.match(filteredWord, "(.*)%[(.*)%](.*)")

            filtersubbed = string.gsub(filter, "WORD", filter2, 1)
            --filtersubbed = string.gsub(filtersubbed, "*", ".-")

            if filter1 ~= "" then
                --remove trailing whitespace if it exists
                filter1 = string.gsub(filter1, "%s$", "")
                filteredWordFinal = filter1
            end
            if filter2 ~= "" then
                filteredWordFinal = filteredWordFinal .. filtersubbed
            end
            if filter3 ~= "" then
                --remove starting whitespace if it exists
                filter3 = string.gsub(filter3, "^%s", "")
                filteredWordFinal = filteredWordFinal .. filter3
            end

            filteredWordFinal = string.gsub(filteredWordFinal, "*", ".-")
            filteredWordFinal = string.gsub(filteredWordFinal, "%s", "%%s")
            --print(filteredWordFinal)
            -- Check for Trigger Word within Message
            if string.find(msg2, filteredWordFinal) then
            check1 = true
            check2 = true
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
            end

            -- If all checks passed, return true
            if check1 == true and check2 == true and check3 == false and check4 == false then
                finalcheck = "passed"
                printout = "All checks passed, proceeding with invites/messages"
                breakloop = true
                return finalcheck, printout, tfound, breakloop
            else
                local msg4 = string.gsub(msg2, tword, RED .. "*" .. ColorClose .. tword, 1)
                printout = tword .. " was not found as an explicit word or phrase"
                finalcheck = "inword"
                if ProEnchantersOptions["DebugLevel"] == 2 then
                    --print(printout)
                end
                if ProEnchantersOptions["DebugLevel"] == 3 then
                    print(printout)
                end
            end

        end
        return finalcheck, printout, tfound, breakloop
    elseif string.find(filteredWord, "%", 1, true) then
        if string.find(msg2, tword) then
            check1 = true
            check2 = true
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
        end

            -- If all checks passed, return true
            if check1 == true and check2 == true and check3 == false and check4 == false then
                finalcheck = "passed"
                printout = "All checks passed, proceeding with invites/messages"
                breakloop = true
                return finalcheck, printout, tfound, breakloop
            else
                return finalcheck, printout, tfound, breakloop
            end
    elseif string.find(filteredWord, "^", 1, true) then
        if string.find(msg2, tword) then
            check1 = true
            check2 = true
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
        end

            -- If all checks passed, return true
            if check1 == true and check2 == true and check3 == false and check4 == false then
                finalcheck = "passed"
                printout = "All checks passed, proceeding with invites/messages"
                breakloop = true
                return finalcheck, printout, tfound, breakloop
            else
                return finalcheck, printout, tfound, breakloop
            end
    elseif string.find(filteredWord, "$", 1, true) then
        if string.find(msg2, tword) then
            check1 = true
            check2 = true
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
        end

            -- If all checks passed, return true
            if check1 == true and check2 == true and check3 == false and check4 == false then
                finalcheck = "passed"
                printout = "All checks passed, proceeding with invites/messages"
                breakloop = true
                return finalcheck, printout, tfound, breakloop
            else
                return finalcheck, printout, tfound, breakloop
            end
    else
        local tword = string.gsub(tword, "+", "")
	    local msg3 = string.gsub(msg2, "+", "")
        local startPos, endPos = string.find(msg3, tword)

        if string.find(msg2, tword, 1, true) then

            check1 = true
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. tword, 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4

            -- Check if Trigger Word within Message is contained within a word or not
            if startPos then
                if startPos == 1 or string.sub(msg3, startPos - 1, startPos - 1) == " " then
                    check2 = true
                    printout = tword .. " does not have any leading characters, returning check2 as true"
                    --print(tword .. " not within word")
                else
                    local msg4 = string.gsub(msg2, tword, RED .. "*" .. ColorClose .. tword, 1)
                    printout = tword .. " is contained within a word: " .. msg4
                    finalcheck = "inword"
                    if ProEnchantersOptions["DebugLevel"] == 2 then
                        --print(printout)
                    end
                    if ProEnchantersOptions["DebugLevel"] == 3 then
                        print(printout)
                    end
                    return finalcheck, printout, tfound, breakloop
                end
            end

            -- If all checks passed, return true
            if check1 == true and check2 == true and check3 == false and check4 == false then
                finalcheck = "passed"
                printout = "All checks passed, proceeding with invites/messages"
                breakloop = true
                return finalcheck, printout, tfound, breakloop
            end
        end
        return finalcheck, printout, tfound, breakloop
    end
end

function PEPotentialCustomerInvite(author3, author2, msg, msgtype)
    --print("starting invite function for " .. author3 .. author2 .. msg)
    if not (ProEnchantersCharOptions["WorkWhileClosed"] == true
        or (author3 and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible())) then
        return
    end
    -- An Enchant Specific Trigger: their own message goes out with the invite, and the enchant goes on
    -- their work order (right away when one is already open)
    local specific = PEMatchEnchantTrigger(msg, author2)
    if ProEnchantersCharOptions["AutoInvite"] == true then
        if specific then
            PESetSpecificPending(author2, specific)
            PEApplySpecificPending(author2)
        end
        --AddonInvite = true
        InviteUnitPEAddon(author2, msgtype)
        PEPlayerInvited[author3] = msg
        -- Add message to msg logs as well
        PELogMsg(author3, msg, msgtype)
        if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
            PESound(ProEnchantersOptions["PotentialCustomerSound"])
        end
        --PlaySound(SOUNDKIT.MAP_PING)
    elseif ProEnchantersCharOptions["AutoInvite"] == false then
        --StaticPopup_Show("INVITE_PLAYER_POPUP", author3, msg).data = { author3, msg, author2 }
        local index = PEAddToPopUpQueue("invite", author2, msg)
        -- the pop up carries the enchant, so Invite sends its message (see PEPopupButtonHandler)
        if specific and type(index) == "number" and ProEnchantersPopupLog[index] then
            ProEnchantersPopupLog[index].specific = { enchant = specific.enchant, message = specific.message }
        end
        PEPopUpLoad(false, index)
        PELogMsg(author3, msg, msgtype)
        if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
            PESound(ProEnchantersOptions["PotentialCustomerSound"])
        end
    end
end

function GroupLeaderCheck()
    if UnitIsGroupAssistant("player") == true then
        return false
    end
    local check = UnitIsGroupLeader("player")
    return check
end

-- ---------------------------------------------------------------------------
-- Enchant slot icons (main window enchant buttons)
--
-- Each enchant button shows the icon of its slot from the character window, coloured by the enchant's
-- main stat, so "Agility" on boots and "Agility" on gloves can be told apart at a glance:
--   Agility green, Strength red, Stamina orange, Intellect blue, Spirit teal, All Stats gold,
--   Healing / Spell Power / spell damage purple, Defense / Armor / Block / Resistance / Dodge / Absorb light
--   brown, anything else (weapon damage, slayers, procs, skills, speed) plain grey.
-- The slot icons are the client's own (GetInventorySlotInfo); if one cannot be found the old "i" is used.
-- ---------------------------------------------------------------------------
local PE_ENCHANT_SLOT_INVENTORY = {
    Boots = "FeetSlot",
    Bracer = "WristSlot",
    Chest = "ChestSlot",
    Cloak = "BackSlot",
    Gloves = "HandsSlot",
    Necklace = "NeckSlot",
    Weapon = "MainHandSlot",
    Shield = "SecondaryHandSlot",
    ["Off-Hand"] = "SecondaryHandSlot",
}

-- { stat, words in the enchant's stats text, colour }, checked in this order
local PE_ENCHANT_STAT_COLORS = {
    { stat = "All Stats", words = { "all stats" }, color = { 1.00, 0.40, 1.00 } },
    { stat = "Agility", words = { "agi" }, color = { 0.10, 1.00, 0.10 } },
    { stat = "Strength", words = { "str" }, color = { 1.00, 0.10, 0.10 } },
    { stat = "Stamina", words = { "stam" }, color = { 1.00, 0.85, 0.00 } },
    { stat = "Intellect", words = { "int" }, color = { 1.00, 1.00, 1.00 } },
    { stat = "Spirit", words = { "spirit" }, color = { 0.00, 1.00, 1.00 } },
    { stat = "Healing and Spell Power", words = { "healing", "spell", "arcane dmg", "fire dmg", "frost dmg",
        "holy dmg", "nature dmg", "shadow dmg" }, color = { 0.65, 0.30, 1.00 } },
    { stat = "Defense", words = { "def", "armor", "block", "res", "dodge", "absorb" }, color = { 1.00, 0.55, 0.00 } },
}
local PE_ENCHANT_OTHER_COLOR = { 0.45, 0.45, 0.45 }

-- Where word first appears in text as a whole word ("str" not in "striking", "int" not in "point"), or nil
local function PEStatWordAt(text, word)
    local from = 1
    while true do
        local first, last = string.find(text, word, from, true)
        if not first then
            return nil
        end
        local before = first > 1 and text:sub(first - 1, first - 1) or " "
        local after = text:sub(last + 1, last + 1)
        if not before:match("%a") and not after:match("%a") then
            return first
        end
        from = first + 1
    end
end

-- The stat that colours an enchant's icon: the first stat named in its stats text
-- ("(+6 Int, +5 Spirit)" is Intellect). Returns the stat's name and r, g, b.
function PEEnchantStatColor(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    local text = string.lower((info and info.stats) or "")
    local firstAt, best
    for _, entry in ipairs(PE_ENCHANT_STAT_COLORS) do
        for _, word in ipairs(entry.words) do
            local at = PEStatWordAt(text, word)
            if at and (not firstAt or at < firstAt) then
                firstAt, best = at, entry
            end
        end
    end
    if best then
        return best.stat, best.color[1], best.color[2], best.color[3]
    end
    return "Other", PE_ENCHANT_OTHER_COLOR[1], PE_ENCHANT_OTHER_COLOR[2], PE_ENCHANT_OTHER_COLOR[3]
end

-- The slot icon's texture for an enchant, or nil when the client has none for that slot
local PEEnchantSlotTextures = {}
function PEEnchantSlotIcon(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    local inventorySlot = info and PE_ENCHANT_SLOT_INVENTORY[info.slot]
    if not inventorySlot then
        return nil
    end
    if PEEnchantSlotTextures[inventorySlot] == nil then
        local ok, _, texture = pcall(GetInventorySlotInfo, inventorySlot)
        PEEnchantSlotTextures[inventorySlot] = (ok and texture) or false
    end
    return PEEnchantSlotTextures[inventorySlot] or nil
end

-- Puts the coloured slot icon on a texture (falls back to the yellow "i")
function PEApplyEnchantSlotIcon(texture, key)
    local slotTexture = PEEnchantSlotIcon(key)
    if not slotTexture then
        texture:SetTexture("Interface\\COMMON\\help-i.blp")
        return
    end
    texture:SetTexture(slotTexture)
    -- the slot icons are grey: drop what colour they have, then tint them with the stat's colour
    if texture.SetDesaturated then
        --texture:SetDesaturated(true)
    end
    local _, r, g, b = PEEnchantStatColor(key)
    texture:SetVertexColor(r, g, b, 1)
    texture:SetBlendMode("ADD")
end

function CapFirstLetter(word)
    if word == nil or word == "" then return word end -- Check for empty or nil word
    -- WoW Forever character names have two parts ("tree boggler" -> "Tree Boggler"),
    -- so the first letter of every space-separated part is capitalized. Classic
    -- names are a single word and come out exactly as before.
    return (string.gsub(word, "(%S)(%S*)", function(firstLetter, restOfWord)
        return (utf8_lc_uc[firstLetter] or firstLetter) .. restOfWord -- Direct lookup
    end))
end

function stringshorten(enchName)
    local shortened = enchName:match("^Enchant%s+(%w+)")
    return shortened or enchName
end

function Test8utf()
    local line = ""
    for k, v in pairs(utf8_lc_uc) do
        line = line .. ", " .. k .. " = " .. v
    end
    print(line)
end

function MaxPartySizeCheck()
    local maxPartySize = tonumber(ProEnchantersOptions["MaxPartySize"]) or 40
    local currentPartySize = 0
    local isInGroup = IsInGroup()

    if isInGroup == true then
        currentPartySize = tonumber(GetNumGroupMembers())
    end

    if maxPartySize > currentPartySize then
        return false
    elseif maxPartySize <= currentPartySize then
        return true
    end
end

-- Get total mats required for a tradeskill
function ProEnchants_GetReagentList(SpellID, reqQuantity)
    --print(tostring(SpellID))
    local id = SpellID
    local AllMatsReq = ""
    if SpellID == nil then
        --print("SpellID is nil")
        AllMatsReq = "0x Unknown"
        return AllMatsReq
    end
    --print(tostring(SpellID))
    if reqQuantity == nil then
        reqQuantity = 1
    end
    local reqQuantity = reqQuantity
    
    
    if CombinedEnchants[id].materials then
        for _, matsReq in ipairs(CombinedEnchants[id].materials) do
            -- Extract quantity and material name
            local quantity, material = matsReq:match("(%d+)x (.+)")
           --print(quantity .. " x " .. material)
           --print(tostring(quantity) .. " " .. tostring(material))
            local itemId = material:match(":(%d+):")
            --print(tostring(itemId))
            --local test = PEItemCache(itemId)
            --print(test)
            local material = select(2, C_Item.GetItemInfo(itemId))
            --print(tostring(material))
            quantity = tonumber(quantity) * reqQuantity
            --print(tostring(quantity))

            -- Append to the AllMatsReq string
            if material == nil then
                material = C_Item.GetItemNameByID(itemId)--"Unknown"
            end
            if material == nil then
                material = "Unknown"
            end
            if AllMatsReq ~= "" then
                AllMatsReq = AllMatsReq .. ", " .. quantity .. "x " .. material
            else
                AllMatsReq = quantity .. "x " .. material
            end
        end
    end
    --print(tostring(AllMatsReq))
    return AllMatsReq
end

function ProEnchants_GetReagentListNoLink(SpellID, reqQuantity)
    local id = SpellID
    local AllMatsReq = ""
    if reqQuantity == nil then
        reqQuantity = 1
    end
    local reqQuantity = reqQuantity

    if CombinedEnchants[id].materials then
        for _, matsReq in ipairs(CombinedEnchants[id].materials) do
            -- Extract quantity and material name
            local quantity, material = matsReq:match("(%d+)x (.+)")
            material = material:match("%[(.-)%]")
            quantity = tonumber(quantity) * reqQuantity

            -- Append to the AllMatsReq string
            if AllMatsReq ~= "" then
                AllMatsReq = AllMatsReq .. ", " .. quantity .. "x " .. material
            else
                AllMatsReq = quantity .. "x " .. material
            end
        end
    end
    return AllMatsReq
end

function GetAllReqMats(customerName)
    -- Count the occurrences of each enchantment
    local customerName = string.lower(customerName)
    local enchantCounts = {}
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            for _, enchantID in ipairs(frameInfo.Enchants) do
                enchantCounts[enchantID] = (enchantCounts[enchantID] or 0) + 1
            end

            -- Get the total materials required for each enchantment
            local totalMaterials = {}
            local AllMatsReq = {}
            local currentString = ""
            for enchantID, count in pairs(enchantCounts) do
                local materials = ProEnchants_GetReagentList(enchantID, count)
                -- Split materials string into individual materials and sum up
                for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    totalMaterials[material] = (totalMaterials[material] or 0) + quantity
                end
            end

            -- Convert the totalMaterials table back into a string
            -- One item per line (setting): one entry per mat, sent as its own chat line
            if ProEnchantersOptions and ProEnchantersOptions["OneItemPerLine"] == true then
                for material, quantity in pairs(totalMaterials) do
                    local itemId = material:match(":(%d+):")
                    local itemName = (itemId and select(2, C_Item.GetItemInfo(itemId))) or material
                    table.insert(AllMatsReq, quantity .. "x " .. itemName)
                end
                return AllMatsReq
            end
            local itemcount = 1
            currentString = ""
            for material, quantity in pairs(totalMaterials) do
                local itemId = material:match(":(%d+):")
                local material = select(2, C_Item.GetItemInfo(itemId))
                local addition = quantity .. "x " .. material
                if itemcount == 6 then
                    table.insert(AllMatsReq, currentString)
                    currentString = addition
                    itemcount = 2
                else
                    if itemcount >= 2 then
                        currentString = currentString .. ", "
                    end
                    currentString = currentString .. addition
                    itemcount = itemcount + 1
                end
            end
            if itemcount > 0 then
                table.insert(AllMatsReq, currentString)
            end
            return AllMatsReq
        end
    end
    return {}
end

function GetAllReqMatsNoLink(customerName)
    local customerName = string.lower(customerName)
    local enchantCounts = {}
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            for _, enchantID in ipairs(frameInfo.Enchants) do
                enchantCounts[enchantID] = (enchantCounts[enchantID] or 0) + 1
            end

            local totalMaterials = {}
            for enchantID, count in pairs(enchantCounts) do
                local materials = ProEnchants_GetReagentList(enchantID, count)
                for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    material = material:match("%[(.-)%]")
                    totalMaterials[material] = (totalMaterials[material] or 0) + quantity
                end
            end

            local AllMatsReq = {}
            local currentString = ""
            for material, quantity in pairs(totalMaterials) do
                local addition = quantity .. "x " .. material
                if #currentString + #addition + 2 > 200 then -- +2 for potential comma and space
                    table.insert(AllMatsReq, currentString)
                    currentString = addition
                else
                    if #currentString > 0 then
                        currentString = currentString .. ", "
                    end
                    currentString = currentString .. addition
                end
            end
            if #currentString > 0 then
                table.insert(AllMatsReq, currentString)
            end

            return AllMatsReq
        end
    end
    return {}
end

function GetAllReqEnchNoLink(customerName)
    local customerName = string.lower(customerName)
    -- Count the occurrences of each enchantment
    local enchantCounts = {}
    local AllEnchsReq = ""
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            for _, enchantID in ipairs(frameInfo.Enchants) do
                enchantCounts[enchantID] = (enchantCounts[enchantID] or 0) + 1
            end

            -- Get the total materials required for each enchantment
            local AllEnchReq = {}
            -- One item per line (setting): one entry per enchant, its name as a clickable link plus its stats
            if ProEnchantersOptions and ProEnchantersOptions["OneItemPerLine"] == true then
                for enchantID, count in pairs(enchantCounts) do
                    local enchName, enchStats = GetEnchantName(enchantID)
                    local enchNameShort = stringshorten(enchName)
                    local enchDisplay = (PEGetEnchantLink and PEGetEnchantLink(enchantID, enchNameShort)) or enchNameShort
                    table.insert(AllEnchReq, count .. "x " .. enchDisplay .. (enchStats or ""))
                end
                return AllEnchReq
            end
            local currentString = ""
            for enchantID, count in pairs(enchantCounts) do
                local enchName, enchStats = GetEnchantName(enchantID)
                local enchNameShort = stringshorten(enchName)
                local enchComplete = enchNameShort .. enchStats
                local count = count
                local addition = count .. "x " .. enchComplete
                if #currentString + #addition + 2 > 200 then
                    table.insert(AllEnchReq, currentString)
                    currentString = addition
                else
                    if #currentString > 0 then
                        currentString = currentString .. ", "
                    end
                    currentString = currentString .. addition
                end
            end
            if #currentString > 0 then
                table.insert(AllEnchReq, currentString)
            end

            return AllEnchReq
        end
    end
    return {}
end

-- Does a whisper ask for an invite with this invite word? The word has to be at the start of a word in
-- the message: the very start, or right after a space. Anything else in front of it does not count.
--   "inv":  "inv", "need invite", "invite me please" yes;  "!inv", "binv" no
--   "!inv": "!inv", "!invite", "please !inv" yes;  "inv me", "invite me", "!!inv" no
-- Plain text comparison (no Lua patterns), not case sensitive.
function PEInviteWordMatches(msg, word)
    if type(msg) ~= "string" or type(word) ~= "string" or word == "" then
        return false
    end
    msg, word = string.lower(msg), string.lower(word)
    local from = 1
    while true do
        local at = string.find(msg, word, from, true)
        if not at then
            return false
        end
        if at == 1 or string.find(string.sub(msg, at - 1, at - 1), "%s") then
            return true
        end
        from = at + 1
    end
end

function CheckIfPartyMember(customerName)
    local customerName = string.lower(customerName)
    local inRaid = IsInRaid()
    local groupSize = GetNumGroupMembers()

    if inRaid then
        for i = 1, groupSize do
            local name, _, _, _, _, _, _, _ = GetRaidRosterInfo(i)
            if name ~= nil then
                name = string.lower(name)
                if name and strsplit("-", name) == customerName then
                    return true
                end
            end
        end
    else
        for i = 1, groupSize do
            local name = GetUnitName("party" .. i, true)
            if name ~= nil then
                name = string.lower(name)
                if name and strsplit("-", name) == customerName then
                    return true
                end
            end
        end
    end

    return false
end

function PEStripColourCodes(txt)
	local txt = txt or ""
	txt = string.gsub( txt, "|c%x%x%x%x%x%x%x%x", "" )
	txt = string.gsub( txt, "|c%x%x %x%x%x%x%x", "" ) -- the trading parts colour has a space instead of a zero for some weird reason
	txt = string.gsub( txt, "|r", "" )
	return txt
end

function PEItemCache(id)
    local NonCachedItems = ""
    local CachedItems = ""
    local CachedSpells = ""
    local cachedCount = 0
    local noncachedCount = 0
    if id then
        local itemLink = select(2, C_Item.GetItemInfo(id))
        --print(itemLink)
        if not itemLink then
            NonCachedItems = NonCachedItems .. id .. ", "
            noncachedCount = 1
        elseif itemLink then
            CachedItems = CachedItems .. itemLink .. ", "
            cachedCount = 1
        end
        return cachedCount, noncachedCount, CachedItems, NonCachedItems
    else
        for _, itemID in pairs(ProEnchantersItemCacheTable) do
            local itemLink = select(2, C_Item.GetItemInfo(itemID))
            if not itemLink then
                NonCachedItems = NonCachedItems .. itemID .. ", "
            elseif itemLink then
                CachedItems = CachedItems .. itemLink .. ", "
            end
        end
        for _, profType in ipairs(PEProfessionsOrder) do
            for _, spellId in ipairs(PEProfessionsCombined[profType].craftIds) do
                if GameTooltip.AddSpellByID then
                    GameTooltip:AddSpellByID(spellId)
                else
                    C_Spell.RequestLoadSpellData(spellId)
                end
            end
        end
        for _, id in pairs(PEReagentItems) do
            local itemInfo = C_Item.GetItemInfo(id)
        end
    end
    -- print("Item Cache complete")
end

-- Forwarded Scan to Parse entire area (like AH, but more frequent in idle)
-- Build an inventory snapshot of tracked enchanting materials.
-- Returns the legacy item-link-keyed table first and an itemID-keyed table second.
function PESearchInventoryForItems()
    local availableMats = {}
    local availableMatsIds = {}
    local itemNames = {}
    local trackedItems = {}

    -- Convert the cache into a direct lookup so bag slots do not need to
    -- iterate over every cached material.
    for _, idString in pairs(ProEnchantersItemCacheTable or {}) do
        local itemID = tonumber(idString)
        if itemID then
            trackedItems[itemID] = true
        end
    end

    local lastBag = NUM_BAG_SLOTS + (NUM_REAGENTBAG_SLOTS or 0)
    for bag = 0, lastBag do
        local numSlots = C_Container.GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID and trackedItems[itemID] then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                local quantity = info and tonumber(info.stackCount)
                if quantity and quantity > 0 then
                    local itemLink = itemNames[itemID]
                    if not itemLink then
                        local itemName, cachedItemLink = C_Item.GetItemInfo(itemID)
                        itemLink = cachedItemLink or itemName or C_Item.GetItemNameByID(itemID) or tostring(itemID)
                        itemNames[itemID] = itemLink
                    end

                    availableMats[itemLink] = (availableMats[itemLink] or 0) + quantity
                    availableMatsIds[itemID] = (availableMatsIds[itemID] or 0) + quantity
                end
            end
        end
    end

    return availableMats, availableMatsIds
end

-- Cached recipe requirements are static for the lifetime of the loaded
-- enchant table. Keys and quantities are numeric item IDs and quantities.
ProEnchantersReagentIDCache = ProEnchantersReagentIDCache or {}

function ProEnchantersGetReagentIDs(enchantID)
    local cached = ProEnchantersReagentIDCache[enchantID]
    if cached then
        return cached
    end

    local requirements = {}
    local enchantInfo = CombinedEnchants and CombinedEnchants[enchantID]
    if not enchantInfo or not enchantInfo.materials then
        ProEnchantersReagentIDCache[enchantID] = requirements
        return requirements
    end

    for _, matsReq in ipairs(enchantInfo.materials) do
        local quantity, material = matsReq:match("(%d+)x (.+)")
        local itemID = material and tonumber(material:match(":(%d+):"))
        quantity = tonumber(quantity)
        if itemID and quantity then
            requirements[itemID] = (requirements[itemID] or 0) + quantity
        end
    end

    ProEnchantersReagentIDCache[enchantID] = requirements
    return requirements
end

local PEBoPItemSet
function PEGetBoPItemSet()
    if not PEBoPItemSet or next(PEBoPItemSet) == nil then
        PEBoPItemSet = {}
        for _, idString in pairs(ProEnchantersBoPItemCacheTable or {}) do
            local itemID = tonumber(idString)
            if itemID then
                PEBoPItemSet[itemID] = true
            end
        end
    end
    return PEBoPItemSet
end

-- "Other Mats Available" lines: what the customer traded first, then the Bind on Pickup mats from the
-- enchanter's bags at the end
function PEAddOtherMatsLines(matsDiff, matsRemaining, matsNeeded, bopNames)
    for pass = 1, 2 do
        for mat, quantity in pairs(matsRemaining) do
            if not matsNeeded[mat] and (bopNames[mat] == true) == (pass == 2) then
                table.insert(matsDiff, quantity .. "x " .. mat)
            end
        end
    end
end

function ProEnchantersGetMatsDiff(customerName)
    local customerName = string.lower(customerName)
    local matsNeeded = {}
    local matsNeededQuantity = 0
    local matsRemaining = {}
    local matsRemainingQuantity = 1
    local matsDiff = {}
    local enchantCounts = {}
    local bopNames = {}
    local topline = SEAGREEN .. "Mats Required for all remaining requested enchants" .. ColorClose
    -- Assuming ProEnchantersTradeHistory[customerName] is a list (table in Lua) of items
    if ProEnchantersTradeHistory[customerName] == nil then
        local line = "No customer name found"
        table.insert(matsDiff, line)
        return matsDiff
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}

            -- Create Mats Remaining table
            if useAllMats == true then
                local allMatsAvailable = PETradeInventoryByLinkSnapshot or PESearchInventoryForItems()
                for material, quantity in pairs(allMatsAvailable) do
                    matsRemaining[material] = quantity
                end
            else
                for material, quantity in pairs(frameInfo.ItemsTradedIn) do
                    local itemId = material:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    matsRemaining[itemName] = quantity
                end
            end

            -- For each slot 1,6 in trade window, get item and itemcount
            --
            --[[local tradetargetName = UnitName("NPC")
			if PEtradeWho == nil then
				return {"No info to display"}
			end
			local tradetargetloweredName = string.lower(tradetargetName)
			local SlotTypeInput = ""]]

            for slot = 1, 6 do
                local _, _, targetQuantity = GetTradeTargetItemInfo(slot)
                local targetItemLink = GetTradeTargetItemLink(slot)

                if targetItemLink ~= nil then
                    local itemId = targetItemLink:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    if matsRemaining[itemName] then
                        local currentAmount = tonumber(matsRemaining[itemName])
                        local newAmount = currentAmount + targetQuantity
                        matsRemaining[itemName] = newAmount
                    else
                        matsRemaining[itemName] = targetQuantity
                    end
                end
            end

            -- Bind on Pickup mats count from the enchanter's bags even without Use all mats
            if useAllMats ~= true then
                local bagsByID = PETradeInventorySnapshot
                if not bagsByID then
                    local _, byID = PESearchInventoryForItems()
                    bagsByID = byID or {}
                end
                for itemID in pairs(PEGetBoPItemSet()) do
                    local have = tonumber(bagsByID[itemID]) or 0
                    if have > 0 then
                        local itemName = select(2, C_Item.GetItemInfo(itemID)) or "Unknown Item"
                        matsRemaining[itemName] = have
                        bopNames[itemName] = true
                    end
                end
            end

            -- Check if the Enchants table is empty
            if next(frameInfo.Enchants) == nil then
                -- The Enchants table is empty, return or break as needed
                local line = "No requested enchants detected"
                local spacerline = " "
                local midline = SEAGREEN .. "Other Mats Available" .. ColorClose
                table.insert(matsDiff, line)
                table.insert(matsDiff, spacerline)
                table.insert(matsDiff, midline)
                PEAddOtherMatsLines(matsDiff, matsRemaining, matsNeeded, bopNames)
                return matsDiff
            end

            table.insert(matsDiff, topline)
            local totalMaterials = {}

            -- Get the total materials required for each enchantment
            for _, enchantID in ipairs(frameInfo.Enchants) do
                enchantCounts[enchantID] = (enchantCounts[enchantID] or 0) + 1
            end

            for enchantID, count in pairs(enchantCounts) do
                local materials = ProEnchants_GetReagentList(enchantID, count)
                -- Split materials string into individual materials and sum up
                for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    totalMaterials[material] = (totalMaterials[material] or 0) + quantity
                end
            end

            -- Convert the totalMaterials table back into a string and add to matsNeeded table
            for material, quantity in pairs(totalMaterials) do
                local itemId = material:match(":(%d+):")
                local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                matsNeeded[itemName] = quantity
            end

            -- Do Math for Mats Diff
            for mat, quantity in pairs(matsNeeded) do
                local matReqName = mat
                matsNeededQuantity = quantity
                matsRemainingQuantity = 0
                if matsRemaining[mat] then
                    matsRemainingQuantity = tonumber(matsRemaining[mat])
                end

                if matsRemainingQuantity == 0 then
                    local line = RED ..
                        matsRemainingQuantity .. " / " .. matsNeededQuantity .. ColorClose .. " " .. matReqName
                    table.insert(matsDiff, line)
                elseif matsRemainingQuantity < matsNeededQuantity then
                    local line = YELLOW ..
                        matsRemainingQuantity .. " / " .. matsNeededQuantity .. ColorClose .. " " .. matReqName
                    table.insert(matsDiff, line)
                elseif matsRemainingQuantity == matsNeededQuantity then
                    local line = GREEN ..
                        matsRemainingQuantity .. " / " .. matsNeededQuantity .. ColorClose .. " " .. matReqName
                    table.insert(matsDiff, line)
                elseif matsRemainingQuantity > matsNeededQuantity then
                    local line = VIOLET ..
                        matsRemainingQuantity .. " / " .. matsNeededQuantity .. ColorClose .. " " .. matReqName
                    table.insert(matsDiff, line)
                else
                    local line = matsRemainingQuantity .. " / " .. matsNeededQuantity .. " " .. matReqName
                    table.insert(matsDiff, line)
                end
            end
            local spacerline = " "
            local midline = SEAGREEN .. "Other Mats Available" .. ColorClose
            table.insert(matsDiff, spacerline)
            table.insert(matsDiff, midline)

            PEAddOtherMatsLines(matsDiff, matsRemaining, matsNeeded, bopNames)
            return matsDiff
        end
    end
    if matsDiff == nil then
        return { "No info to display" }
    end
end

function ProEnchantersGetSingleMatsDiff(customerName, enchantID, frameInfoOverride)
    if not customerName or not enchantID then
        return {}, false
    end

    customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory or not ProEnchantersTradeHistory[customerName] then
        return {}, false
    end

    -- The caller that builds the trade buttons already has the matching work
    -- order. Accept it to avoid scanning every work order for every enchant.
    local frameInfoFound = frameInfoOverride
    if not frameInfoFound then
        if PETradeWorkOrderSnapshot
            and PETradeWorkOrderSnapshot.customerName == customerName then
            frameInfoFound = PETradeWorkOrderSnapshot.frameInfo
        else
            for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
                local frameCustomer = frameInfo and frameInfo.Frame and frameInfo.Frame.customerName
                if not frameInfo.Completed and frameCustomer
                    and string.lower(frameCustomer) == customerName then
                    frameInfoFound = frameInfo
                    break
                end
            end
        end
    end

    if not frameInfoFound or frameInfoFound.Completed then
        return {}, false
    end

    frameInfoFound.ItemsTradedIn = frameInfoFound.ItemsTradedIn or {}

    -- Material availability is stable for the duration of one UI refresh.
    -- Cache the base snapshot so each enchant only performs its own reagent
    -- comparison rather than rereading all six customer trade slots.
    local snapshotKey = customerName .. (useAllMats == true and ':inventory' or ':workorder')
    local matsRemaining = PETradeMaterialSnapshots and PETradeMaterialSnapshots[snapshotKey]

    if not matsRemaining then
        matsRemaining = {}

        if useAllMats == true then
            if not PETradeInventorySnapshot then
                local _, inventoryByID = PESearchInventoryForItems()
                PETradeInventorySnapshot = inventoryByID or {}
            end
            for itemID, quantity in pairs(PETradeInventorySnapshot) do
                itemID = tonumber(itemID)
                quantity = tonumber(quantity)
                if itemID and quantity then
                    matsRemaining[itemID] = (matsRemaining[itemID] or 0) + quantity
                end
            end
        else
            for itemLink, quantity in pairs(frameInfoFound.ItemsTradedIn) do
                local itemID = tonumber(tostring(itemLink):match(':(%d+):')) or tonumber(itemLink)
                quantity = tonumber(quantity)
                if itemID and quantity then
                    matsRemaining[itemID] = (matsRemaining[itemID] or 0) + quantity
                end
            end
        end

        if not PETradeOfferedMatsSnapshot then
            PETradeOfferedMatsSnapshot = {}
            for slot = 1, 6 do
                local _, _, targetQuantity = GetTradeTargetItemInfo(slot)
                local targetItemLink = GetTradeTargetItemLink(slot)
                local itemID = targetItemLink and tonumber(targetItemLink:match(':(%d+):'))
                targetQuantity = tonumber(targetQuantity)
                if itemID and targetQuantity and targetQuantity > 0 then
                    PETradeOfferedMatsSnapshot[itemID] =
                        (PETradeOfferedMatsSnapshot[itemID] or 0) + targetQuantity
                end
            end
        end

        for itemID, quantity in pairs(PETradeOfferedMatsSnapshot) do
            matsRemaining[itemID] = (matsRemaining[itemID] or 0) + quantity
        end

        if useAllMats ~= true then
            local bopSet = PEGetBoPItemSet()
            if next(bopSet) then
                local inventoryByID = PETradeInventorySnapshot
                if not inventoryByID then
                    local _, byID = PESearchInventoryForItems()
                    inventoryByID = byID or {}
                end
                for itemID in pairs(bopSet) do
                    matsRemaining[itemID] = tonumber(inventoryByID[itemID]) or 0
                end
            end
        end
        PETradeMaterialSnapshots = PETradeMaterialSnapshots or {}
        PETradeMaterialSnapshots[snapshotKey] = matsRemaining
    end

    local matsDiff = {}
    local matsMissingCheck = false
    local requirements = ProEnchantersGetReagentIDs(enchantID)
    local bopSet = PEGetBoPItemSet()

    for itemID, requiredQuantity in pairs(requirements) do
        local availableQuantity = matsRemaining[itemID] or 0
        if availableQuantity < requiredQuantity then
            local itemName, itemLink = C_Item.GetItemInfo(itemID)
            local materialKey = itemLink or itemName
                or C_Item.GetItemNameByID(itemID)
                or ('Item ' .. itemID)
            matsDiff[materialKey] = {
                q = requiredQuantity - availableQuantity,
                r = availableQuantity,
                bop = bopSet[itemID] and true or nil -- Bind on Pickup: the enchanter has to supply it
            }
            matsMissingCheck = true
        end
    end

    return matsDiff, matsMissingCheck
end

function LinkMissingMats(enchantID, customerName)
    local customerName = string.lower(customerName)
    local enchantID = enchantID
    local enchantName = CombinedEnchants[enchantID].name
    local missingMats = {}
    local currentString = ""
    local AllMatsMissing = {}

    -- For each in missingMats do the 1-5 max per line then new line etc before whispering or sending message, also figure out a way to include a button or hook last pressed secureaction button and if enchant click failed generate the linkmissingmats based on the enchantID of the spell button?
    missingMats = ProEnchantersGetSingleMatsDiff(customerName, enchantID) or {}
    -- Bind on Pickup mats cannot come from the customer, so they are never asked for
    for materialName, quantity in pairs(missingMats) do
        if quantity.bop then
            missingMats[materialName] = nil
        end
    end

    -- One item per line (setting): "Mat's Missing for [Enchant] (+stats):" then one "- 2x [Mat] (1 received / 3 total)" line each
    if ProEnchantersOptions and ProEnchantersOptions["OneItemPerLine"] == true and PESendAnnounceList then
        local items = {}
        for materialName, quantity in pairs(missingMats) do
            local itemId = tostring(materialName):match(":(%d+):")
            local material = materialName
            if itemId then
                local _, itemLink = C_Item.GetItemInfo(tonumber(itemId))
                material = itemLink or C_Item.GetItemNameByID(tonumber(itemId)) or materialName
            end
            local totalQty = (tonumber(quantity.q) or 0) + (tonumber(quantity.r) or 0)
            table.insert(items, quantity.q .. "x " .. tostring(material) .. " (" .. quantity.r .. " received / " .. totalQty .. " total)")
        end
        if #items == 0 then
            return
        end
        if customerName then
            local enchLink = (PEGetEnchantLink and PEGetEnchantLink(enchantID, enchantName)) or enchantName
            local enchStats = (CombinedEnchants and CombinedEnchants[enchantID] and CombinedEnchants[enchantID].stats) or ""
            PESendAnnounceList(customerName, "Mat's Missing for " .. enchLink .. enchStats .. ":", items)
        else
            print("No Customer Name found")
        end
        return
    end

    -- Convert the totalMaterials table back into a string
    local itemcount = 1
    currentString = ""
    for materialName, quantity in pairs(missingMats) do
        local itemId = tostring(materialName):match(":(%d+):")
        local material = materialName
        if itemId then
            local _, itemLink = C_Item.GetItemInfo(tonumber(itemId))
            material = itemLink or C_Item.GetItemNameByID(tonumber(itemId)) or materialName
        end
        local addition = quantity.q .. "x " .. tostring(material) .. "(" .. quantity.r .. " received)"
        if itemcount == 6 then
            table.insert(AllMatsMissing, currentString)
            currentString = addition
            itemcount = 2
        else
            if itemcount >= 2 then
                currentString = currentString .. ", "
            end
            currentString = currentString .. addition
            itemcount = itemcount + 1
        end
    end

    if itemcount > 0 then
        table.insert(AllMatsMissing, currentString)
    end


    if customerName then
        if ProEnchantersOptions["WhisperMats"] == true and customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's Missing for " .. enchantName .. ": " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mat's Missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        elseif CheckIfPartyMember(customerName) == true then
            local capPlayerName = CapFirstLetter(customerName)
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's Missing for " .. enchantName .. ": " .. matsString
                    SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mat's Missing: " .. matsString
                    SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        elseif customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's Missing for " .. enchantName .. ": " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mat's Missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        else
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's Missing for " .. enchantName .. ": " .. matsString
                    SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mat's Missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        end
    else
        print("No Customer Name found")
        --Whisper/say trade target Missing Mats
    end
end

function ProEnchantersGetAnnounceMatsDiff(customerName)
    local customerName = string.lower(customerName)
    local matsNeeded = {}
    local matsNeededQuantity = 0
    local matsRemaining = {}
    local matsRemainingQuantity = 1
    local matsDiff = {}
    local matsMissingCheck = 0
    local enchantCounts = {}
    -- Assuming ProEnchantersTradeHistory[customerName] is a list (table in Lua) of items
    if ProEnchantersTradeHistory[customerName] == nil then
        local line = "No customer name found"
        matsMissingCheck = 1
        table.insert(matsDiff, line)
        return matsDiff, matsMissingCheck
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}

            -- Create Mats Remaining table
            if useAllMats == true then
                local _, allMatsAvailable = PESearchInventoryForItems()
                for itemID, quantity in pairs(allMatsAvailable) do -- change this to check inventory
                    matsRemaining[itemID] = quantity
                end
            else
                for material, quantity in pairs(frameInfo.ItemsTradedIn) do
                    local itemId = material:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    matsRemaining[itemId] = quantity
                end
            end

            -- For each slot 1,6 in trade window, get item and itemcount
            --
            --[[local tradetargetName = UnitName("NPC")
			if PEtradeWho == nil then
				return {"No info to display"}
			end
			local tradetargetloweredName = string.lower(tradetargetName)
			local SlotTypeInput = ""]]

            for slot = 1, 6 do
                local _, _, targetQuantity = GetTradeTargetItemInfo(slot)
                local targetItemLink = GetTradeTargetItemLink(slot)

                if targetItemLink ~= nil then
                    local itemId = targetItemLink:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    if matsRemaining[itemId] then
                        local currentAmount = tonumber(matsRemaining[itemId])
                        local newAmount = currentAmount + targetQuantity
                        matsRemaining[itemId] = newAmount
                    else
                        matsRemaining[itemId] = targetQuantity
                    end
                end
            end

            -- Check if the Enchants table is empty
            if next(frameInfo.Enchants) == nil then
                -- The Enchants table is empty, return or break as needed
                local line = "No requested enchants detected"
                matsMissingCheck = 2
                table.insert(matsDiff, line)
                return matsDiff, matsMissingCheck
            end

            local totalMaterials = {}

            -- Get the total materials required for each enchantment
            for _, enchantID in ipairs(frameInfo.Enchants) do
                enchantCounts[enchantID] = (enchantCounts[enchantID] or 0) + 1
            end

            for enchantID, count in pairs(enchantCounts) do
                local materials = ProEnchants_GetReagentList(enchantID, count)
                -- Split materials string into individual materials and sum up
                for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    totalMaterials[material] = (totalMaterials[material] or 0) + quantity
                end
            end

            -- Convert the totalMaterials table back into a string and add to matsNeeded table
            for material, quantity in pairs(totalMaterials) do
                local itemId = material:match(":(%d+):")
                local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                matsNeeded[itemId] = quantity
            end

            -- Do Math for Mats Diff
            for mat, quantity in pairs(matsNeeded) do
                local matReqName = mat
                matsNeededQuantity = quantity
                matsRemainingQuantity = 0
                if matsRemaining[mat] then
                    matsRemainingQuantity = tonumber(matsRemaining[mat])
                end
                if matsRemainingQuantity < matsNeededQuantity and not PEGetBoPItemSet()[tonumber(mat)] then
                    local missingAmount = matsNeededQuantity - matsRemainingQuantity
                    matsDiff[mat] = { q = missingAmount, r = matsRemainingQuantity }
                end
            end
            if next(matsDiff) == nil then
                matsMissingCheck = 1
                return { "No missing mats found" }, matsMissingCheck
            end
            return matsDiff, matsMissingCheck
        end
    end
    if matsDiff == nil then
        matsMissingCheck = 1
        return { "No info to display" }, matsMissingCheck
    end
end

function LinkAllMissingMats(customerName)
    local customerName = string.lower(customerName)
    local missingMats = {}
    local currentString = ""
    local AllMatsMissing = {}
    local itemcount = 1
    local check = 0

    -- For each in missingMats do the 1-5 max per line then new line etc before whispering or sending message, also figure out a way to include a button or hook last pressed secureaction button and if enchant click failed generate the linkmissingmats based on the enchantID of the spell button?
    missingMats, check = ProEnchantersGetAnnounceMatsDiff(customerName)
    missingMats = missingMats or {}

    if check >= 1 then
        --print(missingMats[1])
        return
    end

    -- One item per line (setting): the requested enchants, then one "- 2x [Mat] (1 received / 3 total)" line each
    if ProEnchantersOptions and ProEnchantersOptions["OneItemPerLine"] == true and (PESendAnnounceSections or PESendAnnounceList) then
        local items = {}
        for itemId, quantity in pairs(missingMats) do
            local material = select(2, C_Item.GetItemInfo(itemId)) or tostring(itemId)
            local totalQty = (tonumber(quantity.q) or 0) + (tonumber(quantity.r) or 0)
            table.insert(items, quantity.q .. "x " .. tostring(material) .. " (" .. quantity.r .. " received / " .. totalQty .. " total)")
        end
        if #items == 0 then
            return
        end
        if customerName then
            if PESendAnnounceSections then
                local reqEnchants = GetAllReqEnchNoLink and GetAllReqEnchNoLink(customerName) or {}
                PESendAnnounceSections(customerName, {
                    { header = "All Enchants Req:", items = reqEnchants },
                    { header = "Mat's still missing:", items = items },
                })
            else
                PESendAnnounceList(customerName, "Mat's still missing:", items)
            end
        else
            print("No Customer Name found")
        end
        return
    end

    -- Convert table into line for sending

    for itemId, quantity in pairs(missingMats) do
        --local itemId = material:match(":(%d+):")
        local material = select(2, C_Item.GetItemInfo(itemId))
        local addition = quantity.q .. "x " .. material .. "(" .. quantity.r .. " received)"
        if itemcount == 6 then
            table.insert(AllMatsMissing, currentString)
            currentString = addition
            itemcount = 2
        else
            if itemcount >= 2 then
                currentString = currentString .. ", "
            end
            currentString = currentString .. addition
            itemcount = itemcount + 1
        end
    end

    if itemcount > 0 then
        table.insert(AllMatsMissing, currentString)
    end

    if customerName then
        if ProEnchantersOptions["WhisperMats"] == true and customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        elseif CheckIfPartyMember(customerName) == true then
            local capPlayerName = CapFirstLetter(customerName)
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        elseif customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        else
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mat's still missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        end
    else
        print("No Customer Name found")
        --Whisper/say trade target Missing Mats
    end
end

function ProEnchantersGetConvertableMats(customerName)
    local customerName = string.lower(customerName)
    local matsConvertable = {}
    local matsRemaining = {}
    -- Assuming ProEnchantersTradeHistory[customerName] is a list (table in Lua) of items
    if ProEnchantersTradeHistory[customerName] == nil then
        --print("No trade history for customer:", customerName)
        return {}, false -- Return an empty table and false if no trade history exists
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}

            -- Create Mats Remaining table
            if useAllMats == true then
                local _, allMatsAvailable = PESearchInventoryForItems()
                for itemID, quantity in pairs(allMatsAvailable) do -- change this to check inventory
                    matsRemaining[itemID] = quantity
                    --print(itemID .. " added to matsRemaining table with quantity " .. quantity)
                end
            else
                for material, quantity in pairs(frameInfo.ItemsTradedIn) do
                    local itemId = material:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    matsRemaining[itemId] = quantity
                    --print(itemId .. " added to matsRemaining table with quantity " .. quantity)
                end
            end

            for index, cId in ipairs(PEConvertablesId) do
                for id, quantity in pairs(matsRemaining) do
                    --print("comparing " .. id .. " to " .. cId)
                    if string.find(id, cId, 1, true) then
                        --print("id matches cId in GetConvertableMats")
                        matsConvertable[cId] = { name = PEConvertablesName[index], quantity = quantity, id = id }
                        --print("adding " .. cId .. " to table with values: name- " .. PEConvertablesName[index] .. " quantity- " .. quantity)
                        break
                    end
                end
            end
            return matsConvertable, true
        end
    end
    return {}, false
end

-- After a convert button was used: the customer's essences in the work order become the other size.
-- bagCountBefore is how many of the used essence were in the bags when the button was pressed. The
-- conversion is counted only when that many have actually gone from the bags (before, the bag count was
-- compared with what the customer had given, which was wrong whenever the enchanter carried some too).
function ProEnchantersConvertMats(customerName, index, bagCountBefore)
    local customerName = string.lower(customerName)
    if ProEnchantersTradeHistory[customerName] == nil or useAllMats == true then
        return
    end
    local fromName, toIndex = PEConvertablesName[index], nil
    if not fromName then
        return
    end
    local lesser = string.find(fromName, "Lesser", 1, true) ~= nil
    toIndex = lesser and index + 1 or index - 1
    local fromID, toID = tonumber(PEConvertablesId[index]), tonumber(PEConvertablesId[toIndex])
    local toName = PEConvertablesName[toIndex]
    if not fromID or not toID or not toName then
        return
    end
    local used, made = 3, 1
    if not lesser then
        used, made = 1, 3
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
            local held = 0
            for key, quantity in pairs(frameInfo.ItemsTradedIn) do
                if PETradedItemID(key) == fromID then
                    held = held + (tonumber(quantity) or 0)
                end
            end
            if held < used then
                return -- not enough of the customer's essences to convert
            end
            local _, inBags = PESearchInventoryForItems()
            local now = tonumber(inBags and inBags[fromID]) or 0
            local converted
            if bagCountBefore then
                converted = (bagCountBefore - now) >= used
            else
                converted = now ~= held -- the old check, for callers that do not pass the bag count
            end
            if not converted then
                return -- not converted in the game (for example bags full)
            end
            local fromLink = select(2, C_Item.GetItemInfo(fromID)) or ("item:" .. fromID .. ":")
            local toLink = select(2, C_Item.GetItemInfo(toID)) or ("item:" .. toID .. ":")
            PEAdjustTradedMats(frameInfo, fromLink, -used)
            PEAdjustTradedMats(frameInfo, toLink, made)
            AddTradeLine(customerName,
                TAN .. "Converted " .. used .. " " .. fromName .. " to " .. made .. " " .. toName .. ColorClose)
            return
        end
    end
end

function PETestItemInfo(input)
    -- Attempt to return item name once
    local itemName = C_Item.GetItemNameByID(input)

    -- Start repeating timer attempting to input name = id into a table per item ID
    local myTimer = C_Timer.NewTicker(2, function(self)
        -- once itemName returns properly, add it to table as name = id
            if itemName then
                if ProEnchantersTables then
                    if not ProEnchantersTables.ItemCache then
                        ProEnchantersTables.ItemCache = {}
                    end
                end
                ProEnchantersTables.ItemCache[itemName] = input
                self:Cancel()
            else
                -- repeat trying to get itemName on each timer loop if it did not exist previously
                itemName = C_Item.GetItemNameByID(input)
            end
        end, 15) -- repeat 15 times per item ID to ensuse all item IDs are entered
end

function PETestItemCacheTimed()

    local count = 0

    -- Create tables if not existing
    if not ProEnchantersTables then
        ProEnchantersTables = {}
    end
    if not ProEnchantersTables.ItemCache then
        ProEnchantersTables.ItemCache = {}
    end

    -- Start loop for all items, items in PEAllItems are all available equipable items in chest/gloves/wrists/boots/weapons
    for _, input in ipairs(PEAllItems) do
        local flag = false
        local itemname = ""
        -- If item already exists in item cache, set flag to true to skip it
        for name, id in pairs(ProEnchantersTables.ItemCache) do
            if id == input then
                flag = true
                itemname = name
                break
            end
        end
        -- if item did not exist in cache table, start timer for putting it into the table
        if flag == false then
            PETestItemInfo(input)
            count = count + 1
        end
    end

    -- 1381 items currently fail to cache in WoW classic that were exported from wowhead, this number will need to be adjusted next phase when items are added
    count = count - 1381 -- number of items that are not cacheable

    if count > 0 then
        print(count .. " items attempting to cache, please wait 30 seconds for cacheing to complete (when all items are cached this message should no longer display on addon load)")
        local myTimer2 = C_Timer.NewTicker(30, function(self) print("Caching should be completed") end, 1)
    end
    if count == 0 then
        --print("all items cached")
    end
end

-- Testing Function -- 
function PETestSlotItem(itemID)
    local _, _, _, itemEquipLoc, _, _, _ = C_Item.GetItemInfoInstant(itemID)
    print(itemEquipLoc)
end

-- EnchantsName is built once from CombinedEnchants during addon startup.
-- Keep its natural-order key list between trade refreshes instead of sorting
-- the same table every time a customer changes a trade slot.
local function PEGetSortedEnchantNameKeys()
    if not PEEnchantNameSortedKeys or PEEnchantNameSortedSource ~= EnchantsName then
        local keys = {}
        for key in pairs(EnchantsName or {}) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a, b)
            local numA = tonumber(tostring(a):match('%d+'))
            local numB = tonumber(tostring(b):match('%d+'))
            if numA and numB and numA ~= numB then
                return numA < numB
            end
            return tostring(a) < tostring(b)
        end)
        PEEnchantNameSortedKeys = keys
        PEEnchantNameSortedSource = EnchantsName
    end
    return PEEnchantNameSortedKeys
end

local PE_TRADE_MAX_BUTTONS = 10         -- same cap as before: requested and other buttons together
local PE_TRADE_REQUIRE_BAG_MATS = true  -- ready also needs a full set of the mats in the enchanter's bags

local PE_TRADE_SLOT_NAMES = {
    ['INVTYPE_CHEST'] = "Chest",
    ['INVTYPE_ROBE'] = "Chest",
    ['INVTYPE_FEET'] = "Boots",
    ['INVTYPE_WRIST'] = "Bracer",
    ['INVTYPE_HAND'] = "Gloves",
    ['INVTYPE_CLOAK'] = "Cloak",
    ['INVTYPE_WEAPON'] = "Weapon",
    ['INVTYPE_SHIELD'] = "Shield",
    ['INVTYPE_2HWEAPON'] = "Weapon",
    ['INVTYPE_WEAPONMAINHAND'] = "Weapon",
    ['INVTYPE_WEAPONOFFHAND'] = "Weapon",
    ['INVTYPE_HOLDABLE'] = "Off-Hand",
    -- WoW Forever adds necklace enchants (Enchants_Forever.lua); harmless on
    -- Classic, which has no enchant with this slot
    ['INVTYPE_NECK'] = "Necklace"
}

-- Slot name of the item in the customer's trade slot 7 ("Boots", "Weapon", ...).
-- nil = no item in the slot, "Unknown" = an item that cannot be enchanted from the list above.
local function PEGetTradeItemSlotType()
    local tItemLink = GetTradeTargetItemLink(7)
    local tItemName = GetTradeTargetItemInfo(7)
    if not tItemName and not tItemLink then
        return nil
    end
    local tItemID
    if tItemName then
        tItemID = ProEnchantersTables.ItemCache[tItemName]
    end
    local itemEquipLoc
    if tItemID then
        itemEquipLoc = select(4, C_Item.GetItemInfoInstant(tItemID))
    elseif tItemLink then
        itemEquipLoc = select(9, C_Item.GetItemInfo(tItemLink))
    end
    if ProEnchantersOptions["DebugLevel"] == 66 then
        print("Trade slot 7 equip location: " .. tostring(itemEquipLoc))
    end
    return PE_TRADE_SLOT_NAMES[itemEquipLoc] or "Unknown"
end

-- "2x Large Brilliant Shard, 4x Dream Dust": what the enchanter is short of in the bags for this enchant
function PETradeBagMissingText(key)
    local frame = _G["ProEnchantersTradeWindowFrame"]
    local state = frame and frame.tradeState
    local missing = state and state.bagMissing and state.bagMissing[key]
    if not missing then
        return ""
    end
    local parts = {}
    for itemID, short in pairs(missing) do
        local name = C_Item.GetItemInfo(itemID) or C_Item.GetItemNameByID(itemID) or ("Item " .. itemID)
        parts[#parts + 1] = short .. "x " .. name
    end
    table.sort(parts)
    return table.concat(parts, ", ")
end

-- Places the buttons from the numbers in frame.tradeState and the text in the search box.
-- Also used on its own while typing in the search box.
function PETradeWindowLayout()
    local frame = _G["ProEnchantersTradeWindowFrame"]
    if not frame or not frame.tradeButtons then
        return
    end
    for _, b in pairs(frame.tradeButtons) do
        b.button:Hide()
        b.bg:Hide()
        b.icon:Hide()
    end
    local state = frame.tradeState
    if not state then
        frame.searchBg:Hide()
        frame.searchBox:Hide()
        return
    end

    local enchxOffset = 15
    local enchyOffset = 0
    local buttoncount = 0

    -- Returns false once the button cap is reached
    local function place(key)
        if buttoncount >= PE_TRADE_MAX_BUTTONS then
            return false
        end
        local b = frame.tradeButtons[key]
        if not b then
            return true
        end
        b.button.setState(state.ready[key] == true, state.reason[key])
        b.bg:ClearAllPoints()
        b.bg:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
        b.button:ClearAllPoints()
        b.button:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
        b.bg:Show()
        b.button:Show()
        enchyOffset = enchyOffset + 50
        buttoncount = buttoncount + 1
        return true
    end

    -- 1 and 2: what the customer asked for. Ready ones first (lowest), missing mats above them.
    for pass = 1, 2 do
        for _, key in ipairs(state.requestedKeys) do
            if (state.ready[key] == true) == (pass == 1) then
                if not place(key) then
                    break
                end
            end
        end
    end

    -- 3: the search box
    frame.searchBg:ClearAllPoints()
    frame.searchBg:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
    frame.searchBox:ClearAllPoints()
    frame.searchBox:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset + 1)
    frame.searchBg:Show()
    frame.searchBox:Show()
    enchyOffset = enchyOffset + 25

    -- 4 to 7: all other enchants that match the search
    local search = string.lower(strtrim(frame.searchBox:GetText() or ""))
    local favorites = ProEnchantersOptions.favorites or {}
    local groups = {
        { fav = true, ready = true },
        { fav = false, ready = true },
        { fav = true, ready = false },
        { fav = false, ready = false },
    }
    for _, group in ipairs(groups) do
        for _, key in ipairs(state.otherKeys) do
            if (favorites[key] == true) == group.fav and (state.ready[key] == true) == group.ready then
                local b = frame.tradeButtons[key]
                if b and (search == "" or string.find(b.button.searchText, search, 1, true)) then
                    if not place(key) then
                        break
                    end
                end
            end
        end
    end
end

-- Trade window: is this enchant button one of the work order's requested enchants (the bottom group)?
function PETradeIsRequested(key)
    local frame = ProEnchantersTradeWindowFrame
    local state = frame and frame.tradeState
    for _, requestedKey in ipairs(state and state.requestedKeys or {}) do
        if requestedKey == key then
            return true
        end
    end
    return false
end

-- Trade window: is it one of the other enchants (the group above the search box)?
function PETradeIsOther(key)
    local frame = ProEnchantersTradeWindowFrame
    local state = frame and frame.tradeState
    for _, otherKey in ipairs(state and state.otherKeys or {}) do
        if otherKey == key then
            return true
        end
    end
    return false
end

-- Trade window right-click:
--   a requested enchant: taken off the trade partner's work order (one at a time when asked for twice),
--   it moves up to the other enchants. Handy when an Enchant Specific Trigger added one they no longer want.
--   any other enchant: added to their work order, it moves down to the requested enchants.
-- Returns "removed", "added" or nil.
function PETradeToggleRequestedEnchant(key)
    local requested = PETradeIsRequested(key)
    if not requested and not PETradeIsOther(key) then
        return nil
    end
    local target = PEGetUnitName("NPC")
    if not target or target == "" then
        return nil
    end
    target = string.lower(target)
    if requested then
        RemoveRequestedEnchant(target, key)
    else
        AddRequestedEnchant(target, key)
    end
    ProEnchantersUpdateTradeWindowButtons(target)
    return requested and "removed" or "added"
end

function ProEnchantersUpdateTradeWindowButtons(customerName)
    -- Trade contents and inventory can change between refreshes. These caches
    -- intentionally live for this refresh only.
    PETradeInventorySnapshot = nil
    PETradeInventoryByLinkSnapshot = nil
    PETradeOfferedMatsSnapshot = nil
    PETradeMaterialSnapshots = {}
    PETradeWorkOrderSnapshot = nil
    local frame = _G["ProEnchantersTradeWindowFrame"]
    if customerName == nil or not frame or not frame.tradeButtons then
        return
    end
    customerName = string.lower(customerName)

    -- A different customer starts with an empty search
    if frame.tradeSearchCustomer ~= customerName then
        frame.tradeSearchCustomer = customerName
        frame.searchBox:SetText("")
    end

    ProEnchantersUpdateTradeWindowText(customerName)

    -- The customer's active work order
    local workOrder
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName
            and string.lower(frameInfo.Frame.customerName) == customerName then
            workOrder = frameInfo
            break
        end
    end
    if not workOrder then
        frame.tradeState = nil
        PETradeWindowLayout()
        PETradeMaterialSnapshots = nil
        return
    end
    PETradeWorkOrderSnapshot = {
        customerName = customerName,
        frameInfo = workOrder
    }

    -- Which slot is the customer's item for? No item, or one we cannot place, means no slot filter.
    local slotType = PEGetTradeItemSlotType()
    if slotType == "Unknown" then
        slotType = nil
    end
    if ProEnchantersOptions["DebugLevel"] == 66 then
        print("updating trade buttons for " .. customerName .. ", slot type: " .. tostring(slotType))
    end

    -- What the enchanter carries. One scan per refresh, shared with ProEnchantersGetSingleMatsDiff.
    local bags = {}
    local byLink, byID = PESearchInventoryForItems()
    PETradeInventoryByLinkSnapshot = byLink or {}
    PETradeInventorySnapshot = byID or {}
    for itemID, quantity in pairs(PETradeInventorySnapshot) do
        bags[tonumber(itemID) or itemID] = tonumber(quantity) or 0
    end

    -- Mats other customers have traded in belong to them, but only as much as their remaining requested
    -- enchants still need. Leftovers (extra mats, enchants already done, enchants removed from the order)
    -- are not held back: those used to pile up across open work orders and grey out everyone's buttons.
    -- Use All Mats ignores this on purpose.
    if useAllMats ~= true then
        for _, otherInfo in pairs(ProEnchantersWorkOrderFrames) do
            local otherName = otherInfo and otherInfo.Frame and otherInfo.Frame.customerName
            if otherInfo ~= workOrder and not otherInfo.Completed and otherName
                and string.lower(otherName) ~= customerName then
                local stillNeeded = {}
                for _, enchantID in ipairs(otherInfo.Enchants or {}) do
                    for itemID, quantity in pairs(ProEnchantersGetReagentIDs(enchantID)) do
                        stillNeeded[itemID] = (stillNeeded[itemID] or 0) + quantity
                    end
                end
                local held = {}
                for itemLink, quantity in pairs(otherInfo.ItemsTradedIn or {}) do
                    local itemID = PETradedItemID(itemLink)
                    quantity = tonumber(quantity)
                    if itemID and quantity and quantity > 0 then
                        held[itemID] = (held[itemID] or 0) + quantity
                    end
                end
                for itemID, quantity in pairs(held) do
                    local reserved = math.min(quantity, stillNeeded[itemID] or 0)
                    if reserved > 0 and bags[itemID] then
                        bags[itemID] = math.max(0, bags[itemID] - reserved)
                        if ProEnchantersOptions["DebugLevel"] == 66 then
                            print("reserved " .. reserved .. "x " .. itemID .. " for " .. otherName)
                        end
                    end
                end
            end
        end
    end

    local state = {
        customerName = customerName,
        slotType = slotType,
        requestedKeys = {},
        otherKeys = {},
        ready = {},
        reason = {},
        bagMissing = {},
    }

    local function slotMatches(key)
        return slotType == nil or string.find(CombinedEnchants[key].name, slotType, 1, true) ~= nil
    end

    -- Ready when the mats are covered (traded in earlier, in the trade right now, or all mats with
    -- Use all mats) AND the enchanter has a full set in the bags, so the enchant can be cast right now
    -- and the customer's mats in the same trade pay for it.
    -- Bind on Pickup mats can never come from the customer: they only need to be in the bags.
    local bopSet = PEGetBoPItemSet()
    local function workOutReady(key)
        local matsDiff, matsMissing = ProEnchantersGetSingleMatsDiff(customerName, key, workOrder)
        if matsMissing == true then
            for _, missing in pairs(matsDiff) do
                if not missing.bop then
                    state.ready[key] = false
                    state.reason[key] = "customer"
                    return
                end
            end
            -- only Bind on Pickup mats are short: the enchanter has to supply them, the bag check below reports it
        end
        local short
        for itemID, requiredQuantity in pairs(ProEnchantersGetReagentIDs(key)) do
            if PE_TRADE_REQUIRE_BAG_MATS or bopSet[itemID] then
                local have = bags[tonumber(itemID) or itemID] or 0
                if have < requiredQuantity then
                    short = short or {}
                    short[itemID] = requiredQuantity - have
                end
            end
        end
        if short then
            state.ready[key] = false
            state.reason[key] = "bags"
            state.bagMissing[key] = short
            return
        end
        state.ready[key] = true
    end

    -- Requested enchants, in the order the customer asked for them
    local isRequested = {}
    for _, enchantID in ipairs(workOrder.Enchants or {}) do
        if not isRequested[enchantID] and CombinedEnchants[enchantID]
            and ProEnchantersCharOptions.filters[enchantID] == true
            and frame.tradeButtons[enchantID] and slotMatches(enchantID) then
            isRequested[enchantID] = true
            state.requestedKeys[#state.requestedKeys + 1] = enchantID
            workOutReady(enchantID)
        end
    end

    -- Every other enchant, by ENCH number
    for _, key in ipairs(PEGetSortedEnchantNameKeys()) do
        if not isRequested[key] and CombinedEnchants[key]
            and ProEnchantersCharOptions.filters[key] == true
            and frame.tradeButtons[key] and slotMatches(key) then
            state.otherKeys[#state.otherKeys + 1] = key
            workOutReady(key)
        end
    end

    frame.tradeState = state
    PETradeWindowLayout()

    -- Convert buttons (below the window), same as before
    local matsConvertable = ProEnchantersGetConvertableMats(customerName) or {}
    local enchxOffset = 15
    local convertyOffset = -30
    for i, id in ipairs(PEConvertablesId) do
        local name = PEConvertablesName[i]
        frame.namedButtons[name .. "bg"]:Hide()
        frame.namedButtons[name .. "button"]:Hide()
    end
    for i, id in ipairs(PEConvertablesId) do
        for index, cid in pairs(matsConvertable) do
            if string.find(id, cid.id, 1, true) then
                local name = PEConvertablesName[i]
                local buttonName = name .. "button"
                local buttonNameBg = name .. "bg"
                frame.namedButtons[buttonNameBg]:Show()
                frame.namedButtons[buttonName]:Show()
                frame.namedButtons[buttonName]:SetPoint("TOP", frame, "BOTTOM", -enchxOffset, convertyOffset)
                frame.namedButtons[buttonNameBg]:SetPoint("TOP", frame, "BOTTOM", -enchxOffset, convertyOffset)
                convertyOffset = convertyOffset - 35
            end
        end
    end

    PETradeInventorySnapshot = nil
    PETradeInventoryByLinkSnapshot = nil
    PETradeOfferedMatsSnapshot = nil
    PETradeMaterialSnapshots = nil
    PETradeWorkOrderSnapshot = nil
end

function ProEnchantersUpdateTradeWindowText(customerName)
    if customerName == nil then
        return
    end
    local customerName = string.lower(customerName)
    local tradewindowline = ""
    -- Get Trade Window Frame
    local frame = _G["ProEnchantersTradeWindowFrame"]
    local matsDiff = {}
    local currentTradeTarget = PEGetUnitName("NPC")
    -- While the trade window closes the trade partner is no longer the "NPC" unit: use the name passed in
    -- (this used to call ProEnchantersGetMatsDiff(nil), a Lua error on every trade that went through)
    if type(currentTradeTarget) ~= "string" or currentTradeTarget == "" then
        currentTradeTarget = customerName
    end

    matsDiff = ProEnchantersGetMatsDiff(currentTradeTarget)
    if type(matsDiff) ~= "table" then
        frame.tradewindowEditBox:SetText("No information found to display")
        return
    end
    if next(matsDiff) == nil then
        frame.tradewindowEditBox:SetText("No information found to display")
        return
    end

    for _, line in ipairs(matsDiff) do
        tradewindowline = tradewindowline .. line .. "\n"
    end
    frame.tradewindowEditBox:SetText(tradewindowline)
end

function RemoveWhisperTriggers()
    local frame = _G["ProEnchantersWhisperTriggersFrame"]

    if frame.fieldscmd then
        for _, f in ipairs(frame.fieldscmd) do
            f:Hide()
            f:SetParent(nil)
            f:ClearAllPoints()
        end
        for _, f in ipairs(frame.fieldsmsg) do
            f:Hide()
            f:SetParent(nil)
            f:ClearAllPoints()
        end
        wipe(frame.fieldscmd) -- Clear the table
        wipe(frame.fieldsmsg)
    end
end

function RemoveTradeWindowInfo()
    local frame = _G["ProEnchantersTradeWindowFrame"]
    for k, v in pairs(frame.namedButtons) do
        frame.namedButtons[k]:Hide()
    end
end

-- Add a new line to the trade history for a specific customer
function AddTradeLine(customerName, tradeLine)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "AddTradeLine"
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
    local tradeLine = string.gsub(tradeLine, "%[", "") -- Remove '['
    tradeLine = string.gsub(tradeLine, "%]", "")
    table.insert(ProEnchantersTradeHistory[customerName], tradeLine)
    UpdateTradeHistory(customerName)
end

function AddRequestedEnchant(customerName, reqEnchant)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "AddRequestedEnchant"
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
    local reqEnchantName = CombinedEnchants[reqEnchant].name
    reqEnchantName = LIGHTSEAGREEN ..
        "REQ ENCH: " ..
        ColorClose ..
        "|cFFDA70D6|Haddon:ProEnchanters:" ..
        "reqench" .. ":" .. reqEnchant .. ":" .. customerName .. ":1234|h[" .. reqEnchantName .. "]|h|r"
    table.insert(ProEnchantersTradeHistory[customerName], reqEnchantName)

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            -- Ensure that Enchants is initialized as a table
            frameInfo.Enchants = frameInfo.Enchants or {}

            -- Now safely add the enchantment
            table.insert(frameInfo.Enchants, reqEnchant)
            break
        end
    end
    UpdateTradeHistory(customerName)
end

function RemoveRequestedTradeLine(customerName, linetext)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "RemoveRequestedTradeLine"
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

    local count = #ProEnchantersTradeHistory[customerName]

    for i = count, 1, -1 do -- Iterate backwards to safely remove items
        local entry = ProEnchantersTradeHistory[customerName][i]
        if string.find(entry, linetext, 1, true) then
            table.remove(ProEnchantersTradeHistory[customerName], i)
            break
        end
    end
    UpdateTradeHistory(customerName)
end

function RemoveRequestedEnchant(customerName, reqEnchant)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "RemoveRequestedEnchant"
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

    local reqEnchantName = CombinedEnchants[reqEnchant].name -- Assuming this is defined somewhere

    local count = #ProEnchantersTradeHistory[customerName]

    for i = count, 1, -1 do -- Iterate backwards to safely remove items
        local entry = ProEnchantersTradeHistory[customerName][i]
        if string.find(entry, reqEnchantName, 1, true) then
            if string.find(entry, "REQ ENCH:", 1, true) then
                table.remove(ProEnchantersTradeHistory[customerName], i)
                break
            end
        end
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            -- Ensure that Enchants is initialized as a table
            frameInfo.Enchants = frameInfo.Enchants or {}

            -- Find the index of the enchantment to remove
            local indexToRemove = nil
            for index, enchInfo in ipairs(frameInfo.Enchants) do
                if enchInfo == reqEnchant then
                    indexToRemove = index
                    break
                end
            end

            -- If the enchantment was found, remove it
            if indexToRemove then
                table.remove(frameInfo.Enchants, indexToRemove)
            end
        end
    end
    UpdateTradeHistory(customerName)
end

-- Traded mats are counted per ITEM ID. Two links of the same item can differ as text (level or spec
-- fields, link colour), so looking one up by the exact link string can miss the entry that is there and
-- leave mats counted forever. All changes to ItemsTradedIn / ItemsTradedOut go through here.
function PETradedItemID(key)
    return tonumber(tostring(key):match(":(%d+):")) or tonumber(key)
end

-- Folds every key of this item in tbl into one key and returns it (or nil when the item is not there)
local function PETradedMergeKey(tbl, itemID)
    local keep
    for key, quantity in pairs(tbl) do
        if PETradedItemID(key) == itemID then
            if keep == nil then
                keep = key
            else
                tbl[keep] = (tonumber(tbl[keep]) or 0) + (tonumber(quantity) or 0)
                tbl[key] = nil
            end
        end
    end
    return keep
end

-- An enchant was done for this work order: its mats come off what the customer has given (held for them).
-- Anything the customer has not given was supplied by the enchanter (Use all mats, Bind on Pickup mats, or
-- an enchant cast without their mats) and is NOT recorded as owed: their next mats stay theirs. Mats the
-- customer hands over in the same trade as the enchant are counted first (PEdoTrade goes through the
-- slots in order), so they balance the enchant out.
function PEUseHeldMats(frameInfo, link, quantity)
    local itemID = PETradedItemID(link)
    quantity = tonumber(quantity)
    if not frameInfo or not itemID or not quantity or quantity <= 0 then
        return
    end
    frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
    local tradedIn = frameInfo.ItemsTradedIn
    local key = PETradedMergeKey(tradedIn, itemID)
    if not key then
        return
    end
    local left = (tonumber(tradedIn[key]) or 0) - quantity
    tradedIn[key] = left > 0 and left or nil
end

-- delta > 0: the customer gave this many (first pays back what they were short, the rest is held for them)
-- delta < 0: this many were used for them or handed back (first from what is held, the rest is a shortfall)
function PEAdjustTradedMats(frameInfo, link, delta)
    local itemID = PETradedItemID(link)
    delta = tonumber(delta)
    if not frameInfo or not itemID or not delta or delta == 0 then
        return
    end
    frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
    frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
    local tradedIn, tradedOut = frameInfo.ItemsTradedIn, frameInfo.ItemsTradedOut
    local inKey = PETradedMergeKey(tradedIn, itemID) or link
    local outKey = PETradedMergeKey(tradedOut, itemID) or link

    local from, to, fromKey, toKey = tradedOut, tradedIn, outKey, inKey
    if delta < 0 then
        from, to, fromKey, toKey = tradedIn, tradedOut, inKey, outKey
        delta = -delta
    end
    local have = tonumber(from[fromKey]) or 0
    local settled = math.min(have, delta)
    if settled > 0 then
        from[fromKey] = (have - settled > 0) and (have - settled) or nil
    end
    local rest = delta - settled
    if rest > 0 then
        to[toKey] = (tonumber(to[toKey]) or 0) + rest
    end
end

function FinishedEnchant(customerName, reqEnchant)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "FinishedEnchant"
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

    -- An enchant that could not be matched to the enchant list ("" or an unknown key): nothing to take off.
    -- Before, this went on to CombinedEnchants[""].materials and the error stopped PEdoTrade half way.
    if not reqEnchant or reqEnchant == "" or not (CombinedEnchants and CombinedEnchants[reqEnchant]) then
        if ProEnchantersOptions["DebugLevel"] == 66 then
            print("FinishedEnchant: no enchant matched (" .. tostring(reqEnchant) .. "), no mats taken off")
        end
        UpdateTradeHistory(customerName)
        return
    end

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            frameInfo.Enchants = frameInfo.Enchants or {}
            -- The mats this enchant used come off what the customer gave (by item ID); whatever they had not
            -- given came from the enchanter and is not counted as owed (see PEUseHeldMats)
            for itemID, quantity in pairs(ProEnchantersGetReagentIDs(reqEnchant)) do
                local link = select(2, C_Item.GetItemInfo(itemID)) or ("item:" .. itemID .. ":")
                PEUseHeldMats(frameInfo, link, quantity)
            end
            -- and the enchant comes off the requested list
            for index, enchInfo in ipairs(frameInfo.Enchants) do
                if enchInfo == reqEnchant then
                    table.remove(frameInfo.Enchants, index)
                    break
                end
            end
        end
    end
    UpdateTradeHistory(customerName)
end

function RemoveAllRequestedEnchant(customerName)
    local customerName = string.lower(customerName)
    if not ProEnchantersTradeHistory[customerName] then
        ProEnchantersTradeHistory[customerName] = {}
        if ProEnchantersOptions["DebugLevel"] == 50 then
            -- line to add to table
            local debugline = "RemoveAllRequestedEnchant"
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

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            -- Ensure that Enchants is initialized as a table
            frameInfo.Enchants = frameInfo.Enchants or {}
            -- Find the index of the enchantment to remove
            local count1 = #ProEnchantersTradeHistory[customerName]
            local count2 = #frameInfo.Enchants
            local entry = ""
            local reqEnchantName = ""
            local enchInfo = ""
            for i = count1, 1, -1 do -- Iterate backwards to safely remove items
                enchInfo = frameInfo.Enchants[count2]
                if enchInfo then     -- Ensure enchInfo is not nil
                    entry = ProEnchantersTradeHistory[customerName][i]
                    reqEnchantName = CombinedEnchants[enchInfo].name
                    if count2 < 1 then
                        break
                    end
                    count2 = count2 - 1
                    if string.find(entry, reqEnchantName, 1, true) then
                        if string.find(entry, "REQ ENCH:", 1, true) then
                            table.remove(ProEnchantersTradeHistory[customerName], i)
                        end
                    end
                end
            end
            frameInfo.Enchants = {}
        end
    end
    UpdateTradeHistory(customerName)
end

-- Get name of Ench
function GetEnchantName(reqEnchant, languageId)
    local language = ""
    if languageId == nil then
        language = "English"
    elseif languageId == "" then
        language = "English"
    else
        language = languageId
    end
    local enchName = PEenchantingLocales["Enchants"][reqEnchant][language]
    local enchStats = CombinedEnchants[reqEnchant].stats
    return enchName, enchStats
end

-- Function to get the trade history edit box for a given customer
function GetTradeHistoryEditBox(customerName)
    local customerName = string.lower(customerName)
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed then
            local frameCustomerName = frameInfo.Frame.customerName -- Assuming each frame has a 'customerName' property
            if frameCustomerName == customerName then
                return frameInfo.Frame
                    .tradeHistoryEditBox -- Assuming each frame has a 'tradeHistoryEditBox' property
            end
        end
    end
    return nil -- Return nil if no matching frame is found
end

-- Function to update trade history in EditBox
function UpdateTradeHistory(customerName)
    local customerName = string.lower(customerName)
    local tradeHistoryText = ""
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if frameInfo.Frame.customerName == customerName and not frameInfo.Completed then
            if ProEnchantersTradeHistory[customerName] then
                -- Iterate from the end to the start of the history
                for i = #ProEnchantersTradeHistory[customerName], 1, -1 do
                    local line = ProEnchantersTradeHistory[customerName][i]
                    if i == #ProEnchantersTradeHistory[customerName] then
                        tradeHistoryText = line                             -- Start with the last (newest) line
                    else
                        tradeHistoryText = tradeHistoryText .. "\n" .. line -- Prepend each line
                    end
                end
            end
            if tradeHistoryText == nil then
                tradeHistoryText = "No trade history to display"
            end
            frameInfo.Frame.tradeHistoryEditBox:SetText(tradeHistoryText)
            break -- Exit the loop once the correct frame is updated
        end
    end
end

function UpdateGoldTraded()

    if PEGoldTraded < 0 then
        local deficitAmount = -PEGoldTraded
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetText("Gold Traded: -" .. GetMoneyString(deficitAmount))
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetSize(
            string.len(ProEnchantersWorkOrderFrame.GoldTradedDisplay:GetText()) * 0.4 + 80, 25) -- Adjust size as needed
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetPoint("BOTTOMRIGHT", ProEnchantersWorkOrderFrame.closeBg,
            "BOTTOMRIGHT", -15, 0)
    else
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetText("Gold Traded: " .. GetMoneyString(PEGoldTraded))
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetSize(
            string.len(ProEnchantersWorkOrderFrame.GoldTradedDisplay:GetText()) * 0.4 + 80, 25) -- Adjust size as needed
        ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetPoint("BOTTOMRIGHT", ProEnchantersWorkOrderFrame.closeBg,
            "BOTTOMRIGHT", -15, 0)
    end
    if ProEnchantersGoldFrame:IsShown() then
        ProEnchantersGoldFrame:Hide()
        ProEnchantersGoldFrame:Show()
    end
end

function ResetGoldTraded()
    PEGoldTraded = 0
    ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetText("Gold Traded: " .. GetMoneyString(PEGoldTraded))
    ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetSize(
        string.len(ProEnchantersWorkOrderFrame.GoldTradedDisplay:GetText()) * 0.4 + 80, 25) -- Adjust size as needed
    ProEnchantersWorkOrderFrame.GoldTradedDisplay:SetPoint("BOTTOMRIGHT", ProEnchantersWorkOrderFrame.closeBg,
        "BOTTOMRIGHT", -15, 0)
end

function PEgetItemIDFromLink(itemLink)
    if (not itemLink
            or type(itemLink) ~= "string"
            or itemLink == ""
        ) then
        return false;
    end

    local _, itemID = strsplit(":", itemLink);
    itemID = tonumber(itemID);

    if (not itemID) then
        return false;
    end

    return itemID;
end

-- GetCoinText is gone on the mainline UI engine (WoW Forever); its replacement
-- lives in C_CurrencyInfo. Both return plain text ("1 Gold, 20 Silver"), which
-- matters because the tip amount is also sent in chat messages, where coin
-- textures (GetMoneyString) would not display.
local function PEGetCoinText(amount)
    if GetCoinText then
        return GetCoinText(amount)
    elseif C_CurrencyInfo and C_CurrencyInfo.GetCoinText then
        return C_CurrencyInfo.GetCoinText(amount)
    end
    return string.format("%dg %ds %dc", floor(amount / 10000), floor((amount % 10000) / 100), amount % 100)
end


function PETradeExpense(expense, customerName)
    -- expense is already checked for being "" in the calling function
    if expense == nil then
        return
    end

    local totalAmt = 0
    local amountG = 0
    local amountS = 0
    local amountC = 0

    -- Convert input to lowercase
    local expenseString = string.lower(tostring(expense))

    -- Replace full currency names with their abbreviations
    expenseString = expenseString:gsub("gold", "g")
    expenseString = expenseString:gsub("silver", "s")
    expenseString = expenseString:gsub("copper", "c")

    -- Remove whitespace
    expenseString = expenseString:gsub("%s+", "")

    -- Remove punctuation and symbols, keeping periods and letters
    expenseString = expenseString:gsub("[^%w%.]", "")

    -- Validate and remove unnecessary letters
    -- Unknown letters are only accepted when they appear before
    -- another digit, allowing inputs such as k3l5q2s9r5g.
    local cleanedString = ""
    local stringLength = #expenseString

    for i = 1, stringLength do
        local char = expenseString:sub(i, i)

        if char:match("%d") or char == "." or char == "g" or char == "s" or char == "c" then
            cleanedString = cleanedString .. char

        elseif char:match("%a") then
            -- Check whether another digit appears later in the string
            local hasFollowingDigit = false

            for j = i + 1, stringLength do
                if expenseString:sub(j, j):match("%d") then
                    hasFollowingDigit = true
                    break
                end
            end

            if not hasFollowingDigit then
                print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
                return
            end
        end
    end

    -- Collapse repeated currency letters (ggg -> g, sss -> s, etc.)
    cleanedString = cleanedString:gsub("g+", "g")
    cleanedString = cleanedString:gsub("s+", "s")
    cleanedString = cleanedString:gsub("c+", "c")

    -- If no currency letters exist, treat the entire amount as gold
    if not cleanedString:find("[gsc]") then
        local goldAmount = tonumber(cleanedString)

        if goldAmount == nil then
            print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
            return
        end

        totalAmt = math.floor(goldAmount * 10000 + 0.5)

    else
        -- Extract individual number/currency combinations
        local position = 1
        local foundAmount = false

        while position <= #cleanedString do
            -- Find the next group of digits, optionally containing a decimal
            local remainingString = cleanedString:sub(position)
            local numberString = remainingString:match("^(%d+%.?%d*)")

            if not numberString then
                print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
                return
            end

            -- Find the currency letter immediately following the number
            position = position + #numberString

            local currency = cleanedString:sub(position, position)

            if currency ~= "g" and currency ~= "s" and currency ~= "c" then
                print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
                return
            end

            local amount = tonumber(numberString)

            if amount == nil then
                print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
                return
            end

            -- Add the amount to the appropriate currency total
            if currency == "g" then
                amountG = amountG + amount * 10000
            elseif currency == "s" then
                amountS = amountS + amount * 100
            elseif currency == "c" then
                amountC = amountC + amount
            end

            foundAmount = true
            position = position + 1
        end

        if not foundAmount then
            print(RED .. "Failed to convert expense amount, please use expense popup to add to work order." .. ColorClose)
            return
        end

        -- Combine everything into raw copper
        totalAmt = math.floor(amountG + amountS + amountC + 0.5)
    end

    -- Add the total expense to the customer's information
    AddTradeLine(customerName, YELLOW .. "EXPENSE: " .. ColorClose .. "-" .. PEGetCoinText(totalAmt))
    PEGoldTraded = PEGoldTraded - totalAmt
    UpdateTradeHistory(customerName)
    UpdateGoldTraded()
    print("Added expense: " .. PEGetCoinText(totalAmt) .. " to work order for: " .. customerName)
end


function PEdoTrade(expense)
    local traded = false
    if not PEtradeWho or PEtradeWho == "" then
        PECaptureTradeWho()
    end
    local customerName = PEtradeWho or ""
    customerName = string.lower(customerName)
    local Time = date()

    -- Checks for if Traded
    if PlayerMoney > 0 or TargetMoney > 0 then
        traded = true
    end

    if ItemsTraded == true then
        traded = true
    end

    --[[if type(ProEnchantersLog[customerName]) ~= table then
		ProEnchantersLog[customerName] = {}
	end]]

    if traded and customerName == "" then
        print(RED .. "ProEnchanters could not tell who this trade was with, so it is logged without a name " ..
            "(it shows as (no name) in /pedata). Please report this with the /petradedebug output." .. ColorClose)
    end

    if traded then
        -- Trade Log Start Line
        -- AddTradeLine(customerName, IVORY .. "-- Trade at " .. Time .. " --" .. ColorClose)
        local OnTheClock = false
        if not ProEnchantersTradeHistory[customerName] then
            if ProEnchantersOptions["DebugLevel"] == 50 then
                -- line to add to table
                local debugline = "PEdoTrade"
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

        if ProEnchantersCharOptions["WorkWhileClosed"] == true then
            OnTheClock = true
        elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
            OnTheClock = true
        end

        -- Add Expense
        if expense ~= "" then
            PETradeExpense(expense, customerName)
        end

        if PlayerMoney > 0 then
            AddTradeLine(customerName, RED .. "OUT: " .. ColorClose .. PEGetCoinText(PlayerMoney))
            PEGoldTraded = PEGoldTraded - PlayerMoney
            UpdateTradeHistory(customerName)
        end

        -- Gold Per Hour: every completed trade on the clock counts toward the gold numbers
        -- (0 means a trade without a tip), and "Customers that tipped" notes this customer once
        -- for the session: did they get an enchant on their item, did they tip.
        if OnTheClock == true then
            local customerGotEnchant = false
            if ItemsTraded == true and PEtradeWhoItems and PEtradeWhoItems.target then
                for slot = 1, 7 do
                    local item = PEtradeWhoItems.target[slot]
                    if item and item.link and item.enchant and item.enchant ~= "" then
                        customerGotEnchant = true
                    end
                end
            end
            PERecordTrade(TargetMoney, customerGotEnchant)
            PERecordCustomerTrade(customerName, TargetMoney, customerGotEnchant)
        end

        if TargetMoney > 0 then
            AddTradeLine(customerName, YELLOW .. "IN: " .. ColorClose .. PEGetCoinText(TargetMoney))
            PEGoldTraded = PEGoldTraded + TargetMoney
            UpdateTradeHistory(customerName)
            if OnTheClock == true then
                if ProEnchantersLog[customerName] == nil then --ProEnchantersSessionLog
                    ProEnchantersLog[customerName] = {}
                end
                if ProEnchantersSessionLog[customerName] == nil then --ProEnchantersSessionLog
                    ProEnchantersSessionLog[customerName] = {}
                end
                table.insert(ProEnchantersLog[customerName], TargetMoney) -- Add new line to add to a temporary table for current session as well -- add to Helper_Cata, check text added in main window
                table.insert(ProEnchantersSessionLog[customerName], TargetMoney)
                if ProEnchantersOptions["TipMsg"] then
                    local tip = ""
                    if ProEnchantersOptions["SimplifyTips"] == true then
                        local gold = floor(TargetMoney / 1e4)
                        local silver = floor(TargetMoney / 100 % 100)
                        local copper = TargetMoney % 100
                        if copper > 0 then
                            tip = tostring(copper) .. "c"
                        end
                        if silver > 0 then
                            if tip == "" then
                                tip = tostring(silver) .. "s"
                            else
                                tip = tostring(silver) .. "s, " .. tip
                            end
                        end
                        if gold > 0 then
                            if tip == "" then
                                tip = tostring(gold) .. "g"
                            else
                                tip = tostring(gold) .. "g, " .. tip
                            end
                        end
                    else
                        tip = tostring(PEGetCoinText(TargetMoney))
                    end
                    local tipMsg = ProEnchantersOptions["TipMsg"]
                    local capPlayerName = CapFirstLetter(PEtradeWho)
                    local newTipMsg1 = string.gsub(tipMsg, "CUSTOMER", capPlayerName)
                    local newTipMsg2 = string.gsub(newTipMsg1, "MONEY", tip)
                    DoEmote(ProEnchantersOptions["TipEmote"], PEtradeWho)
                    --string.gsub(meResponseSender, "PLAYER", function(mePlayer2) table.insert(mePlayer, mePlayer2) return sender end)
                    if tipMsg == "" then
                        --print(PEtradeWho .. " tipped " .. tip)
                    else
                        if ProEnchantersOptions["AlwaysWhisperThanks"] == true then
                            SendChatMessage(newTipMsg2, "WHISPER", nil, PEtradeWho)
                        elseif CheckIfPartyMember(PEtradeWho) == true then
                            SendChatMessage(newTipMsg2, IsInRaid() and "RAID" or "PARTY")
                        else
                            SendChatMessage(newTipMsg2, "WHISPER", nil, PEtradeWho)
                        end
                    end
                else
                    DoEmote(ProEnchantersOptions["TipEmote"], PEtradeWho)
                    local tip = tostring(PEGetCoinText(TargetMoney))
                    local capPlayerName = CapFirstLetter(PEtradeWho)
                    if CheckIfPartyMember(PEtradeWho) == true then
                        SendChatMessage("Thanks for the " .. tip .. " tip " .. capPlayerName .. " <3",
                            IsInRaid() and "RAID" or "PARTY")
                    else
                        SendChatMessage("Thanks for the " .. tip .. " tip " .. capPlayerName .. " <3", "WHISPER", nil,
                            PEtradeWho)
                    end
                end
            end
            ProEnchantersGoldFrame.goldLogEditBox:SetText(PEGoldSessionLogText())
        end

        if ItemsTraded == true then
            -- Add Lines for Self traded items
            if PEtradeWhoItems.player then
                -- slot order: the customer's mats (slots 1-6) are counted before the enchant on slot 7 uses them
                for slot = 1, 7 do
                    local item = PEtradeWhoItems.player[slot]
                    if item and item.link then
                        if item.enchant and item.enchant ~= "" then
                            AddTradeLine(customerName, MAGENTA .. "ENCH: " .. ColorClose .. item.enchant)
                            AddTradeLine(customerName, MAGENTA .. "On My: " .. ColorClose .. item.link)
                        elseif item.link then
                            AddTradeLine(customerName,
                                LIGHTYELLOW .. "OUT: " .. item.quantity .. "x " .. ColorClose .. item.link)
                            for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
                                if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
                                    PEAdjustTradedMats(frameInfo, item.link, -(tonumber(item.quantity) or 0))
                                end
                            end
                        end
                    end
                end
            end

            -- Add Lines for Target traded items
            if PEtradeWhoItems.target then
                -- slot order: the customer's mats (slots 1-6) are counted before the enchant on slot 7 uses them
                for slot = 1, 7 do
                    local item = PEtradeWhoItems.target[slot]
                    if item and item.link then
                        if item.enchant and item.enchant ~= "" then
                            local enchantId = ""
                            for key, info in pairs(CombinedEnchants) do
                                if info.name == item.enchant
                                    or (ProEnchantersTables and ProEnchantersTables.Locales
                                        and ProEnchantersTables.Locales[key] == item.enchant) then
                                    enchantId = key
                                    break
                                end
                            end
                            if enchantId == "" and ProEnchantersOptions["DebugLevel"] == 66 then
                                print("PEdoTrade: no enchant in the list is called " .. tostring(item.enchant))
                            end
                        
                            if ProEnchantersOptions["DebugLevel"] == 99 then
                                if enchantId ~= nil or "" then
                                    print("item.enchant set to " .. tostring(item.enchant))
                                    print("enchantId set to " .. tostring(enchantId))
                                else
                                    print("enchantId returned nil or blank")
                                end
                            end
                            
                            FinishedEnchant(customerName, enchantId)
                            AddTradeLine(customerName,
                                MAGENTA ..
                                "ENCH: " .. ColorClose .. item.enchant .. MAGENTA .. " ON: " .. ColorClose .. item.link)
                            --AddTradeLine(customerName, MAGENTA .. "ON: " .. ColorClose .. item.link)
                        else
                            AddTradeLine(customerName,
                                LIGHTYELLOW .. "IN: " .. item.quantity .. "x " .. ColorClose .. item.link)
                            for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
                                if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
                                    PEAdjustTradedMats(frameInfo, item.link, tonumber(item.quantity) or 0)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    -- Trade Log End Line
    -- AddTradeLine(customerName, IVORY .. "-- Trade Completed --" .. ColorClose)
    PEresetCurrentTradeData()
    UpdateGoldTraded()
end

function PEresetCurrentTradeData()
    PlayerMoney, TargetMoney, PEtradeWho = 0, 0, ""
    PEtradeWhoItems = { player = {}, target = {} }
    ItemsTraded = false
    PETradeLocked = false
    -- reset other trade-related variables as needed
end

-- ---------------------------------------------------------------------------
-- Keeping track of the trade partner and what is in the trade
--
-- The trade window's events keep firing while it closes, and by then the trade partner is no longer the
-- "NPC" unit and the trade slots are empty. Re-reading the name, money and items on every event used to
-- overwrite a good reading with an empty one, so a trade could be logged under no name ("") or with
-- missing items. Now:
--   * the name is only ever replaced by a real name (falling back to the name shown in the trade window)
--   * money and items stop being re-read once both players have accepted or the window has closed
-- ---------------------------------------------------------------------------
PETradeOpen = false   -- between TRADE_SHOW and TRADE_CLOSED
PETradeLocked = false -- both players accepted: the trade's contents are final

local function PEValidTradeName(name)
    if type(name) ~= "string" or name == "" then
        return false
    end
    if issecretvalue and issecretvalue(name) then
        return false
    end
    return true
end

-- The trade partner's name, kept for the whole trade
function PECaptureTradeWho()
    local name = PEGetUnitName and PEGetUnitName("NPC")
    if not PEValidTradeName(name) and TradeFrameRecipientNameText and TradeFrameRecipientNameText.GetText then
        name = TradeFrameRecipientNameText:GetText()
    end
    if PEValidTradeName(name) then
        PEtradeWho = name
        LastTradedPlayer = name
    end
    PEtradeWho = PEtradeWho or ""
    return PEtradeWho
end

-- A new trade window: forget the last trade, then read who this one is with
function PEStartTradeSession()
    PEresetCurrentTradeData()
    PETradeOpen = true
    PECaptureTradeWho()
end

-- Can trade window events still change the money and items recorded for this trade?
function PETradeSnapshotAllowed()
    return PETradeOpen and not PETradeLocked
end

-- /petradedebug: prints every trade event with what the addon has recorded at that moment
local PE_TRADE_DEBUG_SKIP = { GET_ITEM_INFO_RECEIVED = true, ITEM_DATA_LOAD_RESULT = true }
function PETradeTrace(event, ...)
    if not (ProEnchantersOptions and ProEnchantersOptions.TradeDebug) or PE_TRADE_DEBUG_SKIP[event] then
        return
    end
    local detail = ""
    if event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" then
        local _, msg = ...
        if type(msg) ~= "string" or not (msg == ERR_TRADE_COMPLETE or msg == ERR_TRADE_CANCELLED
                or msg == ERR_TRADE_BAG_FULL or msg == ERR_TRADE_TARGET_BAG_FULL
                or msg == ERR_TRADE_TARGET_MAX_LIMIT_CATEGORY_COUNT_EXCEEDED_IS) then
            return -- not about the trade
        end
        detail = " '" .. msg .. "'"
    elseif event == "TRADE_ACCEPT_UPDATE" then
        local playerAccepted, targetAccepted = ...
        detail = " accepted " .. tostring(playerAccepted) .. "/" .. tostring(targetAccepted)
    end
    local items = 0
    for _, side in pairs(PEtradeWhoItems or {}) do
        for _, item in pairs(side) do
            if item and item.link then items = items + 1 end
        end
    end
    local npc = PEGetUnitName and PEGetUnitName("NPC")
    local line = event .. detail .. " | NPC unit: " .. tostring(npc) ..
        " | recorded: " .. tostring(PEtradeWho) .. ", out " .. tostring(PlayerMoney) .. "c, in " ..
        tostring(TargetMoney) .. "c, " .. items .. " items" ..
        (PETradeOpen and "" or " (window closed)") .. (PETradeLocked and " (locked)" or "")
    -- the same line again (the slot events fire once per slot): count it instead of printing it
    if line == PETradeTraceLast then
        PETradeTraceRepeats = (PETradeTraceRepeats or 0) + 1
        return
    end
    if (PETradeTraceRepeats or 0) > 0 then
        print("|cFF800080PE trade|r   (previous line " .. PETradeTraceRepeats .. " more times)")
    end
    PETradeTraceLast, PETradeTraceRepeats = line, 0
    print("|cFF800080PE trade|r " .. line)
end

SLASH_PETRADEDEBUG1 = "/petradedebug"
SlashCmdList["PETRADEDEBUG"] = function()
    ProEnchantersOptions.TradeDebug = not ProEnchantersOptions.TradeDebug
    print("|cFF800080ProEnchanters|r: trade debug " .. (ProEnchantersOptions.TradeDebug and "on" or "off"))
end

-- Check for Recent Msg - timepassed is 10 seconds, GetTime is seconds.miliseconds (60.100)
-- timepassed in seconds, add 10 seconds, compare current time in seconds
-- Names are compared without case or realm ("Effin Sham", "effin sham" and "effin sham-Realm" are the same),
-- the list is saved under the different spellings the invite messages use.
function CheckRecentlyWhispered(name)

        if ProEnchantersOptions["recentwhisperscheck"] ~= true then
            return false
        end

        local key = PEIgnoreKey(name)
        if key == "" then
            return false
        end
        for playername, timesent in pairs(ProEnchantersOptions["recentwhispers"]) do
            if PEIgnoreKey(playername) == key and (GetTime() < timesent + 180) then
                return true
            end
        end
    return false
end

-- You messaged this player yourself (e.g. shift+click linking an enchant and its mats): the addon's own
-- invite whispers skip them for the next 3 minutes, like after an invite whisper
function PEMarkRecentlyWhispered(name)
    local key = PEIgnoreKey(name)
    if key == "" or not ProEnchantersOptions then
        return
    end
    if type(ProEnchantersOptions["recentwhispers"]) ~= "table" then
        ProEnchantersOptions["recentwhispers"] = {}
    end
    ProEnchantersOptions["recentwhispers"][key] = GetTime()
end

-- Add counted whisper with current system time
function AddWhisperCount()
    table.insert(ProEnchantersOptions["whispercount"], GetTime())
end

-- Check for amount of whispers sent and return integer when whisper sent
function GetWhisperCount()
local whispercount = 0
    for i, timesent in ipairs(ProEnchantersOptions["whispercount"]) do
        if GetTime() < timesent+300 then
            whispercount = whispercount + 1
        else
            table.remove(ProEnchantersOptions["whispercount"], i)
        end
        return whispercount
    end
end

function WarnWhisperCounter()
    if ProEnchantersOptions["whispercountwarn"] == true then
        print("You have sent " .. string(GetWhisperCount()) .. " whispers in the last 5 minutes")
    end
end

-- Temp Ignore Functions

-- Temp ignores go on the Ignored Players list and come off it again on the next load
-- (or /pe cleartempignores). A player who is already ignored for good is left as they are.
function ClearTempIgnored(name)
    local key = PEIgnoreKey(name)
    local wasTemp = PEIgnoresArePermanent() -- permanent ignores: removing takes them off the list
    if type(ProEnchantersOptions.tempignore) == "table" then
        for i = #ProEnchantersOptions.tempignore, 1, -1 do
            if PEIgnoreKey(ProEnchantersOptions.tempignore[i]) == key then
                table.remove(ProEnchantersOptions.tempignore, i)
                wasTemp = true
            end
        end
    end
    if wasTemp then
        PERemoveIgnoredPlayer(name)
    end
    PERefreshIgnoreBoxes()
end

function ClearAllTempIgnored()
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("Attempting to clear all temp ignored")
    end
    if type(ProEnchantersOptions["tempignore"]) == "table" then
        for i = #ProEnchantersOptions.tempignore, 1, -1 do  -- Iterate backwards
            local name = ProEnchantersOptions.tempignore[i]
            if ProEnchantersOptions["DebugLevel"] == 6 then
                print("index " .. i .. " Attempting to clear " .. tostring(name) .. " from temp ignore and ignored players")
            end
            PERemoveIgnoredPlayer(name)
            -- versions before 14.0 kept temp ignores in the filter words
            if type(ProEnchantersOptions.filteredwords) == "table" then
                for i2 = #ProEnchantersOptions.filteredwords, 1, -1 do
                    if ProEnchantersOptions.filteredwords[i2] == name then
                        table.remove(ProEnchantersOptions.filteredwords, i2)
                    end
                end
            end
        end
    end
    ProEnchantersOptions["tempignore"] = {}
    PERefreshIgnoreBoxes()
end


function AddToTempIgnored(name)
    if type(ProEnchantersOptions["tempignore"]) ~= "table" then
        ProEnchantersOptions["tempignore"] = {}
    end
    -- already on the Ignored Players list (for good, or temp ignored already): nothing to do
    if PEAddIgnoredPlayer(name) and not PEIgnoresArePermanent() then
        table.insert(ProEnchantersOptions.tempignore, name)
    end
    PERefreshIgnoreBoxes()
end

-- Used to switch between "ignore" and "remove ignore" (right-click menu, message log, /peignore)
function CheckIfTempIgnored(name)
    if PEIgnoresArePermanent() then
        return PEIsOnOwnIgnoreList(name)
    end
    if ProEnchantersOptions.tempignore then
        local key = PEIgnoreKey(name)
        for i, n in ipairs(ProEnchantersOptions.tempignore) do
            if PEIgnoreKey(n) == key then
                return true
            end
        end
    end
	return false
end

-- Addon Invite Functions

function RemoveFromAddonInvited(name)
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("Checking to remove " .. name .. " from addon invited table")
    end
    for n, _ in pairs(ProEnchantersOptions.addoninvited) do
        if n == name then
            if ProEnchantersOptions["DebugLevel"] == 6 then
                print("Removing " .. name .. " from addon invited table")
            end
            ProEnchantersOptions.addoninvited[n] = nil
        end
    end
end

function AddToAddonInvited(name, invtype)
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("adding " .. name .. " to addon invited table")
    end
    if invtype == nil then
        invtype = "customerinvite"
    end
    if ProEnchantersOptions.addoninvited[name] then
	    return
    else
        ProEnchantersOptions.addoninvited[name] = invtype
    end
    if ProEnchantersOptions["DebugLevel"] == 6 then
        for n, t in pairs(ProEnchantersOptions.addoninvited) do
            if n == name then
                print(name .. " added with reason " .. t)
            end
        end
    end
end

function UpdateAddonInvited(name, invtype)
    if ProEnchantersOptions["DebugLevel"] == 50 then
        print("updating " .. name .. " with invtype " .. invtype)
    end
    if invtype == nil then
        invtype = "customerinvite"
    end
    if ProEnchantersOptions.addoninvited[name] then
        ProEnchantersOptions.addoninvited[name] = invtype
    else
        if ProEnchantersOptions["DebugLevel"] == 50 then
            print(name .. " not found")
        end
    end
end

function ClearAllAddonInvited()
	ProEnchantersOptions["addoninvited"] = {}
end

function CheckIfAddonInvited(name)
    if ProEnchantersOptions["DebugLevel"] == 50 then
        print("checking to remove " .. name .. " from addon invited table")
    end
    if ProEnchantersOptions.addoninvited then
        if ProEnchantersOptions["DebugLevel"] == 50 then
            print("starting check loop")
        end
        for n, t in pairs(ProEnchantersOptions.addoninvited) do
            if n == name then
                if ProEnchantersOptions["DebugLevel"] == 50 then
                    print(name .. " found, returning true with type " .. t)
                end
                return true, t
            end
        end
    end
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print(name .. " not found, returning false")
    end
	return false
end

-- afk sound setting mode

local function GetCVarSafe(cvarname)
    return tonumber(GetCVar(cvarname))
end

local function GetCVarSafeBool(cvarname)
    if GetCVarSafe(cvarname) then
        return true
    end
    return false
end

function PEafkMode(volume)
    if type(ProEnchantersOptions["soundsettings"]) ~= "table" then
        ProEnchantersOptions["soundsettings"] = {}
    end

    local vol = 1
    if volume ~= nil then
        vol = tonumber(volume)
        if type(vol) == "number" then
            vol = vol / 100
        else
            print("invalid number, setting volume to 100 percent, please choose between 1-100 next time")
            vol = 1
        end
    end

    if ProEnchantersOptions.soundsettings["afk"] == nil then
        ProEnchantersOptions.soundsettings["afk"] = false
    end

    if ProEnchantersOptions.soundsettings["afk"] == false then
        PESoundSettings = {
        se = GetCVar("Sound_EnableAllSound"),
        mv = GetCVarSafe("Sound_MasterVolume"),
        msv = GetCVarSafe("Sound_MusicVolume"),
        av = GetCVarSafe("Sound_AmbienceVolume"),
        ev = GetCVarSafe("Sound_SFXVolume"),
        dv = GetCVarSafe("Sound_DialogVolume"),
        sib = GetCVar("Sound_EnableSoundWhenGameIsInBG"),
        afk = true
        }

        if ProEnchantersOptions["DebugLevel"] == 7 then
            for n, v in pairs(PESoundSettings) do
                print(n .. ": " .. tostring(v))
            end
        end

        for n, v in pairs(PESoundSettings) do
            ProEnchantersOptions.soundsettings[n] = v
        end

        SetCVar("Sound_EnableAllSound", true)
        SetCVar("Sound_MasterVolume", vol)
        SetCVar("Sound_MusicVolume", 0)
        SetCVar("Sound_AmbienceVolume", 0)
        SetCVar("Sound_SFXVolume", 0)
        SetCVar("Sound_DialogVolume", 0)
        SetCVar("Sound_EnableSoundWhenGameIsInBG", true)

    elseif ProEnchantersOptions.soundsettings["afk"] == true then
        if ProEnchantersOptions["DebugLevel"] == 7 then
            for n, v in pairs(ProEnchantersOptions.soundsettings) do
                print(n .. ": " .. tostring(v))
            end
        end
        SetCVar("Sound_EnableAllSound", ProEnchantersOptions.soundsettings.se)
        SetCVar("Sound_MasterVolume", ProEnchantersOptions.soundsettings.mv)
        SetCVar("Sound_MusicVolume", ProEnchantersOptions.soundsettings.msv)
        SetCVar("Sound_AmbienceVolume", ProEnchantersOptions.soundsettings.av)
        SetCVar("Sound_SFXVolume", ProEnchantersOptions.soundsettings.ev)
        SetCVar("Sound_DialogVolume", ProEnchantersOptions.soundsettings.dv)
        SetCVar("Sound_EnableSoundWhenGameIsInBG", ProEnchantersOptions.soundsettings.sib)
        ProEnchantersOptions.soundsettings.afk = false

    end
end


-- Craftables Stuff

function PEGetSpellName(id) -- Getting Localized Names
    local name = C_Spell.GetSpellName(id)
    if ProEnchantersOptions["DebugLevel"] == 8 then
        if name ~= nil then
            print(name .. " found for spell name")
        else
            print("spell not found")
        end
    end
    return name
end

function PEGetSkillName(id) -- Getting Localized Names
    local name = C_TradeSkillUI.GetProfessionInfoBySkillLineID(id).professionName
    if ProEnchantersOptions["DebugLevel"] == 8 then
        if name ~= nil then
            print(name .. " found for spell name")
        else
            print("spell not found")
        end
    end
    return name
end

function PECreateLocaleProfessionsTable()
	local professions = {}
	for i = 1, #PEProfessionsOrder do
		local key = PEProfessionsOrder[i]
		local profData = PEProfessionsCombined[key]
		local profLocalizedName = PEGetSkillName(profData.profSpellId)
        if profLocalizedName ~= nil then
            professions[profLocalizedName] = {}
            professions[profLocalizedName]["LocalizedNames"] = {}
            professions[profLocalizedName]["SpellIDs"] = {}
        else
            print("create locale for professions failed")
        end
	
		for craftIndex = 1, #profData.craftIds do
			local spellLocalizedName = PEGetSkillName(profData.craftIds[craftIndex])
            if spellLocalizedName ~= nil then
                if profLocalizedName ~= spellLocalizedName then
                    table.insert(professions[profLocalizedName]["LocalizedNames"], spellLocalizedName)
                    table.insert(professions[profLocalizedName]["SpellIDs"], profData.craftIds[craftIndex])
                else
                    if ProEnchantersOptions["DebugLevel"] == 8 then
                        print(spellLocalizedName .. " matches profession name, skipping")
                    end
                end
            end
		end
	end

	return professions
end



--[[function PEGetSpellUsable(id) -- Worthless always returns true, not sure why
    local boolean, _ = C_Spell.IsSpellUsable(id)
    if ProEnchantersOptions["DebugLevel"] == 5 then
        print(tostring(boolean) .. " returned for usable")
    end
    return boolean
end]]

function PETestCastable(id) -- Counts how many times the spell could be cast currently, great for checking how many times you can do an enchant or craft an item
    local count = C_Spell.GetSpellCastCount(id)
    local name = PEGetSpellName(id)
    if ProEnchantersOptions["DebugLevel"] == 8 then
        print(tostring(count) .. " available casts on " .. name)
    end
    return name, count
end

function PECreateItemLocalizations()
    ProEnchantersOptions["reagents"] = {}
    for _, id in pairs(PEReagentItems) do
        local itemName, itemLink, itemQuality, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount, itemEquipLoc, itemTexture, sellPrice, classID, subclassID, bindType, expansionID, setID, isCraftingReagent = C_Item.GetItemInfo(id)
        ProEnchantersOptions["reagents"][id] = { ["itemName"] = itemName, ["itemLink"] = itemLink, ["itemSubType"] = itemSubType }
    end
end


-- Unused by maybe helpful in the future
function PEExpandTSHeaders()
    for index = GetNumTradeSkills(), 1, -1 do
        local _, skillType, _, isExpanded, _, _ = GetTradeSkillInfo(index)
        if skillType == "header" then
            ExpandTradeSkillSubClass(index)
        end
    end
end

function PEReplaceItemNamesWithLinks(spellId, amtreq)
    local craftmsg = ""
    local msg = ""
    local tempitemName = ""
    local spell = Spell:CreateFromSpellID(spellId)
    local spellName = spell:GetSpellName()
    local LocalLanguage = PELocales[GetLocale()]
    
        spell:ContinueOnSpellLoad(function()
        PEAddSpellToTooltip(spellId)end)

        if ProEnchantersOptions["DevMode"] == true then
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId] = {}
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["name"] = spellName
            --print(spellName)
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["slot"] = "temp"
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["spell_id"] = tonumber(spellId)
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["stats"] = spell:GetSpellDescription()
            ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["materials"] = {}
        end
        
        for i=1, GameTooltip:NumLines() do
            local text = _G["GameTooltipTextLeft"..i]:GetText()
            if text ~= nil then 
            -- Reagent Section
            local filterCheck = PEenchantingLocales["Reagents"][LocalLanguage]
            --print(LocalLanguage)
            
            local filtertext = string.lower(text)
                    if filtertext:find(string.lower(filterCheck), 1, true) then
                        --print("filtercheck matched: " .. filterCheck .. " in " .. filtertext)
                        msg = PEStripColourCodes(text)
                        msg = string.gsub(msg, filterCheck, "" )
                        --print("msg: " .. msg)
                        local newmsg = ""
                        local items = {}
                        -- Create Table of each Reagent
                        for item in string.gmatch(msg, '([^,]+)') do
                            -- Trim whitespace from start and end
                            item = item:gsub("^%s*(.-)%s*$", "%1")
                            table.insert(items, item)
                            
                        end

                        --[[for i, v in ipairs(items) do
                            print(v)
                        end]]

                        local function parseItem(str)
                            -- Extract item name and quantity inside parentheses
                            local name, quantity = string.match(str, "^(.-)%s*%((%d+)%)%s*$")
                            
                            if name then
                                -- Trim whitespace from name
                                name = name:gsub("^%s*(.-)%s*$", "%1")
                                quantity = tonumber(quantity) -- Convert quantity to number
                            else
                                -- No quantity found, name is entire string
                                name = str:gsub("^%s*(.-)%s*$", "%1")
                                quantity = nil
                            end
                            
                            return name, quantity
                        end
    
                        for i = 1, #items do 
                            local reagent, quantity = parseItem(items[i])
                            for id , t in pairs(ProEnchantersOptions.reagents) do
                            --print(t.itemName)
                                if t.itemName then
                                    tempitemName = t.itemName
                                    --print(tempitemName)
                                else
                                    tempitemName = "skipthisone"
                                end
                                if quantity == nil then
                                    quantity = 1
                                end
                                if reagent == tempitemName then -- Need to find a way to not replace Enchanted Iron Bar with Iron Bar during the check
                                    --print(t.itemName .. " found in " .. msg)
                                    local material = select(2, C_Item.GetItemInfo(id))
                                    local quant = tonumber(quantity) * tonumber(amtreq)
                                    --print(material)
                                    if ProEnchantersOptions["DevMode"] == true then
                                        --print(tostring(quant) .. "x " .. material)
                                        table.insert(ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["materials"], tostring(quant) .. "x " .. material)
                                    end

                                    if newmsg == "" then
                                        newmsg = material .. " x " .. quant
                                    else
                                        newmsg = newmsg .. ", " .. material .. " x " .. quant
                                    end
                                    --print(msg)
                                end
                            end
                        end
                        return newmsg
                    end
                end
            end
end

function PECreateCombinedEnchants(spellId)
    local craftmsg = ""
    local msg = ""
    local tempitemName = ""
    print(tostring(type(spellId)) .. " type found for spellId " .. spellId)
    local spell = Spell:CreateFromSpellID(spellId)
    print(spell:GetSpellName())
    local LocalLanguage = PELocales[GetLocale()]

        if spell:GetSpellName() == nil then
            return
        end
        spell:ContinueOnSpellLoad(function() end)
        PEAddSpellToTooltip(spellId)
        GameTooltip:Show()
        local spellName = spell:GetSpellName()

        ProEnchantersTables.CombinedEnchants["ENCH" .. spellId] = {}
        ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["name"] = spellName
        ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["slot"] = "temp"
        ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["spell_id"] = tonumber(spellId)
        ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["materials"] = {}
        print("tables created")
        for i=1, GameTooltip:NumLines() do
            print("checking gametooltip " .. i)
            local text = _G["GameTooltipTextLeft"..i]:GetText()
            print(text)
            if text ~= nil then
            -- Reagent Section
            local filterCheck = PEenchantingLocales["Reagents"][LocalLanguage]
            --print(LocalLanguage)
            
            local filtertext = string.lower(text)
                    if filtertext:find(string.lower(filterCheck), 1, true) then
                        --print("filtercheck matched: " .. filterCheck .. " in " .. filtertext)
                        msg = PEStripColourCodes(text)
                        msg = string.gsub(msg, filterCheck, "" )
                        --print("msg: " .. msg)
                        local newmsg = ""
                        local items = {}
                        -- Create Table of each Reagent
                        for item in string.gmatch(msg, '([^,]+)') do
                            -- Trim whitespace from start and end
                            item = item:gsub("^%s*(.-)%s*$", "%1")
                            table.insert(items, item)
                            
                        end

                        for i, v in ipairs(items) do
                            print(v)
                        end

                        local function parseItem(str)
                            -- Extract item name and quantity inside parentheses
                            local name, quantity = string.match(str, "^(.-)%s*%((%d+)%)%s*$")
                            
                            if name then
                                -- Trim whitespace from name
                                name = name:gsub("^%s*(.-)%s*$", "%1")
                                quantity = tonumber(quantity) -- Convert quantity to number
                            else
                                -- No quantity found, name is entire string
                                name = str:gsub("^%s*(.-)%s*$", "%1")
                                quantity = nil
                            end
                            
                            return name, quantity
                        end
    
                        for i = 1, #items do 
                            local reagent, quantity = parseItem(items[i])
                            for id , t in pairs(ProEnchantersOptions.reagents) do
                            --print(t.itemName)
                                if t.itemName then
                                    tempitemName = t.itemName
                                    --print(tempitemName)
                                else
                                    tempitemName = "skipthisone"
                                end
                                if quantity == nil then
                                    quantity = 1
                                end
                                if reagent == tempitemName then -- Need to find a way to not replace Enchanted Iron Bar with Iron Bar during the check
                                    --print(t.itemName .. " found in " .. msg)
                                    local material = select(2, C_Item.GetItemInfo(id))
                                    local quant = tonumber(quantity)
                                    print(tostring(quant) .. "x " .. material)
                                    table.insert(ProEnchantersTables.CombinedEnchants["ENCH" .. spellId]["materials"], tostring(quant) .. "x " .. material)
                                    --print(msg)
                                end
                            end
                        end
                        GameTooltip:ClearLines()
                        return newmsg
                    end
                end
            end
        

    
end

function PECreateCombinedEnchantsAll()
    local key = PEProfessionsOrder[1]
    local profData = PEProfessionsCombined[key]
    local profLocalizedName = PEGetSkillName(profData.profSpellId)
    for i = 1, 50 do --#profData.craftIds do
        print(tostring((profData.craftIds[i])))
        PECreateCombinedEnchants(profData.craftIds[i])
    end
end

function PECreateLocalesAllEnchants()
    if ProEnchantersTables == nil then
        ProEnchantersTables = {}
    else
        --print("ProEnchantersTables exists")
    end
    if ProEnchantersTables.Locales == nil then
        ProEnchantersTables.Locales = {}
    else
        --print("ProEnchantersTables.Locales exists")
    end
    --print("starting loop")
    for i, t in pairs(CombinedEnchants) do
    --print(tostring(i))
    local enchKey = tostring(i)
    --print(enchKey)
    local profLocalizedName = PEGetSpellName(t.spell_id)
    --print(profLocalizedName)
    ProEnchantersTables.Locales[enchKey] = profLocalizedName
    end
end

-- Msg Log Stuff

function PEUpdateMsgLog(name)--ProEnchantersMsgLogFrame.currentLogs
    ProEnchantersMsgLogFrame.textLogHeader:SetHeight(10000)
    local lowerName = string.lower(name)
    local currentLogs = ProEnchantersMsgLogFrame.currentLogs
    local fulltext = {}
    local existcheck = false
    local title = "All"

    if lowerName and lowerName ~= "" then
        -- Check for chat logs for name
        for _, n in pairs(ProEnchantersMsgLogHistory["loggedPlayers"]) do
            if n == lowerName then
                existcheck = true
                break
            end
        end

        if existcheck then
        -- If exists, Update currentLogs to name
            currentLogs = lowerName
        else 
            currentLogs = "all"
        end
    else
        currentLogs = "all"
    end

    if currentLogs == "all" then
        -- Get all messages for current open work orders
        if ProEnchantersMsgLogHistory["orderedTimes"][1] then
            for i = #ProEnchantersMsgLogHistory["orderedTimes"], 1, -1 do
                -- Msg creation
                local loggedTime = ProEnchantersMsgLogHistory["orderedTimes"][i]
                local line = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["msg"]
                local msgtype = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["msgtype"]

                -- Time Formatting
                local hour = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["hour"]
                local minute = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["minute"]
                local timeentry = ""
                if minute == 0 then
                    minute = "00"
                elseif minute < 10 then
                    minute = "0" .. tostring(minute)
                end

                if hour > 12 then
                    hour = hour - 12
                    timeentry = SUBWHITE .. "(" .. hour .. ":" .. minute .. "pm) " .. ColorClose
                else
                    timeentry = SUBWHITE .. "(" .. hour .. ":" .. minute .. "am) " .. ColorClose
                end

                -- Name Formatting 
                local name = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["name"]
                local capitalizedName = name:sub(1,1):upper() .. name:sub(2):lower()

                --[[ Final Formatting
                local fullentry = ""
                if msgtype == "whisper" then
                    fullentry = timeentry .. ORCHID .. "[" .. capitalizedName .. "] whispers: " .. line .. ColorClose
                elseif msgtype == "party" then
                    fullentry = timeentry .. CORNFLOWERBLUE .. "[Party] " .. "[" .. capitalizedName .. "]: " .. line .. ColorClose
                elseif msgtype == "raid" then
                    fullentry = timeentry .. ORANGERED .. "[Raid] " .. "[" .. capitalizedName .. "]: " .. line .. ColorClose
                elseif msgtype == "say" then
                    fullentry = timeentry .. "[" .. capitalizedName .. "] says: " .. line
                elseif msgtype == "yell" then
                    fullentry = timeentry .. CRIMSON .. "[" .. capitalizedName .. "] yells: " .. line .. ColorClose
                elseif msgtype == "invitemessage" then
                    fullentry = timeentry .. ORANGE .. "[" .. capitalizedName .. "] triggered invite: " .. line .. ColorClose
                else
                    fullentry = timeentry .. capitalizedName .. ": " .. line
                end
                --fullentry = timeentry .. capitalizedName .. ": " .. line]]
                local realmName = GetNormalizedRealmName()
                local hlinkname = capitalizedName .. "-" .. realmName

                local fullentry = ""
                if msgtype == "whisper" then
                    fullentry = timeentry .. ORCHID .. "|Haddon:ProEnchanters:msglog:" .. "whisper" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORCHID .. " whispers: " .. line .. ColorClose
                elseif msgtype == "party" then
                    fullentry = timeentry .. CORNFLOWERBLUE .. "[Party] " .. ColorClose .. CORNFLOWERBLUE .. "|Haddon:ProEnchanters:msglog:" .. "party" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. CORNFLOWERBLUE .. ": " .. line .. ColorClose
                elseif msgtype == "raid" then
                    fullentry = timeentry .. ORANGERED .. "[Raid] " .. ColorClose .. ORANGERED .. "|Haddon:ProEnchanters:msglog:" .. "raid" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORANGERED .. ": " .. line .. ColorClose
                elseif msgtype == "say" then
                    fullentry = timeentry .. WHITE .. "|Haddon:ProEnchanters:msglog:" .. "say" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r says: " .. line
                elseif msgtype == "yell" then
                    fullentry = timeentry .. CRIMSON .. "|Haddon:ProEnchanters:msglog:" .. "yell" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. CRIMSON ..  " yells: " .. line .. ColorClose
                elseif msgtype == "invitemessage" then
                    fullentry = timeentry .. ORANGE .. "|Haddon:ProEnchanters:msglog:" .. "invitemessage" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORANGE .. " triggered invite: " .. line .. ColorClose
                else
                    fullentry = timeentry .. WHITE .. "|Haddon:ProEnchanters:msglog:" .. "unknown" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ": " .. line
                end

                table.insert(fulltext, fullentry)
            end
        else
            fulltext = {"nothing to display"}
        end
        title = "All"
    else
        -- For i = #ProEnchantersMsgLogHistory["orderedTimes"], 1, -1 do
        -- local loggedTime = ProEnchantersMsgLogHistory["orderedTimes"][i]
        -- Get all messages where name matches ProEnchantersMsgLogHistory["timesTables"][loggedTime]["name"]
        local capitalizedName = currentLogs:sub(1,1):upper() .. currentLogs:sub(2):lower()
        if ProEnchantersMsgLogHistory["orderedTimes"][1] then
            for i = #ProEnchantersMsgLogHistory["orderedTimes"], 1, -1 do
                local loggedTime = ProEnchantersMsgLogHistory["orderedTimes"][i]
                if ProEnchantersMsgLogHistory["timesTables"][loggedTime]["name"] == lowerName then
                -- Msg creation
                local line = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["msg"]
                local msgtype = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["msgtype"]

                -- Time Formatting
                local hour = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["hour"]
                local minute = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["minute"]
                local timeentry = ""
                if minute == 0 then
                    minute = "00"
                elseif minute < 10 then
                    minute = "0" .. tostring(minute)
                end

                if hour > 12 then
                    hour = hour - 12
                    timeentry = SUBWHITE .. "(" .. hour .. ":" .. minute .. "pm) " .. ColorClose
                else
                    timeentry = SUBWHITE .. "(" .. hour .. ":" .. minute .. "am) " .. ColorClose
                end

                -- Name Formatting 
                local name = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["name"]
                local capitalizedName = name:sub(1,1):upper() .. name:sub(2):lower()

                

                --[[ Final Formatting
                local fullentry = ""
                if msgtype == "whisper" then
                    fullentry = timeentry .. ORCHID .. "[" .. capitalizedName .. "] whispers: " .. line .. ColorClose
                elseif msgtype == "party" then
                    fullentry = timeentry .. CORNFLOWERBLUE .. "[Party] " .. "[" .. capitalizedName .. "]: " .. line .. ColorClose
                elseif msgtype == "raid" then
                    fullentry = timeentry .. ORANGERED .. "[Raid] " .. "[" .. capitalizedName .. "]: " .. line .. ColorClose
                elseif msgtype == "say" then
                    fullentry = timeentry .. "[" .. capitalizedName .. "] says: " .. line
                elseif msgtype == "yell" then
                    fullentry = timeentry .. CRIMSON .. "[" .. capitalizedName .. "] yells: " .. line .. ColorClose
                elseif msgtype == "invitemessage" then
                    fullentry = timeentry .. ORANGE .. "[" .. capitalizedName .. "] triggered invite: " .. line .. ColorClose
                else
                    fullentry = timeentry .. capitalizedName .. ": " .. line
                end
                --fullentry = timeentry .. capitalizedName .. ": " .. line]]

                -- Create Hyperlink out of name
                -- "|cFFDA70D6|Haddon:ProEnchanters:" .. "msglog" .. ":" .. line .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r"
                -- Final Formatting

                local realmName = GetNormalizedRealmName()
                local hlinkname = capitalizedName .. "-" .. realmName

                local fullentry = ""
                if msgtype == "whisper" then
                    fullentry = timeentry .. ORCHID .. "|Haddon:ProEnchanters:msglog:" .. "whisper" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORCHID .. " whispers: " .. line .. ColorClose
                elseif msgtype == "party" then
                    fullentry = timeentry .. CORNFLOWERBLUE .. "[Party] " .. ColorClose .. CORNFLOWERBLUE .. "|Haddon:ProEnchanters:msglog:" .. "party" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. CORNFLOWERBLUE .. ": " .. line .. ColorClose
                elseif msgtype == "raid" then
                    fullentry = timeentry .. ORANGERED .. "[Raid] " .. ColorClose .. ORANGERED .. "|Haddon:ProEnchanters:msglog:" .. "raid" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORANGERED .. ": " .. line .. ColorClose
                elseif msgtype == "say" then
                    fullentry = timeentry .. WHITE .. "|Haddon:ProEnchanters:msglog:" .. "say" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r says: " .. line
                elseif msgtype == "yell" then
                    fullentry = timeentry .. CRIMSON .. "|Haddon:ProEnchanters:msglog:" .. "yell" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. CRIMSON ..  " yells: " .. line .. ColorClose
                elseif msgtype == "invitemessage" then
                    fullentry = timeentry .. ORANGE .. "|Haddon:ProEnchanters:msglog:" .. "invitemessage" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ORANGE .. " triggered invite: " .. line .. ColorClose
                else
                    fullentry = timeentry .. WHITE .. "|Haddon:ProEnchanters:msglog:" .. "unknown" .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r" .. ": " .. line
                end

                table.insert(fulltext, fullentry)
                        
                end
            end
        else
            fulltext = {"nothing to display for " .. lowerName}
        end
        title = capitalizedName
    end

    --[[for _, item in ipairs(fulltext) do
        print(item)
    end]]

    -- Set Text
    local text = table.concat(fulltext, "\n")
    ProEnchantersMsgLogFrame.title:SetText("Pro Enchanters Customer Chat Log - " .. title)
	ProEnchantersMsgLogFrame.textLogHeader:SetText(text)
    ProEnchantersMsgLogFrame.textLogHeaderSize:SetText(text)
	ProEnchantersMsgLogFrame.currentLogs = currentLogs
    -- Update Scroll Height
    local height = ProEnchantersMsgLogFrame.textLogHeaderSize:GetStringHeight()--GetStringHeight()
    --print(height)
	ProEnchantersMsgLogFrame.textLogHeader:SetHeight(height)
	ProEnchantersMsgLogFrame.ScrollChild:SetHeight(height)
end

function PECheckIfMsgShouldLog(name, checktype)
    local check = "unknown"
    if checktype and checktype ~= "" then
        check = checktype
    end
    if not ProEnchantersMsgLogHistory then
        ProEnchantersMsgLogHistory = {}
    end
    if not ProEnchantersMsgLogHistory["loggedPlayers"] then
        ProEnchantersMsgLogHistory["loggedPlayers"] = {}
    end

    if check == "groupjoin" then
        for i, n in ipairs(ProEnchantersMsgLogHistory["loggedPlayers"]) do
            if n == name then
            return false
            end
        end
        table.insert( ProEnchantersMsgLogHistory["loggedPlayers"], name)
        return true
    elseif check == "sayyell" then
        for i, n in ipairs(ProEnchantersMsgLogHistory["loggedPlayers"]) do
            if n == name then
                return true
            end
        end
    else
        return false
    end
    return false
end

function PELogMsg(name, msg, msgtype)

    local lowerName = ""
    local newmsg = ""
    local msgflag = "unknown"
    local currentTime = GetTime() * 1000
    local hour, minute = GetGameTime()

    if name and name ~= "" then
        lowerName = string.lower(name)
    else
        print("no name for function, howd you even do this")
        return
    end

    if msg and msg ~= "" then
        newmsg = msg
    else
        print("no msg to add")
        return
    end

    if msgtype and msgtype ~= "" then
        msgflag = msgtype
    end

    if not ProEnchantersMsgLogHistory then
        ProEnchantersMsgLogHistory = {}
    end
    if not ProEnchantersMsgLogHistory["orderedTimes"] then 
        ProEnchantersMsgLogHistory["orderedTimes"] = {}
    end
    if not ProEnchantersMsgLogHistory["loggedPlayers"] then 
        ProEnchantersMsgLogHistory["loggedPlayers"] = {}
    end
    if not ProEnchantersMsgLogHistory["timesTables"] then 
        ProEnchantersMsgLogHistory["timesTables"] = {}
    end

    local currentTime = GetTime() * 1000
    local loggingcheck = "no"

    if lowerName and lowerName ~= "" then
        for _, ct in ipairs(ProEnchantersMsgLogHistory["orderedTimes"]) do
            if currentTime == ct then
                currentTime = currentTime + 1
            end
        end
        table.insert( ProEnchantersMsgLogHistory["orderedTimes"], currentTime)
        for i, n in ipairs(ProEnchantersMsgLogHistory["loggedPlayers"]) do
            --print(name .. " being compared to " .. n)
            if n == lowerName then
                loggingcheck = "yes"
                break
            end
        end
        if loggingcheck ~= "yes" then
            --print("inserting loggedplayers")
            table.insert( ProEnchantersMsgLogHistory["loggedPlayers"], lowerName)
        end
        ProEnchantersMsgLogHistory["timesTables"][currentTime] = {
            ["name"] = lowerName,
            ["msg"] = msg,
            ["msgtype"] = msgflag,
            ["time"] = currentTime,
            ["hour"] = hour,
            ["minute"] = minute
        }
    end
    PEUpdateMsgLog("addedmessage")
end

function PEClearPlayerMsgLogs(name)
    --print(name .. " received to clear")
    local lowerName = string.lower(name)

    -- if name then set players msg logs to nil when work order is closed
    for i = #ProEnchantersMsgLogHistory["loggedPlayers"], 1, -1 do
        local n = ProEnchantersMsgLogHistory["loggedPlayers"][i]
        if n == lowerName then
            table.remove(ProEnchantersMsgLogHistory["loggedPlayers"], i)
            -- loop backwards through
            for time, data in pairs(ProEnchantersMsgLogHistory["timesTables"]) do
                --print(data.name .. " comparing to " .. lowerName)
                if data.name == lowerName then
                    local timestring = data.time
                    for i, tn in ipairs(ProEnchantersMsgLogHistory["orderedTimes"]) do
                        --print(timestring .. " comparing to " .. tn)
                        if tn == timestring then
                            table.remove(ProEnchantersMsgLogHistory["orderedTimes"], i)
                            break
                        end
                    end
                    ProEnchantersMsgLogHistory["timesTables"][time] = nil
                end
            end
        end
    end
end

function PEClearMsgLogs()
    ProEnchantersMsgLogHistory = {}
    ProEnchantersMsgLogHistory["loggedPlayers"] = {}
    ProEnchantersMsgLogHistory["timesTables"] = {}
    ProEnchantersMsgLogHistory["orderedTimes"] = {}
    -- wipe msg log table
end

	-- Gold Log Stuff

	function PEGetSessionDate()
		local d = C_DateAndTime.GetCurrentCalendarTime()
		local weekDay = CALENDAR_WEEKDAY_NAMES[d.weekday]
		local month = CALENDAR_FULLDATE_MONTH_NAMES[d.month]
		if weekDay == nil then
			local failmsg = "Date failed to be loaded, please hit Reset Session"
			return failmsg
		end
		local formatted = string.format("%02d:%02d, %s, %d %s %d", d.hour, d.minute, weekDay, d.monthDay, month, d.year)
		if ProEnchantersOptions["GoldSessionDate"] == nil then
			ProEnchantersOptions["GoldSessionDate"] = formatted
		end
		return formatted
	end

	function PEGetTotalGoldLogs()
		local totalgold = 0
		if next(ProEnchantersLog) == nil then
			return totalgold
		end
		for name, amounts in pairs(ProEnchantersLog) do
			local gold = 0
			for _, amount in ipairs(amounts) do -- Corrected to iterate over amounts
				gold = gold + tonumber(amount)
			end
			totalgold = totalgold + gold
		end
		return totalgold
	end

	function PEGetGoldLogs()
		local goldlog = {}
		local check = true
		if next(ProEnchantersLog) == nil then
			check = false
			return {}, check
		end
		for name, amounts in pairs(ProEnchantersLog) do
			local gold = 0
			for _, amount in ipairs(amounts) do -- Corrected to iterate over amounts
				gold = gold + tonumber(amount)
			end
			goldlog[name] = gold
		end
		local goldsorttable = {}
		for name, gold in pairs(goldlog) do
			table.insert(goldsorttable, { name = name, gold = gold })
		end

		-- Sort the table based on the gold values
		table.sort(goldsorttable, function(a, b) return a.gold > b.gold end)
		return goldsorttable, check
	end

	function PEGoldLogText()
		local messageboxtext = ""
		local goldlogs, check = PEGetGoldLogs()
		local totalgold = 0
		if not check then
			return "No text to display" -- Ensures a string is always returned
		end

		for _, t in ipairs(goldlogs) do -- Simplified loop
			local gold = t.gold
			totalgold = totalgold + gold
			local tradeMessage = gold < 0 and "You have traded " or (t.name .. " has traded you ")
			messageboxtext = messageboxtext ..
				(messageboxtext == "" and "" or "\n") .. tradeMessage .. GetMoneyString(math.abs(gold))
		end

		messageboxtext = "Total gold from all logged trades: " .. GetMoneyString(totalgold) .. "\n" .. messageboxtext
		return messageboxtext
	end

	function PEGetSessionGoldLogs()
		local goldlog = {}
		local check = true
        local totalGold = 0

		if next(ProEnchantersSessionLog) == nil then
			check = false
			return {}, check
		end
		for name, amounts in pairs(ProEnchantersSessionLog) do
			--print(name)
			--print(amounts)
			local gold = 0
			for _, amount in ipairs(amounts) do -- Corrected to iterate over amounts
				gold = gold + tonumber(amount)
			end
			goldlog[name] = gold
		end
		local goldsorttable = {}
		for name, gold in pairs(goldlog) do
			table.insert(goldsorttable, { name = name, gold = gold })
            totalGold = totalGold + gold
		end

		-- Sort the table based on the gold values
		table.sort(goldsorttable, function(a, b) return a.gold > b.gold end)
		return goldsorttable, check, totalGold
	end

	function PEGoldSessionLogText()
		local messageboxtext = ""
		local goldlogs, check = PEGetSessionGoldLogs()
		local totalgold = 0
		local allgold = PEGetTotalGoldLogs()
		local sessionDate = ""

		if ProEnchantersOptions["GoldSessionDate"] == nil then
			sessionDate = PEGetSessionDate()
		else
			sessionDate = ProEnchantersOptions["GoldSessionDate"]
		end

		if not check then
			return "Total gold from all trades: " .. GetMoneyString(allgold) .. "\nCurrent Session Start: " .. sessionDate .. "\nNo text to display from current session" -- Ensures a string is always returned
		end

		for _, t in ipairs(goldlogs) do -- Simplified loop
			local gold = t.gold
			totalgold = totalgold + gold
			local tradeMessage = gold < 0 and "You have traded " or (t.name .. " has traded you ")
			messageboxtext = messageboxtext ..
				(messageboxtext == "" and "" or "\n") .. tradeMessage .. GetMoneyString(math.abs(gold))
		end

		messageboxtext = "Total gold from all trades: " .. GetMoneyString(allgold) .. "\nCurrent Session Start: " .. sessionDate .. "\nTotal gold from this sessions trades: " .. GetMoneyString(totalgold) .. "\n" .. messageboxtext
		return messageboxtext
	end

-- Window reset (Shift-Rightclick on the minimap / addon compartment button, /pe reset):
-- undoes the "Enchants" button minimize, so the Enchants window is back beside the main window and the
-- ">" button is gone
function PERestoreEnchantsFrame()
	if ProEnchantersOptions then
		ProEnchantersOptions["EnchantsFrameHidden"] = false
	end
	if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.enchantsShowButton then
		ProEnchantersWorkOrderFrame.enchantsShowButton:Hide()
	end
	-- with the main window closed it simply opens with both windows next time
	if ProEnchantersWorkOrderEnchantsFrame and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsShown() then
		ProEnchantersWorkOrderEnchantsFrame:Show()
	end
end

-- Gold Per Hour Stuff
local PE_GPH_MIN_SECONDS = 60  -- show "calculating..." until tracking is this old

function PEResetGoldTracking()
	ProEnchantersOptions["GoldTrackStart"] = nil
	ProEnchantersOptions["GoldTotal"] = 0
	ProEnchantersOptions["GoldTipsTotal"] = 0
	ProEnchantersOptions["GoldTrades"] = 0
	ProEnchantersOptions["GoldTipped"] = 0
	ProEnchantersOptions["GoldLastTipAmount"] = nil
	ProEnchantersOptions["GoldLastTipTime"] = nil
	ProEnchantersOptions["GoldCustomers"] = nil
	ProEnchantersOptions["GoldEvents"] = nil -- from the earlier rolling-hour version
end

local function PENoteTip(amount, now)
	ProEnchantersOptions["GoldLastTipAmount"] = amount
	ProEnchantersOptions["GoldLastTipTime"] = now
end

-- A completed trade while on the clock. tip is the gold the customer paid (0 for no tip),
-- enchanted is true when this trade put an enchant on the customer's item.
-- Tracking starts with the session's first tip OR first enchant on a customer's item, whichever comes
-- first, so a few customers in a row who do not tip do not push the session start back.
-- Trades before that (a customer handing over mats) are ignored: tracking has not started yet.
function PERecordTrade(tip, enchanted)
	local now = time()
	local options = ProEnchantersOptions
	tip = tonumber(tip) or 0
	if tip > 0 or enchanted then
		options["GoldTrackStart"] = options["GoldTrackStart"] or now
	end
	if tip > 0 then
		PENoteTip(tip, now)
	end
	if not options["GoldTrackStart"] then return end
	options["GoldTotal"] = (options["GoldTotal"] or 0) + tip
	options["GoldTrades"] = (options["GoldTrades"] or 0) + 1
	if tip > 0 then
		options["GoldTipped"] = (options["GoldTipped"] or 0) + 1
		options["GoldTipsTotal"] = (options["GoldTipsTotal"] or 0) + tip
	end
end

-- "Customers that tipped": one entry per customer for the session, however many trades or tips they make.
--   e       = has received an enchant on their item
--   onClock = received an enchant after tracking started (with the first tip)
--   t       = has tipped
-- A customer counts once they have received an enchant during the session (the first enchant also
-- starts the session). A tip with no enchant (a thank-you tip) is not counted.
function PERecordCustomerTrade(customerName, tip, enchanted)
	if not customerName or customerName == "" then return end
	local options = ProEnchantersOptions
	options["GoldCustomers"] = options["GoldCustomers"] or {}
	local customer = options["GoldCustomers"][customerName]
	if not customer then
		customer = {}
		options["GoldCustomers"][customerName] = customer
	end
	if enchanted then
		customer.e = true
		if options["GoldTrackStart"] then
			customer.onClock = true
		end
	end
	if (tonumber(tip) or 0) > 0 then
		customer.t = true
	end
end

-- Returns customers that tipped, customers counted
function PECountTippingCustomers()
	local tipped, total = 0, 0
	for _, customer in pairs(ProEnchantersOptions["GoldCustomers"] or {}) do
		if customer.e and (customer.onClock or customer.t) then
			total = total + 1
			if customer.t then
				tipped = tipped + 1
			end
		end
	end
	return tipped, total
end

-- Gold that is not a trade: a manual income entry (positive) or an expense (negative).
-- Counts toward Gold/Hr but not toward the trade numbers.
function PERecordGold(amount)
	local now = time()
	local options = ProEnchantersOptions
	amount = tonumber(amount) or 0
	if amount == 0 then return end
	if amount > 0 then
		options["GoldTrackStart"] = options["GoldTrackStart"] or now
		PENoteTip(amount, now)
	end
	if not options["GoldTrackStart"] then return end
	options["GoldTotal"] = (options["GoldTotal"] or 0) + amount
	if amount > 0 then
		options["GoldTipsTotal"] = (options["GoldTipsTotal"] or 0) + amount
	end
end

local function PEFormatElapsed(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %dm", h, m)
	elseif m > 0 then
		return string.format("%dm %ds", m, s)
	end
	return string.format("%ds", s)
end

-- Session time keeps the seconds: "1h 23m 45s", "23m 45s", "45s"
local function PEFormatSessionTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %02dm %02ds", h, m, s)
	elseif m > 0 then
		return string.format("%dm %02ds", m, s)
	end
	return string.format("%ds", s)
end

-- Copper -> "1.11g". Silver is the hundredths, copper is dropped (1g 11s 50c -> 1.11g).
local function PEFormatGold(copper)
	copper = math.floor(copper or 0)
	local sign = copper < 0 and "-" or ""
	local hundredths = math.floor(math.abs(copper) / 100)
	return string.format("%s%d.%02dg", sign, math.floor(hundredths / 100), hundredths % 100)
end

-- Returns goldPerHour, lastTip + session tips, customers that tipped, time since last tip, session time
function PEGetGoldPerHourStrings()
	local now = time()
	local options = ProEnchantersOptions
	local start = options["GoldTrackStart"]

	if not start then
		return "waiting for the first tip or enchant", "none yet | Session Tips: 0.00g", "0/0", "no tips yet", "not started"
	end

	local elapsed = math.max(0, now - start)
	local perHour
	if elapsed < PE_GPH_MIN_SECONDS then
		perHour = "calculating..."
	else
		perHour = PEFormatGold((options["GoldTotal"] or 0) / (elapsed / 3600)) .. "/hr"
	end

	local sessionTips = "Session Tips: " .. PEFormatGold(options["GoldTipsTotal"] or 0)
	local customersTipped, customersTotal = PECountTippingCustomers()
	local tradesTipped = customersTipped .. "/" .. customersTotal
	local lastTip = options["GoldLastTipAmount"]
	local lastTipTime = options["GoldLastTipTime"]
	local lastTipString, sinceString
	if lastTip and lastTipTime then
		lastTipString = PEFormatGold(lastTip) .. " | " .. sessionTips
		sinceString = PEFormatElapsed(now - lastTipTime) .. " ago"
	else
		lastTipString = "none yet | " .. sessionTips
		sinceString = "no tips yet"
	end
	return perHour, lastTipString, tradesTipped, sinceString, PEFormatSessionTime(elapsed)
end

function PEUpdateGoldPerHourFrame()
	local frame = ProEnchantersGoldPerHourFrame
	if not frame or not frame.goldLogEditBox then return end
	local perHour, lastTip, tradesTipped, since, sessionTime = PEGetGoldPerHourStrings()
	frame.goldLogEditBox:SetText(
		"Gold/Hr: " .. perHour .. "\n" ..
		"Last Tip: " .. lastTip .. "\n" ..
		"Customers that tipped: " .. tradesTipped .. "\n" ..
		"Time since last tip: " .. since .. "\n" ..
		"Session Time: " .. sessionTime)
end

-- End GPH Stuff

	-- Input gold logs
	function PEGetGoldLogs100()
		local goldlog = {}
		local check = true
		if next(ProEnchantersLog) == nil then
			check = false
			return {}, check
		end

		for name, amounts in pairs(ProEnchantersLog) do
			local gold = 0
			for _, amount in ipairs(amounts) do -- Corrected to iterate over amounts
				gold = gold + tonumber(amount)
			end
			goldlog[name] = gold
		end

		local goldsorttable = {}
		for name, gold in pairs(goldlog) do
			table.insert(goldsorttable, { name = name, gold = gold })
		end

		-- Sort the table based on the gold values
		table.sort(goldsorttable, function(a, b) return a.gold > b.gold end)
		return goldsorttable, check
	end

	function PEGoldLogText100()
		local messageboxtext = ""
		local goldlogs, check = PEGetGoldLogs100()
		local totalgold = 0
		local allgold = PEGetTotalGoldLogs()
		if not check then
			return "Total gold from all trades: " .. GetMoneyString(allgold) .. "\nNo text to display for top 100" -- Ensures a string is always returned
		end

		--for i = 1, 100 do 
		--local t = goldlogs[i]
		--for _, t in ipairs(goldlogs) do -- Simplified loop
		for i = 1, 100 do
			local t = goldlogs[i]
			if t == nil then
				break
			end
			local gold = t.gold
			totalgold = totalgold + gold
			local tradeMessage = gold < 0 and "You have traded " or (t.name .. " has traded you ")
			messageboxtext = messageboxtext ..
				(messageboxtext == "" and "" or "\n") .. tradeMessage .. GetMoneyString(math.abs(gold))
		end

		messageboxtext = "Total gold from all trades: " .. GetMoneyString(allgold) .. "\nTotal gold from top 100 logged trades: " .. GetMoneyString(totalgold) .. "\n" .. messageboxtext
		return messageboxtext
	end


-- ---------------------------------------------------------------------------
-- Addon Compartment (globals named in the .toc)
-- ---------------------------------------------------------------------------
local function PEBuildTooltipLines()
	GameTooltip:AddLine("|cFF800080ProEnchanters|r")
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine("|cFFFFFFFFLeftclick:|r |cFFFFFF00Open|r")
	local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFShift+Leftclick:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
	local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFAlt+Leftclick:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
	local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFRightclick:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
	GameTooltip:AddLine("|cFFFFFFFFShift-Rightclick:|r |cFFFFFF00Reset Frame Pos and Size|r")
	GameTooltip:AddLine("|cFFFFFFFFCtrl-Leftclick:|r |cFFFFFF00Hide/Show Minimap Button|r")
end

-- Only redraws if a tooltip is currently showing (e.g. the minimap button's tooltip)
local function PERefreshTooltip()
	if GameTooltip:IsShown() then
		GameTooltip:ClearLines()
		PEBuildTooltipLines()
		GameTooltip:Show()
	end
end

function PEHandleIconClick(buttonName)
	local addon = LibStub("AceAddon-3.0"):GetAddon("ProEnchanters", true)
	local icon = LibStub("LibDBIcon-1.0", true)
	if buttonName == "LeftButton" then
		if IsControlKeyDown() then
			if addon and addon.db then
				-- Toggle based on the saved setting, not the checkbox frame
				local nowHidden = not addon.db.profile.minimap.hide
				addon.db.profile.minimap.hide = nowHidden
				if icon then
					if nowHidden then
						icon:Hide("ProEnchanters")
					else
						icon:Show("ProEnchanters")
					end
				end
				if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.ShowMinimapButton then
					ProEnchantersSettingsFrame.ShowMinimapButton:SetChecked(not nowHidden)
				end
				print("|cFF800080ProEnchanters|r: Minimap button " ..
					(nowHidden and "|cFFFF0000hidden|r" or "|cFF00FF00shown|r"))
			end
		elseif IsAltKeyDown() then
			ProEnchantersCharOptions["PauseInvites"] = not ProEnchantersCharOptions["PauseInvites"]
			print("|cFF800080ProEnchanters|r: \"Pause Invites\" is now " ..
				(ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
			PERefreshTooltip()
			-- Update the checkbox state
			if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.PauseInviteCheckbox then
				ProEnchantersWorkOrderFrame.PauseInviteCheckbox:SetChecked(ProEnchantersCharOptions["PauseInvites"])
			end
		elseif IsShiftKeyDown() then
			ProEnchantersCharOptions["AutoInvite"] = not ProEnchantersCharOptions["AutoInvite"]
			AutoInvite = ProEnchantersCharOptions["AutoInvite"]
			print("|cFF800080ProEnchanters|r: \"Auto Invite\" is now " ..
				(ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
			PERefreshTooltip()
			-- Update the checkbox state
			if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.AutoInviteCheckbox then
				ProEnchantersWorkOrderFrame.AutoInviteCheckbox:SetChecked(ProEnchantersCharOptions["AutoInvite"])
			end
		elseif ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsShown() then
			ProEnchantersWorkOrderFrame:Hide()
			if ProEnchantersWorkOrderEnchantsFrame then
				ProEnchantersWorkOrderEnchantsFrame:Hide()
			end
		elseif ProEnchantersWorkOrderFrame then
			ProEnchantersWorkOrderFrame:Show()
			if ProEnchantersWorkOrderEnchantsFrame then
				ProEnchantersWorkOrderEnchantsFrame:Show()
			end
			--ResetFrames()
		end
	elseif buttonName == "RightButton" then
		if IsShiftKeyDown() then
			-- Reset frame position and size (also restores a minimized window)
			PEResetFramePositionAndSize()
		else
			ProEnchantersCharOptions["WorkWhileClosed"] = not ProEnchantersCharOptions["WorkWhileClosed"]
			print("|cFF800080ProEnchanters|r: \"Work while closed\" is now " ..
				(ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00enabled|r" or "|cFFFF0000disabled|r"))
			PERefreshTooltip()
			-- Update the checkbox states
			if ProEnchantersSettingsFrame and ProEnchantersSettingsFrame.WorkWhileClosedCheckbox then
				ProEnchantersSettingsFrame.WorkWhileClosedCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
			end
			if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.WWCCheckbox then
				ProEnchantersWorkOrderFrame.WWCCheckbox:SetChecked(ProEnchantersCharOptions["WorkWhileClosed"])
			end
		end
	end
end

local function PEShowTooltip(owner, anchor)
	GameTooltip:SetOwner(owner or AddonCompartmentFrame, anchor or "ANCHOR_LEFT")
	PEBuildTooltipLines()
	GameTooltip:Show()
end

_G["PE_OnAddonCompartmentClick"] = function(addonName, buttonName, menuButtonFrame)
	PEHandleIconClick(buttonName)
end

_G["PE_OnAddonCompartmentEnter"] = function(addonName, menuButtonFrame)
	PEShowTooltip(menuButtonFrame, "ANCHOR_LEFT")
end

_G["PE_OnAddonCompartmentLeave"] = function(addonName, menuButtonFrame)
	GameTooltip:Hide()
end

-- PE Advertisement assist

local PEADVERT_CHAT_TYPES = {
	say   = "SAY",
	yell  = "YELL",
	guild = "GUILD",
	party = "PARTY",
	raid  = "RAID",
}

local function PEAdvertUsage()
	print("|cFF800080ProEnchanters|r: Usage: /peadvert <trade|channel number|say|yell|guild|party|raid> <message>")
	print("Example: /peadvert trade Enchanter LFW PROFLINK tips appreciated!")
end

-- The number of the Trade channel you are in right now ("Trade - City"), whatever number it has.
-- nil outside the cities (no Trade channel there).
function PEFindTradeChannelNumber()
	local tradeName = PEenchantingLocales and PEenchantingLocales["TradeChannelName"]
		and PEenchantingLocales["TradeChannelName"][LocalLanguage or "English"] or "Trade"
	local loose
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if id and id > 0 and type(name) == "string" then
			-- "Trade - City" first, so "Trade (Services)" and the like are only a fallback
			if name == tradeName or string.find(name, tradeName .. " -", 1, true) == 1 then
				return id
			elseif not loose and string.find(name, tradeName, 1, true) then
				loose = id
			end
		end
	end
	return loose
end

SLASH_PEADVERT1 = "/peadvert"
SlashCmdList["PEADVERT"] = function(msg)
	msg = strtrim(msg or "")
	local target, rest = msg:match("^(%S+)%s*(.*)$")
	if not target or rest == "" then
		PEAdvertUsage()
		return
	end

	local chatType, channelTarget
	local channelNum = tonumber(target)
	if target:lower() == "trade" then
		channelNum = PEFindTradeChannelNumber()
		if not channelNum then
			print("|cFF800080ProEnchanters|r: You are not in a Trade channel right now (it is only there in cities).")
			return
		end
	end
	if channelNum then
		local id = GetChannelName(channelNum)
		if not id or id == 0 then
			print("|cFF800080ProEnchanters|r: You are not in a channel numbered " .. channelNum .. ".")
			return
		end
		chatType, channelTarget = "CHANNEL", channelNum
	else
		chatType = PEADVERT_CHAT_TYPES[target:lower()]
		if not chatType then
			PEAdvertUsage()
			return
		end
	end

	local text = PEExpandMessageVariables(rest)
	if type(text) ~= "string" then
		return
	end
	text = strtrim(text):gsub("%s+", " ")

	if text == "" then
		return
	end
	if #text > 255 then
		print("|cFF800080ProEnchanters|r: Message is " .. #text .. " characters after expansion (limit 255). Shorten it and try again.")
		return
	end

	SendChatMessage(text, chatType, nil, channelTarget)
end

-- ============================================================================
-- Advert macro (Settings > Messages > "Create advert macro")
--
-- Builds a character macro that posts your ad to Trade with /peadvert:
--   /peadvert trade PROFLINK Weapon: Crusader/Fiery, Boots: Speed & more - your mats+tips appreciated!
-- The middle comes from your favorite enchants (the ones this character has), highest skill level first,
-- as many as fit: the macro has 255 characters, and so does the chat line once PROFLINK (and MAPPIN, if
-- it is added back to the text) are turned into links (the links count too).
-- ============================================================================
PE_ADVERT_MACRO_NAME = "PE Advert" -- macro names are 16 characters at most
PE_ADVERT_START = "PROFLINK "
PE_ADVERT_END = " & more - your mats+tips appreciated!"
PE_ADVERT_NOTES = "## PE: posts your ad in Trade"
PE_ADVERT_MAPPIN_SIZE = 105   -- a map pin link is about 100 characters
PE_ADVERT_PROFLINK_SIZE = 80  -- used until your Enchanting link is known

-- Enchants whose name is just a stat ("Greater Agility") show the stat instead: "25 Agi"
local PE_ADVERT_STAT_WORDS = {
	agility = true, strength = true, stamina = true, intellect = true, spirit = true, stats = true,
	deflection = true, deflect = true, defense = true, protection = true, striking = true, impact = true,
	resistance = true, regeneration = true,
}

-- "Enchant 2H Weapon - Agility" (+25 Agi) -> "2H", "25 Agi";  "Enchant Weapon - Fiery Weapon" -> "Weapon", "Fiery"
function PEAdvertEnchantParts(key)
	local info = CombinedEnchants and CombinedEnchants[key]
	if not info or type(info.name) ~= "string" then
		return nil
	end
	local slot, short = string.match(info.name, "^Enchant (.-) %- (.+)$")
	if not slot then
		return nil
	end
	if slot == "2H Weapon" then
		slot = "2H"
	end
	local label = string.gsub(short, " Weapon$", "")
	local lastWord = string.lower(string.match(short, "(%a+)$") or "")
	local stat = type(info.stats) == "string" and string.match(info.stats, "^%s*%(%+(%d+%%? [^,%(%)]+)%)%s*$")
	if stat and PE_ADVERT_STAT_WORDS[lastWord] and not string.find(stat, " and ", 1, true) then
		label = string.gsub(stat, " All Stats$", " Stats")
	end
	return slot, label
end

-- Favorites this character can do, highest skill level first, then by name
function PEAdvertFavorites()
	local list = {}
	for key, isFavorite in pairs((ProEnchantersOptions and ProEnchantersOptions.favorites) or {}) do
		local info = CombinedEnchants and CombinedEnchants[key]
		local known = not (ProEnchantersCharOptions and ProEnchantersCharOptions.filters
			and ProEnchantersCharOptions.filters[key] == false)
		if isFavorite == true and info and known then
			table.insert(list, key)
		end
	end
	table.sort(list, function(a, b)
		local la, lb = tonumber(CombinedEnchants[a].level) or 0, tonumber(CombinedEnchants[b].level) or 0
		if la ~= lb then
			return la > lb
		end
		return CombinedEnchants[a].name < CombinedEnchants[b].name
	end)
	return list
end

-- "Weapon: Crusader/Fiery, Boots: Speed" from as many favorites as fit in maxLength.
-- Returns the text, the enchant keys used and the ones left out.
function PEAdvertFavoritesText(maxLength)
	local groups, order = {}, {}
	local used, skipped = {}, {}
	local function render()
		local parts = {}
		for _, slot in ipairs(order) do
			table.insert(parts, slot .. ": " .. table.concat(groups[slot], "/"))
		end
		return table.concat(parts, ", ")
	end
	for _, key in ipairs(PEAdvertFavorites()) do
		local slot, label = PEAdvertEnchantParts(key)
		if slot then
			local newSlot = groups[slot] == nil
			if newSlot then
				groups[slot] = {}
				table.insert(order, slot)
			end
			table.insert(groups[slot], label)
			if #render() <= maxLength then
				table.insert(used, key)
			else
				-- does not fit: leave it out, a lower one may still fit
				table.remove(groups[slot])
				if newSlot then
					groups[slot] = nil
					table.remove(order)
				end
				table.insert(skipped, key)
			end
		end
	end
	return render(), used, skipped
end

-- The macro body and the text the chat line will have; room is worked out from both limits
function PEBuildAdvertMacro()
	local command = "/peadvert trade "
	local link = ProEnchantersCharOptions and ProEnchantersCharOptions["EnchantingProfessionLink"] or ""
	local linkSize = (link ~= "") and #link or PE_ADVERT_PROFLINK_SIZE
	local fixedBody = #PE_ADVERT_NOTES + 1 + #command + #PE_ADVERT_START + #PE_ADVERT_END
	local fixedText = PE_ADVERT_START .. PE_ADVERT_END
	local fixedChat = #fixedText
	-- the words that become links count as their links
	if string.find(fixedText, "PROFLINK", 1, true) then
		fixedChat = fixedChat - #"PROFLINK" + linkSize
	end
	if string.find(fixedText, "MAPPIN", 1, true) then
		fixedChat = fixedChat - #"MAPPIN" + PE_ADVERT_MAPPIN_SIZE
	end
	local room = math.min(255 - fixedBody, 255 - fixedChat)
	local favorites, used, skipped = PEAdvertFavoritesText(room)
	if favorites == "" then
		favorites = "Enchants"
	end
	local body = PE_ADVERT_NOTES .. "\n" .. command .. PE_ADVERT_START .. favorites .. PE_ADVERT_END
	return body, used, skipped, room, link ~= ""
end

local function PEAdvertMacroIcon()
	if C_Spell and C_Spell.GetSpellTexture then
		local ok, icon = pcall(C_Spell.GetSpellTexture, 7411) -- Enchanting
		if ok and icon then
			return icon
		end
	end
	if GetSpellTexture then
		local ok, icon = pcall(GetSpellTexture, 7411)
		if ok and icon then
			return icon
		end
	end
	return 136244 -- Trade_Engraving, the Enchanting icon
end

-- Opens the macro window on the advert macro
function PEShowAdvertMacro(index)
	if not ShowMacroFrame then
		return
	end
	ShowMacroFrame()
	local maxAccount = (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS)
		or MAX_ACCOUNT_MACROS or 120
	local isCharacter = index > maxAccount
	pcall(function()
		if MacroFrame and MacroFrame.ChangeTab and MacroFrame.SelectMacro then
			MacroFrame:ChangeTab(isCharacter and 2 or 1)
			MacroFrame:SelectMacro(isCharacter and (index - maxAccount) or index, true)
		elseif MacroFrame_SelectMacro then -- older macro window
			if isCharacter and MacroFrame_SetCharacterMacros then
				PanelTemplates_SetTab(MacroFrame, 2)
				MacroFrame_SetCharacterMacros()
			end
			MacroFrame_SelectMacro(index)
			if MacroFrame_Update then MacroFrame_Update() end
		end
	end)
end

-- Creates (or rewrites) the advert macro, then shows it
function PECreateAdvertMacro()
	local tag = "|cFF800080ProEnchanters|r: "
	if InCombatLockdown and InCombatLockdown() then
		print(tag .. "macros cannot be made in combat, try again after the fight.")
		return
	end
	if not (CreateMacro and EditMacro and GetMacroIndexByName) then
		print(tag .. "this client cannot make macros from an addon.")
		return
	end
	local body, used, skipped, room, haveLink = PEBuildAdvertMacro()
	local icon = PEAdvertMacroIcon()

	local index = GetMacroIndexByName(PE_ADVERT_MACRO_NAME)
	if index and index > 0 then
		index = EditMacro(index, PE_ADVERT_MACRO_NAME, icon, body)
	else
		local numAccount, numCharacter = GetNumMacros()
		local maxCharacter = (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_CHARACTER_MACROS)
			or MAX_CHARACTER_MACROS or 18
		local maxAccount = (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS)
			or MAX_ACCOUNT_MACROS or 120
		if (numCharacter or 0) < maxCharacter then
			index = CreateMacro(PE_ADVERT_MACRO_NAME, icon, body, true)
		elseif (numAccount or 0) < maxAccount then
			index = CreateMacro(PE_ADVERT_MACRO_NAME, icon, body, false)
		else
			print(tag .. "your macros are full, delete one and try again.")
			return
		end
	end
	if not index or index == 0 then
		print(tag .. "the macro could not be made.")
		return
	end

	print(tag .. "\"" .. PE_ADVERT_MACRO_NAME .. "\" macro ready, drag it to your action bar.")
	if #used == 0 then
		print(tag .. "no favorite enchants in it yet: right-click enchants in the Enchants window to favorite them, then make the macro again.")
	elseif #skipped > 0 then
		local names = {}
		for _, key in ipairs(skipped) do
			local slot, label = PEAdvertEnchantParts(key)
			table.insert(names, slot .. ": " .. label)
		end
		print(tag .. #used .. " favorite" .. (#used == 1 and "" or "s") .. " in the ad, " .. #skipped ..
			" left out to stay under the 255 character chat limit: " .. table.concat(names, ", "))
	end
	if not haveLink then
		print(tag .. "open your Enchanting window once so PROFLINK can be filled in.")
	end
	PEShowAdvertMacro(index)
	return index
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Pro Enchanters Specific Popups

SLASH_PEPOPUPS1 = "/pepopups"
SlashCmdList["PEPOPUPS"] = function(msg)

    if msg == "force" then
        PEPopupShowHandler(true)
        return
    end

	PEPopupShowHandler()
end

function PEPopupShowHandler(force)

    if force == true then
        if ProEnchantersPopupFrame:IsShown() then
            ProEnchantersPopupFrame:Hide()
            return "hide"
        else
            ProEnchantersPopupFrame:Show()
            return "show"
        end
    end

    if #ProEnchantersPopupLog > 0 then
        ProEnchantersPopupFrame:Show()
        return "show"
    else
        if ProEnchantersPopupFrame:IsShown() then
            ProEnchantersPopupFrame:Hide()
            return "hide"
        else
            ProEnchantersPopupFrame:Show()
            return "show"
        end
    end
end

function PEChangePopUpBody(popupType, index)

    -- Set Queue Amount
    ProEnchantersPopupFrame.queueAmt:SetText(#ProEnchantersPopupLog)

    -- Set top number for popup
    if index and index > 0 then
        ProEnchantersPopupFrame.popupNumber:SetText(tostring(index))
    else
        ProEnchantersPopupFrame.popupNumber:SetText("0")
    end

    if popupType == "invite" then
    -- Hides All non Pop up body items that are not related to the invites
        ProEnchantersPopupFrame.popupName:SetText("Potential Customer - Pro Enchanters")
        ProEnchantersPopupFrame.NoPopupsText:Hide()
        ProEnchantersPopupFrame.HideInvFrames("Show")
        ProEnchantersPopupFrame.HideCusReqFrames()
        ProEnchantersPopupFrame.HideDelayedWOFrames()
        ProEnchantersPopupFrame.HideExpenseFrames()
        ProEnchantersPopupFrame.ChangeButtonFrames(popupType)

    elseif popupType == "cusreq" then
        ProEnchantersPopupFrame.popupName:SetText("Add Custom Request - Pro Enchanters")
        ProEnchantersPopupFrame.popupNumber:SetText(tostring(index))
        ProEnchantersPopupFrame.customerNameCusReq:SetText(CapFirstLetter(ProEnchantersPopupLog[index].name))
        ProEnchantersPopupFrame.NoPopupsText:Hide()
        ProEnchantersPopupFrame.HideInvFrames()
        ProEnchantersPopupFrame.HideCusReqFrames("Show")
        ProEnchantersPopupFrame.HideDelayedWOFrames()
        ProEnchantersPopupFrame.HideExpenseFrames()
        ProEnchantersPopupFrame.ChangeButtonFrames(popupType)
        ProEnchantersPopupFrame.PopupResetSize()

    elseif popupType == "delayedwo" then
        ProEnchantersPopupFrame.popupName:SetText("Delayed Work Order - Pro Enchanters")
        ProEnchantersPopupFrame.popupNumber:SetText(tostring(index))
        ProEnchantersPopupFrame.playerForDelayedWO:SetText(CapFirstLetter(ProEnchantersPopupLog[index].name))
        ProEnchantersPopupFrame.NoPopupsText:Hide()
        ProEnchantersPopupFrame.HideInvFrames()
        ProEnchantersPopupFrame.HideCusReqFrames()
        ProEnchantersPopupFrame.HideDelayedWOFrames("Show")
        ProEnchantersPopupFrame.HideExpenseFrames()
        ProEnchantersPopupFrame.ChangeButtonFrames(popupType)
        ProEnchantersPopupFrame.PopupResetSize()

    elseif popupType == "expense" then
        ProEnchantersPopupFrame.popupName:SetText("Add Expense - Pro Enchanters")
        ProEnchantersPopupFrame.popupNumber:SetText(tostring(index))
        ProEnchantersPopupFrame.customerNameExpense:SetText(CapFirstLetter(ProEnchantersPopupLog[index].name))
        ProEnchantersPopupFrame.NoPopupsText:Hide()
        ProEnchantersPopupFrame.HideInvFrames()
        ProEnchantersPopupFrame.HideCusReqFrames()
        ProEnchantersPopupFrame.HideDelayedWOFrames()
        ProEnchantersPopupFrame.HideExpenseFrames("Show")
        ProEnchantersPopupFrame.ChangeButtonFrames(popupType)
        ProEnchantersPopupFrame.PopupResetSize()

    else
        ProEnchantersPopupFrame.popupName:SetText("No Popups - Pro Enchanters")
        ProEnchantersPopupFrame.NoPopupsText:Show()
        ProEnchantersPopupFrame.HideInvFrames()
        ProEnchantersPopupFrame.HideCusReqFrames()
        ProEnchantersPopupFrame.HideDelayedWOFrames()
        ProEnchantersPopupFrame.HideExpenseFrames()
        ProEnchantersPopupFrame.ChangeButtonFrames()
        ProEnchantersPopupFrame.PopupResetSize()
    end
    PEPopupShowHandler()
end

function PEPopupButtonHandler(index, button)
    
    local popupType = ProEnchantersPopupLog[index].type
    local uppername = ProEnchantersPopupLog[index].name --author2
    local lowername = string.lower(uppername) --playerName
    local msg

    if ProEnchantersPopupLog[index].msg then
        msg = ProEnchantersPopupLog[index].msg
    end

    if popupType == "invite" then
        if button == 1 then
            if ProEnchantersOptions["DebugLevel"] == 50 then
                print("Pop up lowername: " .. lowername) -- lowercase
                print("Pop up uppername: " .. uppername) -- Regular
            end
            local nametrim = string.gsub(uppername, "%-.*", "")
            local invType = "invitemessage"
            -- AddonInvite = true
            PEPlayerInvited[lowername] = msg
            -- asked through an Enchant Specific Trigger: that enchant's message, and the enchant on the work order
            if ProEnchantersPopupLog[index].specific then
                PESetSpecificPending(lowername, ProEnchantersPopupLog[index].specific)
                PEApplySpecificPending(lowername)
            end
            -- Add message to msg logs as well
            if ProEnchantersOptions["PopUpWhispersOnly"] == true then
                local autoInvMsg2 = PEInviteMessageFor(lowername)
                if autoInvMsg2 ~= "" and CheckRecentlyWhispered(lowername) ~= true then -- proceed with sending message
                    ProEnchantersOptions["recentwhispers"][lowername]=GetTime()
                    AddWhisperCount()
                    if GetWhisperCount() > 60 then
                        WarnWhisperCounter()
                    end
                    -- proceed with whisper strings
                    SendChatMessage(autoInvMsg2, "WHISPER", nil, lowername)
                    AddToAddonInvited(lowername, "msgsent")
                end
            else
                InviteUnitPEAddon(uppername, invType)
                -- Add message to msg logs as well
                PELogMsg(uppername, msg, "invitemessage")
            end
            PERemoveFromPopUpQueue(index)
		
        elseif button == 2 then -- cancel
            if ProEnchantersPopupLog[index].specific then
                PESetSpecificPending(lowername, nil)
            end
            PERemoveFromPopUpQueue(index)

        elseif button == 3 then -- ignore
            PESetSpecificPending(lowername, nil)
            print((PEIgnoresArePermanent() and "Ignoring " or "Temporarily Ignoring ") .. uppername)
            AddToTempIgnored(uppername)
            PERemoveFromPopUpQueue(index)
        end

    elseif popupType == "cusreq" then
        if button == 1 then
            local cusreq = (ProEnchantersPopupFrame.customRequestEditBox:GetText())
            local cusName = string.lower(ProEnchantersPopupLog[index].name)
            local cusreqHyperlink = "|cFFF5F5F5|Haddon:ProEnchanters:" ..
                "cusreq" .. ":" .. cusreq .. ":" .. cusName .. ":1234|h" .. cusreq .. "|h|r"
            CreateCusWorkOrder(cusName)
            AddTradeLine(cusName, MEDIUMSPRINGGREEN .. "Custom Request: " .. ColorClose .. cusreqHyperlink)
            -- clear the boxes so the next popup starts empty
            ProEnchantersPopupFrame.customRequestEditBox:SetText("")
            PERemoveFromPopUpQueue(index)
        elseif button == 3 then
            PERemoveFromPopUpQueue(index)
        end

    elseif popupType == "expense" then
        if button == 1 then -- Expense
            local cusName = string.lower(ProEnchantersPopupLog[index].name)

            -- empty or non-numeric boxes count as 0
            local goldAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxG:GetText()) or 0
            local silverAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxS:GetText()) or 0
            local copperAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxC:GetText()) or 0

            -- everything in copper: 1g = 10000c, 1s = 100c
            local totalAmt = goldAmt * 10000 + silverAmt * 100 + copperAmt

            -- clear the boxes so the next popup starts empty
            ProEnchantersPopupFrame.expenseEditBoxG:SetText("")
            ProEnchantersPopupFrame.expenseEditBoxS:SetText("")
            ProEnchantersPopupFrame.expenseEditBoxC:SetText("")

            if totalAmt == 0 then
                PERemoveFromPopUpQueue(index)
                return
            end

            -- Add to Gold Log, Work Order, and remove pop up
            if ProEnchantersLog[cusName] == nil then
                ProEnchantersLog[cusName] = {}
            end
            if ProEnchantersSessionLog[cusName] == nil then
                ProEnchantersSessionLog[cusName] = {}
            end
            table.insert(ProEnchantersLog[cusName], -totalAmt)
            table.insert(ProEnchantersSessionLog[cusName], -totalAmt)
            PERecordGold(-totalAmt)
            CreateCusWorkOrder(cusName)
            AddTradeLine(cusName, YELLOW .. "EXPENSE: " .. ColorClose .. "-" .. PEGetCoinText(totalAmt))
            UpdateTradeHistory(cusName)
            PEGoldTraded = PEGoldTraded - totalAmt
            UpdateGoldTraded()
            PERemoveFromPopUpQueue(index)

        elseif button == 2 then -- Add
            local cusName = string.lower(ProEnchantersPopupLog[index].name)

            -- empty or non-numeric boxes count as 0
            local goldAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxG:GetText()) or 0
            local silverAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxS:GetText()) or 0
            local copperAmt = tonumber(ProEnchantersPopupFrame.expenseEditBoxC:GetText()) or 0

            -- everything in copper: 1g = 10000c, 1s = 100c
            local totalAmt = goldAmt * 10000 + silverAmt * 100 + copperAmt

            -- clear the boxes so the next popup starts empty
            ProEnchantersPopupFrame.expenseEditBoxG:SetText("")
            ProEnchantersPopupFrame.expenseEditBoxS:SetText("")
            ProEnchantersPopupFrame.expenseEditBoxC:SetText("")

            if totalAmt == 0 then
                PERemoveFromPopUpQueue(index)
                return
            end

            -- Add to Gold Log, Work Order, and remove pop up
            if ProEnchantersLog[cusName] == nil then
                ProEnchantersLog[cusName] = {}
            end
            if ProEnchantersSessionLog[cusName] == nil then
                ProEnchantersSessionLog[cusName] = {}
            end
            table.insert(ProEnchantersLog[cusName], totalAmt)
            table.insert(ProEnchantersSessionLog[cusName], totalAmt)
            PERecordGold(totalAmt)
            CreateCusWorkOrder(cusName)
            AddTradeLine(cusName, YELLOW .. "IN: " .. ColorClose .. PEGetCoinText(totalAmt))
            UpdateTradeHistory(cusName)
            PEGoldTraded = PEGoldTraded + totalAmt
            UpdateGoldTraded()
            PERemoveFromPopUpQueue(index)

        elseif button == 3 then
            PERemoveFromPopUpQueue(index)
        end

    elseif popupType == "delayedwo" then
        if button == 1 then
            local playerName = string.lower(ProEnchantersPopupFrame.playerForDelayedWO:GetText()) -- lowercase
		    PEDelayedWorkOrder(playerName)
            PERemoveFromPopUpQueue(index)
        elseif button == 3 then
            PERemoveFromPopUpQueue(index)
        end
    end

end

function PEPopUpInviteHandler(index)

    local playerName = CapFirstLetter(ProEnchantersPopupLog[index].name)
    local msg = ProEnchantersPopupLog[index].msg
    local popupType = ProEnchantersPopupLog[index].type

    -- Show/Hide the Popup Fields in the body and set text for Invite
    PEChangePopUpBody(popupType,index)
    ProEnchantersPopupFrame.SetPopUpInvMsg(msg)
    local specific = ProEnchantersPopupLog[index].specific
    if specific and CombinedEnchants and CombinedEnchants[specific.enchant] then
        -- asked through an Enchant Specific Trigger: Invite sends that enchant's message
        ProEnchantersPopupFrame.playerToInvite:SetText(playerName .. "  " .. GREEN .. "(" ..
            CombinedEnchants[specific.enchant].name .. ")" .. ColorClose)
    else
        ProEnchantersPopupFrame.playerToInvite:SetText(playerName)
    end

end

function PEPopUpLoad(force, index)

    -- pop up window OnShow calls this
    local popupType
    
    if index == "duplicate" then
        return
    end

    if #ProEnchantersPopupLog == 0 then
            PEChangePopUpBody()
        return
    else
        popupType = ProEnchantersPopupLog[index].type
    end

    if ProEnchantersOptions["AlwaysNewestPopup"] == false then
        if ProEnchantersPopupFrame:IsShown() then
            if force ~= true then
                return
            end
        end
    end

    if popupType == "invite" then
        PEPopUpInviteHandler(index)
    else
        PEChangePopUpBody(popupType,index)
    end
end

function PERemoveFromPopUpQueue(index)
    table.remove(ProEnchantersPopupLog, index)
    if #ProEnchantersPopupLog >= index then
        PEPopUpLoad(true, index)
    elseif #ProEnchantersPopupLog == 0 then
        PEChangePopUpBody()
    elseif #ProEnchantersPopupLog < index then
        PEPopUpLoad(true, index - 1)
    end
    -- Get current pop ups index# and remove with table.remove(ProEnchantersPopupLog[index])
    -- Check if pop up window is open, set it to the new index of the same if it exists. Call PEPopUpLoad(index) ?
    -- This way if a player has 4 pop ups in queue, skips the first one and goes to the second one, does the second pop up and it gets removed, loads the NEW second one so it continues from where it was when the first one was skipped
end

function PEAddToPopUpQueue(popupType,name,msg)
    --[[ Example Table
    ProEnchantersPopupLog ={
        {
            type = "invite",
            name = "Player Name1",
            msg = "msg for enchanting"
        },
        {
            type = "expense",
            name = "Player Name2"
        },
        {
            type = "cusreq",
            name = "Player Name3"
        },
        {
            type = "delayedwo",
            name = "Player Name4"
        },
    }]]
    -- Check before adding duplicate.
    -- Returns "duplicate" plus the index of the popup it matches, so a caller that wants to (the Custom
    -- Request and Expense buttons) can open that popup instead. Callers that only read the first value
    -- (invites, delayed work orders) work as before.
    -- Custom Request and Expense names come from the customer name box, which is not always in the same
    -- letter case, so those two match the name without case ("effin owen" = "Effin Owen").
    local ignoreCase = (popupType == "cusreq" or popupType == "expense") and type(name) == "string"
    for i, t in ipairs(ProEnchantersPopupLog) do
        local existingname = t.name
        local existingpopupType = t.type
        local sameName = existingname == name
        if not sameName and ignoreCase and type(existingname) == "string" then
            sameName = string.lower(existingname) == string.lower(name)
        end
        if sameName then
            if existingpopupType == popupType then
                if popupType == "invite" then
                    local existingmsg = t.msg
                    if existingmsg == msg then
                        --print("Duplicate Popup avoided")
                        return "duplicate", i
                    end
                else
                    --print("Duplicate Popup avoided")
                    return "duplicate", i
                end
            end
        end     
    end

    if msg then
        table.insert(ProEnchantersPopupLog,{type=popupType,name=name,msg=msg})
    else
        table.insert(ProEnchantersPopupLog,{type=popupType,name=name})
    end
    if ProEnchantersPopupFrame then
       ProEnchantersPopupFrame.queueAmt:SetText(#ProEnchantersPopupLog)
    end
    return #ProEnchantersPopupLog
end

-- ============================================================================
-- ProEnchanters: shopping lists for Auctionator and TSM
--
--   /pelist              list for your FIRST favorite enchant       "PE: Weapon - Fiery Weapon"
--   /pelist each         one list per favorite enchant
--   /pelist combined     one list with every favorite, headed by    "PE: Combined Favorites"
--                        a divider line per enchant ("-Weapon-Fiery-Weapon")
--   /pelist all          every material any enchant uses            "PE: All Materials"
--   /pelist clear        delete every Auctionator list this addon created
--   /pelist addon [auto|auctionator|tsm|both]   where lists go (no word: show the current setting)
--
-- Auctionator: the list is created for you in its Shopping tab.
-- TSM: TSM does not let other addons create searches, so a window opens with a TSM search string
--      ("Dream Dust/exact/x6;Large Radiant Shard/exact/x2") already selected: Ctrl+C, then paste it
--      into the search box of TSM's Shopping tab.
-- "auto" (the default) uses Auctionator when it is loaded, otherwise TSM.
--
-- Un-favoriting an enchant deletes its "PE:" Auctionator list and rebuilds the combined list.
-- Only lists this addon created are ever deleted (ProEnchantersOptions.shoppingLists).
-- Bind on Pickup mats (ProEnchantersBoPItemCacheTable) are skipped, you cannot buy them.
-- ============================================================================

local PE_LIST_PREFIX = "PE: "
local PE_LIST_CALLER = "ProEnchanters"
local PE_COMBINED_NAME = PE_LIST_PREFIX .. "Combined Favorites"
local PE_ALL_NAME = PE_LIST_PREFIX .. "All Materials"

local function PEListPrint(msg)
    print("|cFF800080ProEnchanters|r: " .. msg)
end

local function PEAuctionatorAPI()
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.CreateShoppingList and api.ConvertToSearchString then
        return api
    end
end

local function PETSMLoaded()
    return TSM_API ~= nil
end

-- Which addons get the list. Returns useAuctionator, useTSM.
local function PEShoppingTargets()
    local setting = ProEnchantersOptions["ShoppingAddon"] or "auto"
    local hasAuctionator, hasTSM = PEAuctionatorAPI() ~= nil, PETSMLoaded()
    if setting == "auctionator" then
        return hasAuctionator, false
    elseif setting == "tsm" then
        return false, hasTSM
    elseif setting == "both" then
        return hasAuctionator, hasTSM
    end
    if hasAuctionator then
        return true, false
    end
    return false, hasTSM
end

local function PENoShoppingAddonMessage()
    local setting = ProEnchantersOptions["ShoppingAddon"] or "auto"
    if setting == "auctionator" then
        PEListPrint("Auctionator is not loaded, so no shopping list was made (/pelist addon to change).")
    elseif setting == "tsm" then
        PEListPrint("TSM is not loaded, so no shopping list was made (/pelist addon to change).")
    else
        PEListPrint("neither Auctionator nor TSM is loaded, so no shopping list was made.")
    end
end

-- ---------------------------------------------------------------------------
-- Material names (localized). Built when the addon loads and filled in as the
-- client reports item data, the English name in the link is only a fallback.
-- ---------------------------------------------------------------------------
PEMaterialNames = PEMaterialNames or {}

local function PEBopSet()
    local set = {}
    for _, idString in pairs(ProEnchantersBoPItemCacheTable or {}) do
        local id = tonumber(idString)
        if id then set[id] = true end
    end
    return set
end

-- Every reagent of an enchant in the order the enchant lists them: { {id=, qty=, fallback=}, ... }
local function PEOrderedReagents(enchantKey)
    local out = {}
    local info = CombinedEnchants and CombinedEnchants[enchantKey]
    if not info or not info.materials then return out end
    for _, line in ipairs(info.materials) do
        local qty, link = line:match("^(%d+)x (.+)$")
        local id = link and tonumber(link:match(":(%d+):"))
        if id then
            out[#out + 1] = {
                id = id,
                qty = tonumber(qty) or 1,
                fallback = link:match("%[(.-)%]"),
            }
        end
    end
    return out
end

function PEGetMaterialName(itemID, fallback)
    local name = PEMaterialNames[itemID]
    if not name then
        name = C_Item.GetItemInfo(itemID)
        if name then PEMaterialNames[itemID] = name end
    end
    return name or fallback
end

function PEBuildMaterialNames()
    for _, idString in pairs(ProEnchantersItemCacheTable or {}) do
        local id = tonumber(idString)
        if id and not PEMaterialNames[id] then
            local name = C_Item.GetItemInfo(id)
            if name then
                PEMaterialNames[id] = name
            elseif C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(id)
            end
        end
    end
end

local PENameFrame = CreateFrame("Frame")
PENameFrame:RegisterEvent("PLAYER_LOGIN")
PENameFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
PENameFrame:SetScript("OnEvent", function(_, event, itemID, success)
    if event == "PLAYER_LOGIN" then
        PEBuildMaterialNames()
    elseif success and itemID and not PEMaterialNames[itemID] then
        local name = C_Item.GetItemInfo(itemID)
        if name then PEMaterialNames[itemID] = name end
    end
end)

-- ---------------------------------------------------------------------------
-- Names and keys
-- ---------------------------------------------------------------------------
-- "Enchant Weapon - Fiery Weapon" -> "Weapon - Fiery Weapon"
local function PEStripEnchantWord(name)
    return (tostring(name or ""):gsub("^Enchant%s+", ""))
end

local function PEListNameForEnchant(enchantKey)
    return PE_LIST_PREFIX .. PEStripEnchantWord(CombinedEnchants[enchantKey].name)
end

-- "Weapon - Fiery Weapon" -> "-Weapon-Fiery-Weapon"
local function PEShoppingHeader(enchantKey)
    local clean = PEStripEnchantWord(CombinedEnchants[enchantKey].name)
    return "-" .. clean:gsub("[%s%-]+", "-")
end

function PEGetFavoriteEnchantKeys()
    local keys = {}
    for key, isFav in pairs(ProEnchantersOptions.favorites or {}) do
        if isFav == true and CombinedEnchants[key] then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(a, b)
        local na, nb = CombinedEnchants[a].name, CombinedEnchants[b].name
        if na == nb then return a < b end
        return na < nb
    end)
    return keys
end

-- A list is built as plain entries and only turned into Auctionator or TSM text when it is created:
--   { name = "Dream Dust", qty = 6 }   an item (qty nil = any amount)
--   { header = "-Weapon-Fiery-Weapon" } a divider line (Auctionator only)
local function PEShoppingEntry(name, quantity)
    return { name = name, qty = quantity }
end

-- ---------------------------------------------------------------------------
-- TSM: search string and the copy window
-- ---------------------------------------------------------------------------
-- Same items are merged ("Dream Dust" for two enchants becomes one search for the total),
-- dividers are left out. "Name/exact/x6;Name2/exact"
function PEBuildTSMSearchString(entries)
    local order, total, anyAmount = {}, {}, {}
    for _, entry in ipairs(entries) do
        if entry.name and not entry.header then
            if total[entry.name] == nil and not anyAmount[entry.name] then
                order[#order + 1] = entry.name
            end
            if entry.qty then
                total[entry.name] = (total[entry.name] or 0) + entry.qty
            else
                anyAmount[entry.name] = true
            end
        end
    end
    local parts = {}
    for _, name in ipairs(order) do
        local part = name .. "/exact"
        if total[name] and not anyAmount[name] then
            part = part .. "/x" .. total[name]
        end
        parts[#parts + 1] = part
    end
    return table.concat(parts, ";")
end

local PETSMFrame
local function PEGetTSMFrame()
    if PETSMFrame then return PETSMFrame end
    local frame = CreateFrame("Frame", "ProEnchantersTSMFrame", UIParent, "BackdropTemplate")
    frame:SetFrameStrata("FULLSCREEN")
    frame:SetSize(460, 170)
    frame:SetPoint("TOP", 0, -200)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(unpack(BorderColorOpaque or { 0, 0, 0, 1 }))

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetColorTexture(unpack(SettingsWindowBackgroundOpaque or { 0.1, 0.1, 0.1, 1 }))
    bg:SetAllPoints(frame)

    local titleBg = frame:CreateTexture(nil, "ARTWORK") -- 1 px inside the window border, so the border stays visible
    titleBg:SetColorTexture(unpack(TopBarColorOpaque or { 0.2, 0.2, 0.2, 1 }))
    titleBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    titleBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    titleBg:SetHeight(24)

    local title = frame:CreateFontString(nil, "OVERLAY")
    title:SetFontObject(UIFontBasic or "GameFontNormal")
    title:SetPoint("TOP", titleBg, "TOP", 0, -8)
    frame.title = title

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOP", titleBg, "BOTTOM", 0, -6)
    hint:SetText("Ctrl+C to copy, then paste into the search box of TSM's Shopping tab.")

    local boxBg = frame:CreateTexture(nil, "ARTWORK")
    boxBg:SetColorTexture(unpack(MainWindowBackgroundTrans or { 0, 0, 0, 0.5 }))
    boxBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -48)
    boxBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 34)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", boxBg, "TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", boxBg, "BOTTOMRIGHT", -24, 4)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject("GameFontHighlight")
    editBox:SetWidth(400)
    scroll:SetScrollChild(editBox)
    -- Read-only: any typing puts the search string back and selects it again
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(frame.searchString or "")
            self:HighlightText()
        end
    end)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
    editBox:SetScript("OnMouseUp", function(self) self:HighlightText() end)
    frame.editBox = editBox

    local closeButton = CreateFrame("Button", nil, frame)
    closeButton:SetSize(50, 25)
    closeButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 4)
    closeButton:SetText("Close")
    closeButton:SetNormalFontObject("GameFontHighlight")
    closeButton:SetHighlightFontObject("GameFontNormal")
    closeButton:SetScript("OnClick", function() frame:Hide() end)

    frame:Hide()
    PETSMFrame = frame
    return frame
end

function PEShowTSMSearch(listName, searchString)
    local frame = PEGetTSMFrame()
    frame.searchString = searchString
    frame.title:SetText("TSM search: " .. listName)
    frame.editBox:SetText(searchString)
    frame:Show()
    frame.editBox:SetFocus()
    frame.editBox:HighlightText()
end

-- ---------------------------------------------------------------------------
-- Create / delete
-- ---------------------------------------------------------------------------
local function PERememberList(listName, isMade)
    ProEnchantersOptions.shoppingLists = ProEnchantersOptions.shoppingLists or {}
    ProEnchantersOptions.shoppingLists[listName] = isMade or nil
end

-- Deletes an Auctionator list this addon made. Returns true when it was removed.
-- (TSM keeps no lists from this addon, so there is nothing to delete there.)
function PEDeleteAuctionatorList(listName)
    local made = ProEnchantersOptions.shoppingLists
    if not (made and made[listName]) then
        return false -- not ours (or never created): leave it alone
    end
    local api = PEAuctionatorAPI()
    local removed = false
    if api and api.DeleteShoppingList then
        removed = pcall(api.DeleteShoppingList, PE_LIST_CALLER, listName)
    end
    if not removed and Auctionator and Auctionator.Shopping and Auctionator.Shopping.ListManager then
        local manager = Auctionator.Shopping.ListManager
        local ok = pcall(function()
            if not manager.GetIndexForName or manager:GetIndexForName(listName) then
                manager:Delete(listName)
            end
        end)
        removed = ok
    end
    if removed then
        PERememberList(listName, nil)
    elseif api then
        PEListPrint("could not delete the Auctionator list '" .. listName .. "', remove it by hand in the Shopping tab.")
    end
    return removed
end

local function PECreateAuctionatorList(api, listName, entries)
    local strings = {}
    for _, entry in ipairs(entries) do
        strings[#strings + 1] = api.ConvertToSearchString(PE_LIST_CALLER, {
            searchString = entry.header or entry.name,
            isExact = true,
            quantity = entry.qty,
        })
    end
    -- Re-making a list replaces it: remove our old copy first so entries never double up.
    PEDeleteAuctionatorList(listName)
    local ok, err = pcall(api.CreateShoppingList, PE_LIST_CALLER, listName, strings)
    if not ok then
        PEListPrint("Auctionator refused '" .. listName .. "': " .. tostring(err))
        return false
    end
    PERememberList(listName, true)
    return true
end

-- Sends a list to the shopping addon(s). auctionatorOnly: quiet rebuilds that must not pop the TSM window.
local function PECreateList(listName, entries, auctionatorOnly)
    local useAuctionator, useTSM = PEShoppingTargets()
    if auctionatorOnly then useTSM = false end
    local made = false
    if useAuctionator then
        made = PECreateAuctionatorList(PEAuctionatorAPI(), listName, entries) or made
    end
    if useTSM then
        local searchString = PEBuildTSMSearchString(entries)
        if searchString ~= "" then
            PEShowTSMSearch(listName, searchString)
            made = true
        end
    end
    return made
end

-- Entries for one enchant, BoP mats skipped. Returns how many mats had no name yet.
local function PEEnchantEntries(enchantKey, bop, entries)
    local unnamed = 0
    for _, mat in ipairs(PEOrderedReagents(enchantKey)) do
        if not bop[mat.id] then
            local name = PEGetMaterialName(mat.id, mat.fallback)
            if name then
                entries[#entries + 1] = PEShoppingEntry(name, mat.qty)
            else
                unnamed = unnamed + 1
            end
        end
    end
    return unnamed
end

local function PEMakeEnchantList(enchantKey, bop)
    local entries = {}
    PEEnchantEntries(enchantKey, bop, entries)
    if #entries == 0 then return false end
    return PECreateList(PEListNameForEnchant(enchantKey), entries), PEListNameForEnchant(enchantKey)
end

local function PEMakeCombinedList(bop, auctionatorOnly)
    local keys = PEGetFavoriteEnchantKeys()
    if #keys == 0 then
        PEDeleteAuctionatorList(PE_COMBINED_NAME)
        return false
    end
    local entries = {}
    for _, key in ipairs(keys) do
        entries[#entries + 1] = { header = PEShoppingHeader(key) }
        PEEnchantEntries(key, bop, entries)
    end
    return PECreateList(PE_COMBINED_NAME, entries, auctionatorOnly)
end

local function PEMakeAllMaterialsList(bop)
    local seenIDs, ids = {}, {}
    for key in pairs(CombinedEnchants) do
        for _, mat in ipairs(PEOrderedReagents(key)) do
            if not seenIDs[mat.id] and not bop[mat.id] then
                seenIDs[mat.id] = mat.fallback or true
                ids[#ids + 1] = mat.id
            end
        end
    end
    local names = {}
    for _, id in ipairs(ids) do
        local fallback = type(seenIDs[id]) == "string" and seenIDs[id] or nil
        names[#names + 1] = PEGetMaterialName(id, fallback)
    end
    table.sort(names)
    local entries = {}
    for _, name in ipairs(names) do
        entries[#entries + 1] = PEShoppingEntry(name)
    end
    return PECreateList(PE_ALL_NAME, entries)
end

local PE_ADDON_CHOICES = { auto = true, auctionator = true, tsm = true, both = true }

function PECreateAuctionatorShoppingList(mode)
    mode = string.lower(mode or "")

    -- /pelist addon [choice]
    local choice = mode:match("^addon%s*(%a*)$")
    if choice then
        if choice == "" then
            PEListPrint("shopping lists go to: " .. (ProEnchantersOptions["ShoppingAddon"] or "auto")
                .. " (Auctionator " .. (PEAuctionatorAPI() and "loaded" or "not loaded")
                .. ", TSM " .. (PETSMLoaded() and "loaded" or "not loaded") .. ")")
        elseif PE_ADDON_CHOICES[choice] then
            ProEnchantersOptions["ShoppingAddon"] = choice
            PEListPrint("shopping lists now go to: " .. choice)
        else
            PEListPrint("/pelist addon [auto|auctionator|tsm|both]")
        end
        return
    end

    if mode == "clear" then
        local names = {}
        for listName in pairs(ProEnchantersOptions.shoppingLists or {}) do names[#names + 1] = listName end
        for _, listName in ipairs(names) do PEDeleteAuctionatorList(listName) end
        PEListPrint("removed " .. #names .. " Auctionator list(s) made by ProEnchanters.")
        return
    end

    local useAuctionator, useTSM = PEShoppingTargets()
    if not (useAuctionator or useTSM) then
        PENoShoppingAddonMessage()
        return
    end
    local bop = PEBopSet()
    local keys = PEGetFavoriteEnchantKeys()

    if mode == "all" then
        if PEMakeAllMaterialsList(bop) then PEListPrint("made '" .. PE_ALL_NAME .. "'.") end
    elseif mode == "combined" or (mode == "each" and not useAuctionator) then
        -- TSM shows one search at a time, so "each" gives TSM the combined search
        if #keys == 0 then PEListPrint("no favorite enchants yet (right click an enchant to favorite it).") return end
        if PEMakeCombinedList(bop) then PEListPrint("made '" .. PE_COMBINED_NAME .. "'.") end
    elseif mode == "each" then
        if #keys == 0 then PEListPrint("no favorite enchants yet (right click an enchant to favorite it).") return end
        local made = 0
        for _, key in ipairs(keys) do
            local entries = {}
            PEEnchantEntries(key, bop, entries)
            if #entries > 0 and PECreateList(PEListNameForEnchant(key), entries, true) then made = made + 1 end
        end
        PEListPrint("made " .. made .. " Auctionator list(s), one per favorite enchant.")
        if useTSM then
            PEMakeCombinedList(bop) -- one TSM search covering all of them
        end
    else
        if #keys == 0 then PEListPrint("no favorite enchants yet (right click an enchant to favorite it).") return end
        local ok, listName = PEMakeEnchantList(keys[1], bop)
        if ok then PEListPrint("made '" .. listName .. "'.") end
    end
end

-- Call this when an enchant stops being a favorite (Auctionator lists only, nothing pops up).
function PEOnEnchantUnfavorited(enchantKey)
    local info = CombinedEnchants and CombinedEnchants[enchantKey]
    if not (PEAuctionatorAPI() and info) then return end
    PEDeleteAuctionatorList(PEListNameForEnchant(enchantKey))
    -- A combined list we made earlier would still contain this enchant: rebuild it without it.
    if ProEnchantersOptions.shoppingLists and ProEnchantersOptions.shoppingLists[PE_COMBINED_NAME] then
        PEMakeCombinedList(PEBopSet(), true)
    end
end

SLASH_PELIST1 = "/pelist"
SlashCmdList["PELIST"] = function(msg)
    PECreateAuctionatorShoppingList(strtrim(msg or ""))
end

-- ============================================================================
-- CUSTOMER SHOPPING LISTS (no mat reservations)
--   PECreateCustomerShoppingList("Name")   -> list "PE: Name": the mats that customer's remaining requested
--                                             enchants need, minus what they already traded in.
--                                             Auctionator: made again it replaces the old list. TSM: search window.
--   PERemoveCustomerShoppingList("Name")   -> deletes that Auctionator list (only ever a list this addon made)
--   PERemoveAllCustomerShoppingLists()     -> deletes every customer list (for Clear All)
-- Mats you buy from these lists are your own mats: tick "Use All Mats" in the trade window to use them.
-- ============================================================================

local function PEIDFromKey(key)
    return tonumber(tostring(key):match(":(%d+):")) or tonumber(key)
end

local function PECustomerListName(playerName)
    local name = tostring(playerName or "")
    return PE_LIST_PREFIX .. name:sub(1, 1):upper() .. name:sub(2):lower()
end

-- The open work order for a customer (any letter case), or nil
function PEFindOpenWorkOrder(playerName)
    local lowered = string.lower(tostring(playerName or ""))
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        local frameCustomer = frameInfo and frameInfo.Frame and frameInfo.Frame.customerName
        if not frameInfo.Completed and frameCustomer and string.lower(frameCustomer) == lowered then
            return frameInfo
        end
    end
end

-- What the work order's remaining requested enchants still need beyond what the customer traded in.
local function PEWorkOrderNeeds(frameInfo)
    local bop = PEBopSet()
    local need, order, fallbacks = {}, {}, {}
    for _, enchantKey in ipairs(frameInfo.Enchants or {}) do
        for _, mat in ipairs(PEOrderedReagents(enchantKey)) do
            if not bop[mat.id] then
                if not need[mat.id] then
                    order[#order + 1] = mat.id
                    fallbacks[mat.id] = mat.fallback
                end
                need[mat.id] = (need[mat.id] or 0) + mat.qty
            end
        end
    end
    for itemKey, quantity in pairs(frameInfo.ItemsTradedIn or {}) do
        local itemID = PEIDFromKey(itemKey)
        quantity = tonumber(quantity)
        if itemID and quantity and need[itemID] then
            need[itemID] = need[itemID] - quantity
            if need[itemID] <= 0 then need[itemID] = nil end
        end
    end
    return need, order, fallbacks
end

function PECreateCustomerShoppingList(playerName)
    local useAuctionator, useTSM = PEShoppingTargets()
    if not (useAuctionator or useTSM) then
        PENoShoppingAddonMessage()
        return false
    end
    local frameInfo = PEFindOpenWorkOrder(playerName)
    if not frameInfo then
        PEListPrint("no open work order for " .. tostring(playerName) .. ".")
        return false
    end

    local listName = PECustomerListName(playerName)
    local need, order, fallbacks = PEWorkOrderNeeds(frameInfo)
    local entries = {}
    for _, itemID in ipairs(order) do
        if need[itemID] then
            local name = PEGetMaterialName(itemID, fallbacks[itemID])
            if name then
                entries[#entries + 1] = PEShoppingEntry(name, need[itemID])
            end
        end
    end

    if #entries == 0 then
        PEDeleteAuctionatorList(listName) -- an old list for them is out of date now
        PEListPrint(tostring(playerName) .. " has no requested enchants that need mats from the auction house.")
        return false
    end
    if PECreateList(listName, entries) then
        PEListPrint("made '" .. listName .. "'. Tick Use All Mats when you enchant with mats you bought.")
        return true
    end
    return false
end

function PERemoveCustomerShoppingList(playerName)
    return PEDeleteAuctionatorList(PECustomerListName(playerName))
end

function PERemoveAllCustomerShoppingLists()
    local seen = {}
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        local frameCustomer = frameInfo and frameInfo.Frame and frameInfo.Frame.customerName
        local listName = frameCustomer and PECustomerListName(frameCustomer)
        if listName and not seen[listName] and ProEnchantersOptions.shoppingLists
            and ProEnchantersOptions.shoppingLists[listName] then
            seen[listName] = true
            PEDeleteAuctionatorList(listName)
        end
    end
end

-- Test commands
--   /peshop <name>          make that customer's list
--   /peshop remove <name>   remove it
SLASH_PESHOP1 = "/peshop"
SlashCmdList["PESHOP"] = function(msg)
    msg = strtrim(msg or "")
    local cmd, rest = msg:match("^(%S+)%s*(.-)$")
    if cmd and cmd:lower() == "remove" and rest ~= "" then
        PERemoveCustomerShoppingList(rest)
    elseif msg ~= "" then
        PECreateCustomerShoppingList(msg)
    else
        PEListPrint("/peshop <name> | /peshop remove <name>")
    end
end

-- ============================================================================
-- GOLD PER HOUR TEST COMMANDS (temporary, delete when you are happy with the frame)
-- Paste anywhere after the GoldPerHour functions. Needs only the gold per hour data,
-- the real gold log (ProEnchantersLog / ProEnchantersSessionLog) is never touched.
--
--   /pegph show              show the frame (creates it if needed)
--   /pegph start [gold]      reset, then start tracking with a first tip (default 1g)
--   /pegph tip [gold]        a new test customer gets an enchant and tips (default 1g), e.g. /pegph tip 12.5
--   /pegph notip [count]     that many new test customers get an enchant without tipping (default 1)
--   /pegph expense [gold]    an expense (default 1g)
--   /pegph age <minutes>     pretend that much time has passed (session start and last tip move back)
--   /pegph worst             widest text it can show: huge tip, 999 trades, a 99 hour session
--   /pegph negative          a loss, to see the "-x.xxg/hr" text
--   /pegph reset             back to "waiting for the first tip or enchant"
-- ============================================================================

local function PEGphPrint(msg)
	print("|cFF800080ProEnchanters|r gph test: " .. msg)
end

local function PEGphCopper(arg, default)
	local gold = tonumber(arg)
	if not gold then gold = default end
	return math.floor(gold * 10000 + 0.5)
end

local function PEGphShift(seconds)
	local options = ProEnchantersOptions
	if options["GoldTrackStart"] then
		options["GoldTrackStart"] = options["GoldTrackStart"] - seconds
	end
	if options["GoldLastTipTime"] then
		options["GoldLastTipTime"] = options["GoldLastTipTime"] - seconds
	end
end

local PEGphTestCustomer = 0
local function PEGphCustomer(tip, enchanted)
	PEGphTestCustomer = PEGphTestCustomer + 1
	local name = "gph test customer " .. PEGphTestCustomer
	PERecordTrade(tip, enchanted)
	PERecordCustomerTrade(name, tip, enchanted)
end

local function PEGphRefresh()
	if not ProEnchantersGoldPerHourFrame and ProEnchantersCreateGoldPerHourFrame then
		ProEnchantersCreateGoldPerHourFrame()
	end
	PEUpdateGoldPerHourFrame()
end

SLASH_PEGPH1 = "/pegph"
SlashCmdList["PEGPH"] = function(msg)
	local cmd, arg = string.match(strtrim(msg or ""), "^(%S*)%s*(.-)$")
	cmd = string.lower(cmd or "")

	if cmd == "show" then
		if not ProEnchantersGoldPerHourFrame and ProEnchantersCreateGoldPerHourFrame then
			ProEnchantersCreateGoldPerHourFrame()
		end
		ProEnchantersGoldPerHourFrame:Show()
	elseif cmd == "start" then
		PEResetGoldTracking()
		PEGphCustomer(PEGphCopper(arg, 1), true)
	elseif cmd == "tip" then
		PEGphCustomer(PEGphCopper(arg, 1), true)
	elseif cmd == "notip" then
		for _ = 1, math.max(1, tonumber(arg) or 1) do
			PEGphCustomer(0, true)
		end
	elseif cmd == "expense" then
		PERecordGold(-PEGphCopper(arg, 1))
	elseif cmd == "age" then
		local minutes = tonumber(arg)
		if not minutes then PEGphPrint("/pegph age <minutes>") return end
		PEGphShift(minutes * 60)
	elseif cmd == "worst" then
		PEResetGoldTracking()
		PEGphCustomer(99999999 * 10000, true)       -- 99,999,999g tip: the widest money text
		for _ = 1, 998 do PEGphCustomer(0, true) end -- 999 customers
		PEGphShift(99 * 3600 + 59 * 60)        -- 99h 59m session, the longest time text
	elseif cmd == "negative" then
		PEResetGoldTracking()
		PEGphCustomer(1000, true)
		PEGphShift(30 * 60)
		PERecordGold(-5000000)
	elseif cmd == "reset" then
		PEResetGoldTracking()
	else
		PEGphPrint("show | start [g] | tip [g] | notip [n] | expense [g] | age <min> | worst | negative | reset")
		return
	end
	PEGphRefresh()
end