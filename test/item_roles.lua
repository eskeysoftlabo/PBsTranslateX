-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final","reading_dev","reading_round","reading_final","clauses_dev","clauses_transfer","clauses_final","scope_dev","scope_transfer","scope_final"}) do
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
	if name=="roles_challenge" or name=="roles_final" then
		print(name.." lore split",first,16,hits.lore-first,16)
		if not review then
			local challenge=name=="roles_challenge"
			assert(first>=(challenge and 16 or 15) and hits.lore-first>=(challenge and 10 or 16))
		end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("roles_dev",{22,3,4},{21,3,4})
run("roles_transfer",{24,4,4},{22,4,4})
run("roles_challenge",{32,6,6},{26,6,6})
run("roles_final",{32,6,6},{31,6,6})
if review then return end

-- Counterfactual checks. These recombinations are not counted as
-- independent evaluation examples.
local function check(src,ref)
	local actual=A.TranslateUILine(src,"tooltip")
	assert(actual==ref,src.." -> "..tostring(actual))
end
check("The edge of the page is torn.","ページの縁は破れている。")
check("An old map with a mark on the edge.","縁に印の付いた古い地図。")
check("A knife with a mark on the edge.","刃先に印の付いたナイフ。")
check("The cloth is red, not blue.","布は赤くて、青くない。")
check("The cloth is red, not the paper.","赤いのは布で、紙は赤くない。")
check("This sword has not been drawn or used.","この剣は抜かれても使われてもいない。")
check("The book has been hidden in the tower for |cFFFFFF3|r years.","本は|cFFFFFF3|r年間塔の中に隠されている。")
check("This effect cannot occur again until |cAAAAAA10|r seconds have passed.",
	"|cAAAAAA10|r秒が経過するまでこの効果は再発動しない。")
check("The signature has been crossed out but the date left intact.","署名は線で消されているが、日付は無傷のままになっている。")
for src,noun in pairs({key="鍵",map="地図",crown="王冠",dagger="短剣"}) do
	for location,place in pairs({["behind the mirror"]="鏡の裏に",["under the tree"]="木の下に",["in the box"]="箱の中に"}) do
		for years=2,5 do
			local ref=noun.."は"..years.."年間"..place.."隠されている。"
			local action="The "..src.." has been hidden "
			local span="for "..years.." years"
			check(action..span.." "..location..".",ref)
			check(action..location.." "..span..".",ref)
		end
	end
end
for event,when in pairs({["you die"]="倒れる",["you leave combat"]="戦闘を離れる",["this effect ends"]="この効果が終了する"}) do
	check("You can gain stacks until "..event..".",when.."までスタックを得られる。")
	check("You cannot gain stacks until "..event..".",when.."までスタックは得られない。")
end
for _,bad in ipairs({"you cannot gain stacks until you do not die",
	"you can gain another stack until the effect ends or something else happens",
	"you cannot gain stacks until #1# seconds have passed"}) do
	assert(not A.ReadItemEffect(bad,{},{}))
end
local link="|H1:item:32|h[Box]|h"
assert(A.TranslateUILine("The letter has been hidden in "..link.." for years.","tooltip"):find(link,1,true))
for _,bad in ipairs({"Can we get in without seeing the guards?","Think we can get in without anyone seeing the boss?",
	"Can we get in without alerting the guards and the dragon?"}) do
	assert(not T.ReadProposal(T.Tokenize(bad)),bad)
end
assert(T.SetUserEntries({dagger="n:ダガー"}))
check("The dagger has been hidden in the cave for 10 years.","ダガーは10年間洞窟の中に隠されている。")
assert(T.SetUserEntries({}))
