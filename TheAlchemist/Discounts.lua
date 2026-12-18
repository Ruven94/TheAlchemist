local _, N = ...
local D = {}
N.Discounts = D

-- WoW Forever 1.60.1. Only persist prices from known Stormwind suppliers.
-- Other merchants take precedence while trading, even if they cost more.
local stormwind = {[1257]=true,[1286]=true,[1313]=true,[1326]=true,[5503]=true}
local standing = {"Hasserfüllt","Feindselig","Unfreundlich","Neutral","Freundlich",
                  "Wohlwollend","Respektvoll","Ehrfürchtig"}
local profile, live, queued = nil, {}, false

local function value(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end
local function read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok then return value(v) end
end
local function reputation()
    local f=read(C_Reputation and C_Reputation.GetFactionDataByID,72)
    if f and standing[value(f.reaction)] then return f.reaction end
    if GetFactionInfoByID then
        local ok,_,_,rank=pcall(GetFactionInfoByID,72)
        if ok and standing[value(rank)] then return rank end
    end
end

local function validRank(v)
    return v==0 or v==1 or v==2
end

local function bartering()
    local t=C_Traits
    local c=Constants and Constants.LegacyConsts
    local tree=c and c.LEGACY_TREE_PROFESSIONS_ID or 1187
    local config=t and read(t.GetConfigIDByTreeID,tree)
    local nodes=config and read(t.GetTreeNodes,tree)
    for _,id in ipairs(nodes or {}) do
        local node=read(t.GetNodeInfo,config,id)
        local active=node and node.activeEntry
        local entries=node and node.entryIDs or (active and {active.entryID})
        for _,entryID in ipairs(entries or {}) do
            local entry=read(t.GetEntryInfo,config,entryID)
            local definition=entry and read(t.GetDefinitionInfo,entry.definitionID)
            if definition and value(definition.spellID)==1225459 then
                -- currentRank can contain the talent editor's uncommitted changes.
                if active and active.entryID and active.entryID~=entryID then return 0 end
                local rank=value(node.activeRank)
                if validRank(rank) then return rank end
                if active and active.entryID==entryID and validRank(value(active.rank)) then
                    return active.rank
                end
            end
        end
    end
    -- A learned-spell flag by itself cannot distinguish the two ranks.
    local aura=read(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,1225459)
    local amount=aura and aura.points and value(aura.points[1])
    if type(amount)=="number" and (math.abs(amount)==5 or math.abs(amount)==10) then
        return math.abs(amount)/5
    end
end

local function notify()
    if N.db and N.Refresh then N.Refresh() end
end

function D.Refresh()
    if not N.db then return end
    local previous=profile
    local manual=N.db.barteringRank
    if not validRank(manual) then manual=nil end
    local p={db=N.db, owner=read(UnitGUID,"player"), reaction=read(reputation),
             learned=read(bartering), manual=manual}
    p.rank=manual or p.learned
    p.rep=p.reaction and p.reaction>=6 and 10 or 0
    p.discount=(p.rank or 0)*5
    profile=p
    if not previous or previous.db~=p.db or previous.owner~=p.owner
       or previous.reaction~=p.reaction or previous.learned~=p.learned then
        live={}
        notify()
    elseif previous.manual~=manual then notify() end
end

local function current()
    if N.db and (not profile or profile.db~=N.db) then D.Refresh() end
    return N.db and profile
end

function D.Status()
    local p=current()
    if not p then return "Rabatte werden geladen","" end
    local rep=p.reaction and (standing[p.reaction].." ("..p.rep.." %)") or "unbekannt"
    local rank=p.rank and (p.rank.."/2 ("..p.discount.." %)") or "unbekannt"
    local mode=p.manual and "manuell" or "Auto"
    local total=100-(100-p.rep)*(100-p.discount)/100
    local exact=p.rank and p.reaction
    local prefix=exact and "Rabatt" or "Berücksichtigt"
    local line=("Sturmwind  %s   ·   Feilschen  %s %s   ·   %s  %s %%"):format(
        rep,rank,mode,prefix,tostring(total):gsub("%.",","))
    local note="Ab Wohlwollend gelten bei Sturmwind-Händlern 10 % Rabatt. Feilschen senkt den verbleibenden Preis um 5 % je Rang. Bei beiden vollen Rabatten sparst du 19 %."
    if not exact then note=note.." Unbekannte Rabatte sind in der Schätzung ausgelassen." end
    return line,note.." Der angezeigte Händlerpreis enthält bereits alle Rabatte. Per Klick wechselst du zwischen Auto und den Rängen 0, 1 und 2."
end

function D.Cycle()
    local p=current()
    if not p then return D.Status() end
    if p.manual==2 then N.db.barteringRank=nil else N.db.barteringRank=(p.manual or -1)+1 end
    D.Refresh()
    return D.Status()
end

local function positive(v)
    return type(v)=="number" and v>0 and v<math.huge and v==math.floor(v)
end
function D.Record(id,pack,size)
    local p=current()
    if not p or not N.Items[id] or not N.Items[id].vendor or not positive(pack) or not positive(size) then return false end
    local guid=read(UnitGUID,"npc")
    local npc=guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    local row={pack=pack,size=size,owner=p.owner,npc=npc,reaction=p.reaction,learned=p.learned,rank=p.rank}
    live[id]=row
    if stormwind[npc] and p.owner then
        if type(N.db.stormwindPrices)~="table" then N.db.stormwindPrices={} end
        N.db.stormwindPrices[id]=row
    end
    return true
end

function D.Price(id)
    local p,item=current(),N.Items[id]
    if not p or not item or not item.vendor then return end
    local observed=live[id]
    if not observed then
        local cache=N.db.stormwindPrices
        local row=type(cache)=="table" and cache[id]
        if type(row)=="table" and stormwind[row.npc] and p.owner and row.owner==p.owner
           and p.reaction==row.reaction and p.learned==row.learned and p.rank==row.rank
           and positive(row.pack) and positive(row.size) then observed=row end
    end
    local pack,size,source,note
    if observed then
        pack,size=observed.pack,observed.size
        source=live[id] and "Händler live" or "SW gemessen"
        note=live[id] and "Endpreis beim geöffneten Händler." or "Letzter Endpreis bei einem Sturmwind-Händler für diesen Charakter."
    else
        -- Discounts apply to the pack. Preserve fractions of copper when
        -- allocating that price to individual vials (e.g. 162 / 5 = 32.4).
        size=5
        pack=math.floor(item.seed*size*(100-p.rep)*(100-p.discount)/10000)
        source=p.reaction and p.rank and "SW geschätzt" or "SW teilweise"
        if not p.reaction and not p.rank then source="Basispreis" end
        note=("Schätzung für Sturmwind mit %d %% Rufrabatt und %d %% Feilschen."):format(p.rep,p.discount)
        if not p.rank or not p.reaction then note=note.." Unbekannte Rabatte sind ausgelassen." end
    end
    note=note..(" %d Stück kosten %d Kupfer."):format(size,pack)
    return pack/size,source,{pack=pack,size=size,note=note,estimated=not observed}
end

local events=CreateFrame("Frame")
for _,name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","TRAIT_CONFIG_LIST_UPDATED",
    "TRAIT_CONFIG_UPDATED","TRAIT_NODE_CHANGED","UPDATE_FACTION","MERCHANT_SHOW","MERCHANT_CLOSED"}) do
    pcall(events.RegisterEvent,events,name)
end
events:SetScript("OnEvent",function(_,event)
    if not N.db then return end
    if event=="MERCHANT_CLOSED" then live={} notify() return end
    if event=="PLAYER_LOGIN" or event=="MERCHANT_SHOW" then
        live={}
        D.Refresh()
    elseif not queued then
        queued=true
        C_Timer.After(0,function() queued=false D.Refresh() end)
    end
end)
