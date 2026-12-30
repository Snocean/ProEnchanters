
-- Output goes through PEPrint (ChatTab.lua) so it can use the optional
-- ProEnchanters chat tab; plain print if ChatTab.lua is not loaded.
local print = PEPrint or print
-- The client's language ("French"), from Enchants_Forever.lua. Before 15.2.9 this file read a global that was
-- never set, so it always used the English names (Trade for /peadvert on a French client, where it is Commerce).
local LocalLanguage = PELocalLanguage or "English"

--- Game Flavor
ProEnchantersWoWFlavor = "Vanilla"

-- Outgoing messages go through the chat queue (PEQueueChatMessage, MessageVariables.lua): lines to one
-- player, party, raid or guild go out in order, each after the one before it is sent; LOCATION, MAPPIN and
-- PROFLINK are expanded. Plain SendChatMessage without it.
-- Resolved at call time, so the TOC load order of the two files does not matter.
local SendChatMessage = function(...)
	return (PEQueueChatMessage or PESendChatMessage or _G.SendChatMessage)(...)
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

-- In trigger and filter words a % with nothing after it is plain text: "2%", "2% crit" and "[2%]" mean the % sign
-- (for the game a lone % is an unfinished special character, and "%]" would hide the closing bracket).
-- "%%", "%d" and the rest still work as before.
function PEPlainPercent(word)
    if type(word) ~= "string" or not string.find(word, "%", 1, true) then
        return word
    end
    local out, i, n = {}, 1, #word
    while i <= n do
        local c = string.sub(word, i, i)
        if c == "%" then
            local nextChar = string.sub(word, i + 1, i + 1)
            if nextChar == "" or nextChar == "]" or string.find(nextChar, "^%s") then
                out[#out + 1] = "%%"
                i = i + 1
            else
                out[#out + 1] = c .. nextChar
                i = i + 2
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

-- A word put into a pattern with string.gsub: there % has a meaning of its own, so it is doubled
function PEGsubText(text)
    return (string.gsub(text, "%%", "%%%%"))
end

-- ---------------------------------------------------------------------------
-- Trigger and filter words
--
-- Everything is plain text except:
--   [ ]   only as its own word        [2%] catches "2%", not "12%" or "20%"
--   *     anything in between          t*b*[org*]
--   #     any number                   [#% crit] catches "1% crit" to "99% crit"
--   ^ at the very start / $ at the very end: the message starts / ends with it
--   %     in front of one of these makes it plain text: %* %# %[ %^ %$ %%
-- A space in a word also matches several spaces. Filters match anywhere in a message, triggers at the start
-- of a word (as before). An unmatched [ or ] is plain text, so no word can be "broken".
--
-- Words saved with Lua pattern classes (%d %s %a %w %p %l %u %c %x %g %b %f, e.g. "%d+g", "storm%s+wind") keep
-- working the old way (PEIsLegacyWord), so nobody's saved list changes meaning. Saved lists are never rewritten.
-- ---------------------------------------------------------------------------
PE_WORD_PATTERNS = { filter = {}, trigger = {} } -- compiled patterns, by kind and word

-- true for a word that uses Lua pattern classes: it is matched the old way
function PEIsLegacyWord(word)
    if type(word) ~= "string" or not string.find(word, "%", 1, true) then
        return false
    end
    local i, n = 1, #word
    while i <= n do
        if string.sub(word, i, i) == "%" then
            if string.find(string.sub(word, i + 1, i + 1), "^[acdglpsuwxbfACDGLPSUWXBF%d]") then
                return true
            end
            i = i + 2
        else
            i = i + 1
        end
    end
    return false
end

-- a letter, digit or any non-ASCII byte (Cyrillic, Korean, Chinese): not a space or punctuation
local function PEIsWordChar(c)
    return c ~= nil and c ~= "" and not string.find(c, "^[%s%p]")
end

-- the character as plain text inside a Lua pattern
local function PEPatternChar(c)
    if string.find(c, "^[%^%$%(%)%%%.%[%]%*%+%-%?]") then
        return "%" .. c
    end
    return c
end

-- whether the character at pos has an odd number of % right before it (so it is plain text)
local function PEIsEscaped(word, pos)
    local count, i = 0, pos - 1
    while i >= 1 and string.sub(word, i, i) == "%" do
        count = count + 1
        i = i - 1
    end
    return count % 2 == 1
end

-- The word as a Lua pattern for " " .. message .. " " (the added spaces make the word edges simple).
-- kind "trigger": a word not in [ ] must start where a word starts in the message.
function PECompileWord(word, kind)
    local n = #word
    local first, last = 1, n
    local anchorStart, anchorEnd = false, false
    if string.sub(word, 1, 1) == "^" then
        anchorStart, first = true, 2
    end
    if last >= first and string.sub(word, last, last) == "$" and not PEIsEscaped(word, last) then
        anchorEnd, last = true, last - 1
    end
    -- tokens: { "lit", char } / { "any" } / { "num" } / { "open" } / { "close" }
    local tokens, i = {}, first
    while i <= last do
        local c = string.sub(word, i, i)
        if c == "%" then
            local nextChar = i < last and string.sub(word, i + 1, i + 1) or ""
            if nextChar ~= "" and nextChar ~= "]" and string.find(nextChar, "^[%[%*#%^%$%%%(%)%.%+%-%?]") then
                tokens[#tokens + 1] = { "lit", nextChar }
                i = i + 2
            else
                tokens[#tokens + 1] = { "lit", "%" }
                i = i + 1
            end
        else
            if c == "*" then
                tokens[#tokens + 1] = { "any" }
            elseif c == "#" then
                tokens[#tokens + 1] = { "num" }
            elseif c == "[" then
                tokens[#tokens + 1] = { "open" }
            elseif c == "]" then
                tokens[#tokens + 1] = { "close" }
            else
                tokens[#tokens + 1] = { "lit", c }
            end
            i = i + 1
        end
    end
    -- pair the brackets; one that has no partner is plain text
    local items, group = {}, nil
    for _, t in ipairs(tokens) do
        if t[1] == "open" then
            if group then
                group[#group + 1] = { "lit", "[" }
            else
                group = {}
            end
        elseif t[1] == "close" then
            if group then
                items[#items + 1] = { "group", group }
                group = nil
            else
                items[#items + 1] = { "lit", "]" }
            end
        elseif group then
            group[#group + 1] = t
        else
            items[#items + 1] = t
        end
    end
    if group then
        items[#items + 1] = { "lit", "[" }
        for _, t in ipairs(group) do
            items[#items + 1] = t
        end
    end
    local function piece(t)
        if t[1] == "any" then
            return ".-"
        elseif t[1] == "num" then
            return "%d+"
        elseif t[2] == " " then
            return "%s+"
        end
        return PEPatternChar(t[2])
    end
    -- a word edge: a word character next to it in the message would not be "its own word"
    local function startsWord(t)
        return t ~= nil and (t[1] == "any" or t[1] == "num" or (t[1] == "lit" and PEIsWordChar(t[2])))
    end
    local out = {}
    if anchorStart then
        out[#out + 1] = "^%s*"
    end
    for index, item in ipairs(items) do
        if item[1] == "group" then
            local inner = item[2]
            if #inner > 0 then
                if startsWord(inner[1]) then
                    out[#out + 1] = "%f[^%s%p]"
                end
                local previous
                for _, t in ipairs(inner) do
                    if not (t[1] == "lit" and t[2] == " " and previous and previous[1] == "lit" and previous[2] == " ") then
                        out[#out + 1] = piece(t)
                    end
                    previous = t
                end
                if startsWord(inner[#inner]) then
                    out[#out + 1] = "%f[%s%p]"
                end
            end
        else
            if index == 1 and kind == "trigger" and not anchorStart and startsWord(item) then
                out[#out + 1] = "%f[^%s%p]"
            end
            local previous = items[index - 1]
            if not (item[1] == "lit" and item[2] == " " and previous and previous[1] == "lit" and previous[2] == " ") then
                out[#out + 1] = piece(item)
            end
        end
    end
    if anchorEnd then
        out[#out + 1] = "%s*$"
    end
    return table.concat(out)
end

-- The symbols, for the Filter and Trigger Examples tooltips
function PEAddWordSymbolsHelp(tooltip)
    tooltip:AddLine(" ")
    tooltip:AddLine("Special symbols, everything else is plain text:")
    tooltip:AddLine("[ ]  only as its own word: [2%] catches 2% but not 12% or 20%", 1, 1, 1)
    tooltip:AddLine("*  anything in between: t*b*[org*]", 1, 1, 1)
    tooltip:AddLine("#  any number: [#% crit] catches 1% crit up to 99% crit", 1, 1, 1)
    tooltip:AddLine("^ at the very start, $ at the very end: the message starts or ends with it", 1, 1, 1)
    tooltip:AddLine("Put % in front of one of these to use it as plain text, like %* or %#", 0.8, 0.8, 0.8)
end

-- Where the word is in the (lower case) message: start and end position, or nil
function PEWordFind(word, msgLower, kind)
    if type(word) ~= "string" or word == "" or type(msgLower) ~= "string" then
        return nil
    end
    local cache = PE_WORD_PATTERNS[kind] or PE_WORD_PATTERNS.filter
    local pattern = cache[word]
    if pattern == nil then
        local ok, result = pcall(PECompileWord, string.lower(word), kind)
        pattern = ok and result or false
        cache[word] = pattern
    end
    if not pattern or pattern == "" then
        return nil
    end
    local ok, s, e = pcall(string.find, " " .. msgLower .. " ", pattern)
    if not ok or not s then
        return nil
    end
    s, e = s - 1, e - 1
    if s < 1 then
        s = 1
    end
    if e > #msgLower then
        e = #msgLower
    end
    return s, e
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
-- Generated filters (Triggers and Filters window, all off by default). The profession links one is checked
-- in PEfilterCheck itself (it reads the link codes, which the phrase matching below takes out).
--   * "Filter requests that are likely from other cities": phrases naming the other major cities of your
--     faction ("in uc", "lf tb", "undercity"), based on the last major city you were in
--   * "Filter requests from enchants I do not have learned": phrases for enchants that are not synced on
--     this character ("crusader", "lesser agility cloak", "cloak 3 agi"), only those that cannot also
--     describe an enchant you DO have
-- They are worked out when needed and never saved into your Filtered Words, so turning an option off
-- takes away only these. Matching is on whole words, after links and punctuation are taken out.
-- ============================================================================

-- Other ways people write the same words. The enchant names and stats go through these too, so both
-- sides read the same: "30sp 1 hander" -> "30 spell power 1h", "Greater Spellpower" -> "greater spell power",
-- "+30 Spell Dmg" -> "30 spell power". Typos of item words come from what players write in chat.
PE_PHRASE_ALIASES = {
    sp = "spell power", spellpower = "spell power", spelldmg = "spell power", spelldamage = "spell power",
    heal = "healing", agil = "agility", agilty = "agility", agiltiy = "agility", grt = "greater", gr = "greater",
    -- the short stat names, as the enchant names write them ("inferior stam chest" is Inferior Stamina)
    agi = "agility", stam = "stamina", sta = "stamina", str = "strength", int = "intellect", inte = "intellect",
    intel = "intellect", spi = "spirit", def = "defense", res = "resistance", resist = "resistance",
    -- and the tiers ("chest inf stam" is Inferior Stamina)
    inf = "inferior", les = "lesser", lsr = "lesser", lssr = "lesser", sup = "superior", supr = "superior",
    maj = "major", min = "minor", gtr = "greater", grtr = "greater", exc = "excellent",
    weap = "weapon", wep = "weapon", wpn = "weapon", weapons = "weapon", weps = "weapon", wapon = "weapon",
    wepon = "weapon", weapn = "weapon", wepaon = "weapon", waepon = "weapon", weaopn = "weapon",
    weopon = "weapon", weapin = "weapon", weapom = "weapon", weaon = "weapon", wapons = "weapon",
    wepons = "weapon", mainhand = "1h", onehand = "1h", onehander = "1h", ["1hand"] = "1h",
    ["1hander"] = "1h", ["1handed"] = "1h", twohand = "2h", twohander = "2h", ["2hand"] = "2h",
    ["2hander"] = "2h", ["2handed"] = "2h",
    bracr = "bracer", bracor = "bracer", bracors = "bracers", baracer = "bracer", brasers = "bracers",
    braser = "bracer", wrists = "wrist", cloack = "cloak", cloke = "cloak", cloaks = "cloak", cape = "cloak",
    glvoes = "gloves", golves = "gloves", glvs = "gloves", sheild = "shield", shiled = "shield",
    shild = "shield", shields = "shield", neclace = "necklace", neckalce = "necklace", necklece = "necklace",
    neckless = "necklace", amulet = "necklace", cheast = "chest", chset = "chest",
    -- more ways of writing the tiers ("mjr stam chest" is Major Stamina, not plain Stamina)
    mjr = "major", majr = "major", mjor = "major", majo = "major", mnr = "minor", minr = "minor", mino = "minor",
    mnior = "minor", lessr = "lesser", lesse = "lesser", lsser = "lesser", lesr = "lesser", grter = "greater",
    great = "greater", super = "superior", supp = "superior", infr = "inferior", infer = "inferior",
    infir = "inferior", excel = "excellent", excl = "excellent", exl = "excellent", mght = "mighty",
    mighy = "mighty", mity = "mighty", adv = "advanced",
    -- stat words and short typos of them (words this short are never guessed at, so the common ones are here)
    intelligence = "intellect", intellegence = "intellect", inteligence = "intellect", intelligance = "intellect",
    intelec = "intellect", intellec = "intellect", sprit = "spirit", spirt = "spirit", spir = "spirit",
    spiri = "spirit", stma = "stamina", satm = "stamina", stama = "stamina", stamn = "stamina", stm = "stamina",
    agl = "agility", agily = "agility", stre = "strength", strg = "strength", stren = "strength",
    sttas = "stats", stat = "stats", ipact = "impact", dogde = "dodge", blck = "block", deff = "defense", defence = "defense",
    absorb = "absorption", crit = "critical strike", herb = "herbalism", minng = "mining", pwr = "power",
    pwer = "power", poer = "power", deflect = "deflection", deflec = "deflection", forst = "frost", regen = "regeneration", fr = "fire resistance", prot = "protection",
    demonslayer = "demonslaying", lifesteal = "lifestealing",
    -- item words
    staff = "2h", polearm = "2h", dagger = "weapon", sword = "weapon", mace = "weapon", axe = "weapon",
    mh = "1h", bracelet = "bracer", chestpiece = "chest", robe = "chest", chets = "chest", chst = "chest",
    ammy = "necklace", ammie = "necklace", gauntlets = "gloves", gauntlet = "gloves", clok = "cloak",
    colak = "cloak", bots = "boots", botts = "boots", booots = "boots", bootz = "boots",
}
-- the same for words written apart, longest first ("one hander" before "one hand")
PE_PHRASE_ALIAS_PAIRS = {
    { "spell damage", "spell power" }, { "spell dmg", "spell power" }, { "spell dam", "spell power" },
    { "main hand", "1h" }, { "one hander", "1h" }, { "one handed", "1h" }, { "one hand", "1h" },
    { "1 hander", "1h" }, { "1 handed", "1h" }, { "1 hand", "1h" },
    { "two hander", "2h" }, { "two handed", "2h" }, { "two hand", "2h" },
    { "2 hander", "2h" }, { "2 handed", "2h" }, { "2 hand", "2h" }, { "off hand", "offhand" },
    { "chest piece", "chest" }, { "life stealing", "lifestealing" }, { "life steal", "lifestealing" },
    { "demon slaying", "demonslaying" }, { "demon slayer", "demonslaying" }, { "mana reg", "mana regeneration" },
    { "all resistance", "resistance" },
}
-- Words that name a spell or an ability, not an enchant: taken out before the enchant phrases are read
-- ("lf paladin with crusader aura", "crusader strike crit for 2k")
PE_PHRASE_NOT_ENCHANT = { "crusader aura", "crusader strikes", "crusader strike" }
-- "oh" is the off-hand only right next to an off-hand stat ("sup int oh"), never as "oh, can you..."
PE_PHRASE_OH_STATS = { "intellect", "spirit", "wisdom" }
-- a number written onto these is two words: "30sp", "9stam", "+25agi"
PE_PHRASE_GLUED = {
    sp = true, spellpower = true, str = true, agi = true, agility = true, stam = true, sta = true,
    stamina = true, int = true, intellect = true, spi = true, spirit = true, def = true, dmg = true,
    armor = true, res = true, healing = true, heal = true, hp = true, mp5 = true, stats = true,
    strength = true, damage = true,
}

local function PEPhraseAliasWord(word)
    local number, rest = string.match(word, "^(%d+)(%a[%w]*)$")
    if number and PE_PHRASE_GLUED[rest] then
        return number .. " " .. (PE_PHRASE_ALIASES[rest] or rest)
    end
    if PE_PHRASE_ALIASES[word] then
        return PE_PHRASE_ALIASES[word]
    end
    -- a short name written plural: "inf stams", "agis"
    if #word >= 4 and string.sub(word, -1) == "s" and PE_PHRASE_ALIASES[string.sub(word, 1, -2)] then
        return PE_PHRASE_ALIASES[string.sub(word, 1, -2)]
    end
    return word
end

-- " 30sp 1 hander " -> " 30 spell power 1h " (text already in lower case, words apart)
function PEPhraseAliases(text)
    text = string.gsub(text, "%S+", PEPhraseAliasWord)
    for _, pair in ipairs(PE_PHRASE_ALIAS_PAIRS) do
        if string.find(text, pair[1], 1, true) then
            text = string.gsub(text, "%f[%w]" .. pair[1] .. "%f[%W]", pair[2])
        end
    end
    if string.find(text, "oh", 1, true) then
        for _, stat in ipairs(PE_PHRASE_OH_STATS) do
            text = string.gsub(text, "%f[%w]" .. stat .. " oh%f[%W]", stat .. " offhand")
            text = string.gsub(text, "%f[%w]oh " .. stat .. "%f[%W]", "offhand " .. stat)
        end
    end
    for _, phrase in ipairs(PE_PHRASE_NOT_ENCHANT) do
        if string.find(text, phrase, 1, true) then
            text = string.gsub(text, "%f[%w]" .. phrase .. "%f[%W]", " ")
        end
    end
    return text
end

-- "Lf [Enchant Cloak - Lesser Agility]!!" -> " lf enchant cloak lesser agility "
function PEPhraseNormalize(text)
    text = string.lower(PEStripChatLinks(tostring(text or "")))
    text = string.gsub(text, "'", "")
    text = string.gsub(text, "[%p%s]+", " ")
    return " " .. strtrim(PEPhraseAliases(text)) .. " "
end

-- PEPhraseNormalize, then the aliases once more: language packs change PEPhraseNormalize to turn words of
-- their language into English ones, and those can be any of the ways above ("wep", "two hand")
function PEPhraseRead(text)
    return PEPhraseAliases(PEPhraseNormalize(text))
end

local function PEPhraseKey(text)
    return strtrim(PEPhraseRead(text))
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

-- The phrases that point at one city. 15.2.3: a city's short form on its own counts too ("lf ench crusader
-- tb", "tb lf ench", "@ tb"), except where it is a portal destination ("port to tb": see PECityFilterText).
-- "if" is an everyday word: only the forms it cannot be read another way in.
function PECityPhrases(city)
    local list = {}
    for _, word in ipairs(city.full) do
        table.insert(list, word)
    end
    for _, abbrev in ipairs(city.abbrevs) do
        local forms = city.safeOnly and { "in %s", "%s ench", "%s enchanter", "%s enchant", "at %s", "from %s" }
            or { "%s", "in %s", "lf %s", "%s ench", "%s enchanter", "%s enchant", "ench %s", "enchanter %s" }
        for _, form in ipairs(forms) do
            table.insert(list, string.format(form, abbrev))
        end
    end
    return list
end

-- A city they want a portal TO is not where they are: "lf ench crusader and a port uc to tb" from someone in
-- Undercity is still for you. The message with those destinations taken out, for the city filters.
PE_PORTAL_DEST_FORMS = { "to %s", "port %s", "portal %s", "ports %s", "%s port", "%s portal", "%s ports",
    "-> %s", "->%s", "--> %s", "-->%s", "=> %s", "=>%s", "> %s", ">%s" }

function PECityFilterText(msg)
    local text = " " .. string.lower(tostring(msg or "")) .. " "
    if not string.find(text, "port", 1, true) and not string.find(text, ">", 1, true) and not string.find(text, " to ", 1, true) then
        return msg
    end
    for _, city in ipairs(PE_EXP_CITIES) do
        local names = {}
        for _, w in ipairs(city.full) do
            names[#names + 1] = w
        end
        for _, w in ipairs(city.abbrevs) do
            names[#names + 1] = w
        end
        for _, w in ipairs(names) do
            for _, form in ipairs(PE_PORTAL_DEST_FORMS) do
                local phrase = string.format(form, w)
                local pattern = string.gsub(phrase, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
                if string.find(phrase, "^%w") then
                    pattern = "%f[%w]" .. pattern
                end
                if string.find(phrase, "%w$") then
                    pattern = pattern .. "%f[%W]"
                end
                text = string.gsub(text, pattern, " ")
            end
        end
    end
    return text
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

-- The words for each slot, after PE_PHRASE_ALIASES ("wep", "1 hander", "mainhand" all read as these).
-- A two-hander is a weapon too, so "weapon 25 agi" can be the 2H enchant.
local PE_EXP_SLOT_WORDS = {
    ["Bracer"] = { "bracer", "bracers", "wrist" },
    ["Boots"] = { "boots", "boot", "feet" },
    ["Chest"] = { "chest" },
    ["Cloak"] = { "cloak", "back" },
    ["Gloves"] = { "gloves", "glove", "hands" },
    ["Shield"] = { "shield" },
    ["Weapon"] = { "weapon", "1h" },
    ["2H Weapon"] = { "2h", "2h weapon", "weapon" },
    ["Off-Hand"] = { "offhand" },
    ["Necklace"] = { "necklace", "neck" },
}
-- (short names like agi and stam read as the full ones through PE_PHRASE_ALIASES)
local PE_EXP_STAT_WORDS = {
    ["all stats"] = { "all stats", "stats" }, armor = { "armor" }, dmg = { "dmg", "damage" },
    ["spell power"] = { "spell power" }, healing = { "healing", "healing power" },
}
-- names that are only a stat ("Lesser Agility") never stand alone; neither do everyday words
local PE_EXP_NOT_ALONE = {
    agility = true, strength = true, stamina = true, intellect = true, spirit = true, stats = true,
    deflection = true, deflect = true, defense = true, protection = true, striking = true, impact = true,
    resistance = true, regeneration = true, speed = true, haste = true, threat = true, dodge = true,
    block = true, stealth = true, wisdom = true,
    power = true, healing = true, fire = true,
    -- (15.1.3: recovery, insight, revelation and absorption name only their enchant, so they work alone)
    -- gathering enchants: "lf mining partner" is not a request for the gloves
    mining = true, herbalism = true, skinning = true, fishing = true,
    -- "crit" reads as critical strike, "lf riding trainer", "lf mana pots"
    strike = true, riding = true, skill = true, mana = true, armor = true, dmg = true, damage = true,
}

-- Whole names that work alone although their last word is on the list above (that word alone still does not)
local PE_EXP_ALONE_OK = {
    ["mana regeneration"] = true,
}

-- Other names an enchant is asked for by, by item slot and name (after PE_PHRASE_ALIASES)
--   Deflection bracers and necklaces are the "def" ones there ("def bracer", "sup def bracers"),
--   the Defense and Protection cloaks and shields give armor ("armor cloak", "lesser armor shield")
local PE_EXP_NAME_SWAPS = {
    { slots = { Bracer = true, Necklace = true }, from = "deflection", to = "defense" },
    { slots = { Bracer = true, Necklace = true }, from = "deflect", to = "defense" },
    { slots = { Cloak = true, Shield = true }, from = "defense", to = "armor" },
    { slots = { Cloak = true, Shield = true }, from = "protection", to = "armor" },
}
-- and names that are said differently altogether
local PE_EXP_NAME_EXTRA = {
    ["mana regeneration"] = { "mana regen", "mp5", "mana" },
    ["riding skill"] = { "riding", "mount speed" },
    ["icy chill"] = { "icy" },
    ["natural power"] = { "nature power", "nature dmg", "nature damage" },
    ["fire power"] = { "fire dmg", "fire damage" },
    ["frost power"] = { "frost dmg", "frost damage" },
    ["shadow power"] = { "shadow dmg", "shadow damage" },
    ["arcane power"] = { "arcane dmg", "arcane damage" },
    ["holy power"] = { "holy dmg", "holy damage" },
}

-- The ways one enchant name is written: "fiery weapon" -> "fiery weapon", "fiery", "fire weapon", "fire";
-- "lesser healing power" -> "lesser healing power", "lesser healing". slot (optional): "Bracer", "Cloak", ...
local function PEEnchantNameForms(name, slot)
    local names = { name }
    if name == "winters might" then
        table.insert(names, "winter might")
    elseif name == "lifestealing" then
        table.insert(names, "lifesteal")
    elseif name == "fiery weapon" then
        table.insert(names, "fire weapon")
    end
    for _, extra in ipairs(PE_EXP_NAME_EXTRA[name] or {}) do
        table.insert(names, extra)
    end
    if slot then
        for _, swap in ipairs(PE_EXP_NAME_SWAPS) do
            if swap.slots[slot] then
                local swapped, n = string.gsub(name, "%f[%w]" .. swap.from .. "%f[%W]", swap.to)
                if n > 0 then
                    table.insert(names, swapped)
                end
            end
        end
    end
    -- "Healing Power" is mostly asked for as "healing": "lf healing weapon", "lesser healing bracers"
    local healing = string.match(name, "^(.*healing) power$")
    if healing then
        table.insert(names, healing)
    end
    for i = 1, #names do
        local withoutWeapon = string.match(names[i], "^(.+) weapon$")
        if withoutWeapon then
            table.insert(names, withoutWeapon) -- "fiery weapon" -> "fiery"
        end
    end
    return names
end

-- The "how much of what" an enchant's stats say a request can name: its first stat only ("(+55 Healing,
-- +19 Spell Dmg)" -> { "55", "healing" }; a request for "spell power neck" means the Spell Power enchant, not
-- the healing one that also gives some). Only plain stats ("+7 Agi", "+12 Fire Res"), not "+40 Fire Dmg On
-- Melee Hit".
local function PEEnchantStatValues(stats)
    local list = {}
    local inside = string.match(stats or "", "^%s*%((.*)%)%s*$")
    for part in string.gmatch(inside or "", "[^,]+") do
        local value, stat = string.match(part, "^%s*%+(%d+)%%?%s+(.-)%s*$")
        stat = stat and strtrim(PEPhraseRead(stat))
        if value and stat ~= "" and select(2, string.gsub(stat, "%S+", "")) <= 2 then
            table.insert(list, { value, stat })
        end
        break
    end
    return list
end

-- A two word stat is often asked for by its first word only: "20 nature gloves" for +20 Nature Dmg,
-- "15 fire cloak" for +15 Fire Res, "30 spell weapon" for +30 Spell Power. That word, or nil.
-- ("All Res" has none: "all" names nothing.)
local PE_EXP_STAT_SHORT_ENDS = { dmg = true, resistance = true, power = true }
local function PEStatShortWord(stat)
    local first, last = string.match(stat or "", "^(%S+) (%S+)$")
    if first and PE_EXP_STAT_SHORT_ENDS[last] and first ~= "all" and not string.find(first, "%d") then
        return first
    end
    return nil
end

-- How many enchants have each "value stat" ("10|skinning" -> 1, "7|agility" -> 3), from their first stat.
-- The short word of a two word stat counts as its own stat ("20|nature" -> 1 when no other enchant gives 20
-- of something starting with "nature": Natural Power's +20 Nature Dmg, not the cloak's +15 Nature Res).
local peStatValueCounts
local function PEStatValueUnique(value, stat)
    if not peStatValueCounts then
        peStatValueCounts = {}
        for _, info in pairs(CombinedEnchants or {}) do
            for _, part in ipairs(PEEnchantStatValues(info.stats)) do
                local k = part[1] .. "|" .. part[2]
                peStatValueCounts[k] = (peStatValueCounts[k] or 0) + 1
                local short = PEStatShortWord(part[2])
                if short then
                    k = part[1] .. "|" .. short
                    peStatValueCounts[k] = (peStatValueCounts[k] or 0) + 1
                end
            end
        end
    end
    return peStatValueCounts[value .. "|" .. stat] == 1
end

-- A phrase as the matching reads it, once (the slot and stat words go through PE_PHRASE_ALIASES too)
local function PEAddPhrase(list, seen, phrase)
    phrase = strtrim(PEPhraseRead(phrase))
    if phrase ~= "" and not seen[phrase] then
        seen[phrase] = true
        table.insert(list, phrase)
    end
end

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
    local phrases, alone, seen, seenAlone = {}, {}, {}, {}
    for _, n in ipairs(PEEnchantNameForms(PEPhraseKey(short), slot)) do
        for _, w in ipairs(slotWords) do
            -- not "weapon fiery weapon": the slot word is already in the name
            if not string.find(" " .. n .. " ", " " .. w .. " ", 1, true) then
                PEAddPhrase(phrases, seen, w .. " " .. n)
                PEAddPhrase(phrases, seen, n .. " " .. w)
            end
        end
        local lastWord = string.match(n, "(%S+)$")
        if (PE_EXP_ALONE_OK[n] or not PE_EXP_NOT_ALONE[lastWord]) and #n >= 4 then
            PEAddPhrase(alone, seenAlone, n)
        end
    end
    -- stat values: "cloak 3 agi", "3 agi cloak", "30 sp weapon"
    for _, part in ipairs(PEEnchantStatValues(info.stats)) do
        local value, stat = part[1], part[2]
        local statWords = {}
        for _, sw in ipairs(PE_EXP_STAT_WORDS[stat] or { stat }) do statWords[#statWords + 1] = sw end
        local first = string.match(stat, "^(%S+) dmg$")
        if first then
            statWords[#statWords + 1] = first .. " damage" -- "20 nature damage gloves"
        end
        for _, w in ipairs(slotWords) do
            for _, sw in ipairs(statWords) do
                PEAddPhrase(phrases, seen, w .. " " .. value .. " " .. sw)
                PEAddPhrase(phrases, seen, value .. " " .. sw .. " " .. w)
            end
        end
        -- no other enchant gives this much of this stat: the stat value alone names it ("+10 skinning", "9 agi")
        if PEStatValueUnique(value, stat) then
            for _, sw in ipairs(statWords) do
                PEAddPhrase(phrases, seen, value .. " " .. sw)
            end
        end
        -- the first word of a two word stat (15.1.6): with the item, with or without the value ("20 nature
        -- gloves", "nature gloves", "fire cloak"); alone with the value only when no other enchant gives that
        -- much of a stat starting with that word ("20 nature": not the cloak's 15 Nature Res)
        local short = PEStatShortWord(stat)
        if short then
            for _, w in ipairs(slotWords) do
                if w ~= short then
                    PEAddPhrase(phrases, seen, w .. " " .. value .. " " .. short)
                    PEAddPhrase(phrases, seen, value .. " " .. short .. " " .. w)
                    PEAddPhrase(phrases, seen, w .. " " .. short)
                    PEAddPhrase(phrases, seen, short .. " " .. w)
                end
            end
            if PEStatValueUnique(value, short) then
                PEAddPhrase(phrases, seen, value .. " " .. short)
            end
        end
    end
    return phrases, alone
end

-- The names of one enchant without its item ("superior deflection", "superior defense"), as read
function PEEnchantShortNames(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    local slot, short = string.match(info and info.name or "", "^Enchant (.-) %- (.+)$")
    if not slot then
        return {}
    end
    local list, seen = {}, {}
    for _, n in ipairs(PEEnchantNameForms(PEPhraseKey(short), slot)) do
        PEAddPhrase(list, seen, n)
    end
    return list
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
    local forms, seen = {}, {}
    for _, n in ipairs(PEEnchantNameForms(PEPhraseKey(short), slot)) do
        local words = {}
        for word in string.gmatch(n, "%S+") do
            table.insert(words, word)
        end
        for i = 2, #words do
            local tail = table.concat(words, " ", i)
            for _, w in ipairs(slotWords) do
                PEAddPhrase(forms, seen, w .. " " .. tail)
                PEAddPhrase(forms, seen, tail .. " " .. w)
            end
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

-- Bind on Pickup mats (ProEnchantersBoPItemCacheTable in Enchants_Forever.lua): a learned enchant that needs
-- one can only be done while a full set of its BoP mats is in your bags (they cannot be traded to you, and
-- the bank does not count). Without them it counts as not learned for the generated filters and triggers,
-- the Enchant Specific Triggers and Question Triggers (which answer with the "out of BoP mats" message).
local peBoPNeeds = {}
function PEEnchantBoPNeeds(key)
    if peBoPNeeds[key] then
        return peBoPNeeds[key]
    end
    local needs = {}
    local info = CombinedEnchants and CombinedEnchants[key]
    local bop = PEGetBoPItemSet and PEGetBoPItemSet() or {}
    for _, line in ipairs(info and info.materials or {}) do
        local count, id = string.match(tostring(line), "^(%d+)x .-|Hitem:(%d+)")
        local name = string.match(tostring(line), "|h%[(.-)%]|h")
        id = tonumber(id)
        if id and bop[id] then
            needs[#needs + 1] = { id = id, count = tonumber(count) or 1, name = name or tostring(id) }
        end
    end
    peBoPNeeds[key] = needs
    return needs
end

-- The BoP mats missing from your bags for one cast of this enchant (names), empty when it can be done
function PEMissingBoPMats(key)
    local missing = {}
    local getCount = (C_Item and C_Item.GetItemCount) or GetItemCount
    for _, need in ipairs(PEEnchantBoPNeeds(key)) do
        local have = getCount and tonumber(getCount(need.id, false)) or 0
        if (have or 0) < need.count then
            missing[#missing + 1] = need.name
        end
    end
    return missing
end

function PEHasBoPMats(key)
    return #PEMissingBoPMats(key) == 0
end

-- How many times the enchant can be cast with the BoP mats in your bags (nil: it needs none)
function PEBoPCastsLeft(key)
    local needs = PEEnchantBoPNeeds(key)
    if #needs == 0 then
        return nil
    end
    local getCount = (C_Item and C_Item.GetItemCount) or GetItemCount
    local casts
    for _, need in ipairs(needs) do
        local have = getCount and tonumber(getCount(need.id, false)) or 0
        local n = math.floor((have or 0) / math.max(need.count, 1))
        casts = casts and math.min(casts, n) or n
    end
    return casts
end

-- The casts-left number on the enchant buttons of these enchants (on the slot icon in the Enchants window,
-- bottom left on the trade window buttons), kept up to date with your bags
PEBoPCountTexts = setmetatable({}, { __mode = "k" }) -- font string -> enchant key

function PEShowBoPCounts()
    for text, key in pairs(PEBoPCountTexts) do
        text:SetText(tostring(PEBoPCastsLeft(key) or ""))
    end
end

-- A casts-left number for this enchant's button, or nil for an enchant without BoP mats
function PEAddBoPCount(parent, key)
    if #PEEnchantBoPNeeds(key) == 0 then
        return nil
    end
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    text:SetTextColor(1, 1, 1)
    text:SetDrawLayer("OVERLAY", 7)
    PEBoPCountTexts[text] = key
    text:SetText(tostring(PEBoPCastsLeft(key) or ""))
    return text
end

-- Learned, and its BoP mats (if any) are in your bags
function PEIsEnchantAvailable(key)
    return PEIsEnchantLearned(key) and PEHasBoPMats(key)
end

-- Read the bags again for the filters and triggers right now (they otherwise look again every 5 seconds):
-- when you start working (main window opened, Auto Invite or Work while closed turned on, a trade opened),
-- when you log in and whenever your bags change (BoP mats looted or used up). Question Triggers always read
-- the bags when they answer.
function PERefreshBoPState()
    for _, cache in ipairs({ PE_EXP_CACHE, PE_EXT_CACHE, PE_FAV_TRIGGER_CACHE }) do
        if type(cache) == "table" then
            cache.checkedAt = nil
        end
    end
    PEShowBoPCounts()
end

do
    local bopEvents = CreateFrame("Frame")
    bopEvents:RegisterEvent("BAG_UPDATE_DELAYED")
    bopEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
    bopEvents:RegisterEvent("TRADE_SHOW")
    bopEvents:SetScript("OnEvent", function()
        PERefreshBoPState()
    end)
end

-- Phrases for the enchants this character has not learned, each one checked against everything
-- the learned enchants could be called. Returns the phrases and how many enchants they cover.
-- (an enchant without its BoP mats in your bags counts as not learned here)
function PEBuildUnlearnedPhrases()
    local learned, unlearned = {}, {}
    for key in pairs(CombinedEnchants or {}) do
        if PEIsEnchantAvailable(key) then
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
    -- a name standing alone must not be part of any other enchant's name or stats either; the other tiers of
    -- the same enchant do not count ("absorption" for Absorption, Lesser and Minor Absorption: it is only used
    -- when none of them is learned, see taken above)
    local everyName, family = {}, {}
    local function familyOf(info)
        local slot, short = string.match(info.name or "", "^Enchant (.-) %- (.+)$")
        local core = " " .. PEPhraseKey(short or "") .. " "
        for _, tier in ipairs({ "minor", "lesser", "greater", "superior", "major", "mighty" }) do
            core = string.gsub(core, " " .. tier .. " ", " ")
        end
        return tostring(slot) .. "|" .. strtrim(core)
    end
    for key, info in pairs(CombinedEnchants) do
        local short = string.match(info.name or "", " %- (.+)$")
        everyName[key] = " " .. PEPhraseKey(short or "") .. " " .. PEPhraseKey(info.stats or "") .. " "
        family[key] = familyOf(info)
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
                    if otherKey ~= key and family[otherKey] ~= family[key] and string.find(text, " " .. phrase .. " ", 1, true) then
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

-- ---------------------------------------------------------------------------
-- Enchanting items (15.1.6): things Enchanting crafts that are not enchants (rods, oils, wands, staves, relics,
-- off-hands, camping items). They are never triggers or trade window buttons; with "filter enchants I haven't
-- learned" on, a request naming one whose recipe this character does not know is filtered ("lf enchanter for
-- libram of infusion" without the Libram of Infusion recipe). Named by the full name, or flipped without "of"
-- ("infusion libram"). { name, { recipe spell IDs } } (an item made by more than one recipe lists them all).
-- From the game's Enchanting recipe list (Dust to Motes left out: a conversion nobody asks an enchanter for).
-- ---------------------------------------------------------------------------
PE_CRAFTED_ITEMS = {
    { "Arcane Forge", { 1263082 } },
    { "Arcane Salvager", { 1263056 } },
    { "Enchanted Lute", { 1230643 } },
    { "Wisplight Lantern", { 1277781 } },
    { "Enchanted Leather", { 17181 } },
    { "Enchanted Thorium", { 17180 } },
    { "Runed Arcanite Rod", { 20051 } },
    { "Runed Truesilver Rod", { 13702 } },
    { "Runed Golden Rod", { 13628 } },
    { "Runed Silver Rod", { 7795 } },
    { "Runed Copper Rod", { 7421 } },
    { "Brilliant Mana Oil", { 25130 } },
    { "Brilliant Wizard Oil", { 25129 } },
    { "Wizard Oil", { 25128 } },
    { "Lesser Mana Oil", { 25127 } },
    { "Lesser Wizard Oil", { 25126 } },
    { "Minor Mana Oil", { 25125 } },
    { "Minor Wizard Oil", { 25124 } },
    { "Totem of Thunder", { 1249154 } },
    { "Idol of the Dream", { 1249128 } },
    { "Libram of Holy Alacrity", { 1249152 } },
    { "Idol of Swiftness", { 1306524 } },
    { "Idol of the Ursine Twins", { 1306525 } },
    { "Libram of Infusion", { 1306522 } },
    { "Steadfast Libram", { 1306521 } },
    { "Totem of Urgency", { 1306523 } },
    { "Libram of Invocation", { 1249006 } },
    { "Talons of Wrath", { 1248974 } },
    { "Totem of Ancestral Protection", { 1249015 } },
    { "Mystic Mushroom", { 1248752 } },
    { "Polished Driftwood Icon", { 1248755 } },
    { "Tenets of the Silver Hand", { 1248754 } },
    { "Dormant Heart of the Mountain", { 1249114 } },
    { "Frozen Heart of the Mountain", { 1249107 } },
    { "Molten Heart of the Mountain", { 1249112 } },
    { "Smoking Heart of the Mountain", { 15596 } },
    { "Dreamstaff", { 1249064 } },
    { "Radiant Staff", { 1249061 } },
    { "Glimmering Staff", { 1248703 } },
    { "Soulstaff", { 1248739 } },
    { "Brilliant Wand", { 1248650 } },
    { "Torch of Light", { 1306520 } },
    { "Greater Eternal Wand", { 1248515 } },
    { "Lesser Eternal Wand", { 1248505 } },
    { "Dreambough Wand", { 1248509 } },
    { "Twisted Nether Wand", { 1248461 } },
    { "Greater Mystic Wand", { 14810, 439134 } },
    { "Lesser Mystic Wand", { 14809 } },
    { "Greater Magic Wand", { 14807 } },
    { "Lesser Magic Wand", { 14293 } },
    { "Novice's Practice Wand", { 1245321 } },
    { "Truesilver Conduit", { 1249069 } },
    { "Twisting Essence Jar", { 1249070 } },
    { "Orb of Mystic Insight", { 1248745 } },
    { "Orb of Souls", { 1248748 } },
    { "Enchanted Stopwatch", { 1213600 } },
    { "Lodestone of Retaliation", { 1213598 } },
    { "Ruby-Encrusted Broach", { 1213603 } },
    { "Speedstone", { 1213593 } },
    { "Tear of the Dreamer", { 1213595 } },
    { "Enchanted Mushroom", { 1213635 } },
    { "Enchanted Prayer Tome", { 1213628 } },
    { "Enchanted Totem", { 1213633 } },
    { "Idol of Feline Ferocity", { 1216022 } },
    { "Idol of Sidereal Wrath", { 1216020 } },
    { "Idol of Ursin Power", { 1216024 } },
    { "Libram of Righteousness", { 1216005 } },
    { "Libram of Sanctity", { 1216010 } },
    { "Libram of the Exorcist", { 1216007 } },
    { "Totem of Flowing Magma", { 1216018 } },
    { "Totem of Pyroclastic Thunder", { 1216014 } },
    { "Totem of Thunderous Strikes", { 1216016 } },
    { "Scroll: Wrath of the Swarm", { 1213607 } },
    { "Enchanted Repellent", { 1213610 } },
    { "Magnificent Trollshine", { 471400 } },
    { "Sigil of Flowing Waters", { 463866 } },
    { "Conductive Shield Coating", { 463869 } },
    { "Sigil of Living Dreams", { 446243 } },
    { "Sigil of Innovation", { 439156 } },
    { "Scroll of Spatial Mending", { 448624 } },
    { "Blackfathom Mana Oil", { 430409 } },
}

-- Is one of this item's recipes known? (Only WoW Forever can tell: elsewhere every item counts as known,
-- so nothing is filtered.)
function PECraftedItemLearned(entry)
    if not PECanReadLearnedEnchants() then
        return true
    end
    for _, id in ipairs(entry[2] or {}) do
        if IsPlayerSpell(id) == true then
            return true
        end
    end
    return false
end

-- The ways a request names an item: "libram of infusion", "libram infusion", "infusion libram"; "idol of the
-- dream", "idol of dream", "idol dream", "dream idol". People leave out "of" and "the" ("lf ench idol
-- swiftness"), so every form is there with and without them.
function PECraftedItemPhrases(name)
    local list, seen = {}, {}
    local full = PEPhraseKey(name)
    local function add(p)
        p = strtrim((string.gsub(p or "", "%s+", " "))) -- (one value: strtrim reads a second one as the characters to trim)
        if p ~= "" and not seen[p] then
            seen[p] = true
            list[#list + 1] = p
        end
    end
    add(full)
    add((string.gsub(" " .. full .. " ", " the ", " "))) -- "idol of dream"
    add((string.gsub(string.gsub(" " .. full .. " ", " the ", " "), " of ", " "))) -- "idol dream", "idol swiftness"
    local first, rest = string.match(full, "^(%S+) of (.+)$")
    if first then
        rest = string.gsub(rest, "^the ", "")
        add(rest .. " " .. first)
    end
    return list
end

-- The phrases of the items whose recipes this character does not know (a phrase another item it does know
-- also uses is left out), and how many items that is
function PEBuildUnlearnedItemPhrases()
    local known, result, seen, covered = {}, {}, {}, 0
    for _, entry in ipairs(PE_CRAFTED_ITEMS) do
        if PECraftedItemLearned(entry) then
            for _, p in ipairs(PECraftedItemPhrases(entry[1])) do
                known[p] = true
            end
        end
    end
    for _, entry in ipairs(PE_CRAFTED_ITEMS) do
        if not PECraftedItemLearned(entry) then
            local any = false
            for _, p in ipairs(PECraftedItemPhrases(entry[1])) do
                if not known[p] and not seen[p] then
                    seen[p] = true
                    result[#result + 1] = p
                    any = true
                end
            end
            if any then
                covered = covered + 1
            end
        end
    end
    return result, covered
end

-- What is in use right now: { phrase -> "city"/"enchant"/"item" }, the longest phrase in words, and the lists
-- for the window. Rebuilt when the options, the city or the synced enchants change.
PE_EXP_CACHE = { signature = nil }

local function PEExpSignature()
    local parts = {}
    local options = ProEnchantersOptions or {}
    parts[1] = tostring(options["ExpCityFilters"] == true) .. tostring(options["ExpUnlearnedFilters"] == true)
    parts[2] = tostring(ProEnchantersCharOptions and ProEnchantersCharOptions["LastMajorCity"])
    parts[3] = tostring(UnitFactionGroup and UnitFactionGroup("player"))
    if options["ExpUnlearnedFilters"] == true then
        -- which enchants are unlearned right now (a recipe learned since, or BoP mats looted or used, changes this)
        local off = {}
        for key in pairs(CombinedEnchants or {}) do
            if not PEIsEnchantAvailable(key) then
                table.insert(off, key)
            end
        end
        table.sort(off)
        parts[4] = table.concat(off, ",")
        -- and which Enchanting items
        local items = {}
        for i, entry in ipairs(PE_CRAFTED_ITEMS) do
            if not PECraftedItemLearned(entry) then
                items[#items + 1] = i
            end
        end
        parts[5] = table.concat(items, ",")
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
    local itemList, itemsCovered = {}, 0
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
        itemList, itemsCovered = PEBuildUnlearnedItemPhrases()
        for _, phrase in ipairs(itemList) do
            lookup[phrase] = lookup[phrase] or "item"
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
    cache.itemList, cache.itemsCovered = itemList, itemsCovered
    return cache
end

-- Are two words one slip apart: a letter missing, extra or wrong, or two letters next to each other swapped?
function PEOneEditApart(a, b)
    local la, lb = #a, #b
    if math.abs(la - lb) > 1 then
        return false
    end
    local i = 1
    while i <= la and i <= lb and string.byte(a, i) == string.byte(b, i) do
        i = i + 1
    end
    if i > la and i > lb then
        return false -- the same word
    end
    if la == lb then
        if string.sub(a, i + 1) == string.sub(b, i + 1) then
            return true
        end
        return string.byte(a, i) == string.byte(b, i + 1) and string.byte(a, i + 1) == string.byte(b, i)
            and string.sub(a, i + 2) == string.sub(b, i + 2)
    elseif la > lb then
        return string.sub(a, i + 1) == string.sub(b, i)
    end
    return string.sub(b, i + 1) == string.sub(a, i)
end

-- Little words a request puts between the parts of an enchant ("stam on chest", "crusader on my weapon").
-- They are passed over when a lookup's phrases never use them (city phrases like "port to org" keep "to").
PE_PHRASE_FILLER = {
    on = true, onto = true, ["for"] = true, to = true, my = true, the = true, a = true, an = true, me = true,
    mine = true, please = true, pls = true, plz = true,
}

-- The words of each lookup, by first letter, for reading misspelled words ("crusdaer" -> "crusader").
-- Only words of 6 or more letters, so short words ("agi", "str", "boots") are never guessed at.
PE_PHRASE_VOCAB = setmetatable({}, { __mode = "k" })

local function PEPhraseVocab(lookup)
    local vocab = PE_PHRASE_VOCAB[lookup]
    if vocab then
        return vocab
    end
    vocab = { known = {}, byLetter = {} }
    local list = {}
    for phrase in pairs(lookup) do
        for word in string.gmatch(phrase, "%S+") do
            if not vocab.known[word] then
                vocab.known[word] = true
                table.insert(list, word)
            end
        end
    end
    table.sort(list)
    for _, word in ipairs(list) do
        if #word >= 6 and not string.find(word, "%d") then
            local letter = string.sub(word, 1, 1)
            vocab.byLetter[letter] = vocab.byLetter[letter] or {}
            table.insert(vocab.byLetter[letter], word)
        end
    end
    PE_PHRASE_VOCAB[lookup] = vocab
    return vocab
end

-- A word of a message as the lookup knows it: itself, or the one known word it is one slip away from
local function PEPhraseFixWord(word, vocab)
    if vocab.known[word] then
        return word
    end
    -- a word of the phrases written plural: "crusaders", "chests", "fierys"
    if #word >= 4 and string.sub(word, -1) == "s" and vocab.known[string.sub(word, 1, -2)] then
        return string.sub(word, 1, -2)
    end
    if #word < 6 or string.find(word, "%d") then
        return word
    end
    local found
    for _, known in ipairs(vocab.byLetter[string.sub(word, 1, 1)] or {}) do
        if PEOneEditApart(word, known) then
            if found then
                return word -- could be either: leave it
            end
            found = known
        end
    end
    return found or word
end

-- The words of a message as a lookup reads them: little words passed over, misspellings read as the word
local function PEPhraseWords(msg, lookup)
    local vocab = PEPhraseVocab(lookup)
    local words = {}
    for word in string.gmatch(PEPhraseRead(msg), "%S+") do
        if not (PE_PHRASE_FILLER[word] and not vocab.known[word]) then
            table.insert(words, PEPhraseFixWord(word, vocab))
        end
    end
    return words
end

-- 15.2.6: a number written after the stat ("spell power +30 on 1 hand", "stamina 9 bracers") is also read where the
-- phrases have it, before the stat: moved back one, two or three words ("30 spell power 1h"), and last without it
-- ("spell power 1h"). Returns the other readings: { words = {...}, uses = function(i, j) } where uses tells whether
-- a run of words i..j takes in the change (has the moved number, or spans where it was left out). A phrase only
-- counts from such a run, so moving a number never splits words into a new phrase ("spell 30 power 1h" is not
-- read as "power 1h"). None when no number comes right after a word.
local function PEPhraseWordReadings(words)
    local readings = {}
    local function isNumber(word)
        return word ~= nil and string.find(word, "^%d+$") ~= nil
    end
    local without, gaps = {}, {}
    for k = 1, #words do
        if k > 1 and isNumber(words[k]) and not isNumber(words[k - 1]) then
            for back = 1, 3 do
                local at = k - back
                if at < 1 or isNumber(words[at]) then
                    break
                end
                local reading = {}
                for n = 1, #words do
                    if n == at then
                        reading[#reading + 1] = words[k]
                    end
                    if n ~= k then
                        reading[#reading + 1] = words[n]
                    end
                end
                readings[#readings + 1] = { words = reading, uses = function(i, j) return i <= at and at <= j end }
            end
            gaps[#without + 1] = true -- the next word kept follows the gap
        else
            without[#without + 1] = words[k]
        end
    end
    if #readings > 0 then
        readings[#readings + 1] = { words = without, uses = function(i, j)
            for g = i + 1, j do
                if gaps[g] then
                    return true
                end
            end
            return false
        end }
    end
    return readings
end

-- The first phrase of lookup (phrase -> kind) found as whole words in msg, and its kind.
-- A word one slip away from a word of the phrases counts as that word ("crusdaer" reads as "crusader").
function PEPhraseLookupMatch(msg, lookup, maxWords)
    if not lookup or not maxWords or maxWords == 0 then
        return nil
    end
    local words = PEPhraseWords(msg, lookup)
    -- the longest phrase at the first place one starts ("30 spell power weapon" rather than "30 spell power")
    for i = 1, #words do
        for j = math.min(#words, i + maxWords - 1), i, -1 do
            local run = table.concat(words, " ", i, j)
            local kind = lookup[run]
            if kind then
                return run, kind
            end
        end
    end
    -- 15.2.6: a number after the stat: the longest phrase of the other readings
    local best, bestKind, bestLength
    for _, reading in ipairs(PEPhraseWordReadings(words)) do
        local w = reading.words
        for i = 1, #w do
            for j = math.min(#w, i + maxWords - 1), i, -1 do
                if (not bestLength or j - i + 1 > bestLength) and reading.uses(i, j) then
                    local run = table.concat(w, " ", i, j)
                    if lookup[run] then
                        best, bestKind, bestLength = run, lookup[run], j - i + 1
                    end
                end
            end
        end
    end
    return best, bestKind
end

-- Every phrase of lookup found as whole words in msg: { { phrase, kind, start, words }, ... } in the
-- order they start (and shortest first at the same start). 15.2.6: with a number after the stat, the phrases
-- the other readings add (PEPhraseWordReadings) follow.
function PEPhraseLookupAll(msg, lookup, maxWords)
    local found = {}
    if not lookup or not maxWords or maxWords == 0 then
        return found
    end
    local words = PEPhraseWords(msg, lookup)
    local seen = {}
    for i = 1, #words do
        local run
        for j = i, math.min(#words, i + maxWords - 1) do
            run = (j == i) and words[i] or (run .. " " .. words[j])
            local kind = lookup[run]
            if kind then
                seen[run] = true
                found[#found + 1] = { phrase = run, kind = kind, start = i, words = j - i + 1 }
            end
        end
    end
    for _, reading in ipairs(PEPhraseWordReadings(words)) do
        local w = reading.words
        for i = 1, #w do
            local run
            for j = i, math.min(#w, i + maxWords - 1) do
                run = (j == i) and w[i] or (run .. " " .. w[j])
                local kind = lookup[run]
                if kind and not seen[run] and reading.uses(i, j) then
                    seen[run] = true
                    found[#found + 1] = { phrase = run, kind = kind, start = i, words = j - i + 1 }
                end
            end
        end
    end
    return found
end

-- The experimental phrase found in a message (and "city"/"enchant"), or nil
function PEExperimentalFilterMatch(msg)
    local options = ProEnchantersOptions or {}
    if options["ExpCityFilters"] ~= true and options["ExpUnlearnedFilters"] ~= true then
        return nil
    end
    local cache = PEGetExperimentalFilters()
    if options["ExpCityFilters"] == true then
        msg = PECityFilterText(msg)
    end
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
        if PEIsEnchantAvailable(key) then
            table.insert(learned, key)
        else
            table.insert(unlearned, key)
        end
    end
    if #learned == 0 then
        return {}, 0
    end
    -- what a request for something you CANNOT do might contain
    local taken, takenSlots = {}, {}
    for _, key in ipairs(unlearned) do
        local phrases, alone = PEEnchantPhrases(key)
        local slot = string.match(CombinedEnchants[key].name or "", "^Enchant (.-) %- ")
        for _, phrase in ipairs(phrases) do
            PEAddWordRuns(taken, phrase)
            takenSlots[phrase] = takenSlots[phrase] or {}
            takenSlots[phrase][tostring(slot)] = true
        end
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
        local mySlot = tostring(string.match(CombinedEnchants[key].name or "", "^Enchant (.-) %- "))
        -- the shorter ways too ("int weapon", "def bracer"): only when every enchant they could mean is learned
        local loose = PEEnchantLooseForms(key)
        if skip and skip[key] then
            phrases, alone, loose = {}, {}, {}
        end
        local any = false
        for _, list in ipairs({ phrases, alone, loose }) do
            for _, phrase in ipairs(list) do
                -- a stat value ("3 intellect bracer") gives the same whatever enchant it is, so one learned
                -- enchant with it is enough (Minor and Lesser Intellect bracers are both +3), when the ones
                -- not learned are for the same item ("15 agility weapon" could be a one-hander's enchant)
                local sameValue = list == phrases and string.find(" " .. phrase .. " ", " %d+ ") ~= nil
                if sameValue then
                    for slot in pairs(takenSlots[phrase] or {}) do
                        if slot ~= mySlot then
                            sameValue = false
                        end
                    end
                    -- a run of a longer phrase of something not learned is not the same value
                    if taken[phrase] and not takenSlots[phrase] then
                        sameValue = false
                    end
                end
                if (sameValue or not taken[phrase]) and not seen[phrase] then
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
        if not PEIsEnchantAvailable(key) then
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

-- Favorites this character has learned, by name (available: also with their BoP mats in your bags)
function PEGetLearnedFavoriteKeys(available)
    local keys = {}
    local check = available and PEIsEnchantAvailable or PEIsEnchantLearned
    for key, isFavorite in pairs((ProEnchantersOptions and ProEnchantersOptions.favorites) or {}) do
        if isFavorite == true and CombinedEnchants and CombinedEnchants[key] and check(key) then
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
    local favorites = PEGetLearnedFavoriteKeys(true)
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
function PESearchLearnedEnchants(text, limit, all)
    local words = {}
    for word in string.gmatch(string.lower(text or ""), "%S+") do
        words[#words + 1] = word
    end
    local results = {}
    for key, info in pairs(CombinedEnchants or {}) do
        if info.name and (all or PEIsEnchantLearned(key)) then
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

-- ---------------------------------------------------------------------------
-- High value enchants (Settings > Trades & Enchants > Tag high value enchants): enchants worth asking more
-- for (expensive recipe or mats). Their buttons in the Enchants window and the trade window get a small gold
-- coin in the bottom right corner, and their tooltips a gold line. One list for all your characters.
-- ---------------------------------------------------------------------------
PE_HIGH_VALUE_ICON = "Interface\\MoneyFrame\\UI-GoldIcon"
PE_HIGH_VALUE_TOOLTIP = "High value enchant: consider asking more"
PEHighValueIcons = setmetatable({}, { __mode = "k" }) -- coin texture -> enchant key

function PEGetHighValueEnchants()
    if not ProEnchantersOptions then
        return {}
    end
    if type(ProEnchantersOptions.HighValueEnchants) ~= "table" then
        ProEnchantersOptions.HighValueEnchants = {}
    end
    return ProEnchantersOptions.HighValueEnchants
end

function PEIsHighValueEnchant(key)
    return key ~= nil and ProEnchantersOptions ~= nil and type(ProEnchantersOptions.HighValueEnchants) == "table"
        and ProEnchantersOptions.HighValueEnchants[key] == true
end

-- Tagged enchants that are in the enchant table, by name
function PEHighValueEnchantKeys()
    local keys = {}
    for key, on in pairs(PEGetHighValueEnchants()) do
        if on == true and CombinedEnchants and CombinedEnchants[key] then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(a, b)
        return CombinedEnchants[a].name < CombinedEnchants[b].name
    end)
    return keys
end

function PEShowHighValueIcons()
    for coin, key in pairs(PEHighValueIcons) do
        coin:SetShown(PEIsHighValueEnchant(key))
    end
end

function PESetHighValueEnchant(key, on)
    if not (key and CombinedEnchants and CombinedEnchants[key]) then
        return
    end
    PEGetHighValueEnchants()[key] = on and true or nil
    PEShowHighValueIcons()
    if ProEnchantersHighValueFrame and ProEnchantersHighValueFrame.Refresh then
        ProEnchantersHighValueFrame.Refresh()
    end
end

-- The coin on one enchant button (bottom right corner; it shows and hides with the button)
function PEAddHighValueIcon(button, key)
    local coin = button:CreateTexture(nil, "OVERLAY")
    coin:SetTexture(PE_HIGH_VALUE_ICON)
    coin:SetSize(12, 12)
    coin:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
    PEHighValueIcons[coin] = key
    coin:SetShown(PEIsHighValueEnchant(key))
    return coin
end

-- The gold line in an enchant's tooltip
function PEAddHighValueTooltipLine(key)
    if PEIsHighValueEnchant(key) then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cFFFFD100" .. PE_HIGH_VALUE_TOOLTIP .. "|r")
        return true
    end
    return false
end

-- Your Enchant Specific Trigger words read the way the generated triggers read requests, in the order you
-- wrote them: "stam boots" also finds "stamina boots", "stam boot", "stam on my boots" and "stam-boots".
-- Only plain words (letters, numbers, spaces, ' + -); words with the [ ] * # ^ $ symbols are matched as typed.
-- Returns { phrase -> { row, word } } and the longest phrase in words, worked out again when the rows change.
PE_SPECIFIC_PHRASES = { signature = nil }

function PEGetEnchantTriggerPhrases()
    local rows = PEGetEnchantTriggers and PEGetEnchantTriggers() or {}
    local parts = {}
    for i, row in ipairs(rows) do
        parts[#parts + 1] = tostring(row.enchant) .. "=" .. table.concat(row.triggers or {}, ",")
    end
    local signature = table.concat(parts, "|")
    local cache = PE_SPECIFIC_PHRASES
    if cache.signature == signature then
        return cache.lookup, cache.maxWords
    end
    local lookup, maxWords = {}, 0
    local function add(phrase, row, word)
        phrase = strtrim(phrase)
        if phrase == "" then
            return
        end
        local entry = lookup[phrase]
        -- the same words in two rows: the longer word as written
        if not entry or #word > #entry.word then
            lookup[phrase] = { row = row, word = word }
        end
        local count = select(2, string.gsub(phrase, "%S+", ""))
        if count > maxWords then
            maxWords = count
        end
    end
    for _, row in ipairs(rows) do
        for _, word in ipairs(row.triggers or {}) do
            if type(word) == "string" and word ~= "" and word ~= PE_SPECIFIC_TRIGGER_WORD
                    and not string.find(word, "[^%w%s'%+%-]") then
                local phrase = strtrim(PEPhraseRead(word))
                add(phrase, row, word)
                -- and with its words written singular ("stamina boot"), for "stam boot"
                local singular = string.gsub(" " .. phrase .. " ", "(%a%a%a+)s ", "%1 ")
                add(singular, row, word)
            end
        end
    end
    cache.signature, cache.lookup, cache.maxWords = signature, lookup, maxWords
    return lookup, maxWords
end

-- The row and word of your Enchant Specific Triggers found in msg by its words (see above), or nil.
-- learnedOnly: only rows for enchants this character has learned. The longest phrase wins.
function PEMatchEnchantTriggerPhrase(msg, learnedOnly)
    if type(msg) ~= "string" or msg == "" then
        return nil
    end
    local lookup, maxWords = PEGetEnchantTriggerPhrases()
    if maxWords == 0 then
        return nil
    end
    local best
    for _, hit in ipairs(PEPhraseLookupAll(msg, lookup, maxWords)) do
        local row = hit.kind.row
        if row.enchant and CombinedEnchants and CombinedEnchants[row.enchant]
                and (not learnedOnly or PEIsEnchantAvailable(row.enchant))
                and (not best or hit.words > best.words) then
            best = hit
        end
    end
    if best then
        return best.kind.row, best.kind.word
    end
    return nil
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
        if row.enchant and CombinedEnchants and CombinedEnchants[row.enchant] and PEIsEnchantAvailable(row.enchant) then
            for _, word in ipairs(row.triggers or {}) do
                if word ~= "" and word ~= PE_SPECIFIC_TRIGGER_WORD and (not bestWord or #word > #bestWord) then
                    if PEMsgCheck(msg, author2 or "", word) == "passed" then
                        best, bestWord = row, word
                    end
                end
            end
        end
    end
    -- not as typed: by its words ("stamina boots" for your "stam boots")
    if not best then
        best, bestWord = PEMatchEnchantTriggerPhrase(msg, true)
    end
    -- 15.2.3: not your line when the message names another enchant more fully: with your "stam bracer" for
    -- Greater Stamina, "need +9 stam bracer" or "superior stam bracer" is Superior Stamina (then the lines for
    -- your favorites, or the normal invite message)
    if best and PEQuestionIndexPick and PEQuestionMoreSpecific then
        local key, how, phrase = PEQuestionIndexPick(msg)
        if key ~= best.enchant and PEQuestionMoreSpecific(how, phrase, bestWord) then
            best, bestWord = nil, nil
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

-- A new message from someone already waiting with an Enchant Specific Trigger request: the request of the
-- newest message decides the invite whisper. Another specific enchant replaces the old one; a message without
-- one ("neck agi" with no trigger line for it) gets the Auto Invite Msg, though the enchant they asked for
-- before still goes on their work order when it opens.
function PENoteCustomerRequest(name, specific)
    if specific then
        PESetSpecificPending(name, specific)
        PEApplySpecificPending(name)
        return
    end
    local pending = PEGetSpecificPending(name)
    if pending then
        pending.noMessage = true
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
    local enchantMessage = pending and not pending.noMessage
    -- Other Services (OtherServices.lua): their service reply, after the enchant's message when there is one
    local service = PEServicesInviteMessage and PEServicesInviteMessage(name, shownName, enchantMessage)
    if enchantMessage then
        return PEFillEnchantTriggerMessage(pending.message, shownName, pending.enchant)
    end
    if service then
        return service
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

-- The "all" filter is for "recruiting all classes", "all welcome": "lf +4 all stats chest" and "all res cloak"
-- are enchant requests, so there the all is passed over (written over with spaces, so places stay the same)
PE_FILTER_ALL_WORDS = { all = true, ["[all]"] = true }
PE_FILTER_ALL_FOLLOWERS = { "stats", "stat", "resistances", "resistance", "resists", "resist", "res" }

function PEFilterSkipAllStats(text)
    for _, follower in ipairs(PE_FILTER_ALL_FOLLOWERS) do
        text = string.gsub(text, "%f[%w]all(%s+" .. follower .. "%f[%W])", "   %1")
    end
    return text
end

-- One time (15.0.1): the old default filter "all" also filtered "small", "install", "lf healling bracers"
-- and "lifestealling", so it becomes the whole word [all]; and the invite word "inv" (now whole words only)
-- gets "invite" beside it, so "invite me" still invites
function PEUpdateWordLists1501()
    if type(ProEnchantersOptions) ~= "table" or ProEnchantersOptions.WordLists1501 then
        return
    end
    ProEnchantersOptions.WordLists1501 = true
    if type(ProEnchantersOptions.filteredwords) == "table" then
        for i, word in ipairs(ProEnchantersOptions.filteredwords) do
            if type(word) == "string" and string.lower(strtrim(word)) == "all" then
                ProEnchantersOptions.filteredwords[i] = "[all]"
            end
        end
    end
    if type(ProEnchantersOptions.invwords) == "table" then
        local hasInv, hasInvite = false, false
        for _, word in ipairs(ProEnchantersOptions.invwords) do
            local w = type(word) == "string" and string.lower(strtrim(word)) or ""
            hasInv = hasInv or w == "inv"
            hasInvite = hasInvite or w == "invite"
        end
        if hasInv and not hasInvite then
            table.insert(ProEnchantersOptions.invwords, "invite")
        end
    end
end

-- ownOnly: check only your own Filtered Words (used for the city warning above)
-- collect (optional, the Breakdown window): a table that gets every filter that says no to the message, as
-- { kind = "ignored"/"word"/"proflink"/"city"/"enchant"/"item", word = ..., text = ... }, instead of stopping
-- at the first one
function PEfilterCheck(msg, author2, ownOnly, collect) -- Need to sort this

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
        if not collect then
            return finalcheck, printout
        end
        collect[#collect + 1] = { kind = "ignored", word = author2, text = printout }
    end

    -- Check for Filtered words within message - move this OUT OF the for loop and into it's own function maybe?
    -- one filter word; a word with an unfinished special character is skipped (see PEWarnBadWord)
    local function checkFilterWord(word)

        -- plain text and the [ ] * # ^ $ symbols (see PECompileWord); words with Lua pattern classes below
        if not PEIsLegacyWord(word) then
            local text = msg2
            if PE_FILTER_ALL_WORDS[string.lower(word)] then
                text = PEFilterSkipAllStats(msg2)
            end
            local at = PEWordFind(word, text, "filter")
            if at then
                local msg4 = string.sub(msg2, 1, at - 1) .. RED .. "*" .. ColorClose .. string.sub(msg2, at)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end
            return
        end

        local filteredWord = PEPlainPercent(PELowerFilterWord(word))

        if string.find(filteredWord, "%[.-%]") then

            for _, filter in ipairs(filterspatterns) do -- fix this
                local filteredWordFinal = ""
                local filtersubbed = ""
                local filter1 = ""
                local filter2 = ""
                local filter3 = ""
                filter1, filter2, filter3 = string.match(filteredWord, "(.*)%[(.-)%](.*)")

                filtersubbed = string.gsub(filter, "WORD", PEGsubText(filter2), 1)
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
                    local msg4 = string.gsub(msg2, filteredWordFinal, RED .. "*" .. ColorClose .. "%0", 1)
                    printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                    finalcheck = "filterfound"
                    return finalcheck, printout
                end
            end

        elseif string.find(filteredWord, "%", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. "%0", 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        elseif string.find(filteredWord, "^", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. "%0", 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        elseif string.find(filteredWord, "$", 1, true) then

            if string.find(msg2, filteredWord) then
                local msg4 = string.gsub(msg2, filteredWord, RED .. "*" .. ColorClose .. "%0", 1)
                printout = "filter: " .. RED .. word .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4
                finalcheck = "filterfound"
                return finalcheck, printout
            end

        else

            if string.find(msg2, filteredWord, 1, true) then
                local msg4 = string.gsub(msg2, (string.gsub(filteredWord, "[%%%(%)%.%+%-%*%?%[%]%^%$]", "%%%0")), RED .. "*" .. ColorClose .. "%0", 1)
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
            if not collect then
                return result, out
            end
            collect[#collect + 1] = { kind = "word", word = word, text = out }
        end
   end

   -- (player names used to be filter words starting with a capital letter, they are Ignored Players now)

   -- Generated filters: profession links, other cities, enchants you have not learned
   if not ownOnly then
       -- "Filter profession links": every profession link's hidden code starts with trade: ("|Htrade:..."),
       -- for any profession. Only the link code is matched, so typing "trade:" in a message is not filtered.
       if ProEnchantersOptions["ExpProfessionLinkFilter"] == true and string.find(msg2, "|htrade:", 1, true) then
           printout = "generated filter (profession link): " .. RED .. "trade:" .. ColorClose .. " found within " ..
               LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg2
           finalcheck = "filterfound"
           if not collect then
               return finalcheck, printout
           end
           collect[#collect + 1] = { kind = "proflink", word = "trade:", text = printout }
       end
       if collect then
           -- every generated phrase found, not only the first
           local options = ProEnchantersOptions or {}
           if options["ExpCityFilters"] == true or options["ExpUnlearnedFilters"] == true then
               local cache = PEGetExperimentalFilters()
               local seenPhrase = {}
               local cityText = options["ExpCityFilters"] == true and PECityFilterText(msg) or msg
               for _, hit in ipairs(PEPhraseLookupAll(cityText, cache.lookup, cache.maxWords)) do
                   if not seenPhrase[hit.phrase] then
                       seenPhrase[hit.phrase] = true
                       collect[#collect + 1] = { kind = hit.kind, word = hit.phrase }
                   end
               end
           end
           if #collect > 0 then
               finalcheck = "filterfound"
           end
           return finalcheck, printout
       end
       local phrase, kind = PEExperimentalFilterMatch(msg)
       if phrase then
           printout = "generated filter (" .. (kind == "city" and "other city" or kind == "item" and "crafted item not learned"
               or "not learned") .. "): " ..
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
    if type(word) ~= "string" or not PEIsLegacyWord(word) then
        return false -- plain words and the [ ] * # ^ $ symbols can't be unfinished
    end
    local depth, i, n = 0, 1, #word
    while i <= n do
        local c = string.sub(word, i, i)
        if c == "%" then
            i = i + 1 -- a % at the very end is plain text (PEPlainPercent)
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

-- Common ways "enchanter" is run together or mistyped, read as written right before the Trigger Words are
-- looked for: "lfench" -> "lf ench", "LFE" -> "lf enchanter", "encahnter" -> "enchanter"
PE_TRIGGER_TYPOS = {
    { "%f[%w]lfench", "lf ench" }, { "%f[%w]lfe%f[%W]", "lf enchanter" },
    { "%f[%w]encahnt", "enchant" }, { "%f[%w]echant", "enchant" }, { "%f[%w]enhcant", "enchant" },
    { "%f[%w]ecnhant", "enchant" }, { "%f[%w]enchnat", "enchant" }, { "%f[%w]encnhant", "enchant" },
    { "%f[%w]enchatn", "enchant" },
}

function PEFixTriggerTypos(text)
    if type(text) ~= "string" then
        return text
    end
    for _, fix in ipairs(PE_TRIGGER_TYPOS) do
        text = string.gsub(text, fix[1], fix[2])
    end
    return text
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

    -- plain text and the [ ] * # ^ $ symbols (see PECompileWord); words with Lua pattern classes further down.
    -- A + is left out of both the word and the message, so "+7 agi" and "7 agi" are the same request.
    if not PEIsLegacyWord(tword) then
        local msgT = PEFixTriggerTypos(string.gsub(string.lower(PEStripChatLinks(msg)), "%+", ""))
        local wordT = string.gsub(tword, "%%?%+", "")
        if wordT == "" then
            return "notrigger", "", "", false
        end
        local at = PEWordFind(wordT, msgT, "trigger")
        if at then
            local msg4 = string.sub(msgT, 1, at - 1) .. GREEN .. "*" .. ColorClose .. string.sub(msgT, at)
            return "passed", "All checks passed, proceeding with invites/messages",
                "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. tostring(author2) .. ColorClose .. ": " .. msg4, true
        end
        -- in the message, but inside a word ("ench" in "trench")
        local inside = PEWordFind(wordT, msgT, "filter")
        if inside then
            local msg4 = string.sub(msgT, 1, inside - 1) .. RED .. "*" .. ColorClose .. string.sub(msgT, inside)
            local printout = tword .. " is contained within a word: " .. msg4
            if ProEnchantersOptions["DebugLevel"] == 3 then
                print(printout)
            end
            return "inword", printout, "", false
        end
        return "notrigger", "", "", false
    end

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

    tword = PEPlainPercent(tword)
    local filteredWord = tword

    if string.find(filteredWord, "%[.*%]") then
        for _, filter in ipairs(filterspatterns) do -- fix this
            local filteredWordFinal = ""
            local filtersubbed = ""
            local filter1 = ""
            local filter2 = ""
            local filter3 = ""
            filter1, filter2, filter3 = string.match(filteredWord, "(.*)%[(.*)%](.*)")

            filtersubbed = string.gsub(filter, "WORD", PEGsubText(filter2), 1)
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
            local msg4 = string.gsub(msg2, filteredWordFinal, GREEN .. "*" .. ColorClose .. "%0", 1)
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
                local msg4 = string.gsub(msg2, filteredWordFinal, RED .. "*" .. ColorClose .. "%0", 1)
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
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. "%0", 1)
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
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. "%0", 1)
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
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. "%0", 1)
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
            local msg4 = string.gsub(msg2, tword, GREEN .. "*" .. ColorClose .. "%0", 1)
            --print("found: " .. msg4)
            tfound = "trigger: " .. GREEN .. tword .. ColorClose .. " found within " .. LIGHTBLUE .. author2 .. ColorClose .. ": " .. msg4

            -- Check if Trigger Word within Message is contained within a word or not
            if startPos then
                if startPos == 1 or string.sub(msg3, startPos - 1, startPos - 1) == " " then
                    check2 = true
                    printout = tword .. " does not have any leading characters, returning check2 as true"
                    --print(tword .. " not within word")
                else
                    local msg4 = string.gsub(msg2, tword, RED .. "*" .. ColorClose .. "%0", 1)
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
    -- 15.2.7: Ignored Players (and Global Ignore List when used) are never invited or shown in a pop up, whichever
    -- way their request came in (Trade, a LayerCake relay after its reachability check, Other Services), and even
    -- when they were added to the list while their request was waiting
    if PEIsIgnoredPlayer(author2 or author3) then
        if ProEnchantersOptions["DebugLevel"] == 88 or ProEnchantersOptions["DebugLevel"] == 99 then
            print(tostring(author2 or author3) .. " is on the Ignored Players list, no invite or pop up")
        end
        return
    end
    if not (ProEnchantersCharOptions["WorkWhileClosed"] == true
        or (author3 and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible())) then
        return
    end
    -- An Enchant Specific Trigger: their own message goes out with the invite, and the enchant goes on
    -- their work order (right away when one is already open)
    if ProEnchantersCharOptions["AutoInvite"] == true then
        -- invited from chat a moment ago and not in your group yet: only the message is logged
        local delayLeft = PEAutoInviteDelayLeft(author2)
        if delayLeft then
            PELogMsg(author3, msg, msgtype)
            if ProEnchantersOptions["DebugLevel"] == 88 then
                print(tostring(author2) .. " was invited from chat " .. math.floor(PEDelayMinutes("RecentInvitesMinutes") * 60 - delayLeft)
                    .. " seconds ago, not inviting again for " .. math.ceil(delayLeft) .. " seconds")
            end
            return
        end
        PEMarkAutoInvited(author2)
    end
    local specific = PEMatchEnchantTrigger(msg, author2)
    if ProEnchantersCharOptions["AutoInvite"] == true then
        PENoteCustomerRequest(author2, specific) -- this message's request decides the invite whisper
        --AddonInvite = true
        InviteUnitPEAddon(author2, msgtype, true)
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
function ProEnchants_GetReagentList(SpellID, reqQuantity, forDisplay)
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
            local stored = material -- the link written in the enchant list, for its name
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
                -- the game has not loaded the item yet: its name from the enchant list instead of "Unknown"
                -- (the game then loads it, so the next time it is a link)
                material = stored and stored:match("%[(.-)%]") or "Unknown"
                if C_Item.RequestLoadItemDataByID and tonumber(itemId) then
                    pcall(C_Item.RequestLoadItemDataByID, tonumber(itemId))
                end
            end
            -- a name without a link is not changed by the plain text settings when it is sent (they work on
            -- links), so the lowercase setting is applied to it here (15.2.3)
            if not forDisplay and not string.find(material, "|H", 1, true) then
                material = PEPlainMatName(material)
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

-- The item IDs of an enchant's materials
function PEEnchantReagentIDs(key)
    local ids = {}
    local info = CombinedEnchants and CombinedEnchants[key]
    for _, matsReq in ipairs(info and info.materials or {}) do
        local id = tonumber(string.match(matsReq, "item:(%d+)"))
        if id then
            ids[#ids + 1] = id
        end
    end
    return ids
end

-- Has the game loaded this item (so its link and name can be shown)?
function PEItemLoaded(id)
    if C_Item.IsItemDataCachedByID then
        local ok, cached = pcall(C_Item.IsItemDataCachedByID, id)
        if ok and cached then
            return true
        end
    end
    return select(2, C_Item.GetItemInfo(id)) ~= nil
end

local function PERequestItem(id)
    if C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, id)
    else
        C_Item.GetItemInfo(id)
    end
end

-- Asks the game for every enchanting material it has not loaded yet, so mats lists show links (after a fresh
-- start the game knows none of them until they are asked for)
function PEPreloadEnchantReagents()
    local asked = {}
    for key in pairs(CombinedEnchants or {}) do
        for _, id in ipairs(PEEnchantReagentIDs(key)) do
            if not asked[id] then
                asked[id] = true
                if not PEItemLoaded(id) then
                    PERequestItem(id)
                end
            end
        end
    end
end

-- callback() once the game has loaded every material of the enchant, or after timeout seconds (default 2)
-- at the most; right away when they are loaded already
function PEWhenReagentsReady(key, callback, timeout)
    local ids = PEEnchantReagentIDs(key)
    local missing = false
    for _, id in ipairs(ids) do
        if not PEItemLoaded(id) then
            missing = true
            PERequestItem(id)
        end
    end
    if not missing then
        callback()
        return
    end
    timeout = timeout or 2
    local waited = 0
    local function check()
        waited = waited + 0.25
        local ready = true
        for _, id in ipairs(ids) do
            if not PEItemLoaded(id) then
                ready = false
                break
            end
        end
        if ready or waited >= timeout then
            callback()
        else
            C_Timer.After(0.25, check)
        end
    end
    C_Timer.After(0.25, check)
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
                -- a mat the game has not loaded yet is a name, not a link (15.2.3: this was an error)
                local material = (itemId and select(2, C_Item.GetItemInfo(itemId))) or material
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
                    if ProEnchantersOptions["PlainEnchants"] == true and ProEnchantersOptions["PlainShortEnchants"] == true then
                        enchNameShort = enchName -- 15.2.3: the link's name is shortened when it is sent
                    end
                    local enchDisplay = (PEGetEnchantLink and PEGetEnchantLink(enchantID, enchNameShort)) or enchNameShort
                    table.insert(AllEnchReq, count .. "x " .. enchDisplay .. (enchStats or ""))
                end
                return AllEnchReq
            end
            local currentString = ""
            for enchantID, count in pairs(enchantCounts) do
                local enchName, enchStats = GetEnchantName(enchantID)
                local enchNameShort = stringshorten(enchName)
                if ProEnchantersOptions["PlainEnchants"] == true and ProEnchantersOptions["PlainShortEnchants"] == true then
                    enchNameShort = enchName -- 15.2.3: "1x Spellblasting" rather than "1x 2H"
                end
                local enchComplete = PEPlainEnchantName(enchNameShort) .. enchStats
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

-- Does a whisper ask for an invite with this invite word? The word has to be a whole word of the message:
-- nothing but the start, a space or punctuation in front of it, and nothing but the end, a space or
-- punctuation after it. A word written plain never matches after a "!" (that is a command, add "!inv" for it).
--   "inv":    "inv", "inv pls", "can i get an inv?", "(inv)" yes;  "invite", "invited", "inventory", "!inv" no
--   "invite": "invite me", "invite?" yes;  "invited you", "invites" no
--   "!inv":   "!inv", "please !inv" yes;  "inv me", "!invite", "!!inv" no
-- Plain text comparison (no Lua patterns), not case sensitive.
function PEInviteWordMatches(msg, word)
    if type(msg) ~= "string" or type(word) ~= "string" or word == "" then
        return false
    end
    msg, word = string.lower(msg), string.lower(strtrim(word))
    if word == "" then
        return false
    end
    local wordStartsPlain = string.find(word, "^[%w]") ~= nil
    local from = 1
    while true do
        local at = string.find(msg, word, from, true)
        if not at then
            return false
        end
        local before = at > 1 and string.sub(msg, at - 1, at - 1) or ""
        local after = string.sub(msg, at + #word, at + #word)
        local startOk
        if before == "" or string.find(before, "%s") then
            startOk = true
        elseif wordStartsPlain then
            startOk = string.find(before, "%p") ~= nil and before ~= "!"
        else
            startOk = false
        end
        local endOk = after == "" or not string.find(after, "[%w]")
        if startOk and endOk then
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

-- 15.2.6: a mat's item ID from what the reagent list gives: a link, or (when the game has not loaded the item yet,
-- right after a reload) its name, looked up in the enchant list. nil when it cannot be found.
local PE_MAT_ID_BY_NAME, PE_MAT_LINK_BY_ID
local function matsFromList()
    if not PE_MAT_ID_BY_NAME then
        PE_MAT_ID_BY_NAME, PE_MAT_LINK_BY_ID = {}, {}
        for _, info in pairs(CombinedEnchants or {}) do
            for _, req in ipairs(info.materials or {}) do
                local link = tostring(req):match("^%d+x (.+)$") or tostring(req)
                local itemID, name = link:match("item:(%d+).-|h%[(.-)%]|h")
                if itemID and name then
                    PE_MAT_ID_BY_NAME[string.lower(name)] = tonumber(itemID)
                    PE_MAT_LINK_BY_ID[tonumber(itemID)] = link
                end
            end
        end
    end
end

-- A mat's link as the game has it, or (not loaded yet) the link written in the enchant list, or its ID as text
function PEMatLink(itemID)
    local id = tonumber(itemID)
    local link = id and select(2, C_Item.GetItemInfo(id))
    if link then
        return link
    end
    matsFromList()
    if id then
        PEMatsNotLoadedYet(id)
    end
    return id and PE_MAT_LINK_BY_ID[id] or tostring(itemID)
end

function PEMatItemID(material)
    if type(material) == "number" then
        return material
    end
    local text = tostring(material or "")
    local id = tonumber(text:match("item:(%d+)") or text:match(":(%d+):"))
    if id then
        return id
    end
    matsFromList()
    local name = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%[", ""):gsub("%]$", "")
    return PE_MAT_ID_BY_NAME[string.lower(strtrim(name))]
end

-- The panel drawn again a moment later when a mat's name was not loaded yet (after a reload), up to 5 times
PE_MATS_LOAD_RETRY = { pending = false, tries = 0 }
function PEMatsNotLoadedYet(itemID)
    if itemID and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
    local retry = PE_MATS_LOAD_RETRY
    local now = GetTime and GetTime() or 0
    if now - (retry.last or 0) > 30 then
        retry.tries = 0 -- a new time it is needed
    end
    retry.last = now
    if retry.pending or retry.tries >= 5 or not (C_Timer and C_Timer.After) then
        return
    end
    retry.pending = true
    retry.tries = retry.tries + 1
    C_Timer.After(1, function()
        retry.pending = false
        if PERefreshTradePrice then
            PERefreshTradePrice()
        end
    end)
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
                    -- (15.2.6: an item the game has not loaded yet keeps its key instead of an error)
                    local itemId = PEMatItemID(material)
                    local itemName = itemId and PEMatLink(itemId) or tostring(material)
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
                local materials = ProEnchants_GetReagentList(enchantID, count, true) -- the trade window: names as the game has them
                -- Split materials string into individual materials and sum up
                for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    totalMaterials[material] = (totalMaterials[material] or 0) + quantity
                end
            end

            -- Convert the totalMaterials table back into a string and add to matsNeeded table
            for material, quantity in pairs(totalMaterials) do
                -- 15.2.6: right after a reload a mat can be a name, not a link: found by its name, and the panel
                -- drawn again once the game has loaded it (this was an error)
                local itemId = PEMatItemID(material)
                local itemName = itemId and PEMatLink(itemId) or material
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

    -- One item per line (setting): "Mats Missing for [Enchant] (+stats):" then one "- 2x [Mat] (1 received / 3 total)" line each
    if ProEnchantersOptions and ProEnchantersOptions["OneItemPerLine"] == true and PESendAnnounceList then
        local items = {}
        for materialName, quantity in pairs(missingMats) do
            local itemId = tostring(materialName):match(":(%d+):")
            local material = materialName
            if itemId then
                local _, itemLink = C_Item.GetItemInfo(tonumber(itemId))
                material = itemLink or C_Item.GetItemNameByID(tonumber(itemId)) or materialName
            end
            material = PEPlainMatName(tostring(material))
            local totalQty = (tonumber(quantity.q) or 0) + (tonumber(quantity.r) or 0)
            table.insert(items, quantity.q .. "x " .. tostring(material) .. " (" .. quantity.r .. " received / " .. totalQty .. " total)")
        end
        if #items == 0 then
            return
        end
        if customerName then
            local enchLink = PEPlainEnchantName((PEGetEnchantLink and PEGetEnchantLink(enchantID, enchantName)) or enchantName)
            local enchStats = (CombinedEnchants and CombinedEnchants[enchantID] and CombinedEnchants[enchantID].stats) or ""
            PESendAnnounceList(customerName, "Mats Missing for " .. enchLink .. enchStats .. ":", items)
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
        material = PEPlainMatName(tostring(material))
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
                    local msgReq = "Mats Missing for " .. PEPlainEnchantName(enchantName) .. ": " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mats Missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        elseif CheckIfPartyMember(customerName) == true then
            local capPlayerName = CapFirstLetter(customerName)
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats Missing for " .. PEPlainEnchantName(enchantName) .. ": " .. matsString
                    SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mats Missing: " .. matsString
                    SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        elseif customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats Missing for " .. PEPlainEnchantName(enchantName) .. ": " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mats Missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        else
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats Missing for " .. PEPlainEnchantName(enchantName) .. ": " .. matsString
                    SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mats Missing: " .. matsString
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
                    local itemId = PEMatItemID(material) -- (15.2.6: a number key, or a name, too)
                    if itemId then
                        matsRemaining[tostring(itemId)] = quantity
                    end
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
                -- (15.2.6: a mat the game has not loaded yet is a name: found by its name)
                local itemId = PEMatItemID(material)
                matsNeeded[itemId and tostring(itemId) or material] = quantity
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
            local material = PEMatLink(PEMatItemID(itemId) or itemId) -- (15.2.6: not loaded yet: the list's link)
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
                    { header = "Mats still missing:", items = items },
                })
            else
                PESendAnnounceList(customerName, "Mats still missing:", items)
            end
        else
            print("No Customer Name found")
        end
        return
    end

    -- Convert table into line for sending

    for itemId, quantity in pairs(missingMats) do
        --local itemId = material:match(":(%d+):")
        local material = PEMatLink(PEMatItemID(itemId) or itemId) -- (15.2.6: was an error when not loaded yet)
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
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        elseif CheckIfPartyMember(customerName) == true then
            local capPlayerName = CapFirstLetter(customerName)
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage(capPlayerName .. " " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage(capPlayerName .. " cont'd " .. msgReq, IsInRaid() and "RAID" or "PARTY")
                end
            end
        elseif customerName and customerName ~= "" then
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage(msgReq, "WHISPER", nil, customerName)
                elseif i > 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage("Cont'd " .. msgReq, "WHISPER", nil, customerName)
                end
            end
        else
            for i, matsString in ipairs(AllMatsMissing) do
                if i == 1 then
                    local msgReq = "Mats still missing: " .. matsString
                    SendChatMessage(msgReq, IsInRaid() and "RAID" or "PARTY")
                elseif i > 1 then
                    local msgReq = "Mats still missing: " .. matsString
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
                    local itemId = PEMatItemID(material) -- (15.2.6: a number key, or a name, too)
                    if itemId then
                        matsRemaining[tostring(itemId)] = quantity
                    end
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

-- quiet: no chat lines (the one-time run after an update); /pe cacheitems still says what it does
function PETestItemCacheTimed(quiet)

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

    if count > 0 and not quiet then
        print(count .. " items attempting to cache, please wait 30 seconds for caching to complete (when all items are cached this message should no longer display on addon load)")
        local myTimer2 = C_Timer.NewTicker(30, function(self) print("Caching should be complete") end, 1)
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

-- 15.2.5: how many enchant buttons the trade window shows (requested and other ones together), Settings >
-- Trades & Enchants > "Enchant buttons shown". While searching at least PE_TRADE_SEARCH_MIN_BUTTONS, so a search
-- like "stamina" with a chest in the trade shows every chest stamina enchant.
PE_TRADE_BUTTON_LIMIT_DEFAULT, PE_TRADE_BUTTON_LIMIT_MIN, PE_TRADE_BUTTON_LIMIT_MAX = 8, 3, 15
PE_TRADE_SEARCH_MIN_BUTTONS = 8

function PETradeButtonLimit()
    local limit = tonumber(ProEnchantersOptions and ProEnchantersOptions["TradeButtonLimit"])
    if not limit then
        return PE_TRADE_BUTTON_LIMIT_DEFAULT
    end
    return math.max(PE_TRADE_BUTTON_LIMIT_MIN, math.min(PE_TRADE_BUTTON_LIMIT_MAX, math.floor(limit)))
end

-- 15.2.5: the trade window's enchant button options (Settings > Trades & Enchants), all off by default
function PETradeOption(name)
    return ProEnchantersOptions ~= nil and ProEnchantersOptions[name] == true
end

-- Compact buttons: "2H - Lesser Spirit" over the stats
PE_TRADE_SLOT_SHORT = {
    ["2H Weapon"] = "2H", ["Weapon"] = "WPN", ["Off-Hand"] = "OH", ["Chest"] = "CHST", ["Bracer"] = "BRCR",
    ["Boots"] = "BOOT", ["Gloves"] = "GLV", ["Cloak"] = "CLK", ["Shield"] = "SHLD", ["Necklace"] = "NECK",
}
PE_TRADE_BUTTON_FULL = { width = 145, height = 45 }
PE_TRADE_BUTTON_COMPACT = { height = 30, minWidth = 90, maxWidth = 170, padding = 12 }
PE_TRADE_BUTTON_GAP = 5

-- (noSlot: without the slot, when every button shown is for the same item: "Lesser Spirit")
function PETradeCompactText(key, noSlot)
    local info = CombinedEnchants and CombinedEnchants[key]
    if not info then
        return ""
    end
    local slot, short = string.match(info.name or "", "^Enchant (.-) %- (.+)$")
    local stats = string.gsub(tostring(info.stats or ""), "[%(%)%+]", "")
    stats = strtrim(stats)
    local first = tostring(info.name)
    if short then
        first = noSlot and short or ((PE_TRADE_SLOT_SHORT[slot] or slot) .. " - " .. short)
    end
    return stats ~= "" and (first .. "\n" .. stats) or first
end

-- Are all these enchants for the same item slot?
local function oneSlot(keys)
    local slot
    for _, key in ipairs(keys) do
        local s = string.match(CombinedEnchants[key] and CombinedEnchants[key].name or "", "^Enchant (.-) %- ")
        if slot and s ~= slot then
            return false
        end
        slot = s
    end
    return slot ~= nil
end

-- The enchant buttons and the convert buttons go on the right of the trade window, or on its left
-- (Settings: "Show the trade window enchant buttons on the left side")
function PEApplyTradeWindowSide()
    local frame = _G["ProEnchantersTradeWindowFrame"]
    if not frame or not TradeFrame or (InCombatLockdown and InCombatLockdown()) then
        return
    end
    frame:ClearAllPoints()
    if PETradeOption("TradeButtonsLeft") then
        frame:SetPoint("BOTTOMRIGHT", TradeFrame, "BOTTOMLEFT", 0, 0)
    else
        frame:SetPoint("BOTTOMLEFT", TradeFrame, "BOTTOMRIGHT", 0, 0)
    end
end

-- One enchant button (and its background) at a height, on the side next to the trade window
local function placeTradeButton(frame, b, width, height, y, compact, left)
    local fs = b.button:GetFontString()
    b.button:SetText(compact and (b.button.layoutText or b.button.compactText) or b.button.fullText)
    b.button:SetSize(width, height)
    b.bg:SetSize(width, height)
    if fs then
        -- centred, compact too (15.2.6): clear of the casts-left number bottom left and the coin bottom right,
        -- which compactWidth leaves room for on both sides
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", b.button, "CENTER", 0, 0)
        fs:SetJustifyH("CENTER")
    end
    local point = left and "BOTTOMRIGHT" or "BOTTOMLEFT"
    local x = left and -3 or 3
    b.bg:ClearAllPoints()
    b.bg:SetPoint(point, frame, point, x, y)
    b.button:ClearAllPoints()
    b.button:SetPoint(point, frame, point, x, y)
end

-- How wide the compact buttons are: the longest text of the ones shown, plus room for the corner icons. The text
-- is centred, so a button with the casts-left number (bottom left, BoP mat enchants) or the high value coin
-- (bottom right) gets that room on both sides: "20 Holy Power" is not drawn under a "0" (15.2.6).
PE_TRADE_COMPACT_COIN_ROOM = 18
local function compactWidth(frame, keys)
    local width = 0
    local c = PE_TRADE_BUTTON_COMPACT
    for _, key in ipairs(keys) do
        local b = frame.tradeButtons[key]
        local fs = b and b.button:GetFontString()
        if fs then
            b.button:SetText(b.button.layoutText or b.button.compactText)
            local side = c.padding
            local count = b.button.bopCount
            if count and count:IsShown() and (count:GetText() or "") ~= "" then
                side = math.max(side, (tonumber(count:GetStringWidth()) or 0) + 8)
            end
            local coin = b.button.highValueIcon
            if coin and coin:IsShown() then
                side = math.max(side, PE_TRADE_COMPACT_COIN_ROOM)
            end
            width = math.max(width, (tonumber(fs:GetStringWidth()) or 0) + 2 * side)
        end
    end
    return math.max(c.minWidth, math.min(c.maxWidth, math.ceil(width)))
end

-- What the trade window search box looks through for an enchant: its name and stats, and (15.2.6) the short
-- slot of the compact buttons ("chst", "brcr", "wpn") and "1h" for the one-handed weapon enchants
function PETradeSearchText(key, name, stats)
    local text = string.lower(tostring(name or "") .. tostring(stats or ""))
    local slot = string.match(CombinedEnchants and CombinedEnchants[key] and CombinedEnchants[key].name or tostring(name or ""), "^Enchant (.-) %- ")
    local short = slot and PE_TRADE_SLOT_SHORT[slot]
    if short then
        text = text .. " " .. string.lower(short)
    end
    if slot == "Weapon" then
        text = text .. " 1h"
    end
    return text
end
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
    ['INVTYPE_2HWEAPON'] = "2H Weapon", -- takes both the 2H Weapon and the Weapon enchants (see PETradeSlotFits)
    ['INVTYPE_WEAPONMAINHAND'] = "Weapon",
    ['INVTYPE_WEAPONOFFHAND'] = "Weapon",
    ['INVTYPE_HOLDABLE'] = "Off-Hand",
    -- WoW Forever adds necklace enchants (Enchants_Forever.lua); harmless on
    -- Classic, which has no enchant with this slot
    ['INVTYPE_NECK'] = "Necklace"
}

-- Can an enchant go on the customer's item? A two-handed weapon takes the 2H Weapon enchants and the Weapon
-- ones; a one-handed (or off-hand) weapon only the Weapon ones. Before 15.1.6 any weapon read as "Weapon",
-- which also matched "Enchant 2H Weapon - ...", so a one-hander was offered the 2H enchants.
function PETradeSlotFits(enchantName, slotType)
    if slotType == nil then
        return true
    end
    local slot = string.match(enchantName or "", "^Enchant (.-) %- ")
    if slotType == "2H Weapon" then
        return slot == "2H Weapon" or slot == "Weapon"
    end
    return slot == slotType
end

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

    local compact = PETradeOption("TradeButtonsCompact")
    local left = PETradeOption("TradeButtonsLeft")
    local search = string.lower(strtrim(frame.searchBox:GetText() or ""))
    -- the button cap: your setting, at least PE_TRADE_SEARCH_MIN_BUTTONS while searching
    local limit = PETradeButtonLimit()
    if search ~= "" then
        limit = math.max(limit, PE_TRADE_SEARCH_MIN_BUTTONS)
    end

    -- Which buttons show, bottom to top
    local below, above = {}, {}
    -- 1 and 2: what the customer asked for. Ready ones first (lowest), missing mats above them.
    for pass = 1, 2 do
        for _, key in ipairs(state.requestedKeys) do
            if (state.ready[key] == true) == (pass == 1) and frame.tradeButtons[key] and #below < limit then
                below[#below + 1] = key
            end
        end
    end
    -- 4 to 7: all other enchants that match the search (without a search, the inactive ones only when
    -- "Hide inactive suggested enchant buttons unless searched for" is off)
    local hideInactive = search == "" and PETradeOption("TradeHideInactive")
    local favorites = ProEnchantersOptions.favorites or {}
    local groups = {
        { fav = true, ready = true },
        { fav = false, ready = true },
        { fav = true, ready = false },
        { fav = false, ready = false },
    }
    for _, group in ipairs(groups) do
        if not (hideInactive and not group.ready) then
            for _, key in ipairs(state.otherKeys) do
                if (favorites[key] == true) == group.fav and (state.ready[key] == true) == group.ready then
                    local b = frame.tradeButtons[key]
                    if b and (search == "" or string.find(b.button.searchText, search, 1, true))
                        and #below + #above < limit then
                        above[#above + 1] = key
                    end
                end
            end
        end
    end

    -- Sizes: compact buttons are two lines and as wide as the longest one shown
    local height = compact and PE_TRADE_BUTTON_COMPACT.height or PE_TRADE_BUTTON_FULL.height
    local width = PE_TRADE_BUTTON_FULL.width
    if compact then
        local shown = {}
        for _, key in ipairs(below) do shown[#shown + 1] = key end
        for _, key in ipairs(above) do shown[#shown + 1] = key end
        -- the slot ("BRCR - ") only when the buttons are for more than one item (no item in the trade yet,
        -- or a 2H weapon: 2H and weapon enchants)
        local noSlot = oneSlot(shown)
        for _, key in ipairs(shown) do
            frame.tradeButtons[key].button.layoutText = PETradeCompactText(key, noSlot)
        end
        width = compactWidth(frame, shown)
    end
    local step = height + PE_TRADE_BUTTON_GAP
    local y = 0
    local function place(key)
        local b = frame.tradeButtons[key]
        b.button.setState(state.ready[key] == true, state.reason[key])
        placeTradeButton(frame, b, width, height, y, compact, left)
        b.bg:Show()
        b.button:Show()
        y = y + step
    end
    for _, key in ipairs(below) do
        place(key)
    end

    -- 3: the search box (wide enough for its hint)
    local searchWidth = math.max(width, 120)
    local point = left and "BOTTOMRIGHT" or "BOTTOMLEFT"
    local x = left and -3 or 3
    frame.searchBg:SetSize(searchWidth, 20)
    frame.searchBox:SetSize(searchWidth - 8, 18)
    frame.searchBg:ClearAllPoints()
    frame.searchBg:SetPoint(point, frame, point, x, y)
    frame.searchBox:ClearAllPoints()
    frame.searchBox:SetPoint(point, frame, point, left and (x - 4) or (x + 4), y + 1)
    frame.searchBg:Show()
    frame.searchBox:Show()
    y = y + 25

    for _, key in ipairs(above) do
        place(key)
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
        return PETradeSlotFits(CombinedEnchants[key].name, slotType)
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

    -- Convert buttons (below the window), same as before. 15.2.5: on the side the enchant buttons are on,
    -- and not at all with "Disable convert buttons".
    local matsConvertable = ProEnchantersGetConvertableMats(customerName) or {}
    local enchxOffset = PETradeOption("TradeButtonsLeft") and -15 or 15
    local convertyOffset = -30
    for i, id in ipairs(PEConvertablesId) do
        local name = PEConvertablesName[i]
        frame.namedButtons[name .. "bg"]:Hide()
        frame.namedButtons[name .. "button"]:Hide()
    end
    if IsInInstance() ~= true and not PETradeOption("TradeHideConvert") then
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
    if not frame then
        return
    end
    -- 15.2.5: the bottom bar's buttons (Advanced trade window) follow what there is to return or to ask for
    if PETradeBarLayout then
        PETradeBarLayout(frame)
    end
    -- 15.2.5: Advanced trade window, Work Order view: the customer's work order instead of the mats
    if PETradePanelView() == "order" then
        frame.tradewindowEditBox:SetText(PETradeWorkOrderText(customerName))
        return
    end
    -- 15.2.5: the price of the enchant waiting on their item first, in red until the gold in the trade covers it
    local priceLine = PETradePriceLine(customerName)
    local matsDiff = {}
    local currentTradeTarget = PEGetUnitName("NPC")
    -- While the trade window closes the trade partner is no longer the "NPC" unit: use the name passed in
    -- (this used to call ProEnchantersGetMatsDiff(nil), a Lua error on every trade that went through)
    if type(currentTradeTarget) ~= "string" or currentTradeTarget == "" then
        currentTradeTarget = customerName
    end

    matsDiff = ProEnchantersGetMatsDiff(currentTradeTarget)
    local first = priceLine and (priceLine .. "\n") or ""
    if type(matsDiff) ~= "table" then
        frame.tradewindowEditBox:SetText(first .. "No information found to display")
        return
    end
    if next(matsDiff) == nil then
        frame.tradewindowEditBox:SetText(first .. "No information found to display")
        return
    end

    for _, line in ipairs(matsDiff) do
        tradewindowline = tradewindowline .. line .. "\n"
    end
    frame.tradewindowEditBox:SetText(first .. tradewindowline)
end

-- ---------------------------------------------------------------------------
-- 15.2.5: Advanced trade window (Settings > Trades & Enchants), and the enchant's price under the trade window
-- ---------------------------------------------------------------------------
PE_TRADE_PRICE_RED = "|cFFFF3030"
PE_TRADE_PRICE_GREEN = "|cFF30FF30"

-- Which view the panel under the trade window shows: "mats" or "order" (kept between trades; Advanced only)
function PETradePanelView()
    if PETradeOption("TradeAdvanced") and ProEnchantersOptions["TradePanelView"] == "order" then
        return "order"
    end
    return "mats"
end

-- The person in the trade window, lower case (or nil)
function PETradeCustomer()
    local name = PEGetUnitName and PEGetUnitName("NPC")
    if type(name) ~= "string" or name == "" then
        name = PEtradeWho
    end
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return string.lower(name)
end

-- A price as typed in Question Triggers ("5g", "1g50s", "50s", "2 gold", "3") in copper, or nil
function PEPriceToCopper(text)
    if type(text) ~= "string" then
        return nil
    end
    local t = string.lower(text)
    t = string.gsub(t, "gold", "g")
    t = string.gsub(t, "silver", "s")
    t = string.gsub(t, "copper", "c")
    t = string.gsub(t, "%s+", "")
    local g = tonumber(string.match(t, "([%d%.]+)g"))
    local sv = tonumber(string.match(t, "(%d+)s"))
    local c = tonumber(string.match(t, "(%d+)c"))
    if not g and not sv and not c then
        g = tonumber(string.match(t, "^([%d%.]+)$"))
    end
    if not g and not sv and not c then
        return nil
    end
    return math.floor((g or 0) * 10000 + (sv or 0) * 100 + (c or 0) + 0.5)
end

-- The enchant waiting on the item in the trade's "Will not be traded" slot, or nil
function PETradePendingEnchant()
    if type(GetTradeTargetItemInfo) ~= "function" then
        return nil
    end
    local enchant = select(6, GetTradeTargetItemInfo(7))
    if type(enchant) ~= "string" or enchant == "" then
        return nil
    end
    for key, info in pairs(CombinedEnchants or {}) do
        if info.name == enchant or (ProEnchantersTables and ProEnchantersTables.Locales
            and ProEnchantersTables.Locales[key] == enchant) then
            return key, enchant
        end
    end
    return nil
end

-- Question Triggers' price of an enchant ("5g"), "" when none is set, false when it is free (Charge for? off)
local function priceOf(key)
    if type(PEQuestionCostFor) ~= "function" then
        return ""
    end
    return PEQuestionCostFor(key)
end

local function standardPrice()
    local q = type(PEGetQuestionSettings) == "function" and PEGetQuestionSettings()
    return q and strtrim(tostring(q.StandardCost or "")) or ""
end


-- The price line at the top of the Materials view: the price of the enchant waiting on their item (shown once
-- it is on the item), or before that your standard price when you have one. Red until the gold they put in
-- the trade covers it, then green. nil when there is no price to show, or the price is not an amount of gold
-- ("tips welcome"): the line is only there when there is a payment to watch for.
-- 15.2.6: what the line is worked out from: the enchant on their item; before that the enchants requested on their
-- open work order (each its own Question Triggers price, or the standard price); with none, the standard price.
-- Only prices that are an amount of gold count. Returns the label ("5g (Bracer - Greater Strength)") and the
-- copper to watch for, or nil.
local function copperText(copper)
    local g, sv, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if sv > 0 then parts[#parts + 1] = sv .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

local function enchantLabel(key)
    local name = ProEnchantersTables and ProEnchantersTables.Locales and ProEnchantersTables.Locales[key]
        or (CombinedEnchants[key] and CombinedEnchants[key].name) or tostring(key)
    return (string.gsub(name, "^Enchant ", ""))
end

function PETradePriceInfo(customerName)
    local key, enchantName = PETradePendingEnchant()
    if key then
        local price = priceOf(key)
        local copper = price and price ~= "" and PEPriceToCopper(price)
        if not copper or copper <= 0 then
            return nil -- no price, free, or not an amount ("tips welcome"): nothing to watch for
        end
        return price .. " (" .. (string.gsub(enchantName, "^Enchant ", "")) .. ")", copper
    end
    local requested, anyRequested = {}, false
    local name = string.lower(customerName or PETradeCustomer() or "")
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if name ~= "" and not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName == name then
            for _, k in ipairs(frameInfo.Enchants or {}) do
                if CombinedEnchants[k] then
                    anyRequested = true
                    local price = priceOf(k)
                    local copper = price and price ~= "" and PEPriceToCopper(price)
                    if copper and copper > 0 then
                        requested[#requested + 1] = { key = k, price = price, copper = copper }
                    end
                end
            end
        end
    end
    if #requested == 1 then
        return requested[1].price .. " (" .. enchantLabel(requested[1].key) .. ")", requested[1].copper
    elseif #requested > 1 then
        local total, parts = 0, {}
        for _, r in ipairs(requested) do
            total = total + r.copper
            parts[#parts + 1] = enchantLabel(r.key) .. " " .. r.price
        end
        return copperText(total) .. " total (" .. table.concat(parts, ", ") .. ")", total
    end
    if anyRequested then
        return nil -- what they asked for is free, or has no price that is an amount of gold
    end
    local price = standardPrice()
    local copper = price ~= "" and PEPriceToCopper(price)
    if not copper or copper <= 0 then
        return nil
    end
    return price, copper
end

function PETradePriceLine(customerName)
    local label, copper = PETradePriceInfo(customerName)
    if not label then
        return nil
    end
    local money = type(GetTargetTradeMoney) == "function" and (tonumber(GetTargetTradeMoney()) or 0) or 0
    local color = money >= copper and PE_TRADE_PRICE_GREEN or PE_TRADE_PRICE_RED
    return color .. "Enchant price: " .. label .. "|r"
end

-- 15.2.6: the price line follows what changes while the trade is open, each as it happens: an enchant added to
-- or taken off their work order (UpdateTradeHistory -> PERefreshTradeWorkOrderView), an enchant put on their item
-- (the trade's "Will not be traded" slot), their gold (TRADE_MONEY_CHANGED) and your prices in Question Triggers
-- (PERefreshTradePrice)
function PERefreshTradePrice()
    local frame = _G["ProEnchantersTradeWindowFrame"]
    local customer = PETradeCustomer()
    if frame and frame:IsShown() and customer then
        ProEnchantersUpdateTradeWindowText(customer)
    end
end

-- The work order's text, as the work order shows it (its View and History settings), for the Work Order view
function PETradeWorkOrderText(customerName)
    local lines, note = PEWorkOrderDisplayLines(customerName)
    if note then
        return note
    end
    if #lines == 0 then
        return "No work order lines yet"
    end
    return table.concat(lines, "\n")
end

-- After a work order's text changes: the panel too, when it is that customer's trade (the Work Order view, and
-- 15.2.6: the Materials view's "Enchant price:" line, which follows their requested enchants)
function PERefreshTradeWorkOrderView(customerName)
    local frame = _G["ProEnchantersTradeWindowFrame"]
    if frame and frame:IsShown() and customerName
        and PETradeCustomer() == string.lower(customerName) then
        ProEnchantersUpdateTradeWindowText(customerName)
    end
end

-- What is held for a customer (mats they gave, less what their enchants used and what was handed back),
-- by item ID: { { id = 12345, count = 3, link = ... } }
function PEHeldMatsFor(customerName)
    local list, byId = {}, {}
    local name = string.lower(customerName or "")
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName == name then
            for key, quantity in pairs(frameInfo.ItemsTradedIn or {}) do
                local id = PETradedItemID(key)
                local q = tonumber(quantity) or 0
                if id and q > 0 then
                    if not byId[id] then
                        byId[id] = { id = id, count = 0, link = key }
                        list[#list + 1] = byId[id]
                    end
                    byId[id].count = byId[id].count + q
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

-- What their requested enchants (still in their work order) need, by item ID
function PEQueuedMatsFor(customerName)
    local need = {}
    local name = string.lower(customerName or "")
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName == name then
            for _, key in ipairs(frameInfo.Enchants or {}) do
                for id, q in pairs(ProEnchantersGetReagentIDs(key) or {}) do
                    id = tonumber(id)
                    if id then
                        need[id] = (need[id] or 0) + (tonumber(q) or 0)
                    end
                end
            end
        end
    end
    -- 15.2.6: the mats of items still to craft for them (Other Services, Experimental)
    if type(PETradeServiceMatsNeeded) == "function" then
        local ok, more = pcall(PETradeServiceMatsNeeded, name)
        for id, q in pairs(ok and type(more) == "table" and more or {}) do
            need[id] = (need[id] or 0) + (tonumber(q) or 0)
        end
    end
    return need
end

-- 15.2.6: what Other Services (Experimental) has for them to give in this trade, or nil (see PETradeServiceItems
-- in OtherServices.lua)
function PETradeServiceItemsFor(customerName)
    if type(PETradeServiceItems) ~= "function" then
        return nil
    end
    local ok, list = pcall(PETradeServiceItems, customerName)
    if ok and type(list) == "table" and #list > 0 then
        return list
    end
    return nil
end

-- What is held for them beyond what their requested enchants need (same shape as PEHeldMatsFor)
function PEExtraHeldMatsFor(customerName)
    local need = PEQueuedMatsFor(customerName)
    local list = {}
    for _, item in ipairs(PEHeldMatsFor(customerName)) do
        local extra = item.count - (need[item.id] or 0)
        if extra > 0 then
            list[#list + 1] = { id = item.id, count = extra, link = item.link }
        end
    end
    return list
end

-- Puts items from your bags into your side of the trade (slots 1-6), the biggest stacks first.
-- items: { { id = 123, count = 5, add = true, name = "Conjured Water", link = ... } }. count: how many should be in
-- the trade; with add, how many to put in on top of what is there already. name: found by its name too.
-- Returns what could not go in (no free slot, or not in your bags): { { id, count, link } }.
function PEPutItemsInTrade(items)
    local free, inTrade = {}, {}
    for slot = 1, 6 do
        local link = GetTradePlayerItemLink(slot)
        if link then
            local id = PETradedItemID(link)
            local _, _, q = GetTradePlayerItemInfo(slot)
            if id then
                inTrade[id] = (inTrade[id] or 0) + (tonumber(q) or 1)
            end
        else
            free[#free + 1] = slot
        end
    end
    local used, left = {}, {}
    for _, item in ipairs(items) do
        local need = item.count - (item.add and 0 or (inTrade[item.id] or 0))
        local stacks = {}
        -- 15.2.8: the reagent bag too (bag 5), like the bag scan that counts your mats: mats kept there (Strange
        -- Dust stacks up in it) could not be handed back
        for bag = 0, NUM_BAG_SLOTS + (NUM_REAGENTBAG_SLOTS or 0) do
            for bslot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
                local id = C_Container.GetContainerItemID(bag, bslot)
                if id and not used[bag .. ":" .. bslot] then
                    local info = C_Container.GetContainerItemInfo(bag, bslot)
                    local match = id == item.id
                    if not match and item.name and info and type(info.hyperlink) == "string" then
                        match = string.find(info.hyperlink, "[" .. item.name .. "]", 1, true) ~= nil
                    end
                    local stack = info and tonumber(info.stackCount) or 0
                    if match and stack > 0 and not info.isLocked then
                        stacks[#stacks + 1] = { bag = bag, slot = bslot, count = stack }
                    end
                end
            end
        end
        table.sort(stacks, function(a, b) return a.count > b.count end)
        for _, st in ipairs(stacks) do
            if need <= 0 or #free == 0 then
                break
            end
            local n = math.min(need, st.count)
            if n == st.count then
                C_Container.PickupContainerItem(st.bag, st.slot)
            else
                C_Container.SplitContainerItem(st.bag, st.slot, n)
            end
            ClickTradeButton(table.remove(free, 1))
            used[st.bag .. ":" .. st.slot] = true
            need = need - n
        end
        if need > 0 then
            left[#left + 1] = { id = item.id, count = need, link = item.link or item.name }
        end
    end
    return left
end

-- ---------------------------------------------------------------------------
-- 15.2.8: Settings > Trades & Enchants > Trade window: "Turn off 'Use All Mats' after every trade". The trade
-- window's "Use all mats?" is turned off again when a trade is done, and when a trade opens with someone other
-- than the customer it was turned on for (also when it was left on from before), so your own mats are only used
-- for the trade you turned it on for.
-- ---------------------------------------------------------------------------
PE_USE_ALL_MATS_FOR = nil -- the customer "Use all mats?" was ticked for

-- The trade window's checkbox was clicked
function PENoteUseAllMats(on)
    PE_USE_ALL_MATS_FOR = on and PETradeCustomer() or nil
end

function PEUseAllMatsOff()
    if ProEnchantersOptions["UseAllMatsResetAfterTrade"] ~= true or useAllMats ~= true then
        return false
    end
    useAllMats = false
    ProEnchantersOptions["UseAllMats"] = false
    PE_USE_ALL_MATS_FOR = nil
    local tradeFrame = _G["ProEnchantersTradeWindowFrame"]
    if tradeFrame and tradeFrame.useAllMatsCb then
        tradeFrame.useAllMatsCb:SetChecked(false)
    end
    print("|cFF800080ProEnchanters|r: \"Use all mats?\" is off again.")
    return true
end

-- A trade opened: someone else than "Use all mats?" was ticked for
function PEUseAllMatsTradeShow()
    if ProEnchantersOptions["UseAllMatsResetAfterTrade"] ~= true or useAllMats ~= true then
        return
    end
    local customer = PETradeCustomer()
    if customer and customer ~= PE_USE_ALL_MATS_FOR then
        PEUseAllMatsOff()
    end
end

-- Return Mats: put mats held for the customer from your bags into your side of the trade. all: every held mat
-- (Shift+Click, to cancel); otherwise only what their requested enchants (and crafts) do not need. 15.2.6:
-- service: the items you have for them from Other Services (PETradeServiceItems) go in first (Give Items).
-- Returns what could not go in this trade ({ { id, count } }), or nil and why.
function PEReturnHeldMats(customerName, all, service)
    if InCombatLockdown and InCombatLockdown() then
        return nil, "combat"
    end
    if GetCursorInfo and GetCursorInfo() then
        return nil, "cursor"
    end
    local items = {}
    for _, item in ipairs(service or {}) do
        items[#items + 1] = item
    end
    for _, item in ipairs(all and PEHeldMatsFor(customerName) or PEExtraHeldMatsFor(customerName)) do
        items[#items + 1] = item
    end
    if #items == 0 then
        return nil, "nothing"
    end
    return PEPutItemsInTrade(items)
end

-- 15.2.5: what the Price button whispers: the "Trade window Price button:" message in Question Triggers
-- (q.Messages.tradePrice). ENCHANT: the enchant as a link, COST: its price, ENCHPLAIN, ENCHSTATS, MATS and CUSTOMER
-- as in Solo Ench Msg. PROFLINK, LOCATION and MAPPIN are filled in when it is sent, as in every message.
-- "" (empty): the Price button is off.
function PEPriceMsgTemplate()
    if type(PEGetQuestionSettings) ~= "function" then
        return ""
    end
    local template = PEGetQuestionSettings().Messages.tradePrice
    if type(template) ~= "string" or strtrim(template) == "" then
        return ""
    end
    return template
end

function PEPriceMessage(key, cost, customerName, template)
    local text = PESoloLinkMessage(key, customerName, template or PEPriceMsgTemplate())
    return (string.gsub(text, "COST", (string.gsub(tostring(cost or ""), "%%", "%%%%"))))
end

-- Price: the lines to whisper: the enchant waiting on their item, or else each of their requested enchants
-- that has a price (once each). nil when there is no price to tell.
function PETradePriceMessages(customerName)
    if PEPriceMsgTemplate() == "" then
        return nil, "off"
    end
    local lines = {}
    local key = PETradePendingEnchant()
    if key then
        local price = priceOf(key)
        if price == false or price == "" then
            return nil
        end
        lines[1] = PEPriceMessage(key, price, customerName)
        return lines
    end
    local seen = {}
    local name = string.lower(customerName or "")
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName == name then
            for _, k in ipairs(frameInfo.Enchants or {}) do
                if CombinedEnchants[k] and not seen[k] then
                    seen[k] = true
                    local price = priceOf(k)
                    if price ~= false and price ~= "" then
                        lines[#lines + 1] = PEPriceMessage(k, price, customerName)
                    end
                end
            end
        end
    end
    return #lines > 0 and lines or nil
end

-- The bottom bar: the full width Announce button, or (Advanced trade window) a shorter one with Work Order,
-- Return Mats and Price next to it
PE_TRADE_BAR_BUTTONS = { "announce", "view", "returnMats", "price" }
PE_TRADE_BAR_WEIGHTS = { announce = 1, view = 1, returnMats = 1, price = 0.52 }
PE_TRADE_ANNOUNCE_TEXT = "Announce current missing mats"
PE_TRADE_ANNOUNCE_SHORT = "Announce Mats"

-- A button's English label, set only when it changes (language packs translate it on SetText)
local function setLabel(button, text)
    if button.peLabel ~= text then
        button.peLabel = text
        button:SetText(text)
    end
end

function PETradeBarLayout(frame)
    frame = frame or _G["ProEnchantersTradeWindowFrame"]
    local bar = frame and frame.tradeBar
    if not bar then
        return
    end
    local advanced = PETradeOption("TradeAdvanced")
    local announce = frame.announceMissingButton
    announce:ClearAllPoints()
    if not advanced or frame.minimized == true then
        for _, b in pairs(bar.buttons) do
            b:Hide()
        end
        if not advanced then
            announce:SetSize(175, 20)
            announce:SetPoint("TOP", bar.bg, "TOP", 0, 0)
            if announce.peLabel then
                setLabel(announce, PE_TRADE_ANNOUNCE_TEXT)
            end
            return
        end
    end
    local total = 0
    for _, id in ipairs(PE_TRADE_BAR_BUTTONS) do
        total = total + PE_TRADE_BAR_WEIGHTS[id]
    end
    local unit = bar.bg:GetWidth() / total
    setLabel(announce, PE_TRADE_ANNOUNCE_SHORT)
    local x = 0
    for _, id in ipairs(PE_TRADE_BAR_BUTTONS) do
        local b = id == "announce" and announce or bar.buttons[id]
        local w = unit * PE_TRADE_BAR_WEIGHTS[id]
        b:SetSize(w, 20)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", bar.bg, "TOPLEFT", x, 0)
        x = x + w
    end
    if frame.minimized == true then
        return
    end
    local customer = PETradeCustomer()
    setLabel(bar.buttons.view, PETradePanelView() == "order" and "Materials" or "Work Order")
    -- 15.2.6 (Experimental): with items for them from Other Services (water, food, a craft) it gives those too
    local service = customer and PETradeServiceItemsFor(customer)
    bar.give = service ~= nil
    setLabel(bar.buttons.returnMats, service and "Give Items" or "Return Mats")
    setLabel(bar.buttons.price, "Price")
    bar.buttons.returnMats:SetEnabled(customer ~= nil and (service ~= nil or #PEHeldMatsFor(customer) > 0))
    bar.buttons.price:SetEnabled(customer ~= nil and PETradePriceMessages(customer) ~= nil)
    for _, b in pairs(bar.buttons) do
        b:Show()
    end
end

-- Made once with the trade window (ProEnchantersTradeWindowCreateFrame)
function PECreateTradeBar(frame, barBg)
    local bar = { bg = barBg, buttons = {} }
    frame.tradeBar = bar
    local fontFile, fontSize = frame.announceMissingButton:GetFontString():GetFont()
    local function button(id, text, tip, onClick)
        local b = CreateFrame("Button", nil, frame)
        b:SetText(text)
        local fs = b:GetFontString()
        if fs and fontFile then
            fs:SetFont(fontFile, fontSize or 11, "")
        end
        b:SetNormalFontObject("GameFontHighlight")
        b:SetHighlightFontObject("GameFontNormal")
        b:SetDisabledFontObject("GameFontDisable")
        b:SetMotionScriptsWhileDisabled(true)
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            if ProEnchantersOptions["EnableTooltips"] == true then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                local text = type(tip) == "function" and tip(self) or tip
                for _, line in ipairs(type(text) == "table" and text or { text }) do
                    GameTooltip:AddLine(line, 1, 1, 1, true)
                end
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        bar.buttons[id] = b
        return b
    end
    button("view", "Work Order", {
        "Switch the panel between the mats for their enchants and their work order (it stays on the one you pick).",
        "Right-click: the work orders' History button (Show / Hide).",
        "Shift+Right-click: the work orders' Details button (All / Key).",
    },
        function(self, mouseButton)
            if mouseButton == "RightButton" then
                -- 15.2.6: the main window's History and Details buttons, from here
                PEWorkOrderBarToggle((IsShiftKeyDown and IsShiftKeyDown()) and "view" or "history")
            else
                ProEnchantersOptions["TradePanelView"] = PETradePanelView() == "order" and "mats" or "order"
            end
            local customer = PETradeCustomer()
            if customer then
                ProEnchantersUpdateTradeWindowText(customer)
            end
            PETradeBarLayout(frame)
            if GameTooltip:IsOwned(self) then
                self:GetScript("OnEnter")(self)
            end
        end)
    bar.buttons.view:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button("returnMats", "Return Mats", function(self)
        if bar.give then
            return "Give Items (Other Services, Experimental)\nClick: puts in what you have for them: a stack of their water and of their food each click, the items you crafted for them, and the extra mats you are holding for them.\nShift+Click: the same, with all of their mats instead of only the extras."
        end
        return self:IsEnabled() and "Click: put the extra mats you are holding for them (more than their requested enchants need) back into this trade.\nShift+Click: put back all of their mats, to cancel."
            or "You are not holding any of their mats."
    end, function()
        local customer = PETradeCustomer()
        if not customer then
            return
        end
        local all = IsShiftKeyDown and IsShiftKeyDown() or false
        local service = PETradeServiceItemsFor(customer)
        local left, why = PEReturnHeldMats(customer, all, service)
        if why == "nothing" and not all then
            print("|cFF800080ProEnchanters|r: No extra mats to return, their requested enchants need all you are holding. Shift+Click Return Mats to give back all of them.")
        elseif why == "combat" then
            print("|cFF800080ProEnchanters|r: Return Mats does not work in combat.")
        elseif why == "cursor" then
            print("|cFF800080ProEnchanters|r: Put down the item on your cursor first.")
        elseif left and #left > 0 then
            local names = {}
            for _, item in ipairs(left) do
                names[#names + 1] = item.count .. "x " .. tostring(item.link)
            end
            print("|cFF800080ProEnchanters|r: Not in this trade (no free slot, or not in your bags): " .. table.concat(names, ", "))
        end
    end)
    button("price", "Price", function(self)
        if self:IsEnabled() then
            return "Whisper them the price of the enchant on their item (or of their requested enchants)."
        end
        local customer = PETradeCustomer()
        local _, why = PETradePriceMessages(customer or "")
        if why == "off" then
            return "Your \"Trade window Price button:\" message in Question Triggers is empty."
        end
        return "No price set for their enchants (Question Triggers)."
    end, function()
        local customer = PETradeCustomer()
        local lines = customer and PETradePriceMessages(customer)
        if lines then
            PESendChatLines(lines, "WHISPER", PEGetUnitName("NPC") or customer)
        end
    end)
    return bar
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

-- Opens a work order for this customer when none is open (closed ones don't count)
function PEEnsureOpenWorkOrder(customerName)
    if not customerName or customerName == "" then
        return
    end
    local lowerName = string.lower(customerName)
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName
            and string.lower(frameInfo.Frame.customerName) == lowerName then
            return
        end
    end
    CreateCusWorkOrder(lowerName)
end

-- The trade window shows the work order of the player you are trading with: its buttons (requested enchants and
-- the mats they need) and its text are refreshed whenever an enchant is added to or taken off that work order,
-- however it happened (enchant buttons, the work order's REQ ENCH links, Ctrl-click on the work order, the
-- trade window's own buttons, Question Triggers). Before, some ways of taking an enchant off only refreshed when
-- the names matched letter for letter ("bob" from a link against "Bob" from the trade), so the mats stayed.
local PERefreshingTrade = false
function PERefreshTradeForCustomer(customerName)
    if PERefreshingTrade or not PETradeOpen or type(customerName) ~= "string" or customerName == "" then
        return
    end
    local target = PEGetUnitName and PEGetUnitName("NPC")
    if type(target) ~= "string" or target == "" or (issecretvalue and issecretvalue(target)) then
        target = PEtradeWho
    end
    if type(target) ~= "string" or target == "" or PEIgnoreKey(target) ~= PEIgnoreKey(customerName) then
        return
    end
    local frame = _G["ProEnchantersTradeWindowFrame"]
    if not frame or not frame.tradeButtons then
        return
    end
    PERefreshingTrade = true
    local ok, err = pcall(function()
        ProEnchantersUpdateTradeWindowButtons(target)
        ProEnchantersUpdateTradeWindowText(target)
    end)
    PERefreshingTrade = false
    if not ok then
        error(err, 0)
    end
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
    -- the customer has history but their work order was closed: open a new one so the enchant is kept
    PEEnsureOpenWorkOrder(customerName)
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
    PERefreshTradeForCustomer(customerName)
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
    PERefreshTradeForCustomer(customerName)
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
    PERefreshTradeForCustomer(customerName)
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
    PERefreshTradeForCustomer(customerName)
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

-- ===========================================================================
-- Work orders: what each one shows, how tall it is and where it sits (15.0.3)
--
-- The bar above the work orders (PECreateWorkOrderBar) sets how they look, saved in
-- ProEnchantersOptions.WorkOrderView:
--   short        Details: Key    only the invite message, requested enchants and Custom Requests
--   currentOnly  History: Hide   only this work order's lines (nothing before the last
--                                 "End of Workorder" / "closed on session end" line)
--   compact      Size: Compact   work orders half as tall
-- Every work order is placed by PELayoutWorkOrders: oldest first, or with "Move your trade partner's work
-- order to the top" on (ProEnchantersOptions.TradeTargetToTop), the most recently traded first.
-- ===========================================================================
PE_WO_FULL_HEIGHT = 160
PE_WO_COMPACT_HEIGHT = 80
PE_WO_MIN_HEIGHT = 20
PE_WO_GAP = 2
PE_WO_TOP = 5
PE_WO_TRADE_COUNT = 0

function PEGetWorkOrderView()
    if type(ProEnchantersOptions) ~= "table" then
        return { short = false, currentOnly = false, compact = false }
    end
    local view = ProEnchantersOptions.WorkOrderView
    if type(view) ~= "table" then
        view = {}
        ProEnchantersOptions.WorkOrderView = view
    end
    for _, key in ipairs({ "short", "currentOnly", "compact" }) do
        if type(view[key]) ~= "boolean" then
            view[key] = false
        end
    end
    return view
end

-- A history line without its colour codes, trimmed
local function PEPlainHistoryLine(line)
    local text = string.gsub(line, "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|cn[^:]*:", "")
    text = string.gsub(text, "|r", "")
    return strtrim(text)
end

-- The line that ends a work order in the history
function PEIsWorkOrderEndLine(line)
    if type(line) ~= "string" then
        return false
    end
    return string.find(line, "End of Workorder#", 1, true) ~= nil or string.find(line, "closed on session end", 1, true) ~= nil
end

-- The lines View: Short keeps
PE_WO_SHORT_LINES = { "Invited from message:", "Ench detected msg:", "REQ ENCH:", "Custom Request:", "Service:" }

-- 15.2.6: "Ench detected msg: <what they said>" on the work order when a Question Triggers answer added their
-- enchant to it or invited them, like the "Invited from message:" line of the invite triggers. before: put it
-- just before the newest line (the REQ ENCH line just added). Without an open work order yet (invited only) it
-- waits for the work order made when they join (CreateCusWorkOrder), for up to 15 minutes.
PE_ENCH_DETECTED_PENDING = {}
PE_ENCH_DETECTED_WAIT = 900

local function enchDetectedLine(msg)
    local text = string.gsub(string.gsub(tostring(msg or ""), "%[", ""), "%]", "")
    return (ORANGE or "|cFFFFA500") .. "Ench detected msg: " .. (ColorClose or "|r") .. text
end

function PEAddEnchDetectedLine(customerName, msg, before)
    local name = string.lower(string.gsub(tostring(customerName or ""), "%-.*", ""))
    if name == "" then
        return
    end
    local history = ProEnchantersTradeHistory and ProEnchantersTradeHistory[name]
    if not (PEOpenWorkOrderInfo and PEOpenWorkOrderInfo(name)) or type(history) ~= "table" then
        PE_ENCH_DETECTED_PENDING[name] = { msg = msg, at = GetTime and GetTime() or 0 }
        return
    end
    if before and #history > 0 then
        table.insert(history, #history, enchDetectedLine(msg))
    else
        table.insert(history, enchDetectedLine(msg))
    end
    if UpdateTradeHistory then
        UpdateTradeHistory(name)
    end
end

function PETakeEnchDetectedLine(customerName)
    local name = string.lower(tostring(customerName or ""))
    local pending = PE_ENCH_DETECTED_PENDING[name]
    PE_ENCH_DETECTED_PENDING[name] = nil
    if pending and (GetTime and GetTime() or 0) - pending.at <= PE_ENCH_DETECTED_WAIT then
        return enchDetectedLine(pending.msg)
    end
    return nil
end

local function PEIsShortViewLine(line)
    local plain = PEPlainHistoryLine(line)
    for _, start in ipairs(PE_WO_SHORT_LINES) do
        if string.sub(plain, 1, #start) == start then
            return true
        end
    end
    return false
end

-- The lines a work order shows, newest first, after View and History (the history itself is never changed),
-- and a grey note to show instead when View: Short leaves nothing. Also used by the language packs, which show
-- the same lines translated.
PE_WO_SHORT_EMPTY_NOTE = "No invite message or requests to show (Details: Key)"

function PEWorkOrderDisplayLines(customerName)
    local history = ProEnchantersTradeHistory and ProEnchantersTradeHistory[string.lower(customerName or "")]
    local out = {}
    if type(history) ~= "table" then
        return out
    end
    local view = PEGetWorkOrderView()
    local first = 1
    if view.currentOnly then
        for i = #history, 1, -1 do
            if PEIsWorkOrderEndLine(history[i]) then
                first = i + 1
                break
            end
        end
    end
    local pendingEnd
    for i = #history, first, -1 do
        local line = history[i]
        if type(line) == "string" then
            if not view.short then
                out[#out + 1] = line
            elseif PEIsWorkOrderEndLine(line) then
                -- one end line between the requests of different work orders, and only when there are some
                pendingEnd = pendingEnd or line
            elseif PEIsShortViewLine(line) then
                if pendingEnd then
                    out[#out + 1] = pendingEnd
                    pendingEnd = nil
                end
                out[#out + 1] = line
            end
        end
    end
    local note
    if #out == 0 and view.short and #history > 0 then
        note = (GREY or "|cff888888") .. PE_WO_SHORT_EMPTY_NOTE .. (ColorClose or "|r")
    end
    return out, note
end

-- Function to update trade history in EditBox
function UpdateTradeHistory(customerName)
    local customerName = string.lower(customerName)
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if frameInfo.Frame.customerName == customerName and not frameInfo.Completed then
            local tradeHistoryText = ""
            if not frameInfo.Frame.minimized then
                local lines, note = PEWorkOrderDisplayLines(customerName)
                tradeHistoryText = note or table.concat(lines, "\n")
            end
            frameInfo.Frame.tradeHistoryEditBox:SetText(tradeHistoryText)
            break -- Exit the loop once the correct frame is updated
        end
    end
    PERefreshTradeWorkOrderView(customerName) -- 15.2.5: the trade window's Work Order view
end

-- Every work order's text again (after View or History is changed)
function PERefreshAllWorkOrderText()
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and frameInfo.Frame.customerName then
            UpdateTradeHistory(frameInfo.Frame.customerName)
        end
    end
end

-- The open work orders in the order they are shown
function PEOpenWorkOrdersInOrder()
    local list = {}
    for id, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame then
            list[#list + 1] = { id = tonumber(id) or 0, info = frameInfo }
        end
    end
    local byTrade = ProEnchantersOptions and ProEnchantersOptions["TradeTargetToTop"] == true
    table.sort(list, function(a, b)
        if byTrade then
            local ta, tb = a.info.TradeOrder or 0, b.info.TradeOrder or 0
            if ta ~= tb then
                return ta > tb
            end
        end
        return a.id < b.id
    end)
    local out = {}
    for i, entry in ipairs(list) do
        out[i] = entry.info
    end
    return out
end

-- The Enchants window: 230 wide is one column of enchant buttons, each 200 more is one more column
PE_ENCHANTS_MIN_WIDTH, PE_ENCHANT_COLUMN, PE_ENCHANTS_MAX_COLUMNS = 240, 200, 4 -- 240: Clear sits inside the border
PE_ENCHANTS_MAX_WIDTH = PE_ENCHANTS_MIN_WIDTH + PE_ENCHANT_COLUMN * (PE_ENCHANTS_MAX_COLUMNS - 1)
function PEEnchantColumns()
    local frame = ProEnchantersWorkOrderEnchantsFrame
    local width = frame and frame.GetWidth and frame:GetWidth() or PE_ENCHANTS_MIN_WIDTH
    local columns = math.floor((width - 30) / PE_ENCHANT_COLUMN + 0.001)
    return math.min(math.max(columns, 1), PE_ENCHANTS_MAX_COLUMNS)
end

-- Work order width: the main window's width less its scroll bar and margins (455 -> 410)
PE_MAIN_MIN_WIDTH, PE_MAIN_MAX_WIDTH = 455, 1100
function PEWorkOrderWidth()
    local main = ProEnchantersWorkOrderFrame
    local width = main and main.GetWidth and main:GetWidth()
    if type(width) ~= "number" or width < PE_MAIN_MIN_WIDTH then
        width = PE_MAIN_MIN_WIDTH
    end
    return math.floor(width - 45 + 0.5)
end

function PEWorkOrderHeight(frameInfo)
    if frameInfo.Frame.minimized then
        return PE_WO_MIN_HEIGHT
    end
    return PEGetWorkOrderView().compact and PE_WO_COMPACT_HEIGHT or PE_WO_FULL_HEIGHT
end

-- Puts every open work order in its place and size, and the scroll area's height
function PELayoutWorkOrders()
    local scrollFrame = ProEnchantersWorkOrderScrollFrame
    local child = scrollFrame and scrollFrame:GetScrollChild()
    if not child then
        return
    end
    local top = PE_WO_TOP
    -- as wide as the main window allows (455 wide: work orders 410, as always)
    local width = PEWorkOrderWidth()
    child:SetWidth(width + 15)
    for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
        local frame = frameInfo.Frame
        local height = PEWorkOrderHeight(frameInfo)
        local textHeight = math.max(height - 30, 0)
        frame:SetSize(width, height)
        if frame.customerBg then
            frame.customerBg:SetSize(width, height)
        end
        if frame.customerTextBg then
            frame.customerTextBg:SetWidth(width - 2)
        end
        if frame.historyScroll then
            frame.historyScroll:SetSize(width - 10, textHeight)
            frame.historyScroll:SetShown(not frame.minimized)
        end
        if frame.historyChild then
            frame.historyChild:SetWidth(width - 10)
            if frame.minimized then
                frame.historyChild:SetHeight(0)
            end
        end
        frame:ClearAllPoints()
        frame:SetPoint("TOP", child, "TOP", 0, -top)
        frame.yOffset = -top
        frame.layoutTop = top
        top = top + height + PE_WO_GAP
    end
    child:SetHeight(math.max(top, 1))
    -- a shorter list (closed, minimized, compact): never left scrolled past its end, which shows only empty space
    if scrollFrame.UpdateScrollChildRect then
        scrollFrame:UpdateScrollChildRect()
    end
    local range = scrollFrame:GetVerticalScrollRange() or 0
    local current = scrollFrame:GetVerticalScroll() or 0
    if current > range then
        scrollFrame:SetVerticalScroll(math.max(range, 0))
    end
    if PEUpdateWorkOrderBar then
        PEUpdateWorkOrderBar()
    end
end

-- Scrolls the work order list to a customer's work order (the focused customer when no name is given)
function PEScrollToWorkOrder(customerName)
    local scrollFrame = ProEnchantersWorkOrderScrollFrame
    if not scrollFrame then
        return
    end
    local name = customerName
    if name == nil or name == "" then
        name = ProEnchantersCustomerNameEditBox and ProEnchantersCustomerNameEditBox:GetText() or ""
    end
    name = string.lower(name)
    PELayoutWorkOrders()
    local position = 0
    for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
        if string.lower(frameInfo.Frame.customerName or "") == name then
            position = math.max((frameInfo.Frame.layoutTop or PE_WO_TOP) - PE_WO_TOP, 0)
            break
        end
    end
    if scrollFrame.UpdateScrollChildRect then
        scrollFrame:UpdateScrollChildRect()
    end
    -- never past the end of the list
    local maxScroll = scrollFrame:GetVerticalScrollRange() or 0
    scrollFrame:SetVerticalScroll(math.max(math.min(position, maxScroll), 0))
end

-- Minimizes or opens one work order. noLayout: the caller lays them all out once afterwards.
function PESetWorkOrderMinimized(frameInfo, minimized, noLayout)
    local frame = frameInfo and frameInfo.Frame
    if not frame then
        return
    end
    frame.minimized = minimized and true or false
    if frame.minButton then
        frame.minButton:SetText(frame.minimized and "Max" or "Min") -- 15.2.8: shorter, to make room for Rate
    end
    if frame.minimized then
        frame.tradeHistoryEditBox:SetText("")
    end
    if not noLayout then
        PELayoutWorkOrders()
    end
    if not frame.minimized then
        UpdateTradeHistory(frame.customerName)
    end
end

-- The open work order of a customer, or nil
function PEOpenWorkOrderInfo(customerName)
    local name = string.lower(customerName or "")
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and string.lower(frameInfo.Frame.customerName or "") == name then
            return frameInfo
        end
    end
    return nil
end

-- Does a work order still have a requested enchant to put on? A requested enchant comes off the work order's list
-- when it is put on in a trade (the ENCH ... ON: line) or taken off by hand. Custom Requests are not counted:
-- the addon cannot tell when one is done.
function PEWorkOrderHasEnchantsToDo(frameInfo)
    return type(frameInfo.Enchants) == "table" and next(frameInfo.Enchants) ~= nil
end

-- Min All / Max All
function PESetAllWorkOrdersMinimized(minimized)
    for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
        if (frameInfo.Frame.minimized and true or false) ~= minimized then
            PESetWorkOrderMinimized(frameInfo, minimized, true)
        end
    end
    PELayoutWorkOrders()
    if not minimized then
        PERefreshAllWorkOrderText()
    end
end

-- Min Done: every work order with no requested enchant left to put on (all of them are on, or none were asked for).
-- Done is not closed: the work order stays in the list, minimized.
function PEMinimizeDoneWorkOrders()
    for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
        if not frameInfo.Frame.minimized and not PEWorkOrderHasEnchantsToDo(frameInfo) then
            PESetWorkOrderMinimized(frameInfo, true, true)
        end
    end
    PELayoutWorkOrders()
end

-- A trade was opened with this customer: with "Move your trade partner's work order to the top" on, their work
-- order goes first (and stays there until someone else trades), open, and the list scrolls to it
function PEWorkOrderTraded(customerName)
    if not (ProEnchantersOptions and ProEnchantersOptions["TradeTargetToTop"] == true) then
        return
    end
    local frameInfo = PEOpenWorkOrderInfo(customerName)
    if not frameInfo then
        return
    end
    PE_WO_TRADE_COUNT = PE_WO_TRADE_COUNT + 1
    frameInfo.TradeOrder = PE_WO_TRADE_COUNT
    if frameInfo.Frame.minimized then
        PESetWorkOrderMinimized(frameInfo, false, true)
    end
    PELayoutWorkOrders()
    UpdateTradeHistory(frameInfo.Frame.customerName)
    if ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
        PEScrollToWorkOrder(frameInfo.Frame.customerName)
    end
end

-- Create (or Enter in the Customer box) on a customer whose work order is minimized: it opens
function PEOpenFocusedWorkOrder(customerName)
    local frameInfo = PEOpenWorkOrderInfo(customerName)
    if not frameInfo then
        return
    end
    if frameInfo.Frame.minimized then
        PESetWorkOrderMinimized(frameInfo, false)
    end
    PEScrollToWorkOrder(customerName)
end

-- ---------------------------------------------------------------------------
-- The bar above the work orders
-- ---------------------------------------------------------------------------
PE_WO_BAR_HEIGHT = 20

local woBarTips = {
    minAll = { "Min All / Max All", "Minimizes every work order, or opens them all again when they are all minimized." },
    done = { "Min Done", "Minimizes every work order that is Done: no requested enchants left to put on.",
        "Done means every requested enchant has been put on in a trade (or none were requested). Custom Requests are not counted, and a work order with an enchant still to do stays open.",
        "Done is not closed: the work order stays in the list, minimized, until you close it or Finish All Work Orders." },
    view = { "Details", "All: every line of the work order.",
        "Key: only the invite message, requested enchants and Custom Requests (trades, mats and gold are hidden)." },
    history = { "History", "Show: earlier work orders with this customer are shown too.",
        "Hide: only this work order, nothing before its last End of Workorder line." },
    size = { "Size", "Full: work orders at their normal height.", "Compact: half height, to see more at once.",
        "Switching Details sets this to match; change it back any time." },
}

local function PEWorkOrderBarLabels()
    local view = PEGetWorkOrderView()
    local anyOpen = false
    for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
        if not frameInfo.Frame.minimized then
            anyOpen = true
            break
        end
    end
    local openCount = #PEOpenWorkOrdersInOrder()
    return {
        minAll = (anyOpen or openCount == 0) and "Min All" or "Max All",
        done = "Min Done",
        view = view.short and "Details: Key" or "Details: All",
        history = view.currentOnly and "History: Hide" or "History: Show",
        size = view.compact and "Size: Compact" or "Size: Full",
    }
end

-- Labels after a change, and the buttons spread over the bar
function PEUpdateWorkOrderBar()
    local bar = ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.woBar
    if not bar or not bar.buttons then
        return
    end
    local labels = PEWorkOrderBarLabels()
    local available = (bar:GetWidth() or 455) - 16
    if available < 100 then
        available = 439
    end
    -- longer translated labels: a smaller font until they fit on the bar
    local total = 0
    local size = bar.fontSize or 12
    repeat
        total = 0
        for _, button in ipairs(bar.buttons) do
            button:SetText(labels[button.key])
            local fs = button:GetFontString()
            if fs and bar.fontFile then
                fs:SetFont(bar.fontFile, size, "")
            end
            local width = (fs and fs:GetStringWidth() or 60) + 4
            button:SetSize(width, PE_WO_BAR_HEIGHT)
            button.width = width
            total = total + width
        end
        size = size - 1
    until total + 4 * (#bar.buttons - 1) <= available or size < 8
    local gap = #bar.buttons > 1 and math.max((available - total) / (#bar.buttons - 1), 4) or 0
    local x = 8
    for _, button in ipairs(bar.buttons) do
        button:ClearAllPoints()
        button:SetPoint("LEFT", bar, "LEFT", x, 0)
        x = x + button.width + gap
    end
end

-- 15.2.6: a work order bar button's toggle from elsewhere (the trade window's Work Order button right-click):
-- "history" (History: Show / Hide) or "view" (Details: All / Key), as clicking it on the main window
function PEWorkOrderBarToggle(key)
    local bar = ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame.woBar
    if bar and bar.actions and bar.actions[key] then
        bar.actions[key]()
    else
        local view = PEGetWorkOrderView()
        if key == "history" then
            view.currentOnly = not view.currentOnly
        elseif key == "view" then
            view.short = not view.short
            view.compact = view.short
        end
        if PERefreshAllWorkOrderText then
            PERefreshAllWorkOrderText()
        end
    end
    if PEUpdateWorkOrderBar then
        PEUpdateWorkOrderBar()
    end
end

-- Made by the main window under the Customer row. Returns the bar (the work order list is anchored under it).
function PECreateWorkOrderBar(parent, anchor, barColor, fontFile, fontSize)
    -- 1 px inside the window's border on each side, so the border stays visible
    local bar = CreateFrame("Frame", "ProEnchantersWorkOrderBar", parent)
    bar:SetHeight(PE_WO_BAR_HEIGHT)
    bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 1, 0)
    bar:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", -1, 0)
    -- its colour is a texture of the window itself (like the Customer row's), so it is drawn under the border
    local bg = parent:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, 0)
    bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, 0)
    bg:SetColorTexture(unpack(barColor or { 0.09, 0.1, 0.19, 1 }))
    bar.bg = bg
    -- shown and hidden with the bar (the main window minimized hides it)
    local barShow, barHide = bar.Show, bar.Hide
    bar.Show = function(self)
        barShow(self)
        bg:Show()
    end
    bar.Hide = function(self)
        barHide(self)
        bg:Hide()
    end
    bar.buttons = {}
    bar.fontFile, bar.fontSize = fontFile, fontSize

    local actions = {
        minAll = function()
            local anyOpen = false
            for _, frameInfo in ipairs(PEOpenWorkOrdersInOrder()) do
                if not frameInfo.Frame.minimized then
                    anyOpen = true
                    break
                end
            end
            PESetAllWorkOrdersMinimized(anyOpen)
        end,
        done = function()
            PEMinimizeDoneWorkOrders()
        end,
        view = function()
            local view = PEGetWorkOrderView()
            view.short = not view.short
            view.compact = view.short -- the short view goes with compact work orders; Size can change it back
            PELayoutWorkOrders()
            PERefreshAllWorkOrderText()
        end,
        history = function()
            local view = PEGetWorkOrderView()
            view.currentOnly = not view.currentOnly
            PERefreshAllWorkOrderText()
            PEUpdateWorkOrderBar()
        end,
        size = function()
            local view = PEGetWorkOrderView()
            view.compact = not view.compact
            PELayoutWorkOrders()
        end,
    }

    bar.actions = actions
    for _, key in ipairs({ "minAll", "done", "view", "history", "size" }) do
        local button = CreateFrame("Button", nil, bar)
        button.key = key
        button:SetText(key)
        local fs = button:GetFontString()
        if fs and fontFile then
            fs:SetFont(fontFile, fontSize or 12, "")
        end
        button:SetNormalFontObject("GameFontHighlight")
        button:SetHighlightFontObject("GameFontNormal")
        button:SetScript("OnClick", function()
            actions[key]()
            -- what the button does next has changed: show the new hover help
            if GameTooltip:IsOwned(button) then
                button:GetScript("OnEnter")(button)
            end
        end)
        button:SetScript("OnEnter", function(self)
            if ProEnchantersOptions and ProEnchantersOptions["EnableTooltips"] == true then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                for i, line in ipairs(woBarTips[key]) do
                    if i == 1 then
                        GameTooltip:AddLine(line)
                    else
                        GameTooltip:AddLine(line, 1, 1, 1, true)
                    end
                end
                GameTooltip:Show()
            end
        end)
        button:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        bar.buttons[#bar.buttons + 1] = button
    end
    parent.woBar = bar
    bar:SetScript("OnSizeChanged", function()
        PEUpdateWorkOrderBar()
    end)
    PEUpdateWorkOrderBar()
    return bar
end

-- The Settings row "Move your trade partner's work order to the top": its text (the checkbox is anchored to it)
function PECreateTradeTargetToTopSetting(scrollChild, below, fontObject)
    local header = scrollChild:CreateFontString(nil, "OVERLAY")
    header:SetFontObject(fontObject or GameFontHighlight)
    header:SetPoint("TOPLEFT", below, "TOPLEFT", 0, -30)
    header:SetText("Move your trade partner's work order to the top (most recently traded first)?")
    local cb = CreateFrame("CheckButton", nil, scrollChild, "ChatConfigCheckButtonTemplate")
    cb:SetPoint("LEFT", header, "RIGHT", 10, 0)
    cb:SetSize(24, 24)
    cb:SetHitRectInsets(0, 0, 0, 0)
    cb:SetChecked(ProEnchantersOptions["TradeTargetToTop"] == true)
    cb:SetScript("OnClick", function(self)
        ProEnchantersOptions["TradeTargetToTop"] = self:GetChecked() and true or false
        PELayoutWorkOrders()
    end)
    header.checkbox = cb
    return header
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

-- ---------------------------------------------------------------------------
-- 15.2.7: the "Prof Link" button at the left end of the Enchants window's title bar, and its message,
-- Settings > Messages > "Prof Link Msg:" (default "PROFLINK"). It goes out the way Shift+Click on an enchant
-- sends a line: to the party or raid when the focused customer is in your group, otherwise as a whisper to them.
-- CUSTOMER is their name; PROFLINK, PROFLINKALT, LOCATION and MAPPIN are filled in when it is sent.
-- ---------------------------------------------------------------------------
PE_PROF_LINK_DEFAULT = "PROFLINK"

function PEProfLinkTemplate()
    local template = ProEnchantersOptions and ProEnchantersOptions["ProfLinkMsg"]
    if type(template) ~= "string" or strtrim(template) == "" then
        return PE_PROF_LINK_DEFAULT
    end
    return template
end

function PEProfLinkMessage(customerName)
    local text = PEProfLinkTemplate()
    if string.find(text, "CUSTOMER", 1, true) then
        local shown = tostring(customerName or "")
        shown = CapFirstLetter(string.gsub(shown, "%-.*", ""))
        text = string.gsub(text, "CUSTOMER", (string.gsub(shown, "%%", "%%%%")))
    end
    return text
end

-- Sends it to a player (the right-click menu's Prof Link Msg), or to the customer in the Customer box (the button).
-- Returns where it went ("WHISPER", "PARTY", "RAID") or nil.
function PESendProfLink(name)
    local box = ProEnchantersCustomerNameEditBox
    local customerName
    if type(name) == "string" and name ~= "" then
        customerName = name -- with a realm when it has one: needed to whisper a player from another realm
    else
        customerName = CapFirstLetter(string.lower(strtrim((box and box:GetText()) or "")))
    end
    local msg = PEProfLinkMessage(customerName)
    -- no Enchanting link known yet: the line would go out without it
    local plain = string.gsub(msg, "PROFLINKALT2?", "")
    local link = ProEnchantersCharOptions and ProEnchantersCharOptions["EnchantingProfessionLink"]
    if string.find(plain, "PROFLINK", 1, true) and (type(link) ~= "string" or link == "") then
        print("|cFF800080ProEnchanters|r: Prof Link: open your Enchanting window once on this character first, so the addon has your profession link.")
        return nil
    end
    local inGroup = IsInGroup and IsInGroup()
    local channel
    if ProEnchantersOptions["WhisperMats"] == true and customerName ~= "" then
        SendChatMessage(msg, "WHISPER", nil, customerName)
        channel = "WHISPER"
    elseif customerName ~= "" and CheckIfPartyMember(customerName) == true then
        channel = IsInRaid() and "RAID" or "PARTY"
        SendChatMessage((string.gsub(customerName, "%-.*", "")) .. ": " .. msg, channel)
    elseif customerName ~= "" then
        SendChatMessage(msg, "WHISPER", nil, customerName)
        channel = "WHISPER"
    elseif inGroup then
        channel = IsInRaid() and "RAID" or "PARTY"
        SendChatMessage(msg, channel)
    else
        print("|cFF800080ProEnchanters|r: Prof Link: put a customer in the Customer box (or be in a group) to send your profession link.")
        return nil
    end
    -- the customer has had a message from you: no invite whispers on top of it for a while
    if customerName ~= "" then
        PEMarkRecentlyWhispered(customerName)
    end
    return channel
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
    -- (15.2.2) the amount, in copper: PEdoTrade takes it off the gold they paid in this trade
    return totalAmt
end


-- ============================================================================
-- THANK YOU MESSAGES
-- Settings > Messages > "Debounce thank you messages..." (ProEnchantersOptions["DebounceThankyous"],
-- off by default). Off: the emote and the thank you go out on every tipped trade, as before.
-- On: each customer gets their own timer ("Debounce Timer (seconds)", 7 by default). Every trade with that customer (tipped or not)
-- while a thank you is waiting restarts it, and the tips add up, so a customer who tips 3 times in a row
-- gets ONE emote and ONE message with the total. Other customers' timers are separate, so one customer
-- never holds up another's thank you. Gold logging is not delayed, only the emote and the message.
-- Whisper or party/raid is decided when the message goes out (left the party meanwhile = whisper).
-- ============================================================================
PE_THANKS_DEBOUNCE_SECONDS = 7 -- the default
PE_THANKS_DEBOUNCE_MIN, PE_THANKS_DEBOUNCE_MAX = 1, 300

-- The "Debounce Timer (seconds)" setting, kept between 1 and 300 (7 when not set)
function PEThanksDebounceSeconds()
    local seconds = tonumber(ProEnchantersOptions and ProEnchantersOptions["DebounceSeconds"])
    if not seconds then
        return PE_THANKS_DEBOUNCE_SECONDS
    end
    return math.min(math.max(math.floor(seconds), PE_THANKS_DEBOUNCE_MIN), PE_THANKS_DEBOUNCE_MAX)
end
local PEPendingThanks = {} -- [lower-case name] = { who = name as traded, total = copper, token = n }

-- "12g, 3s, 50c" or the client's own "12 Gold, 3 Silver, 50 Copper"
local function PEFormatTip(copper)
	if ProEnchantersOptions["SimplifyTips"] == true then
		local tip = ""
		local gold = floor(copper / 1e4)
		local silver = floor(copper / 100 % 100)
		local copperLeft = copper % 100
		if copperLeft > 0 then
			tip = tostring(copperLeft) .. "c"
		end
		if silver > 0 then
			tip = (tip == "") and (tostring(silver) .. "s") or (tostring(silver) .. "s, " .. tip)
		end
		if gold > 0 then
			tip = (tip == "") and (tostring(gold) .. "g") or (tostring(gold) .. "g, " .. tip)
		end
		return tip
	end
	return tostring(PEGetCoinText(copper))
end

-- The tip emote and thank you message for one amount (the same as PEdoTrade always sent)
function PESendThankYou(who, copper)
	if not who or who == "" then
		return
	end
	if ProEnchantersOptions["TipMsg"] then
		local tip = PEFormatTip(copper)
		local tipMsg = ProEnchantersOptions["TipMsg"]
		local capPlayerName = CapFirstLetter(who)
		-- function replacements keep a "%" in a name or amount literal
		local newTipMsg1 = string.gsub(tipMsg, "CUSTOMER", function() return capPlayerName end)
		local newTipMsg2 = string.gsub(newTipMsg1, "MONEY", function() return tip end)
		DoEmote(ProEnchantersOptions["TipEmote"], who)
		if tipMsg ~= "" then
			if ProEnchantersOptions["AlwaysWhisperThanks"] == true then
				SendChatMessage(newTipMsg2, "WHISPER", nil, who)
			elseif CheckIfPartyMember(who) == true then
				SendChatMessage(newTipMsg2, IsInRaid() and "RAID" or "PARTY")
			else
				SendChatMessage(newTipMsg2, "WHISPER", nil, who)
			end
		end
	else
		DoEmote(ProEnchantersOptions["TipEmote"], who)
		local tip = tostring(PEGetCoinText(copper))
		local capPlayerName = CapFirstLetter(who)
		if CheckIfPartyMember(who) == true then
			SendChatMessage("Thanks for the " .. tip .. " tip " .. capPlayerName .. " <3",
				IsInRaid() and "RAID" or "PARTY")
		else
			SendChatMessage("Thanks for the " .. tip .. " tip " .. capPlayerName .. " <3", "WHISPER", nil, who)
		end
	end
end

-- check: debouncing is on (ProEnchantersOptions["DebounceThankyous"] == true).
-- copper > 0: a tip to thank for. copper == 0: a trade without a tip, which only pushes back a
-- thank you that is already waiting for this customer.
function PEDebounce(check, who, copper)
	copper = tonumber(copper) or 0
	if not who or who == "" then
		return
	end
	local key = string.lower(who)
	local pending = PEPendingThanks[key]
	if not check and not pending then
		-- debouncing off: thank them right away, as before
		if copper > 0 then
			PESendThankYou(who, copper)
		end
		return
	end
	if not pending then
		if copper <= 0 then
			return -- nothing waiting and nothing to thank for
		end
		pending = { who = who, total = 0, token = 0 }
		PEPendingThanks[key] = pending
	end
	pending.who = who
	pending.total = pending.total + copper
	pending.token = pending.token + 1
	local token = pending.token
	C_Timer.After(PEThanksDebounceSeconds(), function()
		local current = PEPendingThanks[key]
		if current ~= pending or current.token ~= token then
			return -- another trade restarted the timer
		end
		PEPendingThanks[key] = nil
		local ok, err = pcall(PESendThankYou, current.who, current.total)
		if not ok and ProEnchantersOptions["DebugLevel"] == 88 then
			print("ProEnchanters: the thank you message could not be sent: " .. tostring(err))
		end
	end)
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

        -- Add Expense. 15.2.2: only the gold above the expense is a tip. The customer paying you back for
        -- mats you bought (20g in, 13g expense) tipped 7g: Gold/Hr, Last Tip, Session Tips, the time since the
        -- last tip, "Customers that tipped", the gold log and the thank you all use that.
        local expenseCopper = 0
        if expense ~= "" then
            expenseCopper = tonumber(PETradeExpense(expense, customerName)) or 0
        end
        local tipCopper = math.max(0, TargetMoney - expenseCopper)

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
            PERecordTrade(tipCopper, customerGotEnchant)
            PERecordCustomerTrade(customerName, tipCopper, customerGotEnchant)
            if expenseCopper > TargetMoney then
                -- an expense they did not pay back: your cost, off Gold/Hr like a manual expense (not a tip)
                PERecordGold(TargetMoney - expenseCopper)
            end
        end

        if TargetMoney > 0 or expenseCopper > 0 then
            if TargetMoney > 0 then
                AddTradeLine(customerName, YELLOW .. "IN: " .. ColorClose .. PEGetCoinText(TargetMoney))
                PEGoldTraded = PEGoldTraded + TargetMoney
                UpdateTradeHistory(customerName)
            end
            if OnTheClock == true then
                if ProEnchantersLog[customerName] == nil then --ProEnchantersSessionLog
                    ProEnchantersLog[customerName] = {}
                end
                if ProEnchantersSessionLog[customerName] == nil then --ProEnchantersSessionLog
                    ProEnchantersSessionLog[customerName] = {}
                end
                -- the gold log: what came in, and the expense off it, like a manual expense
                if TargetMoney > 0 then
                    table.insert(ProEnchantersLog[customerName], TargetMoney) -- Add new line to add to a temporary table for current session as well -- add to Helper_Cata, check text added in main window
                    table.insert(ProEnchantersSessionLog[customerName], TargetMoney)
                end
                if expenseCopper > 0 then
                    table.insert(ProEnchantersLog[customerName], -expenseCopper)
                    table.insert(ProEnchantersSessionLog[customerName], -expenseCopper)
                end
                -- Thank you message and emote, right away or debounced (see PEDebounce): for the tip only
                if tipCopper > 0 then
                    PEDebounce(ProEnchantersOptions["DebounceThankyous"] == true, PEtradeWho, tipCopper)
                end
            end
            ProEnchantersGoldFrame.goldLogEditBox:SetText(PEGoldSessionLogText())
        end
        if not (tipCopper > 0 and OnTheClock == true) then
            -- a trade without a tip: if a thank you is waiting for this customer, it waits 5 more seconds
            PEDebounce(ProEnchantersOptions["DebounceThankyous"] == true, PEtradeWho, 0)
        end

        if ItemsTraded == true then
            -- Items changed hands, so they need an open work order to land in. The customer's work
            -- order can be closed (X or Finish All) while the trade window is still open; without this
            -- the IN lines would show in the history but the mats would be held on no work order.
            PEEnsureOpenWorkOrder(customerName)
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
    PETradeLockReset = false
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
-- After both accepted, nobody shows as accepted any more. That happens as the window empties when the trade
-- goes through, but also when the trade did not go through (one of them changed the gold or an item just as
-- the other accepted). Someone accepting again after that means the trade is still open: it is read again,
-- so a tip changed from 1g to 3g is logged and thanked as 3g.
PETradeLockReset = false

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

-- How long the whisper delay and the invite delay last, in minutes (Settings > Invites, 3 by default)
PE_DELAY_CHOICES = { 1, 2, 3, 5, 10, 15, 30 }

function PEDelayMinutes(option)
    local minutes = tonumber(ProEnchantersOptions and ProEnchantersOptions[option])
    for _, choice in ipairs(PE_DELAY_CHOICES) do
        if choice == minutes then
            return minutes
        end
    end
    return 3
end

-- The dropdown's items ("1", "2", "3", ...)
function PEDelayChoiceTexts()
    local texts = {}
    for _, choice in ipairs(PE_DELAY_CHOICES) do
        table.insert(texts, tostring(choice))
    end
    return texts
end

function PESetDelayMinutes(option, value)
    local minutes = tonumber(value)
    for _, choice in ipairs(PE_DELAY_CHOICES) do
        if choice == minutes then
            ProEnchantersOptions[option] = minutes
            return minutes
        end
    end
    return PEDelayMinutes(option)
end

-- Check for Recent Msg - timepassed is 10 seconds, GetTime is seconds.miliseconds (60.100)
-- timepassed in seconds, add 10 seconds, compare current time in seconds
-- Names are compared without case or realm ("Effin Sham", "effin sham" and "effin sham-Realm" are the same),
-- the list is saved under the different spellings the invite messages use.
-- The delay is the "Whisper delay (minutes)" setting (3 by default).
function CheckRecentlyWhispered(name)

        if ProEnchantersOptions["recentwhisperscheck"] ~= true then
            return false
        end

        local key = PEIgnoreKey(name)
        if key == "" then
            return false
        end
        for playername, timesent in pairs(ProEnchantersOptions["recentwhispers"]) do
            if PEIgnoreKey(playername) == key and (GetTime() < timesent + PEDelayMinutes("RecentWhispersMinutes") * 60) then
                return true
            end
        end
    return false
end

-- "Enable a delay between inviting the same potential customer" (Settings > Invites, off by default):
-- with Auto Invite on, a player the addon invited from a chat trigger (trade, yell, say, the other channels,
-- Enchant Specific Triggers) is not invited from chat again until the "Invite delay (minutes)" has passed.
-- Joining your group ends it at once, so a customer who leaves and asks again later is invited again.
-- Whisper invites, Question Triggers, pop ups and right-click invites are never held back, and do not start it.
-- Kept for this session only, like the whisper delay.
PERecentAutoInvites = PERecentAutoInvites or {}

function PEMarkAutoInvited(name)
    local key = PEIgnoreKey(name)
    if key ~= "" then
        PERecentAutoInvites[key] = GetTime()
    end
end

function PEClearAutoInviteDelay(name)
    local key = PEIgnoreKey(name)
    if key ~= "" then
        PERecentAutoInvites[key] = nil
    end
end

-- Seconds left before this player can be invited from chat again, or nil (setting off, or not delayed)
function PEAutoInviteDelayLeft(name)
    if not ProEnchantersOptions or ProEnchantersOptions["InviteDelayCheck"] ~= true then
        return nil
    end
    local key = PEIgnoreKey(name)
    local invitedAt = key ~= "" and PERecentAutoInvites[key]
    if not invitedAt then
        return nil
    end
    local left = invitedAt + PEDelayMinutes("RecentInvitesMinutes") * 60 - GetTime()
    if left > 0 then
        return left
    end
    PERecentAutoInvites[key] = nil
    return nil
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
--
-- ProEnchantersOptions.addoninvited remembers the players the addon has dealt with, so it can tell an
-- addon invite (auto invite, the pop up's Invite, an invite word whisper, the work order and context menu
-- Invite buttons) from one made with the game's own invite:
--   [key] = { type = "invitemessage" | "whisperinvite" | "msgsent" | ..., invitedAt = time() of the addon's
--             invite, or nil when the addon only whispered them }
--   key: the name in lower case without "-Realm", so "Tree Boggler", "tree boggler" and
--   "Tree Boggler-Realm" are the same player whichever part of the addon or the game wrote it.
-- The type is what the invite and failed-invite whispers use. invitedAt is what the welcome message uses
-- ("Do not send a welcome message to manually invited players"): an addon invite counts for
-- PE_ADDON_INVITE_TTL seconds, long enough for the game's invite to be accepted or run out.
PE_ADDON_INVITE_TTL = 300

function PEAddonInviteKey(name)
    if type(name) ~= "string" then
        return nil
    end
    local key = string.lower(strtrim((string.gsub(name, "%-.*", ""))))
    return key ~= "" and key or nil
end

local function PEAddonInvitedTable()
    if type(ProEnchantersOptions.addoninvited) ~= "table" then
        ProEnchantersOptions.addoninvited = {}
    end
    return ProEnchantersOptions.addoninvited
end

-- The entry for a player; entries saved by older versions (a plain type string) become tables
local function PEAddonInvitedEntry(name)
    local key = PEAddonInviteKey(name)
    if not key then
        return nil
    end
    local list = PEAddonInvitedTable()
    local entry = list[key]
    if type(entry) == "string" then
        entry = { type = entry }
        list[key] = entry
    elseif type(entry) ~= "table" then
        entry = nil
    end
    return entry, key
end

function RemoveFromAddonInvited(name)
    local key = PEAddonInviteKey(name)
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("Checking to remove " .. tostring(name) .. " from addon invited table")
    end
    if key then
        PEAddonInvitedTable()[key] = nil
    end
end

-- Remembers a player. invited = true when the addon sent them a party invite (not only a whisper).
-- An entry that is already there keeps its type, so a second invite does not whisper the invite message again.
function AddToAddonInvited(name, invtype, invited)
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("adding " .. tostring(name) .. " to addon invited table")
    end
    local entry, key = PEAddonInvitedEntry(name)
    if not key then
        return
    end
    if not entry then
        entry = { type = invtype or "customerinvite" }
        PEAddonInvitedTable()[key] = entry
    end
    if invited then
        -- the invite message went out for an earlier invite they did not accept (declined, missed, or it ran out):
        -- this new invite gets its own message again. Only a second invite within PE_INVITE_MSG_WINDOW seconds
        -- keeps "msgsent" (no second message for the same invite); the whisper delay still applies as always.
        -- Before 15.1.6 "msgsent" stayed until they joined, so a customer asking again got invited without the message.
        local earlier = entry.invitedGT
        local sameInvite = earlier and GetTime() >= earlier and GetTime() - earlier <= (PE_INVITE_MSG_WINDOW or 60)
        if entry.type == "msgsent" and not sameInvite then
            entry.type = invtype or "customerinvite"
        end
        entry.invitedAt = time()
        entry.invitedGT = GetTime() -- for PEAddonInviteFresh
        -- this invite's type decides its whisper (a whispered "inv" gets none), unless the message already went out
        if invtype and entry.type ~= "msgsent" then
            entry.type = invtype
        end
        PENoteInviteTry(name) -- so a "can't find player" answer can be matched to this invite
    end
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print(tostring(name) .. " added with reason " .. tostring(entry.type))
    end
end

-- The invite the game just confirmed ("You have invited X", "X is already in a group") is one the addon sent
-- a moment ago. An older one is not: an invite whisper that was held back (recently whispered) is dropped, not
-- sent minutes later when the player is invited again some other way.
PE_INVITE_MSG_WINDOW = 60
function PEAddonInviteFresh(name)
    local entry = PEAddonInvitedEntry(name)
    local at = entry and entry.invitedGT
    if not at then
        return false
    end
    local now = GetTime()
    return now >= at and now - at <= PE_INVITE_MSG_WINDOW
end

function UpdateAddonInvited(name, invtype)
    if ProEnchantersOptions["DebugLevel"] == 50 then
        print("updating " .. tostring(name) .. " with invtype " .. tostring(invtype))
    end
    local entry = PEAddonInvitedEntry(name)
    if entry then
        entry.type = invtype or "customerinvite"
    elseif ProEnchantersOptions["DebugLevel"] == 50 then
        print(tostring(name) .. " not found")
    end
end

-- At login: drop what is too old to matter (the list used to be emptied on every login and /reload,
-- so an invite sent right before a /reload no longer loses its welcome message)
function ClearAllAddonInvited()
    local list = PEAddonInvitedTable()
    local now = time()
    for key, entry in pairs(list) do
        if type(entry) ~= "table" or not entry.invitedAt or now - entry.invitedAt > 3600 then
            list[key] = nil
        end
    end
end

-- true and the entry's type when the addon knows this player (any type)
function CheckIfAddonInvited(name)
    local entry = PEAddonInvitedEntry(name)
    if entry then
        if ProEnchantersOptions["DebugLevel"] == 50 then
            print(tostring(name) .. " found, returning true with type " .. tostring(entry.type))
        end
        return true, entry.type
    end
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print(tostring(name) .. " not found, returning false")
    end
    return false
end

-- Did the addon itself send this player a party invite in the last PE_ADDON_INVITE_TTL seconds?
function PEWasAddonInvited(name)
    local entry = PEAddonInvitedEntry(name)
    return entry ~= nil and entry.invitedAt ~= nil and time() - entry.invitedAt <= PE_ADDON_INVITE_TTL
end

-- ---------------------------------------------------------------------------
-- Rulesets and players who can't be invited (LayerCake relayed chat)
--
-- WoW Forever's PvP (14), PvE (15), Roleplay (16) and Roleplay PvP (18) servers share hidden custom channels,
-- so LayerCake hears Trade from all of them. Players on another ruleset can't be invited or whispered.
-- LayerCake 0.98+ puts the relayer's ruleset on every relayed line ("U4709@15"); older versions don't, but
-- say it in their pings, so it is learned per relaying player.
-- An addon invite the game answers with "Cannot find player" / "No player named ..." marks that player for
-- 30 minutes: their relayed requests are skipped instead of inviting them again every time they repeat it.
-- Nothing here touches the ignore lists.
-- ---------------------------------------------------------------------------
PE_RULESET_NAMES = { [14] = "PvP", [15] = "PvE", [16] = "Roleplay", [18] = "Roleplay PvP" }
PE_UNREACHABLE_SECONDS = 1800    -- how long a player the game couldn't find is skipped (relayed lines only)
PE_INVITE_FAIL_WINDOW = 15       -- a "can't find" message this soon after our invite belongs to that invite
PEInviteTries = {}               -- key -> time of our last party invite to them
PEUnreachable = {}               -- key -> time the game said they can't be found
PERelayerRuleset = {}            -- lowercase relaying player -> ruleset number (from their lines and pings)
PERelayOrigins = {}              -- key -> time their request last reached us through a relay

function PEMyRuleset()
    if PEMyRulesetCached then
        return PEMyRulesetCached
    end
    if C_GameRules and type(C_GameRules.GetCurrentGameModeRecordID) == "function" then
        local ok, id = pcall(C_GameRules.GetCurrentGameModeRecordID)
        id = ok and tonumber(id) or nil
        if id and id > 0 then
            PEMyRulesetCached = id
            return id
        end
    end
    return nil
end

function PERulesetName(mode)
    mode = tonumber(mode)
    return (mode and PE_RULESET_NAMES[mode]) or (mode and ("ruleset " .. mode)) or "?"
end

-- Remembers which ruleset a relaying player is on
function PENoteRelayerRuleset(relayer, mode)
    mode = tonumber(mode)
    if type(relayer) ~= "string" or relayer == "" or not mode or mode <= 0 then
        return
    end
    PERelayerRuleset[string.lower((string.gsub(relayer, "%-.*", "")))] = mode
end

-- A LayerCake ping or hello says which ruleset its sender is on:
--   PNG~layer~level~class~zone~trade~version~ruleset   and   IDL~version~ruleset
function PELearnLayerCakeRuleset(payload, sender)
    if type(payload) ~= "string" then
        return
    end
    local tag = string.sub(payload, 1, 4)
    if tag == "PNG~" then
        local _, _, _, _, _, _, _, mode = strsplit("~", payload)
        PENoteRelayerRuleset(sender, mode)
    elseif tag == "IDL~" then
        local _, _, mode = strsplit("~", payload)
        PENoteRelayerRuleset(sender, mode)
    end
end

-- The ruleset a relayed line comes from: the "@15" on its layer field, or else what its relayer told us before.
-- Returns nil when it can't be told (then the line is kept, like LayerCake does).
function PELayerCakeLineRuleset(layerField, relayer)
    local mode = type(layerField) == "string" and tonumber(string.match(layerField, "@(%d+)$")) or nil
    if mode then
        PENoteRelayerRuleset(relayer, mode)
        return mode
    end
    if type(relayer) == "string" then
        return PERelayerRuleset[string.lower((string.gsub(relayer, "%-.*", "")))]
    end
    return nil
end

-- true (and the reason) when a relayed line can't lead to a customer: another ruleset, or another faction.
-- Other addons sharing LayerCake's channels may add the faction to the zone: "Orgrimmar@6948:horde".
function PELayerCakeLineUnreachable(layerField, zone, relayer)
    local mine = PEMyRuleset()
    local theirs = PELayerCakeLineRuleset(layerField, relayer)
    if mine and theirs and mine ~= theirs then
        return true, "from the " .. PERulesetName(theirs) .. " ruleset (you are on " .. PERulesetName(mine) .. ")"
    end
    if type(zone) == "string" and string.find(zone, "@", 1, true) then
        local extra = string.match(zone, "@(.*)$")
        local fac = extra and string.match(string.lower(extra), "(%a+)$")
        local myFaction = UnitFactionGroup and string.lower(UnitFactionGroup("player") or "") or ""
        if (fac == "horde" or fac == "alliance") and myFaction ~= "" and fac ~= myFaction then
            return true, "from the other faction"
        end
    end
    return false
end

function PENoteInviteTry(name)
    local key = PEAddonInviteKey(name)
    if key then
        PEInviteTries[key] = GetTime()
    end
end

function PENoteRelayOrigin(name)
    local key = PEAddonInviteKey(name)
    if key then
        PERelayOrigins[key] = GetTime()
    end
end

function PEIsUnreachable(name)
    local key = PEAddonInviteKey(name)
    local at = key and PEUnreachable[key]
    if not at then
        return false
    end
    if GetTime() - at > PE_UNREACHABLE_SECONDS then
        PEUnreachable[key] = nil
        return false
    end
    return true
end

-- Heard in a real channel or a whisper: they can be reached after all
function PEClearUnreachable(name)
    local key = PEAddonInviteKey(name)
    if key then
        PEUnreachable[key] = nil
    end
end

-- "Cannot find player '%s'." / "No player named '%s' is currently playing." as patterns that capture the name
local function PEPlayerNotFoundPatterns()
    local out = {}
    local templates = {
        ERR_BAD_PLAYER_NAME_S or "Cannot find player '%s'.",
        ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing.",
    }
    for _, t in ipairs(templates) do
        if type(t) == "string" and string.find(t, "%s", 1, true) then
            local p = string.gsub(t, "([%(%)%.%[%]%+%-%*%?%^%$])", "%%%1")
            p = string.gsub(p, "%%s", "(.+)")
            out[#out + 1] = "^" .. p .. "$"
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Reachability check before a LayerCake relayed request becomes an invite or a pop up
--
-- A hidden addon whisper is sent to the player first (nobody sees it: no addon listens to this prefix).
-- If they can't be reached (another ruleset, the other faction, offline) the game answers at once with
-- "No player named '...' is currently playing."; that line is hidden from chat and the request is dropped.
-- No answer within PE_PROBE_WAIT seconds means they can be reached: the invite or pop up goes ahead.
-- Unlike /who there is no cooldown. Players confirmed reachable are not checked again for 5 minutes.
-- ---------------------------------------------------------------------------
PE_PROBE_PREFIX = "PEProbe"
PE_PROBE_WAIT = 1.5             -- seconds to wait for "No player named ..."
PE_PROBE_RETRY = 1              -- the game refused to send (too many addon messages): try again after this
PE_PROBE_TRIES = 5
PE_REACHABLE_SECONDS = 300      -- a confirmed player is not checked again for this long
PEProbes = {}                   -- key -> { request = {...}, sentAt = time } while waiting for the answer
PEReachable = {}                -- key -> time they were confirmed reachable
PEProbeFailed = {}              -- key -> time the game said "no such player" to our check (hides that line)

local function PEProbeDebug(text)
    if ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 99 then
        print("Reachability check: " .. text)
    end
end

local function PEProbeFinish(request)
    if ProEnchantersCharOptions and ProEnchantersCharOptions["PauseInvites"] == true then
        return -- paused while we were checking
    end
    if PEIsIgnoredPlayer(request[2] or request[1]) then
        PEProbeDebug(tostring(request[2]) .. " was added to the Ignored Players list while being checked, no invite")
        return
    end
    PEPotentialCustomerInvite(request[1], request[2], request[3], request[4])
end

-- Sends the hidden whisper; true if the game took it
local function PEProbeSend(name)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then
        return nil -- this client can't check
    end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, PE_PROBE_PREFIX, "?", "WHISPER", name)
    -- older clients return nothing or true, newer ones 0 (Enum.SendAddonMessageResult.Success)
    return ok and (result == nil or result == true or result == 0)
end

-- Used instead of PEPotentialCustomerInvite for requests relayed by LayerCake
function PEProbeThenInvite(author3, author2, msg, msgtype)
    local key = PEAddonInviteKey(author2)
    if not key then
        return
    end
    if PEIsIgnoredPlayer(author2) then
        return -- 15.2.7: no hidden check whisper to an ignored player either
    end
    local request = { author3, author2, msg, msgtype }
    if PEIsUnreachable(author2) then
        return
    end
    if ProEnchantersCharOptions and ProEnchantersCharOptions["AutoInvite"] == true and PEAutoInviteDelayLeft(author2) then
        PEProbeFinish(request) -- held back by the invite delay: only logged, no need to check them
        return
    end
    local confirmed = PEReachable[key]
    if confirmed and GetTime() - confirmed <= PE_REACHABLE_SECONDS then
        PEProbeFinish(request)
        return
    end
    local probe = PEProbes[key]
    if probe then
        probe.request = request -- already checking them: the newest request is the one used
        return
    end
    probe = { request = request, tries = 0 }
    PEProbes[key] = probe
    local function attempt()
        if PEProbes[key] ~= probe then
            return
        end
        probe.tries = probe.tries + 1
        local sent = PEProbeSend(author2)
        if sent == nil or (not sent and probe.tries >= PE_PROBE_TRIES) then
            -- can't check (old client, or the game keeps refusing): behave as before this check existed
            PEProbes[key] = nil
            PEProbeDebug("could not check " .. author2 .. ", going ahead")
            PEProbeFinish(probe.request)
            return
        end
        if not sent then
            C_Timer.After(PE_PROBE_RETRY, attempt)
            return
        end
        probe.sentAt = GetTime()
        C_Timer.After(PE_PROBE_WAIT, function()
            if PEProbes[key] ~= probe then
                return -- the game said they can't be found
            end
            PEProbes[key] = nil
            PEReachable[key] = GetTime()
            PEProbeDebug(author2 .. " can be reached")
            PEProbeFinish(probe.request)
        end)
    end
    attempt()
end

-- Called with the name from a "no such player" line: true if it answers one of our checks
local function PEProbeAnswered(name)
    local key = PEAddonInviteKey(name)
    local probe = key and PEProbes[key]
    if not (probe and probe.sentAt) then
        return false
    end
    PEProbes[key] = nil
    PEReachable[key] = nil
    PEUnreachable[key] = GetTime()
    PEProbeFailed[key] = GetTime()
    RemoveFromAddonInvited(name)
    PEProbeDebug(name .. " can't be reached (another ruleset, the other faction, or offline): request dropped")
    return true
end

-- Chat filter: hide the game's "No player named ..." line when it answers one of our checks
function PEProbeChatFilter(_, _, text)
    if type(text) ~= "string" then
        return false
    end
    PENotFoundPatterns = PENotFoundPatterns or PEPlayerNotFoundPatterns()
    for _, pat in ipairs(PENotFoundPatterns) do
        local name = string.match(text, pat)
        if name then
            local key = PEAddonInviteKey(name)
            if key and ((PEProbes[key] and PEProbes[key].sentAt)
                    or (PEProbeFailed[key] and GetTime() - PEProbeFailed[key] <= 5)) then
                return true
            end
            return false
        end
    end
    return false
end
if ChatFrame_AddMessageEventFilter then
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", PEProbeChatFilter)
end

-- A system message saying a player we just invited can't be found: skip their relayed requests for a while
function PEHandlePlayerNotFound(text)
    if type(text) ~= "string" then
        return false
    end
    PENotFoundPatterns = PENotFoundPatterns or PEPlayerNotFoundPatterns()
    for _, pat in ipairs(PENotFoundPatterns) do
        local name = string.match(text, pat)
        if name then
            if PEProbeAnswered(name) then
                return true
            end
            local key = PEAddonInviteKey(name)
            local tried = key and PEInviteTries[key]
            if tried and GetTime() - tried <= PE_INVITE_FAIL_WINDOW then
                PEInviteTries[key] = nil
                local first = not PEIsUnreachable(name)
                PEUnreachable[key] = GetTime()
                RemoveFromAddonInvited(name)
                local viaRelay = PERelayOrigins[key] and GetTime() - PERelayOrigins[key] <= 600
                if first and viaRelay then
                    print("|cFF800080ProEnchanters|r: " .. name ..
                        " can't be invited from here (another ruleset, or offline). Their requests relayed by LayerCake are skipped for the next 30 minutes.")
                end
                return true
            end
            return false
        end
    end
    return false
end

do
    local PENotFoundFrame = CreateFrame("Frame")
    PENotFoundFrame:RegisterEvent("CHAT_MSG_SYSTEM")
    pcall(PENotFoundFrame.RegisterEvent, PENotFoundFrame, "UI_ERROR_MESSAGE")
    PENotFoundFrame:RegisterEvent("CHAT_MSG_WHISPER")
    PENotFoundFrame:SetScript("OnEvent", function(self, event, a, b)
        if event == "CHAT_MSG_WHISPER" then
            PEClearUnreachable(b) -- they whispered us, so they can be reached
        elseif event == "UI_ERROR_MESSAGE" then
            PEHandlePlayerNotFound(type(b) == "string" and b or a)
        else
            PEHandlePlayerNotFound(a)
        end
    end)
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
            print("Invalid number, setting volume to 100 percent. Please choose between 1 and 100 next time")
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
        local shownGroups = {} -- your party line logged under several customers is shown once here
        if ProEnchantersMsgLogHistory["orderedTimes"][1] then
            for i = #ProEnchantersMsgLogHistory["orderedTimes"], 1, -1 do
                -- Msg creation
                local loggedTime = ProEnchantersMsgLogHistory["orderedTimes"][i]
                local groupID = ProEnchantersMsgLogHistory["timesTables"][loggedTime]["group"]
                if groupID and shownGroups[groupID] then
                    -- already shown
                else
                if groupID then shownGroups[groupID] = true end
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

                local fullentry = PEFormatMsgLogLine(ProEnchantersMsgLogHistory["timesTables"][loggedTime], timeentry, capitalizedName, line, msgtype)
                table.insert(fulltext, fullentry)
                end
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

                local fullentry = PEFormatMsgLogLine(ProEnchantersMsgLogHistory["timesTables"][loggedTime], timeentry, capitalizedName, line, msgtype)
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

-- One Msg Log line. Your own lines: "To [Bob]: ..." for a whisper you sent him, "[Party] [You]: ..." for your
-- party or raid line (entry.speaker is your name).
function PEFormatMsgLogLine(entry, timeentry, capitalizedName, line, msgtype)
    local function link(kind)
        return "|Haddon:ProEnchanters:msglog:" .. kind .. ":" .. capitalizedName .. ":1234|h[" .. capitalizedName .. "]|h|r"
    end
    if msgtype == "whisper" then
        return timeentry .. ORCHID .. link("whisper") .. ORCHID .. " whispers: " .. line .. ColorClose
    elseif msgtype == "whisperto" then
        return timeentry .. ORCHID .. "To " .. link("whisper") .. ORCHID .. ": " .. line .. ColorClose
    elseif msgtype == "party" then
        return timeentry .. CORNFLOWERBLUE .. "[Party] " .. ColorClose .. CORNFLOWERBLUE .. link("party") .. CORNFLOWERBLUE .. ": " .. line .. ColorClose
    elseif msgtype == "partyme" then
        return timeentry .. CORNFLOWERBLUE .. "[Party] [" .. tostring(entry and entry.speaker or "You") .. "]: " .. line .. ColorClose
    elseif msgtype == "raid" then
        return timeentry .. ORANGERED .. "[Raid] " .. ColorClose .. ORANGERED .. link("raid") .. ORANGERED .. ": " .. line .. ColorClose
    elseif msgtype == "raidme" then
        return timeentry .. ORANGERED .. "[Raid] [" .. tostring(entry and entry.speaker or "You") .. "]: " .. line .. ColorClose
    elseif msgtype == "say" then
        return timeentry .. WHITE .. link("say") .. " says: " .. line
    elseif msgtype == "yell" then
        return timeentry .. CRIMSON .. link("yell") .. CRIMSON .. " yells: " .. line .. ColorClose
    elseif msgtype == "invitemessage" then
        return timeentry .. ORANGE .. link("invitemessage") .. ORANGE .. " triggered invite: " .. line .. ColorClose
    end
    return timeentry .. WHITE .. link("unknown") .. ": " .. line
end

-- Is this name you? (your whole name, with or without realm; WoW Forever's UnitName gives the first name only)
function PEIsMyName(name)
    if PEQuestionIsMe then
        return PEQuestionIsMe(name)
    end
    local key = PEIgnoreKey(name)
    local first, last = UnitName("player")
    local mine = { first, GetUnitName and GetUnitName("player", true) }
    if type(first) == "string" and type(last) == "string" and last ~= "" then
        mine[#mine + 1] = first .. " " .. last
    end
    for _, n in pairs(mine) do
        if key ~= "" and PEIgnoreKey(n) == key then
            return true
        end
    end
    return false
end

-- Your own party or raid line: logged under each customer in the group (an open work order, or invited by the
-- addon in the last hour), so their log shows both sides. True when it was logged under at least one; otherwise
-- it is logged under your own name as before.
PEMsgLogGroupID = 0
function PELogOwnGroupLine(author, msg, msgtype)
    if not PEIsMyName(author) or (msgtype ~= "party" and msgtype ~= "raid") then
        return false
    end
    local units = {}
    local count = GetNumGroupMembers and tonumber(GetNumGroupMembers()) or 0
    if IsInRaid and IsInRaid() then
        for i = 1, count do units[#units + 1] = "raid" .. i end
    else
        for i = 1, count - 1 do units[#units + 1] = "party" .. i end
    end
    local customers, seen = {}, {}
    for _, unit in ipairs(units) do
        local name = (GetUnitName and GetUnitName(unit, true)) or (UnitName and UnitName(unit))
        if type(name) == "string" and name ~= "" and not PEIsMyName(name) then
            local key = PEIgnoreKey(name)
            local isCustomer = (PEOpenWorkOrderInfo and PEOpenWorkOrderInfo(key) ~= nil)
                or (CheckIfAddonInvited and CheckIfAddonInvited(name) == true)
            if key ~= "" and isCustomer and not seen[key] then
                seen[key] = true
                customers[#customers + 1] = key
            end
        end
    end
    if #customers == 0 then
        return false
    end
    PEMsgLogGroupID = PEMsgLogGroupID + 1
    local group = tostring(GetTime()) .. ":" .. PEMsgLogGroupID
    local speaker = string.gsub(author, "%-.*", "")
    for _, key in ipairs(customers) do
        PELogMsg(key, msg, msgtype .. "me", speaker, group)
    end
    return true
end

function PELogMsg(name, msg, msgtype, speaker, group)

    local lowerName = ""
    local newmsg = ""
    local msgflag = "unknown"
    local currentTime = GetTime() * 1000
    local hour, minute = GetGameTime()

    if name and name ~= "" then
        lowerName = string.lower(name)
    else
        print("no name for function, how'd you even do this")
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
            ["minute"] = minute,
            ["speaker"] = speaker, -- your own line under this customer: your name
            ["group"] = group      -- the same line under several customers (shown once in All)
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
			local failmsg = "Date failed to load, please hit Reset Session"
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

		messageboxtext = "Total gold from all trades: " .. GetMoneyString(allgold) .. "\nCurrent Session Start: " .. sessionDate .. "\nTotal gold from this session's trades: " .. GetMoneyString(totalgold) .. "\n" .. messageboxtext
		return messageboxtext
	end

-- Window reset (Shift+Right-click on the minimap / addon compartment button, /pe reset):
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
	GameTooltip:AddLine("|cFFFFFFFFLeft-click:|r |cFFFFFF00Open|r")
	local autoInviteColor = ProEnchantersCharOptions["AutoInvite"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFShift+Left-click:|r " .. autoInviteColor .. "Toggle: Auto Invite|r")
	local pauseInviteColor = ProEnchantersCharOptions["PauseInvites"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFAlt+Left-click:|r " .. pauseInviteColor .. "Toggle: Pause Invites|r")
	local workClosedColor = ProEnchantersCharOptions["WorkWhileClosed"] and "|cFF00FF00" or "|cFFFF0000"
	GameTooltip:AddLine("|cFFFFFFFFRight-click:|r " .. workClosedColor .. "Toggle: Work While Closed|r")
	GameTooltip:AddLine("|cFFFFFFFFShift+Right-click:|r |cFFFFFF00Reset Frame Pos and Size|r")
	GameTooltip:AddLine("|cFFFFFFFFCtrl+Left-click:|r |cFFFFFF00Hide/Show Minimap Button|r")
	-- Other Services (Experimental): mages
	if PEServices and PEServices.Experimental and PEServices.Experimental() and PEServices.IsMage() then
		GameTooltip:AddLine("|cFFFFFFFFCtrl+Right-click:|r |cFFFFFF00Mage Services|r")
	end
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
		if IsControlKeyDown() and PEServices and PEServices.Experimental and PEServices.Experimental() and PEServices.IsMage() then
			-- Other Services (Experimental): the Mage Services window
			PEServices.TogglePortalWindow()
		elseif IsShiftKeyDown() then
			-- Reset frame position and size (also restores a minimized window)
			PEResetFramePositionAndSize()
		else
			ProEnchantersCharOptions["WorkWhileClosed"] = not ProEnchantersCharOptions["WorkWhileClosed"]
			print("|cFF800080ProEnchanters|r: \"Work While Closed\" is now " ..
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
	print("/peadvert cycle: posts your advertisement (Settings > Messages > Advertisements) to the next ticked channel that is ready")
end

-- The number of a channel you are in right now by its name in the client's language ("Trade" finds
-- "Trade - City"), whatever number it has. nil when you are not in it (Trade is only there in cities).
-- Channel names are compared without case ("world" is the World channel). string.lower only lowers A-Z, so
-- the accented Latin capitals (É, Ä, Ç...) and Cyrillic (М, Ё...) are lowered here too.
function PELowerChannelName(s)
	s = string.lower(tostring(s or ""))
	s = s:gsub("\195([\128-\158])", function(c)
		local b = c:byte()
		if b ~= 151 then return "\195" .. string.char(b + 32) end
	end)
	s = s:gsub("\208([\128-\175])", function(c)
		local b = c:byte()
		if b >= 144 and b <= 159 then
			return "\208" .. string.char(b + 32)
		elseif b >= 160 then
			return "\209" .. string.char(b - 32)
		end
		return "\209" .. string.char(b + 16)
	end)
	return s
end

-- The names one channel goes by, lowered: the client's own name first ("Monde"), then the English one
-- ("World"), since players name custom channels like "world" in English whatever their client's language.
local PEChannelNameCache = {}
function PEChannelNamesFor(localeKey, fallback)
	local key = tostring(localeKey) .. "|" .. tostring(fallback)
	if PEChannelNameCache[key] then
		return PEChannelNameCache[key]
	end
	local names, seen = {}, {}
	local L = PEenchantingLocales and PEenchantingLocales[localeKey]
	for _, n in ipairs({ L and L[LocalLanguage or "English"] or false, L and L["English"] or false, fallback or false }) do
		if type(n) == "string" and n ~= "" then
			n = PELowerChannelName(n)
			if not seen[n] then
				seen[n] = true
				names[#names + 1] = n
			end
		end
	end
	PEChannelNameCache[key] = names
	return names
end

-- Is this channel (its name as GetChannelName or the chat event gives it) that one? With exact, only the
-- name itself or "<name> - <zone>" ("Commerce - Ville"); without, the name anywhere in it ("Trade (Services)").
function PEChannelIs(channelName, localeKey, fallback, exact)
	if type(channelName) ~= "string" or channelName == "" then
		return false
	end
	local lowered = PELowerChannelName(channelName)
	for _, wanted in ipairs(PEChannelNamesFor(localeKey, fallback)) do
		if lowered == wanted or string.find(lowered, wanted .. " -", 1, true) == 1 then
			return true
		elseif not exact and string.find(lowered, wanted, 1, true) then
			return true
		end
	end
	return false
end

function PEFindChannelNumber(localeKey, fallback)
	local names = PEChannelNamesFor(localeKey, fallback)
	if #names == 0 then
		return nil
	end
	local channels = {}
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if id and id > 0 and type(name) == "string" then
			channels[#channels + 1] = { id = id, name = PELowerChannelName(name) }
		end
	end
	-- the client's own name before the English one, and "Trade - City" before "Trade (Services)" and the like
	for _, wanted in ipairs(names) do
		for _, c in ipairs(channels) do
			if c.name == wanted or string.find(c.name, wanted .. " -", 1, true) == 1 then
				return c.id
			end
		end
	end
	for _, wanted in ipairs(names) do
		for _, c in ipairs(channels) do
			if string.find(c.name, wanted, 1, true) then
				return c.id
			end
		end
	end
	return nil
end

function PEFindTradeChannelNumber()
	return PEFindChannelNumber("TradeChannelName", "Trade")
end

SLASH_PEADVERT1 = "/peadvert"
SlashCmdList["PEADVERT"] = function(msg)
	msg = strtrim(msg or "")
	local target, rest = msg:match("^(%S+)%s*(.*)$")
	if target and target:lower() == "cycle" then
		PEAdvertCycle()
		return
	end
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
	text = PEPlainChatLinks(text) -- as it will be sent (plain text settings)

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
-- Advertisements (Settings > Messages > Advertisements)
--
-- "Generate advertisement line" makes the line from your favorite enchants (the ones this character has),
-- highest skill level first, as many as fit in the 255 characters of a chat line once PROFLINK (and MAPPIN)
-- are turned into links:
--   PROFLINK Weapon: Crusader/Fiery, Boots: Speed & more - your mats+tips appreciated!
-- The line is kept per character (ProEnchantersCharOptions.AdvertText) and can be edited in the box.
-- The "PE Advert" macro runs /peadvert cycle: one press posts the line to one channel (the game allows one
-- channel message per key press), the first ticked channel, in the order of PE_ADVERT_CHANNELS, that you are
-- in and that has not had it in the last AdvertCooldown seconds.
-- ============================================================================
PE_ADVERT_MACRO_NAME = "PE Advert" -- macro names are 16 characters at most
PE_ADVERT_START = "PROFLINK "
PE_ADVERT_END = " & more - your mats+tips appreciated!"
PE_ADVERT_NOTES = "## PE: posts your ad, one channel per press"
PE_ADVERT_MACRO_BODY = PE_ADVERT_NOTES .. "\n/peadvert cycle"
PE_ADVERT_MAPPIN_SIZE = 105   -- a map pin link is about 100 characters
PE_ADVERT_PROFLINK_SIZE = 80  -- used until your Enchanting link is known
PE_ADVERT_DEFAULT_COOLDOWN = 90
PE_ADVERT_MIN_COOLDOWN = 10
PE_ADVERT_MAX_COOLDOWN = 3600

-- The channels, in the order a press of the macro tries them
PE_ADVERT_CHANNELS = {
	{ key = "Trade", label = "Trade Chat", locale = "TradeChannelName", fallback = "Trade" },
	{ key = "Yell", label = "Yell", chatType = "YELL" },
	{ key = "Say", label = "Say", chatType = "SAY" },
	{ key = "General", label = "Current City", locale = "GeneralChannelName", fallback = "General" },
	{ key = "LFG", label = "LFG Chat", locale = "LFGChannelName", fallback = "LookingForGroup" },
	{ key = "LocalDefense", label = "Local City Defense", locale = "DefenseChannelName", fallback = "LocalDefense" },
	{ key = "World", label = "World", locale = "WorldChannelName", fallback = "World" },
	{ key = "Services", label = "Services", locale = "ServicesChannelName", fallback = "Services" },
}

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

-- The settings, with their defaults (Trade ticked, 90 seconds, automatic updates off)
function PEAdvertOptions()
	local o = ProEnchantersOptions
	if type(o) ~= "table" then
		return { AdvertChannels = { Trade = true }, AdvertCooldown = PE_ADVERT_DEFAULT_COOLDOWN, AdvertAutoUpdate = false }
	end
	if type(o.AdvertChannels) ~= "table" then
		o.AdvertChannels = { Trade = true }
	end
	local cooldown = tonumber(o.AdvertCooldown)
	if not cooldown then
		cooldown = PE_ADVERT_DEFAULT_COOLDOWN
	end
	o.AdvertCooldown = math.min(math.max(math.floor(cooldown), PE_ADVERT_MIN_COOLDOWN), PE_ADVERT_MAX_COOLDOWN)
	if o.AdvertAutoUpdate ~= true then
		o.AdvertAutoUpdate = false
	end
	return o
end

-- About how long the chat line is once PROFLINK and MAPPIN are links
function PEAdvertChatLength(text)
	if type(text) ~= "string" then
		return 0
	end
	if PEPlainChatLinks then text = PEPlainChatLinks(text) end -- as it will be sent (plain text settings)
	local link = ProEnchantersCharOptions and ProEnchantersCharOptions["EnchantingProfessionLink"] or ""
	local linkSize = (link ~= "") and #link or PE_ADVERT_PROFLINK_SIZE
	local length = #text
	local rest = string.gsub(text, "PROFLINKALT2", function() length = length - 12 + PE_ADVERT_PROFLINK_SIZE return "" end)
	rest = string.gsub(rest, "PROFLINKALT", function() length = length - 11 + PE_ADVERT_PROFLINK_SIZE return "" end)
	rest = string.gsub(rest, "PROFLINK", function() length = length - 8 + linkSize return "" end)
	string.gsub(rest, "MAPPIN", function() length = length - 6 + PE_ADVERT_MAPPIN_SIZE return "" end)
	return length
end

-- The line with the favorites that fit between prefix and suffix (the generated start and end by default).
-- Returns the line, the favorites part, the enchant keys used and left out, and whether PROFLINK is known.
function PEBuildAdvertLine(prefix, suffix)
	prefix = prefix or PE_ADVERT_START
	suffix = suffix or PE_ADVERT_END
	local room = 255 - PEAdvertChatLength(prefix .. suffix)
	local favorites, used, skipped = PEAdvertFavoritesText(room)
	if favorites == "" then
		favorites = "Enchants"
	end
	local link = ProEnchantersCharOptions and ProEnchantersCharOptions["EnchantingProfessionLink"] or ""
	return prefix .. favorites .. suffix, favorites, used, skipped, link ~= ""
end

-- The line saved for this character, and the box in the settings showing it
function PESetAdvertText(text, favoritesPart)
	if not ProEnchantersCharOptions then
		return
	end
	ProEnchantersCharOptions.AdvertText = text
	ProEnchantersCharOptions.AdvertFavPart = favoritesPart
	PEUpdateAdvertSettings()
end

-- Generate advertisement line
function PEGenerateAdvertLine(quiet)
	local tag = "|cFF800080ProEnchanters|r: "
	local text, part, used, skipped, haveLink = PEBuildAdvertLine()
	PESetAdvertText(text, part)
	if quiet then
		return text
	end
	if #used == 0 then
		print(tag .. "no favorite enchants in it yet: right-click enchants in the Enchants window to favorite them, then generate it again.")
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
	return text
end

-- A favorite added or taken off: with "Update advertisement automatically" on, the favorites part of the line
-- is made again. Only that part changes, the rest of the text stays as the player wrote it.
local PEAdvertAutoWarned = false
function PEAdvertFavoritesChanged()
	if not (ProEnchantersOptions and ProEnchantersOptions.AdvertAutoUpdate == true) or not ProEnchantersCharOptions then
		return
	end
	local text = ProEnchantersCharOptions.AdvertText
	if type(text) ~= "string" or strtrim(text) == "" then
		PEGenerateAdvertLine(true)
		return
	end
	local old = ProEnchantersCharOptions.AdvertFavPart
	local s, e
	if type(old) == "string" and old ~= "" then
		s, e = string.find(text, old, 1, true)
	end
	if not s then
		if not PEAdvertAutoWarned then
			PEAdvertAutoWarned = true
			print("|cFF800080ProEnchanters|r: your advertisement was edited where the enchants were, so it cannot follow your favorites by itself. Click \"Generate advertisement line\" in Settings > Messages to make it again.")
		end
		return
	end
	local newText, newPart = PEBuildAdvertLine(string.sub(text, 1, s - 1), string.sub(text, e + 1))
	PESetAdvertText(newText, newPart)
end

-- The /peadvert lines of a macro body: { target = "trade", text = "..." } for each, in order
function PEAdvertMacroLines(body)
	local lines = {}
	for line in string.gmatch(type(body) == "string" and body or "", "[^\n]+") do
		local target, rest = string.match(line, "^%s*/peadvert%s+(%S+)%s+(.-)%s*$")
		if target and string.lower(target) ~= "cycle" and rest ~= "" then
			table.insert(lines, { target = string.lower(target), text = rest, line = strtrim(line) })
		end
	end
	return lines
end

-- Which entry of PE_ADVERT_CHANNELS a /peadvert target posts to: "trade", "yell", "say" or a channel number
-- (by the name of the channel you are in under that number). nil for guild, party, raid and other channels.
function PEAdvertChannelOfTarget(target)
	if target == "trade" then
		return "Trade"
	elseif target == "yell" then
		return "Yell"
	elseif target == "say" then
		return "Say"
	end
	local number = tonumber(target)
	if not number then
		return nil
	end
	local id, name = GetChannelName(number)
	if not id or id == 0 or type(name) ~= "string" then
		return nil
	end
	for _, channel in ipairs(PE_ADVERT_CHANNELS) do
		if channel.locale and PEChannelIs(name, channel.locale, channel.fallback, true) then
			return channel.key
		end
	end
	return nil
end

-- Once per character: the ad of an older "PE Advert" macro (/peadvert trade <text>) goes into the box, so
-- players who already made one keep their ad. A macro with several /peadvert lines: the first line's text,
-- and every channel the lines posted to is ticked (Trade stays ticked). Lines with another ad, and channels
-- that are not in the list (guild, party, raid, other channels), are told in chat once.
-- Needs the macros and your channels, which are there a few seconds after you are in the world.
local PEAdvertWorldEntered = false
function PEAdvertMigrateMacroText()
	local co = ProEnchantersCharOptions
	if not PEAdvertWorldEntered or type(co) ~= "table" or co.AdvertText ~= nil then
		return
	end
	local lines = {}
	if GetMacroIndexByName and GetMacroInfo then
		local index = GetMacroIndexByName(PE_ADVERT_MACRO_NAME)
		if index and index > 0 then
			local _, _, body = GetMacroInfo(index)
			lines = PEAdvertMacroLines(body)
		end
	end
	local text = lines[1] and lines[1].text
	co.AdvertText = text or ""
	co.AdvertFavPart = nil
	if text and string.sub(text, 1, #PE_ADVERT_START) == PE_ADVERT_START
		and #text > #PE_ADVERT_START + #PE_ADVERT_END and string.sub(text, -#PE_ADVERT_END) == PE_ADVERT_END then
		co.AdvertFavPart = string.sub(text, #PE_ADVERT_START + 1, #text - #PE_ADVERT_END)
	end
	if text then
		local options = PEAdvertOptions()
		local ticked, notInList, otherAds = {}, {}, {}
		for _, entry in ipairs(lines) do
			local key = PEAdvertChannelOfTarget(entry.target)
			if key then
				options.AdvertChannels[key] = true
			else
				local listed = false
				for _, t in ipairs(notInList) do
					if t == entry.target then
						listed = true
					end
				end
				if not listed then
					table.insert(notInList, entry.target)
				end
			end
			if entry.text ~= text then
				table.insert(otherAds, entry.line)
			end
		end
		for _, channel in ipairs(PE_ADVERT_CHANNELS) do
			if options.AdvertChannels[channel.key] == true then
				table.insert(ticked, channel.label)
			end
		end
		if #lines > 1 or #notInList > 0 then
			local tag = "|cFF800080ProEnchanters|r: "
			print(tag .. "the ad from your \"" .. PE_ADVERT_MACRO_NAME .. "\" macro is now in Settings > Messages > Advertisements, posting to: " ..
				(#ticked > 0 and table.concat(ticked, ", ") or "no channels yet") .. ".")
			if #notInList > 0 then
				print(tag .. "not in the channels to advertise to, so not ticked: " .. table.concat(notInList, ", ") .. ".")
			end
			if #otherAds > 0 then
				print(tag .. "only one ad is kept, these lines had another one and were not copied (add what you want from them to the box):")
				for _, line in ipairs(otherAds) do
					print("   " .. line)
				end
			end
		end
	end
	PEUpdateAdvertSettings()
end

local advertWorldFrame = CreateFrame("Frame")
advertWorldFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
advertWorldFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	-- a few seconds in, once the game has put you in your chat channels (numbered /peadvert lines need them)
	C_Timer.After(6, function()
		PEAdvertWorldEntered = true
		pcall(PEAdvertMigrateMacroText)
	end)
end)

-- Where a channel's message goes right now: chat type and channel number, or nil when you are not in it
function PEAdvertChannelTarget(channel)
	if channel.chatType then
		return channel.chatType
	end
	local number = PEFindChannelNumber(channel.locale, channel.fallback)
	if number then
		return "CHANNEL", number
	end
	return nil
end

-- "1m 05s" / "42s"
function PEAdvertTimeText(seconds)
	seconds = math.max(math.ceil(seconds or 0), 0)
	if seconds >= 60 then
		return string.format("%dm %02ds", math.floor(seconds / 60), seconds % 60)
	end
	return seconds .. "s"
end

-- /peadvert cycle: one press, one message, to the first ticked channel that is ready
PE_ADVERT_LAST_SENT = {} -- channel key -> GetTime() it was last posted to (this session)
local PEAdvertWaitPrintedAt = -100
function PEAdvertCycle()
	local tag = "|cFF800080ProEnchanters|r: "
	PEAdvertMigrateMacroText()
	local text = ProEnchantersCharOptions and ProEnchantersCharOptions.AdvertText
	if type(text) ~= "string" or strtrim(text) == "" then
		print(tag .. "no advertisement yet: Settings > Messages > Advertisements, click \"Generate advertisement line\" or type your own.")
		return
	end
	local options = PEAdvertOptions()
	local cooldown = options.AdvertCooldown
	local now = GetTime()
	local anyTicked, anyHere = false, false
	local soonest, soonestLabel
	for _, channel in ipairs(PE_ADVERT_CHANNELS) do
		if options.AdvertChannels[channel.key] == true then
			anyTicked = true
			local chatType, target = PEAdvertChannelTarget(channel)
			if chatType then
				anyHere = true
				local last = PE_ADVERT_LAST_SENT[channel.key]
				local wait = last and (last + cooldown - now) or 0
				if wait <= 0 then
					local line = PEExpandMessageVariables(text)
					if type(line) ~= "string" then
						return
					end
					line = strtrim(line):gsub("%s+", " ")
					line = PEPlainChatLinks(line) -- as it will be sent (plain text settings)
					if line == "" then
						return
					end
					if #line > 255 then
						print(tag .. "your advertisement is " .. #line .. " characters once its links are filled in (limit 255). Shorten it in Settings > Messages > Advertisements.")
						return
					end
					SendChatMessage(line, chatType, nil, target)
					PE_ADVERT_LAST_SENT[channel.key] = now
					return channel.key
				elseif not soonest or wait < soonest then
					soonest, soonestLabel = wait, channel.label
				end
			end
		end
	end
	if not anyTicked then
		print(tag .. "no channels ticked: Settings > Messages > Advertisements, \"Channels to advertise to\".")
	elseif not anyHere then
		print(tag .. "you are not in any of the channels ticked to advertise to here (Trade is only there in cities).")
	elseif now - PEAdvertWaitPrintedAt >= 2 then
		-- a key held down or pressed over and over prints this once every 2 seconds, not on every press
		PEAdvertWaitPrintedAt = now
		print(tag .. "all channels messaged, please wait for the next cycle before advertising again. Next one in " ..
			PEAdvertTimeText(soonest) .. " (" .. soonestLabel .. ").")
	end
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

-- Creates (or rewrites) the "PE Advert" macro (/peadvert cycle), then shows it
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
	-- an older macro's ad text is kept before the macro is rewritten
	PEAdvertMigrateMacroText()
	local body = PE_ADVERT_MACRO_BODY
	local icon = PEAdvertMacroIcon()

	local index = GetMacroIndexByName(PE_ADVERT_MACRO_NAME)
	local replaced = {}
	if index and index > 0 and GetMacroInfo then
		-- the lines the addon did not make (it made "## PE: ..." comments, /peadvert cycle and the old
		-- "/peadvert trade <ad>" line whose ad is now in the box) are printed, so nothing the player wrote is lost
		local _, _, oldBody = GetMacroInfo(index)
		local ad = ProEnchantersCharOptions and ProEnchantersCharOptions.AdvertText
		local adLineKept = false
		for line in string.gmatch(type(oldBody) == "string" and oldBody or "", "[^\n]+") do
			local trimmed = strtrim(line)
			local target, rest = string.match(trimmed, "^/peadvert%s+(%S+)%s+(.-)%s*$")
			local ours = trimmed == "" or string.find(trimmed, "^## PE:") or string.match(trimmed, "^/peadvert%s+cycle%s*$")
			if not ours and not adLineKept and target and string.lower(target) == "trade" and rest == ad then
				ours, adLineKept = true, true
			end
			if not ours then
				table.insert(replaced, trimmed)
			end
		end
	end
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

	print(tag .. "\"" .. PE_ADVERT_MACRO_NAME .. "\" macro ready, drag it to your action bar or bind it to a key. Each press posts your advertisement to the next ticked channel.")
	if #replaced > 0 then
		print(tag .. "these lines of your old \"" .. PE_ADVERT_MACRO_NAME .. "\" macro were replaced (copy them back into another macro if you still want them):")
		for _, line in ipairs(replaced) do
			print("   " .. line)
		end
	end
	local text = ProEnchantersCharOptions and ProEnchantersCharOptions.AdvertText
	if type(text) ~= "string" or strtrim(text) == "" then
		print(tag .. "click \"Generate advertisement line\" (or type your own) so the macro has something to post.")
	end
	PEShowAdvertMacro(index)
	return index
end

-- ---------------------------------------------------------------------------
-- Settings > Messages > Advertisements: one block the settings layout places under its "Advertisements" title
--   Generate advertisement line [about N / 255 characters]
--   [ the line, editable ]
--   [x] Update advertisement automatically when your favorites change
--   Channels to advertise to: Trade Chat, Yell, Say, Current City, LFG Chat, Local City Defense, World, Services
--   Advertisement cycle timeout (seconds): [90]
--   [Create advert macro]  one press posts your ad to the next ticked channel
-- style: font (font object), fontFile, fontSize, buttonColor, boxColor
-- ---------------------------------------------------------------------------
PE_ADVERT_SETTINGS_WIDTH = 700

local function PEAdvertTip(region, lines)
	region:SetScript("OnEnter", function(self)
		if ProEnchantersOptions and ProEnchantersOptions["EnableTooltips"] == true then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			for i, line in ipairs(lines) do
				if i == 1 then
					GameTooltip:AddLine(line)
				else
					GameTooltip:AddLine(line, 1, 1, 1, true)
				end
			end
			GameTooltip:Show()
		end
	end)
	region:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

local function PEAdvertButton(parent, style, width, text, x, y)
	local bg = parent:CreateTexture(nil, "BACKGROUND")
	bg:SetColorTexture(unpack(style.buttonColor or { 0.3, 0.3, 0.3, 1 }))
	bg:SetSize(width, 25)
	bg:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 25)
	button:SetPoint("CENTER", bg, "CENTER", 0, 0)
	button:SetText(text)
	local fs = button:GetFontString()
	if fs and style.fontFile then
		fs:SetFont(style.fontFile, style.fontSize or 12, "")
	end
	button:SetNormalFontObject("GameFontHighlight")
	button:SetHighlightFontObject("GameFontNormal")
	button.bg = bg
	return button
end

local function PEAdvertText(parent, style, text)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFontObject(style.font or GameFontHighlight)
	fs:SetText(text)
	return fs
end

local function PEAdvertCheck(parent, x, y, checked, onClick)
	local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
	cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	cb:SetSize(24, 24)
	cb:SetHitRectInsets(0, 0, 0, 0)
	cb:SetChecked(checked)
	cb:SetScript("OnClick", onClick)
	return cb
end

function PECreateAdvertSettings(scrollChild, style)
	style = style or {}
	local options = PEAdvertOptions()
	local W = PE_ADVERT_SETTINGS_WIDTH
	local block = CreateFrame("Frame", nil, scrollChild)
	block:SetSize(W, 10)
	local y = 0

	-- Generate advertisement line, and how long the line is
	local generate = PEAdvertButton(block, style, 200, "Generate advertisement line", 0, y)
	generate:SetScript("OnClick", function()
		PEGenerateAdvertLine()
	end)
	PEAdvertTip(generate, {
		"Generate advertisement line",
		"Makes your advertisement from your favorite enchants that this character knows, highest level first, as many as fit in the 255 character chat limit (PROFLINK becomes your Enchanting link).",
		"Right-click enchants in the Enchants window to favorite them. Click again after changing favorites, or tick the box below to keep it up to date.",
		"You can edit the text in the box: the PE Advert macro posts what is in the box.",
	})
	local count = PEAdvertText(block, style, "")
	count:SetPoint("LEFT", generate.bg, "RIGHT", 10, 0)
	count:SetTextColor(0.53, 0.53, 0.53)
	block.count = count
	y = y - 33

	-- The line itself
	local boxBg = block:CreateTexture(nil, "BACKGROUND")
	boxBg:SetColorTexture(unpack(style.boxColor or { 0, 0, 0, 0.5 }))
	boxBg:SetSize(W, 46)
	boxBg:SetPoint("TOPLEFT", block, "TOPLEFT", 0, y)
	local box = CreateFrame("EditBox", nil, block)
	box:SetPoint("TOPLEFT", block, "TOPLEFT", 4, y - 3)
	box:SetSize(W - 8, 40)
	box:SetMultiLine(true)
	box:SetMaxLetters(255)
	box:SetAutoFocus(false)
	box:EnableMouse(true)
	box:EnableKeyboard(true)
	box:SetFontObject("GameFontHighlight")
	if style.fontFile then
		box:SetFont(style.fontFile, style.fontSize or 12, "")
	end
	box:SetText((ProEnchantersCharOptions and ProEnchantersCharOptions.AdvertText) or "")
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnTextChanged", function(self, userInput)
		local text = self:GetText() or ""
		if string.find(text, "[\r\n]") then
			-- one chat line: Enter finishes editing instead of starting a new line
			text = string.gsub(text, "[\r\n]+", " ")
			self:SetText(text)
			self:ClearFocus()
			return
		end
		if userInput and ProEnchantersCharOptions then
			ProEnchantersCharOptions.AdvertText = text
		end
		PEUpdateAdvertCount()
	end)
	block.box = box
	y = y - 54

	-- Update automatically
	local auto = PEAdvertCheck(block, 0, y + 5, options.AdvertAutoUpdate == true, function(self)
		ProEnchantersOptions.AdvertAutoUpdate = self:GetChecked() and true or false
		if ProEnchantersOptions.AdvertAutoUpdate then
			PEAdvertFavoritesChanged()
		end
	end)
	local autoText = PEAdvertText(block, style, "Update advertisement automatically when your favorites change")
	autoText:SetPoint("TOPLEFT", block, "TOPLEFT", 28, y)
	PEAdvertTip(auto, {
		"Update advertisement automatically",
		"When you favorite or unfavorite an enchant, the enchants in your advertisement are made again. Only that part changes: the rest of your text stays as you wrote it.",
	})
	block.auto = auto
	y = y - 28

	-- Channels to advertise to: names in a row, a checkbox under each (like the channels to search)
	local channelsHeader = PEAdvertText(block, style, "Channels to advertise to")
	channelsHeader:SetPoint("TOPLEFT", block, "TOPLEFT", 0, y)
	y = y - 18
	block.channelChecks = {}
	local previous
	for _, channel in ipairs(PE_ADVERT_CHANNELS) do
		local name = PEAdvertText(block, style, channel.label)
		if previous then
			name:SetPoint("LEFT", previous, "RIGHT", 15, 0)
		else
			name:SetPoint("TOPLEFT", block, "TOPLEFT", 28, y)
		end
		local key = channel.key
		local cb = CreateFrame("CheckButton", nil, block, "ChatConfigCheckButtonTemplate")
		cb:SetPoint("TOP", name, "TOP", 0, -15)
		cb:SetSize(24, 24)
		cb:SetHitRectInsets(0, 0, 0, 0)
		cb:SetChecked(options.AdvertChannels[key] == true)
		cb:SetScript("OnClick", function(self)
			PEAdvertOptions().AdvertChannels[key] = self:GetChecked() and true or false
		end)
		block.channelChecks[key] = cb
		previous = name
	end
	y = y - 15 - 24 - 12

	-- Advertisement cycle timeout
	local cooldownText = PEAdvertText(block, style, "Advertisement cycle timeout (seconds):")
	cooldownText:SetPoint("TOPLEFT", block, "TOPLEFT", 0, y)
	local cooldownBg = block:CreateTexture(nil, "BACKGROUND")
	cooldownBg:SetColorTexture(unpack(style.boxColor or { 0, 0, 0, 0.5 }))
	cooldownBg:SetSize(45, 25)
	cooldownBg:SetPoint("LEFT", cooldownText, "RIGHT", 10, 0)
	local cooldownBox = CreateFrame("EditBox", nil, block)
	cooldownBox:SetSize(41, 20)
	cooldownBox:SetPoint("LEFT", cooldownText, "RIGHT", 14, 0)
	cooldownBox:SetAutoFocus(false)
	cooldownBox:SetNumeric(true)
	cooldownBox:SetMaxLetters(4)
	cooldownBox:SetMultiLine(false)
	cooldownBox:EnableMouse(true)
	cooldownBox:EnableKeyboard(true)
	cooldownBox:SetFontObject("GameFontHighlight")
	if style.fontFile then
		cooldownBox:SetFont(style.fontFile, style.fontSize or 12, "")
	end
	cooldownBox:SetText(tostring(options.AdvertCooldown))
	local function applyCooldown(self)
		local value = tonumber(self:GetText())
		if value then
			ProEnchantersOptions.AdvertCooldown = value
		end
		self:SetText(tostring(PEAdvertOptions().AdvertCooldown))
	end
	cooldownBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	cooldownBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	cooldownBox:SetScript("OnEditFocusLost", applyCooldown)
	local cooldownTip = {
		"Advertisement cycle timeout",
		"Each ticked channel gets your advertisement at most once every this many seconds (" ..
			PE_ADVERT_DEFAULT_COOLDOWN .. " by default, " .. PE_ADVERT_MIN_COOLDOWN .. " at least).",
		"Every press of the PE Advert macro (/peadvert cycle) posts to the first ticked channel that is ready, in the order above, and skips channels you are not in. Press it a few times in a row to post to each channel, one per press.",
		"When every channel has had it, it tells you how long until the next one is ready.",
	}
	PEAdvertTip(cooldownBox, cooldownTip)
	local cooldownHover = CreateFrame("Frame", nil, block)
	cooldownHover:SetAllPoints(cooldownText)
	cooldownHover:EnableMouse(true)
	PEAdvertTip(cooldownHover, cooldownTip)
	block.cooldownBox = cooldownBox
	y = y - 34

	-- Create advert macro
	local macro = PEAdvertButton(block, style, 150, "Create advert macro", 0, y)
	macro:SetScript("OnClick", function()
		PECreateAdvertMacro()
	end)
	PEAdvertTip(macro, {
		"Create advert macro",
		"Makes (or updates) a \"" .. PE_ADVERT_MACRO_NAME .. "\" macro that runs /peadvert cycle. Drag it to your action bar or bind it to a key: one press posts one message, as the game only allows one channel message per key press.",
		"No macro on your bars? Shift+Click the \"Pro Enchanters - Work Orders\" title of the main window to do the same.",
	})
	local macroHint = PEAdvertText(block, style, "One press posts your advertisement to the next ticked channel")
	macroHint:SetPoint("LEFT", macro.bg, "RIGHT", 10, 0)
	macroHint:SetTextColor(0.53, 0.53, 0.53)
	y = y - 25

	block:SetHeight(-y)
	block:SetScript("OnShow", function()
		PEAdvertMigrateMacroText()
		PEUpdateAdvertSettings()
	end)
	PE_ADVERT_SETTINGS = block
	PEUpdateAdvertCount()
	return block
end

-- How long the line is, under the Generate button
function PEUpdateAdvertCount()
	local block = PE_ADVERT_SETTINGS
	if not block or not block.count then
		return
	end
	local text = block.box and block.box:GetText() or ""
	if strtrim(text) == "" then
		block.count:SetText("")
		return
	end
	local length = PEAdvertChatLength(text)
	block.count:SetText(length .. " / 255 characters (links included)")
	if length > 255 then
		block.count:SetTextColor(1, 0.3, 0.3)
	else
		block.count:SetTextColor(0.53, 0.53, 0.53)
	end
end

-- The settings show what is saved (after Generate, an automatic update or the first login)
function PEUpdateAdvertSettings()
	local block = PE_ADVERT_SETTINGS
	if not block then
		return
	end
	local options = PEAdvertOptions()
	local text = (ProEnchantersCharOptions and ProEnchantersCharOptions.AdvertText) or ""
	if block.box and not (block.box.HasFocus and block.box:HasFocus()) and block.box:GetText() ~= text then
		block.box:SetText(text)
	end
	if block.auto then
		block.auto:SetChecked(options.AdvertAutoUpdate == true)
	end
	for key, cb in pairs(block.channelChecks or {}) do
		cb:SetChecked(options.AdvertChannels[key] == true)
	end
	if block.cooldownBox and not (block.cooldownBox.HasFocus and block.cooldownBox:HasFocus()) then
		block.cooldownBox:SetText(tostring(options.AdvertCooldown))
	end
	PEUpdateAdvertCount()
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

-- Location button on the pop ups: a /who for the pop up's player. The answer ("In: Zone", "In: Not found", ...)
-- is kept on that pop up, so it is still there when you go back to it with Prev / Next.
-- The /who goes to the addon only: not into chat, and the Who window does not open for it.
PE_WHO_TIMEOUT = 6
PEWhoPending = nil
local peWhoSerial = 0
local peWhoMuted = {}         -- frames that stopped listening for the who results during our /who
local peWhoFriendsWasShown = false

-- the addon's own listener for the who results
PEWhoEventFrame = CreateFrame("Frame")
PEWhoEventFrame:RegisterEvent("WHO_LIST_UPDATE")
PEWhoEventFrame:SetScript("OnEvent", function()
    PEOnWhoListUpdate()
end)

-- During our /who only the addon hears the answer: the Friends window (and whatever else opens the Who
-- window for it) stops listening until the answer is in. If you have the Friends window open yourself,
-- it is left alone.
local function PEWhoMute(on)
    local friends = rawget(_G, "FriendsFrame")
    if on then
        peWhoFriendsWasShown = friends and friends.IsShown and friends:IsShown() or false
        if C_FriendList.SetWhoToUi then
            C_FriendList.SetWhoToUi(true) -- results to the who list (read below), not to chat
        end
        if peWhoFriendsWasShown then
            return
        end
        local frames = {}
        if GetFramesRegisteredForEvent then
            frames = { GetFramesRegisteredForEvent("WHO_LIST_UPDATE") }
        elseif friends then
            frames = { friends }
        end
        for _, f in ipairs(frames) do
            if f ~= PEWhoEventFrame and type(f) == "table" and f.UnregisterEvent then
                local registered = true
                if f.IsEventRegistered then
                    local ok, r = pcall(f.IsEventRegistered, f, "WHO_LIST_UPDATE")
                    registered = ok and r and true or false
                end
                if registered and pcall(f.UnregisterEvent, f, "WHO_LIST_UPDATE") then
                    peWhoMuted[#peWhoMuted + 1] = f
                end
            end
        end
    else
        if C_FriendList.SetWhoToUi then
            C_FriendList.SetWhoToUi(false) -- the game's default (a typed /who sets its own)
        end
        for _, f in ipairs(peWhoMuted) do
            pcall(f.RegisterEvent, f, "WHO_LIST_UPDATE")
        end
        peWhoMuted = {}
    end
end

-- If the Who window opened for our /who anyway, close it again (not in combat: the game does not allow it then)
local function PEWhoHideFriendsIfOpened()
    local friends = rawget(_G, "FriendsFrame")
    if peWhoFriendsWasShown or not friends or not friends.IsShown or not friends:IsShown() then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    if HideUIPanel then
        pcall(HideUIPanel, friends)
    else
        friends:Hide()
    end
end

-- Show the current pop up's location text
function PEPopupRefreshLocation()
    local frame = ProEnchantersPopupFrame
    if not frame or not frame.locationText then
        return
    end
    local index = tonumber(frame.popupNumber:GetText())
    local entry = index and ProEnchantersPopupLog[index]
    local text = entry and entry.location or ""
    if text == "In: Searching..." and not (PEWhoPending and PEWhoPending.entry == entry) then
        text = "" -- a search that never finished (a /reload in the middle of it)
    end
    frame.locationText:SetText(text)
end

local function PEWhoFinish(text, answered)
    local pending = PEWhoPending
    PEWhoPending = nil
    PEWhoMute(false)
    if answered then
        PEWhoHideFriendsIfOpened()
        if C_Timer and C_Timer.After then
            C_Timer.After(0, PEWhoHideFriendsIfOpened) -- in case it opens right after the answer
        end
    end
    if pending then
        pending.entry.location = text
    end
    PEPopupRefreshLocation()
end

function PEPopupGetLocation(index)
    local entry = index and ProEnchantersPopupLog[index]
    if not entry or type(entry.name) ~= "string" or entry.name == "" then
        return
    end
    if PEWhoPending then
        return -- one at a time; the game answers in a moment
    end
    if not (C_FriendList and C_FriendList.SendWho and C_FriendList.GetWhoInfo) then
        entry.location = "In: Not available"
        PEPopupRefreshLocation()
        return
    end
    local name = string.gsub(entry.name, "%-.*", "")
    peWhoSerial = peWhoSerial + 1
    local serial = peWhoSerial
    PEWhoPending = { entry = entry, key = PEIgnoreKey(name), serial = serial }
    entry.location = "In: Searching..."
    PEPopupRefreshLocation()
    PEWhoMute(true)
    C_FriendList.SendWho('n-"' .. name .. '"') -- the exact name (full "First Last" on WoW Forever)
    C_Timer.After(PE_WHO_TIMEOUT, function()
        -- no answer (the game allows a /who every few seconds): try again
        if PEWhoPending and PEWhoPending.serial == serial then
            PEWhoFinish("In: No answer, try again")
        end
    end)
end

-- WHO_LIST_UPDATE: find the player in the results (a /who also lists names that only start the same)
function PEOnWhoListUpdate()
    local pending = PEWhoPending
    if not pending then
        return
    end
    local count = C_FriendList.GetNumWhoResults and C_FriendList.GetNumWhoResults() or 0
    for i = 1, (tonumber(count) or 0) do
        local info = C_FriendList.GetWhoInfo(i)
        if info and PEIgnoreKey(info.fullName or info.name or "") == pending.key then
            local area = info.area
            if type(area) == "string" and area ~= "" then
                PEWhoFinish("In: " .. area, true)
            else
                PEWhoFinish("In: Unknown", true)
            end
            return
        end
    end
    PEWhoFinish("In: Not found", true) -- offline, the other faction, or not listed
end

function PEChangePopUpBody(popupType, index)

    -- 15.2.8: the Rate pop up's frames (CustomerRatings.lua) are hidden unless it is a Rate pop up
    if ProEnchantersPopupFrame.HideRateFrames then
        ProEnchantersPopupFrame.HideRateFrames()
    end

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

    elseif popupType == "rate" and PEShowRatePopupBody then
        ProEnchantersPopupFrame.popupName:SetText("Rate Player - Pro Enchanters")
        ProEnchantersPopupFrame.popupNumber:SetText(tostring(index))
        ProEnchantersPopupFrame.NoPopupsText:Hide()
        ProEnchantersPopupFrame.HideInvFrames()
        ProEnchantersPopupFrame.HideCusReqFrames()
        ProEnchantersPopupFrame.HideDelayedWOFrames()
        ProEnchantersPopupFrame.HideExpenseFrames()
        ProEnchantersPopupFrame.ChangeButtonFrames(popupType)
        ProEnchantersPopupFrame.PopupSetHeight(200)
        PEShowRatePopupBody(index)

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
    PEPopupRefreshLocation()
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
            PENoteCustomerRequest(lowername, ProEnchantersPopupLog[index].specific)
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

    elseif popupType == "rate" then
        if PERatePopupButton then
            PERatePopupButton(index, button) -- CustomerRatings.lua
        else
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

    -- The name is a button: clicking it whispers the player (ProEnchantersPopupFrame.SetInviteName)
    local playerName = CapFirstLetter(ProEnchantersPopupLog[index].name)
    local msg = ProEnchantersPopupLog[index].msg
    local popupType = ProEnchantersPopupLog[index].type

    -- Show/Hide the Popup Fields in the body and set text for Invite
    PEChangePopUpBody(popupType,index)
    ProEnchantersPopupFrame.SetPopUpInvMsg(msg)
    local specific = ProEnchantersPopupLog[index].specific
    local specificText
    if specific and CombinedEnchants and CombinedEnchants[specific.enchant] then
        -- asked through an Enchant Specific Trigger: Invite sends that enchant's message
        specificText = GREEN .. "(" .. CombinedEnchants[specific.enchant].name .. ")" .. ColorClose
    end
    ProEnchantersPopupFrame.SetInviteName(playerName, ProEnchantersPopupLog[index].name, specificText)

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
    local ignoreCase = (popupType == "cusreq" or popupType == "expense" or popupType == "rate") and type(name) == "string"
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

-- ---------------------------------------------------------------------------
-- 15.2.7: the mats cost of an enchant from Auctionator and/or TSM, in the enchant buttons' tooltips (main window and
-- trade window). Settings > Trades & Enchants > Enchant list: one checkbox for each, both off by default.
--   Auctionator: the last scanned auction price of each mat (Auctionator.API.v1), its vendor price when it has no
--                auction price and Auctionator knows one
--   TSM:         each mat's DBMarket (TSM's market value, an average over the last weeks), VendorBuy when it has none
-- The mats are added up by how many the enchant needs. Bind on Pickup mats can't be bought: they are left out and
-- the tooltip says so. Mats with no price at all are left out too, with a line saying the total is missing some.
-- ---------------------------------------------------------------------------
PE_PRICE_CALLER = "ProEnchanters"
PE_TSM_PRICE_SOURCE = "DBMarket"

function PEAuctionatorPriceAPI()
    local auctionator = rawget(_G, "Auctionator")
    local apis = type(auctionator) == "table" and rawget(auctionator, "API")
    local api = type(apis) == "table" and rawget(apis, "v1")
    if type(api) == "table" and type(api.GetAuctionPriceByItemID) == "function" then
        return api
    end
end

function PETSMPriceAPI()
    local api = rawget(_G, "TSM_API")
    if type(api) == "table" and type(api.GetCustomPriceValue) == "function" then
        return api
    end
end

-- one mat's price in copper from a source ("auctionator" or "tsm"), or nil
function PEMatPrice(source, itemID)
    if source == "auctionator" then
        local api = PEAuctionatorPriceAPI()
        if not api then return nil end
        local ok, price = pcall(api.GetAuctionPriceByItemID, PE_PRICE_CALLER, itemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
        if type(api.GetVendorPriceByItemID) == "function" then
            ok, price = pcall(api.GetVendorPriceByItemID, PE_PRICE_CALLER, itemID)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
    elseif source == "tsm" then
        local api = PETSMPriceAPI()
        if not api then return nil end
        for _, priceSource in ipairs({ PE_TSM_PRICE_SOURCE, "VendorBuy" }) do
            local ok, price = pcall(api.GetCustomPriceValue, priceSource, "i:" .. itemID)
            if ok and type(price) == "number" and price > 0 then
                return price
            end
        end
    end
    return nil
end

-- total copper, how many mats had no price, whether a Bind on Pickup mat was left out
-- (nil when the enchant has no mats the addon knows)
function PEEnchantMatsCost(key, source)
    local reagents = PEOrderedReagents(key)
    if #reagents == 0 then
        return nil
    end
    local bop = PEBopSet()
    local total, missing, hadBoP = 0, 0, false
    for _, r in ipairs(reagents) do
        if bop[r.id] then
            hadBoP = true
        else
            local price = PEMatPrice(source, r.id)
            if price then
                total = total + price * r.qty
            else
                missing = missing + 1
            end
        end
    end
    return math.floor(total + 0.5), missing, hadBoP
end

function PEMatsCostSourcesOn()
    local options = ProEnchantersOptions or {}
    return options["MatsCostAuctionator"] == true, options["MatsCostTSM"] == true
end

-- The lines for an enchant button's tooltip; true when something was added
function PEAddMatsCostTooltipLines(key)
    if not key then
        return false
    end
    local useAuctionator, useTSM = PEMatsCostSourcesOn()
    if not (useAuctionator or useTSM) then
        return false
    end
    local rows = {}
    if useAuctionator and PEAuctionatorPriceAPI() then
        rows[#rows + 1] = { label = "Mats cost (Auctionator):", source = "auctionator" }
    end
    if useTSM and PETSMPriceAPI() then
        rows[#rows + 1] = { label = "Mats cost (TSM):", source = "tsm" }
    end
    local added, someMissing, someBoP = false, false, false
    for _, row in ipairs(rows) do
        local total, missing, hadBoP = PEEnchantMatsCost(key, row.source)
        if total then
            if not added then
                GameTooltip:AddLine(" ")
                added = true
            end
            local money
            if total > 0 then
                money = (GetMoneyString and GetMoneyString(total)) or (PECopperText and PECopperText(total)) or tostring(total)
            else
                money = "-"
            end
            GameTooltip:AddDoubleLine(row.label, money, 1, 0.82, 0, 1, 1, 1)
            someMissing = someMissing or missing > 0
            someBoP = someBoP or hadBoP
        end
    end
    if added then
        if someMissing then
            GameTooltip:AddLine("Some mats have no price yet (not counted)", 0.6, 0.6, 0.6, true)
        end
        if someBoP then
            GameTooltip:AddLine("Bind on Pickup mats are not counted", 0.6, 0.6, 0.6, true)
        end
    end
    return added
end

-- 15.2.8: with Auctionator or TSM installed, the mats cost line is turned on once by itself (a new install, and
-- once for players who had Pro Enchanters before): Auctionator's when it is there (also when TSM is too), else
-- TSM's. Players who already ticked one are left as they are. Checked at login, when every add-on has loaded;
-- with neither installed nothing is decided, so installing one later still turns it on once.
local function PEAddOnLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        return ok and loaded == true
    end
    if IsAddOnLoaded then
        local ok, loaded = pcall(IsAddOnLoaded, name)
        return ok and (loaded == true or loaded == 1)
    end
    return false
end

function PEApplyMatsCostDefaults()
    local options = ProEnchantersOptions
    if type(options) ~= "table" or options["MatsCostDefaultsApplied"] == true then
        return
    end
    local hasAuctionator = PEAuctionatorPriceAPI() ~= nil or PEAddOnLoaded("Auctionator")
    local hasTSM = PETSMPriceAPI() ~= nil or PEAddOnLoaded("TradeSkillMaster")
    if not (hasAuctionator or hasTSM) then
        return
    end
    options["MatsCostDefaultsApplied"] = true
    if options["MatsCostAuctionator"] == true or options["MatsCostTSM"] == true then
        return
    end
    if hasAuctionator then
        options["MatsCostAuctionator"] = true
    else
        options["MatsCostTSM"] = true
    end
end

local matsCostLoginFrame = CreateFrame("Frame")
matsCostLoginFrame:RegisterEvent("PLAYER_LOGIN")
matsCostLoginFrame:SetScript("OnEvent", function()
    PEApplyMatsCostDefaults()
end)

-- Settings > Trades & Enchants > Enchant list: the two checkboxes
function PECreateMatsCostSettings(parent)
    local rows = {}
    local function check(option, text, tipLines, loaded)
        local header = parent:CreateFontString(nil, "OVERLAY")
        header:SetFontObject(_G.ProEnchantersUIFont or GameFontHighlight)
        header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        header:SetText(text)
        local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
        cb:SetPoint("LEFT", header, "RIGHT", 10, 0)
        cb:SetSize(24, 24)
        cb:SetHitRectInsets(0, 0, 0, 0)
        cb:SetChecked(ProEnchantersOptions[option] == true)
        cb:SetScript("OnClick", function(self)
            ProEnchantersOptions[option] = self:GetChecked() and true or false
        end)
        cb:SetScript("OnShow", function(self)
            self:SetChecked(ProEnchantersOptions[option] == true)
        end)
        cb:SetScript("OnEnter", function(self)
            if ProEnchantersOptions["EnableTooltips"] == true then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                for _, line in ipairs(tipLines) do
                    GameTooltip:AddLine(line, 1, 1, 1, true)
                end
                if not loaded() then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine(option == "MatsCostTSM" and "TSM is not loaded" or "Auctionator is not loaded", 1, 0.5, 0.5, true)
                end
                GameTooltip:Show()
            end
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        header.checkbox = cb
        return header
    end
    rows.auctionator = check("MatsCostAuctionator", "Show the mats cost from Auctionator in enchant tooltips", {
        "The enchant buttons' tooltips (main window and trade window) show what the enchant's mats cost: each mat's last scanned Auctionator price, times how many the enchant needs.",
        "Scan the Auction House with Auctionator to keep the prices current.",
    }, function() return PEAuctionatorPriceAPI() ~= nil end)
    rows.tsm = check("MatsCostTSM", "Show the mats cost from TSM in enchant tooltips", {
        "The enchant buttons' tooltips (main window and trade window) show what the enchant's mats cost: each mat's TSM market value (DBMarket), times how many the enchant needs.",
        "With both ticked, both lines are shown.",
    }, function() return PETSMPriceAPI() ~= nil end)
    return rows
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
    PEScaleWindow(frame) -- Settings > General > Window scale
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
        if #keys == 0 then PEListPrint("no favorite enchants yet (right-click an enchant to favorite it).") return end
        if PEMakeCombinedList(bop) then PEListPrint("made '" .. PE_COMBINED_NAME .. "'.") end
    elseif mode == "each" then
        if #keys == 0 then PEListPrint("no favorite enchants yet (right-click an enchant to favorite it).") return end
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
        if #keys == 0 then PEListPrint("no favorite enchants yet (right-click an enchant to favorite it).") return end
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
-- ---------------------------------------------------------------------------
-- Raid icon on yourself when a customer joins (Settings > Raid Icon Button)
--
-- SetRaidTarget is protected on WoW Forever (and mainline 12.0+): an addon can't call it, only a secure button the
-- player clicks can. So there a glowing button with the chosen icon is shown when a customer joins your group; one
-- click puts the icon on you and the button goes away. Older clients still get the icon set directly.
-- The button runs the game's own "/tm [@player] N" command. It is only shown while you don't have that icon, because
-- clicking it again would take the icon off. Secure buttons can't be shown, hidden or changed in combat: that waits
-- until combat ends.
-- Right-drag moves it (position saved), right-click hides it until the next customer.
-- ---------------------------------------------------------------------------
PERaidIconPending = nil     -- icon waiting for combat to end before the button can be shown
PERaidIconHidePending = false

function PERaidIconNeedsButton()
    if WOW_PROJECT_ID == 18 then
        return true
    end
    local build = select(4, GetBuildInfo())
    return type(build) == "number" and build >= 120000
end

local function PERaidIconTexture(index)
    return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index
end

-- The icon on you. On WoW Forever (12.0 rules) GetRaidTargetIndex gives addons a "secret" number that can't be
-- compared, so there it can't be read: the second value says whether the first one is real.
local function PERaidIconMine()
    if not GetRaidTargetIndex then
        return nil, false
    end
    local ok, value = pcall(GetRaidTargetIndex, "player")
    if not ok or (issecretvalue and issecretvalue(value)) then
        return nil, false
    end
    return value, true
end

-- Whether you are wearing this icon: read from the game when it allows it, otherwise what the addon knows,
-- the icon you last clicked the button for, in this group.
PERaidIconApplied = nil
local function PERaidIconHas(index)
    local mine, known = PERaidIconMine()
    if known then
        PERaidIconApplied = mine
        return mine == index
    end
    return PERaidIconApplied ~= nil and PERaidIconApplied == index and IsInGroup() == true
end

local function PERaidIconCommand(index)
    local slash = (type(SLASH_TARGET_MARKER1) == "string" and SLASH_TARGET_MARKER1 ~= "") and SLASH_TARGET_MARKER1 or "/tm"
    return slash .. " [@player] " .. index
end

local function PERaidIconSavePosition(button)
    local point, _, relPoint, x, y = button:GetPoint(1)
    if point then
        ProEnchantersOptions["RaidIconButtonPos"] = { point, relPoint, x, y }
    end
end

local function PERaidIconPlace(button)
    button:ClearAllPoints()
    local pos = ProEnchantersOptions and ProEnchantersOptions["RaidIconButtonPos"]
    if type(pos) == "table" and pos[1] then
        button:SetPoint(pos[1], UIParent, pos[2] or pos[1], tonumber(pos[3]) or 0, tonumber(pos[4]) or 0)
    else
        button:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 200)
    end
end

function PECreateRaidIconButton()
    if ProEnchantersRaidIconButton then
        return ProEnchantersRaidIconButton
    end
    local button = CreateFrame("Button", "ProEnchantersRaidIconButton", UIParent, "SecureActionButtonTemplate")
    PEScaleWindow(button) -- Settings > General > Window scale
    button:SetSize(48, 48)
    button:SetFrameStrata("HIGH")
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("useOnKeyDown", false)
    button:RegisterForDrag("RightButton")
    button:SetAttribute("type1", "macro")
    button:Hide()

    -- pulsing gold glow behind the icon
    local glow = button:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1, 0.82, 0.2)
    glow:SetPoint("CENTER")
    glow:SetSize(96, 96)
    button.glow = glow
    local pulse = glow.CreateAnimationGroup and glow:CreateAnimationGroup()
    if pulse then
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.25)
        fade:SetDuration(0.7)
        button.pulse = pulse
    end

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    button.icon = icon
    local hl = button:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
    hl:SetAllPoints()

    PERaidIconPlace(button)

    button:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then
            return
        end
        self:StartMoving()
    end)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        PERaidIconSavePosition(self)
        self.dragStoppedAt = GetTime()
    end)
    -- runs after the secure click: right-click (not a drag) hides it; a left click is seen through RAID_TARGET_UPDATE
    button:SetScript("PostClick", function(self, mouse, down)
        if down then
            return
        end
        if mouse == "RightButton" then
            -- the right-click that ends a drag is not a "hide"
            if self.dragStoppedAt and GetTime() - self.dragStoppedAt < 0.5 then
                self.dragStoppedAt = nil
                return
            end
            PEHideRaidIconButton()
        elseif mouse == "LeftButton" then
            -- the icon is on you now (the game may not let the addon read it back to check)
            PERaidIconApplied = self.index
            PEHideRaidIconButton()
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Pro Enchanters")
        GameTooltip:AddLine("Click: put this raid icon on yourself", 1, 1, 1)
        GameTooltip:AddLine("Right-click: hide this button", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Right-drag: move this button", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnHide", function(self)
        if self.pulse then self.pulse:Stop() end
    end)
    button:SetScript("OnShow", function(self)
        if self.pulse then self.pulse:Play() end
    end)
    return button
end

-- Shows the button for this icon (1 to 8), or hides it (0) - waits for combat to end if needed
function PEShowRaidIconButton(index)
    index = tonumber(index) or 0
    if index < 1 or index > 8 or not IsInGroup() or PERaidIconHas(index) then
        PEHideRaidIconButton()
        return
    end
    if InCombatLockdown() then
        PERaidIconPending = index
        PERaidIconHidePending = false
        return
    end
    PERaidIconPending = nil
    PERaidIconHidePending = false
    local button = PECreateRaidIconButton()
    button.index = index
    button:SetAttribute("macrotext1", PERaidIconCommand(index))
    button.icon:SetTexture(PERaidIconTexture(index))
    button:Show()
end

function PEHideRaidIconButton()
    PERaidIconPending = nil
    local button = ProEnchantersRaidIconButton
    if not (button and button:IsShown()) then
        return
    end
    if InCombatLockdown() then
        PERaidIconHidePending = true
        return
    end
    PERaidIconHidePending = false
    button:Hide()
end

-- The icon is on you now, or you left the group: the button is not needed any more
function PERaidIconCheck()
    local button = ProEnchantersRaidIconButton
    local wanted = (button and button:IsShown() and button.index) or PERaidIconPending
    if not wanted then
        return
    end
    if not IsInGroup() or PERaidIconHas(wanted) then
        PEHideRaidIconButton()
    end
end

-- A customer joined: the icon from Settings > Raid Icon Button (0 = None)
function PEApplyRaidIcon(iconIndex)
    iconIndex = tonumber(iconIndex) or 0
    if iconIndex < 1 or iconIndex > 8 then
        return
    end
    if PERaidIconHas(iconIndex) then
        return -- already on you (setting it again would take it off)
    end
    if PERaidIconNeedsButton() then
        PEShowRaidIconButton(iconIndex)
    elseif SetRaidTarget then
        SetRaidTarget("player", iconIndex)
        PERaidIconApplied = iconIndex
    end
end

-- The Raid Icon Button dropdown changed: a button already on screen follows it
function PERaidIconOptionChanged(iconIndex)
    local button = ProEnchantersRaidIconButton
    if (button and button:IsShown()) or PERaidIconPending then
        PEShowRaidIconButton(iconIndex)
    end
end

do
    local PERaidIconEvents = CreateFrame("Frame")
    PERaidIconEvents:RegisterEvent("RAID_TARGET_UPDATE")
    PERaidIconEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
    PERaidIconEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
    PERaidIconEvents:SetScript("OnEvent", function(self, event)
        if event == "GROUP_ROSTER_UPDATE" and not IsInGroup() then
            PERaidIconApplied = nil -- a new group starts without your icon
        end
        if event == "PLAYER_REGEN_ENABLED" then
            if PERaidIconHidePending then
                PEHideRaidIconButton()
            elseif PERaidIconPending then
                PEShowRaidIconButton(PERaidIconPending)
            end
        end
        PERaidIconCheck()
    end)
end

-- Shift+Right-click on an enchant or crafting button: sends the recipe's clickable profession link to the
-- customer, the same way Shift+Left-click sends the mats (a whisper with "Whisper mats" on, the party or raid when
-- they are in it, otherwise a whisper; the party or raid with no customer).
function PESendRecipeLink(link, customerName)
    if not link then
        print("|cFFFFA500No Enchanting link for this enchant from the game right now, nothing was sent|r")
        return false
    end
    local cusName = strtrim(tostring(customerName or ""))
    if ProEnchantersOptions["WhisperMats"] == true and cusName ~= "" then
        SendChatMessage(link, "WHISPER", nil, cusName)
    elseif cusName ~= "" and CheckIfPartyMember(cusName) == true then
        SendChatMessage(CapFirstLetter(cusName) .. ": " .. link, IsInRaid() and "RAID" or "PARTY")
    elseif cusName ~= "" then
        SendChatMessage(link, "WHISPER", nil, cusName)
    else
        SendChatMessage(link, IsInRaid() and "RAID" or "PARTY")
    end
    -- the customer has had a message from you: no invite whispers on top of it for a while
    if cusName ~= "" then
        PEMarkRecentlyWhispered(cusName)
    end
    return true
end

function PESendEnchantLink(enchantID, customerName)
    return PESendRecipeLink(PEGetEnchantRecipeLink and PEGetEnchantRecipeLink(enchantID), customerName)
end

function PESendCraftLink(spellID, customerName)
    local link = PEGetRecipeLink and PEGetRecipeLink(spellID)
    if not link then
        print("|cFFFFA500No recipe link for this craft from the game right now, nothing was sent|r")
        return false
    end
    return PESendRecipeLink(link, customerName)
end

-- ============================================================================
-- Window scale (Settings > General > Windows and display) and resizable windows
--
-- One scale for every Pro Enchanters window: its size, buttons and text together (SetScale), on top of the
-- game's own UI scale. Presets from 75% to 200%, or Auto: on a screen where the game's UI is scaled down (high
-- resolutions, pixel-perfect scales) the windows grow back to the size they have at 1080p, never below 100%.
-- The panel on the trade window is not in it: it always matches the trade window it sits on.
-- Resizing: the bottom-right corner of the main window, the Enchants window and the list windows changes
-- their width and height (not the size of what is in them), within limits that keep everything usable.
-- ============================================================================
PE_SCALE_PRESETS = { 0.75, 0.85, 1, 1.15, 1.3, 1.5, 1.75, 2 }
PE_SCALE_MIN, PE_SCALE_MAX = 0.5, 2
PE_SCALE_REFERENCE = 768 / 1080 -- the game's UI scale at which 1 unit is 1 pixel on a 1080p screen
PE_SCALED_WINDOWS = {
	"ProEnchantersWorkOrderFrame", "ProEnchantersOptionsFrame", -- (the Enchants window is a child of the main one)
	"ProEnchantersCreditsFrame", "ProEnchantersColorsFrame", "ProEnchantersSoundsFrame", "ProEnchantersPopupFrame",
	"ProEnchantersTriggersFrame", "ProEnchantersIgnoredPlayersFrame", "ProEnchantersEnchantSuggestFrame", "ProEnchantersHighValueFrame",
	"ProEnchantersEnchantTriggersFrame", "ProEnchantersWhisperTriggersFrame", "ProEnchantersImportFrame",
	"ProEnchantersGoldFrame", "ProEnchantersGoldPerHourFrame", "ProEnchantersMsgLogContextFrame",
	"ProEnchantersMsgLogFrame", "ProEnchantersQuestionTriggersFrame", "ProEnchantersWhatsNewFrame",
	"ProEnchantersDataFrame", "ProEnchantersTSMFrame", "ProEnchantersRaidIconButton", "ProEnchantersBreakdownFrame",
	"ProEnchantersOtherServicesFrame", "ProEnchantersPortalCustomersFrame", "ProEnchantersBotCounterFrame",
}

-- Auto: as big as at 1080p when the game's UI is scaled down for a bigger screen, never smaller than 100%
function PEAutoUIScale()
	local effective = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	if type(effective) ~= "number" or effective <= 0 then
		return 1
	end
	local scale = math.floor(PE_SCALE_REFERENCE / effective / 0.05 + 0.5) * 0.05
	return math.min(math.max(scale, 1), PE_SCALE_MAX)
end

-- The scale in use: ProEnchantersOptions.UIScale is "auto" or a number (1 = 100%, the default)
function PEGetUIScale()
	local value = ProEnchantersOptions and ProEnchantersOptions.UIScale
	if value == "auto" then
		return PEAutoUIScale()
	end
	value = tonumber(value)
	if not value then
		return 1
	end
	return math.min(math.max(value, PE_SCALE_MIN), PE_SCALE_MAX)
end

-- Scales one window. keepPlace: a window already on screen keeps its top-left corner where it is.
-- A secure button (the raid icon button) can only change outside combat: done when combat ends.
local PEScalePending = false
function PEScaleWindow(frame, keepPlace)
	if type(frame) == "table" and not frame.SetScale and type(frame.frame) == "table" then
		frame = frame.frame -- the message log's right-click menu is kept as { frame = ..., ... }
	end
	if type(frame) ~= "table" or not frame.SetScale or not frame.GetScale then
		return
	end
	local scale = PEGetUIScale()
	local old = frame:GetScale() or 1
	if math.abs(old - scale) < 0.001 then
		return
	end
	if frame.IsProtected and frame:IsProtected() and InCombatLockdown and InCombatLockdown() then
		PEScalePending = true
		return
	end
	local left, top
	if keepPlace and frame.GetNumPoints and frame:GetNumPoints() > 0 then
		local _, relativeTo = frame:GetPoint(1)
		if relativeTo == nil or relativeTo == UIParent then
			left, top = frame:GetLeft(), frame:GetTop()
		end
	end
	frame:SetScale(scale)
	if left and top then
		local x, y = left * old / scale, top * old / scale
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
		if frame == _G["ProEnchantersRaidIconButton"] and ProEnchantersOptions then
			ProEnchantersOptions["RaidIconButtonPos"] = { "TOPLEFT", "BOTTOMLEFT", x, y }
		end
	end
end

-- Every window that exists; ones made later (opened for the first time) get it when they are made
function PEApplyUIScale(keepPlace)
	for _, name in ipairs(PE_SCALED_WINDOWS) do
		PEScaleWindow(_G[name], keepPlace)
	end
end

-- Settings: a preset ("auto" or a number), applied to every window at once
function PESetUIScale(value)
	if not ProEnchantersOptions then
		return
	end
	if value ~= "auto" then
		value = tonumber(value)
		if not value then
			return
		end
		value = math.min(math.max(value, PE_SCALE_MIN), PE_SCALE_MAX)
	end
	ProEnchantersOptions.UIScale = value
	PEApplyUIScale(true)
	if PEUpdateScaleSetting then
		PEUpdateScaleSetting()
	end
end

-- "Auto (130%)" / "115%"
function PEUIScaleText(value)
	if value == "auto" then
		return "Auto (" .. math.floor(PEAutoUIScale() * 100 + 0.5) .. "%)"
	end
	return math.floor((tonumber(value) or 1) * 100 + 0.5) .. "%"
end

local scaleEvents = CreateFrame("Frame")
scaleEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
scaleEvents:RegisterEvent("UI_SCALE_CHANGED")
scaleEvents:RegisterEvent("DISPLAY_SIZE_CHANGED")
scaleEvents:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_ENABLED" then
		if PEScalePending then
			PEScalePending = false
			PEApplyUIScale(true)
		end
	elseif ProEnchantersOptions and ProEnchantersOptions.UIScale == "auto" then
		-- Auto follows the game's UI scale and the screen size
		PEApplyUIScale(true)
		if PEUpdateScaleSetting then
			PEUpdateScaleSetting()
		end
	end
end)

-- /pescale 115, /pescale auto, /pescale (back to 100%): also a way back if a big scale puts the settings off screen
SLASH_PROENCHANTERSSCALE1 = "/pescale"
SlashCmdList["PROENCHANTERSSCALE"] = function(msg)
	msg = strtrim(string.lower(msg or ""))
	local tag = "|cFF800080ProEnchanters|r: "
	if msg == "auto" then
		PESetUIScale("auto")
	elseif msg == "" then
		PESetUIScale(1)
	else
		local number = tonumber((msg:gsub("%%", "")))
		if not number then
			print(tag .. "/pescale 75 to 200 (percent), /pescale auto, or /pescale on its own for 100%.")
			return
		end
		if number > 5 then
			number = number / 100
		end
		PESetUIScale(number)
	end
	print(tag .. "window scale " .. PEUIScaleText(ProEnchantersOptions and ProEnchantersOptions.UIScale or 1) .. ".")
end

-- The panel on the trade window: always the trade window's own scale, so it lines up with it exactly
-- (same width under the trade window, buttons in proportion), whatever scale the trade window has.
function PEMatchTradeFrameScale(...)
	local trade = TradeFrame
	if not (trade and trade.GetEffectiveScale and UIParent and UIParent.GetEffectiveScale) then
		return
	end
	local parentScale = UIParent:GetEffectiveScale()
	if not parentScale or parentScale <= 0 then
		return
	end
	local scale = trade:GetEffectiveScale() / parentScale
	for i = 1, select("#", ...) do
		local frame = select(i, ...)
		if frame and frame.SetScale and math.abs((frame:GetScale() or 1) - scale) > 0.001 then
			frame:SetScale(scale)
		end
	end
end

-- ---------------------------------------------------------------------------
-- Resizable windows: a corner to drag (bottom right), limits, the size kept between sessions
-- (ProEnchantersOptions.WindowSizes[key]) and onResize(frame, width, height) to fit what is inside.
-- ---------------------------------------------------------------------------
function PESaveWindowSize(frame, key)
	if not (key and ProEnchantersOptions and frame) then
		return
	end
	if type(ProEnchantersOptions.WindowSizes) ~= "table" then
		ProEnchantersOptions.WindowSizes = {}
	end
	ProEnchantersOptions.WindowSizes[key] = { math.floor(frame:GetWidth() + 0.5), math.floor(frame:GetHeight() + 0.5) }
end

function PESetResizeLimits(frame, minW, minH, maxW, maxH)
	frame:SetResizable(true)
	if frame.SetResizeBounds then
		frame:SetResizeBounds(minW, minH, maxW, maxH)
	else
		if frame.SetMinResize then
			frame:SetMinResize(minW, minH)
		end
		if frame.SetMaxResize then
			frame:SetMaxResize(maxW, maxH)
		end
	end
end

function PEMakeResizable(frame, spec)
	if not frame or frame.peResize then
		return
	end
	frame.peResize = spec
	local maxW, maxH = spec.maxW or 1600, spec.maxH or 1200
	PESetResizeLimits(frame, spec.minW, spec.minH, maxW, maxH)
	if not spec.noGrip then
		local grip = CreateFrame("Button", nil, frame)
		grip:SetSize(16, 16)
		grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
		grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
		grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
		grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
		grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
		grip:SetScript("OnMouseDown", function()
			frame:StartSizing("BOTTOMRIGHT")
		end)
		grip:SetScript("OnMouseUp", function()
			frame:StopMovingOrSizing()
			PESaveWindowSize(frame, spec.key)
		end)
		frame.peGrip = grip
	end
	frame:HookScript("OnSizeChanged", function(self, width, height)
		if spec.onResize then
			spec.onResize(self, width or self:GetWidth(), height or self:GetHeight())
		end
	end)
	local saved = spec.key and ProEnchantersOptions and type(ProEnchantersOptions.WindowSizes) == "table"
		and ProEnchantersOptions.WindowSizes[spec.key]
	if type(saved) == "table" then
		local width = math.min(math.max(tonumber(saved[1]) or frame:GetWidth(), spec.minW), maxW)
		local height = math.min(math.max(tonumber(saved[2]) or frame:GetHeight(), spec.minH), maxH)
		frame:SetSize(width, height)
	end
	if spec.onResize then
		spec.onResize(frame, frame:GetWidth(), frame:GetHeight())
	end
end

-- Puts every resizable window back to the size it was made with (and the scale to 100% if asked)
function PEResetWindowSizes()
	if ProEnchantersOptions then
		ProEnchantersOptions.WindowSizes = {}
	end
	for _, name in ipairs(PE_SCALED_WINDOWS) do
		local frame = _G[name]
		local spec = type(frame) == "table" and frame.peResize
		if spec and spec.defaultW and spec.defaultH then
			frame:SetSize(spec.defaultW, spec.defaultH)
		end
	end
	-- the main window and its Enchants window: their normal width (a minimized main window stays minimized)
	local main = ProEnchantersWorkOrderFrame
	if main and main:GetHeight() >= 240 then
		main:SetSize(PE_MAIN_MIN_WIDTH, 630)
	elseif main then
		main:SetWidth(PE_MAIN_MIN_WIDTH)
	end
	if ProEnchantersWorkOrderEnchantsFrame then
		ProEnchantersWorkOrderEnchantsFrame:SetWidth(PE_ENCHANTS_MIN_WIDTH)
	end
end

-- ---------------------------------------------------------------------------
-- Settings > General > Windows and display:
--   Window scale: [Auto] [75%] [85%] [100%] [115%] [130%] [150%] [175%] [200%]  (Auto now: 130%)
--   [Reset window sizes]  every window back to its normal width and height
-- style: font, fontFile, fontSize, buttonColor, selectedColor
-- ---------------------------------------------------------------------------
function PECreateScaleSetting(scrollChild, style)
	style = style or {}
	local block = CreateFrame("Frame", nil, scrollChild)
	block:SetSize(700, 58)
	local function tip(region, lines)
		region:SetScript("OnEnter", function(self)
			if ProEnchantersOptions and ProEnchantersOptions["EnableTooltips"] == true then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				for i, line in ipairs(lines) do
					if i == 1 then
						GameTooltip:AddLine(line)
					else
						GameTooltip:AddLine(line, 1, 1, 1, true)
					end
				end
				GameTooltip:Show()
			end
		end)
		region:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	local scaleTip = {
		"Window scale",
		"Makes every Pro Enchanters window bigger or smaller: the window, its buttons and its text together, on top of the game's own UI scale. The panel on the trade window always matches the trade window instead.",
		"Auto: when the game's UI is scaled down for a big screen (1440p, 4K), the windows grow back to the size they have on a 1080p screen. Never smaller than 100%.",
		"/pescale 100 puts it back to 100% if a window ends up off your screen.",
	}
	local label = block:CreateFontString(nil, "OVERLAY")
	label:SetFontObject(style.font or GameFontHighlight)
	label:SetText("Window scale:")
	label:SetPoint("TOPLEFT", block, "TOPLEFT", 0, -5)
	local labelHover = CreateFrame("Frame", nil, block)
	labelHover:SetAllPoints(label)
	labelHover:EnableMouse(true)
	tip(labelHover, scaleTip)

	local function makeButton(text, width)
		local button = CreateFrame("Button", nil, block)
		button:SetSize(width, 22)
		local bg = button:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(button)
		button.bg = bg
		button:SetText(text)
		local fs = button:GetFontString()
		if fs and style.fontFile then
			fs:SetFont(style.fontFile, style.fontSize or 12, "")
		end
		button:SetNormalFontObject("GameFontHighlight")
		button:SetHighlightFontObject("GameFontNormal")
		return button
	end

	block.scaleButtons = {}
	local previous
	local values = { "auto" }
	for _, value in ipairs(PE_SCALE_PRESETS) do
		table.insert(values, value)
	end
	for _, value in ipairs(values) do
		local button = makeButton(value == "auto" and "Auto" or PEUIScaleText(value), value == "auto" and 50 or 48)
		if previous then
			button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
		else
			button:SetPoint("LEFT", label, "RIGHT", 10, 0)
		end
		button.value = value
		button:SetScript("OnClick", function()
			PESetUIScale(value)
		end)
		tip(button, scaleTip)
		table.insert(block.scaleButtons, button)
		previous = button
	end
	local now = block:CreateFontString(nil, "OVERLAY")
	now:SetFontObject(style.font or GameFontHighlight)
	now:SetPoint("LEFT", previous, "RIGHT", 10, 0)
	now:SetTextColor(0.53, 0.53, 0.53)
	block.now = now

	local reset = makeButton("Reset window sizes", 140)
	reset:SetPoint("TOPLEFT", block, "TOPLEFT", 0, -33)
	reset.bg:SetColorTexture(unpack(style.buttonColor or { 0.3, 0.3, 0.3, 1 }))
	reset:SetScript("OnClick", function()
		PEResetWindowSizes()
	end)
	tip(reset, {
		"Reset window sizes",
		"Puts every window you made wider or taller back to its normal size. The window scale stays as it is.",
	})
	local resetHint = block:CreateFontString(nil, "OVERLAY")
	resetHint:SetFontObject(style.font or GameFontHighlight)
	resetHint:SetPoint("LEFT", reset, "RIGHT", 10, 0)
	resetHint:SetTextColor(0.53, 0.53, 0.53)
	resetHint:SetText("Drag the bottom-right corner of a window to make it wider or taller")

	block.style = style
	PE_SCALE_SETTING = block
	PEUpdateScaleSetting()
	return block
end

-- The chosen preset lit up, and what Auto is right now
function PEUpdateScaleSetting()
	local block = PE_SCALE_SETTING
	if not block then
		return
	end
	local chosen = ProEnchantersOptions and ProEnchantersOptions.UIScale or 1
	for _, button in ipairs(block.scaleButtons) do
		local selected = (chosen == "auto" and button.value == "auto")
			or (chosen ~= "auto" and button.value ~= "auto" and math.abs((tonumber(chosen) or 1) - button.value) < 0.001)
		button.bg:SetColorTexture(unpack(selected and (block.style.selectedColor or { 0.5, 0.5, 0.5, 1 })
			or (block.style.buttonColor or { 0.3, 0.3, 0.3, 1 })))
	end
	if chosen == "auto" then
		block.now:SetText("(now " .. PEUIScaleText(PEAutoUIScale()) .. ")")
	elseif tonumber(chosen) then
		local preset = false
		for _, value in ipairs(PE_SCALE_PRESETS) do
			if math.abs(value - tonumber(chosen)) < 0.001 then
				preset = true
			end
		end
		block.now:SetText(preset and "" or ("(now " .. PEUIScaleText(chosen) .. ")"))
	else
		block.now:SetText("")
	end
end

-- ---------------------------------------------------------------------------
-- Message Breakdown (15.1.6, Triggers and Filters > Breakdown): everything that says no to a message, everything
-- that triggers on it, and the enchant it names, so a player can see exactly why a message was or was not taken.
-- PEMessageBreakdown(msg, author) -> { result = "...", filters = { lines }, triggers = { lines }, enchant = { lines } }
-- ---------------------------------------------------------------------------
local PE_BD_LABEL = "|cffffa500" -- orange, like the other headers
local PE_BD_GREY = "|cff888888"
local PE_BD_GREEN = "|cff00ff00"
local PE_BD_RED = "|cffff4040"
local PE_BD_CLOSE = "|r"

-- phrase -> { names } of the enchants (and crafted items) whose request could use it
local function PEBreakdownPhraseOwners()
    local owners = {}
    local function own(phrase, name)
        owners[phrase] = owners[phrase] or {}
        for _, n in ipairs(owners[phrase]) do
            if n == name then
                return
            end
        end
        table.insert(owners[phrase], name)
    end
    for key, info in pairs(CombinedEnchants or {}) do
        local phrases, alone = PEEnchantPhrases(key)
        for _, list in ipairs({ phrases, alone, PEEnchantLooseForms(key) }) do
            for _, phrase in ipairs(list) do
                own(phrase, info.name)
            end
        end
    end
    for _, entry in ipairs(PE_CRAFTED_ITEMS or {}) do
        for _, phrase in ipairs(PECraftedItemPhrases(entry[1])) do
            own(phrase, entry[1])
        end
    end
    return owners
end

local function PEBreakdownOwnersText(owners, phrase)
    local list = owners[phrase]
    if not list or #list == 0 then
        return ""
    end
    local shown = {}
    for i = 1, math.min(#list, 3) do
        shown[i] = (string.gsub(list[i], "^Enchant ", ""))
    end
    local text = table.concat(shown, ", ")
    if #list > 3 then
        text = text .. ", +" .. (#list - 3)
    end
    return PE_BD_GREY .. " (" .. text .. ")" .. PE_BD_CLOSE
end

-- The overall result, as the Test button works it out
local function PEBreakdownResult(msg, author2)
    local filtercheck, printout = PEfilterCheck(msg, author2)
    if filtercheck == "senderfound" or filtercheck == "filterfound" then
        return PE_BD_RED .. "Filtered:" .. PE_BD_CLOSE .. " " .. tostring(printout)
    end
    for _, tword in ipairs(PEGetTriggerWordList()) do
        local finalcheck, _, tfound, breakloop = PEMsgCheck(msg, author2, tword)
        if finalcheck == "passed" then
            if tword ~= PE_SPECIFIC_TRIGGER_WORD and tword ~= PE_EXP_TRIGGER_WORD then
                tfound = "Your trigger word: " .. PE_BD_GREEN .. tword .. PE_BD_CLOSE
            end
            return PE_BD_GREEN .. "Passes:" .. PE_BD_CLOSE .. " " .. tostring(tfound) ..
                PE_BD_GREY .. " (potential customer invite or pop-up)" .. PE_BD_CLOSE
        end
        if breakloop == true then
            break
        end
    end
    return PE_BD_GREY .. "No trigger: nothing happens with this message." .. PE_BD_CLOSE
end

local function PEBreakdownFilters(msg, author2, owners)
    local lines = {}
    local hits = {}
    PEfilterCheck(msg, author2, nil, hits)
    for _, hit in ipairs(hits) do
        if hit.kind == "ignored" then
            lines[#lines + 1] = PE_BD_LABEL .. "Ignored player:" .. PE_BD_CLOSE .. " " .. tostring(hit.text)
        elseif hit.kind == "word" then
            lines[#lines + 1] = PE_BD_LABEL .. "Your filter word:" .. PE_BD_CLOSE .. " " .. PE_BD_RED .. hit.word .. PE_BD_CLOSE
        elseif hit.kind == "proflink" then
            lines[#lines + 1] = PE_BD_LABEL .. "Profession link filter:" .. PE_BD_CLOSE .. " trade:"
        elseif hit.kind == "city" then
            lines[#lines + 1] = PE_BD_LABEL .. "Generated filter (other city):" .. PE_BD_CLOSE .. " " .. PE_BD_RED .. hit.word .. PE_BD_CLOSE
        elseif hit.kind == "item" then
            lines[#lines + 1] = PE_BD_LABEL .. "Generated filter (crafted item not learned):" .. PE_BD_CLOSE .. " " ..
                PE_BD_RED .. hit.word .. PE_BD_CLOSE .. PEBreakdownOwnersText(owners, hit.word)
        else
            lines[#lines + 1] = PE_BD_LABEL .. "Generated filter (not learned):" .. PE_BD_CLOSE .. " " ..
                PE_BD_RED .. hit.word .. PE_BD_CLOSE .. PEBreakdownOwnersText(owners, hit.word)
        end
    end
    if #lines == 0 then
        lines[1] = PE_BD_GREY .. "No relevant filters." .. PE_BD_CLOSE
    end
    return lines
end

local function PEBreakdownTriggers(msg, author2, owners)
    local lines = {}
    local function add(label, word, extra)
        lines[#lines + 1] = PE_BD_LABEL .. label .. PE_BD_CLOSE .. " " .. PE_BD_GREEN .. tostring(word) .. PE_BD_CLOSE .. (extra or "")
    end
    -- your trigger words
    for _, tword in ipairs((ProEnchantersOptions and ProEnchantersOptions.triggerwords) or {}) do
        local finalcheck, printout = PEMsgCheck(msg, author2, tword)
        if finalcheck == "passed" then
            add("Your trigger word:", tword)
        elseif finalcheck == "inword" then
            lines[#lines + 1] = PE_BD_GREY .. "Inside another word (not counted): " .. tostring(tword) .. PE_BD_CLOSE
        end
    end
    -- Enchant Specific Triggers: every row and word found (and the ones skipped because not learned)
    local lower = string.lower(PEStripChatLinks and PEStripChatLinks(msg) or msg)
    for _, row in ipairs(PEGetEnchantTriggers()) do
        local info = row.enchant and CombinedEnchants and CombinedEnchants[row.enchant]
        if info then
            for _, word in ipairs(row.triggers or {}) do
                if word ~= "" and PEMsgCheck(msg, author2 or "", word) == "passed" then
                    local name = PE_BD_GREY .. " (" .. (string.gsub(info.name, "^Enchant ", "")) .. ")" .. PE_BD_CLOSE
                    if PEIsEnchantAvailable(row.enchant) then
                        add("Enchant Specific Trigger:", word, name)
                    else
                        lines[#lines + 1] = PE_BD_GREY .. "Enchant Specific Trigger, enchant not learned (skipped): " ..
                            tostring(word) .. " (" .. (string.gsub(info.name, "^Enchant ", "")) .. ")" .. PE_BD_CLOSE
                    end
                end
            end
        end
    end
    local row, phrase = PEMatchEnchantTriggerPhrase(msg, true)
    if row and row.enchant and CombinedEnchants[row.enchant] then
        add("Enchant Specific Trigger (by its words):", phrase,
            PE_BD_GREY .. " (" .. (string.gsub(CombinedEnchants[row.enchant].name, "^Enchant ", "")) .. ")" .. PE_BD_CLOSE)
    end
    if PEFavoriteTriggersOn and PEFavoriteTriggersOn() then
        local cache = PEGetFavoriteTriggers()
        local seen = {}
        for _, hit in ipairs(PEPhraseLookupAll(msg, cache.lookup, cache.maxWords)) do
            if not seen[hit.phrase] then
                seen[hit.phrase] = true
                local r = type(hit.kind) == "table" and hit.kind or nil
                local info = r and r.enchant and CombinedEnchants[r.enchant]
                add("Favorite trigger:", hit.phrase,
                    info and (PE_BD_GREY .. " (" .. (string.gsub(info.name, "^Enchant ", "")) .. ")" .. PE_BD_CLOSE) or "")
            end
        end
    end
    -- generated triggers (enchants you have learned)
    if ProEnchantersOptions and ProEnchantersOptions["ExpLearnedTriggers"] == true then
        local cache = PEGetExperimentalTriggers()
        local seen = {}
        for _, hit in ipairs(PEPhraseLookupAll(msg, cache.lookup, cache.maxWords)) do
            if not seen[hit.phrase] then
                seen[hit.phrase] = true
                add("Generated trigger:", hit.phrase, PEBreakdownOwnersText(owners, hit.phrase))
            end
        end
    end
    -- invite words (they only work in whispers)
    for _, word in pairs((ProEnchantersOptions and ProEnchantersOptions.invwords) or {}) do
        if PEInviteWordMatches(lower, word) then
            add("Invite word (whispers only):", word)
        end
    end
    if #lines == 0 then
        lines[1] = PE_BD_GREY .. "No relevant triggers." .. PE_BD_CLOSE
    end
    return lines
end

-- The Question Triggers reply as it is sent (plain text settings applied, a grey | between its chat lines)
function PEBreakdownSentReply(answer, name)
    local sent = PEQuestionSentLines and PEQuestionSentLines(answer, name) or {}
    if #sent == 0 then
        return tostring(answer and answer.text)
    end
    return table.concat(sent, "|cff808080  ||  |r")
end

local function PEBreakdownEnchant(msg, author2)
    local lines = {}
    local key, how, phrase
    if PEQuestionFindEnchant then
        key, how, phrase = PEQuestionFindEnchant(msg)
    end
    if not key or not CombinedEnchants[key] then
        lines[1] = PE_BD_GREY .. "No enchant found in this message." .. PE_BD_CLOSE
        return lines
    end
    local info = CombinedEnchants[key]
    local function line(label, value)
        lines[#lines + 1] = PE_BD_LABEL .. label .. PE_BD_CLOSE .. " " .. tostring(value)
    end
    local howText = how == "link" and " - read from a link" or how == "your word" and " - read from your Enchant Specific Trigger words"
        or (" - read from " .. (phrase and ("\"" .. phrase .. "\"") or tostring(how)))
    line("Enchant found:", info.name .. PE_BD_GREY .. tostring(info.stats or "") .. howText .. PE_BD_CLOSE)
    local learned = PEIsEnchantLearned(key)
    lines[#lines + 1] = learned and (PE_BD_GREEN .. "You have learned this enchant." .. PE_BD_CLOSE)
        or (PE_BD_RED .. "You have not learned this enchant." .. PE_BD_CLOSE)
    if #PEEnchantBoPNeeds(key) > 0 then
        local missing = PEMissingBoPMats(key)
        local names = {}
        for _, need in ipairs(PEEnchantBoPNeeds(key)) do
            names[#names + 1] = need.count .. "x " .. need.name
        end
        line("Bind on Pickup mats:", table.concat(names, ", ") ..
            (#missing == 0 and (PE_BD_GREEN .. " - casts in your bags: " .. PEBoPCastsLeft(key) .. PE_BD_CLOSE)
                or (PE_BD_RED .. " - you are out of: " .. table.concat(missing, ", ") .. PE_BD_CLOSE)))
    end
    local favorite = ProEnchantersOptions and ProEnchantersOptions.favorites and ProEnchantersOptions.favorites[key] == true
    if favorite then
        lines[#lines + 1] = "It is one of your favorites."
    end
    if PEIsHighValueEnchant and PEIsHighValueEnchant(key) then
        lines[#lines + 1] = "It is tagged high value."
    end
    -- your Enchant Specific Triggers for it
    local own = {}
    for _, row in ipairs(PEGetEnchantTriggers()) do
        if row.enchant == key then
            for _, word in ipairs(row.triggers or {}) do
                if word ~= "" and word ~= PE_SPECIFIC_TRIGGER_WORD then
                    own[#own + 1] = word
                end
            end
        end
    end
    line("Your Enchant Specific Trigger words:", #own > 0 and table.concat(own, ", ") or (PE_BD_GREY .. "(none)" .. PE_BD_CLOSE))
    -- its phrases: which are generated triggers, which generated filters, which neither
    local phrases, alone = PEEnchantPhrases(key)
    local all, seen = {}, {}
    for _, list in ipairs({ alone, phrases, PEEnchantLooseForms(key) }) do
        for _, p in ipairs(list) do
            if not seen[p] then
                seen[p] = true
                all[#all + 1] = p
            end
        end
    end
    local trigSet, filtSet = {}, {}
    for _, p in ipairs((PEBuildLearnedTriggerPhrases())) do trigSet[p] = true end
    for _, p in ipairs((PEBuildUnlearnedPhrases())) do filtSet[p] = true end
    local asTrigger, asFilter, neither = {}, {}, {}
    for _, p in ipairs(all) do
        if trigSet[p] then
            asTrigger[#asTrigger + 1] = p
        elseif filtSet[p] then
            asFilter[#asFilter + 1] = p
        else
            neither[#neither + 1] = p
        end
    end
    local options = ProEnchantersOptions or {}
    local off = PE_BD_GREY .. " (setting off)" .. PE_BD_CLOSE
    if #asTrigger > 0 then
        line("Its generated triggers:", table.concat(asTrigger, ", ") .. (options["ExpLearnedTriggers"] == true and "" or off))
    end
    if #asFilter > 0 then
        line("Its generated filters:", table.concat(asFilter, ", ") .. (options["ExpUnlearnedFilters"] == true and "" or off))
    end
    -- not learned: the triggers it would get if you learned it (with what else you know and do not know)
    if not PEIsEnchantAvailable(key) then
        local realAvailable = PEIsEnchantAvailable
        local ok, wouldBe = pcall(function()
            PEIsEnchantAvailable = function(k)
                if k == key then
                    return true
                end
                return realAvailable(k)
            end
            return (PEBuildLearnedTriggerPhrases())
        end)
        PEIsEnchantAvailable = realAvailable
        local would = {}
        for _, p in ipairs(ok and wouldBe or {}) do
            would[p] = true
        end
        local list = {}
        for _, p in ipairs(all) do -- in the same order as its other lines
            if would[p] then
                list[#list + 1] = p
            end
        end
        line("If you learned it, its triggers would be:", #list > 0 and table.concat(list, ", ")
            or (PE_BD_GREY .. "(none: every way of asking for it could also mean an enchant you have not learned)" .. PE_BD_CLOSE))
    end
    if #neither > 0 then
        line("Its phrases used for neither:", table.concat(neither, ", ") .. PE_BD_GREY ..
            (learned and " (also how an enchant you have not learned could be asked for)"
                or " (also how an enchant you know could be asked for)") .. PE_BD_CLOSE)
    end
    -- Question Triggers
    local q = PEGetQuestionSettings and PEGetQuestionSettings()
    if q then
        local answer, reason, partial = PEQuestionAnswer(msg, author2)
        local state = q.Enabled == true and "" or off
        if answer then
            local kinds = { canyou = "\"Can you\" question", howmuch = "\"How much\" question", mats = "\"Mats\" question" }
            line("Question Triggers answer:", (kinds[answer.kind] or tostring(answer.kind)) .. state .. "\n" ..
                PE_BD_GREY .. "Their reply: " .. PE_BD_CLOSE .. PEBreakdownSentReply(answer, author2))
        else
            line("Question Triggers answer:", PE_BD_GREY .. "(not answered: " .. tostring(reason) .. ")" .. PE_BD_CLOSE .. state)
        end
    end
    return lines
end

function PEMessageBreakdown(msg, author2)
    msg, author2 = tostring(msg or ""), tostring(author2 or "")
    local owners = PEBreakdownPhraseOwners()
    return {
        result = PEBreakdownResult(msg, author2),
        filters = PEBreakdownFilters(msg, author2, owners),
        triggers = PEBreakdownTriggers(msg, author2, owners),
        enchant = PEBreakdownEnchant(msg, author2),
    }
end

-- ---------------------------------------------------------------------------
-- Plain text instead of links (15.1.7, Settings > Messages). Item links ("|cnIQ3:|Hitem:14344:...|h[Large
-- Brilliant Shard]|h|r") become "Large Brilliant Shard" with "Send materials as plain text rather than item
-- links", enchant links ("|cff71d5ff|Hspell:20034|h[Enchant Weapon - Crusader]|h|r") become "Enchant Weapon -
-- Crusader" with "Send enchant links as plain text rather than item links", and with "Send plain text materials
-- and enchants as lowercase" they are all lowercase. Every line the addon sends goes through this (see
-- PESendChatMessage), and the Question Trigger replies are split by the length after it. Other links (your
-- profession link, a map pin) are kept. A link takes about 40 hidden characters, so this lets far more fit on
-- one chat line.
-- ---------------------------------------------------------------------------
-- 15.2.3: names the addon writes without a link (the shift+click "Mats Required" message, the "not available"
-- replies, a material the game has not loaded yet) follow the same settings as the links do.
function PEPlainEnchantName(name)
    local options = ProEnchantersOptions
    if type(name) ~= "string" or type(options) ~= "table" or options["PlainEnchants"] ~= true
        or string.find(name, "|H", 1, true) then
        return name -- a link is changed when it is sent (PEPlainChatLinks)
    end
    if options["PlainShortEnchants"] == true then
        name = string.gsub(name, "^[Ee]nchant .- %- ", "")
    end
    if options["PlainLowercase"] == true then
        name = string.lower(name)
    end
    return name
end

function PEPlainMatName(name)
    local options = ProEnchantersOptions
    if type(name) ~= "string" or type(options) ~= "table" or string.find(name, "|H", 1, true) then
        return name
    end
    if options["PlainMats"] == true and options["PlainLowercase"] == true then
        return string.lower(name)
    end
    return name
end

-- 15.2.3: Settings > Messages > "Solo Ench Msg:" (solo linked enchants), the line Shift+Click on an enchant sends (main window
-- enchant buttons, an enchant in a work order). ENCHPLAIN: the enchant's name as text ("Enchant 2H Weapon -
-- Spellblasting"), ENCHSTATS: its stats ("(+65 Spell Power)"), ENCHANT: the enchant as a link, MATS: the mats it
-- needs, CUSTOMER: their name. PROFLINK, LOCATION and MAPPIN are filled in when it is sent, as in every message.
-- The plain text settings work on it as on any line. Empty: the default.
PE_SOLO_LINK_DEFAULT = "ENCHPLAIN ENCHSTATS Mats Required: MATS"

function PESoloLinkTemplate()
    local template = ProEnchantersOptions and ProEnchantersOptions["SoloLinkMsg"]
    if type(template) ~= "string" or strtrim(template) == "" then
        return PE_SOLO_LINK_DEFAULT
    end
    return template
end

function PESoloLinkMessage(key, customerName, template)
    local function literal(text)
        return (string.gsub(tostring(text or ""), "%%", "%%%%"))
    end
    local text = template or PESoloLinkTemplate()
    local enchName, enchStats = GetEnchantName(key)
    local stats = strtrim(tostring(enchStats or ""))
    if stats == "" then
        text = string.gsub(text, " ENCHSTATS", "") -- no double space where an enchant has no stats line
    end
    text = string.gsub(text, "ENCHPLAIN", literal(PEPlainEnchantName(enchName)))
    text = string.gsub(text, "ENCHSTATS", literal(stats))
    if string.find(text, "ENCHANT", 1, true) then
        local link = (PEGetEnchantLink and PEGetEnchantLink(key)) or enchName
        text = string.gsub(text, "ENCHANT%f[^%u]", literal(link))
    end
    if string.find(text, "MATS", 1, true) then
        text = string.gsub(text, "MATS", literal(ProEnchants_GetReagentList(key) or ""))
    end
    if string.find(text, "CUSTOMER", 1, true) then
        local shown = tostring(customerName or "")
        shown = CapFirstLetter and CapFirstLetter(string.gsub(shown, "%-.*", "")) or shown
        text = string.gsub(text, "CUSTOMER", literal(shown))
    end
    return text
end

function PEPlainChatLinks(text)
    local options = ProEnchantersOptions
    if type(text) ~= "string" or type(options) ~= "table" then
        return text
    end
    local mats, enchants = options["PlainMats"] == true, options["PlainEnchants"] == true
    if not mats and not enchants or not string.find(text, "|H", 1, true) then
        return text
    end
    local lower = options["PlainLowercase"] == true
    local short = options["PlainShortEnchants"] == true
    local function plain(kind, name)
        if (kind == "item" and mats) or ((kind == "spell" or kind == "enchant") and enchants) then
            -- 15.2.3 "short form": "Enchant 2H Weapon - Mighty Healing Power" -> "Mighty Healing Power"
            if short and kind ~= "item" then
                -- an Enchanting link reads "Enchanting: Enchant Weapon - Crusader"
                name = string.gsub(name, "^[^:]-: ([Ee]nchant .- %- )", "%1")
                name = string.gsub(name, "^[Ee]nchant .- %- ", "")
            end
            return lower and string.lower(name) or name
        end
        return nil -- kept as it is
    end
    -- with a colour code ("|cff71d5ff", "|cnIQ3:") and without
    text = string.gsub(text, "|c[^|]*|H(%a+):[^|]*|h%[(.-)%]|h|r", plain)
    text = string.gsub(text, "|H(%a+):[^|]*|h%[(.-)%]|h", plain)
    return text
end

-- ===========================================================================
-- 15.2.2: the work order quick view, the tooltip of a customer's name on their work order
--   Bob
--   Requests: 1H - Fiery Weapon, GLV - Healing Power
--   Mats Needed:
--   0/3 [Material 1]      (received / needed, coloured like the trade window: red none, yellow some,
--   2/6 [Material 2]       green all, violet more)
-- ===========================================================================
PE_SLOT_SHORT = {
    ["Weapon"] = "1H", ["2H Weapon"] = "2H", ["Gloves"] = "GLV", ["Bracer"] = "BRC", ["Boots"] = "BTS",
    ["Chest"] = "CHT", ["Cloak"] = "CLK", ["Shield"] = "SHD", ["Off-Hand"] = "OH", ["Necklace"] = "NCK",
}

-- "1H - Fiery Weapon" for "Enchant Weapon - Fiery Weapon"
function PEShortRequestName(key)
    local info = CombinedEnchants and CombinedEnchants[key]
    local name = info and info.name or tostring(key)
    local slot, short = string.match(name, "^Enchant (.-) %- (.+)$")
    if not slot then
        return name
    end
    return (PE_SLOT_SHORT[slot] or string.upper(string.sub(slot, 1, 3))) .. " - " .. short
end

function PEOpenWorkOrderOf(customerName)
    local wanted = string.lower(tostring(customerName or ""))
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        if not frameInfo.Completed and frameInfo.Frame and type(frameInfo.Frame.customerName) == "string"
            and string.lower(frameInfo.Frame.customerName) == wanted then
            return frameInfo
        end
    end
end

-- "1H - Fiery Weapon, 2x GLV - Healing Power" (the enchants still requested, in the order asked)
function PEWorkOrderShortRequests(customerName)
    local frameInfo = PEOpenWorkOrderOf(customerName)
    local order, count = {}, {}
    for _, key in ipairs(frameInfo and frameInfo.Enchants or {}) do
        if not count[key] then
            order[#order + 1] = key
        end
        count[key] = (count[key] or 0) + 1
    end
    local parts = {}
    for _, key in ipairs(order) do
        parts[#parts + 1] = (count[key] > 1 and (count[key] .. "x ") or "") .. PEShortRequestName(key)
    end
    return parts
end

-- The mats for the requested enchants: { { text = "0/3 [link]", have = 0, need = 3 } ... }, by name. Received:
-- what they traded in for this work order, Bind on Pickup mats in your bags, and what they have in the trade
-- window right now when you are trading them.
function PEWorkOrderMatsLines(customerName)
    local frameInfo = PEOpenWorkOrderOf(customerName)
    if not frameInfo or not frameInfo.Enchants or next(frameInfo.Enchants) == nil then
        return {}
    end
    local function linkOf(itemID)
        return select(2, C_Item.GetItemInfo(itemID)) or "Unknown Item"
    end
    local have = {}
    for material, quantity in pairs(frameInfo.ItemsTradedIn or {}) do
        local itemID = tostring(material):match(":(%d+):")
        if itemID then
            local link = linkOf(itemID)
            have[link] = (have[link] or 0) + (tonumber(quantity) or 0)
        end
    end
    local partner = PEGetUnitName and PEGetUnitName("NPC")
    if type(partner) == "string" and string.lower(partner) == string.lower(customerName) and GetTradeTargetItemLink then
        for slot = 1, 6 do
            local itemLink = GetTradeTargetItemLink(slot)
            if itemLink then
                local _, _, quantity = GetTradeTargetItemInfo(slot)
                local link = linkOf(itemLink:match(":(%d+):"))
                have[link] = (have[link] or 0) + (tonumber(quantity) or 0)
            end
        end
    end
    local bopSet = PEGetBoPItemSet and PEGetBoPItemSet() or {}
    if next(bopSet) then
        local _, bagsByID = PESearchInventoryForItems()
        for itemID in pairs(bopSet) do
            local count = tonumber((bagsByID or {})[itemID]) or 0
            if count > 0 then
                have[linkOf(itemID)] = count
            end
        end
    end
    local counts = {}
    for _, key in ipairs(frameInfo.Enchants) do
        counts[key] = (counts[key] or 0) + 1
    end
    local need = {}
    for key, count in pairs(counts) do
        local materials = ProEnchants_GetReagentList(key, count, true) or ""
        for quantity, material in string.gmatch(materials, "(%d+)x ([^,]+)") do
            local itemID = material:match(":(%d+):")
            local link = itemID and linkOf(itemID) or strtrim(material)
            need[link] = (need[link] or 0) + tonumber(quantity)
        end
    end
    local lines = {}
    for link, needed in pairs(need) do
        local got = have[link] or 0
        local color = (got == 0 and RED) or (got < needed and YELLOW) or (got == needed and GREEN) or VIOLET
        lines[#lines + 1] = { text = (color or "") .. got .. "/" .. needed .. (ColorClose or "|r") .. " " .. link,
            have = got, need = needed, name = string.match(link, "%[(.-)%]") or link }
    end
    table.sort(lines, function(a, b) return a.name < b.name end)
    return lines
end

function PEAddWorkOrderQuickView(tooltip, customerName)
    tooltip:AddLine(CapFirstLetter and CapFirstLetter(string.lower(tostring(customerName))) or tostring(customerName))
    local requests = PEWorkOrderShortRequests(customerName)
    tooltip:AddLine("|cFFFFD100Requests:|r |cFFFFFFFF" .. (#requests > 0 and table.concat(requests, ", ") or "none") .. "|r",
        1, 1, 1, true)
    -- Other Services (Experimental)
    local services = PEServices and PEServices.WorkOrderServicesText and PEServices.WorkOrderServicesText(customerName)
    if services then
        tooltip:AddLine("|cFFFFD100Services:|r |cFFFFFFFF" .. services .. "|r", 1, 1, 1, true)
    end
    local mats = PEWorkOrderMatsLines(customerName)
    if #mats > 0 then
        tooltip:AddLine("|cFFFFD100Mats Needed:|r")
        for _, line in ipairs(mats) do
            tooltip:AddLine(line.text)
        end
    end
end

-- 15.2.2: "Enable experimental features" (Settings > General): off by default. Features still being tested,
-- like Other Services (OtherServices.lua), only work with it on. onChange: after a click (the settings window
-- shows or hides the Other Services tab).
function PEExperimentalFeatures()
    return type(ProEnchantersOptions) == "table" and ProEnchantersOptions["ExperimentalFeatures"] == true
end

function PECreateExperimentalSetting(parent, onChange)
    local header = parent:CreateFontString(nil, "OVERLAY")
    header:SetFontObject(_G.ProEnchantersUIFont or GameFontHighlight)
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    header:SetText("Enable experimental features")
    local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
    cb:SetPoint("LEFT", header, "RIGHT", 10, 0)
    cb:SetSize(24, 24)
    cb:SetHitRectInsets(0, 0, 0, 0)
    cb:SetChecked(PEExperimentalFeatures())
    cb:SetScript("OnClick", function(self)
        ProEnchantersOptions["ExperimentalFeatures"] = self:GetChecked() and true or false
        if ProEnchantersOptionsFrame and ProEnchantersOptionsFrame.peNote then
            ProEnchantersOptionsFrame.peNote:Hide()
        end
        if PEServices and PEServices.OnExperimentalChanged then
            PEServices.OnExperimentalChanged()
        end
        if onChange then
            onChange()
        end
    end)
    cb:SetScript("OnShow", function(self)
        self:SetChecked(PEExperimentalFeatures())
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Experimental features")
        GameTooltip:AddLine("Features that are still being tested and may change. For now: Other Services (its own " ..
            "tab in these settings): mage portals, water and food, rogue lockpicking, and crafting with your other " ..
            "profession. Off: they are hidden and do nothing.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    header.checkbox = cb
    -- what the experimental features are, in grey below the checkbox (plain text and SetTextColor, so the
    -- language packs can translate it whole)
    local help = parent:CreateFontString(nil, "OVERLAY")
    help:SetFontObject(_G.ProEnchantersUIFont or GameFontHighlight)
    help:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    help:SetJustifyH("LEFT")
    help:SetTextColor(0.6, 0.6, 0.6)
    help:SetText(PE_EXPERIMENTAL_FEATURES_TEXT)
    header.help = help
    return header, cb
end

-- 15.2.7: a short note that pops up in the settings window next to a setting (the Other Services tab clicked with
-- experimental features off). It is part of the setting's page, so it scrolls with the page and is cut off at the
-- edge of the window like the rest, and goes with the page when another tab is picked. It goes away after a few
-- seconds, on a click, or when the window closes.
PE_SETTINGS_NOTE_SECONDS = 6

function PEShowSettingsNote(settingsFrame, anchor, text)
    local note = settingsFrame.peNote
    local parent = (anchor and anchor.GetParent and anchor:GetParent()) or settingsFrame
    if not note then
        note = CreateFrame("Button", nil, parent, "BackdropTemplate")
        note:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        note:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
        note:SetBackdropBorderColor(1, 0.82, 0, 1)
        note.text = note:CreateFontString(nil, "OVERLAY")
        note.text:SetFontObject(_G.ProEnchantersUIFont or GameFontHighlight)
        note.text:SetPoint("CENTER", note, "CENTER", 0, 0)
        note.text:SetTextColor(1, 0.82, 0)
        note:SetScript("OnClick", function(self) self:Hide() end)
        note:Hide()
        settingsFrame.peNote = note
    end
    if note:GetParent() ~= parent then
        note:SetParent(parent)
    end
    -- another tab picked or the window closed: gone, not back when the page shows again
    if not note.hooked then
        note.hooked = {}
    end
    for _, frame in ipairs({ parent, settingsFrame }) do
        if not note.hooked[frame] and frame.HookScript then
            note.hooked[frame] = true
            frame:HookScript("OnHide", function() note:Hide() end)
        end
    end
    note:SetFrameLevel((parent.GetFrameLevel and parent:GetFrameLevel() or 1) + 10)
    note.text:SetText(text)
    note:ClearAllPoints()
    if anchor then
        note:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 10)
    else
        note:SetPoint("CENTER", settingsFrame, "CENTER", 0, 0)
    end
    note:SetSize((note.text:GetStringWidth() or 300) + 24, 28)
    note:Show()
    note.serial = (note.serial or 0) + 1
    local serial = note.serial
    C_Timer.After(PE_SETTINGS_NOTE_SECONDS, function()
        if note.serial == serial then -- not shown again since
            note:Hide()
        end
    end)
    return note
end

PE_EXPERIMENTAL_FEATURES_TEXT = "Current experimental features:\n" ..
    "Other Services - New tab in Settings that enables Mage, Rogue, and other Crafting service features. Includes " ..
    "Welcome messages, potential customer triggers specific to the service, Whisper invite messages and more.\n" ..
    "Mage Services - Portals, Food, and Water. Mage service button opens a mage services window that tracks portal " ..
    "requests and generates castable buttons for the portal (can assign costs to portals and have the buttons light up " ..
    "after payment is received).\n" ..
    "Rogue Services - Lockpicking. Input your lockpicking level and it will match you with potential customers for " ..
    "locked boxes you can pick.\n" ..
    "Other Crafting Professions - Similar to Enchanting, matches you to players requesting a craft via their mats " ..
    "for recipes you have learned."
