-- The neural translator with its real weights: loading, names and numbers, speed and memory.
-- lua test/neural_model.lua
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
ADDON_DIR = here .. "/.."
WITH_NEURAL = "all"
collectgarbage("collect")
local before = collectgarbage("count")
dofile(ADDON_DIR .. "/test/harness.lua")
local T, N = PBsTranslateX, PBsTranslateX.Neural
local failed, passed = 0, 0
local function check(name, ok, detail)
	if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. name .. "  " .. tostring(detail)) end
end
local longest = 0
local function Run(text)
	local start = os.clock()
	local thread, ja, confidence, missing = coroutine.create(function() return N.Translate(text) end)
	local ok
	repeat
		N.budget = T.NeuralQueue.SLICE
		local slice = os.clock()
		ok, ja, confidence, missing = coroutine.resume(thread)
		if N.model then longest = math.max(longest, os.clock() - slice) end
		if not ok then error(ja) end
	until coroutine.status(thread) == "dead"
	return ja, confidence, missing, os.clock() - start
end
Run("hi")
collectgarbage("collect")
local loaded = (collectgarbage("count") - before) / 1024

-- What must survive: numbers, names, and a well-formed line whatever comes in.
for _, case in ipairs({
	{ "we need 3 more people", "3" }, { "it costs 450k", "45万" }, { "the raid starts at 20:30", "20時30分" },
	{ "they are attacking chalman", "チャルマン" }, { "meet me in vivec city", "ヴィベク" },
}) do
	local ja, _, missing = Run(case[1])
	check(case[1], ja and ja:find(case[2], 1, true) and missing == 0, ja)
end
-- ESO terms and words with several senses: the sense that belongs in chat.
for _, case in ipairs({
	{ "he stealthed away before i could finish him", "隠密" }, { "im bad at lockpicking", "鍵開け" },
	{ "this set gives major courage", "勇気(強)" }, { "we are missing minor breach on the boss", "侵害(弱)" },
	{ "my ring dropped in infused", "注入" }, { "i want to change my race", "種族" },
	{ "the power went out during the trial", "停電" }, { "i need more stamina regen", "スタミナ回復速度" },
}) do
	local ja = Run(case[1])
	check(case[1], ja and ja:find(case[2], 1, true), ja)
end
-- A line that says the same thing twice is a garbled one; ordinary repetition is not.
for _, case in ipairs({
	{ "敵を引き付ける間、敵を引き付けてください", true }, { "回復装備を着て、回復装備を着てください", true },
	{ "待ってください。待ってください", false }, { "右へ行ってください。それから待ってください", false },
	{ "⟦P1⟧から⟦P1⟧へ行きます", false }, { "ヒーラーが2人、タンクが1人います", false }, { "", false }, { "\255\228", false },
}) do check("says it twice: " .. case[1], N.Stutters(case[1]) == case[2], N.Stutters(case[1])) end

math.randomseed(7)
local words = {}
for w in ("the a we you they enemy keep gold sell buy heal tank wait never if because 12 3k @x ??? !! ... :) é ü 日本 lol xd"):gmatch("%S+") do words[#words + 1] = w end
local seconds, count = 0, 60
for i = 1, count do
	local line = {}
	for j = 1, math.random(1, i % 10 == 0 and 60 or 14) do line[j] = words[math.random(#words)] end
	local ja, _, _, spent = Run(table.concat(line, " "))
	seconds = seconds + spent
	check("well-formed UTF-8", ja == nil or T.IsValidUTF8(ja), ja)
	check("no marks left", ja == nil or not ja:find("⟦", 1, true), ja)
end
collectgarbage("collect")
local after = (collectgarbage("count") - before) / 1024
check("memory under 28 MB with the whole add-on", after < 28, after)
-- What stays is the working space of the longest line, at most N.KEEP vectors; LuaJIT's own
-- compiled traces come and go by about 1 MB.
check("memory does not grow", after - loaded < (jit and 3 or 1.8), after - loaded)
print(("%d passed, %d failed; add-on with model %.1f MB, %.3f s a line, longest slice %.1f ms"):format(
	passed, failed, after, seconds / count, longest * 1000))
os.exit(failed == 0 and 0 or 1)
