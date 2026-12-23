-- How much of a frame the model takes: more while the game keeps its pace, less when a frame is late.
-- lua test/neural_pace.lua
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
ADDON_DIR = here .. "/.."
WITH_NEURAL = "code"
dofile(ADDON_DIR .. "/test/harness.lua")
local T, addon = PBsTranslateX, PBS_TRANSLATE_X
local N, Q = T.Neural, T.NeuralQueue
local failed, passed = 0, 0
local function check(name, ok, detail)
	if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. name .. "  " .. tostring(detail)) end
end
-- a game at 60 frames a second that needs `game` ms a frame itself; the model's work takes time too
local clock, game, need = 0, 6, 0
function GetGameTimeMilliseconds() return clock end
N.model = {}
N.Translate = function() for _ = 1, need do clock = clock + 0.4; coroutine.yield() end return "x", -0.1, 0 end
local late = 0
local function Frame()
	local start = clock
	TickUpdates()
	local busy = clock - start + game
	local length = math.ceil(busy / 16.7 - 1e-9) * 16.7
	if length > 17 then late = late + 1 end
	clock = start + length
end
local function Line(work, width)
	need = work / 0.4
	local done
	Q.Submit("x", function() done = true end, width)
	local frames = 0
	repeat Frame(); frames = frames + 1 until done or frames > 3000
	return frames
end

check("starts at 4", Q.MILLISECONDS == 4 and Q.auto)
Line(500)
check("room in the frame: takes more", Q.MILLISECONDS == Q.MOST, Q.MILLISECONDS)
check("without a late frame", late == 0, late)
local frames = Line(500)
check("a line is done in half the time", frames <= 66, frames)

-- a heavy scene leaves 5 ms
game, late = 11.5, 0
for _ = 1, 10 do Line(500) end
check("gives way", Q.MILLISECONDS <= 5, Q.MILLISECONDS)
check("few late frames", late <= 8, late)
-- and room comes back
game = 6
for _ = 1, 60 do Line(500) end
check("comes back", Q.MILLISECONDS == Q.MOST, Q.MILLISECONDS)

-- a pause between lines is not a late frame
clock = clock + 700
Line(100)
check("a pause changes nothing", Q.MILLISECONDS == Q.MOST, Q.MILLISECONDS)

-- the width follows the time a line takes, and does not stay narrow
Q.width = 1
for _ = 1, 4 do Line(1000) end
check("two seconds a line is no reason to stay at 1", Q.width == 4, Q.width)
for _ = 1, 4 do Line(2600) end
check("over four seconds narrows", Q.width == 1, Q.width)

-- the player's own number is kept as it is
SLASH_COMMANDS["/pbtrx"]("neural ms 5")
for _ = 1, 3 do Line(500) end
check("fixed", Q.MILLISECONDS == 5 and not Q.auto and addon.sv.neuralMs == 5, Q.MILLISECONDS)
SLASH_COMMANDS["/pbtrx"]("neural ms auto")
for _ = 1, 3 do Line(500) end
check("automatic again", Q.MILLISECONDS == Q.MOST and Q.auto and addon.sv.neuralMs == nil, Q.MILLISECONDS)

-- a clock that stands still within a frame: the cap holds the frame
local stopped = 0
N.Translate = function() for _ = 1, 1000 do stopped = stopped + 1; coroutine.yield() end return "x", -0.1, 0 end
Q.Submit("x", function() end)
TickUpdates()
check("cap", stopped * Q.SLICE <= Q.CAP * Q.MOST + Q.SLICE, stopped)

-- why the rules' line was shown
local function Why(...) return (select(3, T.NeuralChoose(...))) end
check("lost", Why("a b", "r", {}, "x", -0.1, 1) == "name or number lost")
check("unsure", Why("i am here", "r", {}, "x", -2, 0) == "unsure -2.00")
check("too long", Why("a", "r", {}, nil, "too long") == "too long")
check("taken", select(2, T.NeuralChoose("i am here", "r", {}, "ここにいます", -0.1, 0)) == true)
print(("neural pace: %d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
