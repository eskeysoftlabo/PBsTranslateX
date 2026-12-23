-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final","reading_dev","reading_round","reading_final","clauses_dev","clauses_transfer","clauses_final","scope_dev","scope_transfer","scope_final","roles_dev","roles_transfer","roles_challenge","roles_final","meaning_dev","meaning_transfer","meaning_challenge","meaning_round4","meaning_final"}) do
	for row in io.lines("test/data/"..file..".tsv") do
		local en=row:match("^%a+\t([^\t]+)")
		if en then seen[T.Lower(en):gsub("[%s%p]","")]=file end
	end
end
local function run(name,size,minimum)
	local hits,total={},{}
	local first=0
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
				if kind=="lore" and total[kind]<=16 then first=first+1 end
			elseif review then print(name,kind,total[kind],en,out or reason,ref) end
		end
	end
	if name=="reference_final" or name=="reference_round" then
		print(name.." lore split",first,16,hits.lore-first,16)
		if not review then
			local final=name=="reference_final"
			assert(first>=(final and 13 or 16) and hits.lore-first>=(final and 8 or 7))
		end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		if not size[i] then assert(not total[k]);break end
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("reference_dev",{24,4,3},{22,4,3})
run("reference_transfer",{26,4,3},{25,4,3})
run("reference_round",{32,6,6},{23,5,6})
run("reference_final",{32,6,6},{21,5,5})
if review then return end

-- The parser may abandon a span, but must not discard restrictions,
-- turn an unbound pronoun into a specific objective, or copy item links.
local function check(src,expected)
	local actual=A.TranslateUILine(src,"tooltip")
	assert(actual==expected,src.." -> "..tostring(actual))
end
check("The thief stole the ring.","盗賊は指輪を盗んだ。")
check("The guard who made this key locked the door.","この鍵を作った衛兵は扉を施錠した。")
check("The key the guard found.","衛兵が見つけた鍵。")
check("The first page has been torn. No one knows why.","最初のページは破られている。なぜかは誰も知らない。")
assert(not A.TranslateUILine("The one beneath it is red.","tooltip"):find("ページ",1,true))
check("You cannot gain stacks for |cFFFFFF5|r seconds unless you block an attack.","攻撃を防御しない限り、|cFFFFFF5|r秒間スタックを得られない。")
local link="|H1:item:33|h[Silver Ring]|h"
local result=A.TranslateUILine("The first "..link.." has been lost, but not the one behind it.","tooltip")
local first,last=result:find(link,1,true)
assert(first and not result:find(link,last+1,true) and not result:find("#%d+#"))
for _,s in ipairs({"you cannot gain stacks until you die, unless you hurt a dragon",
	"you cannot gain stacks unless you block or kill an enemy",
	"you cannot gain stacks until you die unless you block or dodge",
	"you cannot gain stacks unless you heal an ally and block an attack or kill an enemy",
	"you cannot gain stacks unless you dodge an attack unless you block an attack",
	"you cannot gain stacks until the effect ends unless you dodge an attack in the dark"}) do
	assert(not A.ReadItemEffect(s,{},{}),s)
end
for _,s in ipairs({"Can we get it back before they know we lost it?",
	"Can we get the relic back before they know we lost it and the key?"}) do
	assert(not T.ReadProposal(T.Tokenize(s)),s)
end
assert(T.SetUserEntries({door="n:ドア",key="n:キー"}))
check("The door the guard opened is red.","衛兵が開けたドアは赤い。")
check("The letter that the guard who found the key wrote is blank.","キーを見つけた衛兵が書いた手紙は白紙だ。")
assert(T.SetUserEntries({}))
