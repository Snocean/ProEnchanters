-- ProEnchanters 15.2.3: Bot Counter (Settings > Bot Counter, /pebots)
-- Counts the players who call you a bot in whispers, party and raid chat ("you're a bot", "stop botting",
-- "is this an auto reply?"). Every line is kept (account wide, ProEnchantersOptions.BotCounter) with the sender
-- and the message, newest first; right-click a line to remove it when it was not really about you.

PEBotCounter = PEBotCounter or {}
local B = PEBotCounter

local WIDTH, HEIGHT = 560, 600
local ROW_HEIGHT = 18
local MAX_LINES = 2000 -- the oldest go first past this, so the saved variables stay small
local DUPLICATE_SECONDS = 5 -- the same line from the same player (a whisper and party at once) counts once

-- ---------------------------------------------------------------------------
-- What counts as calling you a bot
-- ---------------------------------------------------------------------------
-- Whole words that are "bot" ("bot", "bots", "b0t", "botting", "botter", "spambot", "enchbot", "robot")
local BOT_WORDS = {
    bot = true, bots = true, botz = true, botting = true, boting = true, bottin = true, botin = true,
    botter = true, botters = true, boter = true, boters = true, botted = true, boted = true,
    botlike = true, botchanter = true, botchanters = true, robot = true, robots = true,
}
-- words ending in "bot" that are not about bots
local NOT_BOT_WORDS = {
    abbot = true, abbots = true, talbot = true, turbot = true, turbots = true, sabot = true, sabots = true,
    cabot = true, jabot = true, jabots = true,
}
-- Phrases (the message lowercased, apostrophes taken out and other punctuation turned into spaces).
-- YOU stands for each way of writing "you" below.
local YOU_FORMS = { "you", "u", "ya", "yu", "youre", "ur", "yall" }
local PHRASES = {
    -- auto replies
    "auto reply", "auto replies", "auto replying", "autoreply", "autoreplies", "auto response", "auto responses",
    "auto responder", "autoresponder", "auto respond", "auto responding", "automated", "auto message",
    "auto messages", "automessage", "auto msg", "automsg", "auto whisper", "auto whispers", "auto typed",
    "is this automatic", "this is automatic", "its automatic", "canned response", "prewritten", "pre written",
    -- macros and scripts
    "macroing", "macro spam", "macro spamming", "spam macro", "using a macro", "using macros",
    "scripting", "scripter", "scripters", "scripted", "using a script", "running a script", "using scripts",
    "using a program", "running a program", "third party program", "3rd party program",
    -- real person?
    "are YOU real", "are YOU a real", "YOU a real person", "real person", "real human",
    "real player", "actual person", "actual human", "actual player", "are YOU human", "YOU human",
    "is this a human", "is this a person", "is anyone actually", "is someone actually", "is there a person",
    "talking to a machine", "talking to a program", "talking to an ai", "talking to ai", "talking to an npc",
    "are YOU an ai", "YOU an ai", "is this an ai", "is this ai", "chat gpt", "chatgpt",
    "are YOU a program", "YOU a program", "is this a program", "are YOU an npc", "YOU an npc", "YOU are an npc",
    "like an npc", "afk enchanting", "afk enchanter", "afk enchanters",
}
local PHRASE_LIST -- built once: every phrase with each "you"

local function buildPhrases()
    if PHRASE_LIST then
        return PHRASE_LIST
    end
    PHRASE_LIST = {}
    local seen = {}
    for _, phrase in ipairs(PHRASES) do
        local forms = string.find(phrase, "YOU", 1, true) and YOU_FORMS or { false }
        for _, you in ipairs(forms) do
            local text = you and (string.gsub(phrase, "YOU", you)) or phrase
            if not seen[text] then
                seen[text] = true
                PHRASE_LIST[#PHRASE_LIST + 1] = " " .. text .. " "
            end
        end
    end
    return PHRASE_LIST
end

-- The message as the matcher reads it: links (item names), colour codes and raid icons out, lowercase
function B.Normalize(msg)
    local text = tostring(msg or "")
    text = string.gsub(text, "|H.-|h(.-)|h", " ") -- a link's name is not what they said
    text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
    text = string.gsub(text, "|r", "")
    text = string.gsub(text, "{.-}", " ") -- {skull}
    text = string.lower(text)
    text = string.gsub(text, "['`’]", "")
    text = string.gsub(text, "[^%w]+", " ")
    return " " .. text .. " "
end

local function isBotWord(word)
    word = string.gsub(word, "0", "o") -- b0t
    if NOT_BOT_WORDS[word] then
        return false
    end
    if BOT_WORDS[word] then
        return true
    end
    -- "spambot", "enchbot", "tradebot", "chatbot": three letters or more in front of "bot"
    local front = string.match(word, "^(%a+)bots?$")
    if front and #front >= 3 then
        return true
    end
    return false
end

-- Is this message calling you a bot? Returns true and what matched.
function B.Matches(msg)
    local text = B.Normalize(msg)
    for word in string.gmatch(text, "%w+") do
        if isBotWord(word) then
            return true, word
        end
    end
    for _, phrase in ipairs(buildPhrases()) do
        if string.find(text, phrase, 1, true) then
            return true, (string.gsub(phrase, "^ (.-) $", "%1"))
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- The saved lines
-- ---------------------------------------------------------------------------
function B.Data()
    if type(ProEnchantersOptions) ~= "table" then
        return { lines = {} }
    end
    local data = ProEnchantersOptions.BotCounter
    if type(data) ~= "table" then
        data = {}
        ProEnchantersOptions.BotCounter = data
    end
    if type(data.lines) ~= "table" then
        data.lines = {}
    end
    return data
end

-- The players (different names) in the list
function B.PlayerCount()
    local seen, count = {}, 0
    for _, line in ipairs(B.Data().lines) do
        local key = string.lower(tostring(line.name or ""))
        if not seen[key] then
            seen[key] = true
            count = count + 1
        end
    end
    return count
end

function B.Headline()
    local players = B.PlayerCount()
    if players == 1 then
        return "You've been called a Bot by 1 player who doesn't understand how addons work!"
    end
    return "You've been called a Bot by " .. players .. " players who don't understand how addons work!"
end

local function shortName(sender)
    sender = tostring(sender or "?")
    if Ambiguate then
        local ok, short = pcall(Ambiguate, sender, "short")
        if ok and type(short) == "string" and short ~= "" then
            return short
        end
    end
    return (string.gsub(sender, "%-.*", ""))
end

local function isMe(sender)
    local me = UnitName and UnitName("player")
    return me ~= nil and string.lower(shortName(sender)) == string.lower(tostring(me))
end

-- Adds a line when the message calls you a bot. channel: "whisper", "party", "raid" or "instance"
function B.Record(msg, sender, channel)
    if type(msg) ~= "string" or (IsSecret and IsSecret(msg)) or (IsSecret and IsSecret(sender)) then
        return false
    end
    if not sender or sender == "" or isMe(sender) then
        return false
    end
    if not B.Matches(msg) then
        return false
    end
    local data = B.Data()
    local name = shortName(sender)
    local now = time and time() or 0
    local last = data.lines[1]
    if last and last.msg == msg and string.lower(last.name or "") == string.lower(name)
        and math.abs(now - (last.time or 0)) <= DUPLICATE_SECONDS then
        return false
    end
    table.insert(data.lines, 1, { name = name, msg = msg, time = now, channel = channel })
    while #data.lines > MAX_LINES do
        table.remove(data.lines)
    end
    B.Refresh()
    return true
end

function B.Remove(index)
    local lines = B.Data().lines
    if lines[index] then
        table.remove(lines, index)
    end
    B.Refresh()
end

local EVENTS = {
    CHAT_MSG_WHISPER = "whisper",
    CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party",
    CHAT_MSG_RAID = "raid", CHAT_MSG_RAID_LEADER = "raid", CHAT_MSG_RAID_WARNING = "raid",
    CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance",
}

local watcher = CreateFrame("Frame")
for event in pairs(EVENTS) do
    pcall(watcher.RegisterEvent, watcher, event)
end
watcher:SetScript("OnEvent", function(self, event, msg, sender)
    local channel = EVENTS[event]
    if channel then
        pcall(B.Record, msg, sender, channel)
    end
end)
B.watcher = watcher

-- ---------------------------------------------------------------------------
-- The window: a page of the settings window, like the Data Center
-- ---------------------------------------------------------------------------
local function theme()
    local c = PEWindowColors and PEWindowColors() or {}
    return {
        border = c.border or { 2 / 255, 2 / 255, 2 / 255, 1 },
        background = c.background or { 49 / 255, 48 / 255, 77 / 255, 1 },
        topBar = c.topBar or { 22 / 255, 26 / 255, 48 / 255, 1 },
        bottomBar = c.bottomBar or { 22 / 255, 26 / 255, 48 / 255, 1 },
        panel = c.panel or { 22 / 255, 26 / 255, 48 / 255, 0.5 },
        scrollBg = c.scrollBg or { 37 / 255, 37 / 255, 60 / 255, 0.5 },
        font = c.font or _G.ProEnchantersUIFont or GameFontHighlight,
    }
end

local function barButton(frame, text, width)
    if PEWindowBarButton then
        return PEWindowBarButton(frame, text, width)
    end
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(width, 25)
    button:SetText(text)
    button:SetNormalFontObject("GameFontHighlight")
    button:SetHighlightFontObject("GameFontNormal")
    return button
end

-- The whole message on hover. The tooltip is placed like ANCHOR_RIGHT but not owned by the row, so the
-- language packs leave the player's own words alone (they translate the addon's tooltips).
local function rowTooltip(row)
    local line = row.line
    if not line then
        return
    end
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("BOTTOMLEFT", row, "TOPRIGHT", 0, 0)
    GameTooltip:AddLine(line.name or "?")
    GameTooltip:AddLine(line.msg or "", 1, 1, 1, true)
    if date and line.time and line.time > 0 then
        GameTooltip:AddLine(date("%Y-%m-%d %H:%M", line.time), 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

-- A cell for the player's name or words: a read-only EditBox, which the language packs never translate
-- (the Message Log does the same). The row under it takes the mouse.
local function textCell(row, font, x, width)
    local cell = CreateFrame("EditBox", nil, row)
    cell:SetAutoFocus(false)
    cell:SetMultiLine(false)
    cell:SetFontObject(font)
    cell:SetPoint("LEFT", row, "LEFT", x, 0)
    cell:SetSize(width, ROW_HEIGHT)
    cell:EnableMouse(false)
    if cell.EnableKeyboard then
        cell:EnableKeyboard(false)
    end
    cell:SetScript("OnEditFocusGained", function(self) self:ClearFocus() end)
    return cell
end

local function setCell(cell, text)
    cell:SetText(text)
    if cell.SetCursorPosition then
        cell:SetCursorPosition(0) -- a long message shows from its start
    end
end

local function getRow(frame, index)
    frame.rows = frame.rows or {}
    local row = frame.rows[index]
    if row then
        return row
    end
    local t = theme()
    row = CreateFrame("Button", nil, frame.child)
    row:SetSize(WIDTH - 45, ROW_HEIGHT)
    if index == 1 then
        row:SetPoint("TOPLEFT", frame.summary, "BOTTOMLEFT", -5, -12)
    else
        row:SetPoint("TOPLEFT", frame.rows[index - 1], "BOTTOMLEFT", 0, 0)
    end
    row:RegisterForClicks("RightButtonUp")
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(row)
    highlight:SetColorTexture(1, 1, 1, 0.12)
    row.nameText = textCell(row, t.font, 8, 120)
    row.nameText:SetTextColor(1, 0.82, 0)
    row.msgText = textCell(row, t.font, 135, WIDTH - 45 - 140)
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self.index then
            GameTooltip:Hide()
            B.Remove(self.index)
        end
    end)
    row:SetScript("OnEnter", rowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.rows[index] = row
    return row
end

function B.Refresh()
    local frame = B.frame
    if not frame or not frame:IsShown() then
        return
    end
    frame.summary:SetText(B.Headline())
    local lines = B.Data().lines
    for i, line in ipairs(lines) do
        local row = getRow(frame, i)
        row.index, row.line = i, line
        setCell(row.nameText, tostring(line.name or "?"))
        setCell(row.msgText, tostring(line.msg or ""))
        row:Show()
    end
    for i = #lines + 1, #(frame.rows or {}) do
        frame.rows[i]:Hide()
        frame.rows[i].index, frame.rows[i].line = nil, nil
    end
    local summaryHeight = tonumber(frame.summary:GetStringHeight()) or 14
    frame.child:SetHeight(math.max(frame.scrollFrame:GetHeight(), 10 + summaryHeight + 12 + #lines * ROW_HEIGHT + 10))
end

local function createFrame()
    local t = theme()
    local frame = CreateFrame("Frame", "ProEnchantersBotCounterFrame", UIParent, "BackdropTemplate")
    if PEScaleWindow then
        PEScaleWindow(frame) -- Settings > General > Window scale
    end
    frame:SetFrameStrata("FULLSCREEN")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("TOP", 0, -200)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(unpack(t.border))
    frame:Hide()

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetColorTexture(unpack(t.background))
    bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25)
    bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    local titleBg = frame:CreateTexture(nil, "BACKGROUND")
    titleBg:SetColorTexture(unpack(t.topBar))
    titleBg:SetSize(WIDTH, 25)
    titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

    local title = frame:CreateFontString(nil, "OVERLAY")
    title:SetFontObject(t.font)
    title:SetPoint("TOP", titleBg, "TOP", 0, -8)
    title:SetText("Pro Enchanters Bot Counter")
    frame.titleHeader = title

    local scrollFrame = CreateFrame("ScrollFrame", "ProEnchantersBotCounterScrollFrame", frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(WIDTH - 25, HEIGHT - 50)
    scrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)
    frame.scrollFrame = scrollFrame

    local scrollBg = frame:CreateTexture(nil, "ARTWORK")
    scrollBg:SetColorTexture(unpack(t.scrollBg))
    scrollBg:SetSize(20, HEIGHT - 50)
    scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)
    if PEWindowStyleScrollBar then
        PEWindowStyleScrollBar(scrollFrame)
    end

    local child = CreateFrame("Frame", nil, scrollFrame)
    child:SetSize(WIDTH - 25, HEIGHT - 50)
    scrollFrame:SetScrollChild(child)
    frame.child = child

    local summary = child:CreateFontString(nil, "OVERLAY")
    summary:SetFontObject(t.font)
    summary:SetPoint("TOPLEFT", child, "TOPLEFT", 10, -10)
    summary:SetWidth(WIDTH - 45)
    summary:SetJustifyH("CENTER")
    summary:SetWordWrap(true)
    frame.summary = summary

    local hint = frame:CreateFontString(nil, "OVERLAY")
    hint:SetFontObject(t.font)
    hint:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 7)
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetText("Right-click a line to remove it")
    frame.hint = hint

    local closeBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the border, so the border stays visible
    closeBg:SetColorTexture(unpack(t.bottomBar))
    closeBg:SetSize(WIDTH - 2, 24)
    closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)

    local closeButton = barButton(frame, "Close", 50)
    closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0)
    closeButton:SetScript("OnClick", function()
        local fromSettings = frame.peFromSettings
        frame:Hide()
        if fromSettings and ProEnchantersOptionsFrame then
            ProEnchantersOptionsFrame.peReturnFrom = frame
            ProEnchantersOptionsFrame:Show()
        end
    end)
    frame.closeButton = closeButton

    frame:SetScript("OnShow", function() B.Refresh() end)
    frame:SetScript("OnHide", function()
        frame.peLeft, frame.peTop = frame:GetLeft(), frame:GetTop() -- the settings window comes back here
    end)
    return frame
end

local function setMode(frame, fromSettings)
    frame.peFromSettings = fromSettings or nil
    frame.titleHeader:SetText(fromSettings and "Pro Enchanters Settings  >  Bot Counter" or "Pro Enchanters Bot Counter")
    frame.closeButton:SetText(fromSettings and "< Back to Settings" or "Close")
    frame.closeButton:SetWidth(fromSettings and 130 or 50)
end

function PEToggleBotCounter()
    B.frame = B.frame or createFrame()
    if B.frame:IsShown() then
        B.frame:Hide()
    else
        setMode(B.frame, false)
        B.frame:Show()
    end
end

-- Settings > Bot Counter: opens in the place of the settings window, like its other pages
function PEOpenBotCounterFromSettings()
    B.frame = B.frame or createFrame()
    local optionsFrame = ProEnchantersOptionsFrame
    setMode(B.frame, true)
    local left, top = optionsFrame and optionsFrame:GetLeft(), optionsFrame and optionsFrame:GetTop()
    if left and top then
        B.frame:ClearAllPoints()
        B.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    B.frame:Show()
    if optionsFrame then
        optionsFrame:Hide()
    end
end

SLASH_PEBOTS1 = "/pebots"
SlashCmdList["PEBOTS"] = function()
    PEToggleBotCounter()
end
