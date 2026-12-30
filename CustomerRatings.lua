-- ===========================================================================
-- ProEnchanters: Customer Ratings and VIPs (15.2.8)
--
-- Rate a customer 1 to 5 stars (the pop up starts on 5) with a note: the "Rate" button on their work order, or "Rate Player" in the
-- right-click menu (Settings > General > Context Menu, on by default). Both open a Pro Enchanters pop up.
-- Every rating is kept (newest last), so a customer's history can be read back in the Data Center
-- ("< Customer Ratings >" view), where a rating can also be deleted.
--
-- Shift+click on the Rate button: VIP on or off. A VIP's Rate button says "VIP" in gold; otherwise the button is
-- coloured by the customer's average rating, red (1) to green (5) in half star steps.
--
-- Settings > Invites > Customer Ratings:
--   "Warn when a customer has a rating lower than:" (empty: off), with a sound and/or a line in chat
--   "Automatically PE Ignore players who I gave a 1 star rating"
--   "Notify when dealing with a VIP", with a sound and/or a line in chat
-- The warnings come when they whisper you, are invited, get a work order, or open a trade with you, at most once
-- per player every few minutes. The two sounds are picked in Settings > Sounds.
--
-- Saved account wide (all characters): ProEnchantersOptions.CustomerRatings[key] = {
--     name = "Bob Builder", vip = true, ratings = { { stars = 4, note = "...", time = 1767000000 }, ... } }
-- key = PEIgnoreKey(name): lower case, no realm.
-- ===========================================================================

local print = PEPrint or print

PE_RATING_TAG = "|cFF800080ProEnchanters|r: "
PE_RATING_ALERT_SECONDS = 300 -- the same warning about the same player at most once every 5 minutes
PE_RATING_STAR_TEXTURE = "Interface\\COMMON\\FavoritesIcon.blp"
PE_RATING_DEFAULT_WARN_SOUND = "Orc Me busy"
PE_RATING_DEFAULT_VIP_SOUND = "Orc Be happy to"
PE_RATING_VIP_COLOR = "|cffffd100"
PE_RATING_DEFAULT_STARS = 5 -- a new Rate pop up starts here

-- ---------------------------------------------------------------------------
-- Data
-- ---------------------------------------------------------------------------
local function ratingsTable()
    if type(ProEnchantersOptions) ~= "table" then
        return {}
    end
    if type(ProEnchantersOptions.CustomerRatings) ~= "table" then
        ProEnchantersOptions.CustomerRatings = {}
    end
    return ProEnchantersOptions.CustomerRatings
end

function PERatingKey(name)
    if type(name) ~= "string" then
        return ""
    end
    if PEIgnoreKey then
        return PEIgnoreKey(name)
    end
    return string.lower(strtrim((string.gsub(name, "%-.*", ""))))
end

-- "bob builder-Realm" -> "Bob Builder"
function PERatingDisplayName(name)
    name = strtrim((string.gsub(tostring(name or ""), "%-.*", "")))
    if CapFirstLetter then
        return CapFirstLetter(string.lower(name))
    end
    return name
end

-- The saved entry for a player (create: make one when there is none)
function PERatingEntry(name, create)
    local key = PERatingKey(name)
    if key == "" then
        return nil
    end
    local all = ratingsTable()
    local entry = all[key]
    if not entry and create then
        entry = { name = PERatingDisplayName(name), ratings = {} }
        all[key] = entry
    end
    if entry and type(entry.ratings) ~= "table" then
        entry.ratings = {}
    end
    return entry, key
end

-- average (nil when never rated), how many ratings, the newest note ("" when none)
function PERatingSummary(name)
    local entry = PERatingEntry(name)
    if not entry or #entry.ratings == 0 then
        return nil, 0, ""
    end
    local total = 0
    for _, r in ipairs(entry.ratings) do
        total = total + (tonumber(r.stars) or 0)
    end
    local newest = entry.ratings[#entry.ratings]
    return total / #entry.ratings, #entry.ratings, tostring(newest.note or "")
end

function PEIsVIP(name)
    local entry = PERatingEntry(name)
    return entry ~= nil and entry.vip == true
end

-- An entry with no ratings and no VIP is removed
local function dropIfEmpty(key)
    local all = ratingsTable()
    local entry = all[key]
    if entry and #entry.ratings == 0 and entry.vip ~= true then
        all[key] = nil
    end
end

function PESetVIP(name, on)
    local entry, key = PERatingEntry(name, on)
    if not entry then
        return false
    end
    entry.vip = on and true or nil
    dropIfEmpty(key)
    PERefreshRateButtons(name)
    return true
end

function PEToggleVIP(name)
    local on = not PEIsVIP(name)
    PESetVIP(name, on)
    print(PE_RATING_TAG .. PERatingDisplayName(name) .. (on and " is now a " .. PE_RATING_VIP_COLOR .. "VIP|r." or " is no longer a VIP."))
    return on
end

-- Saves a rating. 1 star with "Automatically PE Ignore" on: on the Ignored Players list too.
function PEAddRating(name, stars, note)
    stars = math.floor(tonumber(stars) or 0)
    if stars < 1 or stars > 5 then
        return false
    end
    local entry = PERatingEntry(name, true)
    if not entry then
        return false
    end
    entry.name = PERatingDisplayName(name)
    table.insert(entry.ratings, { stars = stars, note = strtrim(tostring(note or "")), time = time and time() or 0 })
    if stars == 1 and ProEnchantersOptions["RatingAutoIgnore"] == true and PEAddIgnoredPlayer then
        if PEAddIgnoredPlayer(entry.name) then
            print(PE_RATING_TAG .. entry.name .. " was rated 1 star and is now on your Ignored Players list.")
            local box = ProEnchantersIgnoredPlayersFrame and ProEnchantersIgnoredPlayersFrame.IgnoredPlayers
            if box and SetIgnoredPlayersEditBox then
                box:SetText(SetIgnoredPlayersEditBox())
            end
        end
    end
    PERefreshRateButtons(name)
    if PERefreshDataCenterIfShown then
        PERefreshDataCenterIfShown()
    end
    return true
end

-- Deletes one rating (index in the saved list)
function PEDeleteRating(name, index)
    local entry, key = PERatingEntry(name)
    if not entry or not entry.ratings[index] then
        return false
    end
    table.remove(entry.ratings, index)
    dropIfEmpty(key)
    PERefreshRateButtons(name)
    return true
end

-- Deletes every rating of a player (a VIP stays a VIP, with no ratings). Returns how many were deleted.
function PEClearRatings(name)
    local entry, key = PERatingEntry(name)
    if not entry then
        return 0
    end
    local count = #entry.ratings
    entry.ratings = {}
    dropIfEmpty(key)
    PERefreshRateButtons(name)
    return count
end

-- Everyone rated or VIP: { { key, name, avg, count, note, vip, newest }, ... }, newest rating first
function PERatingList()
    local out = {}
    for key, entry in pairs(ratingsTable()) do
        if type(entry) == "table" then
            local avg, count, note = PERatingSummary(entry.name or key)
            local newest = 0
            local ratings = type(entry.ratings) == "table" and entry.ratings or {}
            if ratings[#ratings] then
                newest = tonumber(ratings[#ratings].time) or 0
            end
            out[#out + 1] = { key = key, name = entry.name or key, avg = avg, count = count, note = note,
                vip = entry.vip == true, newest = newest }
        end
    end
    table.sort(out, function(a, b)
        if a.newest ~= b.newest then
            return a.newest > b.newest
        end
        return a.name < b.name
    end)
    return out
end

-- All the gold they traded you (the Gold Log, every character's work): copper
function PERatingGoldTraded(name)
    local key = PERatingKey(name)
    local total = 0
    for logName, amounts in pairs(ProEnchantersLog or {}) do
        if type(amounts) == "table" and PERatingKey(logName) == key then
            for _, amount in ipairs(amounts) do
                local n = tonumber(amount) or 0
                if n > 0 then
                    total = total + n
                end
            end
        end
    end
    return total
end

-- ---------------------------------------------------------------------------
-- Colours: red (1) to green (5) in half star steps, through yellow
-- ---------------------------------------------------------------------------
function PERatingColor(avg)
    if not avg then
        return 1, 1, 1
    end
    local step = math.floor((math.max(1, math.min(5, avg)) - 1) * 2 + 0.5) -- 0 .. 8
    local t = step / 8
    local r = math.min(1, 2 * (1 - t))
    local g = math.min(1, 2 * t)
    return r, g, 0
end

function PERatingColorCode(avg)
    local r, g, b = PERatingColor(avg)
    return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

-- "4.5" / "4" (one decimal, no trailing .0)
function PERatingText(avg)
    if not avg then
        return "-"
    end
    local text = string.format("%.1f", avg)
    return (string.gsub(text, "%.0$", ""))
end

-- ---------------------------------------------------------------------------
-- The Rate button on a work order
-- ---------------------------------------------------------------------------
local rateButtons = {} -- button -> customer key, for refreshing

-- The colour is in the text itself (|cff...), so it stays when the button is hovered
function PEStyleRateButton(button)
    local name = button.peCustomer
    if PEIsVIP(name) then
        button:SetText(PE_RATING_VIP_COLOR .. "VIP|r")
    else
        local avg = PERatingSummary(name)
        button:SetText(avg and (PERatingColorCode(avg) .. "Rate|r") or "Rate")
    end
    local fs = button:GetFontString()
    local width = fs and fs.GetStringWidth and tonumber(fs:GetStringWidth())
    button:SetWidth(math.max(36, (width or 28) + 10))
    local frame = button:GetParent()
    if frame and frame.peFitTitle then
        frame.peFitTitle() -- "Rate" and "VIP" are not as wide: the title can use the room
    end
end

function PERefreshRateButtons(name)
    local key = name and PERatingKey(name)
    for button, buttonKey in pairs(rateButtons) do
        if not key or buttonKey == key then
            PEStyleRateButton(button)
        end
    end
end

function PERateButtonTooltip(button)
    local name = button.peCustomer
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine("|cFF800080ProEnchanters|r")
    GameTooltip:AddLine(" ")
    if PEIsVIP(name) then
        GameTooltip:AddLine(PE_RATING_VIP_COLOR .. "VIP|r")
    end
    local avg, count, note = PERatingSummary(name)
    if avg then
        GameTooltip:AddDoubleLine("Rating:", PERatingColorCode(avg) .. PERatingText(avg) .. "|r", 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine("Times rated:", tostring(count), 1, 0.82, 0, 1, 1, 1)
        if note ~= "" then
            GameTooltip:AddLine("Last note:", 1, 0.82, 0)
            GameTooltip:AddLine(note, 1, 1, 1, true)
        end
    else
        GameTooltip:AddLine("Not rated yet", 0.6, 0.6, 0.6)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cFFFFFFFFLeft-click|r")
    GameTooltip:AddLine("|cFFFFFF00Rate this customer|r")
    GameTooltip:AddLine("|cFFFFFFFFLeft-click+Shift|r")
    GameTooltip:AddLine("|cFFFFFF00" .. (PEIsVIP(name) and "Remove VIP" or "Make VIP") .. "|r")
    GameTooltip:Show()
end

-- Made by CreateCusWorkOrder, left of the work order's Minimize button
function PECreateRateButton(frame, minButton, customerName, fontFile, fontSize)
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(36, 25)
    -- just left of the Min button's text (a translated Min can be wider than its button)
    button:SetPoint("RIGHT", minButton:GetFontString() or minButton, "LEFT", -6, 0)
    button:SetText("Rate")
    local fs = button:GetFontString()
    if fs and fontFile then
        fs:SetFont(fontFile, fontSize or 12, "")
    end
    -- like the work order's other buttons (Min, Req Mats, X)
    button:SetNormalFontObject("GameFontHighlight")
    button:SetHighlightFontObject("GameFontNormal")
    button.peCustomer = customerName
    rateButtons[button] = PERatingKey(customerName)
    button:SetScript("OnEnter", function(self)
        if ProEnchantersOptions["EnableTooltips"] == true then
            PERateButtonTooltip(self)
        end
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function(self)
        if IsShiftKeyDown() then
            PEToggleVIP(self.peCustomer)
        else
            PEOpenRatePopup(self.peCustomer)
        end
        if GameTooltip:IsOwned(self) then
            PERateButtonTooltip(self)
        end
    end)
    PEStyleRateButton(button)
    return button
end

-- ---------------------------------------------------------------------------
-- The Rate pop up (one of the Pro Enchanters pop ups, like Custom Request)
-- ---------------------------------------------------------------------------
function PEOpenRatePopup(name)
    if type(name) ~= "string" or strtrim(name) == "" or not PEAddToPopUpQueue then
        return
    end
    local display = PERatingDisplayName(name)
    local index, existing = PEAddToPopUpQueue("rate", display)
    if index == "duplicate" then
        index = existing
    end
    PEPopUpLoad(true, index)
end

-- the stars lit up to n (0: none): bright yellow, the rest greyed out
local function paintStars(stars, n)
    for i, star in ipairs(stars) do
        local lit = i <= n
        if star.icon.SetDesaturated then
            star.icon:SetDesaturated(not lit)
        end
        if lit then
            star.icon:SetVertexColor(1, 0.95, 0.25, 1)
            star.icon:SetBlendMode("ADD")
        else
            star.icon:SetVertexColor(0.45, 0.45, 0.45, 0.7)
            star.icon:SetBlendMode("BLEND")
        end
    end
end

-- The pop up's own frames, made the first time a Rate pop up is shown
function PEEnsureRatePopupFrames()
    local popup = ProEnchantersPopupFrame
    if not popup or popup.rate then
        return popup and popup.rate
    end
    local font = _G.ProEnchantersUIFont or GameFontHighlight
    local fontFile, fontSize = font:GetFont()
    local rate = { frames = {}, value = 0 }
    popup.rate = rate

    local title = popup:CreateFontString(nil, "OVERLAY")
    title:SetFontObject("GameFontHighlight")
    if fontFile then title:SetFont(fontFile, (fontSize or 12) + 2, "") end
    title:SetPoint("TOP", popup, "TOP", 0, -35)
    rate.title = title

    -- plain text in one colour, so the language packs can translate it
    local summary = popup:CreateFontString(nil, "OVERLAY")
    summary:SetFontObject(font)
    summary:SetPoint("TOP", title, "BOTTOM", 0, -4)
    summary:SetTextColor(0.62, 0.62, 0.62)
    rate.summary = summary
    local vipText = popup:CreateFontString(nil, "OVERLAY")
    vipText:SetFontObject(font)
    vipText:SetPoint("LEFT", summary, "RIGHT", 8, 0)
    vipText:SetTextColor(1, 0.82, 0)
    vipText:SetText("VIP")
    rate.vipText = vipText

    local holder = CreateFrame("Frame", nil, popup)
    holder:SetSize(5 * 34, 32)
    holder:SetPoint("TOP", summary, "BOTTOM", 0, -6)
    rate.stars = {}
    for i = 1, 5 do
        local star = CreateFrame("Button", nil, holder)
        star:SetSize(30, 30)
        star:SetPoint("LEFT", holder, "LEFT", (i - 1) * 34 + 2, 0)
        local icon = star:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(star)
        icon:SetTexture(PE_RATING_STAR_TEXTURE)
        star.icon = icon
        star:SetScript("OnClick", function()
            rate.value = i
            paintStars(rate.stars, i)
            rate.valueText:SetTextColor(1, 1, 1)
            rate.valueText:SetText(i .. (i == 1 and " star" or " stars"))
        end)
        star:SetScript("OnEnter", function() paintStars(rate.stars, i) end)       -- a preview while hovering
        star:SetScript("OnLeave", function() paintStars(rate.stars, rate.value) end)
        rate.stars[i] = star
    end
    rate.holder = holder

    local valueText = popup:CreateFontString(nil, "OVERLAY")
    valueText:SetFontObject(font)
    valueText:SetPoint("LEFT", holder, "RIGHT", 8, 0)
    rate.valueText = valueText

    local notesHeader = popup:CreateFontString(nil, "OVERLAY")
    notesHeader:SetFontObject(font)
    notesHeader:SetText("Notes:")
    rate.notesHeader = notesHeader

    local notes = CreateFrame("EditBox", nil, popup)
    notes:SetSize(480, 20)
    notes:SetPoint("TOP", holder, "BOTTOM", 25, -10)
    notes:SetAutoFocus(false)
    notes:SetMaxLetters(200)
    notes:SetFontObject("GameFontHighlight")
    if fontFile then notes:SetFont(fontFile, fontSize or 12, "") end
    notes:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    notes:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    rate.notes = notes
    notesHeader:SetPoint("RIGHT", notes, "LEFT", -8, 0)

    local notesBg = popup:CreateTexture(nil, "OVERLAY")
    notesBg:SetColorTexture(0, 0, 0, 0.5)
    notesBg:SetPoint("TOPLEFT", notes, "TOPLEFT", -2, 2)
    notesBg:SetPoint("BOTTOMRIGHT", notes, "BOTTOMRIGHT", 2, -2)

    rate.frames = { title, summary, vipText, holder, valueText, notesHeader, notes, notesBg }
    popup.HideRateFrames = function(show)
        for _, f in ipairs(rate.frames) do
            f:SetShown(show == "Show")
        end
    end
    popup.HideRateFrames()
    return rate
end

-- Fills the pop up for its player (PEChangePopUpBody)
function PEShowRatePopupBody(index)
    local rate = PEEnsureRatePopupFrames()
    local entry = ProEnchantersPopupLog and ProEnchantersPopupLog[index]
    if not rate or not entry then
        return
    end
    local name = entry.name
    -- 15.2.8: a new Rate pop up starts on 5 stars (Save for a good rating, click a star to give fewer)
    if rate.forIndexName ~= name then
        rate.forIndexName = name
        rate.value = PE_RATING_DEFAULT_STARS
        rate.notes:SetText("")
    end
    rate.title:SetText("Rate " .. PERatingDisplayName(name))
    local avg, count = PERatingSummary(name)
    if avg then
        rate.summary:SetText("Now: " .. PERatingText(avg) .. " from " .. count .. (count == 1 and " rating" or " ratings"))
    else
        rate.summary:SetText("Not rated yet")
    end
    paintStars(rate.stars, rate.value)
    if rate.value > 0 then
        rate.valueText:SetTextColor(1, 1, 1)
        rate.valueText:SetText(rate.value .. (rate.value == 1 and " star" or " stars"))
    else
        rate.valueText:SetTextColor(0.62, 0.62, 0.62)
        rate.valueText:SetText("Click a star")
    end
    ProEnchantersPopupFrame.HideRateFrames("Show")
    rate.vipText:SetShown(PEIsVIP(name))
end

-- Save (1) or Cancel (3)
function PERatePopupButton(index, button)
    local entry = ProEnchantersPopupLog[index]
    local rate = ProEnchantersPopupFrame and ProEnchantersPopupFrame.rate
    if not entry or not rate then
        return
    end
    if button == 1 then
        if rate.value < 1 then
            print(PE_RATING_TAG .. "click a star first (1 to 5).")
            return
        end
        local note = rate.notes:GetText() or ""
        PEAddRating(entry.name, rate.value, note)
        local avg, count = PERatingSummary(entry.name)
        print(PE_RATING_TAG .. "rated " .. PERatingDisplayName(entry.name) .. " " .. rate.value ..
            (rate.value == 1 and " star" or " stars") .. " (now " .. PERatingText(avg) .. " from " .. count ..
            (count == 1 and " rating)." or " ratings)."))
    end
    rate.forIndexName = nil
    rate.value = 0
    rate.notes:SetText("")
    rate.notes:ClearFocus()
    PERemoveFromPopUpQueue(index)
end

-- ---------------------------------------------------------------------------
-- Warnings: a low rating, a VIP
-- ---------------------------------------------------------------------------
local lastAlert = {} -- "low:key" / "vip:key" -> GetTime()

local function alertDue(kind, key)
    local now = GetTime and GetTime() or 0
    local id = kind .. ":" .. key
    local last = lastAlert[id]
    if last and now - last < PE_RATING_ALERT_SECONDS then
        return false
    end
    lastAlert[id] = now
    return true
end

-- The warning threshold as a number (nil: off)
function PERatingWarnBelow()
    local value = tonumber(ProEnchantersOptions and ProEnchantersOptions["RatingWarnBelow"])
    if value and value > 0 then
        return value
    end
    return nil
end

-- why: "whisper", "invite", "workorder", "trade"
function PECheckCustomerAlerts(name, why)
    if type(name) ~= "string" or name == "" or (issecretvalue and issecretvalue(name)) or type(ProEnchantersOptions) ~= "table" then
        return
    end
    local key = PERatingKey(name)
    if key == "" then
        return
    end
    local me = UnitName and UnitName("player")
    if me and PERatingKey(me) == key then
        return
    end
    local options = ProEnchantersOptions
    local shown = PERatingDisplayName(name)
    -- low rating
    local below = PERatingWarnBelow()
    local avg, count, note = PERatingSummary(name)
    if below and avg and avg < below and alertDue("low", key) then
        if options["RatingWarnText"] ~= false then
            local line = PE_RATING_TAG .. "|cffff4040Warning:|r " .. shown .. " has a rating of " .. PERatingColorCode(avg) ..
                PERatingText(avg) .. "|r (" .. count .. (count == 1 and " rating" or " ratings") .. "), below your " ..
                PERatingText(below) .. "."
            if note ~= "" then
                line = line .. " Last note: " .. note
            end
            print(line)
        end
        if options["RatingWarnSound"] == true and PESound then
            PESound(options["RatingWarnSoundName"] or PE_RATING_DEFAULT_WARN_SOUND)
        end
    end
    -- VIP
    if options["VIPNotify"] == true and PEIsVIP(name) and alertDue("vip", key) then
        if options["VIPNotifyText"] ~= false then
            print(PE_RATING_TAG .. PE_RATING_VIP_COLOR .. "VIP:|r " .. shown .. " is one of your VIPs.")
        end
        if options["VIPNotifySound"] == true and PESound then
            PESound(options["VIPSoundName"] or PE_RATING_DEFAULT_VIP_SOUND)
        end
    end
end

-- for tests: forget when each warning was last given
function PEResetRatingAlerts()
    lastAlert = {}
end

local alertFrame = CreateFrame("Frame")
PERatingAlertFrame = alertFrame
alertFrame:RegisterEvent("CHAT_MSG_WHISPER")
alertFrame:RegisterEvent("TRADE_SHOW")
alertFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_WHISPER" then
        local _, author = ...
        if type(author) == "string" then
            PECheckCustomerAlerts(author, "whisper")
        end
    elseif event == "TRADE_SHOW" then
        local target = PEGetUnitName and PEGetUnitName("NPC")
        if type(target) == "string" then
            PECheckCustomerAlerts(target, "trade")
        end
    end
end)

if hooksecurefunc then
    if type(InviteUnitPEAddon) == "function" then
        hooksecurefunc("InviteUnitPEAddon", function(name)
            PECheckCustomerAlerts(name, "invite")
        end)
    end
    if type(CreateCusWorkOrder) == "function" then
        hooksecurefunc("CreateCusWorkOrder", function(name)
            PECheckCustomerAlerts(name, "workorder")
        end)
    end
end

-- ---------------------------------------------------------------------------
-- Settings > Invites > Customer Ratings
-- ---------------------------------------------------------------------------
function PECreateCustomerRatingSettings(parent)
    local font = _G.ProEnchantersUIFont or GameFontHighlight
    local rows = {}
    local function check(option, text, default, tip)
        local header = parent:CreateFontString(nil, "OVERLAY")
        header:SetFontObject(font)
        header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        header:SetText(text)
        local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
        cb:SetPoint("LEFT", header, "RIGHT", 10, 0)
        cb:SetSize(24, 24)
        cb:SetHitRectInsets(0, 0, 0, 0)
        local function on()
            local v = ProEnchantersOptions[option]
            if v == nil then
                return default == true
            end
            return v == true
        end
        cb:SetChecked(on())
        cb:SetScript("OnClick", function(self)
            ProEnchantersOptions[option] = self:GetChecked() and true or false
        end)
        cb:SetScript("OnShow", function(self) self:SetChecked(on()) end)
        if tip then
            cb:SetScript("OnEnter", function(self)
                if ProEnchantersOptions["EnableTooltips"] == true then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(tip, 1, 1, 1, true)
                    GameTooltip:Show()
                end
            end)
            cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        header.checkbox = cb
        return header
    end

    -- the threshold: a number from 1 to 5 (decimals work), empty for off
    local warn = parent:CreateFontString(nil, "OVERLAY")
    warn:SetFontObject(font)
    warn:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    warn:SetText("Warn when a customer has a rating lower than:")
    local box = CreateFrame("EditBox", "ProEnchantersRatingWarnEditBox", parent, "InputBoxTemplate")
    box:SetSize(40, 20)
    box:SetPoint("LEFT", warn, "RIGHT", 10, 0)
    box:SetAutoFocus(false)
    box:SetMaxLetters(4)
    box:SetText(PERatingText(PERatingWarnBelow()) == "-" and "" or PERatingText(PERatingWarnBelow()))
    local function save(self)
        local text = strtrim(self:GetText() or "")
        local value = tonumber(text)
        if value then
            value = math.max(1, math.min(5, value))
            ProEnchantersOptions["RatingWarnBelow"] = value
        else
            ProEnchantersOptions["RatingWarnBelow"] = nil
        end
    end
    box:SetScript("OnTextChanged", function(self, user) if user then save(self) end end)
    box:SetScript("OnEnterPressed", function(self) save(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", function(self)
        save(self)
        local v = PERatingWarnBelow()
        self:SetText(v and PERatingText(v) or "")
    end)
    box:SetScript("OnShow", function(self)
        local v = PERatingWarnBelow()
        self:SetText(v and PERatingText(v) or "")
    end)
    box:SetScript("OnEnter", function(self)
        if ProEnchantersOptions["EnableTooltips"] == true then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("A number from 1 to 5, like 4 or 4.5. Empty: no warnings.", 1, 1, 1, true)
            GameTooltip:AddLine("You are warned when a customer rated lower than this whispers you, is invited, gets a work order or opens a trade with you (once every few minutes per player).", 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)
    warn.box = box
    rows.warn = warn

    rows.warnText = check("RatingWarnText", "Low rating warning: a line in chat", true)
    rows.warnSound = check("RatingWarnSound", "Low rating warning: play a sound (pick it in Settings > Sounds)", false)
    rows.autoIgnore = check("RatingAutoIgnore", "Automatically PE Ignore players who I gave a 1 star rating", false,
        "A 1 star rating puts the player on Pro Enchanters' Ignored Players list (Settings > Invites > Ignored Players).")
    rows.vip = check("VIPNotify", "Notify when dealing with a VIP", false,
        "Shift+click a work order's Rate button to make its customer a VIP (again to undo). You are told when a VIP whispers you, is invited, gets a work order or opens a trade with you.")
    rows.vipText = check("VIPNotifyText", "VIP notice: a line in chat", true)
    rows.vipSound = check("VIPNotifySound", "VIP notice: play a sound (pick it in Settings > Sounds)", false)
    return rows
end

-- ---------------------------------------------------------------------------
-- Settings > Sounds: Low Rating Warning Sound and VIP Sound, a second row under the first three
-- ---------------------------------------------------------------------------
-- Each new dropdown goes right under the one above it (same column), its name centred over it the way the
-- first row's names sit over theirs (dxAbove: how far the dropdown above sits left of its name)
function PEAddCustomerRatingSounds(soundsFrame, createDropdown, aboveFirst, aboveSecond, allSounds, dxFirst, dxSecond)
    local font = _G.ProEnchantersUIFont or GameFontHighlight
    local function add(above, dxAbove, text, option, default)
        local value = ProEnchantersOptions[option] or default
        local dd = createDropdown({
            name = string.lower(option),
            parent = soundsFrame,
            title = value,
            items = allSounds,
            defaultVal = value,
            changeFunc = function(_, choice)
                ProEnchantersOptions[option] = choice
                if PESound then PESound(choice) end
            end,
        })
        dd:SetPoint("TOP", above, "BOTTOM", 0, -30)
        local header = soundsFrame:CreateFontString(nil, "OVERLAY")
        header:SetFontObject(font)
        header:SetPoint("BOTTOM", dd, "TOP", -(dxAbove or 0), 5)
        header:SetText(text)
        return header, dd
    end
    local h1 = add(aboveFirst, dxFirst, "Low Rating Warning Sound", "RatingWarnSoundName", PE_RATING_DEFAULT_WARN_SOUND)
    local h2 = add(aboveSecond, dxSecond, "VIP Sound", "VIPSoundName", PE_RATING_DEFAULT_VIP_SOUND)
    return h1, h2
end

-- ---------------------------------------------------------------------------
-- /perate <name>: the Rate pop up for anyone; /pevip <name>: VIP on or off
-- ---------------------------------------------------------------------------
SLASH_PERATE1 = "/perate"
SlashCmdList["PERATE"] = function(msg)
    local name = strtrim(msg or "")
    if name == "" then
        name = ProEnchantersCustomerNameEditBox and strtrim(ProEnchantersCustomerNameEditBox:GetText() or "") or ""
    end
    if name == "" then
        print(PE_RATING_TAG .. "/perate <player name> (or with a customer in the Customer box)")
        return
    end
    PEOpenRatePopup(name)
end

SLASH_PEVIP1 = "/pevip"
SlashCmdList["PEVIP"] = function(msg)
    local name = strtrim(msg or "")
    if name == "" then
        print(PE_RATING_TAG .. "/pevip <player name>: VIP on or off")
        return
    end
    PEToggleVIP(name)
end
