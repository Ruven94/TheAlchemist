local _,N=...
local C={order={13423,3824}}
for _,id in ipairs(N.Products) do C.order[#C.order+1]=id end
N.Craft=C

local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(c))) then
        return a,b,c
    end
end
local function shown(frame)
    return frame and frame:IsShown() and (not frame.IsVisible or frame:IsVisible())
end
local function otherBook()
    local t=C_TradeSkillUI or {}
    return call(t.IsTradeSkillLinked) or call(t.IsTradeSkillGuild) or call(t.IsTradeSkillGuildMember) or call(t.IsNPCCrafting)
        or call(IsTradeSkillLinked) or call(IsTradeSkillGuild)
end
function C.Mode()
    if otherBook() then return end
    if shown(TradeSkillFrame) and N.Professions.IsAlchemy(TradeSkillFrame) then return "legacy" end
    if shown(ProfessionsFrame) and C_TradeSkillUI and N.Professions.IsAlchemy(ProfessionsFrame)
        and call(C_TradeSkillUI.IsTradeSkillReady)~=false then return "modern" end
end
local function spellName(spell)
    return call(C_Spell and C_Spell.GetSpellName,spell) or call(GetSpellInfo,spell)
end
function C.AlchemyName()
    return spellName(2259) or (GetLocale()=="deDE" and "Alchemie" or "Alchemy")
end
local function message(s)
    N.status=s
    N.Refresh()
end
-- Opening a profession is separate from making anything. With the window
-- closed the spell button only opens Alchemy. No timer ever starts a craft.
function C.Opened(id)
    C.focus=id
    C.alternate=false
    message(N.Name(id).." ausgewählt. Prüfe vor dem Start Rezept und Menge.")
    C_Timer.After(.4,N.Refresh)
    C_Timer.After(1.5,function()
        if C.focus==id and not C.Mode() then
            C.alternate=true
            message("Alchemie ist noch geschlossen. Prüfe deinen Beruf oder nutze „Berufsfenster öffnen“.")
        end
    end)
end
function C.OpenProfession()
    if InCombatLockdown() then message("Alchemie ist erst nach dem Kampf verfügbar.");return end
    if C.Mode() then message("Alchemie ist bereit.");return end
    local t=C_TradeSkillUI or {}
    if not t.OpenTradeSkill then message("Öffne Alchemie mit der Taste neben dem Rezept.");return end
    local ok,result=pcall(t.OpenTradeSkill,171)
    if not ok or result==false then
        message("Öffnen nicht möglich. Nutze „Alchemie öffnen“ neben dem Rezept.")
    else
        message("Alchemie angefordert. Wähle die Menge im Reiter „Herstellen“.")
        C_Timer.After(.4,N.Refresh)
        return true
    end
end

-- Recipe indexes are volatile under filters and sorting. Build one lookup for
-- a draw and always obtain another one directly on the player's click.
local function legacyIndex()
    local names,found={},{}
    for _,id in ipairs(C.order) do
        names[N.Name(id)]=id
        local name=spellName(N.Items[id].spell)
        if name then names[name]=id end
    end
    for i=1,call(GetNumTradeSkills) or 0 do
        local name,kind,available=call(GetTradeSkillInfo,i)
        if kind~="header" and kind~="subheader" then
            local link=call(GetTradeSkillRecipeLink,i)
            local spell=type(link)=="string" and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
            local itemLink=not spell and call(GetTradeSkillItemLink,i)
            local item=type(itemLink)=="string" and tonumber(itemLink:match("item:(%d+)"))
            local id=spell and N.Spells[spell] or item or names[name]
            if id and N.Items[id] and N.Items[id].spell and (not spell or N.Spells[spell]==id)
                and (not item or item==id) then
                found[id]={index=i,available=available}
            end
        end
    end
    return found
end
function C.Book()
    local mode=C.Mode()
    return {mode=mode,recipes=mode=="legacy" and legacyIndex() or {}}
end

-- A profession list can be filtered, collapsed, linked or still loading.
-- Persist only an explicit answer about the player's own recipe. The
-- availability of reagents and the ability to craft here are independent.
local function knownRecipes()
    if type(N.db.alchemyLearned)~="table" then N.db.alchemyLearned={} end
    return N.db.alchemyLearned
end
function C.Learned(id)
    local item=N.Items[id]
    if N.db and item and item.product then return knownRecipes()[item.spell] end
end
local recent={}
local function markLearned(spell)
    if not N.db or (issecretvalue and issecretvalue(spell)) or not spell then return end
    local id=N.Spells[spell]
    if id and N.Items[id].product then
        local saved=knownRecipes()
        saved[spell]=true
        -- Learning events may arrive before the list refreshes.
        recent[spell]={book=saved,untilTime=N.Now()+10}
    end
end
local function readLearned(fn,spell)
    local info=fn(spell)
    if type(info)=="table" and (not info.recipeID or info.recipeID==spell) then return info.learned end
end
function C.CheckRecipes()
    if not N.db or otherBook() then return end
    local api=C_TradeSkillUI or {}
    local mode=C.Mode()
    local own=mode or (not shown(TradeSkillFrame) and not shown(ProfessionsFrame)
        and api.GetBaseProfessionInfo and N.Professions.IsAlchemy(ProfessionsFrame))
    local ready=own and call(api.IsTradeSkillReady)~=false and not call(api.IsTradeSkillDataSourceChanging)
    local visible=mode=="legacy" and legacyIndex() or {}
    local saved=knownRecipes()
    local changed=false
    for _,id in ipairs(N.Products) do
        local spell=N.Items[id].spell
        local learned
        if ready and api.GetRecipeInfo then learned=call(readLearned,api.GetRecipeInfo,spell) end
        -- Some Forever builds return false for known profession spells.
        -- Positive spellbook results and visible legacy recipes are useful,
        -- but a negative spellbook lookup can never establish a missing one.
        local proof=recent[spell]
        if visible[id] or (proof and proof.book==saved and proof.untilTime>N.Now())
            or call(C_SpellBook and C_SpellBook.IsSpellKnown,spell)==true
            or call(IsPlayerSpell,spell)==true or call(IsSpellKnown,spell)==true then learned=true end
        if type(learned)=="boolean" and learned~=saved[spell] then
            saved[spell]=learned
            changed=true
        end
    end
    if changed then N.Refresh() end
end

local function plannedCasts(id)
    if id==13423 then return N.Need(13422) end
    if id==3824 then return N.ShadowCrafts() end
    return N.Remaining(id)
end
function C.State(id,book)
    local p=N.Items[id]
    if not p or not p.reagents then return end
    book=book or C.Book()
    local left=plannedCasts(id)
    local can,missing=math.huge,{}
    for mat,n in pairs(p.reagents) do
        local bags=N.Count(mat)
        can=math.min(can,math.floor(bags/n))
        if bags<n then missing[#missing+1]=(n-bags).." × "..N.Name(mat) end
    end
    table.sort(missing)
    local info,reason,limit,index
    if book.mode=="legacy" then
        info=book.recipes[id]
        if info then index,limit=info.index,info.available
        else reason="Rezept fehlt. Lernstand und Berufsfilter prüfen." end
    elseif book.mode=="modern" then
        info=call(C_TradeSkillUI.GetRecipeInfo,p.spell)
        if not info or (info.recipeID and info.recipeID~=p.spell) then reason="Rezept noch nicht verfügbar."
        elseif info.learned==false then reason="Rezept noch nicht erlernt."
        else limit=info.numAvailable end
    end
    if type(limit)=="number" and limit>=0 then can=math.min(can,math.floor(limit)) end
    if reason then can=0 end
    if not reason and can==0 then
        reason=#missing>0 and ("Fehlt für 1 Ansatz: "..table.concat(missing,", ")) or "Beruf meldet 0 Ansätze. Voraussetzungen prüfen."
    end
    local suggested=math.min(can,left>0 and left or 1,9999)
    return {id=id,mode=book.mode,can=can,left=left,suggested=suggested,index=index,
            info=info,reason=reason,spell=p.spell,yield=p.yield or 1}
end

local function selectRecipe(state)
    if state.mode=="legacy" then
        if call(GetTradeSkillSelectionIndex)~=state.index then
            call(TradeSkillFrame_SetSelection or SelectTradeSkill,state.index)
        end
    else
        local page=ProfessionsFrame and ProfessionsFrame.CraftingPage
        local list=page and page.RecipeList
        if list and list.SelectRecipe then call(list.SelectRecipe,list,state.info,true) end
    end
end
local last,request
-- Forever base times in milliseconds, used only while spell info is
-- unavailable. Natural Swiftness has a short cast like the other potions.
local baseMS={[17635]=25000,[17637]=25000,[17636]=25000,[1263078]=10000}
local function modernCastTime(spell)
    local info=C_Spell.GetSpellInfo(spell)
    return info and info.castTime
end
local function legacyCastTime(spell)
    local _,_,_,ms=GetSpellInfo(spell)
    return ms
end
local function duration(spell)
    local ms=C_Spell and C_Spell.GetSpellInfo and call(modernCastTime,spell)
    if not (type(ms)=="number" and ms>0 and ms<math.huge) then
        ms=GetSpellInfo and call(legacyCastTime,spell)
    end
    if type(ms)=="number" and ms>0 and ms<math.huge then return ms end
    return baseMS[spell] or 3000,true
end
local function playerCast()
    if not UnitCastingInfo then return end
    local _,_,_,startMS,endMS,_,_,_,spell=UnitCastingInfo("player")
    return spell,startMS,endMS
end
local observed,oilArrival
-- Read-only estimate. Request progress and recipe progress overlap, so a
-- manually enlarged order can extend the estimate but is never added twice.
function C.TimeLeft(selected,amount)
    local now=GetTime()*1000
    local live,startMS,endMS=call(playerCast)
    if not (type(live)=="number" and N.Spells[live] and type(startMS)=="number"
        and type(endMS)=="number" and startMS>=0 and startMS<=now and endMS>startMS and endMS<math.huge) then
        live=nil
    elseif not observed or observed.start~=startMS or observed.spell~=live then
        observed={start=startMS,spell=live}
    elseif observed.ended then live=nil end
    -- The input can already suggest the next quantity during an active
    -- order. Keep the clock on the actual order until the last success.
    local jobID,jobCount
    if request and N.InGroup(N.Spells[request.spell]) then
        jobID,jobCount=N.Spells[request.spell],request.qty-request.done
    elseif live and N.InGroup(N.Spells[live]) then
        local n=call(C_TradeSkillUI and C_TradeSkillUI.GetRemainingRecasts)
        jobID=N.Spells[live]
        jobCount=type(n)=="number" and n>=1 and n<=9999 and n==math.floor(n) and n or 1
    elseif selected and N.InGroup(selected) and type(amount)=="number"
        and amount>=1 and amount<=9999 and amount==math.floor(amount) then
        jobID,jobCount=selected,amount
    end
    local result={casts=0,ms=0,rows={},group=N.db.group}
    for _,id in ipairs(C.order) do
        if N.InGroup(id) then
            local spell=N.Items[id].spell
            local count=plannedCasts(id)
            if oilArrival and oilArrival.id==id then
                -- A confirmed oil cast can precede its bag update. Cap the
                -- display briefly without changing the shopping plan.
                if now>=oilArrival.expires or count<=oilArrival.left then oilArrival=nil
                else count=oilArrival.left end
            end
            if id==jobID and (request and request.spell==spell or live==spell) then
                count=math.max(count,jobCount)
            end
            local current=spell==live
            if current then
                count=math.max(1,count)
                if N.Items[id].yield and not observed.count then observed.count=count end
                result.running=id
            end
            if count>0 or id==jobID then
                local unit,estimated=duration(spell)
                -- Replace one full cast by its current remaining interval in
                -- each estimate. The preview never changes the category plan.
                local delta=current and (math.max(0,endMS-now)-unit) or 0
                if id==jobID then
                    result.job={id=id,count=jobCount,ms=jobCount*unit+delta}
                end
                if count>0 then
                    local ms=count*unit+delta
                    if estimated and (not current or count>1) then result.fallback=true end
                    result.rows[#result.rows+1]={id=id,count=count,ms=ms}
                    result.casts=result.casts+count
                    result.ms=result.ms+ms
                end
            end
        end
    end
    return result
end

-- Cast bars may briefly disappear between two casts in the same native batch.
function C.BatchPending()
    return request~=nil
end
function C.Start(id,count)
    if InCombatLockdown() then return false,"Herstellung ist im Kampf gesperrt." end
    if call(UnitCastingInfo,"player") or call(UnitChannelInfo,"player") then
        return false,"Eine Herstellung oder ein anderer Zauber läuft bereits."
    end
    local s=C.State(id)
    if not s then return false,"Unbekanntes Rezept." end
    if not s.mode then return false,"Öffne zuerst deine eigene Alchemie." end
    if s.reason then return false,s.reason end
    if type(count)~="number" or count<1 or count~=math.floor(count) or count>9999 then
        return false,"Gib 1 bis 9999 ganze Ansätze ein."
    end
    if count>s.can then return false,"Material reicht nur für "..s.can.." Ansätze. Menge anpassen." end
    local now=GetTime and GetTime()
    if now and last and now-last<.45 then return false,"Der vorige Klick wird noch verarbeitet." end
    local fn,key
    if s.mode=="legacy" then fn,key=DoTradeSkill,s.index
    else fn,key=C_TradeSkillUI.CraftRecipe,s.spell end
    if type(fn)~="function" then return false,"Herstellen ist in diesem Berufsfenster nicht verfügbar." end
    selectRecipe(s)
    if C.Mode()~=s.mode then return false,"Beruf gewechselt. Bitte erneut klicken." end
    if s.mode=="legacy" then
        local verified=C.State(id)
        if verified.index~=key or count>verified.can then return false,"Rezeptliste geändert. Bitte nochmals prüfen." end
    end
    -- One hardware click, one native batch. Only success events update the
    -- production plan and cost ledger, including partially interrupted batches.
    local ok,result=pcall(fn,key,count)
    if not ok or result==false then return false,"Herstellung abgelehnt. Rezept und Standort prüfen." end
    last=now
    C.focus=id
    request={spell=s.spell,qty=count,done=0}
    return true,N.Name(id).." angefordert. "..count.." Ansätze, bis zu "..(count*s.yield).." Stück."
end
function C.OnCast(event,spell)
    if observed and observed.spell==spell and not observed.ended then
        observed.ended=true
        if observed.count and event=="UNIT_SPELLCAST_SUCCEEDED" then
            oilArrival={id=N.Spells[spell],left=observed.count-1,expires=GetTime()*1000+1000}
        end
    end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then markLearned(spell) end
    if not request or request.spell~=spell then return end
    local name=N.Name(N.Spells[spell])
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
        request.done=request.done+1
        local done=request.done==request.qty
        message(name.."   "..request.done.." / "..request.qty.." Ansätze"..(done and " abgeschlossen." or " hergestellt."))
        if done then
            request=nil
            if C.BatchEnded then C.BatchEnded(N.Spells[spell],true) end
        end
    else
        message(name.." unterbrochen. "..request.done.." / "..request.qty.." Ansätze fertig. Voraussetzungen prüfen.")
        request=nil
        if C.BatchEnded then C.BatchEnded(N.Spells[spell],false) end
    end
end
local events=CreateFrame("Frame")
local queued=false
local function queueCheck()
    if queued then return end
    queued=true
    C_Timer.After(0,function()
        queued=false
        C.CheckRecipes()
    end)
end
for _,e in ipairs({"TRADE_SKILL_SHOW","TRADE_SKILL_CLOSE","TRADE_SKILL_UPDATE",
    "TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "PLAYER_LOGIN","NEW_RECIPE_LEARNED","LEARNED_SPELL_IN_TAB","SKILL_LINES_CHANGED"}) do
    pcall(events.RegisterEvent,events,e)
end
events:SetScript("OnEvent",function(_,event,spell)
    if event=="TRADE_SKILL_CLOSE" then
        C.focus=nil
        C.alternate=false
        -- The profession can close without a final interruption event.
        -- A later confirmed cast still gets recorded by the ledger.
        if request then
            local id=N.Spells[request.spell]
            request=nil
            if C.BatchEnded then C.BatchEnded(id,false) end
        end
    elseif event=="NEW_RECIPE_LEARNED" then markLearned(spell)
    elseif event~="PLAYER_REGEN_DISABLED" then queueCheck() end
    if event=="TRADE_SKILL_SHOW" or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" or event=="NEW_RECIPE_LEARNED" then
        C_Timer.After(.5,queueCheck)
    end
    if N.db then N.Refresh() end
end)
