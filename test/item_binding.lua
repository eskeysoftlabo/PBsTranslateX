-- These examples are test inputs only. Compare any manifest-compatible build:
--   lua test/item_binding.lua --review path/to/addon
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
run("binding_dev",16,15)
run("binding_transfer",20,19)
run("binding_round",20,20)
run("binding_scope",16,16)
run("binding_final",40,18,6)
if review then return end

-- Previously assessed cases are regressions, never counted as new examples.
for row in io.lines("test/data/reference_final.tsv") do
	local kind,en,ref=row:match("^(%a+)\t([^\t]+)\t([^\t]+)$")
	local out,reason,stats
	if kind=="chat" then out,reason,stats=A:TranslateLine(en)
	else out=A.TranslateUILine(en,"tooltip") end
	assert(out==ref and (not stats or stats.unknown==0),en.." -> "..tostring(out or reason))
end
local function check(s,ref)
	local out=A.TranslateUILine(s,"tooltip")
	assert(out==ref,s.." -> "..tostring(out))
end
check("The bell rings when the door opens.","扉が開くと鈴は鳴る。")
check("The rain has not washed away the name.","名前は雨に洗い流されていない。")
check("The fire spared the map.","地図は炎を免れた。")
check("The queen bought the ring from the merchant.","女王は商人から指輪を買った。")
check("You cannot gain stacks for 15 seconds unless you heal an ally or an enemy dies.",
	"味方を回復するか敵が倒れない限り、15秒間スタックを得られない。")
for _,s in ipairs({"you block or an ally dies","you kill an enemy or an attack dies",
	"you heal an ally and defeat an enemy or the ally falls"}) do
	assert(not A.ReadItemEffect("you cannot gain stacks unless "..s,{},{}),s)
end
assert(A:TranslateLine("Can I get the flag back without them realizing I dropped it?")=="旗を落としたことに気づかれずに取り戻せるかな？")
assert(A:TranslateLine("Can we get the relic back without the guards knowing we lost it?")=="遺物を失ったことを衛兵に知られずに取り戻せるかな？")
assert(not T.ReadProposal(T.Tokenize("Can we get it back without them knowing we stole it?")))

-- No leakage of a tool or actor across separate UI labels. Literal roles
-- and player identities must not acquire a figurative meaning.
for _,s in ipairs({"The guard has never seen the door it opens.",
	"The guard who lost the sword has never seen the door it opens."}) do
	assert(not A.TranslateUILine(s,"tooltip"):find("その鍵",1,true))
end
for _,s in ipairs({"The captain took the guard.","The sea took the ring."}) do
	assert(not A.TranslateUILine(s,"tooltip"):find("命",1,true))
end
local link="|H1:display:@TheSea|h[The Sea]|h"
local out=A.TranslateUILine(link.." took the captain.","tooltip")
local pos,finish=out:find(link,1,true)
assert(pos and not out:find(link,finish+1,true) and not out:find("命",1,true))
assert(T.SetUserEntries({smith="n:鍛冶屋",sword="n:太刀"}))
check("The sword the queen bought from the smith is broken.","女王が鍛冶屋から買った太刀は壊れている。")
assert(T.SetUserEntries({}))
