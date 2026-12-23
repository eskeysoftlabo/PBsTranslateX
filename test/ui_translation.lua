-- lua test/ui_translation.lua [en|jp]
local language = arg[1] or "jp"
function GetCVar() return language end
local now = 0
function GetGameTimeMilliseconds() return now end
CT_CONTROL, CT_LABEL, CT_EDITBOX, CT_TEXTBUFFER, CT_BUTTON = 1, 2, 3, 4, 5

local controls = {}
WINDOW_MANAGER = {}
function WINDOW_MANAGER:GetControlByName(name, suffix) return controls[name .. suffix] end
local Control = {}
Control.__index = Control
function Control:GetName() return self.name end
function Control:GetType() return self.kind end
function Control:IsHidden() return self.hidden or (self.parent and self.parent:IsHidden()) end
function Control:GetNumChildren() self.visited = true; return #self.children end
function Control:GetParent() return self.parent end
function Control:GetNamedChild(name) return controls[self.name .. name] end
function Control:GetChild(index) return self.children[index] end
function Control:GetLabelControl() return self.label end
function Control:GetText() assert(self.kind == CT_LABEL); return self.text end
function Control:SetText(text) assert(self.kind == CT_LABEL); self.text = text; self.writes = self.writes + 1 end
local function New(parent, kind, text, name)
	local control = setmetatable({ parent = parent, kind = kind, text = text, name = name, children = {}, writes = 0 }, Control)
	if name then controls[name] = control end
	if parent then table.insert(parent.children, control) end
	return control
end
GuiRoot = New(nil, CT_CONTROL)
EVENT_SHOW_SUBTITLE = "EVENT_SHOW_SUBTITLE"
ZO_TooltipStyledObject = {}
function ZO_TooltipStyledObject:FormatLabel(label, text) label:SetText(text) end
ZO_LargeSingleMarketProduct_Base = {}
function ZO_LargeSingleMarketProduct_Base:SetTitle(text)
	self.titleText = text
	self.control.title:SetText(text)
end
local hooks = 0
function SecurePostHook(object, method, callback)
	local original = object[method]
	assert(type(original) == "function")
	hooks = hooks + 1
	object[method] = function(...)
		original(...)
		callback(...)
	end
end

ADDON_DIR = "."
dofile("test/harness.lua")
local addon = PBS_TRANSLATE_X
local tickName = addon.name .. "UIScan"
local function runPass()
	now = now + 1001
	for i = 1, 12 do TickUpdates() end
end
local function command(value) SLASH_COMMANDS["/pbtrx"](value) end
local function check(actual, expected)
	assert(actual == expected, ("expected [%s], got [%s]"):format(tostring(expected), tostring(actual)))
end
check(addon.sv.translateUI, false)
check(addon.sv.enabled, true)
check(UpdateHandlers[tickName], nil)
check(hooks, 0)
local initial = New(New(GuiRoot, CT_CONTROL, nil, "InformationTooltipTopLevel"), CT_LABEL, "Bound Item")
runPass()
check(initial.writes, 0)

command("off")
command("mode ja2en")
command("ui on")
-- Unrelated windows must not even be traversed. Matching English text and
-- labels that merely mention "Tooltip" or "Market" must not opt a window in.
local excluded = {}
for _, window in ipairs({
	"ExampleAddon", "ZO_OptionsWindow", "ZO_GamepadInventory", "ZO_KeybindStrip", "ZO_GamepadMainMenu",
	"ZO_MarketAnnouncement", "ZO_SettingsTooltipOptions", "ZO_StoreWindowMenu", "ZO_BuyMultipleDialog",
	"ZO_GamepadAddOnManager", "ZO_AddOnManager", "ZO_GamepadGuildRoster", "ZO_GuildRoster",
	"ZO_GuildFinder_Applications_Tooltip_Keyboard", "GroupFinderGroupListingTooltipTopLevel",
	"ZO_GamepadFriendsList", "ZO_UnitFrames", "ZO_ReticleContainer", "ZO_HUDTrackers", "ZO_WorldMap",
}) do
	local panel = New(GuiRoot, CT_CONTROL, nil, window)
	local row = New(panel, CT_LABEL, "Aetherius Crate (25)")
	local button = New(panel, CT_BUTTON)
	button.label = New(nil, CT_LABEL, "Back")
	excluded[#excluded + 1] = { panel, row, button.label }
end
local tracked = New(controls.ZO_HUDTrackers, CT_CONTROL, nil, "ZO_FocusedQuestTrackerPanel")
local objective = New(tracked, CT_LABEL, "Talk to Nerava Drelas.")
runPass()
check(objective.text, "ネラヴァ・ドレラスと話す。")
local function checkExcluded()
	for _, entry in ipairs(excluded) do
		check(entry[1].visited, nil)
		check(entry[2].writes, 0)
		check(entry[3].writes, 0)
	end
end
checkExcluded()
check(addon.TranslateUILine("Back", "ui"), "Back")
check(addon.TranslateUILine("Settings", "menu"), "Settings")
check(addon.TranslateUILine("Aetherius Crate (25)"), "Aetherius Crate (25)")

-- Exercise label protection, settings and restoration inside a permitted window.
local menu = New(GuiRoot, CT_CONTROL, nil, "ZO_GamepadMarket_BundleContents")
local button = New(menu, CT_BUTTON)
button.label = New(nil, CT_LABEL, "Back")
local rows = {}
for _, pair in ipairs({
	{ "Reset to Defaults", "初期設定に戻す" }, { "Show Tooltips", "ツールチップを表示" },
	{ "Enable Notifications", "通知を有効にする" }, { "Opacity: 70%", "不透明度: 70%" },
	{ "Inventory (2/8)", "所持品 (2/8)" }, { " |cFE3579Save|r ", " |cFE3579保存|r " },
	{ "Map\r\n  Back", "マップ\r\n  戻る" }, { "Are you sure?", "本当ですか？" },
	{ "Enable 日本語" }, { "ABC甲" }, { "|H1:item:1|hMap|h" }, { "|t16:16:path.dds|t Map", "|t16:16:path.dds|t マップ" },
	{ "|cff00eeBack|r |t32:32:key.dds|t", "|cff00ee戻る|r |t32:32:key.dds|t" },
	{ "Loading…", "読み込み中…" }, { "Search...", "検索..." },
	{ "Map <<1>>" }, { "Reset %s" }, { "15/40" }, { "@Back" }, { "/reloadui" },
	{ "PBsTranslateX" }, { "Fleetwoodxx" }, { "Show xyzzqqvv" }, { "Map\n" .. string.char(255) },
	{ "I couldn’t heal you.", "あなたを回復できませんでした。" },
}) do
	local row = New(menu, CT_LABEL, pair[1])
	rows[row] = pair[2] or pair[1]
end
local hidden = New(menu, CT_CONTROL)
hidden.hidden = true
local hiddenLabel = New(hidden, CT_LABEL, "Cancel")
local edit = New(menu, CT_EDITBOX, "Back")
local editLabel = New(edit, CT_LABEL, "Back")
local chat = New(GuiRoot, CT_CONTROL, nil, "ZO_GamepadTextChat")
local chatLabel = New(chat, CT_LABEL, "Back")
local player = New(menu, CT_LABEL, "Back", "ExampleDisplayName")
local broken = New(menu, CT_LABEL)
function broken:GetText() error("unavailable") end
local afterBroken = New(menu, CT_LABEL, "Settings")
runPass()
for row, expected in pairs(rows) do check(row.text, expected) end
check(button.label.text, "戻る")
check(afterBroken.text, "設定")
check(edit.text, "Back")
check(editLabel.text, "Back")
check(chatLabel.text, "Back")
check(player.text, "Back")
check(hiddenLabel.text, "Cancel")
check(addon.stats.seen, 0)
local writes = button.label.writes
runPass()
check(button.label.writes, writes)

hidden.hidden = false
local late = New(menu, CT_LABEL, "Disable Notifications")
button.label:SetText("Apply changes")
runPass()
check(late.text, "通知を無効にする")
check(hiddenLabel.text, "キャンセル")
check(button.label.text, "変更を適用")
addon:StoreUserWord("settings", "x:個別設定")
runPass()
check(afterBroken.text, "個別設定")
addon:DeleteUserWord("settings")
runPass()
check(afterBroken.text, "設定")

local switch
for _, row in ipairs(PanelRows) do
	if row.label == GetString(SI_PBSTRX_UI) then switch = row end
end
check(switch.default, false)
check(switch.getFunction(), true)
check(initial.text, "譲渡不可のアイテム")
-- The host refreshed this label after our last scan; disabling must respect the new value.
late:SetText("Done")
switch.setFunction(switch.default)
check(initial.text, "Bound Item")
check(UpdateHandlers[tickName], nil)
check(switch.getFunction(), false)
check(button.label.text, "Apply changes")
check(late.text, "Done")
check(afterBroken.text, "Settings")
command("ui invalid")
check(switch.getFunction(), false)
command("ui on")
runPass()
check(late.text, "完了")

-- Store, Crown Store and quest controls inherit the context of their parent window.
local function fixture(window, cases)
	local parent = New(GuiRoot, CT_CONTROL, nil, window)
	local labels = {}
	for _, pair in ipairs(cases) do
		labels[#labels + 1] = New(parent, CT_LABEL, pair[1])
	end
	runPass()
	for i, pair in ipairs(cases) do check(labels[i].text, pair[2] or pair[1]) end
	return labels
end
-- Only item names in a vendor window, never the tabs, totals or action buttons.
local vendor = New(GuiRoot, CT_CONTROL, nil, "ZO_StoreWindow_Gamepad")
local tab = New(vendor, CT_LABEL, "Buy Back", "ZO_StoreWindow_GamepadHeaderTabLabel")
local total = New(vendor, CT_LABEL, "Total: 1,200 Gold")
local sell = New(vendor, CT_BUTTON)
sell.label = New(nil, CT_LABEL, "Sell")
local vendorRow = New(vendor, CT_CONTROL, nil, "ZO_StoreWindow_GamepadStoreMode1Entry1")
local item = New(vendorRow, CT_LABEL, "Iron Sword", vendorRow.name .. "Label")
local price = New(vendorRow, CT_LABEL, "50 Gold", vendorRow.name .. "Price")
local keyboardVendor = New(GuiRoot, CT_CONTROL, nil, "ZO_StoreWindow")
local slot = New(keyboardVendor, CT_CONTROL, nil, "ZO_StoreWindowList1Row1")
local slotName = New(slot, CT_LABEL, "Iron Sword of Frost", slot.name .. "Name")
New(slot, CT_LABEL, "50 Gold", slot.name .. "SellPriceText")
local buyBack = New(GuiRoot, CT_CONTROL, nil, "ZO_BuyBack")
local buyBackItem = New(buyBack, CT_LABEL, "Steel Dagger", "ZO_StoreEntrySlot1Name")
runPass()
check(tab.text, "Buy Back")
check(total.text, "Total: 1,200 Gold")
check(sell.label.text, "Sell")
check(price.text, "50 Gold")
check(item.text, "鉄の剣")
check(slotName.text, "霜の鉄の剣")
check(buyBackItem.text, "鋼鉄の短剣")

-- Reproduce the gamepad Crown Store. The grid and the description are
-- independent roots. Existing controls may predate either optional post-hook.
local market = New(GuiRoot, CT_CONTROL, nil, "ZO_GamepadMarket")
local grid = New(market, CT_CONTROL)
local tile = New(grid, CT_CONTROL, nil, "ZO_GamepadMarketZO_Gamepad_MarketProductTemplate1")
tile.title = New(tile, CT_LABEL, "Aetherius Crate (25)", tile.name .. "Title")
local cost = New(tile, CT_LABEL, "8,000 |t16:16:crown.dds|t")
local tag = New(tile, CT_LABEL, "新規")
local tips = New(GuiRoot, CT_CONTROL, nil, "ZO_GamepadTooltipTopLevel")
local right = New(tips, CT_CONTROL, nil, "ZO_GamepadTooltipTopLevelRightTooltip")
local header = New(tips, CT_CONTROL, nil, "ZO_GamepadTooltipTopLevelRightHeaderContainer")
local headerText = New(header, CT_LABEL, "Inventory")
local heading = New(right, CT_LABEL, "AETHERIUS CRATE (25)")
local description = "A mystery collection of Aetherius related items!\n\nTo view information about reward odds, open Help > Tutorials > Crown Store > Crown Crates.\n\n|cFFFFFFYou are guaranteed at least four rewards.|r"
local expected = "エセリウスにまつわるアイテムの詰め合わせです！\n\n報酬の入手確率は「ヘルプ > チュートリアル > クラウンストア > クラウン木枠箱」で確認できます。\n\n|cFFFFFF報酬は必ず4個以上手に入ります。|r"
local body = New(right, CT_LABEL, description)
-- Actual store uses secure rendering. No labels can be rewritten, even by
-- the synchronous hooks. Check both mode flag and named scene fallback.
do
	local scene, secure = "gamepad_market", true
	SCENE_MANAGER = { GetCurrentSceneName = function() return scene end }
	function WINDOW_MANAGER:IsSecureRenderModeEnabled() return secure end
	local product = setmetatable({ control = tile }, {__index = ZO_LargeSingleMarketProduct_Base})
	ClearChat()
	product:SetTitle("Aetherius Crate (25)")
	ZO_TooltipStyledObject:FormatLabel(body, description)
	runPass()
	command("crown")
	check(#ChatWindow, 0)
	check(tile.title.writes, 1)
	check(body.writes, 1)
	check(heading.writes, 0)
	check(body.text, description)
	secure = false
	runPass()
	check(tile.title.writes, 1)
	check(heading.writes, 0)
	scene, secure = "hud", true
	runPass()
	check(body.writes, 1)
	secure = false
	market.hidden, tips.hidden = true, true
	runPass()
	command("crown")
	check(#ChatWindow, 4)
	assert(ChatWindow[1]:find("エセリウスの木枠箱 (25)", 1, true))
	assert(ChatWindow[2]:find("アイテムの詰め合わせ", 1, true))
	assert(ChatWindow[3]:find("報酬の入手確率", 1, true))
	assert(ChatWindow[4]:find("報酬は必ず4個以上", 1, true))
	-- Unreadable on the next visit: no stale product, no automatic output.
	ClearChat()
	scene, secure = "gamepad_market", true
	market.hidden, tips.hidden = false, false
	heading.GetText = function() error("unavailable") end
	runPass()
	heading.GetText = nil
	scene, secure = "hud", false
	check(#ChatWindow, 0)
	command("crown")
	check(#ChatWindow, 1)
	assert(ChatWindow[1]:find(GetString(SI_PBSTRX_CROWN_EMPTY), 1, true))
	command("crown Aetherius Crate (15)")
	assert(ChatWindow[2]:find("エセリウスの木枠箱 (15)", 1, true))
	SCENE_MANAGER = nil
	WINDOW_MANAGER.IsSecureRenderModeEnabled = nil
end
-- Outside secure UI, the same labels can be used for non-store previews.
runPass()
check(tile.title.text, "エセリウスの木枠箱 (25)")
check(heading.text, tile.title.text)
check(headerText.writes, 0)
check(body.text, expected)
check(cost.text, "8,000 |t16:16:crown.dds|t")
check(tag.writes, 0)
local product = setmetatable({ control = tile }, { __index = ZO_LargeSingleMarketProduct_Base })
-- The same grid can be rebound to another currency store.
ZO_GAMEPAD_MARKET_TEMPLATES = { CROWN_STORE = {}, SEAL_STORE = {} }
ZO_GAMEPAD_MARKET = { control = market, marketTemplate = ZO_GAMEPAD_MARKET_TEMPLATES.SEAL_STORE }
product:SetTitle("Aetherius Crate (4)")
runPass()
check(tile.title.text, "Aetherius Crate (4)")
ZO_GAMEPAD_MARKET.marketTemplate = ZO_GAMEPAD_MARKET_TEMPLATES.CROWN_STORE
product:SetTitle("Aetherius Crate (15)")
check(product.titleText, "Aetherius Crate (15)")
check(tile.title.text, "エセリウスの木枠箱 (15)")
ZO_TooltipStyledObject:FormatLabel(heading, "AETHERIUS CRATE (15)")
check(heading.text, tile.title.text)
ZO_TooltipStyledObject:FormatLabel(body, "|cFFFFFFA mystery collection of Aetherius related items!\n\nYou are guaranteed at least four rewards.|r")
check(body.text, "|cFFFFFFエセリウスにまつわるアイテムの詰め合わせです！\n\n報酬は必ず4個以上手に入ります。|r")
ZO_TooltipStyledObject:FormatLabel(body, description)
check(body.text, expected)
fixture("ZO_GamepadMarket_ProductListScene", {
	{ "Aetherius Crate (4)", "エセリウスの木枠箱 (4)" }, { "Aetherius Crate Bundle", "エセリウスの木枠箱セット" },
	{ "Living Constellation Charger", "生ける星座の軍馬" }, { "Nova, Sun Bird", "太陽の鳥ノヴァ" },
	{ "Boneyard, Grave-Stakes", "ボーンヤード（墓の杭）" }, { "Remembrance Runegathering", "追憶のルーン採集" },
	{ "Bright-Throat Remembrance Hound", "ブライトスロートの追憶の猟犬" },
	{ "GLIMMERSTONE CRATE (4)", "グリマーストーンの木枠箱 (4)" },
	{ "A mystery collection of Glimmerstone-related items!", "グリマーストーンにまつわるアイテムの詰め合わせです！" },
	{ "You are guaranteed at least 5 rewards.", "報酬は必ず5個以上手に入ります。" }, { "Back > Map" },
})
fixture("ZO_KeyboardCrownStore_TopLevel", {
	{ "Purchase", "購入" }, { "Confirm Purchase", "購入の確認" }, { "Show Details", "詳細を表示" },
	{ "Limited Time Offer", "期間限定オファー" }, { "Purchase for 1,500 Crowns", "1,500クラウンで購入" },
	{ "Crown Experience Scroll", "クラウン経験値の巻物" }, { "Glimmerstone", "グリマーストーン" },
	{ "ESO" }, { "DLC" }, { "PvP" }, { "@Nerava" }, { "PBsTranslateX" }, { "item_123" },
	{ "Glimmerstone (10)", "グリマーストーン (10)" }, { "Buy 3 Glimmerstones", "グリマーストーンを3個購入" },
	{ "Purchase Glimmerstone for 500 Crowns", "グリマーストーンを500クラウンで購入" },
	{ "Purchase for |t16:16:coin.dds|t1,000", "|t16:16:coin.dds|t1,000で購入" },
	{ "Glimmerstone: 1,000 Crowns", "グリマーストーン: 1,000クラウン" },
	{ "https://example.org/Buy" }, { "www.example.com" }, { "/pbtrx ui on" }, { "1,500" }, { "購入済み" }, { "Purchase <<1>>" },
})
local story = fixture("ZO_InteractWindow_Gamepad", {
	{ "Talk to Abnur Tharn.", "アブナー・サルンと話す。" }, { "Goodbye.", "さようなら。" },
	{ "Talk to Nerava Drelas.", "ネラヴァ・ドレラスと話す。" }, { "Talk to Razum-dar.", "ラズム・ダーと話す。" },
	{ "I met Nerava Drelas in Balmora.", "バルモラでネラヴァ・ドレラスに会いました。" },
	{ "Talk to Quen'Thara.", "クウェンサラと話す。" },
	{ "I found a glimmerstone.", "グリマーストーンを見つけました。" },
	{ "I need your help. What do you need?", "あなたの助けが必要です。 何が必要ですか？" },
})
local paragraph = string.rep("I need your help. ", 45) .. "\r\n日本語の段落です。\nTalk to Abnur Tharn."
local translated = string.rep("あなたの助けが必要です。 ", 45) .. "\r\n日本語の段落です。\nアブナー・サルンと話す。"
local journal = fixture("ZO_QuestJournal", {
	{ "Find Queen Ayrenn in Balmora.", "バルモラでアイレン女王を探す。" },
	{ "Return to Vulkhel Guard", "ヴルケル・ガードに戻る" }, { paragraph, translated },
	{ "Collect 3 Iron Ingots", "鉄のインゴットを3個集める" }, { "Defeat 5 Skeletons", "スケルトンを5体倒す" },
	{ "Talk to the guard: 0/1", "衛兵と話す: 0/1" }, { "Where is Abnur Tharn?", "アブナー・サルンはどこですか？" },
	{ "Find |cffffffNerava Drelas|r in Balmora.", "バルモラで|cffffffネラヴァ・ドレラス|rを探す。" },
})
journal[3]:SetText(paragraph .. " He is here.")
now = now + 1001
TickUpdates()
journal[3]:SetText("次のクエスト")
runPass()
check(journal[3].text, "次のクエスト")

-- The two visible pages are windows onto the same translated text.
local book = New(GuiRoot, CT_CONTROL, nil, "ZO_LoreReader")
local function page()
	return { body = New(book, CT_LABEL, paragraph), SetVerticalScroll = function(self, y) self.scroll = y end }
end
LORE_READER = {
	title = New(book, CT_LABEL, "Glimmerstone"), titleText = "Glimmerstone", bodyText = paragraph,
	firstPage = page(), secondPage = page(), pageGrouping = 3, numPagesPerGrouping = 2, pageHeight = 100,
	secondPageAdditionalOffset = 80,
}
function LORE_READER:LayoutText()
	self.firstPage.body:SetText(self.bodyText)
	self.secondPage.body:SetText(self.bodyText)
	self.title:SetText(self.titleText)
	self.maxPageGroupings = self.bodyText == paragraph and 3 or 2
end
function LORE_READER:UpdatePagingButtons() self.updated = true end
runPass()
check(LORE_READER.firstPage.body.text, translated)
check(LORE_READER.secondPage.body.text, translated)
check(LORE_READER.title.text, "グリマーストーン")
check(LORE_READER.bodyText, paragraph)
check(LORE_READER.updated, true)
check(LORE_READER.firstPage.scroll, 200)
check(LORE_READER.secondPage.scroll, 280)

-- A subtitle event is processed even during the idle time between ordinary scans.
local subtitle = New(nil, CT_LABEL, "")
function subtitle:GetTextWidth() return #self.text end
local background = { SetWidth = function(self, width) self.width = width end }
ZO_SUBTITLE_MANAGER = { messageText = subtitle, messageBackground = background }
local function speak(text, expected)
	subtitle:SetText(text)
	Fire(EVENT_SHOW_SUBTITLE, 1, "Guard", text)
	TickUpdates()
	check(subtitle.text, expected)
	check(background.width, #expected)
end
speak("Guard: |cffffffI need your help.|r", "衛兵: |cffffffあなたの助けが必要です。|r")
speak("Nerava Drelas: |cffffffI need your help.|r", "ネラヴァ・ドレラス: |cffffffあなたの助けが必要です。|r")
speak("What do you need?", "何が必要ですか？")
speak("衛兵: |cffffffI need your help.|r", "衛兵: |cffffffあなたの助けが必要です。|r")
-- Styled objects are also used by menus, even without an active scene.
for _, parent in ipairs({controls.ZO_GamepadAddOnManager, controls.ZO_GuildRoster, header,
	New(right, CT_CONTROL, nil, "ZO_AddOnManagerList"), New(right, CT_CONTROL, nil, "GuildMemberDetails")}) do
	local row = New(parent, CT_LABEL)
	ZO_TooltipStyledObject:FormatLabel(row, "Iron Sword")
	check(row.text, "Iron Sword")
	runPass()
	check(row.writes, 1)
end
local detached = New(nil, CT_LABEL)
ZO_TooltipStyledObject:FormatLabel(detached, "Bound Item")
check(detached.text, "Bound Item")
local tip = New(right, CT_LABEL)
local sceneName = "gamepad_inventory"
SCENE_MANAGER = { GetCurrentScene = function() return { GetName = function() return sceneName end } end }
-- The player, party and leader pins share anonymous rows with other map
-- tooltips. Use names that the translator would otherwise recognize.
do
	local map = New(GuiRoot, CT_CONTROL, nil, "ZO_MapLocationTooltipTopLevel_Gamepad")
	local label = New(map, CT_LABEL, "Iron Sword")
	local keyboard = New(New(GuiRoot, CT_CONTROL, nil, "ZO_MapLocationTooltipTopLevel"), CT_LABEL, "Glimmerstone")
	local quest = New(New(GuiRoot, CT_CONTROL, nil, "ZO_MapQuestDetailsTooltipTopLevel"), CT_LABEL, "Bound Item")
	local marker = New(New(right, CT_CONTROL, nil, "ExamplePlayerMarker1"), CT_LABEL, "Iron Sword")
	local current = New(right, CT_LABEL, "Iron Sword")
	sceneName = "gamepad_worldMap"
	ZO_TooltipStyledObject:FormatLabel(label, "|cffffffIron Sword|r")
	runPass()
	check(label.writes, 1)
	check(keyboard.writes, 0)
	check(current.writes, 0)
	check(initial.text, "Bound Item")
	check(quest.text, "譲渡不可のアイテム")
	check(objective.text, "ネラヴァ・ドレラスと話す。")

	MAP_PIN_TYPE_PLAYER, MAP_PIN_TYPE_GROUP, MAP_PIN_TYPE_GROUP_LEADER, MAP_PIN_TYPE_PING = 3, 4, 5, 6
	local pins, pin = {}, {}
	function pin:GetPinType() return self.kind end
	local other = { GetPinType = function() return 7 end }
	local manager = { GetFoundTooltipMouseOverPins = function() return pins end }
	ZO_WorldMap_GetPinManager = function() return manager end
	pins = {other}
	runPass()
	check(label.text, "|cffffff鉄の剣|r")
	check(keyboard.text, "グリマーストーン")
	check(current.text, "鉄の剣")
	check(initial.text, "譲渡不可のアイテム")
	local pending = New(map, CT_LABEL)
	local source = ("Bound Item\n"):rep(60)
	ZO_TooltipStyledObject:FormatLabel(pending, source)
	pins = {other, pin}
	pin.kind = MAP_PIN_TYPE_PLAYER
	runPass()
	check(label.text, "|cffffffIron Sword|r")
	check(pending.text, source)
	check(keyboard.text, "Glimmerstone")
	check(current.text, "Iron Sword")
	check(initial.text, "Bound Item")
	for _, scene in ipairs({"worldMap", "gamepad_worldMap"}) do
		sceneName = scene
		for _, kind in ipairs({MAP_PIN_TYPE_PLAYER, MAP_PIN_TYPE_GROUP, MAP_PIN_TYPE_GROUP_LEADER, MAP_PIN_TYPE_PING}) do
			pin.kind = kind
			ZO_TooltipStyledObject:FormatLabel(current, "Glimmerstone")
			ZO_TooltipStyledObject:FormatLabel(initial, "Iron Sword")
			ZO_TooltipStyledObject:FormatLabel(label, "Bound Item")
			check(current.text, "Glimmerstone")
			check(initial.text, "Iron Sword")
			check(label.text, "Bound Item")
			runPass()
			check(current.text, "Glimmerstone")
			check(initial.text, "Iron Sword")
			check(label.text, "Bound Item")
			check(quest.text, "譲渡不可のアイテム")
		end
	end
	pins = {}
	runPass()
	check(label.text, "Bound Item")
	ZO_WorldMap_GetPinManager = function() error("unavailable") end
	runPass()
	check(initial.text, "Iron Sword")
	check(label.text, "Bound Item")
	-- The HUD can still contain the map in a minimap add-on.
	sceneName, pins = "hud", {pin}
	pin.kind = MAP_PIN_TYPE_GROUP
	ZO_WorldMap = controls.ZO_WorldMap
	ZO_WorldMap_GetPinManager = function() return manager end
	ZO_TooltipStyledObject:FormatLabel(initial, "Iron Sword")
	runPass()
	check(initial.text, "Iron Sword")
	ZO_WorldMap = nil
	ZO_WorldMap_GetPinManager = nil
	sceneName = "gamepad_inventory"
	runPass()
	check(current.text, "グリマーストーン")
	check(initial.text, "鉄の剣")
	check(marker.writes, 0)
	check(label.text, "Bound Item")
end
-- Name controls may have extra suffixes or unnamed descendants. Reuse
-- a translated tooltip as a player row without changing its current text.
do
	local identity = {}
	for _,name in ipairs({"PlayerNameLabel1","Character_NameText","OnlineID","OnlineIdLabel",
		"AccountNameValue","PSN_ID","DisplayNameRow","GamerTag","UnitName","UserIDText"}) do
		local parent=New(right, CT_CONTROL, nil, "Example"..name)
		local entry=New(parent, CT_LABEL, "Iron Sword")
		identity[#identity+1]=entry
		ZO_TooltipStyledObject:FormatLabel(entry,"Iron Sword")
		check(entry.text,"Iron Sword")
	end
	local owner=New(right, CT_CONTROL)
	local person=New(owner,CT_LABEL,"Iron Sword")
	local other=New(owner,CT_LABEL,"Bound Item")
	local cached=New(right,CT_LABEL,"Silver Sword")
	runPass()
	check(person.text,"鉄の剣")
	check(cached.text,"銀の剣")
	for _,entry in ipairs(identity) do check(entry.writes,1) end
	owner.data={onlineId="Iron Sword"}
	Fire(EVENT_CHAT_MESSAGE_CHANNEL,CHAT_CATEGORY_PARTY,"Silver Sword","hi",false,"@Example")
	runPass()
	check(person.text,"Iron Sword")
	check(other.text,"譲渡不可のアイテム")
	check(cached.text,"Silver Sword")
	owner.data=nil
	ZO_TooltipStyledObject:FormatLabel(person,"Iron Sword")
	check(person.text,"鉄の剣")
	ZO_TooltipStyledObject:FormatLabel(person,"Silver Sword")
	check(person.text,"Silver Sword")
end

local pooled = New(right, CT_LABEL, "Item Avg: 679")
local long = New(right, CT_LABEL)
local raw = ("Bound Item\n"):rep(60)
runPass()
check(pooled.text, "平均価格: 679")
ZO_TooltipStyledObject:FormatLabel(tip, "Bound Item")
check(tip.text, "譲渡不可のアイテム")
ZO_TooltipStyledObject:FormatLabel(long, raw)
pooled:SetText("Iron Sword")
-- A recycled long label can leave the tooltip even without a scene change.
local recycled = New(right, CT_LABEL)
ZO_TooltipStyledObject:FormatLabel(recycled, raw)
table.remove(right.children)
recycled.parent = controls.ZO_GamepadGuildRoster
TickUpdates()
for _, scene in ipairs({"gamepad_addon_manager", "AddOnMenu_Console", "gamepad_guild_roster", "guildRoster",
	"guildMembers", "gamepad_friends", "gamepad_social", "groupFinder", "gamepad_settings"}) do
	sceneName = scene
	ZO_TooltipStyledObject:FormatLabel(pooled, "Iron Sword")
	check(pooled.text, "Iron Sword")
	runPass()
	check(pooled.text, "Iron Sword")
	check(long.text, raw)
	check(recycled.text, raw)
	check(tip.text, "Bound Item")
	check(objective.text, "ネラヴァ・ドレラスと話す。")
end
long:SetText("")
for _, scene in ipairs({"gamepad_inventory", "gamepad_guild_store", "gamepad_text_chat"}) do
	sceneName = scene
	ZO_TooltipStyledObject:FormatLabel(tip, "Bound Item")
	check(tip.text, "譲渡不可のアイテム")
	pooled:SetText("Item Range: 131 - 7,000")
	runPass()
	check(pooled.text, "価格帯: 131 - 7,000")
end
SCENE_MANAGER = nil
-- A single tooltip can present the same string as a slot and as loot.
-- Changes of role must not leak through the per-line cache.
local slotLabel = New(right, CT_LABEL, nil, "ZO_GamepadTooltipEquipmentSlotLabel")
for _=1,2 do
	ZO_TooltipStyledObject:FormatLabel(tip, "Chest")
	ZO_TooltipStyledObject:FormatLabel(slotLabel, "Chest")
	check(tip.text, "宝箱")
	check(slotLabel.text, "胴装備")
end
local look = "胴装備の外見を〈絹のくつろぎ〉スタイルに変更できる。"
local availability = "イベント「ハートウィーク」の開催期間中に、「マーラの小包」またはイベント商人の支配人から入手できる。"
local wrapped = "An Outfit look for chests in the\nSilken Leisure style.\n\n"..
	"Acquired from Mara's Parcels, and\nfrom the Impresario, during the\nHearts Week live event."
for _, pair in ipairs({
	{ "SILKEN LEISURE JERKIN\n\n"..wrapped, "〈絹のくつろぎ〉のジャーキン\n\n"..look.."\n\n"..availability },
	{ "|cFFFFFF"..wrapped.."|r", "|cFFFFFF"..look.."\n\n"..availability.."|r" },
	{ (wrapped:gsub("\n","\r\n")), look.."\r\n\r\n"..availability },
	{ "Buy\n\nBound Item\nItem Avg: 100", "購入\n\n譲渡不可のアイテム\n平均価格: 100" },
	{ "Bound Item", "譲渡不可のアイテム" },
	{ "A tiny statue of a sleeping dragon.", "眠るドラゴンの小さな像。" },
	{ "Instantly restores |cFFFFFF1,800|r Health and grants immunity to snares for |cffffff4|r seconds.",
		"即座に体力を|cFFFFFF1,800|r回復し、|cffffff4|r秒間移動速度低下を無効化する。" },
	{ "|cFFFFFF(3 items) Adds 765 Maximum Health|r", "|cFFFFFF(3アイテム) 最大体力を765追加|r" },
	{ "This |cFFFFFFsilver ring|r once belonged to a famous mage.", "この|cFFFFFF銀の指輪|rはかつて名高い魔術師のものだった。" },
	{ "|cFFFFFFBOUND ITEM|r", "|cFFFFFF譲渡不可のアイテム|r" },
	{ "Bound Item\nThis ring once belonged to\nan old sailor.\n\nItem Avg: 679",
		"譲渡不可のアイテム\nこの指輪はかつて年老いた船乗りのものだった。\n\n平均価格: 679" },
	{ "Binds on Equip", "装備すると譲渡不可" }, { "Binds on Pickup", "入手すると譲渡不可" },
	{ "Item Avg: 679g", "平均価格: 679g" },
	{ "Item Range: 127 – 1,011G", "価格帯: 127 – 1,011G" },
	{ "Item Avg", "平均価格" }, { "Item Range", "価格帯" },
	{ "Item Avg: |cFFD700679|r", "平均価格: |cFFD700679|r" },
	{ "|cFFFFFFItem Avg:|r |cFFFF001,415|r", "|cFFFFFF平均価格:|r |cFFFF001,415|r" },
	{ "Item Range: |cFFD700127 - 1,011|r", "価格帯: |cFFD700127 - 1,011|r" },
	{ "Item Range: |cFFD700131|r - |cFFD7007,000|r", "価格帯: |cFFD700131|r - |cFFD7007,000|r" },
	{ "Exact Avg: 1,609", "同条件の平均価格: 1,609" },
	{ "Exact Range: 683 - 2,990", "同条件の価格帯: 683 - 2,990" },
	{ "Range: 28 meters", "射程: 28メートル" },
	{ "Duration: 2.5 seconds", "持続時間: 2.5秒" },
	{ "Restores |cffffff1,234|r Health over |cffffff5|r seconds.", "|cffffff5|r秒間、体力を|cffffff1,234|r回復する。" },
	{ "Increases your Max Health by |cFFFFFF10|r% for 20 seconds.", "20秒間、最大体力が|cFFFFFF10|r%増加する。" },
	{ "(2 items) Adds |cffffff657|r Critical Chance", "(2アイテム) クリティカル率を|cffffff657|r追加" },
	{ "Deals |cffff002,345|r Flame Damage.", "|cffff002,345|rの炎ダメージを与える。" },
	{ "You receive |H1:item:3|h[Iron Sword]|h.", "|H1:item:3|h[Iron Sword]|hを受け取ります。" },
	{ "|cFFFFFFBuy|r\n|c123abcSell|r", "|cFFFFFF購入|r\n|c123abc売却|r" },
	{ "Health: |cffff00100" }, { "Buy |H1:item:3|hName" }, { "Show |t16:16:bad.dds" },
}) do
	ZO_TooltipStyledObject:FormatLabel(tip, pair[1])
	check(tip.text, pair[2] or pair[1])
end
local longTooltip = (wrapped.."\n\n"):rep(4)
ZO_TooltipStyledObject:FormatLabel(tip, longTooltip)
runPass()
check(tip.text, (look.."\n\n"..availability.."\n\n"):rep(4))
check(hooks, 2)
command("ui off")
check(tip.text, longTooltip)
check(slotLabel.text, "Chest")
check(LORE_READER.firstPage.body.text, paragraph)
check(LORE_READER.secondPage.body.text, paragraph)
check(LORE_READER.title.text, "Glimmerstone")
check(item.text, "Iron Sword")
check(tile.title.text, "Aetherius Crate (15)")
check(heading.text, "AETHERIUS CRATE (15)")
check(body.text, description)
product:SetTitle("Aetherius Crate (4)")
check(tile.title.text, "Aetherius Crate (4)")
check(story[3].text, "Talk to Nerava Drelas.")
check(subtitle.text, "衛兵: |cffffffI need your help.|r")
check(background.width, #subtitle.text)
ZO_TooltipStyledObject:FormatLabel(tip, "Iron Sword")
check(tip.text, "Iron Sword")
subtitle:SetText("What do you need?")
Fire(EVENT_SHOW_SUBTITLE, 1, "Guard", subtitle.text)
TickUpdates()
check(subtitle.text, "What do you need?")
command("ui on")
check(hooks, 2)
addon:StoreUserWord("nerava drelas", "n:ネラヴァ先生")
runPass()
check(story[3].text, "ネラヴァ先生と話す。")
addon:DeleteUserWord("nerava drelas")
runPass()
check(story[3].text, "ネラヴァ・ドレラスと話す。")
check(addon.stats.seen, 0)

-- Windows much wider than the per-update budget must eventually be covered.
local wide = New(grid, CT_CONTROL)
for i = 1, 500 do New(wide, CT_LABEL, "Map") end
now = now + 1001
TickUpdates()
check(wide.children[500].text, "Map")
runPass()
check(wide.children[500].text, "マップ")
command("ui off")
check(wide.children[500].text, "Map")
checkExcluded()
check(GuiRoot.visited, nil)
print("UI translation (" .. language .. "): PASS")
