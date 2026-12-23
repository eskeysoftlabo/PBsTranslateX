-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final","reading_dev","reading_round","reading_final"}) do
	for row in io.lines("test/data/"..file..".tsv") do
		local en=row:match("^%a+\t([^\t]+)")
		if en then seen[T.Lower(en):gsub("[%s%p]","")]=file end
	end
end
local function run(name,size,minimum)
	local hits,total={},{}
	local composed,free=0,0
	for row in io.lines("test/data/"..name..".tsv") do
		if row~="" and row:sub(1,1)~="#" then
			local kind,en,ref=row:match("^(%a+)\t([^\t]+)\t([^\t]+)$")
			assert(ref,row)
			local key=T.Lower(en):gsub("[%s%p]","")
			assert(not seen[key] and not A.ReadCollectedLore(en),en)
			seen[key]=name
			local out,reason,stats
			if kind=="chat" then out,reason,stats=A:TranslateLine(en)
			else out=A.TranslateUILine(en,"tooltip") end
			total[kind]=(total[kind] or 0)+1
			hits[kind]=hits[kind] or 0
			if out==ref and (not stats or stats.unknown==0) then
				hits[kind]=hits[kind]+1
				if name=="clauses_final" and kind=="lore" then
					if total[kind]<=16 then composed=composed+1 else free=free+1 end
				end
			elseif review then print(name,kind,total[kind],en,out or reason,ref) end
		end
	end
	if name=="clauses_final" then
		print("Final lore split",composed,16,free,16)
		if not review then assert(composed==16 and free>=14) end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("clauses_dev",{24,2,2},{24,2,2})
run("clauses_transfer",{16,2,2},{16,2,2})
run("clauses_final",{32,4,4},{30,4,4})
if review then return end

-- Partial readings must not lose a clause or a protected span. These
-- failure-injection cases are not included in the reference scores.
local function check(src,expected,ctx)
	local out=A.TranslateUILine(src,ctx or "tooltip")
	assert(out==expected,src.." -> "..out)
end
local broken="The owner is missing, but the Zorvlak glimmers oddly."
local retained="持ち主は行方不明だ。しかし、the Zorvlak glimmers oddly。"
for _,context in ipairs({"tooltip","shop","crown"}) do check(broken,retained,context) end
check(broken,broken,"menu")
check("The Zevrath flurps, yet the first page is intact.","The Zevrath flurps。それでも、最初のページは無傷だ。")
check("The ink is fresh, but the Xyrvak quorps, and the key is missing.",
	"インクは新しい。しかし、the Xyrvak quorps。また、鍵がなくなっている。")
check("The ink is fresh, but |H1:item:32|h[Box]|h glurps 15 times.",
	"インクは新しい。しかし、|H1:item:32|h[Box]|h glurps 15 times。")
check("The owner is missing, but the dog still waits by the door.","持ち主は行方不明だが、犬は今でも扉のそばで待っている。")
check("The bell rings.","鈴は鳴っている。")
check("Silver Rings","銀の指輪")
check("A box of gems, gold, and silver rings.","宝石、金、銀の指輪が入った箱。")
check("This ring isn't gold, but the chain is heavy.","この指輪は金ではないが、鎖は重い。")
check("The effect cannot trigger more than once every |cFFFFFF9|r seconds.",
	"この効果は|cFFFFFF9|r秒につき最大1回しか発動しない。")
assert(not A.ReadItemEffect("this effect cannot trigger every #1# seconds",{"2"},{}))
assert(T.SetUserEntries({[broken:lower()]="x:手動の訳",bell="n:鐘"}))
check(broken,"手動の訳")
check("The bell rings.","鐘は鳴っている。")
assert(T.SetUserEntries({}))
T.Syntax.enabled=false
assert(A.TranslateUILine(broken,"tooltip")~=retained)
T.Syntax.enabled=true
