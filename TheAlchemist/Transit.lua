local _, NS = ...
local Transit = {}
NS.Transit = Transit

-- Session-only shopping credits. The ledger still learns prices and ownership
-- exclusively from invoices and stock entries, never from an attempted buy.
local eligible = {}
for _, id in ipairs(NS.Materials) do
    if not NS.Items[id].vendor then eligible[id] = true end
end
local pending, bids, order = {}, {}, nil
local timeout = 20

local function integer(v)
    return not (issecretvalue and issecretvalue(v)) and type(v) == "number"
        and v >= 0 and v < math.huge and v == math.floor(v)
end

local function refresh()
    if NS.db and NS.Refresh then NS.Refresh() end
end

-- Record the plan when the player confirms, not when the server answers.
-- Even in shared mode keep the original allocations for later switching.
local function purchaseGroup(id)
    if NS.InGroup(id) then return NS.db and NS.db.group or "flasks" end
    -- External purchases can concern an ingredient outside the current plan.
    -- Only infer a different category when the ingredient has just one use.
    local owner
    for group in pairs(NS.Groups) do
        if NS.InGroup(id,group) then
            if owner then return nil end
            owner=group
        end
    end
    return owner
end

function Transit.Pending(id, group)
    local row = pending[id]
    if not row then return 0 end
    local total = 0
    for _, lot in ipairs(row) do
        if not group or group == lot.group then total = total + lot.qty end
    end
    return total
end

local function add(id, qty, group)
    local row = pending[id] or { bags = NS.ReadBagCount(id) }
    local last = row[#row]
    if last and last.group == group then
        last.qty = last.qty + qty
    else
        row[#row+1] = { group = group, qty = qty }
    end
    pending[id] = row
end

function Transit.Set(id, qty)
    if not eligible[id] or not integer(qty) then return false end
    pending[id] = nil
    if qty > 0 then add(id, qty, purchaseGroup(id)) end
    refresh()
    return true
end

function Transit.Reset(activeOnly)
    if activeOnly then
        for id, row in pairs(pending) do
            if NS.InGroup(id) then
                if NS.UsesSharedMail() then pending[id] = nil
                else
                    for i = #row, 1, -1 do
                        if row[i].group == NS.db.group then table.remove(row,i) end
                    end
                    if #row == 0 then pending[id] = nil end
                end
            end
        end
    else
        pending, bids, order = {}, {}, nil
    end
    refresh()
end

local function reconcile(id)
    local row = pending[id]
    if not row then return false end
    local current = NS.ReadBagCount(id)
    if not current then return false end
    local arrived = current - (row.bags or current)
    row.bags = current
    if arrived <= 0 then return false end
    -- The bag event has no purchase ID. Release the oldest lots first so
    -- the same increase cannot settle several plans at once.
    while arrived > 0 and row[1] do
        local used = math.min(arrived, row[1].qty)
        arrived = arrived - used
        row[1].qty = row[1].qty - used
        if row[1].qty == 0 then table.remove(row, 1) end
    end
    if #row == 0 then pending[id] = nil end
    return true
end

function Transit.Snapshot()
    local changed = false
    for id in pairs(pending) do
        if reconcile(id) then changed = true end
    end
    if changed then refresh() end
    return changed
end

local function credit(request)
    if not request or GetTime() > request.untilTime then return end
    reconcile(request.id)
    add(request.id, request.qty, request.group)
    refresh()
end

-- The commodity success event has no item or quantity. Observe only the actual
-- confirmation, not the initial price request. Ignore overlapping confirmations
-- rather than crediting the wrong ingredient.
local function confirm(id, qty)
    local now = GetTime()
    if order and order.untilTime >= now then
        order = {untilTime = now + timeout, ambiguous = (order.ambiguous or 1) + 1}
    elseif integer(id) and eligible[id] and integer(qty) and qty > 0 then
        order = {id = id, qty = qty, group = purchaseGroup(id), untilTime = now + timeout}
    else
        order = {untilTime = now + timeout, ambiguous = 1}
    end
end

-- For a non-commodity listing, require an exact auction ID, quantity and
-- buyout. A bid by itself never updates the list. Only read cached results.
local function observeBid(auctionID, amount)
    if not integer(auctionID) or not integer(amount) or amount == 0 then return end
    local ah = C_AuctionHouse
    local offer = ah.GetAuctionInfoByID(auctionID)
    local key = offer and offer.itemKey
    if not key or not eligible[key.itemID] then return end
    for i = 1, ah.GetNumItemSearchResults(key) do
        local row = ah.GetItemSearchResultInfo(key, i)
        if row and row.auctionID == auctionID and row.buyoutAmount == amount
            and integer(row.quantity) and row.quantity > 0 then
            bids[auctionID] = {id = key.itemID, qty = row.quantity, group = purchaseGroup(key.itemID),
                untilTime = GetTime() + timeout}
            return
        end
    end
end

local hooked = {}
local function install()
    if not (C_AuctionHouse and hooksecurefunc) then return end
    local function watch(name, fn)
        if not hooked[name] and C_AuctionHouse[name] then
            hooked[name] = pcall(hooksecurefunc, C_AuctionHouse, name, fn)
        end
    end
    watch("ConfirmCommoditiesPurchase", confirm)
    watch("PlaceBid", function(...) pcall(observeBid, ...) end)
end

local events = CreateFrame("Frame")
for _, name in ipairs({"PLAYER_LOGIN", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED",
    "AUCTION_HOUSE_DISABLED","PLAYER_INTERACTION_MANAGER_FRAME_SHOW","PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
    "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_SHOW_ERROR",
    "AUCTION_HOUSE_PURCHASE_COMPLETED", "BAG_UPDATE_DELAYED"}) do
    pcall(events.RegisterEvent, events, name)
end
events:SetScript("OnEvent", function(_, event, auctionID)
    if event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local auctioneer=Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Auctioneer
        if not auctioneer or auctionID~=auctioneer then return end
        event=event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "AUCTION_HOUSE_SHOW" or "AUCTION_HOUSE_CLOSED"
    end
    if event == "PLAYER_LOGIN" or event == "AUCTION_HOUSE_SHOW" then
        install()
    elseif event == "BAG_UPDATE_DELAYED" then
        Transit.Snapshot()
    elseif event=="AUCTION_HOUSE_SHOW_ERROR" and NS.Purchase and NS.Purchase.Busy() then
        local p=NS.Purchase.Current()
        if p.state=="sent" then return end
        bids, order = {}, nil
    elseif event == "AUCTION_HOUSE_CLOSED" or event=="AUCTION_HOUSE_DISABLED" or event == "AUCTION_HOUSE_SHOW_ERROR" then
        bids, order = {}, nil
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        if integer(auctionID) then
            local request = bids[auctionID]
            bids[auctionID] = nil
            credit(request)
        end
    elseif order then
        local request = order
        order = nil
        if request.ambiguous then
            request.ambiguous = request.ambiguous - 1
            if request.ambiguous > 0 then order = request end
        elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
            credit(request)
        end
    end
end)
install()
