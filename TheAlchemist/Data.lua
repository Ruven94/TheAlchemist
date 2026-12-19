local addon, NS = ...
NS.Emblem = "Interface\\AddOns\\"..addon.."\\Emblem.tga"
local floor, max, ceil = math.floor, math.max, math.ceil

-- IDs, yield and reagent counts are for Forever 1.60.1, not Classic Era.
-- All amounts are whole copper. The last saved worksheet is only the initial
-- fallback, never an AH observation or a purchase receipt.
NS.Lab = 279990
NS.Groups = {
    flasks={13510,13512,13511,274276,NS.Lab},
    elixirs={250335,13454,13452,9206,250341,250333},
    potions={250935,250941,250954,250943,250936,250937},
    protections={13456,13457,13461,13459,13458},
}
-- Global catalogue for history, stock and receipts. A live plan uses one group.
NS.Products = {}
for _,group in ipairs({"flasks","elixirs","potions","protections"}) do
    for _,id in ipairs(NS.Groups[group]) do
        if id~=NS.Lab then NS.Products[#NS.Products+1]=id end
    end
end
NS.Products[#NS.Products+1]=NS.Lab
NS.Materials = {8846,13422,13463,13465,13467,248823,13468,248822,273125,8925,18256,3372,
    8838,13466,8839,8836,8831,3356,3818,4625,3819,3358,7070,7068,11176,3824,3369,7067}
NS.Items = {}
local function item(id, en, de, seed, aim, vendor)
    NS.Items[id] = {en=en, de=de, seed=seed, aim=aim, vendor=vendor}
end
item(8846, "Gromsblood", "Gromsblut", 6700, 6000)
item(13422, "Stonescale Eel", "Steinschuppenaal", 161, 161)
item(13463, "Dreamfoil", "Traumblatt", 7500, 6000)
item(13465, "Mountain Silversage", "Bergsilbersalbei", 1200, 1100)
item(13467, "Icecap", "Eiskappe", 1400)
item(248823, "Marefoil", "Mahrblatt", 19000)
item(13468, "Black Lotus", "Schwarzer Lotus", 170000)
item(248822, "Death Lotus", "Todeslotus", 18000)
item(273125, "Lich's Index Finger", "Zeigefinger des Lichs")
item(8925, "Crystal Vial", "Kristallphiole", 500, nil, true)
item(18256, "Imbued Vial", "Magieerfüllte Phiole", 6000, nil, true)
item(3372, "Leaded Vial", "Verbleite Phiole", 40, nil, true)
item(13423, "Stonescale Oil", "Steinschuppenöl")
item(8838, "Sungrass", "Sonnengras")
item(13466, "Plaguebloom", "Pestblüte")
item(8839, "Blindweed", "Blindkraut")
item(8836, "Arthas' Tears", "Arthas' Tränen")
item(8831, "Purple Lotus", "Lila Lotus")
item(3356, "Kingsblood", "Königsblut")
item(3818, "Fadeleaf", "Blassblatt")
item(4625, "Firebloom", "Feuerblüte")
item(3819, "Wintersbite", "Winterbiss")
item(3358, "Khadgar's Whisker", "Khadgars Schnurrbart")
item(7070, "Elemental Water", "Elementarwasser")
item(7068, "Elemental Fire", "Elementarfeuer")
item(11176, "Dream Dust", "Traumstaub")
item(3824, "Shadow Oil", "Schattenöl")
item(3369, "Grave Moss", "Grabmoos")
item(7067, "Elemental Earth", "Elementarerde")
item(13510, "Flask of the Titans", "Fläschchen der Titanen", 350000)
item(13512, "Flask of Supreme Power", "Fläschchen mit oberster Macht", 365000)
item(13511, "Flask of Distilled Wisdom", "Fläschchen mit destillierter Weisheit", 375000)
item(274276, "Flask of Natural Swiftness", "Fläschchen der natürlichen Schnelligkeit", 410000)
item(NS.Lab, "Alchemy Laboratory", "Alchemielabor")
item(250335, "Elixir of Greater Fortitude", "Elixier der großen Seelenstärke")
item(13454, "Greater Arcane Elixir", "Großes Arkanelixier")
item(13452, "Elixir of the Mongoose", "Elixier des Mungos")
item(9206, "Elixir of Greater Strength", "Elixier der großen Stärke")
item(250341, "Greater Mageblood Elixir", "Großes Magierblutelixier")
item(250333, "Greater Cleric's Elixir", "Großes Klerikerelixier")
item(250935, "Greater Spellblasting Potion", "Großer Trank des Zauberschlags")
item(250941, "Greater Frenzy Potion", "Großer Trank der Raserei")
item(250954, "Potion of Elemental Purging", "Trank der Elementarbannung")
item(250943, "Major Frenzy Potion", "Erheblicher Trank der Raserei")
item(250936, "Superior Spellblasting Potion", "Überragender Trank des Zauberschlags")
item(250937, "Major Spellblasting Potion", "Erheblicher Trank des Zauberschlags")
item(13456, "Greater Frost Protection Potion", "Großer Frostschutztrank")
item(13457, "Greater Fire Protection Potion", "Großer Feuerschutztrank")
item(13461, "Greater Arcane Protection Potion", "Großer Arkanschutztrank")
item(13459, "Greater Shadow Protection Potion", "Großer Schattenschutztrank")
item(13458, "Greater Nature Protection Potion", "Großer Naturschutztrank")
NS.Spells = {[17551]=13423,[3449]=3824}
NS.Items[3824].spell=3449
NS.Items[3824].yield=2
NS.Items[3824].reagents={[3818]=4,[3369]=4,[3372]=1}
NS.Items[13423].spell=17551
NS.Items[13423].yield=2
NS.Items[13423].reagents={[13422]=1,[3372]=1}
local function product(id, short, spell, mats)
    local p=NS.Items[id]
    p.short, p.spell, p.recipe, p.product = short, spell, mats, true
    p.reagents=mats
    NS.Spells[spell]=id
end
product(13510, "Titans", 17635, {[8846]=20, [13422]=3, [3372]=3, [13468]=1, [8925]=1})
product(13512, "Supreme Power", 17637, {[13463]=20, [13465]=6, [13468]=1, [8925]=1})
product(13511, "Distilled Wisdom", 17636, {[13463]=20, [13467]=6, [13468]=1, [8925]=1})
product(274276, "Natural Swiftness", 1293562, {[248822]=1, [248823]=18, [13467]=6, [18256]=1})
product(NS.Lab, "Alchemy Lab", 1263078, {[273125]=1, [8925]=1, [13463]=2})
-- Item and cast identities are different from the recipe row numbers in AH exports.
product(250335, "Greater Fortitude", 1250784, {[8838]=3,[8925]=1})
product(13454, "Greater Arcane", 17573, {[13463]=2,[13465]=1,[8925]=1})
product(13452, "Mongoose", 17571, {[13465]=2,[13466]=2,[8925]=1})
product(9206, "Greater Strength", 11472, {[8838]=1,[8846]=1,[8925]=1})
product(250341, "Greater Mageblood", 1250790, {[8839]=2,[8836]=1,[8925]=1})
product(250333, "Greater Cleric's", 1250782, {[8836]=2,[8831]=1,[8925]=1})
product(250935, "Gr. Spellblasting", 1251732, {[3356]=2,[3818]=1,[3372]=1})
product(250941, "Greater Frenzy", 1251738, {[4625]=3,[3818]=2,[3372]=1})
product(250954, "Elemental Purging", 1251752, {[4625]=2,[3819]=2,[8925]=1})
product(250943, "Major Frenzy", 1251740, {[13466]=2,[8839]=2,[8925]=1})
product(250936, "Sup. Spellblasting", 1251733, {[3819]=2,[3358]=2,[3372]=1})
product(250937, "Maj. Spellblasting", 1251734, {[13463]=2,[13465]=1,[8925]=1})
product(13456, "Frost Protection", 17575, {[7070]=1,[13463]=1,[8925]=1})
product(13457, "Fire Protection", 17574, {[7068]=1,[13463]=1,[8925]=1})
product(13461, "Arcane Protection", 17577, {[11176]=1,[13463]=1,[8925]=1})
product(13459, "Shadow Protection", 17578, {[3824]=1,[13463]=1,[8925]=1})
product(13458, "Nature Protection", 17576, {[7067]=1,[13463]=1,[8925]=1})
for group,ids in pairs(NS.Groups) do
    for _,id in ipairs(ids) do
        NS.Items[id].group=group
        if group=="flasks" and id~=NS.Lab then NS.Items[id].flask=true end
    end
end
-- The shopping recipe breaks oil down. The actual spell consumes finished oil.
NS.Items[13510].reagents={[8846]=20,[13423]=6,[13468]=1,[8925]=1}

-- A category includes the ingredients of both oil routes, independent of
-- quantities and prices. Keep rows in catalogue order when switching plans.
local members,materials={},{}
local function includeRecipe(set,id)
    for mat in pairs(NS.Items[id].recipe) do set[mat]=true end
    if id==13459 then
        for mat in pairs(NS.Items[3824].reagents) do set[mat]=true end
    end
end
for group,ids in pairs(NS.Groups) do
    local set,list={},{}
    for _,id in ipairs(ids) do
        set[id]=true
        includeRecipe(set,id)
        if id==13510 then set[13423]=true end
    end
    for _,id in ipairs(NS.Materials) do
        if set[id] then list[#list+1]=id end
    end
    members[group],materials[group]=set,list
end
local function activeGroup()
    return NS.db and NS.Groups[NS.db.group] and NS.db.group or "flasks"
end
function NS.ActiveProducts() return NS.Groups[activeGroup()] end
function NS.ActiveMaterials() return materials[activeGroup()] end
function NS.InGroup(id,group)
    local set=members[group or activeGroup()]
    return set and set[id]==true or false
end
function NS.SetGroup(group)
    if not NS.db or not NS.Groups[group] or NS.db.group==group then return false end
    if NS.BeforeGroupChange then NS.BeforeGroupChange() end
    NS.db.group=group
    if NS.WatchVisibility then NS.WatchVisibility() end
    if NS.Refresh then NS.Refresh() end
    return true
end

NS.Intervals={1,2,3,5,10,15,30,45,60}
function NS.Init(saved)
    local db = type(saved)=="table" and saved or {}
    local first = not db.version
    for _, k in ipairs({"qty","done","aim","manual","quotes","vendor","stock","seen","history","points"}) do
        if type(db[k])~="table" then db[k]={} end
    end
    db.fee = tonumber(db.fee) or 5
    db.version = 1
    if first then
        for id,info in pairs(NS.Items) do
            if info.flask then db.qty[id]=5 end
            db.aim[id]=info.aim
        end
    end
    for _,id in ipairs(NS.Products) do
        if not NS.Items[id].flask and db.qty[id]==nil then db.qty[id]=0 end
    end
    if not NS.Groups[db.group] then db.group="flasks" end
    if db.shadowMode~="craft" and db.shadowMode~="buy" then db.shadowMode="auto" end
    NS.db, NS.cache = db, {}
    if NS.Trends then NS.Trends.Init(db) end
    if NS.Supply then NS.Supply.Init(db) end
    if NS.Sniper then NS.Sniper.Init(db) end
    -- Older profiles stored the last running state. It must not arm a new visit.
    db.autoWatch=false
    if db.autoAH==nil then db.autoAH=true end
    -- Replace the old 15 s default once. Keep deliberate slower settings,
    -- including 15 s if the user picks it again after this upgrade.
    if not db.fastWatch and db.interval==15 then db.interval=1 end
    db.fastWatch=true
    local interval=NS.Intervals[1]
    for _,v in ipairs(NS.Intervals) do if db.interval==v then interval=v end end
    db.interval=interval
    return db, first
end

function NS.Now() return GetServerTime and GetServerTime() or time() end
function NS.Print(s)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff8ae2b0The|cfff2ce85Alchemist|r  "..tostring(s)) end
end
function NS.Name(id)
    local obj = NS.Items[id]
    if not obj then return tostring(id) end
    local get = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
    local name = get and get(id)
    if name and name~="" then return name end
    return (GetLocale and GetLocale()=="deDE") and obj.de or obj.en
end
local function bagCount(id)
    local f=(C_Item and C_Item.GetItemCount) or GetItemCount
    if f then
        local ok, n=pcall(f,id,false,false,false)
        if ok and not (issecretvalue and issecretvalue(n)) and type(n)=="number" and n>=0 then return n end
    end
end
function NS.Count(id)
    return bagCount(id) or 0
end
-- A merchant click must distinguish an unreadable bag count from zero.
NS.ReadBagCount=bagCount

-- A per-character snapshot is the shopping exclusion. Its absence means
-- normal bag counting. Crafting, purchase receipts and valuation always
-- see the physical inventory through Count, regardless of this setting.
function NS.UsesBags()
    return not NS.db or type(NS.db.bagReserve)~="table"
end
function NS.ResetReserve(activeOnly)
    if NS.UsesBags() then return false end
    local reserve=activeOnly and NS.db.bagReserve or {}
    if not activeOnly or NS.InGroup(13423) then reserve[13423]=NS.Count(13423) end
    for _,id in ipairs(activeOnly and NS.ActiveMaterials() or NS.Materials) do reserve[id]=NS.Count(id) end
    NS.db.bagReserve=reserve
    if NS.Refresh then NS.Refresh() end
    return true
end
function NS.ToggleBags()
    if not NS.db then return true end
    if NS.UsesBags() then
        NS.db.bagReserve={}
        NS.ResetReserve()
        return false
    end
    NS.db.bagReserve=nil
    if NS.Refresh then NS.Refresh() end
    return true
end

local function shoppingCount(id)
    if NS.UsesBags() then return NS.Count(id),0 end
    local reserve=NS.db.bagReserve
    local held=tonumber(reserve[id]) or 0
    local count=bagCount(id)
    if not count then return 0,0 end
    -- If a pre-1.12 shopping trip excluded bag stock, initialize only the
    -- newly supported reagents on the first successful bag read. Existing
    -- snapshot quantities (including explicit zeroes) must survive upgrades.
    if reserve[id]==nil and NS.Items[id] and not NS.Items[id].product then
        held=count
        reserve[id]=held
    end
    -- If some of the original stock was used, later receipts must count
    -- immediately. An unavailable bag read must never erase the snapshot.
    if count<held then
        held=count
        reserve[id]=held
    end
    return count-held,held
end
function NS.Reserved(id)
    local _,held=shoppingCount(id)
    return held
end
function NS.Money(n)
    if not n then return "–" end
    local a=floor(math.abs(n)+0.5)
    local frac = (a%100==0) and string.format("%02d",floor(a%10000/100)) or string.format("%04d",a%10000)
    return (n<0 and "-" or "")..floor(a/10000)..","..frac
end
function NS.Parse(value)
    local s=tostring(value or ""):lower():gsub("%s",""):gsub(",",".")
    if s=="" then return nil end
    if s:match("^%d+%.?%d?%d?%d?%d?g?$") or s:match("^%.%d%d?%d?%d?g?$") then
        s=s:gsub("g$","")
        if not s:match("%.%d%d%d%d%d") and tonumber(s) and tonumber(s)<=9999999 then return floor(tonumber(s)*10000+0.5) end
    end
    local total, last = 0, 100000
    local values={g=10000,s=100,k=1,c=1}
    while #s>0 do
        local number, unit, rest=s:match("^(%d+)([gskc])(.*)$")
        local v=values[unit]
        if not v or v>=last then return false end
        total, last, s = total + tonumber(number)*v, v, rest
        if total>99999990000 then return false end
    end
    return total
end

-- Cache timestamps are coarse (Auctionator reports days). Do not advertise
-- them as live, overwrite a manual lock, or resurrect an explicitly empty result.
function NS.LoadCache()
    if not NS.Auction or not NS.Auction.Cached then return end
    for id,it in pairs(NS.Items) do
        if not it.vendor and id~=13423 then
            local ok,p,stamp,days=pcall(NS.Auction.Cached,id)
            if ok and p and p>0 then NS.cache[id]={price=p,stamp=stamp,days=days} end
        end
    end
end
function NS.OnQuote(id, price, stamp, source, quantity, depth, productLevels)
    if not NS.Items[id] then return end
    stamp=stamp or NS.Now()
    if type(stamp)~="number" or stamp~=stamp or stamp<=0 or stamp>=math.huge then return end
    if source=="AH" and stamp>NS.Now() then return end
    if price~=nil and (type(price)~="number" or price<=0 or price>=math.huge or price~=floor(price)) then return end
    local quote={price=price,stamp=stamp,source=source,quantity=quantity,depth=depth}
    if NS.Trends then NS.Trends.Record(id,price,stamp,source,quote,productLevels) end
    if NS.Sniper and source=="AH" and price then NS.Sniper.Observe(id,price,stamp) end
    NS.db.quotes[id]=quote
    if NS.CheckDeal then NS.CheckDeal(id) end
    if NS.Refresh then NS.Refresh() end
end
function NS.ScanStatus(text,done)
    NS.status=NS.Purchase and NS.Purchase.RecentMessage and NS.Purchase.RecentMessage() or text
    if done and NS.WatchDone then NS.WatchDone() end
    if NS.Refresh then NS.Refresh() end
end
function NS.Price(id, aim)
    local db, it=NS.db, NS.Items[id]
    if aim and db.aim[id]~=nil then return db.aim[id],"Ziel" end
    if db.manual[id]~=nil then return db.manual[id],"Manuell" end
    if it.vendor then
        if NS.Discounts then return NS.Discounts.Price(id) end
        if db.vendor[id] then return db.vendor[id],"Händler" end
        return it.seed,"Basispreis"
    end
    local q, cache=db.quotes[id], NS.cache[id]
    if q and cache and cache.stamp and cache.stamp>q.stamp then q=nil end
    if q then
        if q.price==nil then return nil,"Kein Angebot",q end
        return q.price,NS.Now()-q.stamp<300 and "AH frisch" or "AH zuletzt",q
    end
    if cache then return cache.price,"Auctionator",cache end
    if not it.seed then return nil,"Kein Preis" end
    return it.seed,"Vorlage"
end
function NS.Cut(price)
    if not price then return nil end
    return floor(price*NS.db.fee/100)
end
function NS.BreakEven(cost)
    if cost==nil then return nil end
    if cost<=0 then return 0 end
    if NS.db.fee>=100 then return nil end
    return floor((cost-1)*100/(100-NS.db.fee))+1
end
-- A shopping run is independent of the financial plan. Successful crafts
-- reduce remaining quantities, but do not erase the planned profit comparison.
-- A confirmed cast can finish after the user switches categories.
function NS.SavedRemaining(id) return max(0,(NS.db.qty[id] or 0)-(NS.db.done[id] or 0)) end
function NS.Remaining(id) return NS.InGroup(id) and NS.SavedRemaining(id) or 0 end
-- The preference survives logout. The actual AH credits are session-only.
function NS.UsesSharedMail()
    return not NS.db or NS.db.sharedMail~=false
end
function NS.ToggleSharedMail()
    if not NS.db then return true end
    NS.db.sharedMail=not NS.UsesSharedMail()
    if NS.Refresh then NS.Refresh() end
    return NS.db.sharedMail
end
function NS.Pending(id,group)
    if not NS.Transit then return 0 end
    if NS.UsesSharedMail() then return NS.Transit.Pending(id) end
    return NS.Transit.Pending(id,group or activeGroup())
end
local function directNeed(id,group)
    local q=0
    for _,f in ipairs(NS.Groups[group or activeGroup()]) do
        local each=NS.Items[f].reagents[id]
        if each then q=q+each*NS.SavedRemaining(f) end
    end
    return q
end
-- Reserve stock for ordinary potion recipes first. A negative offset is
-- surplus stock available for the oil itself. Do not count it a second time.
function NS.ShadowCrafts(group)
    if not NS.InGroup(13459,group) then return 0 end
    local q=NS.SavedRemaining(13459)
    if q<=0 then return 0 end
    q=q-shoppingCount(3824)-NS.Pending(3824,group)
    if q<=0 then return 0 end
    local base={}
    for mat in pairs(NS.Items[3824].reagents) do
        base[mat]=directNeed(mat,group)-shoppingCount(mat)-NS.Pending(mat,group)
    end
    if NS.ShadowPlan then return NS.ShadowPlan(q,false,base,"shopping").craft end
    return NS.db.shadowMode=="craft" and ceil(q/2) or 0
end
function NS.Need(id,group)
    if not NS.db or not NS.InGroup(id,group) then return 0 end
    if id==13423 then return 6*NS.SavedRemaining(13510) end
    if id==13422 then return ceil(NS.Missing(13423,group)/NS.Items[13423].yield) end
    local q=directNeed(id,group)
    if id==3372 then q=q+NS.Need(13422,group) end
    if id==3824 then return max(0,q-2*NS.ShadowCrafts(group)) end
    local n=NS.Items[3824].reagents[id]
    return n and q+n*NS.ShadowCrafts(group) or q
end
function NS.Missing(id,group)
    if not NS.InGroup(id,group) then return 0 end
    return max(0,NS.Need(id,group)-shoppingCount(id)-NS.Pending(id,group))
end
-- The Mini pools open recipe quantities, then subtracts the shared supply
-- once. Reading the other plans must never switch tabs or change a cart.
function NS.VialSummary(id)
    local v={need=0,groups={}}
    for group in pairs(NS.Groups) do
        local n=NS.Need(id,group)
        v.groups[group]=n
        v.need=v.need+n
    end
    v.available,v.reserved=shoppingCount(id)
    v.missing=max(0,v.need-v.available)
    return v
end
function NS.FixedLimit(id)
    if NS.db.aim[id]~=nil then return NS.db.aim[id] end
    return NS.db.manual[id]
end
function NS.Limit(id)
    if NS.Sniper then return NS.Sniper.Limit(id) end
    return NS.FixedLimit(id)
end
function NS.List(marketOnly)
    local rows={}
    local group=activeGroup()
    for _,id in ipairs(NS.ActiveMaterials()) do
        local qty=NS.Missing(id)
        if qty>0 and (not marketOnly or not NS.Items[id].vendor) then
            rows[#rows+1]={id=id,qty=qty,group=group}
        end
    end
    return rows
end
function NS.ScanScope()
    local mode=NS.db.scanMode
    return (mode=="plan" or mode=="all") and mode or "group"
end
function NS.MarketIDs(mode)
    local onlyPlan=mode==true or mode=="plan"
    local ids,mats,products={},{},{}
    local scope=mode=="all" and NS.Products or NS.Groups[mode] or NS.ActiveProducts()
    for _,id in ipairs(scope) do
        if not onlyPlan or (NS.db.qty[id] or 0)>0 then
            products[#products+1]=id
            includeRecipe(mats,id)
        end
    end
    for _,id in ipairs(NS.Materials) do
        if mats[id] and not NS.Items[id].vendor then ids[#ids+1]=id end
    end
    -- Cost history needs reagent quotes by the time the first product
    -- arrives, including the first scan on a character with no history.
    for _,id in ipairs(products) do ids[#ids+1]=id end
    return ids
end
