-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final","reading_dev","reading_round","reading_final","clauses_dev","clauses_transfer","clauses_final"}) do
	for row in io.lines("test/data/"..file..".tsv") do
		local en=row:match("^%a+\t([^\t]+)")
		if en then seen[T.Lower(en):gsub("[%s%p]","")]=file end
	end
end
local function run(name,size,minimum)
	local hits,total={},{}
	local bands={0,0,0}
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
				if name=="scope_final" and kind=="lore" then
					local k=math.ceil(total[kind]/12)
					bands[k]=bands[k]+1
				end
			elseif review then print(name,kind,total[kind],en,out or reason,ref) end
		end
	end
	if name=="scope_final" then
		print("Final lore by topic",bands[1],bands[2],bands[3])
		if not review then assert(bands[1]>=11 and bands[2]>=11 and bands[3]>=12) end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("scope_dev",{24,2,2},{23,2,2})
run("scope_transfer",{24,2,2},{23,2,2})
run("scope_final",{36,4,4},{34,4,4})
if review then return end

-- Minimal pairs and safety checks, separate from the evaluation sets.
local function check(src,expected,ctx)
	local out=A.TranslateUILine(src,ctx or "tooltip")
	assert(out==expected,src.." -> "..tostring(out))
end
check("The key is broken.","鍵は壊れている。")
check("The key isn't broken.","鍵は壊れていない。")
check("The lock is not broken, but the key is.","錠は壊れていないが、鍵は壊れている。")
check("The key no longer fits any lock.","鍵は今はもうどの錠にも合わない。")
check("Not all of the pages are legible.","すべてのページが読めるわけではない。")
check("None of the pages are legible.","どのページも読めない。")
check("This ring has been worn.","この指輪は身に着けられている。")
check("This ring has not been worn.","この指輪は身に着けられていない。")
check("The book has been read by no one.","本は誰にも読まれていない。")
check("The book hasn't been read by anyone.","本は誰にも読まれていない。")
check("The blade has never been sharpened, but the sword has.","刃は一度も研がれたことがないが、剣は研がれている。")
check("The name has been scratched out, but the date has not.","名前は削り取られているが、日付は削り取られていない。")
check("The guard drinks water.","衛兵は水を飲む。")
check("This blade drinks blood.","この刃は血を吸う。")
check("The mirror drinks the moonlight.","鏡は月明かりを吸い込む。")
check("The chest holds gold.","宝箱には金が入っている。")
check("The bow has never been drawn.","弓は一度も引かれたことがない。")
local sword="The sword has never been drawn."
for _,context in ipairs({"tooltip","shop","crown"}) do check(sword,"剣は一度も抜かれたことがない。",context) end
check(sword,sword,"menu")
check("|cFFFFFFThis ring has never been worn.|r","|cFFFFFFこの指輪は一度も身に着けられたことがない。|r")
check("You can only gain |cFFFFFF2|r stacks every 4 seconds.","スタックは4秒につき|cFFFFFF2|rつしか得られない。")
local link="|H1:item:32|h[Box]|h"
local output=A.TranslateUILine("The shield is unbroken, but "..link.." has not been seen.","tooltip")
assert(output:find(link,1,true))
assert(T.SetUserEntries({ring="n:リング",[sword:lower()]="x:手動の訳"}))
check(sword,"手動の訳")
check("This ring has never been worn.","このリングは一度も身に着けられたことがない。")
assert(T.SetUserEntries({}))
