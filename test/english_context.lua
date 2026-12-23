-- Standalone regression suite and streaming entry point for tools/test_english.py
ADDON_DIR = "."
dofile("test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X
if arg[1] == "--review" then
	local count = 0
	for line in io.lines("test/data/english_review.tsv") do
		if line:sub(1,1) ~= "#" then
			local cycle, category, en, reference = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t(.+)$")
			assert(reference, line)
			if not arg[2] or arg[2] == cycle then
				local got, stats = T.Translate(en)
				print(cycle, category, en, reference, got, stats.unknown)
				count = count + 1
			end
		end
	end
	assert(count > 0, "unknown review cycle")
	return
end

if arg[1] == "--pairs" then
	local counts, failures = {}, 0
	for line in io.lines() do
		local category, en, ja = line:match("^([^\t]+)\t([^\t]+)\t(.+)$")
		assert(ja, line)
		local got, reason, stats
		if category == "dialog" then
			local prompt, reply = en:match("^(.-) > (.+)$")
			T.SetContext({channel="zone"})
			local first = assert(addon:TranslateLine(prompt))
			T.RecordChatContext(nil, prompt, first)
			got, reason, stats = addon:TranslateLine(reply)
			if got then got = first .. " > " .. got end
			T.ResetContext()
		else
			got, reason, stats = addon:TranslateLine(en)
		end
		local c = counts[category] or {pass=0, total=0}
		counts[category] = c
		c.total = c.total + 1
		if got == ja and stats.unknown == 0 then
			c.pass = c.pass + 1
		else
			failures = failures + 1
			if c.total - c.pass <= 6 then print("MISS", category, en, ja, got or reason) end
		end
	end
	for k, c in pairs(counts) do print(k, c.pass .. "/" .. c.total) end
	if failures > 0 then error(failures .. " translations differ") end
	return
end

local now = 0
GetFrameTimeSeconds = function() return now end
local function context(en, channel)
	channel = channel or "party"
	T.SetContext({channel=channel})
	T.RecordChatContext(channel, en, T.Translate(en))
end
local function check(en, ja)
	local got = addon:TranslateLine(en)
	assert(got == ja, en .. " -> " .. tostring(got))
end
context("WTB 5 kuta 3k ea pst", "zone")
check("hm?", "いくらですか？")
context("LF2M 1T1H vSS", "party")
check("hm?", "ハードモードですか？")
T.SetContext({channel="zone"})
check("hm?", "いくらですか？")
context("anyone need the ring?")
check("me", "私が欲しいです")
context("anyone need the quest?")
check("me", "クエストが必要です")
assert(T.Translate("me?", "ui") ~= "クエストが必要です")
assert(T.Translate("me?") ~= "クエストが必要です")
context("who can tank?")
check("I can", "私がタンクを出せます")
context("can someone heal?")
check("i can", "私がヒーラーを出せます")
context("can someone rez the tank?")
check("on it", "今蘇生しています")
context("everyone ready?")
check("not yet", "まだ準備できていません")
now = 61
assert(T.Translate("not yet") ~= "まだ準備できていません")
context("anyone need the ring?")
context("how was your day?")
assert(T.Translate("me") ~= "私が欲しいです")
context("anyone need the ring?", "whisper")
assert(T.Translate("me") ~= "私が欲しいです")

-- Actual client formatter and callback path, including guild isolation.
T.ResetContext()
addon.sv = { enabled=true, translateZone=true, translateOthers=true, translateOwn=true, minKnownPercent=0 }
addon:InstallListener()
for _, replace in ipairs({true, false}) do
	assert(addon:SetTranslationOnly(replace, true))
	ClearChat()
	Speak(CHAT_CATEGORY_PARTY, "@Other", "anyone need the ring?")
	Speak(CHAT_CATEGORY_GUILD_1, "@Another", "anyone need the quest?")
	Speak(CHAT_CATEGORY_PARTY, "@Third", "me")
	assert(ChatWindow[#ChatWindow]:find("私が欲しいです",1,true), table.concat(ChatWindow,"/"))
	Speak(CHAT_CATEGORY_GUILD_1, "@Fourth", "me")
	assert(ChatWindow[#ChatWindow]:find("クエストが必要です",1,true))
end
T.ResetContext()
check("need 1 dd last boss only no rush","ラスボスのみ、DPS1人募集、急ぎません")
check("healer dc brb 2m dont pull","ヒーラーが回線落ち。2分で戻るので、戦闘を始めないでください")
check("If you're still short a healer, I can switch after this run. Don't pull until I'm back.",
	"まだヒーラーが足りなければ、この周回が終わったら代われます。私が戻るまで戦闘を始めないでください。")
check("Could you give me a hand with this quest when you're free?", "手が空いたら、このクエストを手伝ってもらえますか？")
check("2 spots left need heals n dd then gtg", "空きはあと2枠。ヒーラーとDPSが揃えば出発できます")
assert(T.Translate("gtg") ~= "出発できます")
check("any1 got room 4 a low cp dd", "CPが低いDPSでも入れる枠はありますか")
check("By the time I got through the door you guys had already killed the last boss, so I didn't get any loot.",
	"私が扉を通ったときにはみんなはすでにラスボスを倒していたので、戦利品はもらえませんでした。")
local base = T.Translate("When you're free, could you wait for the healer?")
assert(T.Translate("When you're free, could you wait for the healer unless she leaves?") ~= base)
assert(T.Translate("When you're free, could you wait for the healer?", "ui") ~= base)
assert(T.SetUserEntries({["healer"]="n:回復係"}))
assert(T.Translate("When you're free, could you wait for the healer?"):find("回復係",1,true))
assert(T.SetUserEntries({}))
print("English context: PASS")
