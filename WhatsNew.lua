-- ============================================================================
-- ProEnchanters What's New window
--
-- Shows the patch notes from PatchNotes.lua (PE_PATCH_NOTES) and a random tip
-- from PE_TIPS (Next Tip then goes through them in order). It opens by itself the first time the main window is opened
-- after an update, and from the What's New button at the bottom of Settings.
--
--   * "Seen" is ProEnchantersOptions.WhatsNewSeen (account wide), the version
--     from the .toc. It is saved when the window is closed.
--   * It opens by itself only when PatchNotes.lua has a note for a version
--     newer than the one last seen, so a hotfix with no notes does not pop it.
--     A new install (nothing seen yet) gets it on the first open too.
--   * Notes for versions newer than the last seen one are marked NEW.
--   * The "Don't open after updates" checkbox (ProEnchantersOptions.WhatsNewDisabled,
--     account wide) stops it opening by itself. The Settings button and
--     /pewhatsnew still open it.
--
-- The window is built the first time it is needed, with the colours from the
-- Colors settings (read through DataCenter.lua's PEWindowColors, like the Data
-- Center), the addon's font, and the Data Center's scroll bar and buttons.
-- Colour changes apply after a reload, the same as every other window.
-- ============================================================================

local WHATSNEW_WIDTH = 560
local WHATSNEW_HEIGHT = 480
local WHATSNEW_TIP_HEIGHT = 74

-- Colours for the **Tag** word at the start of a note (**New**, **Changed**, ...)
local WHATSNEW_TAG_COLORS = {
    new = "|cff1eff00",
    changed = "|cffffd100",
    updated = "|cffffd100",
    fixed = "|cff3fc7eb",
    removed = "|cffff7f3f",
}
local WHATSNEW_TITLE_COLOR = "|cffffd100"
local WHATSNEW_NEW_BADGE = "|cff1eff00 NEW|r"
local WHATSNEW_GREY = "|cff9d9d9d"

-- The version in the .toc ("14.4.7")
function PEWhatsNewCurrentVersion()
    local metadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return (metadata and metadata("ProEnchanters", "Version")) or ""
end

-- 1 if a is newer than b, using PECompareVersions (ProEnchanters_Forever.lua) when it is there
local function PEWhatsNewCompare(a, b)
    if PECompareVersions then
        return PECompareVersions(a, b)
    end
    if a == b then return 0 end
    return tostring(a) > tostring(b) and 1 or -1
end

-- Is this note's version newer than the last seen one (and not newer than this install)?
local function PEWhatsNewIsUnseenVersion(version, seen, current)
    if current ~= "" and PEWhatsNewCompare(version, current) == 1 then
        return false -- a note written ahead of the release
    end
    if not seen or seen == "" then
        return PEWhatsNewCompare(version, current) == 0 -- new install: only this version counts as new
    end
    return PEWhatsNewCompare(version, seen) == 1
end

-- Should the window open by itself?
function PEWhatsNewHasUnseen()
    if ProEnchantersOptions and ProEnchantersOptions.WhatsNewDisabled == true then
        return false -- the player chose not to have it open by itself
    end
    local current = PEWhatsNewCurrentVersion()
    local seen = ProEnchantersOptions and ProEnchantersOptions.WhatsNewSeen
    if current == "" or (seen and PEWhatsNewCompare(current, seen) ~= 1) then
        return false -- nothing changed since it was last closed
    end
    if not seen or seen == "" then
        return type(PE_PATCH_NOTES) == "table" and #PE_PATCH_NOTES > 0
    end
    for _, note in ipairs(type(PE_PATCH_NOTES) == "table" and PE_PATCH_NOTES or {}) do
        if type(note) == "table" and note[1] and PEWhatsNewIsUnseenVersion(note[1], seen, current) then
            return true
        end
    end
    return false
end

-- "**New** Some text with `code`" -> coloured [New] tag, plain text
local function PEWhatsNewFormatLine(text)
    text = tostring(text or "")
    local tag, rest = text:match("^%*%*([^%*]+)%*%*%s*(.*)$")
    local prefix = ""
    if tag then
        local color = WHATSNEW_TAG_COLORS[string.lower(strtrim(tag))] or "|cffffffff"
        prefix = color .. strtrim(tag) .. "|r  "
        text = rest
    end
    text = text:gsub("%*%*", ""):gsub("`", "")
    return prefix .. text
end

-- All notes as one block of text, newest version first as listed in PatchNotes.lua
local function PEWhatsNewBuildText(seen, current)
    local parts = {}
    local lastVersion
    for _, note in ipairs(type(PE_PATCH_NOTES) == "table" and PE_PATCH_NOTES or {}) do
        local version, text = type(note) == "table" and note[1], type(note) == "table" and note[2]
        if version and text then
            if version ~= lastVersion then
                if lastVersion then
                    parts[#parts + 1] = ""
                end
                local badge = PEWhatsNewIsUnseenVersion(version, seen, current) and WHATSNEW_NEW_BADGE or ""
                parts[#parts + 1] = WHATSNEW_TITLE_COLOR .. "Update " .. version .. "|r" .. badge
                lastVersion = version
            end
            parts[#parts + 1] = "-  " .. PEWhatsNewFormatLine(text)
        end
    end
    if #parts == 0 then
        parts[1] = WHATSNEW_GREY .. "No patch notes yet." .. "|r"
    end
    return table.concat(parts, "\n")
end

-- The tip shown: a random one when the window opens (never the same one twice in a row), and (15.2.6) Next Tip
-- goes on to the next one in order, back to the first after the last, so every tip can be read one after another
local peWhatsNewLastTip
local function PEWhatsNewPickTip(nextInOrder)
    local tips = type(PE_TIPS) == "table" and PE_TIPS or {}
    if #tips == 0 then
        return nil
    end
    local index
    if nextInOrder and peWhatsNewLastTip then
        index = peWhatsNewLastTip % #tips + 1
    else
        index = math.random(#tips)
        if #tips > 1 and index == peWhatsNewLastTip then
            index = index % #tips + 1
        end
    end
    peWhatsNewLastTip = index
    return tips[index]
end

local function PEWhatsNewShowTip(frame, nextInOrder)
    local tip = PEWhatsNewPickTip(nextInOrder)
    frame.tipText:SetText(tip or (WHATSNEW_GREY .. "No tips yet." .. "|r"))
    frame.nextTipButton:SetShown(type(PE_TIPS) == "table" and #PE_TIPS > 1)
end

local function PEWhatsNewRefresh(frame)
    local current = PEWhatsNewCurrentVersion()
    local seen = ProEnchantersOptions and ProEnchantersOptions.WhatsNewSeen
    frame.notes:SetText(PEWhatsNewBuildText(seen, current))
    local height = tonumber(frame.notes:GetStringHeight()) or 0
    frame.child:SetHeight(math.max(frame.scrollFrame:GetHeight(), height + 24))
    frame.scrollFrame:SetVerticalScroll(0)
    PEWhatsNewShowTip(frame)
    frame.disableCheck:SetChecked(ProEnchantersOptions and ProEnchantersOptions.WhatsNewDisabled == true)
end

-- The saved colour theme; the default theme's colours if DataCenter.lua is missing
local function PEWhatsNewTheme()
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

local function PEWhatsNewCreateFrame()
    local theme = PEWhatsNewTheme()
    local frame = CreateFrame("Frame", "ProEnchantersWhatsNewFrame", UIParent, "BackdropTemplate")
    PEScaleWindow(frame) -- Settings > General > Window scale
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetSize(WHATSNEW_WIDTH, WHATSNEW_HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(unpack(theme.border))
    frame:Hide()

    local bgTexture = frame:CreateTexture(nil, "BACKGROUND")
    bgTexture:SetColorTexture(unpack(theme.background))
    bgTexture:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -25)
    bgTexture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)

    local titleBg = frame:CreateTexture(nil, "BACKGROUND")
    titleBg:SetColorTexture(unpack(theme.topBar))
    titleBg:SetHeight(25)
    titleBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    titleBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)

    local title = frame:CreateFontString(nil, "OVERLAY")
    title:SetFontObject(theme.font)
    title:SetPoint("TOP", titleBg, "TOP", 0, -8)
    title:SetText("Pro Enchanters - What's New")

    local bottomBg = frame:CreateTexture(nil, "OVERLAY") -- 1 px inside the border, so the border stays visible
    bottomBg:SetColorTexture(unpack(theme.bottomBar))
    bottomBg:SetHeight(24)
    bottomBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    bottomBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

    -- Tip of the day, above the bottom bar
    local tipBg = frame:CreateTexture(nil, "ARTWORK")
    tipBg:SetColorTexture(unpack(theme.panel))
    tipBg:SetPoint("BOTTOMLEFT", bottomBg, "TOPLEFT", 9, 8)
    tipBg:SetPoint("BOTTOMRIGHT", bottomBg, "TOPRIGHT", -9, 8)
    tipBg:SetHeight(WHATSNEW_TIP_HEIGHT)

    local tipTitle = frame:CreateFontString(nil, "OVERLAY")
    tipTitle:SetFontObject(theme.font)
    tipTitle:SetPoint("TOPLEFT", tipBg, "TOPLEFT", 10, -8)
    tipTitle:SetText(WHATSNEW_TITLE_COLOR .. "Tip" .. "|r")

    local tipText = frame:CreateFontString(nil, "OVERLAY")
    tipText:SetFontObject(theme.font)
    tipText:SetPoint("TOPLEFT", tipTitle, "BOTTOMLEFT", 0, -6)
    tipText:SetPoint("RIGHT", tipBg, "RIGHT", -10, 0)
    tipText:SetJustifyH("LEFT")
    tipText:SetJustifyV("TOP")
    tipText:SetWordWrap(true)
    tipText:SetHeight(WHATSNEW_TIP_HEIGHT - 32)
    frame.tipText = tipText

    -- Patch notes, scrolling, between the title and the tip
    local scrollHeight = WHATSNEW_HEIGHT - 25 - 24 - WHATSNEW_TIP_HEIGHT - 16
    local scrollFrame = CreateFrame("ScrollFrame", "ProEnchantersWhatsNewScrollFrame", frame, "UIPanelScrollFrameTemplate")
    local scrollBottom = WHATSNEW_HEIGHT - 25 - scrollHeight -- the tip and the bottom bar are under it
    scrollFrame:SetPoint("TOPLEFT", titleBg, "BOTTOMLEFT", 1, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, scrollBottom)
    frame.scrollFrame = scrollFrame

    local scrollBg = frame:CreateTexture(nil, "ARTWORK")
    scrollBg:SetColorTexture(unpack(theme.scrollBg))
    scrollBg:SetWidth(20)
    scrollBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -25)
    scrollBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, scrollBottom)
    if PEWindowStyleScrollBar then
        PEWindowStyleScrollBar(scrollFrame)
    end

    local child = CreateFrame("Frame", nil, scrollFrame)
    child:SetSize(WHATSNEW_WIDTH - 25, scrollHeight)
    scrollFrame:SetScrollChild(child)
    frame.child = child

    local notes = child:CreateFontString(nil, "OVERLAY")
    notes:SetFontObject(theme.font)
    notes:SetPoint("TOPLEFT", child, "TOPLEFT", 14, -12)
    notes:SetWidth(WHATSNEW_WIDTH - 25 - 28)
    notes:SetJustifyH("LEFT")
    notes:SetWordWrap(true)
    notes:SetSpacing(2)
    frame.notes = notes

    local function barButton(text, width)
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

    local closeButton = barButton("Close", 50)
    closeButton:SetPoint("BOTTOMLEFT", bottomBg, "BOTTOMLEFT", 10, 0)
    closeButton:SetScript("OnClick", function() frame:Hide() end)

    local nextTipButton = barButton("Next Tip", 70)
    nextTipButton:SetPoint("BOTTOMRIGHT", bottomBg, "BOTTOMRIGHT", -10, 0)
    nextTipButton:SetScript("OnClick", function() PEWhatsNewShowTip(frame, true) end)
    frame.nextTipButton = nextTipButton

    -- "Don't open after updates": in the bottom bar, between Close and Next Tip
    local disableCheck = CreateFrame("CheckButton", nil, frame, "ChatConfigCheckButtonTemplate")
    disableCheck:SetSize(24, 24)
    disableCheck:SetHitRectInsets(0, 0, 0, 0)
    disableCheck:SetPoint("LEFT", closeButton, "RIGHT", 20, 0)
    disableCheck:SetScript("OnClick", function(self)
        if ProEnchantersOptions then
            ProEnchantersOptions.WhatsNewDisabled = self:GetChecked() and true or false
        end
    end)
    frame.disableCheck = disableCheck

    local disableText = frame:CreateFontString(nil, "OVERLAY")
    disableText:SetFontObject(theme.font)
    disableText:SetPoint("LEFT", disableCheck, "RIGHT", 2, 0)
    disableText:SetText("Don't open this window after updates")

    frame:SetScript("OnShow", function(self) PEWhatsNewRefresh(self) end)
    -- Closed (Close button or anything else that hides it): this version has been seen
    frame:SetScript("OnHide", function()
        local current = PEWhatsNewCurrentVersion()
        if ProEnchantersOptions and current ~= "" then
            ProEnchantersOptions.WhatsNewSeen = current
        end
    end)
    -- Wider and taller with the corner at the bottom right: the patch notes get the room
    PEMakeResizable(frame, { key = "WhatsNew", minW = WHATSNEW_WIDTH, minH = 320, maxW = 1400, maxH = 1200,
        defaultW = WHATSNEW_WIDTH, defaultH = WHATSNEW_HEIGHT,
        onResize = function(_, width)
            child:SetWidth(width - 25)
            notes:SetWidth(width - 25 - 28)
            local height = tonumber(notes:GetStringHeight()) or 0
            child:SetHeight(math.max(scrollFrame:GetHeight() or 0, height + 24))
        end })
    return frame
end

function PEShowWhatsNew()
    ProEnchantersWhatsNewFrame = ProEnchantersWhatsNewFrame or PEWhatsNewCreateFrame()
    if ProEnchantersWhatsNewFrame:IsShown() then
        PEWhatsNewRefresh(ProEnchantersWhatsNewFrame)
    else
        ProEnchantersWhatsNewFrame:Show()
    end
    ProEnchantersWhatsNewFrame:Raise()
end

function PEToggleWhatsNew()
    if ProEnchantersWhatsNewFrame and ProEnchantersWhatsNewFrame:IsShown() then
        ProEnchantersWhatsNewFrame:Hide()
    else
        PEShowWhatsNew()
    end
end

-- Opens the window by itself if there is something new (called when the main window opens)
function PEWhatsNewCheck()
    if PEWhatsNewHasUnseen() and not (ProEnchantersWhatsNewFrame and ProEnchantersWhatsNewFrame:IsShown()) then
        PEShowWhatsNew()
    end
end

-- Called from OnAddonLoaded once the main window exists
function PEWhatsNewSetup()
    local mainWindow = ProEnchantersWorkOrderFrame
    if not mainWindow or mainWindow.peWhatsNewHooked then
        return
    end
    mainWindow.peWhatsNewHooked = true
    mainWindow:HookScript("OnShow", function()
        -- next frame, so it opens on top of the main window once that has finished showing
        C_Timer.After(0, PEWhatsNewCheck)
    end)
    if mainWindow:IsShown() then
        C_Timer.After(0, PEWhatsNewCheck)
    end
end

SLASH_PEWHATSNEW1 = "/pewhatsnew"
SlashCmdList["PEWHATSNEW"] = function()
    PEToggleWhatsNew()
end
