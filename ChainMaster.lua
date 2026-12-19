-- ChainMaster for Ashita v4 / GNU GPL v3. See SOURCES.md for data credits.
addon.name='ChainMaster'
addon.author='ChainMaster contributors'
addon.version='0.2.6'
addon.desc='Passive skillchain and burst HUD'
require('common')
local A=require('chainmaster_aeonic')
local hud=require('chainmaster_hud')
local E=require('chainmaster_engine')
local mode,visible,query,preview,page='My WS',true,'',nil,1
local last,stamp,job,active,rows,seenAt,filter=nil,0,nil,nil,{},0,''
local function reset()
    E.reset()
    last,preview,active,job,rows=nil,nil,nil,nil,{}
    page=1
end
local function bounded(arg,default,lo,hi)
    local n=tonumber(arg)
    if not n or n~=n or math.abs(n)==math.huge then return default end
    return math.max(lo,math.min(hi,n))
end
local function actorName(id)
    local p=AshitaCore:GetMemoryManager():GetParty()
    for i=0,17 do if p:GetMemberServerId(i)==id then return p:GetMemberName(i) or '?' end end
    local ent=AshitaCore:GetMemoryManager():GetEntity()
    local i=id%2048
    if ent:GetServerId(i)==id then return ent:GetName(i) or '?' end
    for j=0,2302 do
        if ent:GetServerId(j)==id then return ent:GetName(j) or '?' end
    end
    return '#'..id
end
local function demo()
    local t=os.clock()
    preview={name='Chant du Cygne',actorName='Demo / BLU',targetName='Training Dummy',props={'Light','Distortion'},step=1,start=t,open=t+3,close=t+10,burst=t}
    visible=true
end
ashita.events.register('packet_in','chainmaster_read',function(e)
    if e.blocked or e.injected then return end
    if e.id==10 or e.id==11 then reset();return end
    if e.id~=40 then return end
    local raw=e.data_modified or e.data
    local now=os.clock()
    if type(raw)~='string' or (last==raw and now-stamp<0.25) then return end
    local ok,a=pcall(E.parse,raw,e.size)
    if not ok or not a then return end
    last,stamp=raw,now
    local ctx
    if a.cat==3 and a.id<256 then ctx=A.read(AshitaCore:GetMemoryManager()) end
    E.feed(a,now,ctx)
end)
ashita.events.register('command','chainmaster_cmd',function(e)
    if type(e.command)~='string' then return end
    local args=e.command:args()
    if not args or not args[1] or args[1]:lower()~='/chainmaster' then return end
    e.blocked=true
    local key=(args[2] or ''):lower()
    if key=='demo' then demo()
    elseif key=='size' then hud.scale=bounded(args[3],80,60,130)/100
    elseif key=='rows' then hud.count=math.floor(bounded(args[3],5,1,5));page=1
    elseif key=='live' then preview=nil;visible=true
    elseif key=='reset' then reset();mode='All';query='';visible=true
    elseif key=='find' then query=table.concat(args,' ',3):lower();page=1;visible=true
    elseif key=='all' or key=='mine' then mode=key=='all' and 'All' or 'My WS';page=1;visible=true
    elseif key=='' then visible=not visible
    else print('[ChainMaster] demo | live | all | mine | find | size | rows | reset') end
end)
local function refresh(s,now,player,ctx)
    local key=ctx and ctx.key or '-'
    local k=mode..'/'..query..'/'..key
    if active~=s or filter~=k then page=1;seenAt=0 end
    if active==s and filter==k and (mode~='My WS' or now-seenAt<.5) then return end
    active,filter,seenAt=s,k,now
    if s.optionsKey~=key then
        s.optionsKey=key
        s.options=s.final and {} or E.options(s.props,s.step,ctx)
    end
    rows={}
    for _,v in ipairs(s.options) do
        local add=mode=='All' or mode==v.tag or (mode=='Magic' and (v.tag=='BLU' or v.tag=='SCH'))
            or (mode=='Pet/NPC' and v.tag=='JA')
        if mode=='My WS' and v.tag=='WS' and v.id>0 and v.id<256 then
            local ok,known=pcall(function()return player:HasWeaponSkill(v.id)end)
            add=ok and (known==true or known==1)
        end
        if add and (v.skill..' '..v.result):lower():find(query,1,true) then rows[#rows+1]=v end
    end
end
ashita.events.register('d3d_present','chainmaster_hud',function()
    local t=os.clock()
    E.expire(t)
    if not visible then return end
    local mm=AshitaCore:GetMemoryManager()
    if not mm then return end
    local pl=mm:GetPlayer()
    if not pl then return end
    local j=pl:GetMainJob()
    if not j or j==0 then
        if job then reset() end
        return
    end
    if job and j~=job then reset() end
    job=j
    if preview and t>=preview.close then preview=nil end
    local target=mm:GetTarget()
    local s=preview or (target and E.chains[target:GetServerId(0)])
    if not s then return end
    if not s.actorName then
        local ok,name=pcall(actorName,s.actor)
        s.actorName=ok and name or '?'
        ok,name=pcall(actorName,s.target)
        s.targetName=ok and name or '?'
    end
    if s.close>t then
        local ctx=mode=='My WS' and not preview and A.read(mm) or nil
        s.amHint=ctx and ('    AM '..ctx.level) or ''
        refresh(s,t,pl,ctx)
    end
    page,mode=hud.show(s,t,rows,page,mode,query,E.info)
end)
ashita.events.register('load','chainmaster_load',function()hud.load();print('[ChainMaster 0.2.6 beta] /chainmaster demo | /chainmaster all | /chainmaster mine | /chainmaster find Light')end)
ashita.events.register('unload','chainmaster_unload',reset)
