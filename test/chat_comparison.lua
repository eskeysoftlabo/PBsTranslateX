-- Reference translations are one possible rendering, not a complete grading rubric.
-- lua test/chat_comparison.lua [dev|audit|field|review|final] [dump]
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
ADDON_DIR = here .. "/.."
dofile(ADDON_DIR .. "/test/harness.lua")
local T = PBsTranslateX
local counts = {}
local function normalized(s)
	s = T.Lower(s):gsub("[ ,.?!]", "")
	for _, mark in ipairs({ "、", "。", "？", "！", "・" }) do s = s:gsub(mark, "") end
	return s
end
local function compare(id, set, category, direction, text, reference)
	T.SetCyrodiilPriority(direction == "pvp")
	local got, unknown
	if direction == "ja" then
		local en, missing = T.TranslateJaToEn(text)
		got, unknown = en, #missing
	else
		local ja, stats = T.Translate(text)
		got, unknown = ja, stats.unknown
	end
	assert(T.IsValidUTF8(got), text)
	if arg[2] == "dump" then
		print(table.concat({id, set, category, direction, text, reference, got, unknown}, "\t"))
		return
	end
	for _, key in ipairs({set, set .. "/" .. category, set .. "/" .. (direction == "ja" and "ja-en" or "en-ja")}) do
		local c = counts[key] or {total=0, exact=0, unknown=0}
		counts[key] = c
		c.total = c.total + 1
		if unknown > 0 then c.unknown = c.unknown + 1 end
		if normalized(reference) == normalized(got) then c.exact = c.exact + 1 end
	end
end
local id, selected = 0, 0
for line in io.lines(here .. "/data/chat_reference.tsv") do
	if line:sub(1, 1) ~= "#" then
		local set, category, direction, text, reference = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)$")
		assert(reference, line)
		id = id + 1
		if not arg[1] or set == arg[1] then
			selected = selected + 1
			compare(id, set, category, direction, text, reference)
		end
	end
end
assert(selected > 0, "No examples found for the requested set")
local keys = {}
for key in pairs(counts) do keys[#keys + 1] = key end
table.sort(keys)
for _, key in ipairs(keys) do
	local c = counts[key]
	print(("%-14s %d/%d normalized matches, %d with unrecognized words"):format(key, c.exact, c.total, c.unknown))
end
