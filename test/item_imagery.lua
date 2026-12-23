-- These examples are test inputs only. Compare any manifest-compatible build:
--   lua test/item_imagery.lua --review path/to/addon
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
local function key(en) return T.Lower(en):gsub("[%s%p]","") end
local history={
	item="tooltips holdout",context="dev nested unseen transfer final",reading="dev round final",
	clauses="dev transfer final",scope="dev transfer final",roles="dev transfer challenge final",
	meaning="dev transfer challenge round4 final",reference="dev transfer round final",
	binding="dev transfer round scope final",
}
for prefix,panels in pairs(history) do
	for panel in panels:gmatch("%S+") do
		for row in io.lines("test/data/"..prefix.."_"..panel..".tsv") do
			local en=row:match("^%a+\t([^\t]+)")
			if en then seen[key(en)]=true end
		end
	end
end
local function run(panel,size,minimum,second)
	local n,hits,left=0,0,0
	for row in io.lines("test/data/"..panel..".tsv") do
		local kind,en,ref=row:match("^(%a+)\t([^\t]+)\t([^\t]+)$")
		assert(ref and kind=="lore",row)
		local id=key(en)
		assert(not seen[id] and not A.ReadCollectedLore(en),en)
		seen[id]=true
		local ja=A.TranslateUILine(en,"tooltip")
		n=n+1
		if ja==ref then
			hits=hits+1
			if n<=20 then left=left+1 end
		elseif review then print(panel,n,en,ja,ref) end
	end
	print(panel,"total",hits,n)
	assert(n==size)
	if second then
		print(panel,"split",left,hits-left)
		if not review then assert(left>=minimum and hits-left>=second,panel) end
	elseif not review then assert(hits>=minimum,panel) end
end
run("imagery_roles",16,13)
run("imagery_metaphor",18,18)
run("imagery_time",16,13)
run("imagery_ellipsis",18,13)
run("imagery_focus",16,15)
run("imagery_final",40,16,5)
if review then return end

-- The previous blind panel is a regression set. Do not count it as new.
local hits,n=0,0
for row in io.lines("test/data/binding_final.tsv") do
	local en,ref=row:match("^lore\t([^\t]+)\t([^\t]+)$")
	assert(ref,row)
	n=n+1
	if A.TranslateUILine(en,"tooltip")==ref then hits=hits+1 end
end
assert(n==40 and hits>=37)
local function check(en,ref)
	local actual=A.TranslateUILine(en,"tooltip")
	assert(actual==ref,en.." -> "..tostring(actual))
end
check("The captain never returned. His crew did.","船長は一度も戻らなかった。乗組員は戻った。")
check("The guard who opened the door did not return.","扉を開けた衛兵は戻らなかった。")
check("The bell will never ring again.","鈴は二度と鳴らない。")
check("The rain did not wash away the names.","名前は雨に洗い流されなかった。")
check("The king has never forgotten the promise.","王は約束を一度も忘れたことがない。")
check("The sea took the captain. It left his boots behind.","船長は海に命を奪われた。後に残ったのは船長のブーツだった。")
check("The guard remembers the sword but not the shield.","衛兵は剣を覚えているが、盾は覚えていない。")
check("The sea took the ring. It left the stone behind.","指輪は海にさらわれた。石は残された。")
check("The captain gave back the sword.","船長は剣を返した。")
check("The ink faded.","インクは色あせた。")
assert(not A.TranslateUILine("The promise did not.","tooltip"):find("色あせ",1,true))
for _,en in ipairs({"The captain took the sailor.","The queen remembers her son.","The guard took the ring."}) do
	assert(not A.TranslateUILine(en,"tooltip"):find("命を奪",1,true))
end
local link="|H1:display:@TheStorm|h[The Storm]|h"
local out=A.TranslateUILine(link.." took the captain. It left his boots behind.","tooltip")
local pos,finish=out:find(link,1,true)
assert(pos and not out:find(link,finish+1,true) and not out:find("命を奪",1,true))
assert(T.SetUserEntries({dagger="n:短刀",ink="n:墨"}))
check("The captain returned without his dagger.","船長は短刀を持たずに戻った。")
check("The ink faded. The promise did not.","墨は色あせた。約束は色あせなかった。")
assert(T.SetUserEntries({}))
