-- Independently written expected results. Pass --review [previous add-on
-- directory] to compare the same English inputs without updating any data.
local review = arg[1] == "--review"
ADDON_DIR = review and arg[2] or "."
dofile("test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X
local total = 0
local function expect(en, ja)
	local result, reason, stats = addon:TranslateLine(en)
	assert(result == ja and stats.unknown == 0, en .. "\n" .. tostring(result or reason) .. "\nexpected: " .. ja)
	total = total + 1
end

local score = {}
for row in io.lines("test/data/zone_review.tsv") do
	if row:sub(1, 1) ~= "#" and row ~= "" then
		local round, topic, en, reference = row:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t(.+)$")
		assert(reference, row)
		local got, reason, stats = addon:TranslateLine(en)
		local c = score[round] or {0,0}
		score[round] = c
		c[2] = c[2] + 1
		if got == reference and stats.unknown == 0 then c[1] = c[1] + 1
		elseif review then print(round, topic, en, got or reason, reference) end
	end
end
for _, round in ipairs({"a","b","c","audit"}) do
	local c = score[round]
	if c then print(round, c[1] .. "/" .. c[2]) end
end
if review then return end
assert(score.a[1] >= 17 and score.b[1] >= 15 and score.c[1] >= 19)

local kinds = {{"active trials", "活動が盛んな試練"}, {"chill PvE", "気軽に遊べるPvE"},
	{"beginner-friendly trading","初心者に優しい交易"}, {"very active social","活動がとても盛んな交流"}}
local clauses = {{"no fees","会費なし"}, {"no mic required","マイク不要です"},
	{"all roles welcome","全ロール歓迎"}, {"Discord req","Discordへの参加が必要です"},
	{"no weekly minimum","週間ノルマなし"}}
for _,kind in ipairs(kinds) do
	for _,term in ipairs(clauses) do
		for _,contact in ipairs({"pst for an inv","dm for invite","whisper me for invite","msg for an invite"}) do
			for _,start in ipairs({"Anyone LF ", "any1 looking for ", "Are you looking for "}) do
				expect(start .. kind[1] .. " guild?" .. term[1] .. ", " .. contact .. "!",
					kind[2] .. "ギルドをお探しですか？" .. term[2] .. "。招待希望の方はささやいてください！")
			end
		end
	end
end
local ring = "|H1:item:555|h[指輪]|h"
local item = "|c00FF00|H1:item:222|h[Staff]|h|r"
for _,action in ipairs({{"Buying","買います"}, {"Selling","売ります"}, {"WTB","買います"}, {"WTS","売ります"}}) do
	for _,material in ipairs({{"Kuta","クタ"}, {"Perfect Roe","完璧な魚卵"}, {ring,ring}, {item,item}}) do
		for _,qty in ipairs({"7","13","60"}) do
			for _,price in ipairs({{"1.35k","1,350"}, {"0.9m","900,000"}, {"575g","575"}, {"13,000g","13,000"}}) do
				for _,tail in ipairs({{"COD only","代金引換のみです"}, {"no COD","代金引換不可"}, {"pst if interested","興味があればささやいてください"}}) do
					expect(action[1] .. " " .. material[1] .. " x" .. qty .. " @ " .. price[1] .. "/ea, " .. tail[1],
						material[2] .. qty .. "個を1個" .. price[2] .. "ゴールドで" .. action[2] .. "。" .. tail[2] .. "。")
				end
			end
		end
	end
end
expect("WTT " .. ring .. " for " .. item .. " pst", ring .. "を" .. item .. "と交換希望です。ささやいてください。")
expect("WTT " .. item .. " for " .. ring, item .. "を" .. ring .. "と交換希望です。")
expect("Wts 7x kuta 3.65k each", "クタ7個を1個3,650ゴールドで売ります。")
expect("Any1 need q? I can share the daily if you want.", "クエストが必要な人はいますか？よければデイリーを共有します。")
expect("If we wipe again, let's take a break and try again. Can we wait for the others?",
	"また全滅したら、休憩してからもう一度挑戦しましょう。ほかの人を待ってもらえますか？")
for _, bad in ipairs({"WTS 13,00k obo", "WTS 0k pst", "WTS 2.5555k pst", "WTS 15k no COD except on weekends",
	"WTS 123k pst @Trader", "WTB -7 kuta 5k/ea", "WTS 2k or 3k", "WTS 1k for 2k", "WTS 40k #",
	"WTT " .. item .. " for " .. ring .. " or gold", "WTS " .. item .. " 200k " .. ring}) do
	assert(not T.ReadTrade(bad), bad)
end
assert(not T.ReadGuildPost("LF a guild willing to help farm gear, except on weekends"))
assert(not addon:TranslateLine("ありがとう WTS " .. ring .. " 5k"))
assert(not addon:TranslateLine("thank you " .. ring))
assert(not addon:TranslateLine(ring))
local now = 0
GetFrameTimeSeconds = function() return now end
local function remember(text)
	T.SetContext({channel="zone"})
	T.RecordChatContext(nil,text,T.Translate(text))
end
remember("WTS 310k obo")
expect("still available?", "まだ買えますか？")
expect("hm ea?", "1個いくらですか？")
remember("WTB 17 Kuta 5k/ea")
expect("still available?", "まだ買い取ってもらえますか？")
expect("still buying?", "まだ買い取り中ですか？")
remember("PvE guild recruiting! All roles welcome.")
expect("any reqs?", "加入条件はありますか？")
expect("inv pls", "ギルドに招待してください")
T.SetContext({channel="party"})
assert(T.Translate("inv pls") ~= "ギルドに招待してください")
T.SetContext({channel="zone"})
now = 61
assert(T.Translate("inv pls") ~= "ギルドに招待してください")
assert(addon.stats.errors == 0)
print("Zone chat: " .. total .. " translations plus preservation and context checks PASS")
