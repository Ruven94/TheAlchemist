local addon, NS = ...
local A = {}
NS.Auction = A

-- Only price lookups here. Auctionator handles the visible Shopping tab.
local frame = CreateFrame("Frame")
local open, run
local materials = {}
for _, id in ipairs(NS.Materials) do
    if not NS.Items[id].vendor then materials[id] = true end
end
-- Bound extra work even for a very large plan or a continually changing AH.
local MAX_EXTRA_PAGES = 12
-- Auction keys are valid only in the current visit. Never persist these or
-- let a saved spreadsheet value / cached price become a live buy candidate.
local offers,abandoned={},{}
function A.Offer(id)
    local offer=offers[id]
    if offer and offer.group==NS.db.group and NS.InGroup(id) then return offer end
end
function A.Invalidate(id) offers[id]=nil end
local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

-- Forever permits 100 searches per minute. Leave room for manual use and
-- spread watch requests out, even across a stop, retry or new AH visit.
local times,slot,lastQuery={},1,-math.huge
local ownQuery,hooked,clickUntil=false,{},0
local function countSearch()
    lastQuery=GetTime()
    times[slot]=lastQuery
    slot=slot%90+1
end
local function observeSearches()
    if not hooksecurefunc then return end
    for _,name in ipairs({"SendSearchQuery","SendSellSearchQuery"}) do
        if C_AuctionHouse and C_AuctionHouse[name] and not hooked[name] then
            hooked[name]=pcall(hooksecurefunc,C_AuctionHouse,name,function()
                if not ownQuery then countSearch() end
            end)
        end
    end
end
function A.HoldForClick(seconds)
    clickUntil=math.max(clickUntil,GetTime()+(seconds or 0.8))
end
function A.Progress()
    if not run then return end
    if run.budget and run.budget>GetTime() then
        return "AH-Limit · "..math.ceil(run.budget-GetTime()).." s"
    end
    if run.throttled then return "Warte auf AH-Freigabe" end
    return ("Scan %d/%d · %s"):format(run.pos,#run.ids,NS.Name(run.id))
end

local function auctionator()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end

function A.Cached(id)
    local api = auctionator()
    if not api then return nil end
    local price = safe(api.GetAuctionPriceByItemID, addon, id)
    if type(price) ~= "number" or price <= 0 then return nil end
    local days = safe(api.GetAuctionAgeByItemID, addon, id)
    -- Auctionator exposes only a day count. Never call a cached price live.
    return math.ceil(price), nil, type(days) == "number" and days or nil
end

function A.IsOpen()
    if open ~= nil then return open end
    return AuctionHouseFrame and AuctionHouseFrame:IsShown() or false
end

function A.IsBusy()
    return run ~= nil
end

-- Auctionator shares the AH queue with us. Starting another list search
-- there would also cancel its previous one. Yield to either addon even if
-- its scan started after our first request.
local function competingSearch()
    if NS.Sniper and NS.Sniper.Busy() then return "Warte, bis die Suche oder der Kauf in Forever Auction Sniper beendet ist." end
    local buy=AuctionatorBuyCommodityFrame
    local sell=AuctionatorSellingFrame and AuctionatorSellingFrame.ConfirmDropDown
    local function visible(f)
        if f and f.IsVisible then return f:IsVisible() end
        return f and f.IsShown and f:IsShown()
    end
    if visible(AuctionHouseFrame and AuctionHouseFrame.BuyDialog)
       or (buy and (buy.waitingForPurchase or visible(buy.FinalConfirmationDialog)
            or visible(buy.QuantityCheckConfirmationDialog)))
       or (sell and sell.commoditiesPurchaseOngoing) then
        return "Im AH ist ein anderer Kauf aktiv."
    end
    local state = Auctionator and Auctionator.State
    local incremental = state and state.IncrementalScanFrameRef
    local full = state and state.FullScanFrameRef
    if (incremental and incremental.doingFullScan) or (full and full.inProgress)
       or (AuctionatorShoppingFrame and AuctionatorShoppingFrame.searchRunning) then
        return "Warte, bis die Suche in Auctionator beendet ist."
    end
end

function A.Competing() return competingSearch() end
local function blocked()
    if NS.Purchase and NS.Purchase.Busy() then return "Bitte zuerst den laufenden Kauf abschließen oder abbrechen." end
    if run then return "Eine Preissuche läuft bereits." end
    if not A.IsOpen() then return "Öffne zuerst das Auktionshaus." end
    if InCombatLockdown and InCombatLockdown() then return "Bitte warte bis zum Kampfende." end
    return competingSearch()
end

-- Auctionator 359 deletes any list with the generated name, including a
-- permanent one. Check its actual localized name before handing off.
local function canReplaceList()
    local manager = Auctionator.Shopping and Auctionator.Shopping.ListManager
    if not manager or not manager.GetIndexForName then return true end
    local name = addon .. " (" .. AUCTIONATOR_L_TEMPORARY_LOWER_CASE .. ")"
    local index = manager:GetIndexForName(name)
    if not index then return true end
    return manager:GetByIndex(index):IsTemporary() == true
end

-- An explicit click opens Auctionator's temporary exact-match list, with the
-- amounts still needed. Do not write to the user's saved shopping lists.
function A.Shopping(rows)
    local reason = blocked()
    if reason then return false, reason end
    local api = auctionator()
    if not api or not (api.MultiSearchAdvanced or api.MultiSearchExact) then
        return false, "Die Einkaufssuche benötigt Auctionator. Der Preischeck funktioniert auch ohne."
    end
    local terms, names, missing = {}, {}, false
    local getName = C_Item and (C_Item.GetItemNameByID or C_Item.GetItemInfo) or GetItemInfo
    for _, row in ipairs(rows or {}) do
        local id, qty = row.id, row.qty
        if NS.Items[id] and (qty == nil or qty > 0) then
            if (row.group and row.group~=NS.db.group) or not NS.InGroup(id) then
                return false, "Kategorie gewechselt. Prüfe die aktuelle Einkaufsliste."
            end
            local name = safe(getName, id)
            if not name and (not GetLocale or GetLocale() == "enUS") then name = NS.Name(id) end
            if type(name) == "string" and name ~= "" then
                names[#names + 1] = name
                terms[#terms + 1] = { searchString = name, isExact = true, quantity = qty, maxPrice = row.limit }
            else
                missing = true
                safe(C_Item and C_Item.RequestLoadItemDataByID, id)
            end
        end
    end
    if missing then return false, "Gegenstandsnamen werden geladen. Bitte erneut klicken." end
    if #terms == 0 then return false, "Keine offenen AH-Einkäufe." end
    local checked, replaceable = pcall(canReplaceList)
    if not checked then return false, "Die vorhandenen Auctionator-Listen konnten nicht geprüft werden." end
    if not replaceable then return false, "Eine gespeicherte Auctionator-Liste hat den Namen der temporären TheAlchemist-Liste." end
    local ok, result = pcall(api.MultiSearchAdvanced or api.MultiSearchExact, addon,
                             api.MultiSearchAdvanced and terms or names)
    if not ok or result == false then return false, "Auctionator konnte die Suche nicht starten." end
    if NS.RememberShoppingList then pcall(NS.RememberShoppingList) end
    return true
end

function A.Search(id, qty, limit)
    return A.Shopping({ { id = id, qty = qty and qty > 0 and qty or nil, limit=limit } })
end

-- The native item-key API identifies each reply. In contrast, Auctionator's
-- DB update callback has no query or item ID and may report an older quote.
local function finish(message)
    local sell=run and run.sell
    run = nil
    frame:SetScript("OnUpdate", nil)
    if sell then sell(nil,message);return end
    NS.ScanStatus(message, true)
end

function A.Stop()
    if run and run.sell and run.sent then abandoned[run.id]=GetTime()+7 end
    if run then finish("Preischeck abgebrochen.") end
end
function A.CancelSell()
    if run and run.sell then A.Stop() end
end
function A.ResetGroup()
    -- Search results have an item ID but no request token. If both plans
    -- need the same herb, drain the old reply before querying it again.
    if run and run.sent then abandoned[run.id]=GetTime()+7 end
    offers,clickUntil={},0
    A.Stop()
end
function A.LeaveSniper()
    clickUntil=0
    if run and (run.watch or run.inSniper) then A.Stop() end
end

local function advance(s)
    s.pos = s.pos + 1
    if s.pos > #s.ids then
        local text = ("%d/%d Preise aktualisiert"):format(s.found, #s.ids)
        if s.empty > 0 then text = text .. (", %d ohne Angebot"):format(s.empty) end
        if s.failed > 0 then text = text .. (", %d Abfragen fehlgeschlagen"):format(s.failed) end
        return finish(text .. ".")
    end
    s.id, s.key, s.sent, s.tries = s.ids[s.pos], nil, nil, 0
    s.sample, s.kind, s.pages = nil, nil, 0
    local now = GetTime()
    s.nextAt, s.deadline = now + ((s.pos == 1 or s.watch) and 0 or 0.35), now + 18
    s.budget,s.throttled=nil,nil
    NS.ScanStatus(("Preischeck %d/%d  %s"):format(s.pos, #s.ids, NS.Name(s.id)), false)
end

local function publish(s)
    local v = s.sample
    s.sent = nil
    -- One observation per finished query. Intermediate pages and the
    -- immediate pre-posting cache check only build snapshots, never history.
    if v and v.supply and NS.Supply and NS.Supply.Record then
        NS.Supply.Record(s.id,v.supply)
    end
    if s.sell then
        -- Selling is an isolated price check. Don't replace the reference
        -- price, trend history or any of the shopping scan's offers.
        local done=s.sell
        run=nil
        frame:SetScript("OnUpdate",nil)
        done(v,not v and "Kein aktueller AH-Preis. Bitte erneut prüfen." or nil)
        return
    end
    if not v or (not v.price and not v.full) then
        -- An incomplete page of owned or bid-only auctions is not proof
        -- that the market is empty. Preserve the previous price.
        offers[s.id] = nil
        s.failed = s.failed + 1
    else
        if v.price then s.found = s.found + 1 else s.empty = s.empty + 1 end
        offers[s.id] = v.price and NS.InGroup(s.id) and {group=s.group,commodity=v.commodity,
            key=v.key,stamp=v.stamp,auctions=v.auctions} or nil
        NS.OnQuote(s.id, v.price, v.stamp, "AH", v.qty, v.depth, v.productLevels)
    end
    if run == s then advance(s) end
end

local function retry(s)
    if s.sample or s.tries >= 2 or GetTime() >= s.deadline then
        publish(s)
    else
        s.sent, s.nextAt = nil, GetTime() + 1.1
    end
end

local requestNext
local function pump()
    local s, ah, now = run, C_AuctionHouse, GetTime()
    if not s then return end
    if s.group~=NS.db.group then return A.ResetGroup() end
    if now < s.nextAt then return end
    if not A.IsOpen() then return finish("Auktionshaus geschlossen.") end
    if InCombatLockdown and InCombatLockdown() then return finish("Preischeck im Kampf beendet.") end
    if NS.Purchase and NS.Purchase.Busy() then return finish("Preischeck für Kauf angehalten.") end
    local reason = competingSearch()
    if reason then return finish("Preischeck gestoppt. " .. reason) end
    if now >= s.deadline or (s.sent and now - s.sent > (s.sample and 3 or 7)) then return retry(s) end
    if s.sent then return end
    if abandoned[s.id] then
        if now<abandoned[s.id] then return end
        abandoned[s.id]=nil
    end
    if s.watch and now<clickUntil then return end
    if not s.sample then
        local resume=times[slot] and times[slot]+60.05
        if resume and now<resume then
            s.budget,s.nextAt,s.deadline=resume,resume,resume+18
            NS.ScanStatus(A.Progress(),false)
            return
        end
        if s.watch and now<lastQuery+0.67 then s.nextAt=lastQuery+0.67;return end
    end
    s.nextAt = now + 0.1
    if ah.IsThrottledMessageSystemReady and not safe(ah.IsThrottledMessageSystemReady) then
        if not s.throttled then s.throttled=true; NS.ScanStatus(A.Progress(),false) end
        return
    end
    s.throttled=nil
    if s.sample then return requestNext(s, ah, now) end
    s.key = safe(ah.MakeItemKey, s.id)
    if not s.key then return end
    -- Wait for the item key to be cached before sending the query.
    local info = safe(ah.GetItemKeyInfo, s.key)
    if ah.GetItemKeyInfo and not info then return end
    if info then s.kind = info.isCommodity end
    local order = Enum and Enum.AuctionHouseSortOrder or {}
    local sort = info and not info.isCommodity and (order.Buyout or 4) or (order.Price or 0)
    s.sent, s.tries = now, s.tries + 1
    countSearch()
    ownQuery=true
    local ok, accepted = pcall(ah.SendSearchQuery, s.key, { {sortOrder=sort, reverseSort=false} }, true)
    ownQuery=false
    if run==s and (not ok or accepted == false) then retry(s) end
end

local function startScan(ids,watch,sell)
    local reason = blocked()
    if reason then return false, reason end
    local ah = C_AuctionHouse
    if not (ah and ah.MakeItemKey and ah.SendSearchQuery) then
        return false, "Die AH-Preissuche ist in diesem Client nicht verfügbar."
    end
    local list, seen = {}, {}
    for _, id in ipairs(ids or {}) do
        -- Explicit price-only scans may include other groups. Automatic
        -- scans and every actionable offer belong to the current plan.
        if NS.Items[id] and not seen[id] and (not watch or NS.InGroup(id)) then
            list[#list + 1], seen[id] = id, true
            safe(C_Item and C_Item.RequestLoadItemDataByID, id)
        end
    end
    if #list == 0 then return false, "Keine Gegenstände zum Prüfen." end
    run = {ids=list, pos=0, found=0, empty=0, failed=0, watch=watch,group=NS.db.group,
        inSniper=NS.WatchVisible and NS.WatchVisible(),sell=sell}
    advance(run)
    frame:SetScript("OnUpdate", pump)
    return true
end
function A.Scan(ids,watch) return startScan(ids,watch) end
function A.ScanSell(id,done)
    if not (NS.Items[id] and NS.Items[id].product and NS.InGroup(id) and type(done)=="function") then
        return false,"Wähle ein Produkt der aktiven Kategorie."
    end
    return startScan({id},false,done)
end

local function whole(n)
    return type(n)=="number" and n>=0 and n<math.huge and n==math.floor(n)
end

-- The client's result list is cumulative. Rebuild the loaded prefix on
-- every page rather than appending the same auctions a second time.
local function readQuote(s, commodity, key)
    local ah = C_AuctionHouse
    -- Commodity events provide just the item ID. Item events include the
    -- server's complete key, which can differ from the original request.
    local itemKey = commodity and s.key or key
    if ah.HasSearchResults and not ah.HasSearchResults(itemKey) then return end
    local count, full, getRow
    if commodity then
        count = ah.GetNumCommoditySearchResults(key)
        full = ah.HasFullCommoditySearchResults and ah.HasFullCommoditySearchResults(key)
        getRow = ah.GetCommoditySearchResultInfo
    else
        count = ah.GetNumItemSearchResults(key)
        full = ah.HasFullItemSearchResults and ah.HasFullItemSearchResults(key)
        getRow = ah.GetItemSearchResultInfo
    end
    if not whole(count) or (count==0 and not full) then return end
    local last = s.sample
    if last and (count<last.count or (count==last.count and not full)) then return end
    local depth, auctions
    local byPrice={}
    if materials[s.id] then
        depth = {levels={}, full=full==true, commodity=commodity}
        if not commodity then depth.lots={};auctions={} end
    end
    local price, available, total, ownPrice = nil, 0, 0, nil
    local listed,validSupply=0,true
    for i = 1, count do
        local row = getRow(key, i)
        if not row or (row.itemID and row.itemID~=s.id) or (row.itemKey and row.itemKey.itemID~=s.id) then return end
        local qty = row.quantity or (commodity and 0 or 1)
        local own = row.numOwnerItems or 0
        -- Count the original quantity once, before splitting mixed owner
        -- tiers. Keep the existing foreign-only total for depth and paging.
        if not whole(qty) or qty==0 or not whole(own) or own>qty
            or (commodity and (not whole(row.unitPrice) or row.unitPrice==0))
            or (not commodity and row.buyoutAmount~=nil and not whole(row.buyoutAmount)) then
            if s.sell and commodity then return end
            validSupply=false
        else listed=listed+qty end
        if row.containsOwnerItem or row.containsAccountItem or own > 0 then
            if s.sell and commodity and (not ownPrice or row.unitPrice<ownPrice) then ownPrice=row.unitPrice end
            qty = commodity and own > 0 and qty - own or 0
        end
        if qty > 0 then
            local unit = commodity and row.unitPrice or (row.buyoutAmount and math.ceil(row.buyoutAmount / qty))
            if unit and unit > 0 then
                total = total + qty
                if not price or unit < price then price, available = unit, qty
                elseif unit == price then available = available + qty end
                byPrice[unit] = (byPrice[unit] or 0) + qty
                if depth and depth.lots then
                    local lot={qty=qty,total=row.buyoutAmount}
                    depth.lots[#depth.lots+1]=lot
                    auctions[lot]=row.auctionID
                end
            end
        end
    end
    local stamp=NS.Now and NS.Now() or time()
    -- Only a complete product result can corroborate a second ask for
    -- price trends. A partial book still gives a lower bound for supply.
    local levels=depth and depth.levels or (full and {} or nil)
    local one,five=0,0
    -- Boundaries are inclusive in whole copper. Avoid 1.01/1.05 rounding.
    local cap1=price and price+math.floor(price/100)
    local cap5=price and price+math.floor(price/20)
    for unit, qty in pairs(byPrice) do
        if unit<=cap1 then one=one+qty end
        if unit<=cap5 then five=five+qty end
        if levels then levels[#levels+1]={price=unit, qty=qty} end
    end
    local supply=validSupply and {stamp=stamp,price=price,total=listed,one=one,five=five,full=full==true} or nil
    local productLevels
    if levels then
        table.sort(levels, function(a,b) return a.price<b.price end)
        if not depth then productLevels=levels end
        if depth and depth.lots then
            -- Keep whole lots and exact buyouts, even when two unit prices
            -- round to the same copper value for the sniper.
            table.sort(depth.lots, function(a,b)
                local x,y=a.total*b.qty,b.total*a.qty
                if x==y then return a.qty<b.qty end
                return x<y
            end)
        end
    end
    return {id=s.id, price=price, own=ownPrice, qty=available, total=total, depth=depth, productLevels=productLevels, count=count, full=full,
            key=itemKey, commodity=commodity, auctions=auctions, stamp=stamp, supply=supply}
end

-- Re-read the live result immediately before the hardware click is used.
-- Never substitute an Auctionator cache price for an evicted result.
function A.SellPrices(id)
    if not A.IsOpen() or run or not NS.InGroup(id) then return end
    local key=safe(C_AuctionHouse and C_AuctionHouse.MakeItemKey,id)
    if key then return safe(readQuote,{id=id,key=key,sell=true},true,id) end
end

local function moreAPI(v)
    if v.commodity then return C_AuctionHouse.RequestMoreCommoditySearchResults end
    return C_AuctionHouse.RequestMoreItemSearchResults
end
local function needsMore(s)
    local v=s.sample
    return v.depth and v.full==false and s.pages<MAX_EXTRA_PAGES and moreAPI(v)
       and NS.RequiredDepth and v.total<(NS.RequiredDepth(s.id) or 0)
end
local function accept(s, v)
    s.sample, s.sent = v, nil
    if not needsMore(s) then return publish(s) end
    s.nextAt = GetTime()+0.35
end
requestNext = function(s,ah,now)
    local v=s.sample
    if not needsMore(s) or (ah.HasSearchResults and not safe(ah.HasSearchResults,v.key)) then
        return publish(s)
    end
    local arg=v.commodity and s.id or v.key
    s.pages, s.sent=s.pages+1, now
    local ok,complete=pcall(moreAPI(v),arg)
    if run~=s or s.sample~=v then return end
    if not ok then return publish(s) end
    -- RequestMore* returns hasFullResults. False means wait for ADDED,
    -- not a failed query. A completed cache may emit no further event.
    if complete then
        local read, updated=pcall(readQuote,s,v.commodity,arg)
        if read and updated then accept(s,updated) end
    end
end

local function event(_, name, key)
    if next(abandoned) and not (issecretvalue and issecretvalue(key)) then
        local id
        if name=="COMMODITY_SEARCH_RESULTS_UPDATED" or name=="COMMODITY_SEARCH_RESULTS_ADDED" then id=key
        elseif name=="ITEM_SEARCH_RESULTS_UPDATED" or name=="ITEM_SEARCH_RESULTS_ADDED" then
            id=type(key)=="table" and key.itemID
        end
        if id and abandoned[id] then abandoned[id]=nil;return end
    end
    -- Auctionator 359 also uses the interaction manager on Forever.
    if name == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or name == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if not (Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Auctioneer)
           or key ~= Enum.PlayerInteractionType.Auctioneer then return end
        name = name == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "AUCTION_HOUSE_SHOW" or "AUCTION_HOUSE_CLOSED"
    end
    if name == "AUCTION_HOUSE_SHOW" then
        if open then return end
        open = true
        observeSearches()
        offers={}
        if NS.db and NS.Sniper and NS.Sniper.Session then
            NS.LoadCache()
            NS.Sniper.Session()
        end
        if NS.WatchAH then NS.WatchAH(true) end
        if NS.AHWindow then NS.AHWindow(true) end
        if NS.Refresh then NS.Refresh() end
    elseif name == "AUCTION_HOUSE_CLOSED" or name == "AUCTION_HOUSE_DISABLED" then
        if open == false and not run then return end
        open = false
        offers={}
        if NS.WatchAH then NS.WatchAH(false) end
        if NS.AHWindow then NS.AHWindow(false) end
        if run then finish("Preischeck beendet. Auktionshaus geschlossen.") end
        if NS.Refresh then NS.Refresh() end
    elseif run and run.sent then
        local s = run
        if s.group~=NS.db.group then return A.ResetGroup() end
        local reason = competingSearch()
        if reason then return finish("Preischeck gestoppt. " .. reason) end
        if name == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then return retry(s) end
        if issecretvalue and issecretvalue(key) then return end
        local added = name=="COMMODITY_SEARCH_RESULTS_ADDED" or name=="ITEM_SEARCH_RESULTS_ADDED"
        if added and not s.sample then return end
        local commodity = name=="COMMODITY_SEARCH_RESULTS_UPDATED" or name=="COMMODITY_SEARCH_RESULTS_ADDED"
        if s.kind~=nil and s.kind~=commodity then return end
        local id = commodity and key or (type(key) == "table" and key.itemID)
        if id ~= s.id then return end
        if s.sample then
            local previous=s.sample.key
            if commodity~=s.sample.commodity then return end
            if not commodity and ((previous.itemLevel or 0)~=(key.itemLevel or 0)
                or (previous.itemSuffix or 0)~=(key.itemSuffix or 0)
                or (previous.battlePetSpeciesID or 0)~=(key.battlePetSpeciesID or 0)) then return end
        end
        local ok, v = pcall(readQuote, s, commodity, key)
        if ok and v then accept(s,v) end
    end
end

frame:SetScript("OnEvent", event)
for _, name in ipairs({
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "AUCTION_HOUSE_DISABLED",
    "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED",
    "COMMODITY_SEARCH_RESULTS_ADDED", "ITEM_SEARCH_RESULTS_ADDED",
}) do
    pcall(frame.RegisterEvent,frame,name)
end
