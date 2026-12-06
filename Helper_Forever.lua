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

function PEfilterCheck(msg, author2) -- Need to sort this

    local author = string.gsub(author2, "%-.*", "")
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

    -- Check for Filtered words within message - move this OUT OF the for loop and into it's own function maybe?
    for _, word in pairs(ProEnchantersOptions.filteredwords) do

        local filteredWord = word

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

   -- Check for Usernames within message that are added to the filters - move this OUT OF the for loop and into it's own function maybe?
   for _, word in pairs(ProEnchantersOptions.filteredwords) do
       if word:match("^%u") then			
           if word == author then
               --print("name in filter list")
               printout = "Sender: " .. author2 .. " name found in filter list, check 3 returning false"
               finalcheck = "senderfound"
               return finalcheck, printout
           end
       end
   end
   return finalcheck, printout
end

function PEMsgCheck(msg, author2, tword) -- To be worked on
    --print("checking tword: " .. tword)

	local check1 = false
	local check2 = false
	local check3 = false
	local check4 = false
    local author = string.gsub(author2, "%-.*", "")
    local msg2 = string.lower(msg)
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
    if ProEnchantersCharOptions["WorkWhileClosed"] == true then
        if ProEnchantersCharOptions["AutoInvite"] == true then
            --AddonInvite = true
            --if AddonInvite == true then
                InviteUnitPEAddon(author2, msgtype)
                PEPlayerInvited[author3] = msg
                -- Add message to msg logs as well
                PELogMsg(author3, msg, msgtype)
            --end
            if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
                PESound(ProEnchantersOptions["PotentialCustomerSound"])
            end
            --PlaySound(SOUNDKIT.MAP_PING)
        elseif ProEnchantersCharOptions["AutoInvite"] == false then
            --StaticPopup_Show("INVITE_PLAYER_POPUP", author3, msg).data = { author3, msg, author2 }
            local index = PEAddToPopUpQueue("invite", author2, msg)
            PEPopUpLoad(false, index)
            PELogMsg(author3, msg, msgtype)
            if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
                PESound(ProEnchantersOptions["PotentialCustomerSound"])
            end
        end
    elseif author3 and ProEnchantersWorkOrderFrame and ProEnchantersWorkOrderFrame:IsVisible() then
        if ProEnchantersCharOptions["AutoInvite"] == true then
            --AddonInvite = true
            --if AddonInvite == true then
                InviteUnitPEAddon(author2, msgtype)
                PEPlayerInvited[author3] = msg
                -- Add message to msg logs as well
                PELogMsg(author3, msg, msgtype)
            --end
            if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
                PESound(ProEnchantersOptions["PotentialCustomerSound"])
            end
            --PlaySound(SOUNDKIT.MAP_PING)
        elseif ProEnchantersCharOptions["AutoInvite"] == false then
            --StaticPopup_Show("INVITE_PLAYER_POPUP", author3, msg).data = { author3, msg, author2 }
            local index = PEAddToPopUpQueue("invite", author2, msg)
            PEPopUpLoad(false, index)
            PELogMsg(author3, msg, msgtype)
            if ProEnchantersOptions["EnablePotentialCustomerSound"] == true then
                PESound(ProEnchantersOptions["PotentialCustomerSound"])
            end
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

function ProEnchantersGetMatsDiff(customerName)
    local customerName = string.lower(customerName)
    local matsNeeded = {}
    local matsNeededQuantity = 0
    local matsRemaining = {}
    local matsRemainingQuantity = 1
    local matsDiff = {}
    local enchantCounts = {}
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

            -- Check if the Enchants table is empty
            if next(frameInfo.Enchants) == nil then
                -- The Enchants table is empty, return or break as needed
                local line = "No requested enchants detected"
                local spacerline = " "
                local midline = SEAGREEN .. "Other Mats Available" .. ColorClose
                table.insert(matsDiff, line)
                table.insert(matsDiff, spacerline)
                table.insert(matsDiff, midline)
                for mat, quantity in pairs(matsRemaining) do
                    if not matsNeeded[mat] then
                        local line = quantity .. "x " .. mat
                        table.insert(matsDiff, line)
                    end
                end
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

            for mat, quantity in pairs(matsRemaining) do
                if not matsNeeded[mat] then
                    local line = quantity .. "x " .. mat
                    table.insert(matsDiff, line)
                end
            end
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

        PETradeMaterialSnapshots = PETradeMaterialSnapshots or {}
        PETradeMaterialSnapshots[snapshotKey] = matsRemaining
    end

    local matsDiff = {}
    local matsMissingCheck = false
    local requirements = ProEnchantersGetReagentIDs(enchantID)

    for itemID, requiredQuantity in pairs(requirements) do
        local availableQuantity = matsRemaining[itemID] or 0
        if availableQuantity < requiredQuantity then
            local itemName, itemLink = C_Item.GetItemInfo(itemID)
            local materialKey = itemLink or itemName
                or C_Item.GetItemNameByID(itemID)
                or ('Item ' .. itemID)
            matsDiff[materialKey] = {
                q = requiredQuantity - availableQuantity,
                r = availableQuantity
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
                if matsRemainingQuantity < matsNeededQuantity then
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

function ProEnchantersConvertMats(customerName, index)
    local customerName = string.lower(customerName)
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
                return
            else
                for material, quantity in pairs(frameInfo.ItemsTradedIn) do
                    local itemId = material:match(":(%d+):")
                    local itemName = select(2, C_Item.GetItemInfo(itemId)) or "Unknown Item"
                    matsRemaining[itemId] = quantity
                end
            end

            local itemConvertedName = PEConvertablesName[index]
            local itemConvertedId = PEConvertablesId[index]
            --print("itemConverted set to name/id: " .. itemConvertedName .. "/" .. itemConvertedId)

            local _, itemsAvailable = PESearchInventoryForItems()
            local currentQuantity = 0
            for itemID, quantity in pairs(itemsAvailable) do -- change this to check inventory
                if string.find(itemID, itemConvertedId, 1, true) then
                    currentQuantity = quantity
                    --print(itemID .. " added to matsRemaining table with quantity " .. quantity)
                    break
                end
            end
            --print("current quantity set to " .. currentQuantity)

            for id, quantityRemaining in pairs(matsRemaining) do
                if string.find(itemConvertedId, id, 1, true) then
                    --print("essence found in matsRemaining")
                    if string.find(itemConvertedName, "Lesser", 1, true) then
                        --print("Lesser essence found")
                        for link, quantity in pairs(frameInfo.ItemsTradedIn) do
                            if string.find(link, itemConvertedId, 1, true) then
                                --print("found lesser in ItemsTradedIn, comparing quantities initial / current: " .. currentQuantity .. " / " .. quantity)
                                if currentQuantity == quantity then
                                    --print("Item not converted, either not enough to convert or bag is full")
                                elseif quantityRemaining < 3 then
                                    --print("Not enough to convert")
                                else
                                    local _, converted = C_Item.GetItemInfo(PEConvertablesId[index + 1])
                                    --print("converting to " .. converted)
                                    frameInfo.ItemsTradedIn[link] = quantityRemaining - 3
                                    local newQuantity = frameInfo.ItemsTradedIn[link]
                                    if newQuantity < 1 then
                                        frameInfo.ItemsTradedIn[link] = nil
                                    end
                                    if frameInfo.ItemsTradedIn[converted] then
                                        local quant = frameInfo.ItemsTradedIn[converted]
                                        frameInfo.ItemsTradedIn[converted] = quant + 1 or 1
                                    else
                                        frameInfo.ItemsTradedIn[converted] = 1
                                    end
                                    AddTradeLine(customerName,
                                        TAN ..
                                        "Converted 3 " ..
                                        itemConvertedName .. " to 1 " .. PEConvertablesName[index + 1] .. ColorClose)
                                end
                            end
                        end
                    elseif string.find(itemConvertedName, "Greater", 1, true) then
                        for link, quantity in pairs(frameInfo.ItemsTradedIn) do
                            if string.find(link, itemConvertedId, 1, true) then
                                --print("found greater in ItemsTradedIn")
                                if currentQuantity == quantity then
                                    --print("Item not converted, either not enough to convert or bag is full")
                                elseif quantityRemaining < 1 then
                                    --print("Not enough to convert")
                                else
                                    local _, converted = C_Item.GetItemInfo(PEConvertablesId[index - 1])
                                    --print("converting to " .. converted)
                                    frameInfo.ItemsTradedIn[link] = quantityRemaining - 1
                                    local newQuantity = frameInfo.ItemsTradedIn[link]
                                    if newQuantity < 1 then
                                        frameInfo.ItemsTradedIn[link] = nil
                                    end
                                    if frameInfo.ItemsTradedIn[converted] then
                                        local quant = frameInfo.ItemsTradedIn[converted]
                                        frameInfo.ItemsTradedIn[converted] = quant + 3 or 3
                                    else
                                        frameInfo.ItemsTradedIn[converted] = 3
                                    end
                                    AddTradeLine(customerName,
                                        TAN ..
                                        "Converted 1 " ..
                                        itemConvertedName .. " to 3 " .. PEConvertablesName[index - 1] .. ColorClose)
                                end
                            end
                        end
                    end
                end
            end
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

function ProEnchantersUpdateTradeWindowButtons(customerName)
    -- Trade contents and inventory can change between refreshes. These caches
    -- intentionally live for this refresh only.
    PETradeInventorySnapshot = nil
    PETradeInventoryByLinkSnapshot = nil
    PETradeOfferedMatsSnapshot = nil
    PETradeMaterialSnapshots = {}
    PETradeWorkOrderSnapshot = nil

    if customerName == nil then
        return
    end
    local customerName = string.lower(customerName)
    if useAllMats == true then
        PETradeInventoryByLinkSnapshot, PETradeInventorySnapshot = PESearchInventoryForItems()
        PETradeInventoryByLinkSnapshot = PETradeInventoryByLinkSnapshot or {}
        PETradeInventorySnapshot = PETradeInventorySnapshot or {}
    end

    local enchantMatsCache = {}
    local function getCachedMatsDiff(enchantID, frameInfo)
        local cached = enchantMatsCache[enchantID]
        if cached then
            return cached.diff, cached.missing
        end
        local diff, missing = ProEnchantersGetSingleMatsDiff(customerName, enchantID)
        enchantMatsCache[enchantID] = { diff = diff, missing = missing }
        return diff, missing
    end

    ProEnchantersUpdateTradeWindowText(customerName)
    local SlotTypeInput = ""
    local tItemLink = GetTradeTargetItemLink(7)
    local tItemName = GetTradeTargetItemInfo(7)
    local tItemID

    if tItemName then
        tItemID = ProEnchantersTables.ItemCache[tItemName]
    end

    if tItemID then
        if ProEnchantersOptions["DebugLevel"] == 66 then
            print("tItemID returns: " .. tItemID)
        end
    elseif tItemLink then
        if ProEnchantersOptions["DebugLevel"] == 66 then
            print("no itemID found, try doing a /pe cacheitems")
            print("tItemLink returns: " .. tItemLink)
        end
    else
        if ProEnchantersOptions["DebugLevel"] == 66 then
            print("exiting function - no itemID or itemLink found, try doing a /pe cacheitems")
        end
        return
    end

    if tItemID then
        --local _, _, _, _, _, _, _, _, itemEquipLoc = C_Item.GetItemInfo(tItemLink)
        local _, _, _, itemEquipLoc, _, _, _ = C_Item.GetItemInfoInstant(tItemID) --Water Treads C_Item.GetItemInfoInstant("Water Treads")

        if ProEnchantersOptions["DebugLevel"] == 66 then
            print(itemEquipLoc .. " for item slot found")
        end

        local tEQLoc = {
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

        SlotTypeInput = tEQLoc[itemEquipLoc] or "Unknown"
    elseif tItemLink then
        local _, _, _, _, _, _, _, _, itemEquipLoc = C_Item.GetItemInfo(tItemLink)
        --local _, _, _, itemEquipLoc, _, _, _ = C_Item.GetItemInfoInstant(tItemID) --Water Treads C_Item.GetItemInfoInstant("Water Treads")

        if ProEnchantersOptions["DebugLevel"] == 66 then
            print(itemEquipLoc .. " for item slot found")
        end

        local tEQLoc = {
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

        SlotTypeInput = tEQLoc[itemEquipLoc] or "Unknown"
    end

    if ProEnchantersOptions["DebugLevel"] == 66 then
        print("Slot Type returned: " .. SlotTypeInput)
    end

    if SlotTypeInput == "Unknown" or SlotTypeInput == nil then
        if ProEnchantersOptions["DebugLevel"] == 66 then
            print("Slot Type invalid, breaking function")
        end
        return
    end

    RemoveTradeWindowInfo()
    local enchyOffset = 0
    local convertyOffset = -30
    local enchxOffset = 15
    local frame = _G["ProEnchantersTradeWindowFrame"]
    local slotType = SlotTypeInput
    local enchantType = ""
    local enchantName = ""
    local buttoncount = 0

    if customerName then
        for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
            if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then

                if ProEnchantersOptions["DebugLevel"] == 66 then
                    print("updating slot specific trade buttons for " .. customerName)
                end

                local keys = PEGetSortedEnchantNameKeys()
                if not PETradeWorkOrderSnapshot then
                    PETradeWorkOrderSnapshot = {
                        customerName = customerName,
                        frameInfo = frameInfo
                    }
                end

                for _, enchantID in ipairs(frameInfo.Enchants) do
                    if ProEnchantersCharOptions.filters[enchantID] == true then
                        if buttoncount >= 10 then
                            if ProEnchantersOptions["DebugLevel"] == 66 then
                                print("10 buttons loaded, breaking loop")
                            end
                            break
                        end
                        local enchantName = CombinedEnchants[enchantID].name
                        local key = enchantID
                        
                        if string.find(enchantName, slotType, 1, true) then
                            if ProEnchantersOptions["DebugLevel"] == 66 then
                                print("found " .. enchantName .. " includes slot type: " .. slotType)
                            end
                            local enchantStats1 = CombinedEnchants[enchantID].stats
                            local enchantStats2 = string.gsub(enchantStats1, "%(", "")
                            local enchantStats3 = string.gsub(enchantStats2, "%)", "")
                            local enchantStats = string.gsub(enchantStats3, "%+", "")
                            local enchantTitleText1 = enchantName:gsub(" %- ", "\n") -- Corrected from 'value' to 'enchantName'

                            -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                            local matsDiff = {}
                            local matsDiff, matsMissingCheck = getCachedMatsDiff(enchantID, frameInfo)
                            if matsMissingCheck ~= true then
                                if ProEnchantersOptions["DebugLevel"] == 66 then
                                    print(enchantName .. " mats available, setting button to available")
                                end
                                if ProEnchantersCharOptions.filters[key] == true then
                                    -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                                    local matsDiff = {}
                                    local matsDiff, matsMissingCheck = getCachedMatsDiff(key, frameInfo)
                                    local buttonName = key .. "cusbuttonactive"
                                    local buttonNameBg = key .. "cusbuttonactivebg"
                                    if matsMissingCheck ~= true then
                                        if frame.namedButtons[buttonName] then
                                            if not frame.namedButtons[buttonName]:IsVisible() then
                                                frame.namedButtons[buttonName]:Show()
                                                frame.namedButtons[buttonNameBg]:Show()
                                                frame.namedButtons[buttonName]:SetPoint("BOTTOM", frame, "BOTTOM",
                                                    -enchxOffset, enchyOffset)
                                                frame.namedButtons[buttonNameBg]:SetPoint("BOTTOM", frame, "BOTTOM",
                                                    -enchxOffset, enchyOffset)
                                                -- Additional logic here
                                                enchyOffset = enchyOffset + 50
                                                buttoncount = buttoncount + 1
                                            end
                                        else
                                            print("button not found")
                                        end
                                    elseif matsMissingCheck == true then
                                        if frame.namedButtons[buttonName] then
                                            frame.namedButtons[buttonName]:Hide()
                                            frame.namedButtons[buttonNameBg]:Hide()
                                        end
                                    end
                                end
                                --enchyOffset = enchyOffset + 50
                            end
                        end
                    end
                end

                for _, enchantID in ipairs(frameInfo.Enchants) do
                    if ProEnchantersCharOptions.filters[enchantID] == true then
                        if buttoncount >= 10 then
                            break
                        end
                        local enchantName = CombinedEnchants[enchantID].name
                        local key = enchantID
                        if string.find(enchantName, slotType, 1, true) then
                            if ProEnchantersOptions["DebugLevel"] == 66 then
                                print("found " .. enchantName .. " includes slot type: " .. slotType)
                            end
                            local enchantStats1 = CombinedEnchants[enchantID].stats
                            local enchantStats2 = string.gsub(enchantStats1, "%(", "")
                            local enchantStats3 = string.gsub(enchantStats2, "%)", "")
                            local enchantStats = string.gsub(enchantStats3, "%+", "")
                            local enchantTitleText1 = enchantName:gsub(" %- ", "\n") -- Corrected from 'value' to 'enchantName'

                            -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                            local matsDiff = {}
                            local matsDiff, matsMissingCheck = getCachedMatsDiff(enchantID, frameInfo)
                            if matsMissingCheck == true then
                                if ProEnchantersOptions["DebugLevel"] == 66 then
                                    print(enchantName .. " mats missing, setting button to announce")
                                end
                                if ProEnchantersCharOptions.filters[key] == true then
                                    -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                                    local matsDiff = {}
                                    local matsDiff, matsMissingCheck = getCachedMatsDiff(key, frameInfo)
                                    local buttonName = key .. "cusbuttondisabled"
                                    local buttonNameBg1 = key .. "cusbuttondisabledbg1"
                                    local buttonNameBg2 = key .. "cusbuttondisabledbg2"
                                    if matsMissingCheck ~= true then
                                        if frame.namedButtons[buttonName] then
                                            frame.namedButtons[buttonName]:Hide()
                                            frame.namedButtons[buttonNameBg1]:Hide()
                                            frame.namedButtons[buttonNameBg2]:Hide()
                                        end
                                    elseif matsMissingCheck == true then
                                        if frame.namedButtons[buttonName] then
                                            if not frame.namedButtons[buttonName]:IsVisible() then
                                                frame.namedButtons[buttonName]:Show()
                                                frame.namedButtons[buttonNameBg1]:Show()
                                                frame.namedButtons[buttonNameBg2]:Show()
                                                frame.namedButtons[buttonName]:SetPoint("BOTTOM", frame, "BOTTOM",
                                                    -enchxOffset, enchyOffset)
                                                frame.namedButtons[buttonNameBg1]:SetPoint("BOTTOM", frame, "BOTTOM",
                                                    -enchxOffset, enchyOffset)
                                                frame.namedButtons[buttonNameBg2]:SetPoint("TOPRIGHT",
                                                    frame.namedButtons[buttonName], "TOPRIGHT", 10, 5)
                                                enchyOffset = enchyOffset + 50
                                                buttoncount = buttoncount + 1
                                            end
                                        else
                                            print("button not found")
                                        end
                                    end
                                end
                                -- insert show/hide from below for cusbuttonactive and disabled etc
                                -- Increase yOffset for the next button
                                --enchyOffset = enchyOffset + 50
                            end
                        end
                    end
                end

                frame.otherEnchantsBg:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset)
                frame.otherEnchants:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset, enchyOffset + 3)
                frame.otherEnchants:SetScript("OnEnter", function(self)
                    if ProEnchantersOptions["EnableTooltips"] == true then
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:AddLine("|cFF800080ProEnchanters|r")
                        GameTooltip:AddLine(" ");
                        GameTooltip:AddLine("|cFFFFFFFFClick to refresh enchant buttons|r")
                        GameTooltip:Show()
                    end
                end)
                    
                frame.otherEnchants:SetScript("OnLeave", function(self)
                        if ProEnchantersOptions["EnableTooltips"] == true then
                            GameTooltip:Hide()
                        end
                    end)
                frame.otherEnchants:SetScript("OnClick", function()
                    local customerName = PEtradeWho
                    customerName = string.lower(customerName)
                    if ProEnchantersOptions["DebugLevel"] == 66 then
                        print("Loading trade window buttons - slot specific")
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
                end)

                enchyOffset = enchyOffset + 25


                for _, key in ipairs(keys) do
                    if buttoncount >= 10 then
                        break
                    end
                    if ProEnchantersCharOptions.filters[key] == true then
                        local enchantName = CombinedEnchants[key].name
                        if string.find(enchantName, slotType, 1, true) then
                            if ProEnchantersOptions["DebugLevel"] == 66 then
                                print("found " .. enchantName .. " includes slot type: " .. slotType)
                            end
                            local enchantStats1 = CombinedEnchants[key].stats
                            local enchantStats2 = string.gsub(enchantStats1, "%(", "")
                            local enchantStats3 = string.gsub(enchantStats2, "%)", "")
                            local enchantStats = string.gsub(enchantStats3, "%+", "")
                            local enchantTitleText1 = enchantName:gsub(" %- ", "\n") -- Corrected from 'value' to 'enchantName'


                            -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                            local matsDiff = {}
                            local matsDiff, matsMissingCheck = getCachedMatsDiff(key, frameInfo)
                            local buttonName = key .. "buttonactive"
                            local buttonNameBg = key .. "buttonactivebg"
                            if matsMissingCheck ~= true then
                                if ProEnchantersOptions["DebugLevel"] == 66 then
                                    print("found " .. enchantName .. " mats, setting button to active")
                                end
                                if frame.namedButtons[buttonName] then
                                    frame.namedButtons[buttonName]:Show()
                                    frame.namedButtons[buttonNameBg]:Show()
                                    frame.namedButtons[buttonName]:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset,
                                        enchyOffset)
                                    frame.namedButtons[buttonNameBg]:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset,
                                        enchyOffset)
                                    -- Additional logic here
                                    enchyOffset = enchyOffset + 50
                                    buttoncount = buttoncount + 1
                                else
                                    print("button not found")
                                end
                            elseif matsMissingCheck == true then
                                if frame.namedButtons[buttonName] then
                                    frame.namedButtons[buttonName]:Hide()
                                    frame.namedButtons[buttonNameBg]:Hide()
                                end
                            end
                        end
                    end
                end

                for _, key in ipairs(keys) do
                    if buttoncount >= 10 then
                        break
                    end
                    if ProEnchantersCharOptions.filters[key] == true then
                        local enchantName = CombinedEnchants[key].name
                        if string.find(enchantName, slotType, 1, true) then
                            -- if Mats Not Available, create additional small button with "Missing\nMats" button, else create button
                            local matsDiff = {}
                            local matsDiff, matsMissingCheck = getCachedMatsDiff(key, frameInfo)
                            local buttonName = key .. "buttondisabled"
                            local buttonNameBg1 = key .. "buttondisabledbg1"
                            local buttonNameBg2 = key .. "buttondisabledbg2"
                            if matsMissingCheck ~= true then
                                if frame.namedButtons[buttonName] then
                                    frame.namedButtons[buttonName]:Hide()
                                    frame.namedButtons[buttonNameBg1]:Hide()
                                    frame.namedButtons[buttonNameBg2]:Hide()
                                end
                            elseif matsMissingCheck == true then
                                if ProEnchantersOptions["DebugLevel"] == 66 then
                                    print("found " .. enchantName .. " but mats missing, setting button to announce")
                                end
                                if frame.namedButtons[buttonName] then
                                    frame.namedButtons[buttonName]:Show()
                                    frame.namedButtons[buttonNameBg1]:Show()
                                    frame.namedButtons[buttonNameBg2]:Show()
                                    frame.namedButtons[buttonName]:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset,
                                        enchyOffset)
                                    frame.namedButtons[buttonNameBg1]:SetPoint("BOTTOM", frame, "BOTTOM", -enchxOffset,
                                        enchyOffset)
                                    frame.namedButtons[buttonNameBg2]:SetPoint("TOPRIGHT", frame.namedButtons
                                        [buttonName], "TOPRIGHT", 10, 5)
                                    enchyOffset = enchyOffset + 50
                                    buttoncount = buttoncount + 1
                                else
                                    print("button not found")
                                end
                            end
                        end
                    end
                end

                local matsConvertable, check = ProEnchantersGetConvertableMats(customerName)
                for i, id in ipairs(PEConvertablesId) do
                    local name = PEConvertablesName[i]
                    local buttonName = name .. "button"
                    local buttonNameBg = name .. "bg"
                    --print("hiding " .. buttonName)
                    frame.namedButtons[buttonNameBg]:Hide()
                    frame.namedButtons[buttonName]:Hide()
                end

                for i, id in ipairs(PEConvertablesId) do
                    for index, cid in pairs(matsConvertable) do
                        --print("comparing " .. id .. " to " .. cid.id .. " for showing buttons")
                        if string.find(id, cid.id, 1, true) then
                            local name = PEConvertablesName[i]
                            local buttonName = name .. "button"
                            --print("match found, showing button " .. buttonName)
                            local buttonNameBg = name .. "bg"
                            frame.namedButtons[buttonNameBg]:Show()
                            frame.namedButtons[buttonName]:Show()
                            frame.namedButtons[buttonName]:SetPoint("TOP", frame, "BOTTOM", -enchxOffset, convertyOffset)
                            frame.namedButtons[buttonNameBg]:SetPoint("TOP", frame, "BOTTOM", -enchxOffset,
                                convertyOffset)
                            convertyOffset = convertyOffset - 35
                        end
                    end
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
    local matsDiff = {}
    local currentTradeTarget = PEGetUnitName("NPC")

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

    for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
        if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
            -- Ensure that tables are initialized
            frameInfo.Enchants = frameInfo.Enchants or {}
            frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
            frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}

            -- Find the index of the enchantment to remove
            local indexToRemove = nil
            local itemsRemoved = false
            -- Check if the Enchants table is empty
            if next(frameInfo.Enchants) ~= nil then
                for index, enchInfo in ipairs(frameInfo.Enchants) do
                    if enchInfo == reqEnchant then
                        indexToRemove = index
                        break
                    else
                    end
                end
            end

            if indexToRemove then
                local enchCompleted = frameInfo.Enchants[indexToRemove]
                local reqQuantity = 1
                local matsUsed = ProEnchants_GetReagentList(enchCompleted, reqQuantity)
                for quantity, material in string.gmatch(matsUsed, "(%d+)x ([^,]+)") do
                    quantity = tonumber(quantity)
                    local itemId = material:match(":(%d+):")
                    local material = select(2, C_Item.GetItemInfo(itemId))
                    if frameInfo.ItemsTradedIn[material] ~= nil then
                        local tradedQuantity = frameInfo.ItemsTradedIn[material]
                        local newQuantity = tradedQuantity - quantity

                        if newQuantity <= 0 then
                            frameInfo.ItemsTradedIn[material] = nil -- Remove the item if quantity becomes 0 or negative

                            local deficitQuantity = math.abs(newQuantity)
                            if deficitQuantity > 0 then -- Handle case where tradeQuantity exceeds currentQuantity
                                frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                frameInfo.ItemsTradedOut[material] = (frameInfo.ItemsTradedOut[material] or 0) +
                                    deficitQuantity
                            end
                        else
                            frameInfo.ItemsTradedIn[material] = newQuantity -- Update with the new quantity
                        end
                    elseif frameInfo.ItemsTradedOut[material] ~= nil then
                        local currentQuantity = frameInfo.ItemsTradedOut[material]
                        local newTradeQuantity = quantity
                        local newQuantity = currentQuantity + newTradeQuantity
                        frameInfo.ItemsTradedOut[material] = newQuantity
                    else
                        frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                        frameInfo.ItemsTradedOut[material] = quantity
                    end
                end
                itemsRemoved = true
            else
                local enchCompleted = reqEnchant
                local reqQuantity = 1
                if ProEnchantersOptions["DebugLevel"] == 99 then
                    if enchCompleted ~= nil or "" then
                        print("enchCompleted set to " .. tostring(enchCompleted))
                    else
                        print("enchCompleted returned nil or blank")
                    end
                end
                if enchCompleted ~= nil then
                    local matsUsed = ProEnchants_GetReagentList(enchCompleted, reqQuantity)
                    for quantity, material in string.gmatch(matsUsed, "(%d+)x ([^,]+)") do
                        quantity = tonumber(quantity)
                        local itemId = material:match(":(%d+):")
                        local material = select(2, C_Item.GetItemInfo(itemId))
                        if frameInfo.ItemsTradedIn[material] ~= nil then
                            local tradedQuantity = frameInfo.ItemsTradedIn[material]
                            local newQuantity = tradedQuantity - quantity

                            if newQuantity <= 0 then
                                frameInfo.ItemsTradedIn[material] = nil -- Remove the item if quantity becomes 0 or negative

                                local deficitQuantity = math.abs(newQuantity)
                                if deficitQuantity > 0 then -- Handle case where tradeQuantity exceeds currentQuantity
                                    frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                    frameInfo.ItemsTradedOut[material] = (frameInfo.ItemsTradedOut[material] or 0) +
                                        deficitQuantity
                                end
                            else
                                frameInfo.ItemsTradedIn[material] = newQuantity -- Update with the new quantity
                            end
                        elseif frameInfo.ItemsTradedOut[material] ~= nil then
                            local currentQuantity = frameInfo.ItemsTradedOut[material]
                            local newTradeQuantity = quantity
                            local newQuantity = currentQuantity + newTradeQuantity
                            frameInfo.ItemsTradedOut[material] = newQuantity
                        else
                            frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                            frameInfo.ItemsTradedOut[material] = quantity
                        end
                    end
                end
            end
            -- If the enchantment was found, remove it
            if indexToRemove and itemsRemoved == true then
                table.remove(frameInfo.Enchants, indexToRemove)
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
    local customerName = PEtradeWho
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
                for slot, item in pairs(PEtradeWhoItems.player) do
                    if item and item.link then
                        if item.enchant then
                            AddTradeLine(customerName, MAGENTA .. "ENCH: " .. ColorClose .. item.enchant)
                            AddTradeLine(customerName, MAGENTA .. "On My: " .. ColorClose .. item.link)
                        elseif item.link then
                            AddTradeLine(customerName,
                                LIGHTYELLOW .. "OUT: " .. item.quantity .. "x " .. ColorClose .. item.link)
                            for _, frameInfo in pairs(ProEnchantersWorkOrderFrames) do
                                if not frameInfo.Completed and frameInfo.Frame.customerName == customerName then
                                    frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                    frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
                                    if frameInfo.ItemsTradedIn[item.link] ~= nil then
                                        local currentQuantity = frameInfo.ItemsTradedIn[item.link]
                                        local newTradeQuantity = item.quantity
                                        local newQuantity = currentQuantity - newTradeQuantity

                                        if newQuantity <= 0 then
                                            frameInfo.ItemsTradedIn[item.link] = nil -- Remove the item if quantity becomes 0 or negative

                                            local deficitQuantity = math.abs(newQuantity)
                                            if deficitQuantity > 0 then -- Handle case where tradeQuantity exceeds currentQuantity
                                                frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                                frameInfo.ItemsTradedOut[item.link] = (frameInfo.ItemsTradedOut[item.link] or 0) +
                                                    deficitQuantity
                                            end
                                        else
                                            frameInfo.ItemsTradedIn[item.link] =
                                                newQuantity -- Update with the new quantity
                                        end
                                    elseif frameInfo.ItemsTradedOut[item.link] ~= nil then
                                        local currentQuantity = frameInfo.ItemsTradedOut[item.link]
                                        local newTradeQuantity = item.quantity
                                        local newQuantity = currentQuantity + newTradeQuantity
                                        frameInfo.ItemsTradedOut[item.link] = newQuantity
                                    else
                                        frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                        frameInfo.ItemsTradedOut[item.link] = item.quantity
                                    end
                                end
                            end
                        end
                    end
                end
            end

            -- Add Lines for Target traded items
            if PEtradeWhoItems.target then
                for slot, item in pairs(PEtradeWhoItems.target) do
                    if item and item.link then
                        if item.enchant then
                            local enchantId = ""
                            for key, table in pairs(CombinedEnchants) do
                                if table.name == item.enchant then
                                    enchantId = key
                                end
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
                                    frameInfo.ItemsTradedOut = frameInfo.ItemsTradedOut or {}
                                    frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
                                    if frameInfo.ItemsTradedOut[item.link] ~= nil then
                                        local currentQuantity = frameInfo.ItemsTradedOut[item.link]
                                        local newTradeQuantity = item.quantity
                                        local newQuantity = currentQuantity - newTradeQuantity

                                        if newQuantity <= 0 then
                                            frameInfo.ItemsTradedOut[item.link] = nil -- Remove the item if quantity becomes 0 or negative

                                            local deficitQuantity = math.abs(newQuantity)
                                            if deficitQuantity > 0 then -- Handle case where tradeQuantity exceeds currentQuantity
                                                frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
                                                frameInfo.ItemsTradedIn[item.link] = (frameInfo.ItemsTradedIn[item.link] or 0) +
                                                    deficitQuantity
                                            end
                                        else
                                            frameInfo.ItemsTradedOut[item.link] =
                                                newQuantity -- Update with the new quantity
                                        end
                                    elseif frameInfo.ItemsTradedIn[item.link] ~= nil then
                                        local currentQuantity = frameInfo.ItemsTradedIn[item.link]
                                        local newTradeQuantity = item.quantity
                                        local newQuantity = currentQuantity + newTradeQuantity
                                        frameInfo.ItemsTradedIn[item.link] = newQuantity
                                    else
                                        frameInfo.ItemsTradedIn = frameInfo.ItemsTradedIn or {}
                                        frameInfo.ItemsTradedIn[item.link] = item.quantity
                                    end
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
    -- reset other trade-related variables as needed
end

-- Check for Recent Msg - timepassed is 10 seconds, GetTime is seconds.miliseconds (60.100)
-- timepassed in seconds, add 10 seconds, compare current time in seconds
function CheckRecentlyWhispered(name)

        if ProEnchantersOptions["recentwhisperscheck"] ~= true then
            return false
        end

        for playername, timesent in pairs(ProEnchantersOptions["recentwhispers"]) do
            if ((name == playername) and (GetTime() < timesent+180)) then
                return true
            end
        end
    return false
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

function ClearTempIgnored(name)
	for i, n in ipairs(ProEnchantersOptions.tempignore) do
		if name == n then
			table.remove(ProEnchantersOptions.tempignore, i)
		end
	end
	for i, n in ipairs(ProEnchantersOptions.filteredwords) do
		if name == n then
			table.remove(ProEnchantersOptions.filteredwords, i)
		end
	end
    ProEnchantersTriggersFrame.FilteredWords:SetText(SetFilteredEditBox())
end

function ClearAllTempIgnored()
    if ProEnchantersOptions["DebugLevel"] == 6 then
        print("Attempting to clear all temp ignored")
    end
    if type(ProEnchantersOptions["tempignore"]) == "table" then
        for i = #ProEnchantersOptions.tempignore, 1, -1 do  -- Iterate backwards
            local name = ProEnchantersOptions.tempignore[i]
            if ProEnchantersOptions["DebugLevel"] == 6 then
                print("index " .. i .. " Attempting to clear " .. name .. " from temp ignore and filtered words")
            end
            for i2, n2 in pairs(ProEnchantersOptions.filteredwords) do
                if name == n2 then
                    if ProEnchantersOptions["DebugLevel"] == 6 then
                        print("index " .. i2 .. " " .. name .. " found, removing from filtered words")
                    end
                    table.remove(ProEnchantersOptions.filteredwords, i2)
                    if ProEnchantersOptions["DebugLevel"] == 6 then
                        print("index " .. i .. " " .. name .. " found, removing from tempignore")
                    end
                    table.remove(ProEnchantersOptions.tempignore, i)
                    --break -- Exit the inner loop after removal to avoid issues
                end
            end
        end
    end
    -- Clear any leftover entries (if not removed in the loop above)
    ProEnchantersOptions["tempignore"] = {}
    ProEnchantersTriggersFrame.FilteredWords:SetText(SetFilteredEditBox())
end


function AddToTempIgnored(name)
    if type(ProEnchantersOptions["tempignore"]) ~= "table" then
        ProEnchantersOptions["tempignore"] = {}
    end
	table.insert(ProEnchantersOptions.filteredwords, name)
	table.insert(ProEnchantersOptions.tempignore, name)
    ProEnchantersTriggersFrame.FilteredWords:SetText(SetFilteredEditBox())
end

function CheckIfTempIgnored(name)
    if ProEnchantersOptions.tempignore then
        for i, n in ipairs(ProEnchantersOptions.tempignore) do
            if n == name then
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
			-- Reset frame position and size
			if ProEnchantersWorkOrderFrame then
				ProEnchantersWorkOrderFrame:ClearAllPoints()
				ProEnchantersWorkOrderFrame:SetPoint("CENTER", UIParent, "CENTER")
				ProEnchantersWorkOrderFrame:SetSize(455, 630) -- Set to default size
			end
			if ProEnchantersWorkOrderEnchantsFrame and ProEnchantersWorkOrderFrame then
				ProEnchantersWorkOrderEnchantsFrame:ClearAllPoints()
				ProEnchantersWorkOrderEnchantsFrame:SetPoint("TOPLEFT", ProEnchantersWorkOrderFrame, "TOPRIGHT", -1, 0)
				ProEnchantersWorkOrderEnchantsFrame:SetPoint("BOTTOMLEFT", ProEnchantersWorkOrderFrame, "BOTTOMRIGHT", -1, 0)
			end
			print("|cFF800080ProEnchanters|r: Frame position and size have been reset.")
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
	print("|cFF800080ProEnchanters|r: Usage: /peadvert <channel number|say|yell|guild|party|raid> <message>")
	print("Example: /peadvert 2 Enchanter LFW PROFLINK tips appreciated!")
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
            -- Add message to msg logs as well
            if ProEnchantersOptions["PopUpWhispersOnly"] == true then
                local autoInvMsg = AutoInviteMsg
                local autoInvMsg2 = string.gsub(autoInvMsg, "CUSTOMER", lowername)
                if CheckRecentlyWhispered(lowername) ~= true then -- proceed with sending message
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
            PERemoveFromPopUpQueue(index)

        elseif button == 3 then -- ignore
            print("Temporarily Ignoring " .. uppername)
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
    ProEnchantersPopupFrame.playerToInvite:SetText(playerName)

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
    -- Check before adding duplicate
    for i, t in ipairs(ProEnchantersPopupLog) do
        local existingname = t.name
        local existingpopupType = t.type
        if existingname == name then
            if existingpopupType == popupType then
                if popupType == "invite" then
                    local existingmsg = t.msg
                    if existingmsg == msg then
                        --print("Duplicate Popup avoided")
                        return "duplicate"
                    end
                else
                    --print("Duplicate Popup avoided")
                    return "duplicate"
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