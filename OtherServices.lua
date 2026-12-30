-- ===========================================================================
-- ProEnchanters: Other Services (15.2.0, Experimental)
--
-- 15.2.2: only with Settings > General > "Enable experimental features" on (PEExperimentalFeatures, off by default).
-- Off: the Other Services tab is hidden and everything here returns at once (S.Experimental).
--
-- Services offered besides enchanting:
--   Mage: Portals, Water, Food        Rogue: Lockpicking        Your other profession: Crafting
--
-- Each service has its own trigger words, filter words and reply. It reads the same chats as enchanting
-- (Settings > Invites > Channels) but on its own: enchanting's triggers and filters are not used here, and a
-- service's filters only stop that service. A message can ask for an enchant and a service: one invite, and
-- both go on the work order.
--
-- Hooks into the rest of the addon (kept small on purpose):
--   * PEInviteMessageFor (Helper_Forever.lua) asks PEServicesInviteMessage for the invite whisper
--   * PEApplySpecificPending is hooked: when a work order opens, the service lines go on it
--   * PEdoTrade is wrapped: a finished trade marks portals and lockpicking as paid
--   * PELayoutSettingsWindow adds the Other Services tab (PEOtherServicesSettingsTab)
-- Everything is per character (ProEnchantersCharOptions.OtherServices), and off until turned on.
-- Test without being a mage: /pesvc (see the end of this file).
-- ===========================================================================

local print = PEPrint or print

PEServices = PEServices or {}
local S = PEServices

S.TAG = "|cFF800080ProEnchanters|r |cff66ccff(Other Services)|r: "
S.LINE_COLOR = "|cff66ccff"
S.PENDING_SECONDS = 600 -- a service request waits this long for its work order / payment

-- ---------------------------------------------------------------------------
-- Data
-- ---------------------------------------------------------------------------

-- Portals, by the city keys of PE_EXP_CITIES (Helper_Forever.lua)
S.PORTALS = {
    { city = "orgrimmar", name = "Orgrimmar", spell = 11417, faction = "Horde", level = 40 },
    { city = "undercity", name = "Undercity", spell = 11418, faction = "Horde", level = 40 },
    { city = "thunderbluff", name = "Thunder Bluff", spell = 11420, faction = "Horde", level = 50 },
    { city = "stormwind", name = "Stormwind", spell = 10059, faction = "Alliance", level = 40 },
    { city = "ironforge", name = "Ironforge", spell = 11416, faction = "Alliance", level = 40 },
    { city = "darnassus", name = "Darnassus", spell = 11419, faction = "Alliance", level = 50 },
}

-- Built-in words. Your own words (Other Services settings) are added to these.
S.TRIGGERS = {
    portal = { "lf port", "lf portal", "lf ports", "lf a port", "lf a portal", "lf mage port", "lf mage portal",
        "lf mage for port", "lf mage for a port", "wtb port", "wtb portal", "wtb a port", "need port", "need a port",
        "need portal", "need a portal", "any mage port", "port to", "portal to", "port pls", "port plz", "port please",
        "mage port", "mage portal" },
    water = { "lf water", "wtb water", "need water", "lf mage water", "lf conjured water", "lf some water",
        "any mage water", "mage water", "water pls", "water plz", "water please", "lf mage for water" },
    food = { "lf food", "wtb food", "need food", "lf mage food", "lf conjured food", "lf some food",
        "any mage food", "mage food", "food pls", "food plz", "food please", "lf mage for food" },
    lockpick = { "lf lockpick", "lf lock pick", "lf lockpicking", "lf lock picking", "lf rogue lockpick",
        "lf rogue to open", "lf rogue to pick", "lf rogue to unlock", "lf rogue for box", "lf rogue for lockbox",
        "lf rogue for a box", "need lockpick", "need a lockpick", "need lockpicking", "wtb lockpick",
        "wtb lockpicking", "lf pick lock", "lf picklock", "lockpick pls", "lockpick plz", "open my lockbox",
        "open a lockbox", "open my box", "open a box", "open lockbox", "unlock my box", "unlock a box" },
    -- crafting: a craft word or your profession's words, together with the name of an item you can craft
    craft = { "craft", "crafter", "crafting", "crafted", "make", "create" },
}

-- Seller and other non-request messages, for every service
S.SELLER_FILTERS = { "wts", "selling", "lfw", "offering", "wtt",
    -- raid target icons: almost only in adverts
    "{rt1}", "{rt2}", "{rt3}", "{rt4}", "{rt5}", "{rt6}", "{rt7}", "{rt8}", "{star}", "{circle}", "{diamond}",
    "{triangle}", "{moon}", "{square}", "{cross}", "{skull}", "{coin}" }
-- Places without a mage portal: a portal request naming one of them (and no capital city) is filtered
S.NO_PORTAL_PLACES = { "stonard", "kargath", "karg", "badlands", "moonglade", "tanaris", "gadgetzan", "desolace",
    "stv", "stranglethorn", "booty bay", "swamp", "ratchet", "everlook", "winterspring", "felwood", "silithus",
    "ungoro", "un'goro", "ashenvale", "hinterlands", "feralas", "searing gorge", "burning steppes", "blasted lands",
    "dmt", "dire maul", "strat", "stratholme", "scholo", "scholomance", "brd", "ubrs", "lbrs", "ulda", "uldaman",
    "zg", "mc", "bwl", "aq", "naxx", "ony", "onyxia", "dalaran", "shattrath", "shatt", "karazhan", "kara" }
S.FILTERS = {
    portal = { "lfm", "lfg", "lf1m", "lf2m", "lf3m", "lf4m", "lf tank", "lf heal", "lf healer", "lf dps",
        "porting", "port open", "portal open", "portal up", "port up", "ports up", "going up", "ports to",
        "portals to", "free port", "free ports", "free portal", "free portals", "cheap port", "cheap ports" },
    water = { "water walking", "water breathing", "underwater", "free water" },
    food = { "pet food", "food buff", "free food" },
    lockpick = { "lockpicking service", "free lockpick", "free lockpicking", "opening boxes", "opening lockboxes" },
    craft = { "lf crafter for", "free craft" },
}

-- Lockboxes and the lockpicking skill they need (Classic values)
S.LOCKBOXES = {
    { name = "Ornate Bronze Lockbox", short = "bronze", skill = 1 },
    { name = "Heavy Bronze Lockbox", short = "heavy bronze", skill = 25 },
    { name = "Iron Lockbox", short = "iron", skill = 70 },
    { name = "Strong Iron Lockbox", short = "strong iron", skill = 125 },
    { name = "Steel Lockbox", short = "steel", skill = 175 },
    { name = "Reinforced Steel Lockbox", short = "reinforced steel", skill = 225 },
    { name = "Mithril Lockbox", short = "mithril", skill = 225 },
    { name = "Thorium Lockbox", short = "thorium", skill = 225 },
    { name = "Eternium Lockbox", short = "eternium", skill = 225 },
}

-- Crafting professions and the words players use for them
-- spells: the profession's spells (Apprentice to Artisan), how it is found when the game has no skill list.
-- windows: the names its profession window can have. Mining (smelting) last: a crafting profession comes first.
S.PROFESSIONS = {
    { name = "Alchemy", words = { "alch", "alc", "alchemist", "alchemy" }, spells = { 2259, 3101, 3464, 11611 } },
    { name = "Blacksmithing", words = { "bs", "blacksmith", "blacksmithing", "smith" }, spells = { 2018, 3100, 3538, 9785 } },
    { name = "Engineering", words = { "engi", "engy", "engineer", "engineering" }, spells = { 4036, 4037, 4038, 12656 } },
    { name = "Leatherworking", words = { "lw", "leatherworker", "leatherworking", "leather worker", "leather working" },
        spells = { 2108, 3104, 3811, 10662 } },
    { name = "Tailoring", words = { "tailor", "tailoring" }, spells = { 3908, 3909, 3910, 12180 } },
    { name = "Jewelcrafting", words = { "jc", "jewelcrafter", "jewelcrafting" }, spells = { 25229, 25230, 28894, 28895 } },
    { name = "Mining", words = { "smelt", "smelting", "smelter", "miner", "mining" }, spells = { 2656, 2575, 2576, 3564, 10248 },
        windows = { "Mining", "Smelting" } },
}

-- Cooldown crafts asked for by name ("lf transmute", "lf mooncloth"): only with a learned recipe whose name
-- contains recipe
S.COOLDOWNS = {
    Alchemy = { words = { "transmute", "xmute", "transmutes" }, recipe = "transmute" },
    Tailoring = { words = { "mooncloth" }, recipe = "mooncloth" },
    Leatherworking = { words = { "salt shaker", "cured rugged hide" }, recipe = "cured rugged hide" },
}

S.DEFAULT_REPLIES = {
    portal = "Portal to DEST: PRICE, invite sent!",
    portalNoDest = "Portals: PRICE, invite sent! Where would you like to go?",
    portalPaid = "Thanks! Your portal to DEST is going up",
    conjured = "Invite sent for WHAT, open trade with me when you're ready",
    lockpick = "Lockpicking: PRICE, invite sent! Trade me the box when you're ready",
    craft = "I can craft ITEM, invite sent! When you're ready trade me MATS",
    -- 15.2.3: more than one service asked for in one message: one whisper for all of them
    combined = "Invite sent! SERVICES",
}

-- Welcome messages when a service customer joins your group (sent where your enchanting welcome goes: party, or
-- a whisper with "Whisper welcome message" on). A customer who asked only for services gets the services welcome
-- in place of your enchanting welcome, then one line for each service they asked for; one who asked for an enchant
-- too gets your enchanting welcome, then the service lines. Empty: not sent.
S.DEFAULT_WELCOMES = {
    services = "Welcome CUSTOMER!",
    portal = "Portal to DEST: PRICE, trade me when you're ready and I'll put it up",
    portalNoDest = "Which city would you like a portal to? I can do CITIES",
    conjured = "Open trade with me and I'll give you your WHAT",
    lockpick = "Trade me your lockbox and I'll open it for you",
    craft = "Trade me the mats for ITEM and I'll craft it for you",
}

-- ---------------------------------------------------------------------------
-- Settings (per character)
-- ---------------------------------------------------------------------------
local WORD_KINDS = { "portal", "conjured", "lockpick", "craft" }

function S.Settings()
    if type(ProEnchantersCharOptions) ~= "table" then
        ProEnchantersCharOptions = {}
    end
    local o = ProEnchantersCharOptions.OtherServices
    if type(o) ~= "table" then
        o = {}
        ProEnchantersCharOptions.OtherServices = o
    end
    for _, key in ipairs({ "Portals", "Water", "Food", "Lockpicking", "Crafting", "TestMode" }) do
        if type(o[key]) ~= "boolean" then
            o[key] = false
        end
    end
    for _, key in ipairs({ "PortalPrice", "LockpickPrice", "ConjuredPrice" }) do
        if type(o[key]) ~= "table" then
            o[key] = { g = 0, s = 0 }
        end
    end
    if type(o.PortalPrices) ~= "table" then
        o.PortalPrices = {}
    end
    if type(o.Words) ~= "table" then
        o.Words = {}
    end
    for _, kind in ipairs(WORD_KINDS) do
        if type(o.Words[kind]) ~= "table" then
            o.Words[kind] = { triggers = "", filters = "" }
        end
    end
    if type(o.Replies) ~= "table" then
        o.Replies = {}
    end
    if type(o.Welcomes) ~= "table" then
        o.Welcomes = {}
    end
    if type(o.Recipes) ~= "table" then
        o.Recipes = { list = {} }
    end
    if type(o.Recipes.list) ~= "table" then
        o.Recipes.list = {}
    end
    return o
end

function S.Reply(id)
    local r = S.Settings().Replies[id]
    if type(r) == "string" then
        return r
    end
    return S.DEFAULT_REPLIES[id] or ""
end

function S.Welcome(id)
    local w = S.Settings().Welcomes[id]
    if type(w) == "string" then
        return w
    end
    return S.DEFAULT_WELCOMES[id] or ""
end

function S.Copper(price)
    if type(price) ~= "table" then
        return 0
    end
    return math.max(0, math.floor(tonumber(price.g) or 0)) * 10000 + math.max(0, math.floor(tonumber(price.s) or 0)) * 100
end

function S.Money(copper)
    copper = tonumber(copper) or 0
    if copper <= 0 then
        return "free"
    end
    local g, s = math.floor(copper / 10000), math.floor((copper % 10000) / 100)
    if g > 0 and s > 0 then
        return g .. "g " .. s .. "s"
    elseif g > 0 then
        return g .. "g"
    end
    return s .. "s"
end

-- "1g 50s", "1g50s", "50s", "2g", "150" (copper)
function S.ParseMoney(text)
    text = string.lower(tostring(text or ""))
    local g = tonumber(string.match(text, "(%d+)%s*g")) or 0
    local s = tonumber(string.match(text, "(%d+)%s*s")) or 0
    local c = tonumber(string.match(text, "(%d+)%s*c"))
    if g == 0 and s == 0 and not c then
        c = tonumber(string.match(text, "^%s*(%d+)%s*$"))
    end
    return g * 10000 + s * 100 + (c or 0)
end

function S.PortalPrice(cityKey)
    local o = S.Settings()
    local own = cityKey and o.PortalPrices[cityKey]
    if type(own) == "table" and (own.g ~= nil or own.s ~= nil) then
        return S.Copper(own)
    end
    return S.Copper(o.PortalPrice)
end

-- ---------------------------------------------------------------------------
-- What this character can offer
-- ---------------------------------------------------------------------------
function S.TestMode()
    return S.Settings().TestMode == true
end

function S.PlayerClass()
    if not UnitClass then
        return nil
    end
    local _, class = UnitClass("player")
    return class
end

function S.IsMage()
    return S.TestMode() or S.PlayerClass() == "MAGE"
end

function S.IsRogue()
    return S.TestMode() or S.PlayerClass() == "ROGUE"
end

local function knowsSpell(id)
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and known then
            return true
        end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, id)
        if ok and known then
            return true
        end
    end
    return false
end

-- The portals this character can cast (test mode: all three of your faction)
function S.LearnedPortals()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local list = {}
    for _, p in ipairs(S.PORTALS) do
        if (faction == nil or faction == p.faction) and (S.TestMode() or knowsSpell(p.spell)) then
            list[#list + 1] = p
        end
    end
    return list
end

function S.PortalFor(cityKey)
    for _, p in ipairs(S.PORTALS) do
        if p.city == cityKey then
            return p
        end
    end
end

function S.SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok and type(name) == "string" then
            return name
        end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, id)
        if ok and type(name) == "string" then
            return name
        end
    end
    return nil
end

-- Skill lines (name -> rank), read fresh each time: { ["lockpicking"] = 250, ["blacksmithing"] = 300, ... }
function S.Skills()
    local skills = {}
    if GetNumSkillLines and GetSkillLineInfo then
        local ok, count = pcall(GetNumSkillLines)
        for i = 1, (ok and tonumber(count) or 0) do
            local okLine, name, isHeader, _, rank = pcall(GetSkillLineInfo, i)
            if okLine and type(name) == "string" and not isHeader then
                skills[string.lower(name)] = tonumber(rank) or 0
            end
        end
    end
    if next(skills) == nil and GetProfessions and GetProfessionInfo then
        local ok, a, b, c, d, e = pcall(GetProfessions)
        if ok then
            for _, index in ipairs({ a, b, c, d, e }) do
                local okInfo, name, _, rank = pcall(GetProfessionInfo, index)
                if okInfo and type(name) == "string" then
                    skills[string.lower(name)] = tonumber(rank) or 0
                end
            end
        end
    end
    return skills
end

-- Your lockpicking skill: the one you typed in the settings, or the game's (WoW Forever does not give it to
-- addons), or nil (boxes are not checked)
function S.LockpickSkill()
    local own = tonumber(S.Settings().LockpickSkill)
    if own then
        return own
    end
    if S.TestMode() then
        return 300
    end
    return S.Skills()["lockpicking"]
end

function S.ProfessionByName(name)
    name = string.lower(tostring(name or ""))
    for _, prof in ipairs(S.PROFESSIONS) do
        if string.lower(prof.name) == name then
            return prof
        end
        for _, w in ipairs(prof.windows or {}) do
            if string.lower(w) == name then
                return prof
            end
        end
    end
end

-- Your other crafting profession (not Enchanting): the S.PROFESSIONS entry and its skill (or nil), and how it was
-- found ("skill list", "spells", "window"). WoW Forever has no skill list for addons, so it is found from the
-- profession's spells, or from its window having been open.
function S.OtherProfession()
    local saved = S.Settings().Recipes
    local skills = S.Skills()
    for _, prof in ipairs(S.PROFESSIONS) do
        local rank = skills[string.lower(prof.name)]
        if rank then
            return prof, rank, "skill list"
        end
    end
    for _, prof in ipairs(S.PROFESSIONS) do
        for _, id in ipairs(prof.spells or {}) do
            if knowsSpell(id) then
                return prof, (saved.profession == prof.name) and tonumber(saved.rank) or nil, "spells"
            end
        end
    end
    -- known from the last time its window was open
    local prof = S.ProfessionByName(saved.profession)
    if prof then
        return prof, tonumber(saved.rank), "window"
    end
    return nil
end

-- "Enable experimental features" (Settings > General): nothing in this file works without it
function S.Experimental()
    return PEExperimentalFeatures and PEExperimentalFeatures() == true
end

function S.Enabled(key)
    if not S.Experimental() then
        return false
    end
    local o = S.Settings()
    if key == "Portals" or key == "Water" or key == "Food" then
        return o[key] == true and S.IsMage()
    elseif key == "Lockpicking" then
        return o[key] == true and S.IsRogue()
    elseif key == "Crafting" then
        return o[key] == true and S.OtherProfession() ~= nil
    end
    return false
end

function S.AnyEnabled()
    for _, key in ipairs({ "Portals", "Water", "Food", "Lockpicking", "Crafting" }) do
        if S.Enabled(key) then
            return true
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Recipes of your other profession: read when its window is open, kept per character. The learned state is
-- read again with IsPlayerSpell later (a recipe is a spell), so learning one shows without opening the window.
-- ---------------------------------------------------------------------------
local function safe(f, ...)
    if type(f) ~= "function" then
        return nil
    end
    local result = { pcall(f, ...) }
    if not result[1] then
        return nil
    end
    return select(2, unpack(result))
end

-- The open profession window: its name and your skill in it
local function tradeSkillName()
    local api = C_TradeSkillUI
    if not api then
        if GetTradeSkillLine then
            local name, rank = safe(GetTradeSkillLine)
            return name, rank
        end
        return nil
    end
    local info = safe(api.GetBaseProfessionInfo)
    if type(info) == "table" and info.professionName then
        return info.professionName, info.skillLevel
    end
    info = safe(api.GetChildProfessionInfo)
    if type(info) == "table" and info.parentProfessionName then
        return info.parentProfessionName, info.skillLevel
    end
    local _, name, rank = safe(api.GetTradeSkillLine)
    if type(name) == "string" then
        return name, rank
    end
    if GetTradeSkillLine then
        local name2, rank2 = safe(GetTradeSkillLine)
        return name2, rank2
    end
    return nil
end

local function itemIdOf(link)
    return tonumber(string.match(tostring(link or ""), "item:(%d+)"))
end

local function readReagents(api, id)
    local mats = {}
    local schematic = safe(api.GetRecipeSchematic, id, false)
    if type(schematic) == "table" and type(schematic.reagentSlotSchematics) == "table" then
        for _, slot in ipairs(schematic.reagentSlotSchematics) do
            local reagent = type(slot.reagents) == "table" and slot.reagents[1]
            if reagent and reagent.itemID and (slot.reagentType == nil or slot.reagentType == 1
                    or (Enum and Enum.CraftingReagentType and slot.reagentType == Enum.CraftingReagentType.Basic)) then
                local name = C_Item and C_Item.GetItemNameByID and safe(C_Item.GetItemNameByID, reagent.itemID)
                mats[#mats + 1] = { id = reagent.itemID, count = slot.quantityRequired or 1, name = name }
            end
        end
        if #mats > 0 then
            return mats
        end
    end
    local count = safe(api.GetRecipeNumReagents, id)
    for i = 1, (tonumber(count) or 0) do
        local name, _, need = safe(api.GetRecipeReagentInfo, id, i)
        local link = safe(api.GetRecipeReagentItemLink, id, i)
        if name or link then
            mats[#mats + 1] = { id = itemIdOf(link), count = tonumber(need) or 1, name = name }
        end
    end
    return mats
end

-- Reads the open profession window into the saved recipe list. Returns how many were read (nil: not read).
function S.ReadOpenProfession()
    local name, rank = tradeSkillName()
    local open = S.ProfessionByName(name)
    local prof = S.OtherProfession()
    -- the window of your other profession (or of a crafting profession, while none is known yet)
    if not open or (prof and prof ~= open) then
        return nil
    end
    prof = open
    local api = C_TradeSkillUI
    local list = {}
    if api and api.GetAllRecipeIDs then
        local ids = safe(api.GetAllRecipeIDs)
        for _, id in ipairs(type(ids) == "table" and ids or {}) do
            local info = safe(api.GetRecipeInfo, id)
            if type(info) == "table" and info.name then
                local link = safe(api.GetRecipeItemLink, id)
                if not link then
                    local out = safe(api.GetRecipeOutputItemData, id)
                    link = type(out) == "table" and out.hyperlink or nil
                end
                local itemName = link and string.match(link, "|h%[(.-)%]|h") or info.name
                list[#list + 1] = { id = id, name = info.name, item = itemName, itemID = itemIdOf(link),
                    learned = info.learned == true, mats = info.learned and readReagents(api, id) or {} }
            end
        end
    elseif GetNumTradeSkills and GetTradeSkillInfo then
        -- older client: only the learned recipes are listed
        for i = 1, (safe(GetNumTradeSkills) or 0) do
            local skillName, skillType = safe(GetTradeSkillInfo, i)
            if skillName and skillType ~= "header" and skillType ~= "subheader" then
                local link = GetTradeSkillItemLink and safe(GetTradeSkillItemLink, i)
                local mats = {}
                for r = 1, (GetTradeSkillNumReagents and safe(GetTradeSkillNumReagents, i) or 0) do
                    local mName, _, mCount = safe(GetTradeSkillReagentInfo, i, r)
                    local mLink = GetTradeSkillReagentItemLink and safe(GetTradeSkillReagentItemLink, i, r)
                    mats[#mats + 1] = { id = itemIdOf(mLink), count = tonumber(mCount) or 1, name = mName }
                end
                list[#list + 1] = { name = skillName, item = link and string.match(link, "|h%[(.-)%]|h") or skillName,
                    itemID = itemIdOf(link), learned = true, mats = mats }
            end
        end
    end
    if #list == 0 then
        return nil
    end
    local saved = S.Settings().Recipes
    saved.profession = prof.name
    saved.rank = tonumber(rank) or saved.rank
    saved.list = list
    saved.at = time and time() or 0
    S.recipeCache = nil
    return #list
end

-- The recipes, with learned read again from the spellbook when the recipe has a spell id
function S.Recipes()
    local saved = S.Settings().Recipes
    local prof = S.OtherProfession()
    if not prof or saved.profession ~= prof.name then
        return {} -- read for another profession: open this one's window
    end
    local list = saved.list
    for _, r in ipairs(list) do
        if r.id and not r.learned and knowsSpell(r.id) then
            r.learned = true
            S.recipeCache = nil
        end
    end
    return list
end

function S.RecipeCounts()
    local learned, unlearned = 0, 0
    for _, r in ipairs(S.Recipes()) do
        if r.learned then
            learned = learned + 1
        else
            unlearned = unlearned + 1
        end
    end
    return learned, unlearned
end

-- ---------------------------------------------------------------------------
-- Reading messages
-- ---------------------------------------------------------------------------

-- Lower case, link codes out (a link keeps its name), punctuation that is not part of a word or a city arrow
-- becomes a space, padded with spaces
function S.Clean(msg)
    local t = tostring(msg or "")
    t = string.gsub(t, "|c%x%x%x%x%x%x%x%x", "")
    t = string.gsub(t, "|cn[^:]*:", "")
    t = string.gsub(t, "|r", "")
    t = string.gsub(t, "|H.-|h%[?(.-)%]?|h", " %1 ")
    t = string.lower(t)
    t = string.gsub(t, "[%[%]%(%)%.,!%?;:\"]", " ")
    t = string.gsub(t, "%s+", " ")
    return " " .. strtrim(t) .. " "
end

local function escape(text)
    return (string.gsub(text, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- Is phrase in the cleaned text, as whole words where it starts or ends with a letter or digit
function S.Has(text, phrase)
    if type(phrase) ~= "string" or phrase == "" then
        return false
    end
    local pattern = escape(phrase)
    if string.find(phrase, "^[%w]") then
        pattern = "%f[%w]" .. pattern
    end
    if string.find(phrase, "[%w]$") then
        pattern = pattern .. "%f[%W]"
    end
    return string.find(text, pattern) ~= nil
end

-- The first phrase of list found in text, or nil
-- A word with the symbols of your enchanting trigger and filter words ([ ] * # ^ $, see PECompileWord in
-- Helper_Forever.lua) is matched the same way: [tb*uc] catches "tb -> uc", "tb=uc", "tb.to.uc"...
local function usesSymbols(phrase)
    return string.find(phrase, "[%*#%[%]%^%$]") ~= nil
end

function S.FirstOf(text, list)
    for _, phrase in ipairs(list or {}) do
        if usesSymbols(phrase) and PEWordFind then
            if PEWordFind(phrase, strtrim(text), "filter") then
                return phrase
            end
        elseif S.Has(text, phrase) then
            return phrase
        end
    end
    return nil
end

-- "a, b ,c" -> { "a", "b", "c" } (lower case)
function S.WordList(text)
    local list = {}
    for word in string.gmatch(tostring(text or ""), "[^,]+") do
        word = strtrim((string.gsub(string.lower(word), "%s+", " ")))
        if word ~= "" then
            list[#list + 1] = word
        end
    end
    return list
end

local function joined(...)
    local out = {}
    for i = 1, select("#", ...) do
        for _, word in ipairs(select(i, ...) or {}) do
            out[#out + 1] = word
        end
    end
    return out
end

-- kind: "portal", "lockpick", "craft" or "conjured" (water and food)
function S.TriggerWords(kind)
    local own = S.WordList(S.Settings().Words[kind].triggers)
    if kind == "conjured" then
        return joined(S.TRIGGERS.water, S.TRIGGERS.food, own)
    end
    return joined(S.TRIGGERS[kind], own)
end

function S.FilterWords(kind)
    local wordKind = (kind == "water" or kind == "food") and "conjured" or kind
    local own = S.WordList(S.Settings().Words[wordKind].filters)
    if wordKind == "conjured" then
        return joined(S.SELLER_FILTERS, S.FILTERS.water, S.FILTERS.food, own)
    end
    return joined(S.SELLER_FILTERS, S.FILTERS[kind], own)
end

-- ---- Portals: cities ----

local function cityEntry(key)
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        if city.key == key then
            return city
        end
    end
end

-- Words for a city: its full names and short forms ("if" only where it cannot be read another way)
local function cityWords(city, forDestination)
    local list = {}
    for _, word in ipairs(city.full or {}) do
        list[#list + 1] = word
    end
    for _, abbrev in ipairs(city.abbrevs or {}) do
        if not city.safeOnly then
            list[#list + 1] = abbrev
        end
    end
    -- a few more ways players write them
    if city.key == "orgrimmar" then
        list[#list + 1] = "orgri"
        list[#list + 1] = "ogri"
        list[#list + 1] = "orgi"
    elseif city.key == "thunderbluff" then
        list[#list + 1] = "thunder"
    elseif city.key == "undercity" then
        list[#list + 1] = "under"
    elseif city.key == "darnassus" then
        list[#list + 1] = "darna"
    end
    return list
end

-- Where a message says the customer is starting from: "from uc", "in uc", "uc -> org", "uc - org", "uc to org"
local START_FORMS = { "from %s", "in %s", "%s to", "%s >", "%s>", "%s ->", "%s->", "%s -->", "%s-->", "%s =>",
    "%s=>", "%s - ", "%s-" }
local SAFE_START_FORMS = { "from %s", "%s ->", "%s->", "%s >", "%s>", "%s =>", "%s=>" }

function S.StartPhrases(city)
    local list = {}
    for _, word in ipairs(cityWords(city)) do
        for _, form in ipairs(START_FORMS) do
            list[#list + 1] = string.format(form, word)
        end
    end
    if city.safeOnly then
        for _, abbrev in ipairs(city.abbrevs or {}) do
            for _, form in ipairs(SAFE_START_FORMS) do
                list[#list + 1] = string.format(form, abbrev)
            end
        end
    end
    return list
end

-- The city you are in (PE_EXP_CITIES entry) or nil
function S.CurrentCity()
    return PEGetCurrentMajorCity and PEGetCurrentMajorCity() or nil
end

-- The built-in filters for starting points: every city you are not in
function S.CityFilters()
    local here = S.CurrentCity()
    local list = {}
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        if not here or city.key ~= here.key then
            for _, phrase in ipairs(S.StartPhrases(city)) do
                list[#list + 1] = { phrase = phrase, city = city }
            end
        end
    end
    return list
end

-- The city a message wants to go to (PE_EXP_CITIES entry), or nil. Starting points are skipped.
function S.Destination(text)
    -- take the starting points out first ("from uc to org" goes to org)
    local rest = text
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        for _, phrase in ipairs(S.StartPhrases(city)) do
            if S.Has(rest, phrase) then
                rest = string.gsub(rest, escape(phrase), " ")
            end
        end
    end
    local best, bestAt
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        local words = cityWords(city, true)
        if city.safeOnly then
            for _, abbrev in ipairs(city.abbrevs or {}) do
                for _, form in ipairs({ "to %s", "%s port", "%s portal", "port %s", "portal %s" }) do
                    words[#words + 1] = string.format(form, abbrev)
                end
            end
        end
        for _, word in ipairs(words) do
            local pattern = "%f[%w]" .. escape(word) .. "%f[%W]"
            local at = string.find(rest, pattern)
            if at and (not bestAt or at < bestAt) then
                best, bestAt = city, at
            end
        end
    end
    return best
end

-- The first two different cities a message names, in order, and the text between them (nil when fewer than two)
function S.TwoCities(text)
    local found = {}
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        local words = cityWords(city)
        if city.safeOnly then
            for _, abbrev in ipairs(city.abbrevs or {}) do
                for _, form in ipairs({ "to %s", "%s port", "%s portal", "port %s", "portal %s", "from %s" }) do
                    words[#words + 1] = string.format(form, abbrev)
                end
            end
        end
        local first, last
        for _, word in ipairs(words) do
            local s1, e1 = string.find(text, "%f[%w]" .. escape(word) .. "%f[%W]")
            if s1 and (not first or s1 < first) then
                first, last = s1, e1
            end
        end
        if first then
            found[#found + 1] = { city = city, s = first, e = last }
        end
    end
    if #found < 2 then
        return nil
    end
    table.sort(found, function(x, y) return x.s < y.s end)
    local one, two = found[1], found[2]
    if two.s <= one.e then
        return nil -- one inside the other ("thunder" in "thunder bluff" is the same city anyway)
    end
    return one.city, two.city, string.sub(text, one.e + 1, two.s - 1)
end

-- ---------------------------------------------------------------------------
-- Matching: what a message asks for. Returns a list of requests (each { kind = ..., line = work order text })
-- and, for the Test line and debugging, a list of notes ({ service, text }).
-- ---------------------------------------------------------------------------
local function filtered(notes, service, word, why)
    notes[#notes + 1] = { service = service, filtered = true,
        text = "filtered by \"" .. tostring(word) .. "\"" .. (why and (" (" .. why .. ")") or "") }
end

local REQUEST_WORDS = { "lf", "wtb", "need", "looking for", "anyone", "any", "can someone", "can i get", "can i have" }

function S.MatchPortal(text, requests, notes)
    local trigger = S.FirstOf(text, S.TriggerWords("portal"))
    if not trigger and S.FirstOf(text, { "port", "portal", "ports", "portals" }) and S.FirstOf(text, REQUEST_WORDS) then
        -- "lf tb port", "anyone have a portal to uc"
        trigger = S.FirstOf(text, REQUEST_WORDS) .. " + port"
    end
    if not trigger then
        return
    end
    local word = S.FirstOf(text, S.FilterWords("portal"))
    if word then
        return filtered(notes, "Portals", word)
    end
    for _, entry in ipairs(S.CityFilters()) do
        if S.Has(text, entry.phrase) then
            return filtered(notes, "Portals", entry.phrase, "they are in " .. entry.city.name .. ", you are not")
        end
    end
    -- two cities named one after the other, neither the one you are in ("tb.to->uc", "tb=uc", "thunder ~ under"):
    -- the customer is in one of them, so not where you are. Not when they are a choice ("tb or uc", "tb/uc", "tb, uc").
    local a, b, between = S.TwoCities(text)
    local here = S.CurrentCity()
    if a and (not here or (a.key ~= here.key and b.key ~= here.key))
            and not S.FirstOf(" " .. between .. " ", { "or", "and", "/", ",", "&" }) then
        return filtered(notes, "Portals", a.name .. " ... " .. b.name,
            "two cities named and you are in neither")
    end
    local dest = S.Destination(text)
    local portal
    if not dest then
        local place = S.FirstOf(text, S.NO_PORTAL_PLACES)
        if place then
            return filtered(notes, "Portals", place, "no mage portal goes there")
        end
    end
    if dest then
        local here = S.CurrentCity()
        if here and here.key == dest.key then
            return filtered(notes, "Portals", dest.name, "you are in " .. dest.name .. " already")
        end
        portal = S.PortalFor(dest.key)
        local learned = false
        for _, p in ipairs(S.LearnedPortals()) do
            if p.city == dest.key then
                learned = true
            end
        end
        if not learned then
            return filtered(notes, "Portals", dest.name, "you cannot cast a portal there")
        end
    end
    local price = S.PortalPrice(portal and portal.city)
    requests[#requests + 1] = { kind = "portal", dest = portal and portal.city, destName = portal and portal.name,
        price = price,
        line = "Portal: " .. (portal and portal.name or "where to?") .. " (" .. S.Money(price) .. ")" }
    notes[#notes + 1] = { service = "Portals", text = "\"" .. trigger .. "\"" ..
        (portal and (", to " .. portal.name) or ", no destination named") }
end

local function conjuredAmount(text, what)
    local n = string.match(text, "(%d+) stacks? of " .. what) or string.match(text, "(%d+) stacks? " .. what)
        or string.match(text, what .. " x?(%d+) stacks?") or string.match(text, "(%d+) stacks?")
    if n then
        return tonumber(n) .. (tonumber(n) == 1 and " stack" or " stacks")
    end
    n = string.match(text, "(%d+)x? " .. what) or string.match(text, what .. " x(%d+)")
    if n then
        return tostring(tonumber(n))
    end
    return nil
end

function S.MatchConjured(text, requests, notes)
    for _, kind in ipairs({ "water", "food" }) do
        local key = kind == "water" and "Water" or "Food"
        if S.Enabled(key) then
            local own = S.WordList(S.Settings().Words.conjured.triggers)
            local trigger = S.FirstOf(text, S.TRIGGERS[kind])
            if not trigger then
                -- your own words count for both when they name it ("lf h2o" names neither: water)
                local ownHit = S.FirstOf(text, own)
                if ownHit and (kind == "water" or S.Has(text, "food")) then
                    trigger = ownHit
                end
            end
            if not trigger and S.Has(text, kind) and S.FirstOf(text, REQUEST_WORDS)
                    and S.FirstOf(text, { "mage", "stack", "stacks", "conjured", "port", "portal", "ports" }) then
                -- "lf 2 stacks of water", "lf mage for water and food", "lf port to tb and water"
                trigger = S.FirstOf(text, REQUEST_WORDS) .. " + " .. kind
            end
            if trigger then
                local word = S.FirstOf(text, S.FilterWords(kind))
                if word then
                    filtered(notes, key, word)
                else
                    local amount = conjuredAmount(text, kind)
                    local price = S.ConjuredPrice()
                    local first = true
                    for _, r in ipairs(requests) do
                        if r.kind == "water" or r.kind == "food" then
                            first = false
                        end
                    end
                    requests[#requests + 1] = { kind = kind, amount = amount, price = price,
                        line = key .. (amount and (" (" .. amount .. ")") or "") ..
                            ((first and price > 0) and (" (" .. S.Money(price) .. ")") or "") }
                    notes[#notes + 1] = { service = key, text = "\"" .. trigger .. "\"" }
                end
            end
        end
    end
end

local BOX_WORDS = { "lockbox", "lockboxes", "lock box", "lock boxes", "box", "boxes", "lockboxs" }
local OPEN_WORDS = { "rogue", "open", "pick", "unlock", "lockpick" }

function S.MatchLockpick(text, requests, notes)
    local trigger = S.FirstOf(text, S.TriggerWords("lockpick"))
    if not trigger then
        local box, open = S.FirstOf(text, BOX_WORDS), S.FirstOf(text, OPEN_WORDS)
        if box and open and S.FirstOf(text, REQUEST_WORDS) then
            trigger = open .. " + " .. box
        end
    end
    if not trigger then
        return
    end
    local word = S.FirstOf(text, S.FilterWords("lockpick"))
    if word then
        return filtered(notes, "Lockpicking", word)
    end
    -- the box they name, when it needs more skill than you have
    local named
    for _, box in ipairs(S.LOCKBOXES) do
        if S.Has(text, string.lower(box.name)) or S.Has(text, box.short .. " box") or S.Has(text, box.short .. " lockbox")
                or S.Has(text, box.short .. " lock box") then
            if not named or box.skill > named.skill then
                named = box
            end
        end
    end
    local skill = S.LockpickSkill()
    if named and skill and named.skill > skill then
        return filtered(notes, "Lockpicking", named.name, "needs " .. named.skill .. " lockpicking, you have " .. skill)
    end
    local price = S.Copper(S.Settings().LockpickPrice)
    requests[#requests + 1] = { kind = "lockpick", box = named and named.name, price = price,
        line = "Lockpicking" .. (named and (": " .. named.name) or "") .. " (" .. S.Money(price) .. ")" }
    notes[#notes + 1] = { service = "Lockpicking", text = "\"" .. trigger .. "\"" }
end

-- ---- Crafting ----

-- Phrases an item is asked for by: its name, without "the", without "of"/"the", and "<rest> <first>"
-- ("Hide of the Wild": "hide of wild", "hide wild", "wild hide")
function S.ItemPhrases(name)
    local list, seen = {}, {}
    local full = strtrim((string.gsub(S.Clean(name), "%s+", " ")))
    local function add(p)
        p = strtrim((string.gsub(p or "", "%s+", " ")))
        if p ~= "" and not seen[p] then
            seen[p] = true
            list[#list + 1] = p
        end
    end
    add(full)
    add((string.gsub(" " .. full .. " ", " the ", " ")))
    add((string.gsub(string.gsub(" " .. full .. " ", " the ", " "), " of ", " ")))
    local first, rest = string.match(full, "^(%S+) of (.+)$")
    if first then
        add((string.gsub(rest, "^the ", "")) .. " " .. first)
    end
    -- smelting: "dark iron bar" is asked for as "dark iron"
    local metal = string.match(full, "^(.+) bar$")
    if metal then
        add(metal)
    end
    return list
end

-- { phrase -> { recipe, learned } }, longest phrases first in .order
function S.RecipeLookup()
    if S.recipeCache then
        return S.recipeCache
    end
    local lookup, order = {}, {}
    for _, r in ipairs(S.Recipes()) do
        local names = { r.item }
        if r.name and r.name ~= r.item then
            names[#names + 1] = r.name
        end
        for _, n in ipairs(names) do
            for _, p in ipairs(S.ItemPhrases(n or "")) do
                local old = lookup[p]
                -- a learned recipe wins over an unlearned one with the same phrase
                if not old or (r.learned and not old.learned) then
                    if not old then
                        order[#order + 1] = p
                    end
                    lookup[p] = { recipe = r, learned = r.learned }
                end
            end
        end
    end
    table.sort(order, function(a, b)
        return #a > #b
    end)
    S.recipeCache = { lookup = lookup, order = order }
    return S.recipeCache
end

function S.MatchCraft(text, requests, notes)
    local prof = S.OtherProfession()
    if not prof then
        return
    end
    local own = S.WordList(S.Settings().Words.craft.triggers)
    local asked = S.FirstOf(text, prof.words) or S.FirstOf(text, S.TRIGGERS.craft) or S.FirstOf(text, own)
    local cooldown = S.COOLDOWNS[prof.name]
    local cdWord = cooldown and S.FirstOf(text, cooldown.words)
    if not asked and not cdWord then
        return
    end
    local cache = S.RecipeLookup()
    local hit
    for _, phrase in ipairs(cache.order) do
        if #phrase >= 4 and S.Has(text, phrase) then
            local entry = cache.lookup[phrase]
            if entry.learned then
                hit = { phrase = phrase, recipe = entry.recipe }
                break
            elseif not hit then
                hit = { phrase = phrase, recipe = entry.recipe, unlearned = true }
            end
        end
    end
    -- a cooldown craft by name ("lf transmute"): any learned recipe of that kind
    if (not hit or hit.unlearned) and cdWord then
        for _, r in ipairs(S.Recipes()) do
            if r.learned and string.find(string.lower(r.name or ""), cooldown.recipe, 1, true) then
                if not hit or not hit.recipe or not string.find(string.lower(hit.recipe.name or ""), cooldown.recipe, 1, true) then
                    hit = { phrase = cdWord, recipe = { name = (string.gsub(cdWord, "^%l", string.upper)), item = nil, mats = {} },
                        cooldown = true }
                end
                break
            end
        end
    end
    if not hit then
        return
    end
    local word = S.FirstOf(text, S.FilterWords("craft"))
    if word then
        return filtered(notes, "Crafting", word)
    end
    if hit.unlearned then
        return filtered(notes, "Crafting", hit.phrase, "recipe not learned: " .. tostring(hit.recipe.name))
    end
    local item = hit.recipe.item or hit.recipe.name
    requests[#requests + 1] = { kind = "craft", item = item, recipe = hit.recipe,
        line = "Craft: " .. tostring(item) .. S.MatsText(hit.recipe, " (", ")") }
    notes[#notes + 1] = { service = "Crafting", text = "\"" .. tostring(asked or cdWord) .. "\" + \"" .. hit.phrase .. "\"" }
end

-- "8x [Sulfuron Ingot], 1x [...]" with links once the game has the items
function S.MatsText(recipe, before, after)
    local parts = {}
    for _, m in ipairs(type(recipe) == "table" and recipe.mats or {}) do
        local name = m.name
        if m.id and C_Item and C_Item.GetItemInfo then
            local _, link = C_Item.GetItemInfo(m.id)
            name = link or name
        elseif m.id and GetItemInfo then
            local _, link = GetItemInfo(m.id)
            name = link or name
        end
        parts[#parts + 1] = (m.count or 1) .. "x " .. tostring(name or "?")
    end
    if #parts == 0 then
        return ""
    end
    return (before or "") .. table.concat(parts, ", ") .. (after or "")
end

-- Everything a message asks for from the services that are on
-- The city you are in, or the last one you were in (the same one enchanting's "Filter other cities" uses)
function S.HereCity()
    local here = S.CurrentCity()
    if here then
        return here
    end
    local last = ProEnchantersCharOptions and ProEnchantersCharOptions["LastMajorCity"]
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        if city.key == last then
            return city
        end
    end
    return nil
end

-- A city other than yours named anywhere in the message ("lf 55 mage water/food. TB"): its full name, or its
-- short form as a word of its own ("if" only in forms it cannot be another word in). For the services where
-- the customer has to be where you are (water and food, lockpicking, crafting): someone naming another city is
-- there. Portals have their own city rules (a city is often where they want to go).
local DESTINATION_FORMS = { "to %s", "port %s", "portal %s", "ports %s", "%s port", "%s portal", "%s ports",
    "-> %s", "->%s", "--> %s", "-->%s", "=> %s", "=>%s", "> %s", ">%s" }

function S.OtherCityNamed(text)
    local here = S.HereCity()
    if not here then
        return nil
    end
    -- a city they want a portal to is not where they are ("lf water and a port to tb"): those go first
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        local names = {}
        for _, w in ipairs(city.full or {}) do
            names[#names + 1] = w
        end
        for _, w in ipairs(city.abbrevs or {}) do
            names[#names + 1] = w
        end
        for _, w in ipairs(names) do
            for _, form in ipairs(DESTINATION_FORMS) do
                local phrase = string.format(form, w)
                if S.Has(text, phrase) then
                    text = string.gsub(text, escape(phrase), " ")
                end
            end
        end
    end
    for _, city in ipairs(PE_EXP_CITIES or {}) do
        if city.key ~= here.key then
            local words = {}
            for _, w in ipairs(city.full or {}) do
                words[#words + 1] = w
            end
            for _, abbrev in ipairs(city.abbrevs or {}) do
                if city.safeOnly then
                    for _, form in ipairs({ "in %s", "from %s", "at %s", "@ %s", "@%s" }) do
                        words[#words + 1] = string.format(form, abbrev)
                    end
                else
                    words[#words + 1] = abbrev
                end
            end
            if city.key == "orgrimmar" then
                words[#words + 1] = "orgri"
                words[#words + 1] = "ogri"
            end
            local hit = S.FirstOf(text, words)
            if hit then
                return city, hit
            end
        end
    end
    return nil
end

-- The main window's "Filter other cities" and "Filter profession links" (Triggers and Filters) count for the
-- services too: a profession link (an enchanter or crafter advertising) is not answered by any service, and with
-- other cities filtered, water and food, lockpicking and crafting are not answered for someone in another city.
local function applyMainFilters(msg, text, requests, notes)
    if #requests == 0 then
        return requests
    end
    local options = ProEnchantersOptions or {}
    if options["ExpProfessionLinkFilter"] == true and string.find(string.lower(msg), "|htrade:", 1, true) then
        for _, r in ipairs(requests) do
            notes[#notes + 1] = { service = S.ServiceName(r.kind), filtered = true,
                text = "filtered by a profession link (Filter profession links)" }
        end
        return {}
    end
    if options["ExpCityFilters"] == true then
        local city, word = S.OtherCityNamed(text)
        if city then
            local kept = {}
            for _, r in ipairs(requests) do
                if r.kind == "portal" then
                    kept[#kept + 1] = r
                else
                    notes[#notes + 1] = { service = S.ServiceName(r.kind), filtered = true,
                        text = "filtered by \"" .. word .. "\" (Filter other cities: they are in " .. city.name ..
                            ", you are not)" }
                end
            end
            return kept
        end
    end
    return requests
end

function S.ServiceName(kind)
    return ({ portal = "Portals", water = "Water", food = "Food", lockpick = "Lockpicking", craft = "Crafting" })[kind]
        or tostring(kind)
end

function S.Match(msg, author)
    local text = S.Clean(msg)
    local requests, notes = {}, {}
    if S.Enabled("Portals") then
        S.MatchPortal(text, requests, notes)
    end
    if S.Enabled("Water") or S.Enabled("Food") then
        S.MatchConjured(text, requests, notes)
    end
    if S.Enabled("Lockpicking") then
        S.MatchLockpick(text, requests, notes)
    end
    if S.Enabled("Crafting") then
        S.MatchCraft(text, requests, notes)
    end
    requests = applyMainFilters(tostring(msg or ""), text, requests, notes)
    return requests, notes
end

-- ---------------------------------------------------------------------------
-- Replies
-- ---------------------------------------------------------------------------
local function fill(template, values)
    local text = template
    for key, value in pairs(values) do
        text = string.gsub(text, key .. "%f[^%u]", (string.gsub(tostring(value), "%%", "%%%%")))
    end
    return text
end

-- The reply lines for a customer's requests (nil when there is nothing to say)
function S.ReplyText(requests, shownName)
    local parts = {}
    local conjured = {}
    for _, r in ipairs(requests or {}) do
        local text
        if r.kind == "portal" then
            if r.destName then
                text = fill(S.Reply("portal"), { DEST = r.destName, PRICE = S.Money(r.price), CUSTOMER = shownName or "" })
            else
                text = fill(S.Reply("portalNoDest"), { PRICE = S.Money(r.price), CUSTOMER = shownName or "" })
            end
        elseif r.kind == "water" or r.kind == "food" then
            conjured[#conjured + 1] = r.kind .. (r.amount and (" (" .. r.amount .. ")") or "")
        elseif r.kind == "lockpick" then
            text = fill(S.Reply("lockpick"), { PRICE = S.Money(r.price), CUSTOMER = shownName or "" })
        elseif r.kind == "craft" then
            local mats = S.MatsText(r.recipe)
            local template = S.Reply("craft")
            if mats == "" then
                -- no mats known: the part about the mats is left out
                template = string.gsub(template, "%s*[^.!,]*MATS[^.!,]*", "")
            end
            text = fill(template, { ITEM = r.item, MATS = mats, CUSTOMER = shownName or "" })
        end
        if text and strtrim(text) ~= "" then
            parts[#parts + 1] = text
        end
    end
    if #conjured > 0 then
        local text = fill(S.Reply("conjured"), { WHAT = table.concat(conjured, " and "), PRICE = S.Money(S.ConjuredPrice()),
            CUSTOMER = shownName or "" })
        if strtrim(text) ~= "" then
            table.insert(parts, 1, text)
        end
    end
    if #parts == 0 then
        return nil
    end
    return parts
end

-- Lines put together as one message: "Hi!", "Trade me" -> "Hi! Trade me" ("Hi", "Trade me" -> "Hi. Trade me")
function S.JoinSentences(lines)
    local out = ""
    for _, line in ipairs(lines or {}) do
        line = strtrim(line)
        if line ~= "" then
            if out ~= "" then
                if not string.find(out, "[%.!%?]$") then
                    out = out .. "."
                end
                out = out .. " "
            end
            out = out .. line
        end
    end
    return out
end

-- The invite whisper: the service's reply, or when they asked for more than one service in the message, ONE
-- whisper for all of them (the "Reply, more than one service" message: "Invite sent! Portal to Thunder Bluff:
-- 1g, water and food: 1g"), so the addon never sends several whispers at once for the services
function S.InviteReplyLines(requests, shownName)
    local parts, conjured, conjuredPrice = {}, {}, nil
    local groups = 0
    for _, r in ipairs(requests or {}) do
        if r.kind == "portal" then
            groups = groups + 1
            parts[#parts + 1] = (r.destName and ("portal to " .. r.destName) or "a portal") .. ": " .. S.Money(r.price)
        elseif r.kind == "water" or r.kind == "food" then
            if #conjured == 0 then
                groups = groups + 1
                parts[#parts + 1] = false -- (filled below, where it was asked)
                conjuredPrice = #parts
            end
            conjured[#conjured + 1] = r.kind .. (r.amount and (" (" .. r.amount .. ")") or "")
        elseif r.kind == "lockpick" then
            groups = groups + 1
            parts[#parts + 1] = "lockpicking" .. (r.box and (" (" .. r.box .. ")") or "") .. ": " .. S.Money(r.price)
        elseif r.kind == "craft" then
            groups = groups + 1
            parts[#parts + 1] = "crafting " .. tostring(r.item)
        end
    end
    if groups < 2 then
        return S.ReplyText(requests, shownName)
    end
    if conjuredPrice then
        parts[conjuredPrice] = table.concat(conjured, " and ") .. ": " .. S.Money(S.ConjuredPrice())
    end
    local services = table.concat(parts, ", ")
    services = string.upper(string.sub(services, 1, 1)) .. string.sub(services, 2)
    local text = fill(S.Reply("combined"), { SERVICES = services, CUSTOMER = shownName or "" })
    if strtrim(text) == "" then
        return nil
    end
    return { text }
end

-- The welcome lines for a customer who joined: servicesOnly adds the services welcome first
function S.WelcomeLines(requests, shownName, servicesOnly)
    local lines = {}
    local function add(text)
        if type(text) == "string" and strtrim(text) ~= "" then
            lines[#lines + 1] = text
        end
    end
    if servicesOnly then
        add(fill(S.Welcome("services"), { CUSTOMER = shownName or "" }))
    end
    local conjured, conjuredAt = {}, nil
    for _, r in ipairs(requests or {}) do
        if r.kind == "portal" then
            if r.destName then
                add(fill(S.Welcome("portal"), { DEST = r.destName, PRICE = S.Money(r.price), CUSTOMER = shownName or "" }))
            else
                local cities = {}
                for _, p in ipairs(S.LearnedPortals()) do
                    cities[#cities + 1] = p.name
                end
                add(fill(S.Welcome("portalNoDest"), { CITIES = table.concat(cities, ", "), PRICE = S.Money(r.price),
                    CUSTOMER = shownName or "" }))
            end
        elseif r.kind == "water" or r.kind == "food" then
            conjuredAt = conjuredAt or (#lines + 1) -- where it was asked
            conjured[#conjured + 1] = r.kind .. (r.amount and (" (" .. r.amount .. ")") or "")
        elseif r.kind == "lockpick" then
            add(fill(S.Welcome("lockpick"), { PRICE = S.Money(r.price), CUSTOMER = shownName or "" }))
        elseif r.kind == "craft" then
            add(fill(S.Welcome("craft"), { ITEM = r.item or "", CUSTOMER = shownName or "" }))
        end
    end
    if #conjured > 0 then
        local at = conjuredAt or (#lines + 1)
        local text = fill(S.Welcome("conjured"), { WHAT = table.concat(conjured, " and "), PRICE = S.Money(S.ConjuredPrice()),
            CUSTOMER = shownName or "" })
        if strtrim(text) ~= "" then
            table.insert(lines, math.min(at, #lines + 1), text)
        end
    end
    return lines
end

-- ---------------------------------------------------------------------------
-- Customers waiting: their requests, until their work order has them (and portals/lockpicking until paid)
-- ---------------------------------------------------------------------------
S.pending = S.pending or {}

local function keyOf(name)
    if PEIgnoreKey then
        return PEIgnoreKey(name)
    end
    return string.lower((string.gsub(tostring(name or ""), "%-.*", "")))
end
S.KeyOf = keyOf

function S.GetPending(name)
    local key = keyOf(name)
    local p = S.pending[key]
    if p and GetTime() - (p.at or 0) > S.PENDING_SECONDS and not p.portalShown then
        S.pending[key] = nil
        return nil
    end
    return p
end

function S.AddPending(name, requests, msg)
    local key = keyOf(name)
    if key == "" then
        return
    end
    local p = S.pending[key]
    if not p then
        p = { name = (string.gsub(tostring(name), "%-.*", "")), requests = {}, at = GetTime() }
        S.pending[key] = p
    end
    p.at = GetTime()
    p.msg = msg
    p.replySent = false
    for _, r in ipairs(requests) do
        -- the same request again is not added twice
        local same = false
        for _, old in ipairs(p.requests) do
            if old.line == r.line then
                same = true
            end
        end
        if not same then
            r.applied = false
            p.requests[#p.requests + 1] = r
        end
        if r.kind == "portal" then
            S.AddPortalCustomer(p.name, r)
        elseif r.kind == "water" or r.kind == "food" then
            S.AddConjuredCustomer(p.name, r)
        end
    end
    p.newest = requests
    return p
end

-- The open work order of a customer (frameInfo), or nil
function S.WorkOrderOf(name)
    local wanted = keyOf(name)
    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames or {}) do
        local woName = frameInfo.Frame and frameInfo.Frame.customerName
        if not frameInfo.Completed and woName and keyOf(woName) == wanted then
            return frameInfo, woName
        end
    end
end

function S.AddWorkOrderLine(name, text)
    local _, woName = S.WorkOrderOf(name)
    if not woName or not AddTradeLine then
        return false
    end
    AddTradeLine(woName, S.LINE_COLOR .. "Service: " .. (ColorClose or "|r") .. text)
    if UpdateTradeHistory then
        UpdateTradeHistory(woName)
    end
    return true
end

-- Puts the waiting requests on the customer's work order (once each); called when a work order opens
function PEServicesApplyPending(name)
    if not S.Experimental() then
        return
    end
    local p = name and S.GetPending(name)
    if not p then
        return
    end
    if not S.WorkOrderOf(name) then
        return
    end
    for _, r in ipairs(p.requests) do
        if not r.applied then
            r.applied = S.AddWorkOrderLine(name, r.line)
            if r.applied and r.kind == "craft" then
                S.AddCraftToGive(name, r)
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Give Items (15.2.6): the Return Mats button under the trade window (Advanced trade window) becomes Give Items
-- for a customer you have water, food or a crafted item for. Each click puts in a stack of each of their water
-- and food (the rank their row casts, or a lower one you have), the items you crafted for them, and their mats
-- (the extras; Shift+Click all). A crafted item is done once a trade gives it to them: the mats it took come off
-- what you hold for them. The items to craft are kept on their work order (frameInfo.ServiceItems).
-- ---------------------------------------------------------------------------
function S.AddCraftToGive(name, request)
    local frameInfo = S.WorkOrderOf(name)
    if not frameInfo then
        return
    end
    frameInfo.ServiceItems = frameInfo.ServiceItems or {}
    local recipe = request.recipe or {}
    table.insert(frameInfo.ServiceItems, { kind = "craft", item = request.item, itemID = tonumber(recipe.itemID),
        mats = recipe.mats or {} })
end

-- The crafts not given yet, on their open work order
function S.CraftsToGive(name)
    local list = {}
    local frameInfo = S.WorkOrderOf(name)
    for _, c in ipairs(frameInfo and frameInfo.ServiceItems or {}) do
        if c.kind == "craft" and not c.delivered then
            list[#list + 1] = c
        end
    end
    return list, frameInfo
end

local function bagCount(id)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return count and tonumber(count(id)) or 0
end

local function stackSize(id)
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    local size = info and select(8, info(id))
    return tonumber(size) and tonumber(size) > 0 and tonumber(size) or 20
end

-- What Give Items puts in for them: { { id, count, add, name } } (see PEPutItemsInTrade), or nil
function PETradeServiceItems(name)
    if not S.Experimental() or not S.AnyEnabled() or not name then
        return nil
    end
    local list = {}
    local c = S.ConjuredCustomer(name)
    for _, kind in ipairs({ "water", "food" }) do
        local rank = c and c.asked and c.asked[kind] and S.ConjureRank(c, kind)
        if rank then
            -- the rank their row casts, or the highest lower one in your bags
            local data = S.CONJURE[kind].ranks
            local pick = data[rank]
            for r = rank, 1, -1 do
                if data[r].itemID and bagCount(data[r].itemID) > 0 then
                    pick = data[r]
                    break
                end
            end
            list[#list + 1] = { id = pick.itemID, count = stackSize(pick.itemID), add = true, name = pick.item }
        end
    end
    local byId = {}
    for _, craft in ipairs((S.CraftsToGive(name))) do
        if craft.itemID then
            if not byId[craft.itemID] then
                byId[craft.itemID] = { id = craft.itemID, count = 0, name = craft.item }
                list[#list + 1] = byId[craft.itemID]
            end
            byId[craft.itemID].count = byId[craft.itemID].count + 1
        end
    end
    return #list > 0 and list or nil
end

-- The mats of their crafts not given yet, by item ID: not extras for Return Mats / Give Items
function PETradeServiceMatsNeeded(name)
    if not S.Experimental() then
        return nil
    end
    local need = {}
    for _, craft in ipairs((S.CraftsToGive(name))) do
        for _, m in ipairs(craft.mats or {}) do
            if m.id then
                need[m.id] = (need[m.id] or 0) + (tonumber(m.count) or 1)
            end
        end
    end
    return need
end

-- A finished trade that gave them a crafted item: that craft is done, its mats come off what you hold for them
function S.CraftsDelivered(who, gave)
    local crafts, frameInfo = S.CraftsToGive(who)
    for _, craft in ipairs(crafts) do
        local id = craft.itemID
        if id and (gave[id] or 0) > 0 then
            gave[id] = gave[id] - 1
            craft.delivered = true
            for _, m in ipairs(craft.mats or {}) do
                if m.id and PEUseHeldMats then
                    PEUseHeldMats(frameInfo, m.id, tonumber(m.count) or 1)
                end
            end
            S.AddWorkOrderLine(who, "Crafted and given: " .. tostring(craft.item))
        end
    end
end

-- The invite whisper (PEInviteMessageFor). enchantToo: the invite whisper for an enchant goes out too, and this
-- reply follows it. Returns the whisper to send instead of the Auto Invite Msg, "" when it was sent here
-- (long replies are split), or nil (no service reply: the usual whisper).
function PEServicesInviteMessage(name, shownName, enchantToo)
    if not S.Experimental() then
        return nil
    end
    local p = name and S.GetPending(name)
    if not p or p.replySent or not p.newest or #p.newest == 0 then
        return nil
    end
    local lines = S.InviteReplyLines(p.newest, shownName or p.name)
    if not lines then
        return nil
    end
    enchantToo = enchantToo or p.enchantToo
    p.replySent = true
    local target = p.name
    local delay = (ProEnchantersOptions and tonumber(ProEnchantersOptions["DelayInviteMsgTime"])) or 0
    if not enchantToo and #lines == 1 then
        local one = PESplitChatText and PESplitChatText(lines[1]) or { lines[1] }
        if #one == 1 then
            return lines[1]
        end
    end
    C_Timer.After(delay + (enchantToo and 0.2 or 0), function()
        local all = {}
        for _, line in ipairs(lines) do
            for _, part in ipairs(PESplitChatText and PESplitChatText(line) or { line }) do
                all[#all + 1] = part
            end
        end
        if PESendChatLines then
            PESendChatLines(all, "WHISPER", target)
        end
    end)
    if enchantToo then
        return nil
    end
    return ""
end

-- ---------------------------------------------------------------------------
-- Chat
-- ---------------------------------------------------------------------------

-- The same chats enchanting reads (Settings > Invites > Channels)
function S.ChannelAllowed(event, channelName)
    local all = ProEnchantersOptions and ProEnchantersOptions.AllChannels
    if type(all) ~= "table" then
        return false
    end
    local lang = LocalLanguage or "English"
    local L = PEenchantingLocales or {}
    local function name(key, fallback)
        return (L[key] and L[key][lang]) or fallback
    end
    channelName = channelName or ""
    if event == "CHAT_MSG_CHANNEL" and channelName ~= "" then
        local checks = {
            { "TradeChannel", name("TradeChannelName", "Trade") },
            { "LFGChannel", name("LFGChannelName", "LookingForGroup") },
            { "World", name("WorldChannelName", "World") },
            { "Services", name("ServicesChannelName", "Services") },
            { "LocalDefense", name("DefenseChannelName", "LocalDefense") },
            { "LocalCity", name("GeneralChannelName", "General") },
        }
        for _, c in ipairs(checks) do
            if type(c[2]) == "string" and string.find(channelName, c[2], 1, true) then
                return all[c[1]] == true
            end
        end
        return false
    end
    if (event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL") and channelName == "" then
        return all["SayYell"] == true
    end
    return false
end

-- Enchanting asked to invite this player for this message a moment ago (PEPotentialCustomerInvite)
S.lastInvite = S.lastInvite or {}
if type(PEPotentialCustomerInvite) == "function" and hooksecurefunc then
    hooksecurefunc("PEPotentialCustomerInvite", function(author3, author2, msg)
        S.lastInvite[keyOf(author2 or author3)] = { msg = msg, at = GetTime() }
    end)
end

-- testing: no invite, the customer counts as joined
S.testInvite = false

function S.HandleMessage(msg, author2, fromTest)
    if type(msg) ~= "string" or type(author2) ~= "string" or author2 == "" then
        return
    end
    if issecretvalue and (issecretvalue(msg) or issecretvalue(author2)) then
        return
    end
    if not S.AnyEnabled() then
        return
    end
    if not fromTest then
        if not (ProEnchantersCharOptions and (ProEnchantersCharOptions["WorkWhileClosed"] == true
                or (ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible()))) then
            return
        end
        if ProEnchantersCharOptions["PauseInvites"] == true then
            return
        end
        local me = UnitName and UnitName("player")
        if me and keyOf(author2) == keyOf(me) then
            return
        end
        if PEIsIgnoredPlayer and PEIsIgnoredPlayer(author2) then
            return
        end
    end
    local requests, notes = S.Match(msg, author2)
    if ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 77 then
        for _, n in ipairs(notes) do
            print(S.TAG .. n.service .. " from " .. author2 .. ": " .. n.text)
        end
    end
    if #requests == 0 then
        return nil, notes
    end
    local author = string.gsub(author2, "%-.*", "")
    local author3 = string.lower(author)
    S.AddPending(author2, requests, msg)
    local recent = S.lastInvite[keyOf(author2)]
    if fromTest then
        print(S.TAG .. "Test: would invite " .. author .. " for: " .. S.RequestsText(requests))
        if CreateCusWorkOrder and not S.WorkOrderOf(author) then
            CreateCusWorkOrder(author3)
        end
        local lines = S.InviteReplyLines(requests, author)
        for _, line in ipairs(lines or {}) do
            print(S.TAG .. "Test: reply whisper: " .. line)
        end
        local p = S.GetPending(author2)
        if p then
            p.replySent = true
            p.welcomed = true
            for _, line in ipairs(S.WelcomeLines(p.requests, author, not p.enchantToo)) do
                print(S.TAG .. "Test: welcome when they join: " .. line)
            end
        end
        S.MarkJoined(author)
    elseif recent and recent.msg == msg and GetTime() - (recent.at or 0) < 3 then
        -- enchanting is inviting them for this message already: one invite, the services go on the same work order,
        -- and the service reply follows the enchanting invite whisper
        local p = S.GetPending(author2)
        if p then
            p.enchantToo = true
        end
    elseif PEPotentialCustomerInvite then
        PEPotentialCustomerInvite(author3, author2, msg, "invitemessage")
    end
    PEServicesApplyPending(author2)
    return requests, notes
end

function S.RequestsText(requests)
    local parts = {}
    for _, r in ipairs(requests or {}) do
        parts[#parts + 1] = r.line
    end
    return table.concat(parts, ", ")
end

local chatFrame = CreateFrame("Frame")
for _, event in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }) do
    chatFrame:RegisterEvent(event)
end
chatFrame:SetScript("OnEvent", function(_, event, msg, author2, _, _, _, _, _, _, channelName)
    if not S.AnyEnabled() or not S.ChannelAllowed(event, channelName) then
        return
    end
    -- after enchanting has read the same message (the order the two are told about it is not fixed)
    C_Timer.After(0, function()
        S.HandleMessage(msg, author2)
    end)
end)

-- ---------------------------------------------------------------------------
-- Work orders and payments
-- ---------------------------------------------------------------------------
-- A work order closed (X, Finish All, session end: each one removes the customer's shopping list): that
-- customer is done, their Mage Services rows go
if type(PERemoveCustomerShoppingList) == "function" and hooksecurefunc then
    hooksecurefunc("PERemoveCustomerShoppingList", function(name)
        if not S.Experimental() or type(name) ~= "string" or S.WorkOrderOf(name) then
            return
        end
        local key = keyOf(name)
        if S.portalCustomers[key] or S.conjuredCustomers[key] then
            S.RemoveMageCustomer(name)
        end
        S.pending[key] = nil
    end)
end

if type(PEApplySpecificPending) == "function" and hooksecurefunc then
    hooksecurefunc("PEApplySpecificPending", function(name)
        PEServicesApplyPending(name)
    end)
end

-- The welcome when they join (PESendWelcomeMessage, ProEnchanters_Forever.lua): for a service customer, the
-- services welcome in place of the enchanting one (services only), then a line for each service
if type(PESendWelcomeMessage) == "function" then
    local originalWelcome = PESendWelcomeMessage
    PESendWelcomeMessage = function(playerName, addonInvited, ...)
        local p = playerName and S.GetPending(playerName)
        if not p or #p.requests == 0 or p.welcomed or not S.AnyEnabled() then
            return originalWelcome(playerName, addonInvited, ...)
        end
        p.welcomed = true
        local servicesOnly = not p.enchantToo
        local sent = false
        if not servicesOnly then
            sent = originalWelcome(playerName, addonInvited, ...)
        end
        if ProEnchantersOptions and ProEnchantersOptions["NoWelcomeManualInvites"] == true and not addonInvited then
            return sent
        end
        local shown = CapFirstLetter and CapFirstLetter(p.name) or p.name
        local lines = {}
        for _, line in ipairs(S.WelcomeLines(p.requests, shown, servicesOnly)) do
            for _, part in ipairs(PESplitChatText and PESplitChatText(line) or { line }) do
                lines[#lines + 1] = part
            end
        end
        if #lines > 0 and PESendChatLines then
            if ProEnchantersOptions and ProEnchantersOptions["WhisperWelcomeMsg"] == true then
                -- whispered: one whisper (split only if it is too long for one chat line)
                local one = S.JoinSentences(S.WelcomeLines(p.requests, shown, servicesOnly))
                lines = PESplitChatText and PESplitChatText(one) or { one }
                PESendChatLines(lines, "WHISPER", playerName)
            else
                PESendChatLines(lines, (IsInRaid and IsInRaid()) and "RAID" or "PARTY")
            end
            sent = true
        end
        return sent
    end
end

-- A finished trade: gold from a customer pays for their portal / lockpicking
function S.TradePaid(who, copper)
    if not S.Experimental() then
        return
    end
    local p = who and S.GetPending(who)
    copper = tonumber(copper) or 0
    if not p then
        return
    end
    -- what they still owe, in the order asked: a portal, lockpicking, their water and food (one price for both)
    local owed = {}
    local conjuredDone = false
    for _, r in ipairs(p.requests) do
        if (r.kind == "portal" or r.kind == "lockpick") and not r.paid and (r.price or 0) > 0 then
            owed[#owed + 1] = { request = r, price = r.price }
        elseif (r.kind == "water" or r.kind == "food") and not conjuredDone then
            conjuredDone = true
            local c = S.ConjuredCustomer(p.name)
            if c and not c.paid and (c.price or 0) > 0 then
                owed[#owed + 1] = { conjured = c, price = c.price }
            end
        end
    end
    -- the gold pays them in that order, each one whole (2g for a 1g portal and 1g water: both paid)
    local paid = {}
    local left = copper
    for _, o in ipairs(owed) do
        if left >= o.price then
            left = left - o.price
            paid[#paid + 1] = o
        end
    end
    for _, o in ipairs(paid) do
        local shown = S.Money(#paid == 1 and copper or o.price)
        if o.conjured then
            o.conjured.paid = true
            local what = (o.conjured.asked.water and o.conjured.asked.food) and "Water and food"
                or (o.conjured.asked.food and "Food" or "Water")
            S.AddWorkOrderLine(p.name, what .. " paid (" .. shown .. ")")
            S.RefreshPortalWindow()
        else
            local r = o.request
            r.paid = true
            S.AddWorkOrderLine(p.name, (r.kind == "portal" and ("Portal: " .. (r.destName or "?")) or "Lockpicking")
                .. " paid (" .. shown .. ")")
            if r.kind == "portal" then
                S.PortalPaid(p.name)
            end
        end
    end
end

if type(PEdoTrade) == "function" then
    local originalDoTrade = PEdoTrade
    PEdoTrade = function(...)
        local who = PEtradeWho
        if (not who or who == "") and PECaptureTradeWho then
            who = PECaptureTradeWho()
        end
        local money = TargetMoney
        -- what you gave them (slots 1-6), by item ID, before the trade is written down
        local gave = {}
        if ItemsTraded == true and type(PEtradeWhoItems) == "table" and type(PEtradeWhoItems.player) == "table" then
            for slot = 1, 6 do
                local item = PEtradeWhoItems.player[slot]
                local id = item and item.link and tonumber(string.match(tostring(item.link), "item:(%d+)"))
                if id then
                    gave[id] = (gave[id] or 0) + (tonumber(item.quantity) or 1)
                end
            end
        end
        local results = { originalDoTrade(...) }
        if S.AnyEnabled() and who and who ~= "" then
            local ok, err = pcall(S.TradePaid, who, money)
            if not ok and ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 77 then
                print(S.TAG .. tostring(err))
            end
            if next(gave) then
                ok, err = pcall(S.CraftsDelivered, who, gave)
                if not ok and ProEnchantersOptions and ProEnchantersOptions["DebugLevel"] == 77 then
                    print(S.TAG .. tostring(err))
                end
            end
        end
        return unpack(results)
    end
end

-- Recipes: read whenever your other profession's window is open
local recipeFrame = CreateFrame("Frame")
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
    "TRADE_SKILL_UPDATE" }) do
    pcall(recipeFrame.RegisterEvent, recipeFrame, event)
end
recipeFrame:SetScript("OnEvent", function()
    if S.reading or not S.Experimental() then
        return
    end
    S.reading = true
    C_Timer.After(0.5, function()
        S.reading = false
        local ok, count = pcall(S.ReadOpenProfession)
        if ok and count and S.RefreshSettingsPage then
            S.RefreshSettingsPage()
        end
    end)
end)

-- ===========================================================================
-- Mage Services window (was Portal Customers)
--
-- A row for each thing a mage customer asked for, once they are in your group:
--   Name  < >  [Thunder Bluff]        1g      a portal: left click once they have paid (the button lights up),
--                                             Shift+left click any time; < > change the city
--   Name  < >  [Water](45) [Food](45) 1g      water and food: the conjure spells for the highest food and
--                                             water they can use (their level), always clickable; < > go a
--                                             level up or down (your highest rank of each is the most)
-- Right click on a button takes that row off the list. A customer leaves the list when they leave your group.
-- The game only casts a spell from a click, so the buttons do it. Free (price 0) counts as paid.
-- ===========================================================================
S.portalCustomers = S.portalCustomers or {}
S.conjuredCustomers = S.conjuredCustomers or {}
S.portalOrder = S.portalOrder or {} -- the customers in the order they asked (both kinds of row)
S.testLevels = S.testLevels or {}
S.MAX_PORTAL_ROWS = 10

-- Conjure Water / Conjure Food: rank, spell, the level the customer needs to use it, what it makes
S.CONJURE_LEVELS = { 1, 5, 15, 25, 35, 45, 55 }
S.CONJURE = {
    -- (itemID: what the rank makes, for Give Items under the trade window, 15.2.6)
    water = { name = "Conjure Water", label = "Water", ranks = {
        { spell = 5504, item = "Conjured Water", itemID = 5350 }, { spell = 5505, item = "Conjured Fresh Water", itemID = 2288 },
        { spell = 5506, item = "Conjured Purified Water", itemID = 2136 }, { spell = 6127, item = "Conjured Spring Water", itemID = 3772 },
        { spell = 10138, item = "Conjured Mineral Water", itemID = 8077 }, { spell = 10139, item = "Conjured Sparkling Water", itemID = 8078 },
        { spell = 10140, item = "Conjured Crystal Water", itemID = 8079 } } },
    food = { name = "Conjure Food", label = "Food", ranks = {
        { spell = 587, item = "Conjured Muffin", itemID = 5349 }, { spell = 597, item = "Conjured Bread", itemID = 1113 },
        { spell = 990, item = "Conjured Rye", itemID = 1114 }, { spell = 6129, item = "Conjured Pumpernickel", itemID = 1487 },
        { spell = 10144, item = "Conjured Sourdough", itemID = 8075 }, { spell = 10145, item = "Conjured Sweet Roll", itemID = 8076 },
        { spell = 28612, item = "Conjured Cinnamon Roll", itemID = 22895 } } },
}

-- Your highest rank of Conjure Water / Food (0: not learned). Test mode: all of them.
function S.ConjureLearned(kind)
    local data = S.CONJURE[kind]
    if not data then
        return 0
    end
    if S.TestMode() then
        return #data.ranks
    end
    for rank = #data.ranks, 1, -1 do
        if knowsSpell(data.ranks[rank].spell) then
            return rank
        end
    end
    return 0
end

-- The highest level step either can go to
function S.ConjureMaxStep()
    return math.max(S.ConjureLearned("water"), S.ConjureLearned("food"))
end

-- The highest step a customer of that level can use (no level known: the highest)
function S.DefaultConjureStep(level)
    local step = #S.CONJURE_LEVELS
    level = tonumber(level)
    if level and level > 0 then
        step = 1
        for i, need in ipairs(S.CONJURE_LEVELS) do
            if need <= level then
                step = i
            end
        end
    end
    return math.max(1, math.min(step, math.max(1, S.ConjureMaxStep())))
end

-- The rank a row casts of water or food: the row's step, at most your highest rank (nil: not learned)
function S.ConjureRank(c, kind)
    local learned = S.ConjureLearned(kind)
    if learned == 0 then
        return nil
    end
    return math.max(1, math.min(c.step or learned, learned))
end

function S.ConjureSpellName(kind, rank)
    local data = S.CONJURE[kind]
    local r = data.ranks[rank]
    return (S.SpellName(r.spell) or data.name) .. "(Rank " .. rank .. ")"
end

function S.SpellIcon(id)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, id)
        if ok and icon then
            return icon
        end
    end
    if GetSpellTexture then
        local ok, icon = pcall(GetSpellTexture, id)
        if ok and icon then
            return icon
        end
    end
    return nil
end

-- A group member's level (or the level set with /pesvc level), nil when not known
function S.CustomerLevel(name)
    local key = keyOf(name)
    if S.testLevels[key] then
        return S.testLevels[key]
    end
    local units = {}
    for i = 1, 4 do
        units[#units + 1] = "party" .. i
    end
    for i = 1, 40 do
        units[#units + 1] = "raid" .. i
    end
    for _, unit in ipairs(units) do
        local unitName = UnitName and UnitName(unit)
        if type(unitName) == "string" and keyOf(unitName) == key then
            local level = UnitLevel and tonumber(UnitLevel(unit))
            if level and level > 0 then
                return level
            end
            return nil
        end
    end
    return nil
end

local function addToOrder(key)
    for _, k in ipairs(S.portalOrder) do
        if k == key then
            return
        end
    end
    table.insert(S.portalOrder, key)
end

function S.PortalCustomer(name)
    return S.portalCustomers[keyOf(name)]
end

function S.ConjuredCustomer(name)
    return S.conjuredCustomers[keyOf(name)]
end

function S.ConjuredPrice()
    return S.Copper(S.Settings().ConjuredPrice)
end

function S.AddPortalCustomer(name, request)
    local key = keyOf(name)
    local c = S.portalCustomers[key]
    if not c then
        c = { name = name, joined = false, paid = false }
        S.portalCustomers[key] = c
        addToOrder(key)
    end
    if request.dest then
        c.dest, c.destName = request.dest, request.destName
    end
    c.price = S.PortalPrice(c.dest)
    c.request = request
    if c.price <= 0 then
        c.paid = true
    end
    S.RefreshPortalWindow()
    return c
end

-- Water and food: one row (and one price) for both
function S.AddConjuredCustomer(name, request)
    local key = keyOf(name)
    local c = S.conjuredCustomers[key]
    if not c then
        c = { name = name, joined = false, paid = false, asked = {}, amounts = {} }
        S.conjuredCustomers[key] = c
        addToOrder(key)
    end
    c.asked[request.kind] = true
    c.amounts[request.kind] = request.amount
    c.price = S.ConjuredPrice()
    if c.price <= 0 then
        c.paid = true
    end
    S.RefreshPortalWindow()
    return c
end

-- kind: "portal", "conjured", or nil for both
function S.RemoveMageCustomer(name, kind)
    local key = keyOf(name)
    if kind ~= "conjured" then
        S.portalCustomers[key] = nil
    end
    if kind ~= "portal" then
        S.conjuredCustomers[key] = nil
    end
    if not S.portalCustomers[key] and not S.conjuredCustomers[key] then
        for i = #S.portalOrder, 1, -1 do
            if S.portalOrder[i] == key then
                table.remove(S.portalOrder, i)
            end
        end
    end
    S.RefreshPortalWindow()
end

function S.RemovePortalCustomer(name)
    S.RemoveMageCustomer(name, nil)
end

-- The rows to show: { kind = "portal" or "conjured", c = customer }, customers in your group (or added by a
-- test), in the order they asked; a customer with both gets the portal row first
function S.ShownMageRows()
    local list = {}
    for _, key in ipairs(S.portalOrder) do
        local portal, conjured = S.portalCustomers[key], S.conjuredCustomers[key]
        if portal and portal.joined then
            list[#list + 1] = { kind = "portal", c = portal }
        end
        if conjured and conjured.joined then
            list[#list + 1] = { kind = "conjured", c = conjured }
        end
    end
    return list
end

function S.ShownPortalCustomers()
    local list = {}
    for _, row in ipairs(S.ShownMageRows()) do
        if row.kind == "portal" then
            list[#list + 1] = row.c
        end
    end
    return list
end

-- Their level sets the water and food step, until you change it with < >
local function updateConjuredLevel(c)
    local level = S.CustomerLevel(c.name)
    if level and level ~= c.level then
        c.level = level
        if not c.stepSet then
            c.step = S.DefaultConjureStep(level)
        end
    end
    c.step = c.step or S.DefaultConjureStep(c.level)
end

function S.MarkJoined(name)
    local key = keyOf(name)
    local first = false
    for _, c in ipairs({ S.portalCustomers[key] or false, S.conjuredCustomers[key] or false }) do
        if c then
            first = first or not c.joined
            c.joined = true
            c.test = c.test or S.testJoin
        end
    end
    local conjured = S.conjuredCustomers[key]
    if conjured then
        updateConjuredLevel(conjured)
    end
    if not S.portalCustomers[key] and not conjured then
        return
    end
    local p = S.GetPending(name)
    if p then
        p.portalShown = true
    end
    if first then
        S.ShowPortalWindow()
    end
    S.RefreshPortalWindow()
end

function S.PortalPaid(name)
    local c = S.PortalCustomer(name)
    if not c then
        return
    end
    c.paid = true
    local text = fill(S.Reply("portalPaid"), { DEST = c.destName or "", CUSTOMER = c.name or "" })
    if strtrim(text) ~= "" then
        if c.test then
            print(S.TAG .. "Test: paid whisper to " .. c.name .. ": " .. text)
        elseif PESendChatLines then
            PESendChatLines(PESplitChatText and PESplitChatText(text) or { text }, "WHISPER", c.name)
        end
    end
    S.RefreshPortalWindow()
end

local function inGroup(name)
    local short = string.gsub(tostring(name or ""), "%-.*", "")
    if UnitInParty and UnitInParty(short) then
        return true
    end
    local raid = UnitInRaid and UnitInRaid(short)
    return raid ~= nil and raid ~= false
end

function S.OnRosterUpdate()
    for _, key in ipairs({ unpack(S.portalOrder) }) do
        local portal, conjured = S.portalCustomers[key], S.conjuredCustomers[key]
        local c = portal or conjured
        if c and not c.test then
            local here = inGroup(c.name)
            local joined = (portal and portal.joined) or (conjured and conjured.joined)
            if here and not joined then
                S.MarkJoined(c.name)
            elseif not here and joined then
                S.RemoveMageCustomer(c.name)
            elseif here and conjured then
                local before = conjured.step
                updateConjuredLevel(conjured)
                if conjured.step ~= before then
                    S.RefreshPortalWindow()
                end
            end
        end
    end
end

local rosterFrame = CreateFrame("Frame")
rosterFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
rosterFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
rosterFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if S.closeAfterCombat then
            S.ClosePortalWindowWhenOff()
        elseif S.portalRefreshWaiting then
            S.RefreshPortalWindow()
        end
        return
    end
    if (next(S.portalCustomers) or next(S.conjuredCustomers)) and S.Experimental() then
        S.OnRosterUpdate()
    end
end)

-- Colours, the same as the other Pro Enchanters windows
function S.Colors()
    local saved = (type(ProEnchantersOptions) == "table" and type(ProEnchantersOptions.Colors) == "table")
        and ProEnchantersOptions.Colors or {}
    local function rgb(name, default)
        local c = saved[name]
        if type(c) ~= "table" or type(c[1]) ~= "number" then
            c = default
        end
        return c[1], c[2], c[3]
    end
    local r1, g1, b1 = rgb("TopBarColor", { 22 / 255, 26 / 255, 48 / 255 })
    local r4, g4, b4 = rgb("BottomBarColor", { 22 / 255, 26 / 255, 48 / 255 })
    local r7, g7, b7 = rgb("BorderColor", { 2 / 255, 2 / 255, 2 / 255 })
    local r9, g9, b9 = rgb("SettingsWindowBackground", { 49 / 255, 48 / 255, 77 / 255 })
    local r10, g10, b10 = rgb("ScrollBarColors", { 75 / 255, 75 / 255, 120 / 255 })
    return {
        top = { r1, g1, b1, 1 }, bottom = { r4, g4, b4, 1 }, border = { r7, g7, b7, 1 },
        background = { r9, g9, b9, 1 }, button = { r10, g10, b10, 1 },
        disabled = { r10 / 2, g10 / 2, b10 / 2, 0.5 }, paid = { 0.15, 0.55, 0.2, 1 }, unpaid = { 0.35, 0.35, 0.35, 1 },
    }
end

local function uiFont()
    return _G.ProEnchantersUIFont or GameFontHighlight
end

-- A plain window with a title bar and a bottom bar
local function makeWindow(name, title, width, height)
    local C = S.Colors()
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetFrameStrata("FULLSCREEN")
    frame:SetSize(width, height)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(unpack(C.border))
    frame:Hide()
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetColorTexture(unpack(C.background))
    bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25)
    bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    local titleBg = frame:CreateTexture(nil, "BACKGROUND")
    titleBg:SetColorTexture(unpack(C.top))
    titleBg:SetHeight(25)
    titleBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    titleBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    local titleText = frame:CreateFontString(nil, "OVERLAY")
    titleText:SetFontObject(uiFont())
    titleText:SetPoint("TOP", titleBg, "TOP", 0, -8)
    titleText:SetText(title)
    frame.title = titleText
    local bottom = frame:CreateTexture(nil, "OVERLAY")
    bottom:SetColorTexture(unpack(C.bottom))
    bottom:SetHeight(24)
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    frame.bottomBar = bottom
    frame.C = C
    return frame
end

local function makeButton(parent, label, width, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height or 20)
    local t = b:CreateTexture(nil, "BACKGROUND")
    t:SetColorTexture(unpack(S.Colors().button))
    t:SetAllPoints(b)
    b.bg = t
    b:SetText(label)
    b:SetNormalFontObject("GameFontHighlight")
    b:SetHighlightFontObject("GameFontNormal")
    return b
end

local function tooltip(widget, lines)
    widget:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local list = type(lines) == "function" and lines() or lines
        for i, line in ipairs(list) do
            if i == 1 then
                GameTooltip:AddLine(line)
            else
                GameTooltip:AddLine(line, 1, 1, 1, true)
            end
        end
        if list.symbols and PEAddWordSymbolsHelp then
            GameTooltip:AddLine(" ")
            PEAddWordSymbolsHelp(GameTooltip)
        end
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end
S.Tooltip, S.MakeButton = tooltip, makeButton

local ROW_HEIGHT = 26

-- Test mode: what a button would cast. what: nil (the portal), "water" or "food".
function S.TestCast(key, how, what)
    if what == "water" or what == "food" then
        local c = S.conjuredCustomers[key]
        local rank = c and S.ConjureRank(c, what)
        local data = S.CONJURE[what]
        print(S.TAG .. "Test: " .. (how or "click") .. " would cast " .. data.name .. " (Rank " .. tostring(rank) .. "): " ..
            tostring(rank and data.ranks[rank].item) .. " (level " .. tostring(rank and S.CONJURE_LEVELS[rank]) ..
            ") for " .. tostring(c and c.name or key))
        return
    end
    local c = S.portalCustomers[key]
    print(S.TAG .. "Test: " .. (how or "click") .. " would cast Portal: " .. tostring(c and c.destName or "?")
        .. " for " .. tostring(c and c.name or key))
end

local function cycleDestination(c, step)
    local portals = S.LearnedPortals()
    if #portals == 0 then
        return
    end
    local index = 0
    for i, p in ipairs(portals) do
        if p.city == c.dest then
            index = i
        end
    end
    index = ((index - 1 + step) % #portals) + 1
    c.dest, c.destName = portals[index].city, portals[index].name
    c.price = S.PortalPrice(c.dest)
    if c.request then
        c.request.dest, c.request.destName, c.request.price = c.dest, c.destName, c.price
    end
    if c.price <= 0 then
        c.paid = true
    end
    S.RefreshPortalWindow()
end

-- < > on a water and food row: a level up or down, from level 1 to your highest rank of either (each button
-- stays at your highest rank of its own: 55 water and 45 food when you have no 55 food)
function S.CycleConjure(c, step)
    local most = S.ConjureMaxStep()
    if most == 0 then
        return
    end
    c.step = math.max(1, math.min((c.step or most) + step, most))
    c.stepSet = true
    S.RefreshPortalWindow()
end

-- A secure button (a click casts its spell); one click event per click, on the press or the release as the
-- game's "cast on key down" setting says
local function secureButton(row, width, height, x)
    local b = CreateFrame("Button", nil, row, "SecureActionButtonTemplate")
    b:SetSize(width, height)
    b:SetPoint("LEFT", row, "LEFT", x, 0)
    b:RegisterForClicks((GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and "AnyDown" or "AnyUp")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    b.bg = bg
    return b
end

local function conjureButton(row, kind, x)
    local b = secureButton(row, 24, 24, x)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetFontObject(uiFont())
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    -- the level they need, beside it (anchored to the row: a text may hang off a secure button, not the reverse)
    b.level = row:CreateFontString(nil, "OVERLAY")
    b.level:SetFontObject(uiFont())
    b.level:SetPoint("LEFT", row, "LEFT", x + 27, 0)
    b.kind = kind
    b:HookScript("PostClick", function(self, button)
        local c = row.entry and row.entry.c
        if c and button == "RightButton" and not InCombatLockdown() then
            S.RemoveMageCustomer(c.name, "conjured")
        end
    end)
    tooltip(b, function()
        local c = row.entry and row.entry.c
        local rank = c and S.ConjureRank(c, kind)
        local data = S.CONJURE[kind]
        if not rank then
            return { data.name, "You have not learned " .. data.name .. "." }
        end
        return { data.name .. " (Rank " .. rank .. ")",
            data.ranks[rank].item .. ": they need level " .. S.CONJURE_LEVELS[rank] ..
                (c.level and (", they are level " .. c.level) or "") .. ".",
            "Click: conjure it. < >: a level down or up.",
            "Right click: take their water and food off the list." }
    end)
    return b
end

local function makePortalRow(frame, index)
    local row = CreateFrame("Frame", nil, frame.list)
    row:SetSize(frame:GetWidth() - 20, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", frame.list, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
    row.paidBg = row:CreateTexture(nil, "BACKGROUND")
    row.paidBg:SetAllPoints(row)
    row.paidBg:SetColorTexture(0.15, 0.55, 0.2, 0.25)
    row.text = row:CreateFontString(nil, "OVERLAY")
    row.text:SetFontObject(uiFont())
    row.text:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.text:SetWidth(175)
    row.text:SetJustifyH("LEFT")
    -- every button is placed on the row itself: the game does not let a secure button hang off a text
    -- ("Cannot anchor protected frames to regions"), so nothing it is anchored to may be either
    row.prev = makeButton(row, "<", 18, 20)
    row.prev:SetPoint("LEFT", row, "LEFT", 181, 0)
    row.next = makeButton(row, ">", 18, 20)
    row.next:SetPoint("LEFT", row, "LEFT", 201, 0)
    local function arrowTip()
        if row.entry and row.entry.kind == "conjured" then
            return { "Water and food level", "A level down or up from the highest they can use (at most your " ..
                "highest rank of each)." }
        end
        return { "Change city", "Which portal this customer gets." }
    end
    tooltip(row.prev, arrowTip)
    tooltip(row.next, arrowTip)
    local function arrow(step)
        local e = row.entry
        if not e then
            return
        end
        if e.kind == "conjured" then
            S.CycleConjure(e.c, step)
        else
            cycleDestination(e.c, step)
        end
    end
    row.prev:SetScript("OnClick", function() arrow(-1) end)
    row.next:SetScript("OnClick", function() arrow(1) end)
    -- the portal button
    local b = secureButton(row, 150, 22, 225)
    local label = b:CreateFontString(nil, "OVERLAY")
    label:SetFontObject(uiFont())
    label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label = label
    b:HookScript("PostClick", function(self, button, down)
        local c = row.entry and row.entry.kind == "portal" and row.entry.c
        if not c then
            return
        end
        if button == "RightButton" then
            if not InCombatLockdown() then
                S.RemoveMageCustomer(c.name, "portal")
            end
        elseif button == "LeftButton" and not IsShiftKeyDown() and not c.paid then
            print(S.TAG .. c.name .. " has not paid yet. Shift+click the button to cast the portal anyway.")
        elseif button == "LeftButton" and c.dest then
            c.cast = true
            S.RefreshPortalWindow()
        end
    end)
    tooltip(b, function()
        local c = row.entry and row.entry.c
        return { "Portal" .. (c and c.destName and (": " .. c.destName) or ""),
            c and (c.paid and "Paid: left click casts the portal." or
                ("Not paid yet (" .. S.Money(c.price) .. "): left click does nothing until they pay.")) or "",
            "Shift+left click: cast it now, paid or not.",
            "Right click: take them off the list." }
    end)
    row.button = b
    -- water and food
    row.water = conjureButton(row, "water", 225)
    row.food = conjureButton(row, "food", 283)
    row.status = row:CreateFontString(nil, "OVERLAY")
    row.status:SetFontObject(uiFont())
    row.status:SetPoint("LEFT", row, "LEFT", 383, 0)
    return row
end

-- The secure attributes of a portal button (out of combat only)
local function setPortalAttributes(button, c)
    local key = keyOf(c.name)
    local portal = c and c.dest and S.PortalFor(c.dest)
    local action, spell
    if portal then
        if c.test or S.TestMode() then
            action = "macro"
        else
            action = "spell"
            spell = S.SpellName(portal.spell) or portal.spell
        end
    end
    button:SetAttribute("type", nil)
    button:SetAttribute("type1", (portal and c.paid) and action or nil)
    button:SetAttribute("shift-type1", portal and action or nil)
    button:SetAttribute("spell", spell)
    if action == "macro" then
        button:SetAttribute("macrotext1", "/run PEServices.TestCast(\"" .. key .. "\", \"left click\")")
        button:SetAttribute("shift-macrotext1", "/run PEServices.TestCast(\"" .. key .. "\", \"Shift+left click\")")
    else
        button:SetAttribute("macrotext1", nil)
        button:SetAttribute("shift-macrotext1", nil)
    end
end

-- The secure attributes of a water or food button (out of combat only): always clickable
local function setConjureAttributes(button, c, kind)
    local rank = c and S.ConjureRank(c, kind)
    local action, spell, macro
    if rank then
        if c.test or S.TestMode() then
            action = "macro"
            macro = "/run PEServices.TestCast(\"" .. keyOf(c.name) .. "\", \"click\", \"" .. kind .. "\")"
        else
            action = "spell"
            spell = S.ConjureSpellName(kind, rank)
        end
    end
    button:SetAttribute("type", nil)
    button:SetAttribute("type1", action)
    button:SetAttribute("shift-type1", action)
    button:SetAttribute("spell", spell)
    button:SetAttribute("macrotext1", macro)
    button:SetAttribute("shift-macrotext1", macro)
end

function S.CreatePortalWindow()
    if ProEnchantersPortalCustomersFrame then
        return ProEnchantersPortalCustomersFrame
    end
    local frame = makeWindow("ProEnchantersPortalCustomersFrame", "Mage Services  (Experimental)", 450,
        60 + S.MAX_PORTAL_ROWS * ROW_HEIGHT)
    frame:SetPoint("RIGHT", UIParent, "RIGHT", -200, 100)
    frame.list = CreateFrame("Frame", nil, frame)
    frame.list:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -32)
    frame.list:SetSize(430, S.MAX_PORTAL_ROWS * ROW_HEIGHT)
    frame.empty = frame:CreateFontString(nil, "OVERLAY")
    frame.empty:SetFontObject(uiFont())
    frame.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -36)
    frame.empty:SetText("|cff888888No mage service customers in your group.|r")
    frame.rows = {}
    local close = makeButton(frame, "Close", 60, 20)
    close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 3)
    close:SetScript("OnClick", function()
        S.TogglePortalWindow()
    end)
    frame:SetScript("OnDragStart", function(self)
        if not (InCombatLockdown and InCombatLockdown()) then
            self:StartMoving()
        end
    end)
    frame.help = frame:CreateFontString(nil, "OVERLAY")
    frame.help:SetFontObject(uiFont())
    frame.help:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 8)
    frame.help:SetText("|cff888888Lit up: paid.  Shift+click a portal: cast anyway.|r")
    if PEApplyUIScale then
        pcall(PEApplyUIScale)
    end
    return frame
end

function S.ShowPortalWindow()
    if not S.Experimental() then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        S.portalRefreshWaiting = true
        S.portalShowWaiting = true
        return
    end
    S.portalShowWaiting = false
    local frame = S.CreatePortalWindow()
    frame:Show()
    S.RefreshPortalWindow()
end

function S.TogglePortalWindow()
    local frame = ProEnchantersPortalCustomersFrame
    if InCombatLockdown and InCombatLockdown() then
        print(S.TAG .. "the Mage Services window cannot be opened or closed during combat.")
        return
    end
    if frame and frame:IsShown() then
        frame:Hide()
    else
        S.ShowPortalWindow()
    end
end

-- What a row shows; when it changes, the secure attributes are set again
local function rowState(entry)
    local c = entry.c
    if entry.kind == "portal" then
        return "portal:" .. tostring(c.dest) .. ":" .. tostring(c.paid)
    end
    return "conjured:" .. tostring(S.ConjureRank(c, "water")) .. ":" .. tostring(S.ConjureRank(c, "food"))
end

-- textOnly: in combat, only texts and colours (showing, hiding or sizing a secure button waits for the end of
-- combat)
local function showRow(row, entry, C, textOnly)
    local c = entry.c
    local portal = entry.kind == "portal"
    if not textOnly then
        row.button:SetShown(portal)
        row.water:SetShown(not portal)
        row.food:SetShown(not portal)
    end
    row.water.level:SetShown(not portal)
    row.food.level:SetShown(not portal)
    if portal then
        row.paidBg:Hide()
        row.text:SetText((c.name or "?") .. " - " .. (c.destName or "|cffff8800pick a city|r"))
        row.button.bg:SetColorTexture(unpack(c.paid and c.dest and C.paid or C.unpaid))
        row.button.label:SetText(c.dest and ((c.paid and "|cffffffff" or "|cffaaaaaa") .. c.destName .. "|r") or "-")
        if c.cast then
            row.status:SetText("|cff88ff88cast|r")
        elseif c.paid then
            row.status:SetText("|cff88ff88paid|r")
        else
            row.status:SetText("|cffaaaaaa" .. S.Money(c.price) .. "|r")
        end
        return
    end
    row.paidBg:SetShown(c.paid and (c.price or 0) > 0)
    row.text:SetText((c.name or "?") .. (c.level and (" |cffaaaaaa(level " .. c.level .. ")|r") or ""))
    local x = 225
    for _, kind in ipairs({ "water", "food" }) do
        local b = row[kind]
        local rank = S.ConjureRank(c, kind)
        local data = S.CONJURE[kind]
        local icon = rank and S.SpellIcon(data.ranks[rank].spell)
        b.icon:SetTexture(icon)
        b.icon:SetShown(icon ~= nil)
        b.label:SetText(icon and "" or ((rank and "|cffffffff" or "|cff666666") .. data.label .. "|r"))
        b.bg:SetColorTexture(unpack(rank and C.button or C.unpaid))
        local width = icon and 24 or 44
        if not textOnly then
            -- the icon (or the name when the game has no icon), then the level they need beside it
            b:SetWidth(width)
            b:ClearAllPoints()
            b:SetPoint("LEFT", row, "LEFT", x, 0)
            b.level:ClearAllPoints()
            b.level:SetPoint("LEFT", row, "LEFT", x + width + 3, 0)
        end
        b.level:SetText(rank and ("(" .. S.CONJURE_LEVELS[rank] .. ")") or "|cff666666(-)|r")
        x = x + width + 34
    end
    if (c.price or 0) <= 0 then
        row.status:SetText("|cffaaaaaafree|r")
    elseif c.paid then
        row.status:SetText("|cff88ff88paid|r")
    else
        row.status:SetText("|cffaaaaaa" .. S.Money(c.price) .. "|r")
    end
end

function S.RefreshPortalWindow()
    if S.portalShowWaiting and not (InCombatLockdown and InCombatLockdown()) then
        S.ShowPortalWindow() -- (refreshes it)
        return
    end
    local frame = ProEnchantersPortalCustomersFrame
    if not frame then
        return
    end
    local combat = InCombatLockdown and InCombatLockdown()
    local list = S.ShownMageRows()
    frame.empty:SetShown(#list == 0)
    -- the last customer done (left the group, work order closed, taken off the list): the window closes again.
    -- (Opened by hand with nobody on it, it stays open.)
    if #list == 0 and ((frame.rowCount or 0) > 0 or S.closeWhenEmpty) and frame:IsShown() then
        if combat then
            S.closeWhenEmpty = true
            S.portalRefreshWaiting = true
        else
            S.closeWhenEmpty = false
            frame:Hide()
        end
    elseif #list > 0 then
        S.closeWhenEmpty = false
    end
    frame.rowCount = #list
    -- as tall as its rows (3 at least). The window holds secure buttons, so the game does not let it change
    -- size, move, show or hide during combat: that waits until combat ends.
    if not combat then
        frame:SetHeight(60 + math.max(3, math.min(#list, S.MAX_PORTAL_ROWS)) * ROW_HEIGHT)
    end
    for i = 1, S.MAX_PORTAL_ROWS do
        local entry = list[i]
        local row = frame.rows[i]
        if entry and not row then
            if combat then
                S.portalRefreshWaiting = true
                break
            end
            row = makePortalRow(frame, i)
            frame.rows[i] = row
        end
        if row then
            local state = entry and rowState(entry)
            local changed = row.entry == nil or entry == nil or row.entry.c ~= entry.c or row.entry.kind ~= entry.kind
                or row.state ~= state
            if not (combat and changed) then
                row.entry = entry
                row.customer = entry and entry.c
            end
            if entry then
                if combat then
                    -- what changed waits for the end of combat; the texts of an unchanged row are kept up to date
                    if not changed then
                        showRow(row, entry, frame.C, true)
                    end
                else
                    row:Show()
                    showRow(row, entry, frame.C)
                end
                if changed then
                    if combat then
                        S.portalRefreshWaiting = true
                    else
                        if entry.kind == "portal" then
                            setPortalAttributes(row.button, entry.c)
                            setConjureAttributes(row.water, nil, "water")
                            setConjureAttributes(row.food, nil, "food")
                        else
                            setPortalAttributes(row.button, { name = entry.c.name })
                            setConjureAttributes(row.water, entry.c, "water")
                            setConjureAttributes(row.food, entry.c, "food")
                        end
                        row.state = state
                    end
                end
            else
                if not combat then
                    row:Hide()
                    row.state = nil
                else
                    S.portalRefreshWaiting = true
                end
            end
        end
    end
    if not combat then
        S.portalRefreshWaiting = false
    end
end

-- ===========================================================================
-- Settings: the Other Services tab (Settings window) and the Other Services settings page
-- ===========================================================================

local function labelText(parent, text, anchor, relTo, relPoint, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(uiFont())
    fs:SetPoint(anchor, relTo, relPoint, x or 0, y or 0)
    fs:SetText(text)
    return fs
end

local function settingCheck(parent, label, key, anchorTo, x)
    local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetHitRectInsets(0, 0, 0, 0)
    cb:SetPoint("LEFT", anchorTo, "RIGHT", x or 10, 0)
    cb.label = labelText(parent, label, "LEFT", cb, "RIGHT", 2, 1)
    cb:SetChecked(S.Settings()[key] == true)
    cb:SetScript("OnClick", function(self)
        S.Settings()[key] = self:GetChecked() and true or false
        if S.RefreshSettingsPage then
            S.RefreshSettingsPage()
        end
    end)
    cb.key = key
    return cb
end

-- One row of the tab: a frame holding a label and its checkboxes
local function tabLine(scrollChild, label)
    local root = CreateFrame("Frame", nil, scrollChild)
    root:SetSize(680, 24)
    root.label = labelText(root, label, "LEFT", root, "LEFT", 0, 0)
    root.label:SetWidth(120) -- the checkboxes of every line start at the same place
    root.label:SetJustifyH("LEFT")
    root.checks = {}
    return root
end

-- The tab for PELayoutSettingsWindow: { name, rows }
function PEOtherServicesSettingsTab(scrollChild, indent)
    if not scrollChild then
        return nil
    end
    S.Settings()
    local rows = {}
    local help = scrollChild:CreateFontString(nil, "OVERLAY")
    help:SetFontObject(uiFont())
    help:SetJustifyH("LEFT")
    help:SetText("|cff888888Experimental, still being tested. Offer services besides enchanting: each one gets its own " ..
        "trigger words, filter words and reply (Other Services settings). Your enchanting triggers and filters " ..
        "are not changed, and a service's filters only stop that service. Uses the same chats as enchanting " ..
        "(Invites tab).|r")
    rows[#rows + 1] = { heading = "Other Services (Experimental)" }
    rows[#rows + 1] = { block = help, x = 0, wrap = true }
    local lines = {}
    if S.IsMage() then
        local line = tabLine(scrollChild, "Mage Services:")
        local a = settingCheck(line, "Portals", "Portals", line.label, 10)
        local b = settingCheck(line, "Water", "Water", a.label, 14)
        local c = settingCheck(line, "Food", "Food", b.label, 14)
        line.checks = { a, b, c }
        tooltip(a, { "Portals", "Invites players asking for a portal to a city you can cast one to, with your portal reply. " ..
            "They show in the Mage Services window once they join.",
            "Requests from cities you are not in are filtered." })
        tooltip(b, { "Water", "Invites players asking for mage water. They show in the Mage Services window once they " ..
            "join, with Conjure Water and Conjure Food buttons for the highest they can use." })
        tooltip(c, { "Food", "Invites players asking for mage food. They show in the Mage Services window once they " ..
            "join, with Conjure Water and Conjure Food buttons for the highest they can use." })
        lines.mage = line
        rows[#rows + 1] = { block = line, x = indent }
    end
    if S.IsRogue() then
        local line = tabLine(scrollChild, "Rogue Services:")
        local a = settingCheck(line, "Lockpicking", "Lockpicking", line.label, 10)
        line.checks = { a }
        tooltip(a, { "Lockpicking", "Invites players asking for a lockbox to be opened (not for boxes your skill cannot open)." })
        lines.rogue = line
        rows[#rows + 1] = { block = line, x = indent }
    end
    local profLine = tabLine(scrollChild, "Other profession:")
    local craft = settingCheck(profLine, "Crafting", "Crafting", profLine.label, 10)
    profLine.checks = { craft }
    tooltip(craft, { "Crafting", "Invites players asking for an item you can craft with your other profession " ..
        "(\"lf bs [Sulfuron Hammer]\"). Items whose recipe you do not know are filtered.",
        "Your recipes are read from your profession's window: open it once." })
    lines.craft = profLine
    rows[#rows + 1] = { block = profLine, x = indent }
    -- the buttons
    local buttons = CreateFrame("Frame", nil, scrollChild)
    buttons:SetSize(680, 24)
    local open = makeButton(buttons, "Other Services settings", 190, 22)
    open:SetPoint("LEFT", buttons, "LEFT", 0, 0)
    open:SetScript("OnClick", function()
        S.OpenSettingsPage()
    end)
    tooltip(open, { "Other Services settings", "Prices, trigger words, filter words, replies and a test line for each service." })
    buttons.open = open
    if S.IsMage() then
        local portals = makeButton(buttons, "Mage Services", 150, 22)
        portals:SetPoint("LEFT", open, "RIGHT", 10, 0)
        portals:SetScript("OnClick", function()
            S.TogglePortalWindow()
        end)
        buttons.portals = portals
    end
    rows[#rows + 1] = { block = buttons, x = indent }
    -- what the lines show follows the character (profession read again each time the tab opens)
    local function refresh()
        local prof = S.OtherProfession()
        profLine.label:SetText(prof and (prof.name .. ":") or "|cff888888Other profession: none found|r")
        craft:SetShown(prof ~= nil)
        craft.label:SetShown(prof ~= nil)
        for _, line in pairs(lines) do
            for _, cb in ipairs(line.checks) do
                cb:SetChecked(S.Settings()[cb.key] == true)
            end
        end
    end
    profLine:SetScript("OnShow", refresh)
    refresh()
    S.tabLines = lines
    -- hidden while experimental features are off (the settings window asks each time it lays out its tabs)
    -- 15.2.7: the tab stays in the tab bar with experimental features off; clicking it then goes to that setting
    return { name = "Other Services", rows = rows, shown = S.Experimental,
        lockedNote = "Enable experimental features to enable Other Services" }
end

-- The services on a customer's work order, for the name tooltip (nil: none)
function S.WorkOrderServicesText(name)
    if not S.Experimental() then
        return nil
    end
    local p = S.GetPending(name)
    if not p or #p.requests == 0 then
        return nil
    end
    local parts = {}
    for _, r in ipairs(p.requests) do
        parts[#parts + 1] = r.line .. (r.paid and " paid" or "")
    end
    return table.concat(parts, ", ")
end

-- Experimental features turned off: the services stop, their windows close
-- Experimental features turned off: the services stop, what they were waiting on is dropped (customers asked for,
-- portal customers), and their windows close. The services' own settings (Portals ticked, prices, words...) are
-- kept for when it is turned on again. The Mage Services window holds secure buttons: in combat it closes
-- when combat ends.
function S.OnExperimentalChanged()
    if S.Experimental() then
        return
    end
    S.pending = {}
    S.portalCustomers = {}
    S.conjuredCustomers = {}
    S.portalOrder = {}
    S.testLevels = {}
    S.lastInvite = {}
    S.portalShowWaiting = false
    if ProEnchantersOtherServicesFrame then
        ProEnchantersOtherServicesFrame:Hide()
    end
    S.ClosePortalWindowWhenOff()
end

function S.ClosePortalWindowWhenOff()
    local frame = ProEnchantersPortalCustomersFrame
    if not frame or S.Experimental() then
        S.closeAfterCombat = false
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        S.closeAfterCombat = true
        return
    end
    S.closeAfterCombat = false
    S.RefreshPortalWindow() -- the rows (and their secure buttons) go
    frame:Hide()
end

-- ---- The Other Services settings page ----

function S.OpenSettingsPage()
    local frame = S.CreateSettingsPage()
    local options = ProEnchantersOptionsFrame
    local left, top = options and options:GetLeft(), options and options:GetTop()
    if left and top then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    frame:Show()
    if options then
        options:Hide()
    end
end

function S.CreateSettingsPage()
    if ProEnchantersOtherServicesFrame then
        return ProEnchantersOtherServicesFrame
    end
    local W, H = 820, 640
    local frame = makeWindow("ProEnchantersOtherServicesFrame", "Pro Enchanters Settings  >  Other Services  (Experimental)", W, H)
    frame:SetPoint("TOP", 0, -150)
    local C = frame.C
    local o = S.Settings()

    local scrollBottom = 130 -- the Test line and its result, and the bottom bar
    local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -30)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, scrollBottom)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(W - 26, 1600)
    scrollFrame:SetScrollChild(content)
    frame.content = content

    local y = -6
    local refreshers = {}
    local function line(text, x, gap)
        local fs = labelText(content, text, "TOPLEFT", content, "TOPLEFT", x or 16, y)
        fs:SetJustifyH("LEFT")
        fs:SetWidth(W - 70 - (x or 16))
        fs:SetWordWrap(true)
        y = y - (gap or 20)
        return fs
    end
    -- grey help text; text can be a function, read again each time the page opens (room is kept for one
    -- line more than it has now)
    local function grey(text, x)
        local fs = line("", x or 16, 0)
        local function set()
            fs:SetText("|cff888888" .. (type(text) == "function" and text() or text) .. "|r")
        end
        set()
        local extra = type(text) == "function" and 14 or 0
        y = y - math.max(18, (fs:GetStringHeight() or 14) + 6 + extra)
        if type(text) == "function" then
            refreshers[#refreshers + 1] = set
        end
        return fs
    end
    local function section(title)
        y = y - 8
        line((ORANGE or "|cffffa500") .. title .. (ColorClose or "|r"), 12, 22)
    end
    local function box(width)
        local b = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
        b:SetSize(width, 20)
        b:SetAutoFocus(false)
        b:SetFontObject("GameFontHighlight")
        b:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        b:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        return b
    end
    -- a labelled text box saved into tbl[key]
    local function textRow(label, tbl, key, defaultValue, tip)
        local fs = labelText(content, label, "TOPLEFT", content, "TOPLEFT", 16, y - 4)
        local b = box(W - 260)
        b:SetPoint("TOPLEFT", content, "TOPLEFT", 200, y)
        b:SetMaxLetters(0)
        b:SetScript("OnTextChanged", function(self, userInput)
            if userInput then
                tbl[key] = self:GetText()
                S.recipeCache = nil
            end
        end)
        refreshers[#refreshers + 1] = function()
            local value = tbl[key]
            if type(value) ~= "string" then
                value = defaultValue or ""
            end
            b:SetText(value)
            b:SetCursorPosition(0)
        end
        if tip then
            tooltip(b, tip)
        end
        y = y - 26
        return b, fs
    end
    -- gold and silver boxes saved into price ({ g, s }); blankIsDefault: empty boxes clear the price
    local function priceRow(label, getPrice, x, rowY, blankIsDefault)
        local fs = labelText(content, label, "TOPLEFT", content, "TOPLEFT", x, rowY - 4)
        local g = box(40)
        g:SetPoint("TOPLEFT", content, "TOPLEFT", x + 110, rowY)
        g:SetNumeric(true)
        g:SetMaxLetters(5)
        local gl = labelText(content, "g", "LEFT", g, "RIGHT", 2, 0)
        local s = box(28)
        s:SetPoint("LEFT", gl, "RIGHT", 8, 0)
        s:SetNumeric(true)
        s:SetMaxLetters(2)
        labelText(content, "s", "LEFT", s, "RIGHT", 2, 0)
        local function save()
            local price, setter = getPrice()
            local gt, st = g:GetText(), s:GetText()
            if blankIsDefault and gt == "" and st == "" then
                setter(nil)
            else
                setter({ g = tonumber(gt) or 0, s = math.min(99, tonumber(st) or 0) })
            end
            for _, c in pairs(S.portalCustomers) do
                c.price = S.PortalPrice(c.dest)
            end
        end
        g:SetScript("OnTextChanged", function(_, userInput) if userInput then save() end end)
        s:SetScript("OnTextChanged", function(_, userInput) if userInput then save() end end)
        refreshers[#refreshers + 1] = function()
            local price = getPrice()
            if type(price) == "table" then
                g:SetText(tostring(price.g or 0))
                s:SetText(tostring(price.s or 0))
            else
                g:SetText("")
                s:SetText("")
            end
        end
        return fs
    end
    local function words(kind, builtIn)
        grey("Built-in trigger words: " .. table.concat(builtIn, ", "))
        textRow("Your trigger words:", o.Words[kind], "triggers", "",
            { "Your trigger words", "Added to the built-in ones, separated by commas.", symbols = true })
        textRow("Your filter words:", o.Words[kind], "filters", "",
            { "Your filter words", "Separated by commas. A message with one of them is not answered by this service " ..
                "(enchanting is not affected).", symbols = true })
    end
    local replyTip = { "Reply", "Whispered when they are invited, instead of your Auto Invite Msg (when they also asked " ..
        "for an enchant, after its message). Empty: no reply from this service." }

    grey("Turn the services on in Settings > Other Services. These settings are for this character only.")
    local welcomeTip = { "Welcome", "Sent when they join your group, where your enchanting welcome goes (party chat, " ..
        "or a whisper with \"Whisper welcome message\" on). Empty: not sent." }
    textRow("Welcome, services only:", o.Welcomes, "services", S.DEFAULT_WELCOMES.services,
        { "Welcome, services only", "Sent in place of your enchanting welcome to a customer who asked only for " ..
            "services, before the welcome of each service they asked for. A customer who asked for an enchant too " ..
            "gets your enchanting welcome instead. Empty: not sent." })
    grey("CUSTOMER: their name. Each service below has its own welcome too, sent after it.")
    textRow("Reply, more than one service:", o.Replies, "combined", S.DEFAULT_REPLIES.combined,
        { "Reply, more than one service", "When one message asks for more than one service (a portal and water, say), " ..
            "this one whisper is sent instead of each service's reply, so they get one whisper. Empty: no reply " ..
            "from the services." })
    grey("SERVICES: what they asked for (\"Portal to Thunder Bluff: 1g, water and food: 1g\")   CUSTOMER: their name")

    if S.IsMage() then
        section("Mage Portals")
        priceRow("Default price:", function()
            return o.PortalPrice, function(v) o.PortalPrice = v or { g = 0, s = 0 } end
        end, 16, y)
        local note = labelText(content, "|cff888888(0 and 0: free)|r", "TOPLEFT", content, "TOPLEFT", 300, y - 4)
        y = y - 28
        grey("Price for one city (empty: the default price):")
        local col = 0
        for _, p in ipairs(S.LearnedPortals()) do
            local cityKey = p.city
            priceRow(p.name .. ":", function()
                return o.PortalPrices[cityKey], function(v) o.PortalPrices[cityKey] = v end
            end, 16 + col * 260, y, true)
            col = col + 1
            if col == 3 then
                col = 0
                y = y - 26
            end
        end
        if col > 0 then
            y = y - 26
        end
        if #S.LearnedPortals() == 0 then
            grey("No portal spells learned yet (Portal: Orgrimmar / Undercity / Thunder Bluff / Stormwind / Ironforge / Darnassus).")
        end
        words("portal", S.TRIGGERS.portal)
        grey(function()
            local here = S.CurrentCity()
            local starts = {}
            for _, city in ipairs(PE_EXP_CITIES or {}) do
                if not here or city.key ~= here.key then
                    starts[#starts + 1] = city.name
                end
            end
            return "Built-in filters: " .. table.concat(joined(S.SELLER_FILTERS, S.FILTERS.portal), ", ") ..
                ". Also requests starting from a city you are not in (\"from uc\", \"in uc\", \"uc -> org\", \"uc - org\", " ..
                "\"uc to org\"...): " .. (here and ("you are in " .. here.name .. ", so ") or "you are not in a capital city, so ") ..
                table.concat(starts, ", ") .. "; two cities named one after the other when you are in neither " ..
                "(\"tb=uc\", \"thunder ~ under\"; not \"tb or uc\"); requests for the city you are in; places without a " ..
                "portal; and cities you cannot cast a portal to. Your words can use the same symbols as your enchanting " ..
                "words: [tb*uc] catches \"tb -> uc\", \"tb=uc\" and the rest."
        end)
        textRow("Reply:", o.Replies, "portal", S.DEFAULT_REPLIES.portal, replyTip)
        textRow("Reply, no city named:", o.Replies, "portalNoDest", S.DEFAULT_REPLIES.portalNoDest, replyTip)
        textRow("Whisper when paid:", o.Replies, "portalPaid", S.DEFAULT_REPLIES.portalPaid,
            { "Whisper when paid", "Sent when their trade has at least the portal's price. Empty: no whisper." })
        textRow("Welcome:", o.Welcomes, "portal", S.DEFAULT_WELCOMES.portal, welcomeTip)
        textRow("Welcome, no city named:", o.Welcomes, "portalNoDest", S.DEFAULT_WELCOMES.portalNoDest, welcomeTip)
        grey("DEST: the city   PRICE: its price   CITIES: the cities you can cast a portal to   CUSTOMER: their name")
        local portalsButton = makeButton(content, "Mage Services", 150, 22)
        portalsButton:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
        portalsButton:SetScript("OnClick", function() S.TogglePortalWindow() end)
        y = y - 30

        section("Mage Water and Food")
        priceRow("Price:", function()
            return o.ConjuredPrice, function(v) o.ConjuredPrice = v or { g = 0, s = 0 } end
        end, 16, y)
        labelText(content, "|cff888888(0 and 0: free) one price for a customer's water and food|r", "TOPLEFT", content,
            "TOPLEFT", 300, y - 4)
        y = y - 28
        words("conjured", joined(S.TRIGGERS.water, S.TRIGGERS.food))
        grey("Built-in filters: " .. table.concat(joined(S.SELLER_FILTERS, S.FILTERS.water, S.FILTERS.food), ", "))
        textRow("Reply:", o.Replies, "conjured", S.DEFAULT_REPLIES.conjured, replyTip)
        textRow("Welcome:", o.Welcomes, "conjured", S.DEFAULT_WELCOMES.conjured, welcomeTip)
        grey("WHAT: water, food, or both (with the amount when they name one)   PRICE: your price   CUSTOMER: their name")
    end

    if S.IsRogue() then
        section("Rogue Lockpicking")
        priceRow("Price:", function()
            return o.LockpickPrice, function(v) o.LockpickPrice = v or { g = 0, s = 0 } end
        end, 16, y)
        labelText(content, "|cff888888(0 and 0: free)|r", "TOPLEFT", content, "TOPLEFT", 300, y - 4)
        y = y - 28
        labelText(content, "Lockpicking skill:", "TOPLEFT", content, "TOPLEFT", 16, y - 4)
        local skillBox = box(40)
        skillBox:SetPoint("TOPLEFT", content, "TOPLEFT", 126, y)
        skillBox:SetNumeric(true)
        skillBox:SetMaxLetters(3)
        skillBox:SetScript("OnTextChanged", function(self, userInput)
            if userInput then
                o.LockpickSkill = tonumber(self:GetText())
            end
        end)
        tooltip(skillBox, { "Lockpicking skill", "Your lockpicking skill (Character window > Skills). The game does not " ..
            "tell addons, so type it here and change it as it goes up. A lockbox that needs more is not answered. " ..
            "Empty: boxes are not checked." })
        local skillText = labelText(content, "", "LEFT", skillBox, "RIGHT", 10, 0)
        refreshers[#refreshers + 1] = function()
            skillBox:SetText(o.LockpickSkill and tostring(o.LockpickSkill) or "")
            local skill = S.LockpickSkill()
            skillText:SetText("|cff888888" .. (skill and ("lockboxes needing more than " .. skill .. " are filtered")
                or "empty: lockboxes are not checked") .. "|r")
        end
        y = y - 28
        words("lockpick", S.TRIGGERS.lockpick)
        grey("Built-in filters: " .. table.concat(joined(S.SELLER_FILTERS, S.FILTERS.lockpick), ", ") ..
            ". Also a named lockbox that needs more skill than you have (\"thorium lockbox\", \"mithril box\").")
        textRow("Reply:", o.Replies, "lockpick", S.DEFAULT_REPLIES.lockpick, replyTip)
        textRow("Welcome:", o.Welcomes, "lockpick", S.DEFAULT_WELCOMES.lockpick, welcomeTip)
        grey("PRICE: your price   CUSTOMER: their name")
    end

    section("Crafting")
    grey(function()
        local prof, rank = S.OtherProfession()
        if not prof then
            return "No other crafting profession found on this character."
        end
        local learned, unlearned = S.RecipeCounts()
        local cd = S.COOLDOWNS[prof.name]
        return prof.name .. (rank and (" (" .. rank .. ")") or "") .. ": " ..
            ((learned + unlearned) > 0 and (learned .. " recipes learned, " .. unlearned .. " not learned")
                or "no recipes read yet") ..
            ". Recipes are read from your " .. prof.name .. " window: open it once, and again after learning new ones." ..
            "\nAsked for with: " .. table.concat(joined(prof.words, S.TRIGGERS.craft), ", ") ..
            " (with the name or link of an item you can craft)" ..
            (cd and ("; and by name: " .. table.concat(cd.words, ", ")) or "")
    end)
    textRow("Your trigger words:", o.Words.craft, "triggers", "",
        { "Your trigger words", "Count like the craft words: with the name of an item you can craft. Separated by commas.",
            symbols = true })
    textRow("Your filter words:", o.Words.craft, "filters", "",
        { "Your filter words", "Separated by commas. A message with one of them is not answered by Crafting.", symbols = true })
    grey("Built-in filters: " .. table.concat(joined(S.SELLER_FILTERS, S.FILTERS.craft), ", ") ..
        ". Also items whose recipe you have not learned.")
    textRow("Reply:", o.Replies, "craft", S.DEFAULT_REPLIES.craft, replyTip)
    textRow("Welcome:", o.Welcomes, "craft", S.DEFAULT_WELCOMES.craft, welcomeTip)
    grey("ITEM: the item   MATS: its mats (left out when not known, reply only)   CUSTOMER: their name")

    content:SetHeight(-y + 20)

    -- ---- Test (below the scrolling part) ----
    local testY = scrollBottom - 6
    labelText(frame, "Test:", "TOPLEFT", frame, "BOTTOMLEFT", 14, testY - 4)
    local testName = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    testName:SetSize(130, 20)
    testName:SetAutoFocus(false)
    testName:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 60, testY)
    testName:SetText("Customer")
    local testMsg = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    testMsg:SetSize(W - 300, 20)
    testMsg:SetAutoFocus(false)
    testMsg:SetMaxLetters(255)
    testMsg:SetPoint("LEFT", testName, "RIGHT", 12, 0)
    local testButton = makeButton(frame, "Test", 60, 20)
    testButton:SetPoint("LEFT", testMsg, "RIGHT", 10, 0)
    local testResult = frame:CreateFontString(nil, "OVERLAY")
    testResult:SetFontObject(uiFont())
    testResult:SetPoint("TOPLEFT", testName, "BOTTOMLEFT", -4, -5)
    testResult:SetWidth(W - 80)
    testResult:SetJustifyH("LEFT")
    testResult:SetJustifyV("TOP")
    testResult:SetWordWrap(true)
    function frame.Test()
        testName:ClearFocus()
        testMsg:ClearFocus()
        local requests, notes = S.Match(testMsg:GetText() or "", testName:GetText() or "")
        local out = {}
        for _, n in ipairs(notes) do
            out[#out + 1] = (n.filtered and "|cffff8800" or "|cff88ff88") .. n.service .. ":|r " .. n.text
        end
        if #requests > 0 then
            out[#out + 1] = "Work order: " .. S.RequestsText(requests)
            for _, l in ipairs(S.InviteReplyLines(requests, testName:GetText()) or {}) do
                out[#out + 1] = "Reply: " .. l
            end
        elseif #notes == 0 then
            out[#out + 1] = "|cff888888No service asked for (or the services are off in Settings > Other Services).|r"
        end
        testResult:SetText(table.concat(out, "\n"))
    end
    testButton:SetScript("OnClick", frame.Test)
    testMsg:SetScript("OnEnterPressed", frame.Test)
    testMsg:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    testName:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.testName, frame.testMsg, frame.testResult = testName, testMsg, testResult

    -- bottom bar
    local back = makeButton(frame, "< Back to Settings", 130, 20)
    back:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 3)
    back:SetScript("OnClick", function()
        frame:Hide()
        if ProEnchantersOptionsFrame then
            ProEnchantersOptionsFrame:Show()
        end
    end)
    local close = makeButton(frame, "Close", 60, 20)
    close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 3)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)

    function frame.Refresh()
        for _, f in ipairs(refreshers) do
            f()
        end
    end
    frame:SetScript("OnShow", frame.Refresh)
    frame.Refresh()
    if PEApplyUIScale then
        pcall(PEApplyUIScale)
    end
    return frame
end

function S.RefreshSettingsPage()
    local frame = ProEnchantersOtherServicesFrame
    if frame and frame:IsShown() and frame.Refresh then
        frame.Refresh()
    end
end

-- ===========================================================================
-- /pesvc: test the services without being a mage (or a rogue)
-- ===========================================================================
local function help()
    print(S.TAG .. "test commands (Experimental):")
    print("  /pesvc test on|off - pretend this character is a mage and a rogue: your faction's three portals, every " ..
        "rank of Conjure Water and Food, lockpicking 300. The Mage Services buttons print what they would cast. " ..
        "/reload after turning it on to see the Mage and Rogue lines in Settings > Other Services.")
    print("  /pesvc chat Name message - read a message as if Name said it in trade chat: no invite, the work order " ..
        "opens, the reply and welcome are printed, and a portal, water or food customer goes straight to the Mage " ..
        "Services window. Example: /pesvc chat Bob lf port to tb")
    print("  /pesvc level Name 54 - Name's level, for the water and food they can use (set it before or after " ..
        "/pesvc chat; in a real group it is read from the group)")
    print("  /pesvc trade Name 1g50s - as if Name traded you that much gold (pays their portal, water and food, " ..
        "lockpicking)")
    print("  /pesvc leave Name - as if Name left your group")
    print("  /pesvc mage - show or hide the Mage Services window (also /pesvc portals)")
    print("  /pesvc settings - open the Other Services settings")
    print("  /pesvc recipes - read your open profession window now and say what was read")
    print("  /pesvc info - what this character can offer, as the addon sees it")
end

function S.PrintInfo()
    local prof, rank, how = S.OtherProfession()
    local learned, unlearned = S.RecipeCounts()
    local portals = {}
    for _, p in ipairs(S.LearnedPortals()) do
        portals[#portals + 1] = p.name
    end
    local on = {}
    for _, key in ipairs({ "Portals", "Water", "Food", "Lockpicking", "Crafting" }) do
        if S.Enabled(key) then
            on[#on + 1] = key
        end
    end
    local here = S.CurrentCity()
    print(S.TAG .. "class " .. tostring(S.PlayerClass()) .. (S.TestMode() and " (test mode: counts as a mage and a rogue)" or ""))
    print("  other profession: " .. (prof and (prof.name .. (rank and (" " .. rank) or "") .. " (found from its " .. tostring(how) .. ")") or "none found") ..
        ", recipes: " .. learned .. " learned, " .. unlearned .. " not learned")
    print("  portals: " .. (#portals > 0 and table.concat(portals, ", ") or "none") .. "; in " .. (here and here.name or "no capital city"))
    local water, food = S.ConjureLearned("water"), S.ConjureLearned("food")
    print("  Conjure Water: " .. (water > 0 and ("Rank " .. water .. " (level " .. S.CONJURE_LEVELS[water] .. " water)") or "not learned") ..
        ", Conjure Food: " .. (food > 0 and ("Rank " .. food .. " (level " .. S.CONJURE_LEVELS[food] .. " food)") or "not learned"))
    print("  lockpicking skill: " .. tostring(S.LockpickSkill() or "not set (boxes are not checked)"))
    print("  services on: " .. (#on > 0 and table.concat(on, ", ") or "none"))
end

SLASH_PESERVICES1 = "/pesvc"
SLASH_PESERVICES2 = "/peservices"
SlashCmdList["PESERVICES"] = function(input)
    if not S.Experimental() then
        print(S.TAG .. "Other Services is an experimental feature: turn on Settings > General > Enable experimental features first.")
        return
    end
    input = strtrim(input or "")
    local cmd, rest = string.match(input, "^(%S*)%s*(.-)$")
    cmd = string.lower(cmd or "")
    local o = S.Settings()
    if cmd == "test" then
        local on = string.lower(rest or "") ~= "off"
        o.TestMode = on
        print(S.TAG .. "test mode " .. (on and "on: this character counts as a mage and a rogue. /reload to see the lines in Settings > Other Services, then turn the services on there."
            or "off."))
    elseif cmd == "chat" then
        local name, msg = string.match(rest or "", "^(%S+)%s+(.+)$")
        if not name then
            return help()
        end
        if not S.AnyEnabled() then
            print(S.TAG .. "no service is on: turn them on in Settings > Other Services" ..
                (S.TestMode() and "" or " (/pesvc test on first, without a mage)") .. ".")
            return
        end
        S.testJoin = true
        local requests, notes = S.HandleMessage(msg, name, true)
        S.testJoin = false
        for _, n in ipairs(notes or {}) do
            print(S.TAG .. n.service .. ": " .. n.text)
        end
        if not requests or #requests == 0 then
            print(S.TAG .. "Test: no service would invite for that message.")
        end
    elseif cmd == "trade" then
        local name, money = string.match(rest or "", "^(%S+)%s*(.*)$")
        if not name then
            return help()
        end
        local copper = S.ParseMoney(money)
        S.TradePaid(name, copper)
        local c = S.PortalCustomer(name)
        print(S.TAG .. "Test: " .. name .. " traded " .. S.Money(copper) ..
            (c and (c.paid and " (portal paid)" or (" (portal still unpaid: " .. S.Money(c.price) .. ")")) or ""))
    elseif cmd == "leave" then
        if rest == "" then
            return help()
        end
        S.RemovePortalCustomer(rest)
        print(S.TAG .. "Test: " .. rest .. " left the group.")
    elseif cmd == "portals" or cmd == "mage" then
        S.TogglePortalWindow()
    elseif cmd == "level" then
        local name, level = string.match(rest or "", "^(%S+)%s+(%d+)$")
        if not name then
            return help()
        end
        S.testLevels[keyOf(name)] = tonumber(level)
        local c = S.ConjuredCustomer(name)
        if c then
            c.level, c.stepSet = nil, false
            updateConjuredLevel(c)
            S.RefreshPortalWindow()
        end
        print(S.TAG .. "Test: " .. name .. " is level " .. level .. (c and (": water and food for level " ..
            S.CONJURE_LEVELS[c.step] .. " (Rank " .. c.step .. ")") or "") .. ".")
    elseif cmd == "settings" then
        S.OpenSettingsPage()
    elseif cmd == "info" then
        S.PrintInfo()
    elseif cmd == "recipes" then
        local count = S.ReadOpenProfession()
        local learned, unlearned = S.RecipeCounts()
        local prof = S.OtherProfession()
        print(S.TAG .. (count and ("read " .. count .. " recipes. ") or "nothing read (open your " ..
            (prof and prof.name or "other profession") .. " window first). ") .. "Saved: " .. learned ..
            " learned, " .. unlearned .. " not learned.")
    else
        help()
    end
end
