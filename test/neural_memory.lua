-- Loading the real model on a console: one pool of memory for all add-ons, and no second chance.
-- lua test/neural_memory.lua
if jit then jit.off() end             -- compiled traces make the collector's timing, and so the peak, differ from run to run
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
ADDON_DIR = here .. "/.."
WITH_NEURAL = "all"
local failed, passed = 0, 0
local function check(name, ok, detail)
	if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. name .. "  " .. tostring(detail)) end
end
local clock, others, capacity = 0, 40, 100
local function Heap() return collectgarbage("count") / 1024 end
function GetTotalUserAddOnMemoryPoolUsageMB() return others + Heap() end
function GetTotalUserAddOnMemoryPoolCapacityMB() return capacity end
local clear = nil
local function Start()
	PBsTranslateX, PBS_TRANSLATE_X = nil, nil
	collectgarbage("collect")
	dofile(ADDON_DIR .. "/test/harness.lua")
	function GetGameTimeMilliseconds() return clock + os.clock() * 1000 end
	return PBsTranslateX, PBS_TRANSLATE_X, PBsTranslateX.Neural, PBsTranslateX.NeuralQueue
end
local peak = 0
local function Frames(n, till)
	for i = 1, n do
		clock = clock + 12; TickUpdates()
		peak = math.max(peak, Heap())
		if till and till() then return i end
	end
	return n
end
local function Said(text) for _, line in ipairs(ChatWindow) do if line:find(text, 1, true) then return true end end return false end

-- never loaded here before: a login does not touch the model, whatever is said in chat
local T, addon, N, Q = Start()
check("all parts present", N.Available())
Fire(EVENT_PLAYER_ACTIVATED)
ClearChat(); Speak(CHAT_CATEGORY_PARTY, "@A", "the healer left so we need a replacement")
check("rules answer at once", #ChatWindow == 2, #ChatWindow)
check("nothing loaded", N.model == nil and #Q.jobs == 0)
ClearChat(); Frames(3)
check("a login says how to load it", #ChatWindow == 1 and Said("/pbtrx neural on"), table.concat(ChatWindow, "\n"))
check("and still loads nothing", N.model == nil and #Q.jobs == 0 and N.Available())

-- too little room: refused before anything is unpacked
others = capacity - Heap() - N.NEED + 5
ClearChat(); SLASH_COMMANDS["/pbtrx"]("neural on")
check("refused", Said("Not enough add-on memory"), table.concat(ChatWindow, "\n"))
check("not begun", N.model == nil and #Q.jobs == 0 and N.Available())
check("not remembered as good", addon.sv.neuralProven == nil)

-- asked for: every stage is announced, and it is remembered
others = 20; collectgarbage("collect"); peak = Heap(); local before = Heap()
ClearChat(); SLASH_COMMANDS["/pbtrx"]("neural on")
local frames = Frames(5000, function() return N.model and not addon.neuralLoading end)
for i = 1, 3 do check("stage " .. i, Said("Loading " .. i .. "/3"), table.concat(ChatWindow, "\n")) end
check("ready", Said("is ready"), table.concat(ChatWindow, "\n") .. tostring(Q.lastError))
check("remembered", addon.sv.neuralProven ~= nil)
check("loading spread over frames", frames > 15, frames)
check("loading peak", peak - before < 13, peak - before)
check("search width untouched by loading", Q.width == 3, Q.width)
local loadPeak = peak - before
collectgarbage("collect"); collectgarbage("collect")
check("model settles", Heap() - before < 11, Heap() - before)
-- twelve different lines: a bare number at the end, as here before, is not a sentence anyone types
local roles, moments = { "healer", "tank", "dps" }, { "pull", "boss", "fight", "trial" }
for i = 1, 12 do
	ClearChat(); Speak(CHAT_CATEGORY_PARTY, "@A", "the " .. roles[(i - 1) % 3 + 1] .. " left so we need a replacement before the next " .. moments[(i - 1) % 4 + 1])
	Frames(2000, function() return #ChatWindow >= 2 end)
end
check("translated by the model", addon.neuralStats.used >= 10, addon.neuralStats.used)
check("peak while translating", peak - before < 22, peak - before)
print(("loading peak +%.1f MB in %d frames, translating peak +%.1f MB, settled +%.1f MB"):format(loadPeak, frames, peak - before,
	(collectgarbage("collect") and 0 or 0) + Heap() - before))

-- a line given up half way leaves the encoder's shared tables half filled: the next must not notice
do
	local line, budget = "someone please open the gate before the next pull", N.budget
	N.budget = math.huge
	local whole, sure = N.Translate(line, 3)
	for _, steps in ipairs({ 5, 40, 90 }) do
		local thread = coroutine.create(function() return N.Translate("we need more healers for the raid tonight", 3) end)
		for _ = 1, steps do N.budget = 12000; coroutine.resume(thread) end
		N.budget = math.huge
		local again, sureAgain = N.Translate(line, 3)
		check("same after a line dropped at step " .. steps, again == whole and sureAgain == sure, again)
	end
	N.budget = budget
end

-- the other add-ons grow until almost nothing is left: the model goes, the rules answer
collectgarbage("collect"); collectgarbage("collect")
others = capacity - Heap() - 3
ClearChat(); Speak(CHAT_CATEGORY_PARTY, "@A", "someone please open the gate for me")
Frames(2000, function() return #ChatWindow >= 2 end)
check("model given up", N.model == nil and N.dropped ~= nil, N.dropped)
check("line still answered", #ChatWindow == 2, #ChatWindow)
ClearChat(); Speak(CHAT_CATEGORY_PARTY, "@A", "someone please open the gate for me")
check("then the rules at once", #ChatWindow == 2, #ChatWindow)
SLASH_COMMANDS["/pbtrx"]("neural")

-- next login on the same console: loads by itself, after a pause
local store = SavedStore
others = 20; local proven = addon.sv.neuralProven
T, addon, N, Q = Start()
addon.sv.neuralProven = proven
ClearChat(); Fire(EVENT_PLAYER_ACTIVATED)
check("planned", UpdateHandlers.PBsTranslateXNeuralStart ~= nil)
check("not yet", N.model == nil and #Q.jobs == 0)
-- memory runs out half way: stop, let go of everything
Frames(4)                             -- the stand-in client runs every timer at every tick
check("loading has begun", #Q.jobs == 0 and N.model == nil and next(UpdateHandlers) ~= nil and addon.neuralLoading)
others = capacity - Heap() - N.SPARE + 1
Frames(3000, function() return N.dropped end)
check("stopped half way", N.dropped ~= nil and N.model == nil and T.NeuralData == nil, N.dropped)
collectgarbage("collect")
check("the outcome is said once", #ChatWindow == 1 and Said("could not be loaded"), table.concat(ChatWindow, "\n"))
ClearChat()
Speak(CHAT_CATEGORY_PARTY, "@A", "someone please open the gate for me")
check("rules carry on", #ChatWindow == 2, #ChatWindow)

-- a login that goes well says so in one line, one without room says why
for _, case in ipairs({ { 20, "is ready" }, { 90, "Not enough add-on memory" } }) do
	T, addon, N, Q = Start()
	addon.sv.neuralProven, others = proven, 20
	ClearChat(); Fire(EVENT_PLAYER_ACTIVATED)
	others = case[1]
	Frames(5000, function() return #ChatWindow > 0 end)
	check("login: " .. case[2], #ChatWindow == 1 and Said(case[2]), table.concat(ChatWindow, "\n"))
end
others = 20

-- a file that did not run: the model is not touched
T, addon, N, Q = Start()
addon.sv.neuralProven = proven
T.NeuralData.parts = T.NeuralData.parts - 1
check("incomplete data is seen", not N.Available() and not addon:NeuralOn())
ClearChat(); SLASH_COMMANDS["/pbtrx"]("neural on")
check("and reported", Said("could not be loaded"), table.concat(ChatWindow, "\n"))
print(("neural memory: %d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
