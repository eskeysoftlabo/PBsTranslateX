-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final","reading_dev","reading_round","reading_final","clauses_dev","clauses_transfer","clauses_final","scope_dev","scope_transfer","scope_final","roles_dev","roles_transfer","roles_challenge","roles_final"}) do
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
	if name=="meaning_round4" or name=="meaning_final" then
		print(name.." lore split",first,16,hits.lore-first,16)
		if not review then
			local minimum=name=="meaning_round4" and 15 or 16
			assert(first>=minimum and hits.lore-first>=minimum)
		end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		if not size[i] then assert(not total[k]);break end
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("meaning_dev",{22,2,2},{22,2,2})
run("meaning_transfer",{26,3,3},{25,3,3})
run("meaning_challenge",{18},{18})
run("meaning_round4",{32,6,6},{30,6,6})
run("meaning_final",{32,6,6},{32,6,6})
if review then return end

-- Distinguish metaphor from literal use, contrast from an exception,
-- and local anaphora from unrelated text on a recycled control.
local function check(src,expected)
	local actual=A.TranslateUILine(src,"tooltip")
	assert(actual==expected,src.." -> "..tostring(actual))
end
check("The queen has not been kind to the king.","女王は王に親切ではありません。")
check("The queen was kind to the guard.","女王は衛兵に親切でした。")
check("The door opens unless the key is broken.","鍵が壊れていなければ扉は開く。")
check("The door is closed, but the window is not.","扉は閉じているが、窓は閉じていない。")
check("No one but the queen opened the door.","扉を開けたのは女王だけだ。")
check("The first letter is blank. The last is stained with ink.","最初の手紙は白紙だ。最後の手紙にはインクの染みが付いている。")
assert(not A.TranslateUILine("The last is stained with ink.","tooltip"):find("手紙",1,true))
assert(not A.TranslateUILine("The first page is dry. Xyrvak glurps. The last is stained with ink.","tooltip"):find("最後のページ",1,true))
check("You cannot gain stacks for 2 seconds after you stop blocking.","防御をやめた後、2秒間スタックを得られない。")
check("When this effect ends, you cannot gain stacks for |cFFFFFF5|r seconds.","この効果が終了すると、|cFFFFFF5|r秒間スタックを得られない。")
local link="|H1:item:33|h[Silver Ring]|h"
check("A key that opens every door except "..link..".",link.."以外ならどの扉でも開けられる鍵。")
for _,s in ipairs({"Can we escape before they notice it's gone?",
	"Can we escape before they notice that the scroll is gone and the gate is open?",
	"Can we escape before the guards realize the flag is not missing?"}) do
	assert(not T.ReadProposal(T.Tokenize(s)),s)
end
for _,s in ipairs({"unless the effect is active, you can gain stacks",
	"when this effect ends, you cannot gain stacks for #1# years",
	"you cannot earn additional stacks for #1# seconds after you die or go home"}) do
	assert(not A.ReadItemEffect(s,{"9"},{}),s)
end
assert(T.SetUserEntries({door="n:ドア",key="n:キー"}))
check("A key that opens every door but its owner's.","持ち主のドア以外ならどのドアでも開けられるキー。")
assert(T.SetUserEntries({}))
