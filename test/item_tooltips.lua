-- Review a previous add-on with "lua test/item_tooltips.lua --review <directory>".
local review = arg[1] == "--review"
ADDON_DIR = review and assert(arg[2]) or "."
dofile("test/harness.lua")
local a = PBS_TRANSLATE_X
local seen = {}
local function evaluate(file, size, minimum, loreMinimum)
	local total, matched, lore, hits = 0, 0, 0, 0
	for row in io.lines("test/data/"..file..".tsv") do
		if row:sub(1,1) ~= "#" and row ~= "" then
			local kind, en, ref = row:match("^(%a+)\t([^\t]+)\t([^\t]+)$")
			assert(ref and not seen[en:lower()], row)
			seen[en:lower()] = true
			assert(not a.ReadCollectedLore or not a.ReadCollectedLore(en), en)
			local ja = a.TranslateUILine(en, "tooltip")
			total = total + 1
			if kind == "lore" then lore = lore + 1 end
			if ja == ref then
				matched = matched + 1
				if kind == "lore" then hits = hits + 1 end
			elseif review then
				print(total, en, ja, ref)
			end
		end
	end
	print(file, matched, total, "flavor", hits, lore)
	assert(total == size and lore == size/2)
	if not review then assert(matched >= minimum and hits >= loreMinimum, file) end
end
evaluate("item_tooltips", 48, 47, 23)
-- The 1.23 holdout is now a regression set (development inputs in 1.24).
evaluate("item_holdout", 32, 32, 16)
if review then return end

local function check(src, expected, ctx)
	local actual = a.TranslateUILine(src, ctx or "tooltip")
	assert(actual == expected, src.." -> "..tostring(actual))
end
check("(2 items) Adds |cFFFFFF1,206|r Maximum Health", "(2アイテム) 最大体力を|cFFFFFF1,206|r追加")
check("This effect can occur once every |cffffff10|r seconds and scales off the higher of your Weapon or Spell Damage.",
	"この効果は|cffffff10|r秒につき最大1回発動する。効果量は武器ダメージと呪文ダメージのうち高い方に応じて変動する。")
check("This |cFFFFFFsilver ring|r once belonged to a famous mage.", "この|cFFFFFF銀の指輪|rはかつて名高い魔術師のものだった。")
check("A gift from |H1:item:2|h[Iron Sword]|h.", "|H1:item:2|h[Iron Sword]|hからの贈り物。")
check("この銀の指輪には宝石がある。", "この銀の指輪には宝石がある。")
check("Adds 50 Fortune", "幸運を50追加")
check("When you deal damage, you have a 15% chance to cause all enemies within 8 meters of you to bleed for 677 Bleed Damage over 4 seconds.",
	"ダメージを与えると、15%の確率で周囲8メートル以内の敵全員に4秒かけて677の出血ダメージを与える。")

-- Separate exact localization test. https://eso-hub.com/en/furniture/tapestry-of-the-fire-drakes
local s = "This large wall tapestry displaying the stylized symbol of the Fire Drakes waves slightly in the wind."
local ja = "ファイアドレイクの紋章を意匠化した大きな壁掛けタペストリーが、風にかすかに揺れている。"
assert(a.ReadCollectedLore(s:upper():gsub(" ", "  ")) == ja)
assert(not a.ReadCollectedLore(s:gsub("wind", "rain")))
local wrapped = s:gsub(" displaying ", "\r\ndisplaying "):gsub(" waves ", "\r\nwaves ")
local at, after, joined = a.UIBreak(wrapped.."\r\nBound Item", 1, "tooltip")
assert(at == #wrapped + 1 and after == at + 1 and joined == s)
check(joined, ja)
for _, ctx in ipairs({"tooltip", "shop", "crown"}) do check(s, ja, ctx) end
check(s, s, "menu")
assert(a.engine.SetUserEntries({[s:lower()] = "x:ユーザー指定"}))
check(s, "ユーザー指定")
assert(a.engine.SetUserEntries({}))
