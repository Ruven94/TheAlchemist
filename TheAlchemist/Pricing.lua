local _,N=...
local ceil,floor,min,max=math.ceil,math.floor,math.min,math.max
local function round(n) return floor(n+.5) end
local function demand(mat,stopAt)
    local total,largest=0,0
    for _,id in ipairs(N.ActiveProducts()) do
        if id==stopAt then break end
        local n=N.Items[id].recipe[mat] or 0
        total=total+n*(N.db.qty[id] or 0)
        largest=max(largest,n)
    end
    return total,largest
end
function N.RequiredDepth(mat)
    if not N.InGroup(mat) then return 0 end
    local plan,one=demand(mat)
    local oil=N.Items[3824].reagents[mat]
    if oil and N.InGroup(13459) and N.db.shadowMode~="buy" then
        plan=plan+oil*ceil((N.db.qty[13459] or 0)/2)
        one=max(oil,one)
    end
    return max(1,plan,one)
end

-- Some realms sell indivisible lots. For ordinary batch sizes, minimize cash
-- outlay to cover the need. Take each auction at most once. Limit work on
-- huge markets; in that case use complete cheapest-unit lots and mark it.
local function bundles(lots,n)
    local amount,total,parts=0,0,{}
    for _,lot in ipairs(lots) do
        amount=amount+lot.qty
        total=total+lot.total
        parts[#parts+1]=lot
        if amount>=n then break end
    end
    if amount<=n then return amount,total,parts end
    if n*#lots>180000 then return amount,total,parts,true end
    local best={[0]={amount=0,total=0}}
    for _,lot in ipairs(lots) do
        for i=n-1,0,-1 do
            local prev=best[i]
            if prev then
                local j=min(n,i+lot.qty)
                local value=prev.total+lot.total
                local current=best[j]
                if not current or value<current.total or (value==current.total and i+lot.qty>current.amount) then
                    best[j]={amount=i+lot.qty,total=value,lot=lot,prev=prev}
                end
            end
        end
    end
    local path=best[n]
    amount,total,parts=path.amount,path.total,{}
    while path.lot do
        table.insert(parts,1,path.lot)
        path=path.prev
    end
    return amount,total,parts
end

-- The Lab consumes only supply left after the flask plan. Reserve whole
-- auctions by identity and credit any overfill at its original cost basis.
local function fromMarket(q,n,after,base)
    local depth=q.depth
    local amount,total,parts,approx=0,0,{}
    local carried,credit=0,0
    if depth and not depth.commodity and depth.lots and #depth.lots>0 then
        local lots=depth.lots
        if base then
            local taken={}
            for _,lot in ipairs(base.parts) do taken[lot]=true end
            lots={}
            for _,lot in ipairs(depth.lots) do
                if not taken[lot] then lots[#lots+1]=lot end
            end
            if base.amount>after then
                carried=min(n,base.amount-after)
                credit=round(base.paid*(after+carried)/base.amount)-round(base.paid*after/base.amount)
            end
        end
        if n>carried then amount,total,parts,approx=bundles(lots,n-carried) end
        if base and base.approx then approx=true end
    else
        local levels=depth and depth.levels or {{price=q.price,qty=q.quantity or n}}
        for _,level in ipairs(levels) do
            local skip=min(after,level.qty)
            after=after-skip
            local take=min(n-amount,level.qty-skip)
            if take>0 then
                local value=take*level.price
                amount,total=amount+take,total+value
                parts[#parts+1]={qty=take,total=value}
            end
            if amount>=n then break end
        end
    end
    return {amount=amount+carried,paid=total,parts=parts,approx=approx,carried=carried,credit=credit}
end
-- Per-quote cache stays out of SavedVariables. Replacing an AH quote
-- invalidates the plan and standalone recipe calculations at once.
local cached={}
local function priceLevels(id,q,n,after)
    local c=cached[id]
    if not c or c.quote~=q or c.count>12 then c={quote=q,count=0};cached[id]=c end
    local key=after==0 and n or (after..":"..n)
    if not c[key] then
        local base
        if after>0 and q.depth and q.depth.lots and not q.depth.commodity then
            base=priceLevels(id,q,after,0)
        end
        c[key]=fromMarket(q,n,after,base)
        c.count=c.count+1
    end
    return c[key]
end

-- A confirmed purchase consumes part of the last market snapshot. Copy the
-- remaining offers, keeping the scan timestamp. This is a calculation only:
-- it cannot arm a second purchase or become a new price-history observation.
local function remainingDepth(p)
    local old=p.quote.depth
    if not old or old.commodity~=p.commodity then return end
    local rest={levels={},full=old.full==true,commodity=p.commodity}
    if p.commodity then
        local first=old.levels and old.levels[1]
        if not first or first.price~=p.unit or first.qty<p.qty or p.total~=p.qty*p.unit then return end
        for i,v in ipairs(old.levels) do
            local qty=v.qty-(i==1 and p.qty or 0)
            if qty>0 then rest.levels[#rest.levels+1]={price=v.price,qty=qty} end
        end
    else
        -- Only remove a single indivisible auction matching the exact buyout.
        local removed=false
        rest.lots={}
        for _,v in ipairs(old.lots or {}) do
            if not removed and v.qty==p.qty and v.total==p.total then
                removed=true
            else
                rest.lots[#rest.lots+1]={qty=v.qty,total=v.total}
                local price=ceil(v.total/v.qty)
                local last=rest.levels[#rest.levels]
                if last and last.price==price then last.qty=last.qty+v.qty
                else rest.levels[#rest.levels+1]={price=price,qty=v.qty} end
            end
        end
        if not removed then return end
    end
    return rest
end
function N.AfterPurchase(p)
    if N.db.quotes[p.id]~=p.quote then return end
    local depth=remainingDepth(p)
    local first=depth and depth.levels[1]
    N.db.quotes[p.id]={stamp=p.quote.stamp,source="Restangebot",depth=depth,
        price=first and first.price,quantity=first and first.qty or 0,
        note=first and "Eigener Kauf abgezogen. Für aktuelle Preise erneut scannen."
            or "Kein weiterer Preis gesichert. Bitte erneut scannen."}
end

-- Compute a specific quote's share independently of manual and target prices.
-- The trend history retains only the resulting cost, never the order book.
local function marketShare(b,id,q,n,after)
    local r=priceLevels(id,q,n,after)
    b.amount,b.parts,b.approx,b.carried=r.amount,r.parts,r.approx,r.carried
    b.partial=q.depth and not q.depth.full
    if b.amount<n then
        b.unit=nil;b.short=true;b.partialCost=r.paid+r.credit
        return b
    end
    b.cash=r.paid
    local purchased=b.amount-r.carried
    b.cost=r.credit+(purchased>0 and round(r.paid*(n-r.carried)/purchased) or 0)
    b.unit=r.carried>0 and b.cost/n or r.paid/b.amount
    return b
end
function N.ScanCost(id,q,n)
    local b=marketShare({},id,q,n,0)
    return b.cost,b.partial or b.approx
end

-- cash = expense at the counter. cost = share consumed by the recipe.
-- For a partial market we never price the missing units at the cheapest rate.
function N.Basket(id,n,aim,after)
    after=after or 0
    local price,source,q=N.Price(id,aim)
    if q and q.source=="Restangebot" then source=price and "Restangebot" or "Neu scannen" end
    local b={id=id,qty=n,unit=price,source=source,amount=n,info=q}
    if n<=0 then b.cost,b.cash=0,0;return b end
    if price==nil then b.unit=nil;b.amount=0;b.short=true;return b end
    if N.Items[id].vendor then
        local size=q and q.size or 5
        local pack=q and q.pack or price*size
        local prior=ceil(after/size)
        b.size,b.packs=size,ceil((after+n)/size)-prior
        b.carried=prior*size-after
        b.amount=b.packs*size+b.carried
        b.cash=round(pack*b.packs)
        b.unit=pack/size
        b.cost=round(pack*(after+n)/size)-round(pack*after/size)
        return b
    end
    if q and (q.depth or q.quantity) and not N.Items[id].product then
        return marketShare(b,id,q,n,after)
    else
        b.cash=round(price*n)
        b.cost=b.cash
    end
    return b
end

-- Shadow Oil can be bought or made in pairs. Direct recipe needs get
-- first claim on Fadeleaf and Leaded Vials, then the oil consumes the next
-- tiers. Negative offsets are bag/transit credits for shopping only.
local shadowCache={}
local oilMats=N.Items[3824].reagents
local oilIDs={3818,3369,3372,3824}
function N.ShadowPlan(n,aim,base,context)
    base=base or {}
    local mode=N.db.shadowMode
    local key=(context or "single")..(aim and "Target" or "Current")
    local prev=shadowCache[key]
    local unchanged=prev and prev.db==N.db and prev.n==n and prev.mode==mode
    local entry={n=n,mode=mode,db=N.db}
    for _,id in ipairs(oilIDs) do
        local price,source,q=N.Price(id,aim)
        local v={price=price,source=source,offset=base[id] or 0}
        if id==3372 then v.size=q and q.size else v.quote=q end
        local p=prev and prev[id]
        unchanged=unchanged and p and p.price==price and p.source==source
            and p.offset==v.offset and p.quote==v.quote and p.size==v.size
        entry[id]=v
    end
    if unchanged then return prev.result end
    local options={}
    local function option(craft)
        if options[craft] then return options[craft] end
        local buy=max(0,n-2*craft)
        local oil=N.Basket(3824,buy,aim)
        local r={buy=buy,craft=craft,materials={},purchase=oil}
        local raw=0
        if craft>0 then
            for mat,each in pairs(oilMats) do
                local offset=base[mat] or 0
                local qty=max(0,craft*each+min(offset,0))
                local b=N.Basket(mat,qty,aim,max(0,offset))
                r.materials[mat]={id=mat,qty=qty,cost=b.cost,unit=b.unit,basket=b}
                raw=raw and b.cost and raw+b.cost
            end
        end
        r.raw=raw
        -- Budget the complete batch when choosing the route, but leave
        -- the value of an unused second oil in inventory for the ledger.
        if raw and oil.cost then
            r.cost=oil.cost+(craft>0 and round(raw*(n-buy)/(craft*2)) or 0)
            r.score=oil.cost+raw
        end
        options[craft]=r
        return r
    end
    local buy,make=option(0),option(ceil(n/2))
    local best=buy
    local function consider(r)
        if r.score and (not best.score or r.score<best.score) then best=r end
    end
    if mode=="craft" then best=make
    elseif mode~="buy" then
        -- For commodity books, ingredient costs increase monotonically
        -- as each pair replaces progressively cheaper finished oils.
        -- Check both endpoints separately (including an odd final oil).
        local lo,hi=0,floor(n/2)
        while hi-lo>12 do
            local mid=floor((lo+hi)/2)
            local a,b=option(mid),option(mid+1)
            if not b.raw or (a.score and b.score and a.score<=b.score) then
                hi=mid
            else lo=mid+1 end
        end
        for i=lo,hi do consider(option(i)) end
        consider(make)
    end
    best.buyCost,best.craftCost,best.craftSpend=buy.cost,make.cost,make.score
    entry.result=best
    shadowCache[key]=entry
    return best
end
local function shadowMaterial(rec,aim,planned)
    local base={}
    if planned then
        for mat in pairs(oilMats) do base[mat]=demand(mat,N.Lab) end
    end
    local plan=N.ShadowPlan(rec.qty,aim,base,planned and "plan" or "single")
    rec.shadow=plan
    if plan.craft==0 then return plan.purchase end
    local b={id=3824,qty=rec.qty,unit=plan.cost and plan.cost/rec.qty,
        amount=plan.buy+plan.craft*2,cost=plan.cost,cash=plan.score,short=plan.cost==nil,
        source=plan.buy>0 and "Kauf + Herstellung" or "Selbst hergestellt"}
    if b.amount>rec.qty and b.cash then
        b.info={note="Ganze Ölansätze und Zukauf: "..N.Money(b.cash).." g. Ein Öl bleibt im Bestand."}
    end
    return b
end

-- Pool only the active category. Standalone valuations for the ledger and
-- inactive items have access to prices but never claim any plan's AH tiers.
local function plannedQuantity(id)
    return N.InGroup(id) and N.db.qty[id] or 0
end
function N.Recipe(id,aim,planned,explicitQty)
    local plannedQty=plannedQuantity(id)
    local count=explicitQty or (planned and plannedQty) or 1
    if count~=plannedQty then planned=false end
    if count<=0 then count,planned=1,false end
    local rec={id=id,qty=count,cost=0,materials={}}
    for mat,each in pairs(N.Items[id].recipe) do
        local qty=each*count
        local extra=planned and id==N.Lab
        local all=planned and not extra and demand(mat,N.Lab) or qty
        local before=planned and demand(mat,id) or 0
        local b=mat==3824 and shadowMaterial(rec,aim,planned)
            or N.Basket(mat,all,aim,extra and before or 0)
        local cost=b.cost
        if cost and all~=qty then
            cost=round(b.cost*(before+qty)/all)-round(b.cost*before/all)
        end
        rec.materials[mat]={id=mat,qty=qty,cost=cost,unit=b.unit,basket=b}
        rec.cost=rec.cost and cost and (rec.cost+cost)
    end
    return rec
end
function N.Cost(id,aim) return N.Recipe(id,aim,false).cost end
-- Assess the same baskets used for the displayed plan. Historical samples
-- and the cost of inventory sold are deliberately independent of this flag.
function N.CostEvidence(recipe,details)
    local estimated=false
    local notes=details and {} or nil
    local function inspect(b)
        if not b or b.qty==0 then return end
        local q=b.info
        local why
        if b.short or not b.cost then
            why=("nur %d von %d erfasst"):format(b.amount or 0,b.qty)
        elseif b.source=="Ziel" or b.source=="Manuell" then
            why=b.source.." · vorgegebener Preis"
        elseif N.Items[b.id].vendor then
            if not q or q.estimated or not q.pack then why=b.source.." · Händlerpreis unbestätigt" end
        elseif b.approx then why="Näherung bei ganzen Stapeln"
        elseif b.source=="Restangebot" then why="Restangebot nach eigenem Kauf"
        elseif not q or not q.depth or not b.parts then why=b.source.." · ohne Preisstaffeln"
        elseif not q.stamp or N.Now()-q.stamp>=300 then why="AH-Scan mindestens 5 Minuten alt"
        elseif b.partial then why="Teilscan · Menge erfasst" end
        if why then estimated=true end
        if notes then
            notes[#notes+1]=N.Name(b.id).."   ·   "..(why or (N.Items[b.id].vendor and b.source or
                (b.qty.." Stück aus "..#b.parts.." AH-Positionen")))
        end
    end
    for mat,v in pairs(recipe.materials) do
        if mat==3824 and recipe.shadow then
            inspect(recipe.shadow.purchase)
            for _,part in pairs(recipe.shadow.materials) do inspect(part.basket) end
        else inspect(v.basket) end
    end
    if notes then table.sort(notes) end
    return estimated,notes
end
function N.Calc(id,aim)
    local qty,price=plannedQuantity(id),N.Price(id,aim)
    local r=N.Recipe(id,aim,true)
    local cost=r.cost and r.cost/r.qty
    local cut=N.Cut(price)
    local net=price and price-cut
    local profit=net and cost and net-cost
    local total=profit and net*qty-(qty>0 and r.cost or 0)
    local required
    if qty>0 and cost then
        if cost==0 then required=0 elseif net and net>0 then required=ceil(r.cost/net) end
    end
    return {qty=qty,price=price,cut=cut,net=net,cost=cost,batch=r.cost,profit=profit,total=total,recipe=r,estimated=N.CostEvidence(r),
        be=N.BreakEven(cost and ceil(cost)),required=required}
end
function N.Totals(aim,group)
    local out={qty=0,cost=0,net=0,profit=0,cut=0}
    local active=N.ActiveProducts()
    if group and N.Groups[group]~=active then return out end
    for _,id in ipairs(active) do
        if id~=N.Lab and (N.db.qty[id] or 0)>0 then
            local a=N.Calc(id,aim)
            if a.estimated then out.estimated=true end
            out.qty=out.qty+a.qty
            out.cost=out.cost and a.batch and out.cost+a.batch
            out.net=out.net and a.net and out.net+a.net*a.qty
            out.cut=out.cut and a.cut and out.cut+a.cut*a.qty
            out.profit=out.profit and a.total and out.profit+a.total
        end
    end
    return out
end

function N.BasketText(b)
    local parts={b.source}
    if b.info and b.info.note then parts[#parts+1]=b.info.note end
    if b.info and b.info.stamp then parts[#parts+1]=date("%d.%m. %H:%M",b.info.stamp) end
    if b.carried and b.carried>0 then
        parts[#parts+1]=("Aus dem gemeinsamen Einkauf übrig: %d Stück"):format(b.carried)
    end
    if b.size and b.packs>0 then
        parts[#parts+1]=("Einkauf: %d Packung(en) à %d für %s g"):format(b.packs,b.size,N.Money(b.cash))
    end
    if b.parts and #b.parts>0 then
        parts[#parts+1]="Preisstaffeln für "..b.qty.." Stück"
        for i,v in ipairs(b.parts) do
            if i>7 then parts[#parts+1]="Weitere Positionen: "..(#b.parts-7);break end
            parts[#parts+1]=("%d × %s g = %s g"):format(v.qty,N.Money(v.total/v.qty),N.Money(v.total))
        end
    end
    if b.short then
        parts[#parts+1]=("Nur %d / %d erfasst. Kein belastbarer Gesamtpreis."):format(b.amount,b.qty)
    elseif b.qty>0 then
        parts[#parts+1]=("Verbrauch: %d Stück für %s g"):format(b.qty,N.Money(b.cost))
        if b.amount>b.qty then parts[#parts+1]=("Übrig: %d Stück"):format(b.amount-b.qty) end
    end
    if b.approx then parts[#parts+1]="Näherung bei sehr vielen Einzelauktionen." end
    if b.partial then parts[#parts+1]="Nur geladene AH-Angebote berücksichtigt." end
    return table.concat(parts,"\n")
end
