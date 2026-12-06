-- ============================================================================
-- ProEnchanters Data Center
--
--   /pedata      open / close the window
--
-- Built from the work order trade history logs (ProEnchantersTradeHistory), so every work order the
-- addon has ever logged counts, not just new ones. Nothing extra is recorded and nothing is saved:
-- the numbers are worked out each time the window opens or Refresh is pressed.
--
-- How the log is read, per customer:
--   * A work order ends at "---- End of Workorder# N ----" or "--Work order closed on session end--".
--     Lines after the last end line are the customer's open work order.
--   * "ENCH: <enchant> ON: <item>" (or the older "ENCH: <enchant>" line followed by "ON: <item>") is one
--     finished enchant. "ENCH:" followed by "On My:" is an enchant put on YOUR item and is not counted.
--   * A work order's gold is its profit: "IN: <gold>" adds, "OUT: <gold>" (gold you handed over) and
--     "EXPENSE: -<gold>" take off. "IN: 4x [item]" / "OUT: 4x [item]" lines are mats, not gold.
--     A work order can come out negative when you spent more than you were paid.
--   * Gold only goes to an enchant when the work order had ONE kind of enchant finished in it (one Crusader,
--     or three Crusaders sharing the gold). Work orders with different enchants (Crusader + a cheap bracer)
--     still count toward how often each enchant was done, but their gold is left out so it cannot skew
--     the averages. Gold from work orders with no finished enchant is left out too (the Gold Log has it).
--   * "Each" is the gold divided by the enchants that came from single-kind work orders.
-- Only the newest PE_DATA_MAX_ORDERS (2000) work orders with a finished enchant are read, newest by
-- work order number.
-- The list is most done first, ties by name.
-- ============================================================================

-- Text without colour codes ("|cffff00ff", "|cnIQ1:", "|r"); links are left alone
local function PEStripColors(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|cn[^:]*:", "")
    text = text:gsub("|r", "")
    return text
end

local function PEEscapePattern(text)
    return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- Patterns for one coin denomination, most specific first
local function PECoinPatterns(globalFormat, englishWord, iconName, shortLetter)
    local patterns = {}
    local localizedWord = type(globalFormat) == "string"
        and strtrim((globalFormat:gsub("%%d", ""))) or nil
    if localizedWord and localizedWord ~= "" then
        patterns[#patterns + 1] = "([%d,%.]+)%s*" .. PEEscapePattern(localizedWord)
    end
    patterns[#patterns + 1] = "([%d,%.]+)%s*" .. englishWord
    patterns[#patterns + 1] = "([%d,%.]+)%s*|T[^|]*" .. iconName
    return patterns, "([%d,%.]+)%s*" .. shortLetter .. "%f[%A]"
end

local PECoinDenominations
local function PEGetCoinDenominations()
    if not PECoinDenominations then
        PECoinDenominations = {}
        for _, d in ipairs({
            { GOLD_AMOUNT, "Gold", "UI%-GoldIcon", "g", 10000 },
            { SILVER_AMOUNT, "Silver", "UI%-SilverIcon", "s", 100 },
            { COPPER_AMOUNT, "Copper", "UI%-CopperIcon", "c", 1 },
        }) do
            local patterns, short = PECoinPatterns(d[1], d[2], d[3], d[4])
            PECoinDenominations[#PECoinDenominations + 1] = { patterns = patterns, short = short, value = d[5] }
        end
    end
    return PECoinDenominations
end

local function PEToNumber(text)
    return tonumber((text:gsub("[^%d]", ""))) or 0
end

-- Copper from coin text as GetCoinText writes it ("12 Gold, 3 Silver, 50 Copper"), localized or with
-- coin icons, or the short form "12g 3s 50c". nil when the text has no amount in it.
function PEParseCoinText(text)
    local total, found = 0, false
    local denominations = PEGetCoinDenominations()
    for _, d in ipairs(denominations) do
        for _, pattern in ipairs(d.patterns) do
            local amount = text:match(pattern)
            if amount then
                total = total + PEToNumber(amount) * d.value
                found = true
                break
            end
        end
    end
    if not found then
        for _, d in ipairs(denominations) do
            local amount = text:match(d.short)
            if amount then
                total = total + PEToNumber(amount) * d.value
                found = true
            end
        end
    end
    return found and total or nil
end

-- Enchant name as logged -> enchant key, from the English names and every translation
local PEEnchantNameToKey
local function PEGetEnchantNameToKey()
    if not PEEnchantNameToKey then
        PEEnchantNameToKey = {}
        for key, info in pairs(CombinedEnchants or {}) do
            if info.name then PEEnchantNameToKey[info.name] = key end
        end
        local translations = PEenchantingLocales and PEenchantingLocales["Enchants"]
        for key, names in pairs(translations or {}) do
            if CombinedEnchants and CombinedEnchants[key] then
                for _, name in pairs(names) do
                    if type(name) == "string" and not PEEnchantNameToKey[name] then
                        PEEnchantNameToKey[name] = key
                    end
                end
            end
        end
    end
    return PEEnchantNameToKey
end

local function PEStatsEnchantName(key)
    local localized = ProEnchantersTables and ProEnchantersTables.Locales and ProEnchantersTables.Locales[key]
    if type(localized) == "string" and localized ~= "" then
        return localized
    end
    local info = CombinedEnchants and CombinedEnchants[key]
    return info and info.name or tostring(key)
end

-- Only the newest work orders are read, so the window stays quick however long the history gets
-- and shows what is popular right now.
PE_DATA_MAX_ORDERS = 2000

local function PEIsWorkOrderEnd(line)
    return line:find("End of Workorder#", 1, true) or line:find("closed on session end", 1, true)
end

-- Reads lines first..last of a customer's log as one work order: { enchants = {name, ...}, gold = copper }
local function PEReadWorkOrder(lines, first, last)
    local order = { enchants = {}, gold = 0 }
    for i = first, last do
        local raw = lines[i]
        -- quick skip for chat, mats and notes: only ENCH / IN / OUT / EXPENSE lines matter
        if type(raw) == "string" and (raw:find("ENCH:", 1, true) or raw:find("IN:", 1, true)
                or raw:find("OUT:", 1, true) or raw:find("EXPENSE:", 1, true)) then
            local line = PEStripColors(raw)
            local enchant = line:match("^%s*ENCH:%s*(.-)%s+ON:%s")
            if enchant then
                order.enchants[#order.enchants + 1] = enchant
            else
                enchant = line:match("^%s*ENCH:%s*(.-)%s*$")
                if enchant and enchant ~= "" then
                    -- older two-line form: the next line says whose item it was
                    local nextLine = type(lines[i + 1]) == "string" and PEStripColors(lines[i + 1]) or ""
                    if not nextLine:match("^%s*On My:") then
                        order.enchants[#order.enchants + 1] = enchant
                    end
                else
                    -- gold lines: IN adds, OUT (gold you handed over) and EXPENSE take off
                    local kind, amountText = line:match("^%s*(%u+):%s*(.*)$")
                    local sign = (kind == "IN" and 1) or ((kind == "OUT" or kind == "EXPENSE") and -1) or nil
                    if sign and not amountText:find("|H", 1, true) and not amountText:match("^%d+x ") then
                        order.gold = order.gold + sign * (PEParseCoinText(amountText) or 0)
                    end
                end
            end
        end
    end
    return order
end

-- Every work order in the history, newest first, without reading them yet: { {lines, first, last}, ... }
-- Work orders are numbered in the order they were opened ("---- End of Workorder# 12 ----"), and the
-- numbers keep counting up between sessions, so the highest numbers are the newest.
--   * A customer's open work order (lines after their last end line) counts as newest.
--   * "--Work order# 12 closed on session end--" carries its number. Older session end lines have none,
--     so they are placed just after that customer's previous numbered work order.
local function PEListWorkOrders()
    local all = {}
    for customer, lines in pairs(ProEnchantersTradeHistory or {}) do
        if type(lines) == "table" then
            local start, previous = 1, 0
            local count = #lines
            for i = 1, count do
                local raw = lines[i]
                if type(raw) == "string" and PEIsWorkOrderEnd(raw) then
                    local number = tonumber(raw:match("Work ?[Oo]rder# ?(%d+)"))
                    if number then
                        previous = number
                    else
                        number = previous + 0.5
                    end
                    all[#all + 1] = { lines = lines, first = start, last = i, number = number, customer = customer }
                    start = i + 1
                end
            end
            if start <= count then
                all[#all + 1] = { lines = lines, first = start, last = count, number = math.huge, customer = customer }
            end
        end
    end
    table.sort(all, function(a, b)
        if a.number ~= b.number then return a.number > b.number end
        if a.customer ~= b.customer then return a.customer < b.customer end
        return a.first > b.first
    end)
    return all
end

-- Rows sorted most done first, then by name: { {key, name, count, priced, gold, orders}, ... }, plus totals.
--   orders = the work orders the enchant was done in: { {customer, number, times, gold, single}, ... }
-- Reads the newest work orders that had a finished enchant, up to PE_DATA_MAX_ORDERS of them.
--   count  = every time the enchant was finished
--   priced = finishes from work orders with only this enchant in them, whose gold is in `gold`
function PEDataCenterRows()
    local nameToKey = PEGetEnchantNameToKey()
    local byKey = {}
    local totalDone, orderCount, pricedGold = 0, 0, 0
    local maxOrders = tonumber(PE_DATA_MAX_ORDERS) or 2000
    for _, entry in ipairs(PEListWorkOrders()) do
        if orderCount >= maxOrders then
            break
        end
        local order = PEReadWorkOrder(entry.lines, entry.first, entry.last)
        local enchants = order.enchants
        if #enchants > 0 then
            orderCount = orderCount + 1
            local keys, kinds, firstKey = {}, 0, nil
            for i, enchantName in ipairs(enchants) do
                local key = nameToKey[enchantName] or ("name:" .. enchantName)
                keys[i] = key
                if key ~= firstKey and not keys[key] then
                    kinds = kinds + 1
                    keys[key] = true
                    firstKey = firstKey or key
                end
            end
            local singleKind = kinds == 1
            local share = singleKind and (order.gold / #enchants) or 0
            if singleKind then
                pricedGold = pricedGold + order.gold
            end
            local timesInOrder = {}
            for i, enchantName in ipairs(enchants) do
                local key = keys[i]
                local row = byKey[key]
                if not row then
                    row = {
                        key = key,
                        name = nameToKey[enchantName] and PEStatsEnchantName(key) or enchantName,
                        count = 0,
                        priced = 0,
                        gold = 0,
                        orders = {},
                    }
                    byKey[key] = row
                end
                -- the work orders behind this enchant, for the click-through list
                local detail = timesInOrder[key]
                if not detail then
                    detail = {
                        customer = entry.customer,
                        number = entry.number,
                        first = entry.first, -- where it is in ProEnchantersTradeHistory[customer]
                        last = entry.last,
                        times = 0,
                        gold = order.gold, -- the whole work order's profit
                        single = singleKind,
                    }
                    timesInOrder[key] = detail
                    row.orders[#row.orders + 1] = detail
                end
                detail.times = detail.times + 1
                row.count = row.count + 1
                totalDone = totalDone + 1
                if singleKind then
                    row.priced = row.priced + 1
                    row.gold = row.gold + share
                end
            end
        end
    end
    local rows = {}
    for _, row in pairs(byKey) do
        rows[#rows + 1] = row
    end
    table.sort(rows, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        if a.name ~= b.name then
            return a.name < b.name
        end
        return tostring(a.key) < tostring(b.key)
    end)
    return rows, {
        capped = orderCount >= maxOrders,
        orders = orderCount,
        enchants = totalDone,
        gold = pricedGold,
    }
end

-- Copper -> "12.34g" (silver as the hundredths, copper dropped)
local function PEDataGold(copper)
    copper = tonumber(copper) or 0
    local sign = copper < 0 and "-" or ""
    local hundredths = math.floor(math.abs(copper) / 100)
    return string.format("%s%d.%02dg", sign, math.floor(hundredths / 100), hundredths % 100)
end

-- ---------------------------------------------------------------------------
-- Window (same look as the Gold Log)
-- ---------------------------------------------------------------------------
local PEDataFrame
local PE_DATA_WIDTH = 560

-- The window colours and font live in locals inside ProEnchanters_Forever.lua, which this file cannot see,
-- so they are rebuilt here from the saved colour settings (same defaults and maths as the main file).
local BorderColorOpaque, SettingsWindowBackgroundOpaque, TopBarColorOpaque, MainWindowBackgroundTrans
local BottomBarColorOpaque, ButtonStandardAndThumb, ButtonPushed, ButtonDisabled, ButtonHighlight
local UIFontBasic

local function PELoadDataColors()
    local saved = (type(ProEnchantersOptions) == "table" and type(ProEnchantersOptions.Colors) == "table")
        and ProEnchantersOptions.Colors or {}
    local function rgb(name, default)
        local c = saved[name]
        if type(c) ~= "table" or type(c[1]) ~= "number" then c = default end
        return c[1], c[2], c[3]
    end
    local opacity = tonumber(saved.OpacityAmount) or 0.5

    local r1, g1, b1 = rgb("TopBarColor", { 22 / 255, 26 / 255, 48 / 255 })
    local r3, g3, b3 = rgb("MainWindowBackground", { 22 / 255, 26 / 255, 48 / 255 })
    local r4, g4, b4 = rgb("BottomBarColor", { 22 / 255, 26 / 255, 48 / 255 })
    local r7, g7, b7 = rgb("BorderColor", { 2 / 255, 2 / 255, 2 / 255 })
    local r9, g9, b9 = rgb("SettingsWindowBackground", { 49 / 255, 48 / 255, 77 / 255 })
    local r10, g10, b10 = rgb("ScrollBarColors", { 75 / 255, 75 / 255, 120 / 255 })
    local r10P, r10DH = r10 / 4, r10 / 2
    local g10P, g10DH = g10 / 4, g10 / 2
    local b10P, b10DH = b10 / 4, b10 / 2

    TopBarColorOpaque = { r1, g1, b1, 1 }
    MainWindowBackgroundTrans = { r3, g3, b3, opacity }
    BottomBarColorOpaque = { r4, g4, b4, 1 }
    BorderColorOpaque = { r7, g7, b7, 1 }
    SettingsWindowBackgroundOpaque = { r9, g9, b9, 1 }
    ButtonStandardAndThumb = { r10, g10, b10, 1 }
    ButtonPushed = { r10 + r10P, g10 + g10P, b10 + b10P, 1 }
    ButtonDisabled = { r10 - r10DH, g10 - g10DH, b10 - g10DH, 0.5 } -- same as the main file
    ButtonHighlight = { r10 + r10DH, g10 + g10DH, b10 + b10DH, 1 }

    -- the main file's font object is created with a global name, so it can be found here
    UIFontBasic = _G.ProEnchantersUIFont or GameFontHighlight
end

local function PEStyleScrollBar(scrollFrame)
    local ok = pcall(function()
        local scrollBar = scrollFrame.ScrollBar
        local thumb = scrollBar:GetThumbTexture()
        thumb:SetTexture(nil)
        thumb:SetColorTexture(unpack(ButtonStandardAndThumb))
        thumb:SetSize(18, 27)
        for _, button in ipairs({ scrollBar.ScrollUpButton, scrollBar.ScrollDownButton }) do
            button:GetNormalTexture():SetColorTexture(unpack(ButtonStandardAndThumb))
            button:GetPushedTexture():SetColorTexture(unpack(ButtonPushed))
            button:GetDisabledTexture():SetColorTexture(unpack(ButtonDisabled))
            button:GetHighlightTexture():SetColorTexture(unpack(ButtonHighlight))
            local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            text:SetText("-")
            text:SetPoint("CENTER", button, "CENTER", 0, 0)
        end
    end)
    return ok
end

-- The list is a column of clickable rows, each row a set of single-line cells.
-- Two layouts: the enchant list, and the work orders behind one enchant.
local PE_DATA_ROW_HEIGHT = 16
local PE_DATA_ROW_WIDTH = PE_DATA_WIDTH - 35
local PE_DATA_LAYOUTS = {
    enchants = {
        { key = "rank", justify = "RIGHT", x = 5, width = 30 },
        { key = "name", justify = "LEFT", x = 43, width = 285 },
        { key = "count", justify = "RIGHT", x = 330, width = 50 },
        { key = "gold", justify = "RIGHT", x = 385, width = 75 },
        { key = "each", justify = "RIGHT", x = 460, width = 65 },
    },
    orders = {
        { key = "rank", justify = "RIGHT", x = 5, width = 30 },
        { key = "customer", justify = "LEFT", x = 43, width = 140 },
        { key = "order", justify = "LEFT", x = 188, width = 105 },
        { key = "count", justify = "RIGHT", x = 295, width = 45 },
        { key = "gold", justify = "RIGHT", x = 345, width = 100 },
        { key = "each", justify = "RIGHT", x = 450, width = 75 },
    },
}
local PE_DATA_MAX_CELLS = 6

local function PEGetDataRow(frame, index)
    frame.rows = frame.rows or {}
    local row = frame.rows[index]
    if not row then
        row = CreateFrame("Button", nil, frame.child)
        row:SetSize(PE_DATA_ROW_WIDTH, PE_DATA_ROW_HEIGHT)
        if index == 1 then
            -- the first row sits under the summary, however many lines the summary wraps to
            row:SetPoint("TOPLEFT", frame.summary, "BOTTOMLEFT", -5, -12)
        else
            row:SetPoint("TOPLEFT", frame.rows[index - 1], "BOTTOMLEFT", 0, 0)
        end
        local highlight = row:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints(row)
        highlight:SetColorTexture(1, 1, 1, 0.12)
        row.cells = {}
        for c = 1, PE_DATA_MAX_CELLS do
            local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            text:SetJustifyV("MIDDLE")
            text:SetWordWrap(false)
            row.cells[c] = text
        end
        row:SetScript("OnClick", function(self)
            if self.onClick then self.onClick() end
        end)
        frame.rows[index] = row
    end
    return row
end

-- Puts one line of text into a row using a layout; onClick makes the row clickable
local function PEFillDataRow(row, layout, line, onClick)
    for c = 1, PE_DATA_MAX_CELLS do
        local cell, text = layout[c], row.cells[c]
        if cell then
            text:ClearAllPoints()
            text:SetPoint("LEFT", row, "LEFT", cell.x, 0)
            text:SetSize(cell.width, PE_DATA_ROW_HEIGHT)
            text:SetJustifyH(cell.justify)
            text:SetText(line[cell.key] or "")
            text:Show()
        else
            text:Hide()
        end
    end
    row.onClick = onClick
    row:EnableMouse(onClick ~= nil) -- also turns the hover highlight off for plain rows
    row:Show()
end

local function PEBarButton(frame, text, width)
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(width, 25)
    button:SetText(text)
    local fontString = button:GetFontString()
    local fontFile, fontSize = UIFontBasic:GetFont()
    if fontString and fontFile and fontFile ~= "" then
        fontString:SetFont(fontFile, fontSize or 12, "")
    end
    button:SetNormalFontObject("GameFontHighlight")
    button:SetHighlightFontObject("GameFontNormal")
    return button
end

local function PECreateDataFrame()
    PELoadDataColors()
    local frame = CreateFrame("Frame", "ProEnchantersDataFrame", UIParent, "BackdropTemplate")
    frame:SetFrameStrata("FULLSCREEN")
    frame:SetSize(PE_DATA_WIDTH, 600)
    frame:SetPoint("TOP", 0, -200)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(unpack(BorderColorOpaque))
    frame:Hide()

    local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
    bgTexture:SetColorTexture(unpack(SettingsWindowBackgroundOpaque))
    bgTexture:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25)
    bgTexture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    local titleBg = frame:CreateTexture(nil, "BACKGROUND")
    titleBg:SetColorTexture(unpack(TopBarColorOpaque))
    titleBg:SetSize(PE_DATA_WIDTH, 25)
    titleBg:SetPoint("TOP", frame, "TOP", 0, 0)

    local titleHeader = frame:CreateFontString(nil, "OVERLAY")
    titleHeader:SetFontObject(UIFontBasic)
    titleHeader:SetPoint("TOP", titleBg, "TOP", 0, -8)
    titleHeader:SetText("Pro Enchanters Data Center")

    local scrollFrame = CreateFrame("ScrollFrame", "ProEnchantersDataScrollFrame", frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(PE_DATA_WIDTH - 25, 550)
    scrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)
    frame.scrollFrame = scrollFrame

    local scrollBg = frame:CreateTexture(nil, "ARTWORK")
    scrollBg:SetColorTexture(unpack(ButtonDisabled))
    scrollBg:SetSize(20, 550)
    scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)
    PEStyleScrollBar(scrollFrame)

    local child = CreateFrame("Frame")
    child:SetSize(PE_DATA_WIDTH - 25, 550)
    scrollFrame:SetScrollChild(child)

    -- wraps onto more lines when it is long; the list starts under it
    local summary = child:CreateFontString(nil, "OVERLAY")
    summary:SetFontObject(UIFontBasic)
    summary:SetPoint("TOPLEFT", child, "TOPLEFT", 10, -10)
    summary:SetWidth(PE_DATA_ROW_WIDTH - 10)
    summary:SetJustifyH("CENTER")
    summary:SetWordWrap(true)
    summary:SetNonSpaceWrap(true)
    frame.summary = summary

    local listBg = child:CreateTexture(nil, "ARTWORK")
    listBg:SetColorTexture(unpack(MainWindowBackgroundTrans))
    frame.listBg = listBg

    frame.child = child

    local closeBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the window border, so the border stays visible
    closeBg:SetColorTexture(unpack(BottomBarColorOpaque))
    closeBg:SetSize(PE_DATA_WIDTH - 2, 24)
    closeBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)

    local closeButton = PEBarButton(frame, "Close", 50)
    closeButton:SetPoint("BOTTOMLEFT", closeBg, "BOTTOMLEFT", 10, 0)
    closeButton:SetScript("OnClick", function() frame:Hide() end)

    local backButton = PEBarButton(frame, "Back", 50)
    backButton:SetPoint("LEFT", closeButton, "RIGHT", 10, 0)
    backButton:SetScript("OnClick", function()
        if frame.confirm then frame.confirm:Hide() end
        frame.detailKey = nil
        PEUpdateDataCenter()
    end)
    backButton:Hide()
    frame.backButton = backButton

    local refreshButton = PEBarButton(frame, "Refresh", 60)
    refreshButton:SetPoint("BOTTOMRIGHT", closeBg, "BOTTOMRIGHT", -10, 0)
    refreshButton:SetScript("OnClick", function() PEUpdateDataCenter() end)

    frame:SetScript("OnShow", function() PEUpdateDataCenter() end)
    frame:SetScript("OnHide", function() if frame.confirm then frame.confirm:Hide() end end)
    return frame
end

local function PEDataCustomerName(customer)
    customer = tostring(customer or "?")
    if strtrim(customer) == "" then
        return "(no name)" -- trade lines logged without a trade partner's name
    end
    return customer:sub(1, 1):upper() .. customer:sub(2)
end

local function PEDataOrderLabel(number)
    if number == math.huge then
        return "Open"
    elseif number and number == math.floor(number) then
        return "Work order #" .. number
    end
    return "No number" -- an old "closed on session end" line
end

-- The enchant list
local function PEDataEnchantLines(frame, rows, totals)
    local gold, close = YELLOW or "", ColorClose or ""
    local scope = totals.capped and string.format("Newest %d work orders: ", totals.orders) or ""
    frame.summary:SetText(string.format(
        "%s%d enchants done over %d work orders, %s%s%s profit from single-enchant work orders.\nClick an enchant to see the work orders behind it.",
        scope, totals.enchants, totals.orders, gold, PEDataGold(totals.gold), close))

    local lines = { { line = { rank = "#", name = "Enchant", count = "Times", gold = "Gold", each = "Each" } } }
    for i, row in ipairs(rows) do
        local key = row.key
        lines[#lines + 1] = {
            line = {
                rank = tostring(i),
                name = row.name,
                count = tostring(row.count),
                gold = gold .. PEDataGold(row.gold) .. close,
                each = row.priced > 0 and PEDataGold(row.gold / row.priced) or "-",
            },
            onClick = function()
                frame.detailKey = key
                PEUpdateDataCenter()
            end,
        }
    end
    if #rows == 0 then
        lines[#lines + 1] = { line = { name = "No finished enchants recorded yet." } }
    end
    return lines, PE_DATA_LAYOUTS.enchants
end

-- The work orders behind one enchant: single-enchant work orders first, most gold each first
-- (so outliers sit at the top and bottom of that part), then mixed work orders whose gold is not counted.
local function PEDataOrderLines(frame, row)
    local gold, close, grey = YELLOW or "", ColorClose or "", "|cff9d9d9d"
    local orders = {}
    for _, order in ipairs(row.orders) do
        orders[#orders + 1] = order
    end
    table.sort(orders, function(a, b)
        if a.single ~= b.single then return a.single end
        local eachA, eachB = a.gold / a.times, b.gold / b.times
        if eachA ~= eachB then return eachA > eachB end
        return (a.number or 0) > (b.number or 0)
    end)

    local mixed = #orders - (function()
        local n = 0
        for _, order in ipairs(orders) do if order.single then n = n + 1 end end
        return n
    end)()
    frame.summary:SetText(string.format(
        "%s: done %d times in %d work orders, %s%s%s from single-enchant work orders (%s each).%s",
        row.name, row.count, #orders, gold, PEDataGold(row.gold), close,
        row.priced > 0 and PEDataGold(row.gold / row.priced) or "-",
        (mixed > 0 and string.format("\n%d work order%s had other enchants too; %s gold is greyed out and not counted.",
            mixed, mixed == 1 and "" or "s", mixed == 1 and "its" or "their") or "") ..
        "\nClick a work order to delete it from the trade history."))

    local lines = { { line = { rank = "#", customer = "Customer", order = "Work order", count = "Times", gold = "Gold", each = "Each" } } }
    for i, order in ipairs(orders) do
        local line = {
            rank = tostring(i),
            customer = PEDataCustomerName(order.customer),
            order = PEDataOrderLabel(order.number),
            count = tostring(order.times),
        }
        if order.single then
            line.gold = gold .. PEDataGold(order.gold) .. close
            line.each = PEDataGold(order.gold / order.times)
        else
            line.gold = grey .. PEDataGold(order.gold) .. close
            line.each = grey .. "mixed" .. close
        end
        lines[#lines + 1] = {
            line = line,
            onClick = function() PEDataAskDelete(frame, order) end,
        }
    end
    return lines, PE_DATA_LAYOUTS.orders
end

-- ---------------------------------------------------------------------------
-- Deleting a work order from the trade history (click a row in an enchant's work order list)
-- ---------------------------------------------------------------------------
-- "work order #12", "the open work order", "an unnumbered work order"
local function PEDataOrderPhrase(number)
    if number == math.huge then
        return "the open work order"
    elseif number and number == math.floor(number) then
        return "work order #" .. number
    end
    return "an unnumbered work order"
end

-- The work order as it is in the history right now (new lines may have been added since the list was drawn)
local function PEDataFindOrder(order)
    for _, entry in ipairs(PEListWorkOrders()) do
        if entry.customer == order.customer and entry.first == order.first then
            return entry
        end
    end
end

local function PEDataDeleteOrder(order)
    local entry = PEDataFindOrder(order)
    local lines = entry and ProEnchantersTradeHistory[entry.customer]
    if not lines then
        print("|cFF800080ProEnchanters|r: that work order is no longer in the trade history.")
        return
    end
    for i = entry.last, entry.first, -1 do
        table.remove(lines, i)
    end
    -- A customer with nothing left in the history is removed, unless they have a work order open in the
    -- main window (that work order still needs its history table)
    local openOrder = PEFindOpenWorkOrder and PEFindOpenWorkOrder(entry.customer)
    if #lines == 0 and not openOrder then
        ProEnchantersTradeHistory[entry.customer] = nil
    elseif openOrder and UpdateTradeHistory then
        UpdateTradeHistory(entry.customer)
    end
    print("|cFF800080ProEnchanters|r: deleted " .. PEDataOrderPhrase(order.number) .. " for " ..
        PEDataCustomerName(order.customer) .. " from the trade history.")
end

local function PEDataConfirmPanel(frame)
    if frame.confirm then return frame.confirm end
    local panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    panel:SetSize(400, 130)
    panel:SetPoint("CENTER", frame, "CENTER", 0, 40)
    panel:SetFrameLevel(frame:GetFrameLevel() + 50)
    panel:EnableMouse(true) -- the list underneath cannot be clicked while it is open
    panel:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    panel:SetBackdropBorderColor(unpack(BorderColorOpaque))
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetColorTexture(unpack(TopBarColorOpaque))
    bg:SetAllPoints(panel)

    local text = panel:CreateFontString(nil, "OVERLAY")
    text:SetFontObject(UIFontBasic)
    text:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -12)
    text:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -12)
    text:SetJustifyH("CENTER")
    text:SetWordWrap(true)
    panel.text = text

    local function button(label, x)
        local buttonBg = panel:CreateTexture(nil, "ARTWORK")
        buttonBg:SetColorTexture(unpack(ButtonStandardAndThumb))
        buttonBg:SetSize(110, 25)
        buttonBg:SetPoint("BOTTOM", panel, "BOTTOM", x, 12)
        local b = PEBarButton(panel, label, 110)
        b:SetPoint("CENTER", buttonBg, "CENTER", 0, 0)
        return b
    end
    panel.deleteButton = button("Delete", -65)
    panel.cancelButton = button("Cancel", 65)
    panel.cancelButton:SetScript("OnClick", function() panel:Hide() end)
    panel:Hide()
    frame.confirm = panel
    return panel
end

function PEDataAskDelete(frame, order)
    local panel = PEDataConfirmPanel(frame)
    local who = PEDataCustomerName(order.customer)
    local what = PEDataOrderPhrase(order.number)
    local note = ""
    if order.number == math.huge and PEFindOpenWorkOrder and order.customer ~= "" and PEFindOpenWorkOrder(order.customer) then
        note = "\n|cffff8000" .. who .. " has a work order open in the main window: its trade history so far is deleted too.|r"
    end
    panel.text:SetText(string.format("Delete %s for %s (%s profit) from the trade history?%s\n|cff9d9d9dThis cannot be undone.|r",
        what, who, PEDataGold(order.gold), note))
    panel.deleteButton:SetScript("OnClick", function()
        panel:Hide()
        PEDataDeleteOrder(order)
        PEUpdateDataCenter()
    end)
    panel:Show()
end

function PEUpdateDataCenter()
    local frame = PEDataFrame
    if not frame then return end
    local rows, totals = PEDataCenterRows()

    local detail
    if frame.detailKey then
        for _, row in ipairs(rows) do
            if row.key == frame.detailKey then
                detail = row
                break
            end
        end
        if not detail then
            frame.detailKey = nil -- that enchant is no longer in the newest work orders
        end
    end

    local lines, layout
    if detail then
        lines, layout = PEDataOrderLines(frame, detail)
        frame.backButton:Show()
    else
        lines, layout = PEDataEnchantLines(frame, rows, totals)
        frame.backButton:Hide()
    end

    for index, entry in ipairs(lines) do
        PEFillDataRow(PEGetDataRow(frame, index), layout, entry.line, entry.onClick)
    end
    -- hide rows left over from a longer list
    for index = #lines + 1, #(frame.rows or {}) do
        frame.rows[index]:Hide()
    end

    local firstRow, lastRow = frame.rows[1], frame.rows[#lines]
    frame.listBg:ClearAllPoints()
    frame.listBg:SetPoint("TOPLEFT", firstRow, "TOPLEFT", 0, 5)
    frame.listBg:SetPoint("BOTTOMRIGHT", lastRow, "BOTTOMRIGHT", 0, -5)

    local summaryHeight = math.max(tonumber(frame.summary:GetStringHeight()) or 0, 30)
    frame.child:SetHeight(math.max(550, #lines * PE_DATA_ROW_HEIGHT + summaryHeight + 50))
    -- back to the top when switching between the enchant list and an enchant's work orders
    local view = frame.detailKey or ""
    if frame.scrollFrame and frame.lastView ~= view then
        frame.scrollFrame:SetVerticalScroll(0)
    end
    frame.lastView = view
end

function PEToggleDataCenter()
    PEDataFrame = PEDataFrame or PECreateDataFrame()
    if PEDataFrame:IsShown() then
        PEDataFrame:Hide()
    else
        PEDataFrame:Show()
    end
end

SLASH_PEDATA1 = "/pedata"
SlashCmdList["PEDATA"] = function()
    PEToggleDataCenter()
end
