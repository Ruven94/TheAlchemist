local _, N = ...
local S = {}
N.Sniper = S

local floor, min = math.floor, math.min
local interval, lifetime = 30*60, 7*86400
local modes = {fixed=true, percent=true, both=true}
local db, refs

-- A fast watch loop should carry no more weight than an occasional scan.
-- Retain the first price in each interval, even if later offers disappear.
local function validPrice(p)
    return type(p)=="number" and p>=1 and p<math.huge and p==floor(p)
end
local function recent(t, now)
    return type(t)=="number" and t<=now and now-t<lifetime
end
local function append(history, price, stamp)
    local last = history[#history]
    if not last or stamp-last.stamp>=interval then
        history[#history+1] = {price=price, stamp=stamp}
    end
end

-- Saved history is chronological. Enforce the same invariants on reload and
-- import only a native quote from versions predating this price history.
local function restore(id, now)
    local history = {}
    local old = db.marketHistory[id]
    if type(old)=="table" then
        for _, q in ipairs(old) do
            if type(q)=="table" and validPrice(q.price) and recent(q.stamp,now) then
                append(history,q.price,q.stamp)
            end
        end
    end
    local q = db.quotes[id]
    if #history==0 and type(q)=="table" and (q.source=="AH" or not q.source)
        and validPrice(q.price) and recent(q.stamp,now) then
        append(history,q.price,q.stamp)
    end
    db.marketHistory[id] = history
end

local function percentage(value)
    if type(value)=="string" then value=tonumber((value:gsub(",","."))) end
    if type(value)=="number" and value>=0 and value<=99.9 then
        return floor(value*10+0.5)/10
    end
end

-- v1.2 saved a mode on every row, even untouched rows. Its bulk buttons
-- wrote the same mode for every AH material without identifying the action.
-- Retain a uniform legacy selection as the initial baseline, so a later
-- global change can still reach those rows.
local function legacyBulkMode()
    local common
    -- Only these eight materials existed when v1.2 wrote the settings.
    for _,id in ipairs({8846,13422,13463,13465,13467,248823,13468,248822}) do
        local mode=db.sniperModes[id]
        if not modes[mode] or (common and mode~=common) then return nil end
        common=mode
    end
    return common
end

function S.Init(saved)
    db, refs = saved, {}
    if db.autoAH==nil then db.autoAH=true end
    db.sniper=nil
    for _, key in ipairs({"marketHistory","sniperModes","sniperPercents","sniperDefaults"}) do
        if type(db[key])~="table" then db[key]={} end
    end
    local migrate=not db.sniperRulesVersion
    local bulk=migrate and legacyBulkMode()
    db.allDiscount=percentage(db.allDiscount) or 10
    if not modes[db.allSniperMode] then db.allSniperMode="auto" end
    local now = N.Now()
    for id in pairs(N.Items) do
        local mode=db.sniperModes[id]
        if not modes[mode] then mode=nil end
        local pct=percentage(db.sniperPercents[id])
        -- Freeze the original mix. Later edits to target or manual prices
        -- alone must not silently switch a row between modes.
        if not modes[db.sniperDefaults[id]] then
            local fixed=db.aim[id]~=nil or db.manual[id]~=nil
            db.sniperDefaults[id]=fixed and "fixed" or "percent"
        end
        if migrate then
            -- Legacy files have no override flag. Only differences from
            -- the prior baseline can be identified as individual edits.
            if bulk and mode==bulk and not N.Items[id].vendor and not N.Items[id].product and id~=13423 then
                db.sniperDefaults[id]=bulk
            end
            if mode==db.sniperDefaults[id] then mode=nil end
            if pct==db.allDiscount then pct=nil end
        end
        db.sniperModes[id],db.sniperPercents[id]=mode,pct
        restore(id,now)
    end
    db.sniperRulesVersion=1
end

-- From this version on, presence in either sparse table records an explicit
-- choice, including a choice equal to the global value. Only nil unlinks it.
function S.GlobalMode() return db.allSniperMode end
function S.SetGlobalMode(mode)
    if mode~="auto" and not modes[mode] then return false end
    db.allSniperMode=mode
    return true
end
function S.Mode(id)
    if not N.Items[id] then return nil end
    if db.sniperModes[id] then return db.sniperModes[id] end
    if db.allSniperMode=="auto" then return db.sniperDefaults[id] end
    return db.allSniperMode
end
function S.SetMode(id, mode)
    if not N.Items[id] or (mode~=nil and not modes[mode]) then return false end
    db.sniperModes[id]=mode
    return true
end
function S.GlobalPercent() return db.allDiscount end
function S.SetGlobalPercent(value)
    local pct=percentage(value)
    if pct==nil then return false end
    db.allDiscount=pct
    return true
end
function S.Percent(id)
    return db.sniperPercents[id] or db.allDiscount
end
function S.SetPercent(id, value)
    if not N.Items[id] then return false end
    local pct=percentage(value)
    if value~=nil and pct==nil then return false end
    db.sniperPercents[id]=pct
    return true
end
function S.Overrides(id)
    return db.sniperPercents[id]~=nil, db.sniperModes[id]~=nil
end
function S.ResetOverrides(activeOnly)
    if activeOnly then
        for _,id in ipairs(N.ActiveMaterials()) do
            db.sniperPercents[id],db.sniperModes[id]=nil,nil
        end
    else
        db.sniperPercents,db.sniperModes={},{}
    end
    return true
end

local function reference(id, now)
    local values={}
    for _, q in ipairs(db.marketHistory[id] or {}) do
        if recent(q.stamp,now) then values[#values+1]=q.price end
    end
    local n=#values
    if n>0 then
        table.sort(values)
        local mid=floor((n+1)/2)
        local price=values[mid]
        if n%2==0 then price=floor((price+values[mid+1])/2) end
        local source=n==1 and "Eine eigene AH-Messung" or ("AH-Median über 7 Tage, "..n.." Messungen")
        return {price=price, source=source}
    end
    -- Never call N.Price here. It can return a manual value, a template,
    -- or the live offer about to be compared with this reference.
    local cache=N.cache and N.cache[id]
    if cache and validPrice(cache.price) then
        local days=cache.days
        if days==nil and type(cache.stamp)=="number" then days=(now-cache.stamp)/86400 end
        if type(days)=="number" and days>=0 and days<=2 then
            return {price=cache.price, source="Auctionator, höchstens 2 Tage alt"}
        end
    end
    return {source="Noch keine aktuelle Preisreferenz"}
end

-- Snapshot even empty references before live queries start. Cache refreshes
-- and search results must not change an existing reference during this visit.
function S.Session()
    refs={}
    local now=N.Now()
    for id in pairs(N.Items) do
        refs[id]=reference(id,now)
    end
end
function S.Reference(id)
    local r=refs[id] or reference(id,N.Now())
    return r.price, r.source
end

function S.Observe(id, price, stamp)
    if not N.Items[id] or not validPrice(price) then return end
    local now=N.Now()
    stamp=stamp or now
    if not recent(stamp,now) then return end
    local r=refs[id] or reference(id,now)
    refs[id]=r
    if not r.price then
        r.price, r.first, r.source=price, stamp, "Erste AH-Messung, warte auf nächsten Preis"
    elseif r.first and stamp>r.first then
        r.first, r.source=nil, "Erste AH-Messung dieser Sitzung"
    end
    local history=db.marketHistory[id]
    while history[1] and not recent(history[1].stamp,now) do table.remove(history,1) end
    append(history,price,stamp)
end

function S.Limit(id)
    local mode=S.Mode(id)
    local fixed=N.FixedLimit(id)
    if mode=="fixed" or (mode=="both" and (fixed==nil or fixed==0)) then return fixed end
    if refs[id] and refs[id].first then return nil end
    local price=S.Reference(id)
    if not price then return nil end
    -- Integer tenths of a percent keep the cap exact at whole-copper edges.
    local limit=floor(price*(1000-floor(S.Percent(id)*10+0.5))/1000)
    if mode=="both" then return min(fixed,limit) end
    return limit
end

-- Optional, read-only guard for a competing user-initiated AH operation.
function S.Busy()
    local f=ForeverAuctionSniper
    if type(f)~="table" then return false end
    local scan=f.Scanner
    return not not ((type(scan)=="table" and (scan.running or scan.inflight
        or (type(scan.details)=="table" and #scan.details>0)))
        or (type(f.Sniper)=="table" and f.Sniper.purchase))
end
