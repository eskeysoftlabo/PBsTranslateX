-- Replay the same references under another add-on with --review /path/to/previous.
local review = arg[1] == "--review"
ADDON_DIR = review and arg[2] or "."
dofile("test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X

T.SetCyrodiilPriority(true)
local scores, seen, fresh = {}, {}, {}
local function canonical(en)
	return T.Lower(en):gsub("[.!?]+$",""):gsub("'", ""):gsub("%s+", " ")
end
for row in io.lines("test/data/cyro_review.tsv") do
	if row ~= "" and row:sub(1,1) ~= "#" then
		local cycle, topic, en, ja = row:match("^([a-z]+)\t([a-z]+)\t([^\t]+)\t([^\t]+)$")
		assert(ja and not seen[en], row)
		seen[en] = true
		if cycle == "fresh" or cycle == "unseen" or cycle == "novel" or cycle == "blind" or cycle == "field" or cycle == "open" then fresh[canonical(en)] = true end
		local out, reason, stats = addon:TranslateLine(en)
		local count = scores[cycle] or {0,0}
		scores[cycle] = count
		count[2] = count[2]+1
		if out == ja and stats.unknown == 0 then count[1] = count[1]+1
		elseif review then print(cycle, topic, en, out or reason, ja) end
	end
end
for _, key in ipairs({"a","b","c","d","e","audit","f","g","h","i","j","k","fresh","l","m","n","o","p","unseen","q","r","s","t","u","v","w","novel","x","y","z","aa","ab","ac","blind","ad","ae","field","open"}) do
	local count = scores[key]
	if count then print(key, count[1] .. "/" .. count[2]) end
end
if review then return end
local expected = { a=16, b=16, c=20, d=20, e=18, audit=30, f=16, g=16, h=18, i=16, k=12, fresh=36, l=12, m=16, n=16, p=18,
	unseen=35, q=12, r=14, s=16, t=14, u=16, v=12, w=12, novel=32, x=12, aa=12, ab=14, ac=16, blind=35, ad=18, ae=18 }
for key, size in pairs(expected) do
	assert(scores[key][1] == size and scores[key][2] == size, key)
end
assert(scores.j[1] >= 11 and scores.j[2] == 12)
assert(scores.o[1] >= 12 and scores.o[2] == 16)
assert(scores.y[1] >= 13 and scores.y[2] == 14)
assert(scores.z[1] >= 10 and scores.z[2] == 14)
assert(scores.field[1] >= 23 and scores.field[2] == 25)
assert(scores.open[1] >= 10 and scores.open[2] == 25)

local total = 0
local function expect(en, ja)
	local out, reason, stats = addon:TranslateLine(en)
	assert(out == ja and stats.known > 0 and stats.unknown == 0,
		en .. "\ngot " .. tostring(out or reason) .. "\nwant " .. ja)
	total = total + 1
end
for row in io.lines("test/data/cyro_teacher.tsv") do
	if row:sub(1,1) ~= "#" and row ~= "" then
		local en, ja = row:gsub("%[[a-z]+:([^%]]+)%]","%1"):match("^(.-)\t(.+)$")
		assert(not fresh[canonical(en)], en)
		expect(en, ja)
	end
end
for row in io.lines("test/data/chat_teacher.tsv") do
	if row:sub(1,1) ~= "#" and row ~= "" then
		local en = row:gsub("%[[a-z]+:([^%]]+)%]","%1"):match("^([^\t]+)")
		assert(not fresh[canonical(en)],en)
	end
end
print("teacher",total)
assert(total >= 881)

-- Combine unseen values and word orders, keeping the origin distinct from the target.
local alliances = {ep="パクト",dc="カバナント",ad="ドミニオン",reds="パクト",blues="カバナント",yellows="ドミニオン"}
local counts = {["11+"]="11人以上",["7-13"]="7〜13人",["about 16"]="約16人",["9"]="9人"}
local places = {Bleaks="侵入者の基地",Ales="アレスウェル砦",Alessia="アレッシア砦",
	["Blue Road Keep"]="ブルーロード砦",["Fort Warden"]="ウォーデン砦"}
local details = {fd="正門",mine="鉱山",lm="製材所"}
local start = total
for place, name in pairs(places) do
	for resource, label in pairs(details) do
		for color, faction in pairs(alliances) do
			for n, count in pairs(counts) do
				local ja = "西から"..name.."の"..label.."に"..faction.."が"..count.."接近中"
				expect(n.." "..color.." inc "..place.." "..resource.." from the west", ja)
				expect("inc "..place.." "..resource.." "..n.." "..color.." from the west", ja)
			end
		end
	end
	expect("If you can't port to "..place..", regroup at Nikel instead. Otherwise meet at "..place.." farm.",
		name.."にテレポートできなければ、代わりにニケリ基地で再集合しましょう。そうでなければ"..name.."の農場で合流しましょう。")
end
-- Verify the semantics of omitted subjects, locations, counts and ranks
-- without interpolating Japanese values out of the generated grammar.
local estimates = {["a dozen"]="12人",["a few"]="数人",["half a dozen"]="6人",
	["maybe 18"]="18人ほど",["at least 20"]="20人以上",["about a dozen"]="約12人"}
for place, name in pairs(places) do
	for color, faction in pairs(alliances) do
		for spoken, number in pairs(estimates) do
			expect(spoken.." "..color.." inc "..place.." from the SE", "南東から"..name.."に"..faction.."が"..number.."接近中")
		end
	end
	for direction, compass in pairs({NE="北東",sw="南西",west="西",south="南"}) do
		local subject = name.."の"..compass.."の前線キャンプ"
		expect("fc "..direction.." of "..place.." still up?",subject.."はまだ使えますか？")
		expect("fc "..direction.." of "..place.." still up",subject.."はまだ使えます")
		expect("Is the camp "..direction.." of "..place.." still up or did it go down?",
			subject.."はまだ使えますか？もう使えなくなりましたか？")
	end
	for other, label in pairs(places) do
		if place ~= other then
			expect("I lost sight of the runner between "..place.." and "..other,
				name.."と"..label.."の間で星霜の書の運び手を見失いました")
		end
	end
end
local colors = {red="パクト",blue="カバナント",yellow="ドミニオン"}
for first, owner in pairs(colors) do
	for other, second in pairs(colors) do
		if first ~= other then
			for field, label in pairs({mine="鉱山",farm="農場",mill="製材所"}) do
				expect("The "..field.." is "..first.." again but the other two resources are still "..other,
					label.."は"..owner.."領に戻りましたが、ほかの資源拠点2か所はまだ"..second.."領です")
			end
		end
	end
end
for _, rank in ipairs({"1st","2nd","3rd","4th","10th","11th","12th","13th","21st","32nd","93rd",
	"101st","111th","112th","113th","122nd","543rd","1000th"}) do
	local n = rank:match("^%d+")
	expect("I'm still "..rank.." in q","まだ入場待ちの"..n.."番目です")
	expect("I'm #"..n.." in queue","入場待ちの"..n.."番目です")
	expect("Still "..n.." ahead of me in the queue","入場待ちでまだ前に"..n.."人います")
end
-- Change the meaning of just one piece of a report at a time. The
-- expected Japanese values are independent of the generated frame data.
for place, name in pairs(places) do
	for color, faction in pairs(alliances) do
		for _, count in ipairs({"9-17","9 to 17","between 9 and 17","9–17","9 - 17"}) do
			expect(count.." "..color.." inc "..place.." from the west",
				"西から"..name.."に"..faction.."が9〜17人接近中")
			expect("I'd say "..count.." "..color.." on their way to "..place,
				faction.."が9〜17人ほど"..name.."に向かっています")
		end
	end
	for direction, compass in pairs({nw="北西",south="南",NE="北東"}) do
		for _, verb in ipairs({"put another camp up","put up another camp","drop another camp"}) do
			expect("Can someone "..verb.." right "..direction.." of "..place.."?",
				name.."のすぐ"..compass.."に前線キャンプをもう1つ出してもらえますか？")
		end
	end
	for _, person in ipairs({{"him","he","彼"},{"her","she","彼女"},{"them","they","彼ら"}}) do
		for when, suffix in pairs({before="渡る前に",after="渡った後で",["right after"]="渡った直後に",["just before"]="渡る直前に"}) do
			local crossing = person[2].." crossed the bridge toward "..place
			local answer = person[3].."が"..name.."に向かって橋を"..suffix.."見失いました"
			expect("We lost "..person[1].." "..when.." "..crossing,answer)
			expect(when.." "..crossing..", we lost "..person[1],answer)
		end
	end
	for resource, label in pairs({farm="農場",mine="鉱山",mill="製材所"}) do
		local objective = name.."の"..label
		expect("We took the "..resource.." at "..place.." back but the other two are still theirs",
			objective.."は取り返しましたが、ほかの資源拠点2か所はまだ敵のものです")
		expect("They flipped "..place.." "..resource.." back. Other two still ours.",
			objective.."は敵に取り返されました。ほかの資源拠点2か所はまだ味方のものです。")
	end
end
for _, old in ipairs({"2nd","7th","11th","21st"}) do
	for _, new in ipairs({"32nd","43rd","54th","111th","#120"}) do
		expect("Was "..old.." in q and got kicked back to "..new,
			"入場待ちの"..old:match("%d+").."番目だったのに、切断されて"..new:match("%d+").."番目まで戻されました")
	end
end
-- Vary each side independently, including a downward count correction
-- and both directions of a queue change. Never consult generated slots.
for place, name in pairs(places) do
	for _, change in ipairs({{16,22}, {34,27}, {6,11}}) do
		local a, b = change[1], change[2]
		local correction = "Around "..a..", maybe closer to "..b..", "
		local revised = a.."人くらい、もしかすると"..b.."人近く"
		expect(correction.."riding to "..place, revised.."が馬で"..name.."に向かっています")
		for side, faction in pairs(alliances) do
			expect(correction..side.." at "..place..".", name.."に"..faction.."が"..revised.."います。")
		end
	end
	for dir, label in pairs({east="東",NW="北西",s="南",northeast="北東"}) do
		expect("One grp headed "..dir..", the others headed back to "..place,
			"1グループは"..label.."へ、ほかの人たちは"..name.."に戻りました")
		expect("No space for another fc here, try just "..dir.." of "..place.." pls",
			"ここは前線キャンプをもう1つ出す場所がないので、"..name.."のすぐ"..label.."で試してください")
		expect("One group went to "..place.." and the rest "..dir,
			"1グループは"..name.."へ、残りは"..label.."へ向かいました")
		expect("Most of them left but there are still a couple hiding "..dir.." of "..place,
			"ほとんどは立ち去りましたが、まだ2人ほど"..name.."の"..label.."に隠れています")
	end
	for resource, label in pairs({lm="製材所",farm="農場",mine="鉱山"}) do
		expect("Got 2/3 back, only need "..place.." "..resource.." now",
			"3か所のうち2か所は取り返しました。あとは"..name.."の"..label.."だけです")
	end
	for _, p in ipairs({{"he was","him","彼"},{"she was","her","彼女"},{"they were","them","彼ら"}}) do
		for verb, aspect in pairs({["about to cross"]="渡ろうとしていました",crossing="渡っていました"}) do
			expect("Last I saw "..p[2]..", "..p[1].." "..verb.." the bridge toward "..place..", then I lost "..p[2],
				"最後に見たとき、"..p[3].."は"..name.."に向かって橋を"..aspect.."が、その後見失いました")
		end
	end
end
for _, rank in ipairs({"4th","11th","23rd","52nd"}) do
	local n = rank:match("%d+")
	expect("After a dc I went from "..rank.." to #96",
		"切断されて、入場待ちの"..n.."番目から96番目まで戻されました")
	expect("I went from #73 to "..rank.." in q", "入場待ちの73番目から"..n.."番目に進みました")
	expect("Went from "..rank.." to #"..n.." after a crash",
		"ゲームが落ちましたが、入場待ちの順位は"..n.."番目のままです")
end
-- Contrast the same score with different neighboring evidence. Vary
-- number words, faction, destination and personal pronouns independently.
for place, name in pairs(places) do
	for word, label in pairs({farm="農場",mine="鉱山",mill="製材所"}) do
		local goal = name.."の"..label
		expect("Two down, one left. Meet at "..place.." "..word..".",
			"2か所は取りました。残りは1か所です。"..goal.."で集合しましょう。")
		expect("Two down, one left. Need a rez at "..place.." "..word..".",
			"2人倒れました。残りは1人です。"..goal.."で蘇生が必要です。")
		expect("We retook "..place.." "..word..". Two down, one left. Need a rez.",
			goal.."は取り返しました。2つ終わりました。残りは1つです。蘇生が必要です。")
		expect("Too close to "..place.." "..word..", could you move back a little more?",
			goal.."に近すぎます。もう少し後ろに下がってもらえますか？")
	end
	for side, faction in pairs(alliances) do
		for spoken, n in pairs({eight=8,["thirty-two"]=32,["twenty seven"]=27}) do
			expect("Looked like "..spoken.." "..side.." at first, closer to thirteen now, all riding to "..place,
				"最初は"..faction.."が"..n.."人くらいに見えましたが、今は13人近くいます。全員馬で"..name.."に向かっています")
			expect(spoken.." "..side.." riding toward "..place,
				faction.."が"..n.."人、馬で"..name.."に向かっています")
		end
	end
	for _, p in ipairs({{"he was","him","彼"},{"she was","her","彼女"},{"they were","them","彼ら"}}) do
		local where = "Last I saw, "..p[1].." heading toward "..place.."."
		local report = "最後に見たとき、"..p[3].."は"..name.."に向かっていました。"
		expect(where.." We lost "..p[2]..".",report.."その後、"..p[3].."を見失いました。")
		expect("We lost "..p[2]..". "..where,p[3].."を見失いました。"..report)
	end
end
for _, a in ipairs({5,17,35,87}) do
	for _, b in ipairs({7,17,46,102}) do
		local now = "今は"..b..(b > a and "番目まで戻されました" or "番目です")
		expect("Got booted at #"..a.." and now I'm back at #"..b,"入場待ちの"..a.."番目で落とされて、"..now)
		expect("I crashed at #"..a..". Now back to #"..b,"入場待ちの"..a.."番目でゲームが落ちました。"..now)
	end
end
-- Vary the unit of a count independently from its value. Cover
-- both compact and expanded spellings without consulting the model.
for place, name in pairs(places) do
	for word, value in pairs({three="3", seven="7", ["11"]="11"}) do
		for side, faction in pairs(alliances) do
			expect(word.." grps of "..side.." moving toward "..place, faction.."の"..value.."グループが"..name.."へ移動中です")
			expect("group of "..word.." "..side.." moving toward "..place, faction.."の"..value.."人組が"..name.."へ移動中です")
			expect(place.." mine "..word.." "..side, name.."の鉱山に"..faction.."が"..value.."人います")
			expect("any1 know how many "..side.." are at "..place.."?",
				name.."に"..faction.."が何人いるか分かる人いますか？")
			expect("I thought it was just "..word.." turns out there are at least a dozen "..side.." at "..place,
				value.."人かと思ったら、"..name.."に"..faction.."が少なくとも12人います")
		end
	end
	for point, label in pairs({east="東", w="西", sw="南西"}) do
		expect("at "..place.." a dozen ad riding "..point, name.."からドミニオンが12人、"..label.."へ馬で向かっています")
		expect("a dozen reds riding "..point.." from "..place, "パクトが12人"..name.."から"..label.."へ馬で向かっています")
	end
end
for _, person in ipairs({{"him","he","彼"},{"her","she","彼女"},{"them","they","彼ら"}}) do
	for when, phrase in pairs({["as soon as"]="曲がった途端に",["right before"]="曲がる直前に",["just after"]="曲がった直後に"}) do
		local action = person[2].." went around the corner"
		local loss = "we lost sight of "..person[1]
		local output = person[3].."が角を"..phrase.."見失いました"
		expect(loss.." "..when.." "..action,output)
		expect(when.." "..action..", "..loss,output)
	end
end
for time, span in pairs({["42 secs"]="42秒", ["1h 8m"]="1時間8分", ["half an hour"]="30分", fifteen="15分"}) do
	expect("Gimme "..time.." then I can fill in til the tank gets back",
		span.."待ってください。その後はタンクが戻るまで穴埋めできます")
	expect("Still 7th in q can u hold my spot for "..time.."?",
		"まだ入場待ちの7番目です。"..span.."間、私の枠を取っておいてもらえますか？")
end
print("recombinations",total-start)
-- Keep original references for review. The variants below omit an
-- awkward qualifier or preserve the punctuation of the English input.
expect("I only saw a couple ride off, the rest might still be inside Ash.",
	"馬で立ち去るのを見たのは2人ほどです。残りはまだアッシュ砦の中にいるかもしれません。")
expect("I lost him before I could see which way he went.","どちらに行ったか分かる前に彼を見失いました。")
expect("We lost them before we could tell where they went.","どこに行ったか分かる前に彼らを見失いました。")
expect("Lost track of him before I could tell which direction he headed","どちらに向かったか分かる前に彼を見失いました")
expect("I lost sight of them before I could see where they were heading.","どこに向かっていたか分かる前に彼らを見失いました。")
expect("Twenty one down, three left.", "21件終わりました。残りは3件です。")
expect("Two down, one left. Meet at the farm?", "2つ終わりました。残りは1つです。農場で合流しましょう？")
expect("Two down, one left. I'm still 8th in q. Meet at the mine.",
	"2つ終わりました。残りは1つです。まだ入場待ちの8番目です。鉱山で合流しましょう。")
for _, en in ipairs({"I lost her. Last I saw, he was crossing the river.",
	"Last I saw, she was crossing the river. I lost him.", "She crossed the bridge? We lost her."}) do
	assert(not addon:TranslateLine(en):find("見失",1,true),en)
end
-- Four deliberate reductions of repeated words in the development references.
expect("If you need a healer I can heal but gotta go in 20", "ヒーラーが必要なら私が担当できますが、あと20分で抜けないといけません")
expect("I can tank if you're short a tank but I have to go in 12 mins","タンクが足りないなら私が担当できますが、あと12分で抜けないといけません")
expect("If you need another dps I can dps but have to leave in 25m.","DPSがもう1人必要なら私が担当できますが、あと25分で抜けないといけません。")
expect("I can cover until you find a replacement but gotta log in 10","代わりの人が見つかるまで私が入れますが、あと10分でログアウトしないといけません")
expect("Was 42nd in queue and got kicked back to 1st.","入場待ちの42番目でしたが、切断されて今は1番目です。")
expect("@Tess.1, FC SW of Ash still up?", "@Tess.1、アッシュ砦の南西の前線キャンプはまだ使えますか？")
-- One exact-reference miss in cycle J uses the existing equivalent price label.
local offer = addon:TranslateLine("Can you do 1.25m for all if I pick them up in 15 minutes?")
assert(offer == "15分後に取りに行くなら、全部まとめて1,250,000ゴールドにしてもらえますか？"
	or offer == "15分後に取りに行くなら、全部で1,250,000ゴールドにしてもらえますか？")
expect("@Mira-7, any eyes on Blue Road Keep?", "@Mira-7、ブルーロード砦の様子が分かる人いますか？")
expect("hold roe until help arrives then push chal", "援軍が来るまでローベック砦を防衛して、それからチャルマン砦を攻めましょう")
for _, text in ipairs({"inc ash 30-12 ep from east","fd 150% inner 30%","ep inc chal from",
	"I'm 11st in queue", "2th in q", "Still 113rd in queue", "I'm 0th in q", "I'm #0 in queue",
	"Lost the scroll at Ash", "We lost sight of the runner between Ash and Atlantis",
	"I lost sight of my friend near the bank", "My shirt is blue again but the other two are still red",
	"11 to 6 reds inc nikel", "inc 15 to 15 blues at ash", "between 7 and 3 reds heading to Bruma",
	"the other two are still theirs", "We lost him just after she crossed the bridge toward Ash",
	"We didn't lose him after he crossed the bridge", "Was 23rd in q and got kicked back to 45st",
	"Can somebody put up another camp near Atlantis?", "I can tank but I have to leave in 250k",
	"I can tank but I have to leave in 600", "I can tank but I have to leave in 1h 72m",
	"If we don't need a tank I can heal but I gotta leave in 30",
	"About 20, maybe closer to 30k, riding toward Glade", "18, maybe closer to 30, riding to Atlantis",
	"About 20, maybe closer to 30, riding toward Ash, unknownword", "One group went W, the rest went back to Atlantis",
	"Most of them didn't leave but a couple are still hiding by the tower",
	"We have two of the three back", "We got two of the three back, just need the recipe now",
	"Got 2/3 back, just need the mine and the farm", "Got 1/3 back, just need the mill",
	"Got 1/3 back, just need the mill and the mill", "Got 4/3 back, just need the mill",
	"No room for a camp here, try a bit further back unless they leave", "No room for a dog here",
	"Last I saw him, she was crossing the river", "She was crossing the bridge then we lost him",
	"Last I saw, she wasn't about to cross the bridge, then I lost her",
	"Went from 3rd to 62th after a dc", "Went from 1st to 22nd", "I went from 9th to 4th after a race",
	"I'd tank for you but I don't have to pick up my kids in 18", "I gotta pick up my kids in 20k",
	"I'd help but I gotta pick up my kids in 400", "I would tank but I have to pick them up in 30",
	"Got kicked at first", "Got kicked at 4, now 45", "DC'd at #0 and now I'm #11",
	"Got booted at 23th, now I'm #91", "Got booted at #8 and now I'm back at 33th",
	"Only saw two leave, the rest might still be in Atlantis", "Only saw 20k leave",
	"Looked like 10 at first, more like 20 now, all riding to Atlantis",
	"I lost him before I could tell which way she went", "I didn't lose him before I could see where he went",
	"Can't stay long, school run in 50k", "School run in ten gold", "I have to leave in twenty thirty",
	"inc 3+ ep ash https://example.com", "inc 12 reds at unknownplace from the west",
	"Got both the mine and the mine", "Got both the farm and the mill, just the farm to go",
	"We took the mill and the mine, just need the farm and the mine",
	"We lost him as soon as she rounded the corner", "We never lost her when she turned the corner",
	"Was almost in, got kicked out of my group", "I only saw 4 on foot leave the rest are at Atlantis",
	"Turned the corner and I lost my wallet", "We have a group of 5 blue shirts",
	"Just spotted 12k reds near ash", "3 groups of 8 ep at ash", "Blue Road Keep 15k ad",
	"I see 7 ad moving toward Atlantis", "Two grps of blues are not moving to Roe",
	"8 blues outside Ash unless I am wrong", "We didn't take the mine and the mill back",
	"Any1 know how many blues are at @Ava?", "Can u save me a spot for 50k?",
	"Give me 250k then I can cover", "Give me 250 then I can help", "Gimme 5 gold then I can stay",
	"School run in 2k then I'll be back in 20", "Give me 2 then I can't help",
	"Can you hold my spot for 1h 78m?", "Gimme 5 then I can stay until the moon falls"}) do
	assert(not T.GroupChat.ReadEnglish(text),text)
end
expect("@Ava.2, most left but 5 are still hiding by the mine.", "@Ava.2、ほとんどは立ち去りましたが、まだ5人が鉱山のそばに隠れています。")
T.SetUserEntries({ash="n:カスタム訳"})
assert(T.Translate("One group went north, the rest went back to Ash") ~= "1グループは北へ、残りはアッシュ砦に戻りました")
assert(T.Translate("any eyes on ash?") ~= "アッシュ砦の様子が分かる人いますか？")
assert(T.Translate("Two down, one left. Meet at Ash mine.") ~= "2か所は取りました。残りは1か所です。アッシュ砦の鉱山で集合しましょう。")
T.SetUserEntries({bridge="n:ユーザーの橋"})
assert(T.Translate("Can anyone put another camp up just east of the bridge?") ~= "橋のすぐ東に前線キャンプをもう1つ出してもらえますか？")
T.SetUserEntries({})
assert(T.Translate("warden") == "ウォーデン砦")
assert(T.Translate("it is mine") == "それは私のものです")
T.SetCyrodiilPriority(false)
for _, text in ipairs({"At the bridge 6 ep heading to sej", "Got both the farm and the mill",
	"Just spotted 9 DC outside Roe", "Any1 know how many reds are at Ash?",
	"I thought it was 7 turns out there are at least 19 blues at Chal", "Lost her right after she turned the corner",
	"Was almost in, got kicked to the back of the q again", "Two down, one left", "Got booted at #6 and now I'm back at #79",
	"Only saw five leave, the rest might still be in the tower",
	"One group went north, the rest went back to the mine",
	"Got 2/3 back, just need the farm", "I went from 7th to 53rd after a dc",
	"About 17, maybe closer to 25, riding toward Ash", "No room for a camp here, try a bit further back",
	"Last I saw, she was about to cross the bridge, then I lost her", "We flipped the mine back", "I'd say 10 to 20 reds heading to Ash",
	"Can anyone drop another camp just north of the bridge?", "I lost him before he crossed the bridge",
	"Was 2nd in q and got kicked back to 44th", "any eyes on ash?", "FC near Ash still up?", "The mine is blue again",
	"Still 17th in q", "I lost sight of the runner between Nikel and Ash.", "inc a dozen reds at bleaks"}) do
	assert(not T.GroupChat.ReadEnglish(text),text)
end
expect("Can't stay long, school run in ten.", "長くはいられません。あと10分で学校に送り迎えに行きます。")
expect("Can't stay long school pickup in twenty-nine minutes", "長くはいられません。あと29分で学校に迎えに行きます")
expect("I have to head to work in one hour.", "あと1時間で仕事に行かないといけません。")
expect("I am riding my horse.", "馬に乗っています。")
expect("I have to get rid of it", "それを取り除かなければなりません")
assert(select(3,T.Lookup("riding")) == "ride" and select(3,T.Lookup("ridding")) == "rid")
for duration, rendered in pairs({["18"]="18分",["2h 18m"]="2時間18分",["75 secs"]="75秒",["1 hr"]="1時間"}) do
	for role, title in pairs({heal="ヒーラー",tank="タンク",dps="DPS"}) do
		expect("I'd "..role.." for you but I gotta pick my son up in "..duration,
			title.."をやりたいのですが、あと"..rendered.."で息子を迎えに行かないといけません")
	end
	expect("If u need a replacement I can tank but I gotta leave in "..duration,
		"代わりの人が必要ならタンクを出せますが、あと"..rendered.."で抜けないといけません")
end
expect("Can I get an invite when a spot opens up?", "空きができたら招待してもらえますか？")
expect("I'd love to help if you still need me, but my group is waiting on me.",
	"まだ私が必要なら手伝いたいのですが、グループのみんなが私を待っています。")
expect("Can you do 265k for both if I pick them up in 20 mins?",
	"20分後に取りに行くなら、両方合わせて265,000ゴールドにしてもらえますか？")
assert(T.Translate("warden") == "ワーデン")
assert(T.Translate("it is mine") == "それは私のものです")

-- Exercise the real event path, including time, topic and channel boundaries.
local now = 0
GetFrameTimeSeconds = function() return now end
local function chat(line, expectedJA)
	ClearChat()
	Speak(CHAT_CATEGORY_ZONE,"@Example",line)
	assert(ChatWindow[2] == addon:FormatTranslation(expectedJA),line.." => "..tostring(ChatWindow[2]))
end
InCyrodiil = true
Fire(EVENT_PLAYER_ACTIVATED)
chat("Two down, one to go. Meet at the lumber mill.","2か所は取りました。残りは1か所です。製材所で集合しましょう。")
chat("Two down, one to go.","2つ終わりました。残りは1つです。")
chat("We flipped the mine back","鉱山は取り返しました")
chat("Went from #12 to #64 after a dc","切断されて、入場待ちの12番目から64番目まで戻されました")
chat("how many?","何人待ちですか？")
chat("Got 2/3 back, just need the farm", "3か所のうち2か所は取り返しました。あとは農場だけです")
assert(not T.GroupChat.ReadEnglish("the other two are still theirs"))
chat("ep inc from ash keep","アッシュ砦からパクトが接近中")
chat("how many?","敵は何人ですか？")
chat("I'm still 72nd in q","まだ入場待ちの72番目です")
chat("how many?","何人待ちですか？")
chat("GH queue is 42","グレイホストは42人待ちです")
chat("how many?","何人待ちですか？")
for _, pair in ipairs({
	{"FC up east of sej","Still up?","前線キャンプはまだ使えますか？"},
	{"Who has our scroll?","which way?","星霜の書はどちらに向かっていますか？"},
	{"no port to ash atm","back up?","テレポートは復旧しましたか？"},
	{"I'll be right back","how many?","いくつですか？"},
}) do
	Speak(CHAT_CATEGORY_ZONE,"@Example",pair[1])
	chat(pair[2],pair[3])
end
chat("ep inc from ash keep","アッシュ砦からパクトが接近中")
addon:SyncLiveContext(CHAT_CATEGORY_PARTY)
assert(not T.Context.EnglishReply("how many?"))
addon:SyncLiveContext(CHAT_CATEGORY_WHISPER_INCOMING)
T.RecordChatContext(nil, "ep inc from ash keep", "アッシュ砦からパクトが接近中")
assert(not T.Context.EnglishReply("how many?"))
addon:SyncLiveContext(CHAT_CATEGORY_ZONE)
assert(T.Context.EnglishReply("how many?") == "敵は何人ですか？")
now = 61
assert(not T.Context.EnglishReply("how many?"))
InCyrodiil, InImperialCity = false, true
Fire(EVENT_PLAYER_ACTIVATED)
chat("ep inc from ash keep","アッシュ砦からパクトが接近中")
InImperialCity = false
Fire(EVENT_PLAYER_ACTIVATED)
assert(not T.cyrodiilPriority)
assert(addon.stats.errors == 0)
print("Cyrodiil: OK")
