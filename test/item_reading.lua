-- Compare the same input at the UI/chat boundaries on two different releases.
local review=arg[1]=="--review"
ADDON_DIR=review and assert(arg[2]) or "."
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
T.SetCyrodiilPriority(true)
local seen={}
for _,file in ipairs({"item_tooltips","item_holdout","context_dev","context_nested","context_unseen","context_transfer","context_final"}) do
	for row in io.lines("test/data/"..file..".tsv") do
		local en=row:match("^%a+\t([^\t]+)")
		if en then seen[T.Lower(en):gsub("[%s%p]","")]=file end
	end
end
local function run(name,size,minimum)
	local hits,total={},{}
	local recombined,free=0,0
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
				if kind=="lore" and name=="reading_final" then
					if total[kind]<=16 then recombined=recombined+1 else free=free+1 end
				end
			elseif review then print(kind,total[kind],en,out or reason) end
		end
	end
	if name=="reading_final" then
		print("reading_final lore split",recombined,16,free,12)
		if not review then assert(recombined>=16 and free>=11) end
	end
	for i,k in ipairs({"lore","effect","chat"}) do
		assert(total[k]==size[i],name.." "..k)
		print(name,k,hits[k],total[k])
		if not review then assert(hits[k]>=minimum[i],name.." "..k) end
	end
end
run("reading_dev",{20,4,4},{20,4,4})
run("reading_round",{24,4,4},{23,4,2})
run("reading_final",{28,4,4},{27,4,4}) -- Now a regression check for 1.26.
if review then return end

local function tooltip(en,ja)
	local actual=A.TranslateUILine(en,"tooltip")
	assert(actual==ja,en.." -> "..tostring(actual))
end
tooltip("The letter is faded.","手紙は色あせている。")
tooltip("The fruit is fresh.","果実は新鮮だ。")
tooltip("The ink is not fresh.","インクは新しくない。")
tooltip("The old man is missing.","年老いた男性は行方不明だ。")
tooltip("The text was legible but is now faded.","文面は読めたが、今は色あせている。")
tooltip("The ink went cold.","インクは冷たくなった。")
tooltip("A |H1:item:45|h[Ring]|h in the shape of a wolf.","狼の形をした|H1:item:45|h[Ring]|h。")
tooltip("Each stack increases your Armor by |cFFD700100|r for 5 seconds.",
	"1スタックにつき5秒間、防御力が|cFFD700100|r増加する。")
assert(A:TranslateLine("what if the healer uses the portal before the tank dies?")==
	"タンクが倒れる前にヒーラーがポータルを使ったらどうかな？")
assert(T.SetUserEntries({marks="n:符号",wolf="n:オオカミ"}))
tooltip("The marks on the blade are faint.","刃の符号はかすかだ。")
tooltip("A ring in the shape of a wolf.","オオカミの形をした指輪。")
assert(T.SetUserEntries({}))
tooltip("The marks on the blade are faint.","刃の印はかすかだ。")
local s="A ring in the shape of a wolf."
assert(A.TranslateUILine(s,"menu")==s)
