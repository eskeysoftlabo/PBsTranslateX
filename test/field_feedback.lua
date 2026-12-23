-- Reproduce console chat, without saving player names or inferring the item
-- from a previous sender. Also check paraphrases and opposite speaker roles.
ADDON_DIR = "."
dofile("test/harness.lua")
local addon, T = PBS_TRANSLATE_X, PBsTranslateX
local count = 0
local function expect(text, expected)
	local got, reason, stats = addon:TranslateLine(text)
	assert(got == expected, text .. "\nexpected " .. expected .. "\ngot " .. tostring(got or reason))
	assert(stats.known > 0 and stats.unknown == 0)
	count = count + 1
end

local guild = "Anyone lf a very active trial guild willing to help farm sets,help with builds,teach all content,& mechs,"
	.. "also help everyone get their completes.The guild hosts trials daily to farm sets,teach,also weekends Vet prog groups."
	.. "We also have dungeon groups,Skyshard hunting,& more.Looking for active players willing to help others or want to learn."
local translation = "活動がとても盛んな試練ギルドをお探しですか？セット装備集めやビルド作りをお手伝いします。"
	.. "各コンテンツの攻略法やギミックを解説します。みんながクリアできるようサポートします。"
	.. "セット装備集めや攻略解説のために毎日試練を開催しています。週末にはベテラン試練の攻略練習会も開いています。"
	.. "ダンジョン攻略やスカイシャード集めなども行っています。仲間を手伝いたい方やこれから学びたい方など、積極的に活動できるメンバーを募集しています。"
expect(guild, translation)
expect(guild:lower(), translation)
expect(guild:gsub("([,.])", "%1 "), translation)
expect("any1 lf an active trials guild willing to teach mechs & help with builds?",
	"活動が盛んな試練ギルドをお探しですか？ビルド作りをお手伝いします。ギミックを解説します。")
expect("LF a trial guild willing to teach mechs and help with builds.",
	"ビルド作りを手伝ってくれて、ギミックを教えてくれる試練ギルドを探しています。")
expect("I'm looking for a guild willing to help farm sets.", "セット装備集めを手伝ってくれるギルドを探しています。")
expect("Anyone looking for a trial guild willing to help with first clears? We host trials weekly.",
	"試練ギルドをお探しですか？初クリアをお手伝いします。毎週試練を開催しています。")
expect("We run daily trials to teach mechanics and farm gear. We have skyshard runs & dungeon groups.",
	"ギミック解説や装備集めのために毎日試練を開催しています。スカイシャード集めやダンジョン攻略を行っています。")
expect("We run trials daily,also weekend vet progression groups.",
	"毎日試練を開催しています。週末にはベテラン試練の攻略練習会も開いています。")
expect("Looking for active members who are willing to help others or who want to learn mechanics.",
	"仲間を手伝いたい方やギミックを学びたい方など、積極的に活動できるメンバーを募集しています。")
expect("LF members willing to learn", "これから学びたい方を募集しています")
assert(not T.ReadGuildSentence("we have dungeon groups, unknown events, more"))
assert(not T.ReadGuildSentence("lf a guild willing to help with builds, pay 50k"))
assert(not T.ReadGuildSentence("we run trials daily to farm gear, not weekends"))
assert(not T.GroupChat.ReadEnglish("We have dungeon groups. Visit guild.example.com"))
assert(not T.GroupChat.ReadEnglish("We have dungeon groups. Ask @AnotherPlayer"))

local priceOnly = "Wts 315k whisper if interested"
local sale = "315,000ゴールドで売ります。興味があればささやいてください。"
expect(priceOnly, sale)
expect("WTS 315,000g, pm me if interested!", sale)
expect("wts 315K if interested /w", sale)
expect("Wts 315k whisper if interested. Ty!", sale .. "ありがとう！")
expect("WTS 1.25m pst", "1,250,000ゴールドで売ります。ささやいてください。")
expect("WTB 2.05k DM me if interested", "2,050ゴールドで買います。興味があればささやいてください。")
expect("WTS 2x Perfect Roe 315k whisper if interested", "完璧な魚卵2個を" .. sale)
local link = "|c8888FF|H1:item:3|h[Gold Ring]|h|r"
expect("WTS " .. link .. " 315k whisper if interested", link .. "を" .. sale)
for _, raw in ipairs({"WTS 3,15k pst", "WTS 1.2345k pst", "WTS 315k whisper if interested or trade",
	"WTS 315k @Someone", "WTS 315k crowns", "WTS 315k https://example.com"}) do
	assert(not T.GroupChat.ReadEnglish(raw), raw)
end

-- Exercise actual chat formatting, including a separate localized link.
ClearChat()
Speak(CHAT_CATEGORY_ZONE, "@Trader", "|H1:item:3|h[指輪]|h")
Speak(CHAT_CATEGORY_ZONE, "@Trader", priceOnly)
assert(#ChatWindow == 3 and ChatWindow[3]:find(sale, 1, true))
Speak(CHAT_CATEGORY_ZONE, "@Recruiter", guild)
assert(#ChatWindow == 5 and ChatWindow[5]:find(translation, 1, true))
assert(addon.stats.errors == 0)
print(("field feedback: %d translations and chat routing PASS"):format(count))
