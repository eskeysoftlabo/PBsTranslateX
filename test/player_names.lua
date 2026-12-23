-- Exercise the actual translation entry points and both chat output modes.
ADDON_DIR="."
EVENT_GROUP_UPDATE=3001
EVENT_RETICLE_TARGET_CHANGED=3002
dofile("test/harness.lua")
local A,T=PBS_TRANSLATE_X,PBsTranslateX
local function eq(got,want)
	assert(got==want,("expected [%s], got [%s]"):format(tostring(want),tostring(got)))
end
local function chat(en,ja)
	local got,reason=A:TranslateLine(en)
	eq(got,ja)
	assert(reason~="error")
end
local function ui(src,ja,kind)
	eq(A.TranslateUILine(src,kind or "tooltip"),ja)
end

chat("@ash can you rez me?","@ash、私を蘇生してもらえますか？")
chat("def @chal","チャルマン砦で防衛してください")
chat("heal Shadow Wolf","Shadow Wolfを回復してください")
chat("heal @ash and @ash","@ashと@ashを回復してください")
chat("hello [Dark Hero]","こんにちは、[Dark Hero]")
chat("hello SOT-WYLDE","こんにちは、SOT-WYLDE")
chat("SOT-WYLDE",nil)
chat("NO-HIT RUN","ノーヒット攻略")
chat("NO-DAMAGE RUN","ノーダメージ攻略")
chat("thanks Hero#1234","ありがとう、Hero#1234")
chat("thanks @Shadow Wolf","ありがとう、@Shadow Wolf")
chat("heal Fire-Storm","Fire-Stormを回復してください")
chat("thanks Red-Dragon24","ありがとう、Red-Dragon24")
chat("hello @Étoile","こんにちは、@Étoile")
chat("hello Big_Healer88","こんにちは、Big_Healer88")
chat("hello @PBNameX1","こんにちは、@PBNameX1")
chat("Big_Healer88",nil)
chat("こんにちは @BlueSky",nil)
chat("heal |H1:display:@Heal|h[日本]|h","|H1:display:@Heal|h[日本]|hを回復してください")
ui("Player Name: Iron Sword","Player Name: Iron Sword")
ui("Online ID: Golden Shadow","Online ID: Golden Shadow")
ui("Iron Sword","鉄の剣")
ui("Talk to @ash.","@ashと話す。","quest")
local link="|H1:character:Shadow Wolf|h[Shadow Wolf]|h"
ui("Talk to "..link..".",link.."と話す。","quest")
chat("heal "..link,link.."を回復してください")
chat(link,nil)

-- Include words that the item dictionary, place-name logic and kana
-- fallback would otherwise recognize. Do not mask a different word.
function GetUnitName(tag)
	if tag=="player" then return "Bright Sun^Mx" end
	if tag=="group1" then return "Shadow Wolf" end
	if tag=="reticleover" then return "Golden Shadow" end
end
function GetUnitDisplayName(tag)
	if tag=="group1" then return "Blue Sky" end
	if tag=="reticleover" then return "@Moon" end
end
function GetGroupSize() return 1 end
function GetGroupUnitTagByIndex(i) return "group"..i end
Fire(EVENT_PLAYER_ACTIVATED)
chat("Bright Sun",nil)
chat("Shadow Wolf",nil)
chat("Blue Sky",nil)
chat("Shadow Wolf is dead","Shadow Wolfは死んでいます")
chat("Can you invite Blue Sky?","Blue Skyを招待してもらえますか？")
ui("Shadow Wolf","Shadow Wolf")
ui("Talk to |cFF00FFShadow Wolf|r.","|cFF00FFShadow Wolf|rと話す。","quest")
ui("Shadow Wolf: I need help!","Shadow Wolf: 助けが必要です！","subtitle")
eq(T.PlayerNames.Chat("Bright Sunshine and Shadow Wolves"),"Bright Sunshine and Shadow Wolves")
function IsUnitPlayer() return false end
Fire(EVENT_RETICLE_TARGET_CHANGED)
assert(A.TranslateUILine("Golden Shadow","tooltip")~="Golden Shadow")
function IsUnitPlayer() return true end
Fire(EVENT_RETICLE_TARGET_CHANGED)
ui("Golden Shadow","Golden Shadow")
ui("Moon","Moon")
function GetGroupSize() return 0 end
Fire(EVENT_GROUP_UPDATE)
assert(A.TranslateUILine("Shadow Wolf","tooltip")~="Shadow Wolf")

Fire(EVENT_CHAT_MESSAGE_CHANNEL,CHAT_CATEGORY_MONSTER_SAY,"Iron Sword","hello",false,"")
ui("Iron Sword","鉄の剣")
Fire(EVENT_CHAT_MESSAGE_CHANNEL,CHAT_CATEGORY_PARTY,"Silent Night","hello",false,"@chal")
chat("Silent Night",nil)
chat("@chal can you rez me?","@chal、私を蘇生してもらえますか？")
for _,only in ipairs({false,true}) do
	A:SetTranslationOnly(only,true)
	ClearChat()
	Speak(CHAT_CATEGORY_PARTY,"@Skill_Name","heal Silent Night")
	local ja=A:FormatTranslation("Silent Nightを回復してください")
	eq(#ChatWindow,only and 1 or 2)
	eq(ChatWindow[#ChatWindow],only and "[@Skill_Name] "..ja or ja)
	ClearChat()
	Speak(CHAT_CATEGORY_PARTY,"@Skill_Name","Silent Night")
	eq(#ChatWindow,1)
	eq(ChatWindow[1],"[@Skill_Name] Silent Night")
end
A:SetDirection("ja2en")
chat("@Wolf_12ありがとう","@Wolf_12, ty")
chat("Silent Nightありがとう","Silent Night, ty")
chat(link.."ありがとう",link..", ty")
eq(A.stats.errors,0)
print("Player names and online IDs PASS")
