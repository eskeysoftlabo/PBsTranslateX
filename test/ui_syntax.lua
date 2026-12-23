-- lua test/ui_syntax.lua [--review /path/to/older/addon]
-- Fixed regression cases and mechanical variations, not a blind accuracy score.
local review = arg[1]=="--review"
ADDON_DIR = review and assert(arg[2]) or "."
dofile("test/harness.lua")
local addon,T = PBS_TRANSLATE_X,PBsTranslateX
local total,matched = 0,0
local function check(context,en,ja)
	local out = addon.TranslateUILine(en,context)
	total = total+1
	if out==ja then matched=matched+1
	elseif review then print(context,en,out,ja)
	else error(context.." "..en.."\nexpected "..ja.."\nreceived "..out) end
end
local function tooltip(en,ja) check("tooltip",en,ja) end
local look = "An Outfit look for chests in the Silken Leisure style."
local from = "Acquired from Mara's Parcels, and from the Impresario, during the Hearts Week live event."
local event = "イベント「ハートウィーク」の開催期間中"
local sources = "「マーラの小包」またはイベント商人の支配人から"
local desc = "胴装備の外見を〈絹のくつろぎ〉スタイルに変更できる。"
tooltip("SILKEN LEISURE JERKIN","〈絹のくつろぎ〉のジャーキン")
tooltip(look,desc)
tooltip(from,event.."に、"..sources.."入手できる。")
check("shop","Silken Leisure Robe","〈絹のくつろぎ〉のローブ")
check("crown","Style Page: Silken Leisure Jerkin","スタイルページ: 〈絹のくつろぎ〉のジャーキン")
tooltip("Dark Elf Lightning Staff","〈ダークエルフ〉の稲妻の杖")
tooltip("Chest","宝箱")
tooltip("Chest (Light Armor)","胴装備（軽装）")
tooltip("Slot: Chest","装備部位: 胴装備")
tooltip("Look for chests in the ruins.","遺跡で宝箱を探します。")
check("quest","Look for chests in the ruins.","遺跡で宝箱を探す。")
check("quest","Search the chest.","宝箱を調べる。")
check("story","Search the chest.","宝箱を調べてください。")
check("quest","Look for the missing key.","失われた鍵を探す。")
check("story","I live in Balmora.","バルモラに住んでいます。")
check("story","I saw the guards heading back.","衛兵が戻っているのを見ました。")
check("subtitle","Did the guards go back or wait here?","衛兵は戻りましたか？それともここで待ちましたか？")
check("book","I don't know where the others went.","ほかの人たちがどこに行ったか分かりません。")
tooltip("Acquired from Mara’s Parcels and the Impresario during the Hearts Week event.",event.."に、"..sources.."入手できる。")
check("crown","During the Hearts Week live event, this style page can be obtained from Mara's Parcels.",
	"このスタイルページは"..event.."に、「マーラの小包」から入手できる。")
tooltip("Can be obtained by defeating bosses in dungeons.","ダンジョンでボスを倒すことで入手できる。")
tooltip("Acquired by completing daily quests during the New Life Festival.",
	"「ニューライフ・フェスティバル」の開催期間中に、デイリークエストをクリアすることで入手できる。")
tooltip("You can obtain this item from treasure chests.","宝箱からこのアイテムを入手できる。")
tooltip("Found in treasure chests in Glenumbra.","グレナンブラで宝箱から入手できる。")
tooltip("Available only during the Hearts Week live event.",event.."のみ入手できる。")
tooltip("This item cannot be purchased from the Impresario.","このアイテムはイベント商人の支配人から購入できない。")
tooltip("This item is no longer available from the Impresario.","このアイテムはもうイベント商人の支配人から入手できない。")
tooltip("Not available during combat.","戦闘中は入手できない。")
check("shop","Purchased from the merchant in Daggerfall for 500 gold.","ダガーフォールで商人から500ゴールドで購入できる。")
tooltip("Purchased from the Impresario for |cFFFFFF5|r Event Tickets.","イベント商人の支配人からイベントチケット|cFFFFFF5|r枚で購入できる。")
tooltip("Restores 250 Health and 300 Magicka over 7 seconds.","7秒かけて体力を250、マジカを300回復する。")
tooltip("Increases your Max Health and Max Stamina by 200 for 10 seconds.","10秒間、最大体力と最大スタミナが200増加する。")
tooltip("Deals 100 Flame Damage and 200 Frost Damage.","100の炎ダメージと200の氷結ダメージを与える。")
tooltip("Grants Major Resolve for |cFFFFFF20|r seconds, increasing your Physical Resistance and Spell Resistance by |cBBBBBB5,948|r.",
	"|cFFFFFF20|r秒間、強固(強)を付与し、物理耐性と呪文耐性が|cBBBBBB5,948|r増加する。")
tooltip("An Outfit look for |cffffffchests|r in the |cFF00AASilken Leisure|r style.",
	"|cffffff胴装備|rの外見を〈|cFF00AA絹のくつろぎ|r〉スタイルに変更できる。")
local link="|H1:item:3|h[Iron Sword]|h"
tooltip("Obtained from "..link.." during the Hearts Week event.",event.."に、"..link.."から入手できる。")
print("UI fixed cases",matched,total)
local counts, hits = {0,0,0},{0,0,0}
for line in io.lines("test/data/ui_review.tsv") do
	if line~="" and line:sub(1,1)~="#" then
		local id,ctx,en,ja=line:match("^([123])\t(%a+)\t([^\t]+)\t(.+)$")
		id=assert(tonumber(id))
		local out=addon.TranslateUILine(en,ctx)
		counts[id]=counts[id]+1
		if out==ja then hits[id]=hits[id]+1
		elseif review then print(id,ctx,en,out,ja) end
	end
end
for i=1,3 do
	assert(counts[i]==20)
	print("UI review",i,hits[i],counts[i])
end
if review then return end

-- Vary heads, ordering, article, scope, punctuation and shared prepositions.
for _,p in ipairs({{"feet","足装備"},{"shoulders","肩装備"},{"hands and legs","手装備と脚装備"},
	{"chest pieces","胴装備"},{"axes","斧"},{"staves and shields","杖と盾"}}) do
	for _,s in ipairs({{"Nord","ノルド"},{"High Elf","ハイエルフ"},{"Ancient Orc","古代のオーク"},{"Imperial","インペリアル"}}) do
		local ja=p[2].."の外見を〈"..s[2].."〉スタイルに変更できる。"
		tooltip("An Outfit look for "..p[1].." in the "..s[1].." style.",ja)
		check("crown","Appearance in the "..s[1].." style for "..p[1]..".",ja)
	end
end
for _,verb in ipairs({"Obtained","Acquired","Available","Can be obtained"}) do
	for _,join in ipairs({" and ",", and from "," or from "}) do
		local src="from treasure chests"..join.."reward boxes"
		local ja="「魔女祭り」の開催期間中に、宝箱または報酬箱から入手できる。"
		tooltip(verb.." "..src.." during the Witches Festival.",ja)
		tooltip("During the Witches Festival, "..verb.." "..src..".",ja)
	end
end
for _,ctx in ipairs({"nameplate","map","menu","ui","guild","addon"}) do check(ctx,look,look) end
for _,s in ipairs({"@Silken Leisure Jerkin","Look for <<1>>.","日本語のChest","|cFFFFFFChest",
	"An Outfit look for |H1:item:3|h[Chest] in the Nord style.","/say Search the chest."}) do tooltip(s,s) end
check("equipmentSlot","Chest","胴装備")
tooltip("Chest","宝箱")
T.SetCyrodiilPriority(true)
local guard = T.Lookup("guards")
check("story","I saw the guards heading back.","衛兵が戻っているのを見ました。")
check("story","Our healer went back to the town.","私たちのヒーラーは町に戻りました。")
assert(T.cyrodiilPriority and T.Lookup("guards")==guard)
T.SetCyrodiilPriority(false)
T.SetUserEntries({["silken leisure"]="n:絹の休日",["chests"]="n:胴防具",["hearts week"]="n:心の週間"})
tooltip(look,"胴防具の外見を〈絹の休日〉スタイルに変更できる。")
tooltip(from,"イベント「心の週間」の開催期間中に、"..sources.."入手できる。")
T.SetUserEntries({})
tooltip(look,desc)
tooltip("This outfit changes the appearance of your chest armor.","この衣装はあなたの胴装備の外見を変えます。")
tooltip("Restores 15% of your missing Health.","失った体力の15%を回復する。")
tooltip("Available only from the Impresario during the Witches Festival.",
	"「魔女祭り」の開催期間中に、イベント商人の支配人からのみ入手できる。")
tooltip("Available from the Impresario only during the Witches Festival.",
	"「魔女祭り」の開催期間中のみ、イベント商人の支配人から入手できる。")
check("story","If you find the key, bring it back to me.","鍵を見つけたら、私のところに持ってきてください。")
assert(not T.ReadNominal(T.Tag(T.Tokenize("can","ui"),"ui"),2,2))
assert(type(addon.TranslateUILine("Chest: can.","tooltip"))=="string")
print("UI syntax including variations and safeguards",matched,total)
