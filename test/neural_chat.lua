-- The asynchronous half of the neural translator, with a stand-in for the model: order of the
-- translations, speaker names, fallback, translation-only mode, the queue's limits.
-- lua test/neural_chat.lua
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
ADDON_DIR = here .. "/.."
WITH_NEURAL = "code"             -- harness: load the Neural*.lua code, leave out weights and lists
dofile(ADDON_DIR .. "/test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X
local N, Q = T.Neural, T.NeuralQueue
local failed, passed = 0, 0
local function check(name, got, want)
	if got == want then passed = passed + 1 else
		failed = failed + 1
		print(("FAIL %s\n   got  %s\n   want %s"):format(name, tostring(got), tostring(want)))
	end
end

local clock = 0
function GetGameTimeMilliseconds() return clock end
local function Frames(n) for _ = 1, n do clock = clock + 16; TickUpdates() end end

N.model = {}                     -- "there is a model"
T.NeuralWants = function(text) return text:find("^ask") ~= nil end
T.NeuralChoose = function(_, rule, _, ja, confidence, missing)
	if ja and missing == 0 and confidence > -2 then return ja, true end
	return rule, false
end
local steps = 3
N.Translate = function(text)
	for _ = 1, steps do coroutine.yield() end
	if text:find("crash") then error("boom") end
	return "訳:" .. text, text:find("unsure") and -9 or -0.2, text:find("lost") and 1 or 0
end
Q.SLICE, Q.CAP, Q.auto = 100, 25, false   -- one resume per frame
-- the model's lines carry their own mark, the dictionary's lines the plain one
local line = function(ja) return "|c" .. addon:GetTranslationColor() .. (ja:find("訳:", 1, true) and "[JPX] " or "[JP] ") .. ja .. "|r" end
local rule = T.Translate
T.Translate = function(text, ...)
	if text:find("^ask") or text:find("^say") then return "則:" .. text, { known = 2, unknown = 0 } end
	return rule(text, ...)
end

-- the model's line comes later, and only once
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@A", "ask one")
check("original at once", ChatWindow[1], "[@A] ask one")
check("no translation yet", #ChatWindow, 1)
Frames(10)
check("one translation", #ChatWindow, 2)
check("from the model", ChatWindow[2], line("訳:ask one"))
check("used", addon.neuralStats.used, 1)

-- a rule line behind a waiting line keeps its place; a line shown late names its speaker
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@A", "ask two")
Speak(CHAT_CATEGORY_PARTY, "@B", "say three")
check("both originals", #ChatWindow, 2)
Frames(10)
check("order 1", ChatWindow[3], line("A: 訳:ask two"))
check("order 2", ChatWindow[4], line("則:say three"))
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@B", "say four")
check("rule line at once when nothing waits", ChatWindow[2], line("則:say four"))

-- a translation that lost a name, an uncertain one and a failing one fall back to the rules
for _, text in ipairs({ "ask lost", "ask unsure", "ask crash" }) do
	ClearChat()
	Speak(CHAT_CATEGORY_PARTY, "@A", text)
	Frames(10)
	check("fallback " .. text, ChatWindow[2], line("則:" .. text))
end
check("error remembered", tostring(Q.lastError):find("boom", 1, true) ~= nil, true)

-- more lines than the queue takes: nothing is lost, order holds
ClearChat()
local many = Q.MAX_WAITING + 6
for i = 1, many do Speak(CHAT_CATEGORY_ZONE, "@A", "ask " .. i) end
Frames(many * 8)
check("every line answered", #ChatWindow, many * 2)
local ordered = true
for i = 1, many do if not ChatWindow[many + i]:find(":ask " .. i .. "|r", 1, true) then ordered = false end end
check("in order", ordered, true)

-- a model that never comes back
ClearChat()
steps = 1e9
Speak(CHAT_CATEGORY_PARTY, "@A", "ask forever")
Frames(math.ceil(9000 / 16))
check("patience runs out", ChatWindow[2], line("則:ask forever"))
steps = 3
check("late counted", addon.neuralStats.late, 1)
Frames(math.ceil(Q.LIMIT / 16))
check("a stuck line is given up", tostring(Q.lastError):find("gave up", 1, true) ~= nil, true)
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@A", "ask again")
Frames(10)
check("and the next one works", ChatWindow[2], line("訳:ask again"))

-- translation-only mode: the message itself is held back, then shown once
SLASH_COMMANDS["/pbtrx"]("only on")
ClearChat()
local targets = 0
CHAT_ROUTER:RegisterCallback("TargetAddedToChannel", function() targets = targets + 1 end)
Speak(CHAT_CATEGORY_PARTY, "@A", "ask five")
check("held", #ChatWindow, 0)
Speak(CHAT_CATEGORY_PARTY, "@B", "say six")
Speak(CHAT_CATEGORY_PARTY, "@C", "こんにちは")
check("later lines wait behind it", #ChatWindow, 0)
Frames(10)
check("replaced", ChatWindow[1], "[@A] " .. line("訳:ask five"))
check("then the next", ChatWindow[2], "[@B] " .. line("則:say six"))
check("an untranslated line stays itself", ChatWindow[3], "[@C] こんにちは")
check("nothing twice", #ChatWindow, 3)
SLASH_COMMANDS["/pbtrx"]("only off")

-- the switch
SLASH_COMMANDS["/pbtrx"]("neural off")
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@A", "ask seven")
check("off: rules at once", ChatWindow[2], line("則:ask seven"))
SLASH_COMMANDS["/pbtrx"]("neural on")
check("setting saved", addon.sv.neural, true)
SLASH_COMMANDS["/pbtrx"]("probe")

-- what the model lost is listed with its reason, never cut inside a character
ClearChat(); Speak(CHAT_CATEGORY_PARTY, "@A", "ask lost " .. ("a"):rep(60) .. "ééé"); Frames(10)
ClearChat(); SLASH_COMMANDS["/pbtrx"]("neural")
local listed
for _, l in ipairs(ChatWindow) do listed = l:find("kept, ", 1, true) and l or listed end
check("listed", listed ~= nil and listed:find("ask lost", 1, true) ~= nil, true)
check("whole characters", T.IsValidUTF8(listed or "\255"), true)

-- /jpx marks the model's line as well, and a rule line stays plain
ClearChat(); SLASH_COMMANDS["/jpx"]("ask eight"); Frames(10)
check("/jpx neural mark", ChatWindow[1], line("訳:ask eight"))
ClearChat(); SLASH_COMMANDS["/jpx"]("say nine"); Frames(10)
check("/jpx plain mark", ChatWindow[1], line("則:say nine"))

-- the settings panel is only touched while it is on the screen
local panel, lib = addon.settingsControls, LibHarvensAddonSettings
PanelUpdates = 0
SLASH_COMMANDS["/pbtrx"]("neural on")
check("panel never opened: left alone", PanelUpdates, 0)
local showing = true
lib.scrollList = { GetCurrentList = function() return {} end }
lib.scene = { IsShowing = function() return showing end }
panel.selected = true
SLASH_COMMANDS["/pbtrx"]("neural on")
check("panel on the screen: refreshed", PanelUpdates, 1)
showing = false
SLASH_COMMANDS["/pbtrx"]("neural on")
check("panel closed again: left alone", PanelUpdates, 1)

-- no engine updates left running when idle
Frames(10)
check("queue timer released", UpdateHandlers["PBsTranslateXNeural"], nil)
check("patience timer released", UpdateHandlers["PBsTranslateXNeuralTimer"], nil)
print(("neural chat: %d checks, %d failed"):format(passed + failed, failed))
os.exit(failed == 0 and 0 or 1)
