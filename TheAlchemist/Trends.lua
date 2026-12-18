local _,N=...
local T={hours={3,6,12,24,72},minutes={1,5,15,30,60},ids={}}
N.Trends=T
local floor=math.floor
local block,lifetime=300,72*3600
local shortLife=3600
local minutePeriods,minuteViews={},{}
for _,m in ipairs(T.minutes) do minutePeriods[m]=true end
local supported,periods={},{}
for _,h in ipairs(T.hours) do periods[h]=true end
-- Keep the original flask page together, then append materials and products
-- in catalogue order. Vendor items are covered by the character's discounts.
local firstPage={8846,13422,13463,13465,13467,248823,13468,248822,273125,
    13510,13512,13511,274276,N.Lab}
for _,group in ipairs({firstPage,N.Materials,N.Products}) do
    for _,id in ipairs(group) do
        if not supported[id] and N.Items[id] and not N.Items[id].vendor then
            T.ids[#T.ids+1]=id
            supported[id]=true
        end
    end
end
local function valid(n)
    return type(n)=="number" and n>0 and n<math.huge and floor(n)==n
end
local function recent(stamp,now)
    return valid(stamp) and stamp<=now and stamp>now-lifetime
end
local function eligible(q,now)
    return type(q)=="table" and valid(q.price) and recent(q.stamp,now)
        and (q.source==nil or q.source=="AH")
end

-- One Dreamfoil for a protection potion, two for a lab, twenty for a flask.
-- Save the cumulative cost at each distinct recipe size, never full books.
-- The largest size retains the legacy flat fields for 1.11 histories.
local units,sizes={},{}
local function includeSizes(recipe)
    for mat,n in pairs(recipe) do
        if not N.Items[mat].vendor then
            sizes[mat]=sizes[mat] or {}
            sizes[mat][n]=true
            units[mat]=math.max(units[mat] or 0,n)
        end
    end
end
for _,id in ipairs(N.Products) do
    includeSizes(N.Items[id].recipe)
end
local shadow=N.Items[3824]
if shadow then includeSizes(shadow.reagents) end
-- A genuine bargain need not be representative. Only consider replacing
-- it if there is a separate, materially higher price and very little supply
-- at the bottom. With a 15% gap, TK's depth within +5% is the first level.
local function thin(price,second,near,total)
    return valid(second) and second<=99999990000 and price*100<=second*85
        and valid(near) and valid(total) and total<=99999990000
        and near<=5 and near*100<=total
end
local function tiers(row,second,near,total,p10)
    if not thin(row.price,second,near,total) then return end
    if p10~=nil and p10~=0 then
        if not valid(p10) or p10<second or p10>99999990000 then return end
        row.p10=p10
    end
    row.second,row.near,row.total=second,near,total
end
local function readLevels(row,levels)
    if not (levels and levels[2] and levels[1].price==row.price
        and row.price*100<=levels[2].price*85) then return end
    local total,seen=0,0
    for _,v in ipairs(levels) do total=total+v.qty end
    for _,v in ipairs(levels) do
        seen=seen+v.qty
        if seen*10>=total then
            tiers(row,levels[2].price,levels[1].qty,total,v.price)
            return
        end
    end
end
local function nextBasket(id,n,q,second)
    -- Preserve exact whole-lot and per-unit pricing for the remaining book.
    -- The original quote still backs the shopping plan and live buttons.
    local depth={full=true,commodity=q.depth.commodity,levels={}}
    for j=2,#q.depth.levels do depth.levels[j-1]=q.depth.levels[j] end
    if q.depth.lots then
        depth.lots={}
        for _,lot in ipairs(q.depth.lots) do
            if math.ceil(lot.total/lot.qty)>=second then depth.lots[#depth.lots+1]=lot end
        end
    end
    return N.ScanCost(id,{price=second,depth=depth},n)
end
local function basketAtSize(id,n,q,second,out)
    local old=q.units==n and q or (type(q.sizes)=="table" and q.sizes[n])
    if type(old)=="table" and old.units==n and (valid(old.cost) or old.short==true) then
        out.units,out.cost,out.short,out.partial=n,valid(old.cost) and old.cost or nil,
            old.short==true or nil,old.partial==true or nil
        if second then
            out.nextCost=valid(old.nextCost) and old.nextCost or nil
            out.nextShort=old.nextShort==true or nil
            out.nextPartial=old.nextPartial==true or nil
        end
    elseif N.ScanCost and type(q.depth)=="table" and type(q.depth.levels)=="table" then
        local cost,partial=N.ScanCost(id,q,n)
        out.units,out.cost,out.short,out.partial=n,cost,not cost or nil,partial or nil
        if second then
            local adjusted,approx=nextBasket(id,n,q,second)
            out.nextCost,out.nextShort,out.nextPartial=adjusted,not adjusted or nil,approx or nil
        end
    end
end
local function sample(id,stamp,price,q,productLevels)
    local row={stamp=stamp,price=price}
    if q then
        if q.second then tiers(row,q.second,q.near,q.total,q.p10)
        elseif productLevels then readLevels(row,productLevels)
        elseif q.depth and q.depth.full then readLevels(row,q.depth.levels) end
    end
    if sizes[id] and q then
        for n in pairs(sizes[id]) do
            local entry=n==units[id] and row or {}
            basketAtSize(id,n,q,row.second,entry)
            if entry~=row and entry.units then
                row.sizes=row.sizes or {}
                row.sizes[n]=entry
            end
        end
    end
    return row
end

-- The public series is always separate from SavedVariables. House 111 is EU
-- Normal Alliance. Check the actual ruleset and faction again on each login.
local online,newest={},nil
local function rightMarket()
    -- Forever's EU region is 93. Some clients expose the generic EU index 3.
    local region=GetCurrentRegion and GetCurrentRegion()
    if not ((region==93 or region==3) and UnitFactionGroup
        and UnitFactionGroup("player")=="Alliance") then return false end
    local rules=Enum and Enum.GameRule
    if not (rules and C_GameRules and C_GameRules.IsGameRuleActive) then return false end
    for _,name in ipairs({"PvPRuleset","RPRuleset","HardcoreRuleset"}) do
        if not rules[name] or C_GameRules.IsGameRuleActive(rules[name])~=false then return false end
    end
    return true
end
local function prepare(now)
    online,newest={},nil
    local data=N.WebPrices
    if type(data)~="table" or data.market~="eu-2-111" or not valid(data.generated)
        or data.generated>now or type(data.rows)~="table" then return end
    for _,id in ipairs(T.ids) do
        local hours={}
        local raw=data.rows[id]
        if type(raw)=="table" then
            for _,r in pairs(raw) do
                if type(r)=="table" and recent(r[1],now) and r[1]<=data.generated
                    and valid(r[2]) and r[2]<=99999990000 and (r[3]==1 or r[3]==2) then
                    local h=floor(r[1]/3600)
                    local prior=hours[h]
                    if not prior or prior.stamp<r[1] then
                        hours[h]={stamp=r[1],price=r[2],web=true,checked=r[3]==2,unusual=r[4]==1}
                        tiers(hours[h],r[5],r[6],r[7],r[3]==2 and r[8] or nil)
                        newest=math.max(newest or 0,r[1])
                    end
                end
            end
        end
        online[id]=hours
    end
end
function T.WebStatus(now)
    local ok,correct=pcall(rightMarket)
    if not ok or not correct then return nil,"Webdaten nur für EU Normal · Allianz." end
    now=now or N.Now()
    if newest and newest>now then
        local latest
        for _,hourly in pairs(online) do
            for _,q in pairs(hourly) do
                if recent(q.stamp,now) then latest=math.max(latest or 0,q.stamp) end
            end
        end
        if latest then return latest end
    end
    if not newest or not recent(newest,now) then
        return nil,"Keine aktuellen Webdaten. Preisupdate ausführen und /reload eingeben."
    end
    return newest
end
function T.Mode(now)
    if N.db.trendMode=="local" or not T.WebStatus(now) then return "local" end
    return N.db.trendMode=="web" and "web" or "mixed"
end
function T.CycleMode()
    local nextMode={mixed="local",["local"]="web",web="mixed"}
    local available,reason=T.WebStatus()
    if not available then return false,reason end
    N.db.trendMode=nextMode[T.Mode()]
    return true
end

-- A rolling median is supporting evidence only. Never assign either it
-- or a percentile of the order book as the advertised purchase price.
local function previous(rows,index,now,window,q)
    local values={}
    for i=index-1,1,-1 do
        local v=rows[i]
        if q.stamp-v.stamp>window or not recent(v.stamp,now) then break end
        values[#values+1]=v.price
    end
    local n=#values
    if n<3 then return end
    table.sort(values)
    return (values[floor((n+1)/2)]+values[floor(n/2)+1])/2,n
end
local function adjusted(rows,i,now,point)
    local q=point or rows[i]
    if not q.second then return q end
    local ref,n=previous(rows,i,now,q.web and 6*3600 or 1800,q)
    -- If the low level was itself the recent norm, keep it. A higher
    -- ask with sparse backing may be the exceptional price instead.
    if ref and ref<=q.price*1.05 then return q end
    local check
    if q.p10 then
        if q.p10>q.second*1.15 then return q end
        check="depth"
    elseif ref and math.abs(q.second-ref)<=.1*ref then
        check="history"
    else return q end
    return {price=q.second,raw=q.price,stamp=q.stamp,web=q.web,checked=q.checked,
        near=q.near,total=q.total,proof=check,observations=n,units=q.units,sizes=q.sizes,
        cost=q.nextCost,short=q.short or q.nextShort,partial=q.nextPartial}
end

-- Use the identical read-only view for rows, moving averages, ingredient
-- lookups and lag comparisons. Never write these derived values to a quote.
local views={}
local function series(id,now)
    local original=N.db.trendHistory[id]
    if N.db.trendRaw then return original,online[id] end
    local cached=views[id]
    if cached and cached.now==now and cached.original==original then
        return cached.mine,cached.web
    end
    local mine,web,ordered={},{},{}
    for i,q in ipairs(original) do
        mine[i]=q.second and adjusted(original,i,now) or q
    end
    if online[id] then
        for hour=floor((now-lifetime)/3600),floor(now/3600) do
            local q=online[id][hour]
            if q and recent(q.stamp,now) then
                ordered[#ordered+1]=q
                web[hour]=adjusted(ordered,#ordered,now)
            end
        end
    end
    views[id]={now=now,original=original,mine=mine,web=web}
    return mine,web
end

-- Mixed mode gives each occupied UTC hour one vote. An hour with frequent
-- in-game searches must not outweigh an hour covered by a single snapshot.
local function observations(id,now,mode)
    local localRows,web=series(id,now)
    if mode=="local" then return localRows end
    local byHour,out={},{}
    for hour,q in pairs(web or {}) do
        if recent(q.stamp,now) then byHour[hour]=q end
    end
    if mode=="mixed" then
        for _,q in ipairs(localRows) do
            if recent(q.stamp,now) then byHour[floor(q.stamp/3600)]=q end
        end
    end
    for h=floor((now-lifetime)/3600),floor(now/3600) do
        if byHour[h] then out[#out+1]=byHour[h] end
    end
    return out
end

-- One slot per real server second. The hot scan path does not sort, shift
-- old entries, calculate statistics or store order books a second time.
local function remember(id,row,now)
    if row.stamp<=now-shortLife then return end
    local slot=row.stamp%shortLife+1
    local ring=N.db.minuteHistory[id]
    local copy={}
    for k,v in pairs(row) do copy[k]=v end
    ring[slot]=copy
    minuteViews[id]=nil
end

-- Keep these observations separate from the sniper's fixed seven-day median.
-- Each populated five-minute bucket contributes one price, even during rapid
-- scans. Use the actual observation time, never its rounded bucket boundary.
function T.Init(db)
    views,minuteViews={},{}
    local priorMinutes=type(db.minuteHistory)=="table" and db.minuteHistory or {}
    db.minuteHistory={}
    db.showMinutes=db.showMinutes==true
    if not minutePeriods[db.trendMinutes] then db.trendMinutes=5 end
    if db.minuteMetric~="cv" and db.minuteMetric~="mean" then db.minuteMetric="spread" end
    db.trendRaw=db.trendRaw==true
    local old=type(db.trendHistory)=="table" and db.trendHistory or {}
    local now=N.Now()
    prepare(now)
    if db.trendMode~="local" and db.trendMode~="web" then db.trendMode="mixed" end
    db.trendHistory={}
    for _,id in ipairs(T.ids) do
        local slots={}
        local function collect(q)
            if eligible(q,now) then
                local slot=floor(q.stamp/block)
                local prior=slots[slot]
                if not prior or q.stamp>=prior.stamp then
                    local row=sample(id,q.stamp,q.price,q)
                    if not (prior and prior.stamp==q.stamp and prior.price==q.price and
                        ((prior.units and not row.units) or (prior.second and not row.second))) then
                        slots[slot]=row
                    end
                end
            end
        end
        local history=old[id]
        if type(history)~="table" then
            -- v1.3 stored the first measurement per half hour and retained
            -- the latest scan separately, often with a different price.
            history=type(db.marketHistory)=="table" and db.marketHistory[id]
        end
        if type(history)=="table" then for _,q in pairs(history) do collect(q) end end
        local q=db.quotes[id]
        if type(q)=="table" and q.source=="AH" then collect(q) end
        local sorted={}
        for _,q in pairs(slots) do sorted[#sorted+1]=q end
        table.sort(sorted,function(a,b) return a.stamp<b.stamp end)
        db.trendHistory[id]=sorted
        db.minuteHistory[id]={}
        -- Migrate only actual, timestamped AH samples. No interpolation
        -- from five-minute buckets or hourly website snapshots.
        for i=#sorted,1,-1 do
            if sorted[i].stamp<=now-shortLife then break end
            remember(id,sorted[i],now)
        end
        if type(priorMinutes[id])=="table" then
            for _,q in pairs(priorMinutes[id]) do
                if eligible(q,now) and q.stamp>now-shortLife then
                    remember(id,sample(id,q.stamp,q.price,q),now)
                end
            end
        end
    end
    if not periods[db.trendHours] then db.trendHours=24 end
    if not supported[db.trendItem] then db.trendItem=13463 end
end

function T.Record(id,price,stamp,source,quote,productLevels)
    if not supported[id] or source~="AH" or not valid(price) then return end
    local now=N.Now()
    if not recent(stamp,now) then return end
    views[id]=nil
    local rows=N.db.trendHistory[id]
    local first=1
    while rows[first] and rows[first].stamp<=now-lifetime do first=first+1 end
    if first>1 then
        local keep={}
        for i=first,#rows do keep[#keep+1]=rows[i] end
        N.db.trendHistory[id]=keep
        rows=keep
    end
    local slot=floor(stamp/block)
    local pos=#rows
    while pos>0 and floor(rows[pos].stamp/block)>slot do pos=pos-1 end
    local row=sample(id,stamp,price,quote,productLevels)
    remember(id,row,now)
    if pos>0 and floor(rows[pos].stamp/block)==slot then
        if stamp>=rows[pos].stamp then rows[pos]=row end
    else
        table.insert(rows,pos+1,row)
    end
end

-- Read each window backwards in a single pass. Keep sums at copper precision
-- and only round for display. Empty AH searches do not create zero prices.
function T.Read(id,now)
    if not supported[id] then return end
    now=now or N.Now()
    local mode=T.Mode(now)
    local rows=observations(id,now,mode)
    local i=#rows
    while i>0 and rows[i].stamp>now do i=i-1 end
    local last=rows[i]
    local r={windows={},rows=rows,stop=i,mode=mode,raw=N.db.trendRaw}
    if last and recent(last.stamp,now) then r.price,r.stamp,r.web=last.price,last.stamp,last.web end
    local q=N.db.quotes[id]
    if mode~="web" and q and q.source=="AH" and q.price==nil and recent(q.stamp,now) and (not r.stamp or q.stamp>=r.stamp) then
        r.empty,r.price,r.stamp,r.web=true,nil,q.stamp,nil
    end
    local sum,n,low,high=0,0
    local web,checked,corrected=0,0,0
    for _,h in ipairs(T.hours) do
        local cutoff=now-h*3600
        while i>0 and rows[i].stamp>cutoff do
            local price=rows[i].price
            if rows[i].web then web=web+1 end
            if rows[i].checked then checked=checked+1 end
            if rows[i].raw then corrected=corrected+1 end
            sum,n=sum+price,n+1
            if not low or price<low then low=price end
            if not high or price>high then high=price end
            i=i-1
        end
        local w={count=n,min=low,max=high,start=i+1,web=web,checked=checked,corrected=corrected}
        if n>0 then
            w.first,w.last=rows[i+1].stamp,last.stamp
            w.mean=sum/n
            if n>1 and r.price then w.delta=(r.price*n-sum)*100/sum end
        end
        r.windows[h]=w
    end
    return r
end

-- Compute all five trailing windows in one pass. Welford's update keeps
-- even tiny changes in a high price visible. Each sampled second counts
-- once, irrespective of how long the auction house remained closed.
function T.ReadMinutes(id,now)
    if not supported[id] then return end
    now=now or N.Now()
    local db=N.db
    local ring,raw=db.minuteHistory[id],db.trendRaw
    local recentView=minuteViews[id]
    local quote=db.quotes[id]
    if recentView and recentView.now==now and recentView.raw==raw and recentView.quote==quote then
        return recentView.result
    end
    local rows,history={},db.trendHistory[id]
    local j=1
    if next(ring) then
        for t=now-shortLife+1,now do
            local q=ring[t%shortLife+1]
            if q and q.stamp==t then
                if q.second and not raw then
                    -- Keep the same independent 5-minute votes as the
                    -- long view, even during a very rapid sniper session.
                    while history[j] and floor(history[j].stamp/block)<floor(t/block) do j=j+1 end
                    q=adjusted(history,j,now,q)
                end
                rows[#rows+1]=q
            end
        end
    end
    local i,last=#rows,rows[#rows]
    local r={windows={},rows=rows,stop=i,mode="minutes",raw=raw}
    if last then r.price,r.stamp=last.price,last.stamp end
    if quote and quote.source=="AH" and not quote.price and recent(quote.stamp,now)
        and quote.stamp>now-shortLife and (not last or quote.stamp>=last.stamp) then
        r.empty,r.price,r.stamp=true,nil,quote.stamp
    end
    local n,sum,mean,m2,corrected=0,0,0,0,0
    local low,high,jump,jumpAt,jumpGap
    for _,m in ipairs(T.minutes) do
        local cutoff=now-m*60
        while i>0 and rows[i].stamp>cutoff do
            local q=rows[i]
            local p=q.price
            if q.raw then corrected=corrected+1 end
            n,sum=n+1,sum+p
            local delta=p-mean
            mean=mean+delta/n
            m2=m2+delta*(p-mean)
            if not low or p<low then low=p end
            if not high or p>high then high=p end
            local newer=rows[i+1]
            if newer then
                local step=(newer.price-p)*100/p
                if not jump or math.abs(step)>math.abs(jump) then
                    jump,jumpAt,jumpGap=step,newer.stamp,newer.stamp-q.stamp
                end
            end
            i=i-1
        end
        local w={count=n,start=i+1,min=low,max=high,corrected=corrected,web=0,checked=0}
        if n>0 then
            local first=rows[i+1]
            w.first,w.last,w.mean=first.stamp,last.stamp,sum/n
            if n>1 then
                w.spread=(high-low)*100/low
                w.change=(last.price-first.price)*100/first.price
                w.cv=math.sqrt(math.max(0,m2/n))*100/w.mean
                w.jump,w.jumpAt,w.jumpGap=jump,jumpAt,jumpGap
            end
        end
        r.windows[m]=w
    end
    minuteViews[id]={now=now,raw=raw,quote=quote,result=r}
    return r
end

function T.SelectMinutes(id,minutes)
    if supported[id] then N.db.trendItem=id end
    if minutePeriods[minutes] then N.db.trendMinutes=minutes end
    N.db.showMinutes=true
end

function T.Select(id,hours)
    if supported[id] then N.db.trendItem=id end
    if periods[hours] then N.db.trendHours=hours end
end

-- View only. The two outer order statistics on each side are sufficient.
-- Repeated extremes must count twice: a sustained new level is not a spike.
function T.Scale(rows,first,last,key)
    local low,secondLow,high,secondHigh
    local count=0
    for i=first,last do
        local v=rows[i][key]
        if v then
            count=count+1
            if not low or v<low then secondLow,low=low,v
            elseif not secondLow or v<secondLow then secondLow=v end
            if not high or v>high then secondHigh,high=high,v
            elseif not secondHigh or v>secondHigh then secondHigh=v end
        end
    end
    if count<3 then return low,high,0 end
    local down,up=secondLow-low,high-secondHigh
    local inner=secondHigh-secondLow
    -- Require a material gap larger than the entire middle range. With
    -- only three observations use the opposite gap as the comparison.
    local trimLow=down>math.max(.15*secondLow,count==3 and 2*up or inner)
    local trimHigh=up>math.max(.15*secondHigh,count==3 and 2*down or inner)
    return trimLow and secondLow or low,trimHigh and secondHigh or high,
        (trimLow and 1 or 0)+(trimHigh and 1 or 0)
end

-- Compare each series against itself before putting both on one axis.
-- A lone outlier still inside the other curve's range can be drawn normally.
function T.PlotRange(r,hours,model)
    local w=r.windows[hours]
    local low,high,n=T.Scale(r.rows,w.start,r.stop,"price")
    if not model or not model.min then return low,high,n,w.min,w.max end
    local cmin,cmax,cn=T.Scale(model.points,1,#model.points,"cost")
    if not low then return cmin,cmax,cn,model.min,model.max end
    low,high=math.min(low,cmin),math.max(high,cmax)
    local function outside(a,b)
        return (a<low and 1 or 0)+(b>high and 1 or 0)
    end
    return low,high,outside(w.min,w.max)+outside(model.min,model.max),
        math.min(w.min,model.min),math.max(w.max,model.max)
end

-- Only decimate the drawn geometry. Preserve each bucket's endpoints
-- and the lows and highs of both series, in their original time order.
-- All statistics, scaling and the cursor still use the full observations.
function T.MinuteTrace(rows,first,last)
    if last-first+1<=768 then return end
    local start,span=rows[first].stamp,rows[last].stamp-rows[first].stamp
    local indices={}
    local i=first
    while i<=last do
        local j,low,high,cheap,dear=i,i,i
        local bin=floor((rows[i].stamp-start)*128/(span+1))
        local untilStamp=(bin+1)*(span+1)
        while j<=last and (rows[j].stamp-start)*128<untilStamp do
            local p=rows[j]
            if p.price<rows[low].price then low=j end
            if p.price>rows[high].price then high=j end
            if p.cost then
                if not cheap or p.cost<rows[cheap].cost then cheap=j end
                if not dear or p.cost>rows[dear].cost then dear=j end
            end
            j=j+1
        end
        for k=i,j-1 do
            if k==i or k==j-1 or k==low or k==high or k==cheap or k==dear then
                indices[#indices+1]=k
            end
        end
        i=j
    end
    return indices
end

-- A full scan requests products first, then reagents. Allow one minute
-- for the rest of the same sweep. Never pull a later hour's web snapshot
-- backwards, or extend a price over an empty hour.
local function reagentAt(mat,t,mode,now,strict)
    if not recent(t,now) then return end
    local hour=floor(t/3600)
    if mode=="minutes" then
        local rows=T.ReadMinutes(mat,now).rows
        local lo,hi=0,#rows
        while lo<hi do
            local mid=floor((lo+hi+1)/2)
            if rows[mid].stamp<=t then lo=mid else hi=mid-1 end
        end
        -- Allow the following ingredients of the same sweep. Never
        -- reach ahead to a later price when a closer scan is available.
        local before,after=rows[lo],rows[lo+1]
        if after and after.stamp-t<=15 and (not before or after.stamp-t<t-before.stamp) then return after end
        if before and t-before.stamp<=60 then return before end
        return
    end
    local rows,web=series(mat,now)
    if mode~="web" then
        local lo,hi=0,#rows
        local limit=strict and t or math.min(t+60,now)
        while lo<hi do
            local mid=floor((lo+hi+1)/2)
            if rows[mid].stamp<=limit then lo=mid else hi=mid-1 end
        end
        local q=rows[lo]
        if q and recent(q.stamp,now) and (t-q.stamp<=block or
            (mode=="mixed" and floor(q.stamp/3600)==hour)) then return q end
    end
    if mode~="local" then
        local q=web and web[hour]
        if q and recent(q.stamp,now) and (not strict or q.stamp<=t) then return q end
    end
end

local function unitBasket(q,n)
    if not q then return end
    local v=q.units==n and q or (q.sizes and q.sizes[n])
    if v then
        if v.short then return end
        if q.raw and v~=q then
            if v.nextShort then return end
            if v.nextCost then return v.nextCost,v.nextPartial end
        elseif v.cost then return v.cost,v.partial end
    end
    -- Web prices and old scans without a matching basket size are estimates.
    return n*q.price,true
end
local function include(result,q,estimate)
    result.first=math.min(result.first or q.stamp,q.stamp)
    result.last=math.max(result.last or q.stamp,q.stamp)
    if estimate then result.estimate=true end
    if q.unusual then result.unusual=true end
    if q.raw then result.corrected=(result.corrected or 0)+1 end
end
local function recipeAt(model,t,result,mode)
    local cost=model.vials
    mode=mode or model.mode
    for mat,n in pairs(model.materials) do
        local q=reagentAt(mat,t,mode,model.now,model.strict)
        local value,estimate=unitBasket(q,n)
        if mat==3824 and model.oil then
            local oil={}
            recipeAt(model.oil,t,oil,mode)
            local made=oil.cost and floor(oil.cost*n/shadow.yield+.5)
            if model.onlyCraft or (made and (not value or made<value)) then
                if not made then result.missing=oil.missing;return end
                value=made
                result.craftedOil=true
                result.first=math.min(result.first or oil.first,oil.first)
                result.last=math.max(result.last or oil.last,oil.last)
                if oil.estimate then result.estimate=true end
                if oil.unusual then result.unusual=true end
                if oil.corrected then result.corrected=(result.corrected or 0)+oil.corrected end
            end
        end
        if not value then result.missing=mat;return end
        if mat~=3824 or not result.craftedOil then include(result,q,estimate) end
        cost=cost+value
    end
    result.cost=cost
end

local function ingredients(recipe,now,mode,strict)
    local m={materials={},vials=0,mode=mode,now=now,strict=strict}
    for mat,n in pairs(recipe) do
        if N.Items[mat].vendor then
            -- Vials have no AH series. Use the character's current pack cost.
            m.vials=m.vials+N.Basket(mat,n).cost
        else
            m.materials[mat]=n
            if mat==3824 and N.db.shadowMode~="buy" then
                m.oil=ingredients(shadow.reagents,now,mode,strict)
                m.onlyCraft=N.db.shadowMode=="craft"
            end
        end
    end
    return m
end

local function median(values)
    table.sort(values)
    local n=#values
    return (values[floor((n+1)/2)]+values[floor(n/2)+1])/2
end
-- A single vote per occupied hour even in local-only mode. The comparison
-- uses only material prices known at the product timestamp. No deal events,
-- manual AH overrides, forward fill across missing hours or simulated sales.
function T.Profitability(id,now)
    local product=N.Items[id]
    if not product or not product.product then return end
    now=now or N.Now()
    local mode=T.Mode(now)
    local model=ingredients(product.recipe,now,mode,true)
    local rows=observations(id,now,mode)
    local result={mode=mode}
    local windows={24,72}
    for _,h in ipairs(windows) do
        result[h]={count=0,estimated=0,profitable=0,target=0,profit={},roi={}}
    end
    local lastHour
    for i=#rows,1,-1 do
        local q=rows[i]
        if q.stamp<=now-lifetime then break end
        local hour=floor(q.stamp/3600)
        if q.stamp<=now and lastHour~=hour then
            local sample={}
            recipeAt(model,q.stamp,sample)
            if sample.cost and sample.cost>0 then
                lastHour=hour
                local profit=q.price-N.Cut(q.price)-sample.cost
                local roi=100*profit/sample.cost
                for _,h in ipairs(windows) do
                    local s=result[h]
                    if q.stamp>now-h*3600 and s.count<h then
                        s.count=s.count+1
                        s.profit[s.count],s.roi[s.count]=profit,roi
                        if sample.estimate then s.estimated=s.estimated+1 end
                        if profit>0 then s.profitable=s.profitable+1 end
                        if roi>=5 then s.target=s.target+1 end
                    end
                end
            end
        end
    end
    for _,h in ipairs(windows) do
        local s=result[h]
        if s.count>0 then
            s.medianProfit,s.medianROI=median(s.profit),median(s.roi)
            s.positive,s.above5=100*s.profitable/s.count,100*s.target/s.count
        end
        s.profit,s.roi=nil,nil
    end
    return result
end

-- Shift the ingredient lookup, never the selling price. Use the full
-- history even when viewing only the last three hours. Defer these lookups
-- to the hovered point and keep them separate from the user's actual sales.
local function detail(model,i)
    local p=model.points[i]
    if not p then return end
    local net=p.price and p.price-N.Cut(p.price)
    local d={cost=p.cost,net=net,profit=net and p.cost and net-p.cost,lag={},
        sale=model.sales[floor(p.stamp/3600)]}
    for _,h in ipairs({3,6,9}) do
        local item={}
        recipeAt(model,p.stamp-h*3600,item,model.mode=="minutes" and "local" or model.mode)
        item.profit=net and item.cost and net-item.cost
        d.lag[h]=item
    end
    return d
end

function T.Flask(id,r,hours,now)
    local product=N.Items[id]
    if not product or not product.product or not r then return end
    now=now or N.Now()
    local m=ingredients(product.recipe,now,r.mode)
    m.points,m.count,m.hours,m.name,m.Detail={},0,hours,product.short,detail
    local short=r.mode=="minutes"
    m.period=hours..(short and " Min." or " h")
    m.sales,m.summary=N.SaleHours(id,now,short and hours/60 or hours)
    local w=r.windows[hours]
    local sum=0
    local function addPoint(stamp,q)
        local p={stamp=stamp,price=q and q.price,quote=q}
        recipeAt(m,stamp,p)
        if q or p.cost then m.points[#m.points+1]=p end
        if p.cost then
            sum,m.count=sum+p.cost,m.count+1
            m.min=math.min(m.min or p.cost,p.cost)
            m.max=math.max(m.max or p.cost,p.cost)
        end
    end
    if short then
        -- Use flask scans as anchors. Rapid ingredient-only checks must
        -- never imply a freshly observed flask price.
        for i=w.start,r.stop do addPoint(r.rows[i].stamp,r.rows[i]) end
        if m.count>0 then m.mean=sum/m.count end
        return m
    end
    local span=r.mode=="local" and block or 3600
    local first=now-hours*3600
    local slots,anchors={},{}
    for i=w.start,r.stop do
        local q=r.rows[i]
        slots[floor(q.stamp/span)]=q
    end
    -- A complete shopping scan can supply a cost even without a flask
    -- listing. Keep such points without inventing a sale or a market price.
    local function anchor(mat)
        for _,q in ipairs(observations(mat,now,r.mode)) do
            if q.stamp>first and q.stamp<=now then
                local k=floor(q.stamp/span)
                if not slots[k] then anchors[k]=math.max(anchors[k] or 0,q.stamp) end
            end
        end
    end
    for mat in pairs(m.materials) do anchor(mat) end
    if m.oil then for mat in pairs(m.oil.materials) do anchor(mat) end end
    for k=floor(first/span),floor(now/span) do
        local q=slots[k]
        local stamp=q and q.stamp or anchors[k]
        if stamp then addPoint(stamp,q) end
    end
    if m.count>0 then m.mean=sum/m.count end
    return m
end
