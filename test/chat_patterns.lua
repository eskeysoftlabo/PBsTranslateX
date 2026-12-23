-- English teacher replay, novel combinations and preservation checks.
-- "report" allows comparing the same fixtures with an older checkout.
ADDON_DIR = "."
dofile("test/harness.lua")
local T = PBsTranslateX
local report = arg[1] == "report"
local counts, failures, seen = {}, 0, {}
local function check(group, source, target)
	local key = T.Lower(source)
	if seen[key] then
		assert(seen[key] == target, source)
		return
	end
	seen[key] = target
	local got, stats = T.Translate(source)
	local c = counts[group] or { total = 0, match = 0 }
	counts[group] = c
	c.total = c.total + 1
	if got == target and stats.unknown == 0 and stats.known > 0 then
		if not report then assert(PBS_TRANSLATE_X:TranslateLine(source) == target, source) end
		c.match = c.match + 1
	else
		failures = failures + 1
		if not report and failures <= 8 then print(source, got, target, stats.unknown) end
	end
end
for row in io.lines("test/data/chat_teacher.tsv") do
	if row:sub(1, 1) ~= "#" and row ~= "" then
		local en, ja = row:gsub("%[[a-z]+:([^%]]+)%]", "%1"):match("^(.-)\t(.+)$")
		check("teacher", en, ja)
	end
end
-- Expected results below are independent of the generated Lua tables.
local actions = {
	{"pull","戦闘を始め"}, {"start","始め"}, {"attack the boss","ボスを攻撃し"},
	{"go in","中に入ら"}, {"open the door","扉を開け"}, {"use your ult","アルティメットを使わ"},
}
local events = {
	{"I say go","私が合図する"}, {"everyone is here","全員が揃う"}, {"the healer is back","ヒーラーが戻る"},
	{"the tank gets here","タンクが到着する"}, {"I'm back","私が戻る"}, {"it's safe","安全になる"},
}
local offers = {
	{"I can help after work.", "仕事が終わったら手伝えます。"},
	{"I can heal after this dungeon.", "このダンジョンが終わったらヒーラーを出せます。"},
	{"I can tank after this run.", "この周回が終わったらタンクを出せます。"},
	{"I can join after this trial.", "この試練が終わったら参加できます。"},
}
local instructions = {
	{"If you need the quest, speak up.", "クエストが必要なら、声をかけてください。"},
	{"When the adds spawn, stack on me and save your ults.", "雑魚が湧いたら、私のところに集まってください。アルティメットを温存してください。"},
	{"If you're new here, stay with the group and wait for the tank.", "ここが初めてなら、グループから離れないでください。タンクを待ってください。"},
}
for _, a in ipairs(actions) do
	for _, e in ipairs(events) do
		local en = "Please don't " .. a[1] .. " until " .. e[1] .. "."
		local ja = e[2] .. "まで" .. a[2] .. "ないでください。"
		for _, offer in ipairs(offers) do
			for _, guidance in ipairs(instructions) do
				local text = offer[1] .. " " .. guidance[1] .. " " .. en .. " I'll let you know as soon as I'm online."
				check("long", text, offer[2] .. guidance[2] .. ja .. "ログインし次第お知らせします。")
			end
		end
	end
end
for _, id in ipairs({"vSS","vDSR","vMoL","vCR+3","vKA","nCR+0","vRG"}) do
	for _, spec in ipairs({{"1T1H",2,"タンク1人とヒーラー1人"}, {"1h2dd",3,"ヒーラー1人とDPS2人"}, {"1t 3dd",4,"タンク1人とDPS3人"}}) do
		for _, note in ipairs({{"pst","ささやいてください"},{"KWTD","ギミック理解者限定"},{"no mic pst","マイクなし、ささやいてください"}}) do
			local ja = id .. "であと" .. spec[2] .. "人募集、" .. spec[3] .. "、" .. note[2]
			check("short", "LF" .. spec[2] .. "M " .. spec[1] .. " " .. id .. " " .. note[1], ja)
			check("short", "lf" .. spec[2] .. "m " .. id .. " " .. spec[1] .. " " .. note[1], ja)
		end
	end
end
for _, item in ipairs({{"dreugh wax","ドレウグのワックス"},{"kuta","クタ"},{"tempering alloy","鍛造用合金"},{"chromium plating","クロムめっき"}}) do
	for _, count in ipairs({"7","23","58","132","400"}) do
		for _, price in ipairs({"2.5", "14", "3.75","25"}) do
			local stem = count .. " " .. item[1] .. " " .. price .. "k ea "
			local ja = item[2] .. "を" .. count .. "個、1個" .. price .. "kで"
			check("trade", "WTB " .. stem .. "pst", ja .. "買います。ささやいてください")
			check("trade", "WTS " .. stem .. "cod", ja .. "代金引換で売ります")
		end
	end
end
for _, task in ipairs({{"sticking around","残ってくれて"},{"helping out","手伝ってくれて"},{"covering for me","代わってくれて"}}) do
	for _, when in ipairs({{"I was offline","私がオフラインの間"},{"I was away","私が離席している間"},{"I was doing the quest","私がクエストを進めている間"}}) do
		for _, reply in ipairs({{"No worries","気にしないで"},{"No problem","問題ないよ"},{"It's all good","大丈夫だよ"}}) do
			check("social", reply[1] .. ", there's no rush. Thanks for " .. task[1] .. " while " .. when[1] .. "!",
				reply[2] .. "、急いでないからね。" .. when[2] .. "、" .. task[2] .. "ありがとう！")
		end
	end
end
check("names","@Pink.B_27 can u share the quest?", "@Pink.B_27、クエストを共有してもらえますか？")
check("names","@Test-02, can you pass me lead?", "@Test-02、私にリーダーを渡してもらえますか？")
for _, group in ipairs({"teacher","long","short","trade","social","names"}) do
	local c = counts[group]
	print(group, c.match .. "/" .. c.total)
end
if report then return end
assert(failures == 0, failures)
-- Recruit for the open spot, not for the role that is already filled.
assert(T.Translate("lf 1 more for daily rnd got tank") == "デイリーのランダムノーマルダンジョンであと1人募集。タンクはいます")
assert(T.Translate("tank dc mid pull need rez asap") == "戦闘中にタンクが回線落ち。至急蘇生お願いします")
assert(T.Translate("If the shield is still up when the adds spawn, ignore the boss and kill them first.")
	== "雑魚が湧いたときにまだシールドが残っていたら、ボスは無視してください。先に雑魚を倒してください。")
assert(T.Translate("LF2M nSS 1t1h pst") == "ノーマルのサンスパイアであと2人募集、タンク1人とヒーラー1人、ささやいてください")
assert(T.Translate("lfm 1t+1h vss") == "vSSでタンク1人とヒーラー1人募集")
assert(T.Translate("If you still need a healer, I can switch.") == "まだヒーラーが必要なら、代われます。")
assert(T.Translate("Until I'm back, please don't go in.") == "私が戻るまで中に入らないでください。")
assert(T.Translate("pls dont use your ult til the tank is back") == "タンクが戻るまでアルティメットを使わないでください")
assert(T.Translate("If we wipe, don't run ahead. I'll be right back.") == "全滅したら、先に行かないでください。すぐ戻ります。")
-- Explicit negation and unparsed tails must not produce the positive template.
local positive = T.Translate("I can help after work")
assert(T.Translate("I can't help after work") ~= positive)
assert(T.Translate("I can help after work unless I get called in") ~= positive)
assert(T.Translate("I can help after work. Please bring Zorvax."):find("Zorvax", 1, true))
local link = "|H1:item:334|h[Map]|h"
assert(T.Translate("WTB " .. link .. " pst"):find(link, 1, true))
assert(T.Translate("1h and shield"):find("片手", 1, true))
assert(T.Translate("brb 1h") == "1時間で戻ります")
local _, limited = T.Translate(string.rep("tank ", 257))
assert(limited.limited == "tokens")
assert(T.SetUserEntries({["healer"]="n:回復担当"}))
assert(T.Translate("healer lf grp vSS"):find("回復担当", 1, true))
assert(T.SetUserEntries({}))
assert(T.TranslateJaToEn("一緒にダンジョンに行ってくれる人募集") == "Anyone want to run a dungeon with me?")
print("Group chat and preservation: PASS")
