-- Run the real EN-to-JA entry points, without changing the built-in dictionaries.
local review = arg[1] == "--review"
ADDON_DIR = review and assert(arg[2]) or "."
dofile("test/harness.lua")
local a,T = PBS_TRANSLATE_X, PBsTranslateX
local seen = {}
for _,file in ipairs({"item_tooltips","item_holdout"}) do
	for line in io.lines("test/data/"..file..".tsv") do
		local en=line:match("^%a+\t([^\t]+)")
		if en then seen[T.Lower(en):gsub("[%p%s]","")]=true end
	end
end
local function read(kind, en)
	if kind ~= "chat" then return a.TranslateUILine(en, "tooltip") end
	T.SetCyrodiilPriority(true)
	local ja,reason,stats = a:TranslateLine(en)
	return ja or ("["..tostring(reason).."]"),stats and stats.unknown or -1
end
local function run(file, size, minimum)
	local hit, count = {}, {}
	local total=0
	for row in io.lines("test/data/"..file..".tsv") do
		if row:sub(1,1) ~= "#" and row ~= "" then
			local kind,en,ref = row:match("^(%a+)\t([^\t]+)\t(.+)$")
			assert(ref, row)
			local id = T.Lower(en):gsub("[%p%s]","")
			assert(not seen[id] and not a.ReadCollectedLore(en), en)
			seen[id] = true
			total=total+1
			local ja,unknown = read(kind,en)
			count[kind] = (count[kind] or 0)+1
			hit[kind] = hit[kind] or 0
			if ja == ref and (unknown or 0) == 0 then
				hit[kind] = hit[kind]+1
			elseif review then
				print(kind,count[kind],en,ja,unknown or "")
			end
		end
	end
	assert(total==size)
	for i,kind in ipairs({"lore","effect","chat"}) do
		print(file, kind, hit[kind], count[kind])
		if not review then assert(hit[kind]>=minimum[i],file.." / "..kind) end
	end
end
run("context_dev",30,{16,6,8})
run("context_nested",22,{16,2,3})
if arg[3] ~= "dev" then
	run("context_unseen",40,{25,6,7})
	run("context_transfer",36,{21,4,7})
	run("context_final",30,{20,4,6}) -- All eight previous misses are now regression cases.
end
if review then return end

-- The same class can be a keep name. Test both priorities and vetoes.
local sample
for row in io.lines("test/data/context_dev.tsv") do
	if row:find("60 k health went",1,true) then sample=row end
end
local source,ref=sample:match("^chat\t([^\t]+)\t(.+)$")
for _,pvp in ipairs({true,false}) do
	T.SetCyrodiilPriority(pvp)
	assert(a:TranslateLine(source)==ref)
	assert(a:TranslateLine("I have 60 k hp")=="体力が6万ある")
	assert(a:TranslateLine("Can you use Warden port?")=="ウォーデンのポータルを使ってもらえますか？")
	assert(a:TranslateLine("WTS 60k whisper if interested")=="60,000ゴールドで売ります。興味があればささやいてください。")
	assert(not T.ReadProposal(T.Tokenize("What if we don't pick up the scroll?")))
	assert(not T.ReadProposal(T.Tokenize("If he had 60 gold, would it work?")))
	assert(not T.ReadProposal(T.Tokenize("Anyone need a healer except me")))
end
T.SetCyrodiilPriority(true)
assert(a:TranslateLine("port to Warden"):find("ウォーデン砦",1,true))
assert(a:TranslateLine("he has under 20 k health")=="彼は20k未満の体力を持っています")
assert(a:TranslateLine("he got like 40 k hp")=="彼は約40kHPを持っています")
assert(a:TranslateLine("I made it out of the tower")=="塔から抜け出しました")
assert(a:TranslateLine("I made it out of wood."):find("作りました",1,true))
assert(T.SetUserEntries({healer="n:独自回復",warden="n:独自のクラス",dragon="n:竜"}))
assert(a:TranslateLine("Anyone need a healer"):find("独自回復",1,true))
assert(a:TranslateLine("Use Warden portal"):find("独自のクラス",1,true))
assert(a.TranslateUILine("A statue of a sleeping dragon.","tooltip")=="眠る竜の像。")
assert(T.SetUserEntries({}))
assert(a.TranslateUILine("A tiny statue of a sleeping dragon.","menu")=="A tiny statue of a sleeping dragon.")
assert(not a:TranslateLine("日本語です anyone need a healer"))
