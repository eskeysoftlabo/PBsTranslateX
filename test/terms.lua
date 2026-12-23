-- Replay the same references under another add-on with --review /path/to/previous.
local review = arg[1] == "--review"
ADDON_DIR = review and arg[2] or "."
dofile("test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X

local scores, seen = {}, {}
for row in io.lines("test/data/terms_review.tsv") do
	if row ~= "" and row:sub(1,1) ~= "#" then
		local cycle, topic, en, ja = row:match("^([a-z]+)\t([a-z]+)\t([^\t]+)\t([^\t]+)$")
		assert(ja and not seen[en], row)
		seen[en] = true
		local out, reason, stats = addon:TranslateLine(en)
		local count = scores[cycle] or {0,0}
		scores[cycle] = count
		count[2] = count[2]+1
		if out == ja and stats.unknown == 0 then count[1] = count[1]+1
		elseif review then print(cycle, topic, en, out or reason, ja) end
	end
end
for _, key in ipairs({"a","b","c","d","e","audit"}) do
	local count = scores[key]
	if count then print(key, count[1] .. "/" .. count[2]) end
end
if review then return end
assert(scores.a[1] >= 14 and scores.b[1] >= 14 and scores.c[1] >= 17 and scores.d[1] >= 15)
assert(scores.e[1] >= 23 and scores.audit[1] >= 19 and scores.audit[2] == 24)

local total = 0
local function expect(en, ja)
	local out, reason, stats = addon:TranslateLine(en)
	assert(out == ja and stats.known > 0 and stats.unknown == 0,
		en .. "\ngot " .. tostring(out or reason) .. "\nwant " .. ja)
	total = total + 1
end

-- Cross new prices with unseen combinations of offer, quantity, payer and order.
local requests = {
	{"Would u accept", "で譲ってもらえますか"}, {"could you do", "にしてもらえますか"},
	{"how about", "でどうですか"}, {"any chance you'd take", "で譲ってもらえませんか"},
}
local amounts = {{"2.007k","2,007"}, {"2.000001M","2,000,001"}, {"24,519 gold","24,519"},
	{"80,495g","80,495"}, {"32K","32,000"}, {"0.001k","1"}}
local conditions = {
	{"I cover the fee","手数料をこちらが負担する"}, {"you cover the fee","手数料をそちらが負担する"},
	{"I buy at least 7 stacks","7スタック以上買う"}, {"we trade in person","直接取引する"},
}
for _, price in ipairs(amounts) do
	for _, req in ipairs(requests) do
		for _, unit in ipairs({{" for both","両方合わせて"}, {"/ea","1個"}, {" per stack","1スタック"}}) do
			local request = req[1] .. " " .. price[1] .. unit[1]
			local value = unit[2] .. price[2] .. "ゴールド" .. req[2] .. "？"
			for _, condition in ipairs(conditions) do
				local suffix = condition[2] .. "なら、" .. value
				expect(request .. " if " .. condition[1] .. "?", suffix)
				expect("If " .. condition[1] .. ", then " .. request .. "?", suffix)
				expect(request .. ", but only if " .. condition[1] .. "?", condition[2] .. "場合に限り、" .. value)
			end
		end
	end
	expect("I won't go below " .. price[1] .. ".", price[2] .. "ゴールドより安くは売れません。")
	expect("I can't pay more than " .. price[1] .. ".", price[2] .. "ゴールドより多くは払えません。")
end

for _, action in ipairs({{"start","始め"}, {"pull","戦闘を始め"}, {"go in","中に入ら"}}) do
	for _, who in ipairs({{"the healer","ヒーラー"}, {"the tank","タンク"}}) do
		local command = "don't " .. action[1] .. " until everyone is inside and " .. who[1] .. " is back"
		local result = "全滅しても、全員が中に入って" .. who[2] .. "が戻るまで" .. action[2] .. "ないでください。"
		expect("Even if we wipe, " .. command .. ".", result)
		expect(command .. ", even if we wipe.", result)
	end
end

expect("If I buy 8 stacks or more, can you give me a 12.25% discount?", "8スタック以上買うなら、12.25%値引きしてもらえますか？")
expect("If you can do 91k, I'll take it.", "91,000ゴールドにしてもらえるなら、買います。")
expect("If nobody else needs the ring, I'll take it.", "ほかにその指輪が必要な人がいなければ、もらいます。")
expect("I can drop it from 1.08m to 979k if you take both.", "両方引き取るなら、1,080,000ゴールドから979,000ゴールドに値下げできます。")
expect("I'll pay 4k per item, but no more than 48k total.", "1個4,000ゴールド払いますが、合計で48,000ゴールドまでです。")
expect("If you can wait, I'll hold it for you until tomorrow morning.", "待ってもらえるなら、明日の朝まで取り置きします。")
expect("If I buy 8 stacks of kuta, could you take 50k/stack?", "クタを8スタック買うなら、1スタック50,000ゴールドで譲ってもらえますか？")
expect("Can't afford 2.7m, would 2.35 work if I pay upfront?", "2,700,000ゴールドは出せません。先払いなら、2.35でどうですか？")
expect("Would you take .5m for both?", "両方合わせて500,000ゴールドで譲ってもらえますか？")
expect("I can pay .9k each.", "1個900ゴールド払えます。")
expect("Can you take .5% off?", "0.5%値引きしてもらえますか？")
expect("If you can do 5k each and cover the fee, I'll buy both.", "1個5,000ゴールドにしてもらえて手数料をそちらが負担するなら、両方買います。")
expect("If you can drop it to 45k I'll take it.", "45,000ゴールドまで下げてもらえるなら、買います。")
expect("Only start if everyone has the quest.", "全員がクエストを受けている場合だけ、始めてください。")
local link = "|c11AA22|H1:item:555|h[指輪]|h|r"
expect("Could u sell " .. link .. " for 1.1m?", link .. "を1,100,000ゴールドで譲ってもらえますか？")
assert(not addon:TranslateLine("ありがとう Would you trade " .. link .. " for 10k?"))

-- The specialized reader must decline malformed numbers, partial clauses,
-- ambiguous durations, excess links and unknown qualifications.
for _, bad in ipairs({
	"Would you take 12..5k each?", "Would you take 7,55k?", "Will you take 0k?", "Can you do 0.0001k?",
	"Can you do -8k?", "Can you take 101% off?", "Would you take 0% off?",
	"Would you take 9k if I buy both except on Fridays?", "I can do 2m", "I only have 5m",
	"Would you trade " .. link .. " for 1k " .. link, "Would you take 2k @Someone?",
	"Only start if everyone is ready and the tank is not ready.",
	"Would you take 8k for both unless I buy one cheaper elsewhere?",
	"Can you do 9k if I buy half a stack and pay in crowns?",
	"Can you do 5k for both? https://example.com", "If I buy 2 stacks of MysteryStuff, can you do 2k?",
}) do assert(not T.GroupChat.ReadEnglish(bad), bad) end

local now = 5
GetFrameTimeSeconds = function() return now end
T.SetContext({channel="zone"})
local function remember(en) T.RecordChatContext(nil,en,T.Translate(en)) end
remember("Would u take 24k for both?")
expect("for both?", "両方合わせてその値段ですか？")
expect("lowest?", "いくらまで値下げできますか？")
T.SetContext({channel="party"})
assert(not T.Context.EnglishReply("lowest?"))
T.SetContext({channel="zone"})
now = 66
assert(not T.Context.EnglishReply("lowest?"))
remember("WTB 3x Kuta 8k ea")
expect("highest?", "いくらまで出せますか？")
assert(not T.Context.EnglishReply("lowest?"))
remember("I'll be right back")
assert(not T.Context.EnglishReply("highest?"))

assert(T.SetUserEntries({["both"]="n:カスタム訳"}))
assert(T.Translate("Will u take 180k for both?") ~= "両方合わせて180,000ゴールドで譲ってもらえますか？")
assert(T.SetUserEntries({}))
ClearChat()
Speak(CHAT_CATEGORY_ZONE, "@Trader", "Could u sell " .. link .. " for 1.1m?")
assert(#ChatWindow == 2 and ChatWindow[2]:find(link .. "を1,100,000ゴールドで譲ってもらえますか？", 1, true))
assert(addon.stats.errors == 0)
print("Negotiation and conditions: " .. total .. " translations plus preservation and context checks PASS")
