-- ChainMaster 0.2.6, GPL-3.0. Passive skillchain tracker.
local data=require('chainmaster_data')
local rules=require('chainmaster_rules')
for group,entries in pairs(require('chainmaster_extra')) do
    for id,row in pairs(entries) do data[group][id]=data[group][id] or row end
end
local E={data=data,info=rules.info,list={}}
for _,g in ipairs({'weapon_skills','spells','job_abilities','monster_abilities'}) do
    for id,row in pairs(data[g]) do
        local tag=({weapon_skills='WS',spells='Magic',job_abilities='JA',monster_abilities='Pet/NPC'})[g]
        if g=='spells' then tag=(id>=512 and id<768) and 'BLU' or 'SCH' end
        table.insert(E.list,{tag=tag,id=id,row=row})
    end
end
function E.combine(props,nextProps)
    for _,a in ipairs(props) do
        for _,b in ipairs(nextProps) do
            local match=rules.info[a] and rules.info[a][b]
            if match then return match[2],match[1]==4,match[1] end
        end
    end
end
local function properties(row,id,ctx)
    if ctx and row.aeonic and (id==ctx.main or id==ctx.range) then
        local p={unpack(row.skillchain)}
        p[#p+1]=row.aeonic
        return p
    end
    return row.skillchain
end
function E.options(props,step,ctx)
    local result,seen={},{}
    for _,a in ipairs(E.list) do
        local personal=a.tag=='WS' and ctx or nil
        local name,final,level=E.combine(props,properties(a.row,a.id,personal))
        if final and personal and (step or 1)+1>=5-ctx.level then
            if name=='Light' then name='Radiance' elseif name=='Darkness' then name='Umbra' end
        end
        local key=a.tag..a.row.en..tostring(name)
        if name and not seen[key] then
            seen[key]=true
            result[#result+1]={tag=a.tag,id=a.id,skill=a.row.en,result=name,level=level,final=final}
        end
    end
    table.sort(result,function(a,b)
        if a.level~=b.level then return a.level>b.level end
        if a.tag~=b.tag then return a.tag=='WS' or (b.tag~='WS' and a.tag<b.tag) end
        return a.skill<b.skill
    end)
    return result
end
local function proc(n)
    if n>=288 and n<=301 then return rules.names[n-287] end
    if n>=385 and n<=398 then return rules.names[n-384] end
    if n>=767 and n<=770 then return n%2==1 and 'Radiance' or 'Umbra' end
end
-- Read only complete 0x28 records and ignore any unused buffer tail.
function E.parse(s,size)
    if type(s)~='string' or #s<19 then return end
    if size~=nil and (type(size)~='number' or size~=size or size<19) then return end
    local pos,limit=40,math.min(#s,size or #s)*8
    local function take(n)
        if pos+n>limit then error('short action') end
        local v,shift=0,0
        while n>0 do
            local bit=pos%8
            local k=math.min(8-bit,n)
            v=v+(math.floor(s:byte(1+math.floor(pos/8))/2^bit)%2^k)*2^shift
            pos,shift,n=pos+k,shift+k,n-k
        end
        return v
    end
    local a={actor=take(32),targets={}}
    local count=take(6)
    if count==0 or a.actor==0 then return end
    take(4)
    a.cat=take(4)
    if not ({[3]=true,[4]=true,[6]=true,[11]=true,[13]=true,[14]=true,[15]=true})[a.cat] then return end
    a.id=take(16)
    take(16);take(32)
    for i=1,count do
        local target={id=take(32)}
        local hits=take(4)
        for j=1,hits do
            local miss=take(3)
            take(2);take(12);take(5);take(5)
            take(17)
            local msg=take(10)
            take(31)
            if miss~=1 and not target.msg then target.msg=msg end
            if msg==188 then target.wsMiss=true end
            if take(1)>0 then
                take(6);take(4);take(17)
                local effect=proc(take(10))
                if miss~=1 then target.result=effect or target.result end
            end
            if take(1)>0 then take(6);take(4);take(14);take(10) end
        end
        if not target.msg and target.wsMiss then target.msg=188 end
        a.targets[i]=target
    end
    return a
end
function E.reset() E.chains={};E.buffs={} end
E.reset()
local good={[103]=true,[110]=true,[185]=true,[187]=true,[238]=true,[317]=true,[802]=true}
-- Category 3 can carry job abilities with the same numeric IDs as WS.
-- Only weapon-skill messages may start a WS chain or cut its burst short.
local wsHit={[103]=true,[185]=true,[187]=true,[238]=true}
local abilityHit={[110]=true,[317]=true,[802]=true}
local buffSuccess={[100]=true,[319]=true,[320]=true,[441]=true,[602]=true}
local function lookup(c,id)
    if c==3 and id<256 then return data.weapon_skills[id] end
    if c==4 then return data.spells[id] end
    if c==11 or c==13 or c==3 then return data.monster_abilities[id] end
    if c==6 or c==14 or c==15 then return data.job_abilities[id] end
end
-- A successful Chainbound application is an opener, not a skillchain.
local bound={
    [209]={name='Wild Flourish',duration=3,props={'Compression','Liquefaction','Induration','Reverberation','Scission'}},
    [320]={name='Konzen-ittai',duration=60,props={'Light','Darkness','Gravitation','Fragmentation','Distortion','Fusion','Liquefaction','Induration','Reverberation','Compression','Impaction'}}
}
local function apply(a,t,row,now,ctx,eligible)
    local last=E.chains[t.id]
    if last and last.close<=now then last=nil end
    local ws=a.cat==3 and a.id<256
    local sc=t.result
    local opener=(a.cat==6 or a.cat==14 or a.cat==15) and bound[a.id]
    if opener then
        if t.msg==529 and not (a.id==209 and last) then
            E.chains[t.id]={target=t.id,actor=a.actor,name=opener.name,step=1,props=opener.props,
                bound=true,start=now,open=now,close=now+opener.duration,burst=now,final=false}
        end
        return
    end
    if ws and not sc and E.chains[t.id] then
        E.chains[t.id].burst=now
        if not eligible then
            if (last and last.bound) or (t.msg and t.msg~=188) then E.chains[t.id]=nil end
        end
    end
    if not sc and not eligible then return end
    local localAM=ws and ctx and ctx.actor==a.actor and ctx or nil
    local incoming=row and properties(row,a.id,localAM)
    local step=sc and ((last and last.step or 1)+1) or 1
    local level=sc and rules.info[sc].lvl
    local final=sc=='Umbra' or sc=='Radiance'
    if sc and last and row then
        local predicted,terminal,combinedLevel=E.combine(last.props,incoming)
        if predicted==sc then
            level=combinedLevel
            final=final or terminal
        end
    end
    local props=sc and {sc} or incoming
    local helix=a.cat==4 and ((a.id>=278 and a.id<=285) or (a.id>=885 and a.id<=892))
    local open=now+(row and row.delay or 3)
    E.chains[t.id]={target=t.id,actor=a.actor,name=row and row.en or ('Action #'..a.id),
        step=step,props=props,sc=sc,level=level,start=now,open=open,close=final and now or open+math.max(2,8-step),
        burst=sc and now+(helix and 12 or 10) or now,final=final}
end
function E.feed(a,now,ctx)
    local first=a.targets[1]
    if a.cat==3 and a.id<256 then
        if not first or abilityHit[first.msg] then return end
        if not first.result and not wsHit[first.msg] and first.msg~=188 then return end
    end
    local row=lookup(a.cat,a.id)
    local buff=E.buffs[a.actor]
    if a.cat==6 and (a.id==94 or a.id==317) and first and first.id==a.actor and buffSuccess[first.msg] then
        local blu=a.id==94
        E.buffs[a.actor]={blu=blu,expires=now+(blu and 30 or 60)}
    end
    local used=false
    for i,t in ipairs(a.targets) do
        if i>1 and a.cat==3 and a.id<256 then break end
        local ok=row and good[t.msg]
        if a.cat==4 then
            local matches=buff and buff.expires>now and buff.blu==(a.id>=512 and a.id<768)
            local damage=t.msg==2 or (i>1 and t.msg==264)
            ok=row and matches and damage
            if matches and row and (damage or t.msg==252 or t.msg==265 or t.result) then used=true end
        end
        if t.id>0 then apply(a,t,row,now,ctx,ok) end
    end
    if used then E.buffs[a.actor]=nil end
end

function E.expire(now)
    for k,v in pairs(E.chains) do if math.max(v.burst,v.close)<=now then E.chains[k]=nil end end
    for k,v in pairs(E.buffs) do if v.expires<=now then E.buffs[k]=nil end end
end
return E
