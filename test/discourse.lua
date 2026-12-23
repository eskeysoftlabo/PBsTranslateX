-- Replay from here against either release with --review /path/to/PBsTranslateX.
-- The second panel was written after the last runtime change. Keep it out of training.
local review = arg[1] == "--review"
ADDON_DIR = review and assert(arg[2]) or "."
dofile("test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X
local used = {}
local function canonical(en)
	return T.Lower(en):gsub("%[[a-z]+:([^%]]+)%]","%1"):gsub("[%p%s]","")
end
for file,col in pairs({cyro_review=3, terms_review=3, english_review=3, zone_review=3, chat_reference=4,
	cyro_teacher=1, chat_teacher=1}) do
	for row in io.lines("test/data/"..file..".tsv") do
		if row:sub(1,1)~="#" and row~="" then
			local i=0
			for field in row:gmatch("[^\t]+") do
				i=i+1
				if i==col then used[canonical(field)]=file; break end
			end
		end
	end
end
local function replay(file, size)
	local count, exact = 0,0
	for row in io.lines("test/data/"..file..".tsv") do
		if row:sub(1,1)~="#" and row~="" then
			local area,en,ref=row:match("^(%a+)\t([^\t]+)\t([^\t]+)$")
			assert(ref and (area=="general" or area=="cyro"),row)
			local key=canonical(en)
			assert(not used[key],en.." duplicate in "..tostring(used[key]))
			used[key]=file
			T.SetCyrodiilPriority(area=="cyro")
			local out,reason,stats=addon:TranslateLine(en)
			count=count+1
			if out==ref and stats.unknown==0 then exact=exact+1 end
			if review then print(count,area,en,ref,out or ("["..tostring(reason).."]"),stats and stats.unknown or "-",file) end
		end
	end
	assert(count==size)
	if not review then print(file,exact,count) end
end
replay("discourse_review",40)
replay("discourse_holdout",32)
if review then return end

local D=T.Discourse
local function expect(en,ja)
	local out,reason,stats=addon:TranslateLine(en)
	assert(out==ja and stats.unknown==0,en.." -> "..tostring(out or reason).." expected "..ja)
end

T.SetCyrodiilPriority(true)
expect("No idea how many are left, I only saw the ones on the road.","何人残っているか分かりません。見たのは道にいた人だけです。")
expect("I can't tell how many are left in the tower.","塔の中に何人残っているか分かりません。")
expect("I saw the healer heading back.","ヒーラーが戻っているのを見ました。")
expect("I didn't see them go past the farm.","彼らが農場を通り過ぎるのを見ませんでした。")
expect("We saw the others heading back to the mine.","ほかの人たちが鉱山に戻っているのを見ました。")
expect("I don't know if they are at the mine or at the farm.","彼らが鉱山にいるか、それとも農場にいるか分かりません。")
expect("They weren't heading back to Ash.","彼らはアッシュ砦に戻っていませんでした。")
expect("We don't know where the group went.","グループがどこに行ったか分かりません。")
expect("Not sure if the tank left or got disconnected.","タンクが立ち去ったか、それとも回線が切れたか分かりません。")
expect("They didn't head back, but we did.","彼らは戻りませんでしたが、私たちは戻りました。")
expect("The healer went back, the tank didn't.","ヒーラーは戻りました。タンクは戻りませんでした。")
expect("I don't know if we should go back or wait here.","戻るべきか、それともここで待つべきか分かりません。")
expect("If I buy all four would you take 30k off the price?","4つ全部買うなら、価格から30,000ゴールド引いてもらえますか？")
expect("They haven't gone back to the mill yet.","彼らはまだ製材所に戻っていません。")

-- New combinations of subject, path, destination and inherited tense.
for who,subject in pairs({they="彼ら", ["the tank"]="タンク", ["the healer"]="ヒーラー"}) do
	for site,dest in pairs({["the farm"]="農場", ["the tower"]="塔", ["the bridge"]="橋", Ash="アッシュ砦"}) do
		expect("Did "..who.." turn back or go past "..site.."?",
			subject.."は引き返しましたか？それとも"..dest.."を通り過ぎましたか？")
		expect("Did "..who.." go back to "..site.." or wait here?",
			subject.."は"..dest.."に戻りましたか？それともここで待ちましたか？")
	end
end

-- An antecedent is usable once, within the same post, after a statement.
local post="Our healer went back to town. Theirs is still here."
expect(post,"味方のヒーラーは町に戻りました。敵のヒーラーはまだここにいます。")
assert(not T.Translate("Theirs is still here."):find("ヒーラー",1,true))
assert(not T.Translate("Our healer went back to town? Theirs is still here."):find("敵のヒーラー",1,true))
assert(not D.Read("Theirs is still here",""))
local recovered,_,stats=addon:TranslateLine("They went back to Ash, triplumzorp is at the tower.")
assert(stats.unknown==1 and recovered:find("アッシュ砦に戻りました。triplumzorp",1,true))
for _,s in ipairs({"If they go back, triplumzorp", "They went back, 1,000 gold",
	"They went back, @Account", "They went back, |H1:item:123|h[Test]|h"}) do
	assert(not D.Recover(s),s)
end
for _,s in ipairs({"How many of", "They went back to", "They went back to @Account",
	"They went back to |H1:zone:7|h[Ash]|h", "They went back to triplumzorp",
	"They went back "..string.rep("now ",42), "They went back "..string.rep("x",300)}) do
	assert(not D.Read(s,"?"),s)
end

T.SetCyrodiilPriority(false)
assert(not D.Read("They went back to Ash","."))
expect(post,"私たちのヒーラーは町に戻りました。彼らのヒーラーはまだここにいます。")
local original=D.Read
D.Read=function() error("unexpected discourse analysis") end
T.Translate("Did they go back or wait here?","ui")
T.SetUserEntries({bridge="n:ユーザーの橋"})
assert(T.Translate("They went back to the bridge."):find("ユーザーの橋",1,true))
T.SetUserEntries({})
T.Syntax.enabled=false
T.Translate("We went back to the bridge.")
T.Syntax.enabled=true
D.Read=original

-- Keep the sequence identical in Lua and LuaJIT. These include broken
-- utterances. Only execution safety is scored, never translation quality.
local seed=126
local function choose(list)
	seed=(seed*16807)%2147483647
	return list[1+seed%#list]
end
local fragments={
	"I don't know where they went","maybe the others went back to ash","I can stay until everyone gets back",
	"only three of them","not sure if our group left","no clue how many are still at the bridge",
	"did they go past the tower or head back","ours is still here","who else is stuck","theirs isn't",
	"been at 1 for 20 mins","stuck in combat","some1 there","if they turn back","i've been","glorpfoo",
	"I saw them","yes","it is gone","they weren't","they went back","How many of","absolutely",
	"they have a friend","can you tell if","we didn't","we saw them go past the tower"
}
local joins={" but "," and "," or ",", "," before "," after "," because "," so "," when "," if "," once "," "}
for i=1,4500 do
	if i==2251 then T.SetCyrodiilPriority(true) end
	local line=choose(fragments)..choose(joins)..choose(fragments)
	if i%3==0 then line=line..choose(joins)..choose(fragments) end
	local ok,out=pcall(D.Read,line,"?")
	assert(ok and (not out or type(out)=="string"),line.." -> "..tostring(out))
end
print("Discourse: OK")
