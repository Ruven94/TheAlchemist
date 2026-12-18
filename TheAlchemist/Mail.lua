local _, NS = ...
local Mail = {}
NS.Mail = Mail

-- Only query headers, invoices and item metadata. Never open or collect a letter.
local day = 86400
local mailType = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
local active, generation, snapshot = false, 0, {}
local function number(n)
    if type(n) == "number" and n >= 0 and n == math.floor(n) then return n end
end

function Mail.IsOpen()
    if active or (MailFrame and MailFrame:IsShown()) then return true end
    local check = C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
    return not not (mailType and check and check(mailType))
end

local function itemNames()
    -- If the item cache is cold, a seller invoice has no attachment to
    -- identify it. Accept alternative German names only as exact matches,
    -- so the laboratory blueprint never counts as a crafted laboratory.
    local result = {["Lichs Zeigefinger"]=273125, ["Alchemielaboratorium"]=279990}
    for id, item in pairs(NS.Items) do
        if item.en then result[item.en] = id end
        if item.de then result[item.de] = id end
        local localized = NS.Name(id)
        if localized then result[localized] = id end
    end
    return result
end

local function readInvoice(index, names, now)
    local role, name, _, bid, _, deposit, cut, _, _, _, count = GetInboxInvoiceInfo(index)
    if role ~= "seller" and role ~= "buyer" then return end -- excludes pending payments
    local _, _, _, subject, money, cod, days, _, _, returned, _, _, gm = GetInboxHeaderInfo(index)
    if returned or gm or (cod or 0) > 0 or type(days) ~= "number" or days < 0 then return end

    local qty = number(count)
    if not qty or qty == 0 then
        qty = tonumber(type(subject) == "string" and subject:match("%((%d+)%)%s*$") or "")
    end
    local id = names[name]
    if not id and type(name) == "string" then
        id = names[(name:gsub("%s*%(%d+%)%s*$", ""))] or tonumber(name:match("|Hitem:(%d+)"))
    end
    if role == "buyer" and GetInboxItem and (not id or not qty) then
        -- Large lots can arrive split across several attachment slots.
        local attached = 0
        for slot = 1, ATTACHMENTS_MAX_RECEIVE or 12 do
            local _, itemID, _, amount = GetInboxItem(index, slot)
            if itemID then
                if id and id ~= itemID then return end
                id = itemID
                attached = attached + (number(amount) or 0)
            end
        end
        if not qty and attached > 0 then qty = attached end
    end
    if not NS.Items[id] then return end
    qty = qty or 1
    if qty < 1 then return end

    -- bid is the winning total for the whole lot, even for an instant buyout.
    -- Sale proceeds in the envelope also contain the refunded listing deposit.
    local gross, fee, net = number(bid), nil, nil
    if role == "seller" then
        if not number(money) or money == 0 then return end
        fee = number(cut)
        if gross and gross > 0 and fee then
            net = gross - fee
            -- Incomplete invoice fields occasionally arrive in a later update.
            -- Never count an inconsistent payout and a corrected copy separately.
            if number(deposit) and net + deposit ~= money then return end
        elseif number(deposit) then
            net = money - deposit
            if fee then gross = net + fee end
            if gross and gross > 0 then fee = gross - net else gross = nil end
        end
        if not net or net < 0 or (fee and fee < 0) then return end
    else
        if not gross or gross == 0 then return end
        net = gross
    end

    -- A normal AH letter has 30 days to live. This estimates arrival, not posting.
    local expires = now + math.floor(days * day + 0.5)
    return {
        kind = role == "seller" and "sale" or "purchase", id = id, qty = qty,
        net = net, gross = gross, fee = fee, stamp = math.min(now, expires - 30 * day),
    }, expires
end

-- GetInboxInvoiceInfo exposes no auction or message ID. Match each previous copy
-- once per scan, allowing a few seconds of expiration jitter. Never key by inbox
-- position, read state, localized subject, or a counterparty that can load later.
local function identify(state, used, nextSnapshot, record, expires, now)
    local base = table.concat({"ah", record.kind, record.id, record.qty, record.net}, ":")
    -- Some clients cache a fixed daysLeft until the next inbox refresh. Preserve
    -- that snapshot's expiration even after a long pause with the mailbox open.
    local token = base .. ":" .. (expires - now)
    expires = snapshot[token] or expires
    nextSnapshot[token] = expires
    local slots = state[base]
    if not slots then slots = {}; state[base] = slots end
    local best, distance, ordinal = nil, 5, 1
    for _, slot in ipairs(slots) do
        local diff = math.abs(slot[1] - expires)
        if diff == 0 then ordinal = ordinal + 1 end
        if not used[slot] and diff < distance then best, distance = slot, diff end
    end
    if not best then
        best = {expires, ordinal}
        slots[#slots + 1] = best
    end
    used[best] = true
    record.stamp = math.min(now, best[1] - 30 * day)
    record.key = base .. ":" .. best[1] .. ":" .. best[2]
end

local function prune(state, now)
    for base, slots in pairs(state) do
        for i = #slots, 1, -1 do
            if slots[i][1] < now - day then table.remove(slots, i) end
        end
        if #slots == 0 then state[base] = nil end
    end
end

function Mail.Scan()
    if not Mail.IsOpen() then return 0, "Bitte zuerst den Briefkasten öffnen." end
    if not NS.db then return 0, "TheAlchemist lädt noch." end
    if not (GetInboxNumItems and GetInboxHeaderInfo and GetInboxInvoiceInfo) then
        return 0, "Der Client stellt keine AH-Abrechnungen bereit."
    end
    local now = GetServerTime and GetServerTime() or time()
    local names, used, records, nextSnapshot = itemNames(), {}, {}, {}
    NS.db.mailState = NS.db.mailState or {}
    local state = NS.db.mailState
    prune(state, now)
    local loaded, total = GetInboxNumItems()
    local failed = false
    for i = 1, loaded or 0 do
        local ok, record, expires = pcall(readInvoice, i, names, now)
        if not ok then
            failed = true
        elseif record then
            identify(state, used, nextSnapshot, record, expires, now)
            if not (NS.db.seen and NS.db.seen[record.key]) then records[#records + 1] = record end
        end
    end
    snapshot = nextSnapshot
    table.sort(records, function(a, b)
        if a.stamp ~= b.stamp then return a.stamp < b.stamp end
        if a.kind ~= b.kind then return a.kind == "purchase" end
        return a.key < b.key
    end)
    local added = 0
    for _, record in ipairs(records) do
        if NS.RecordMail(record) then added = added + 1 end
    end
    if added > 0 and NS.Refresh then NS.Refresh() end
    if failed then return added, "Einzelne Briefe konnten noch nicht geprüft werden." end
    if total and loaded and total > loaded then
        return added, "Weitere Briefe werden beim Nachladen erfasst."
    end
    return added
end

local function scanIfOpen()
    if NS.db and Mail.IsOpen() then Mail.Scan() end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, kind)
    if event == "MAIL_INBOX_UPDATE" then
        scanIfOpen()
        return
    end
    if event ~= "MAIL_SHOW" and event ~= "MAIL_CLOSED" and (not mailType or kind ~= mailType) then return end
    local open = event == "MAIL_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW"
    if open == active then return end
    active, generation = open, generation + 1
    if not open then snapshot = {}; return end
    scanIfOpen()
    local ticket = generation
    for _, delay in ipairs({0.25, 1.5, 4}) do
        C_Timer.After(delay, function()
            if generation == ticket and active then scanIfOpen() end
        end)
    end
end)
