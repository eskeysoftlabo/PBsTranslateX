-- Digits and signs that stand for words, and keep names cut down to two letters.
ADDON_DIR = arg and arg[1] or "."
WITH_NEURAL = "code"
dofile(ADDON_DIR .. "/test/harness.lua")
local T = PBsTranslateX
local bad, count = 0, 0
local function Is(line, expected, cyrodiil)
	T.SetCyrodiilPriority(cyrodiil ~= false)
	local got = T.Neural.Shorthand(T.KeepShorthand(line))
	count = count + 1
	if got ~= expected then bad = bad + 1; print("FAIL", line, got, expected) end
end
-- 4: "for", or a number
Is("Glademist 4 altadoon it is", "Glademist for altadoon it is")
Is("Glademist 4 our scroll plz", "Glademist for our scroll plz")
Is("If we just go 4 scroll uhh maybe just form", "If we just go for scroll uhh maybe just form")
Is("wait 4 me", "wait for me")
Is("w8 4 raid", "wait for raid")
Is("thx 4 inv", "thx for inv")
Is("wait 4 mins", "wait 4 mins")
Is("need 4 more", "need 4 more")
Is("lf 4 dps", "lf 4 dps")
Is("4 ep at chal", "4 ep at chal")
Is("chal 4 ep", "chal 4 ep")
Is("wts 4 motifs", "wts 4 motifs")
Is("rank 4", "rank 4")
Is("4", "4")
Is("lf4m", "lf4m")
Is("4/4 full", "4/4 full")
-- 2: "to", "too", or a number
Is("go 2 chal", "go to chal")
Is("come 2 ram pls", "come to ram pls")
Is("we need 2 go now", "we need to go now")
Is("me 2", "me too")
Is("2 late", "too late")
Is("need 2 heals", "need 2 heals")
Is("got 2 siege", "got 2 siege")
Is("go 2 dungeons", "go 2 dungeons")
Is("2 of them", "2 of them")
Is("phase 2 starts now", "phase 2 starts now")
Is("have 2 the same", "have 2 the same")
-- <3, ima, words with a digit inside
Is("g1 fd g2 bd", "first group fd second group bd")
Is("I <3 unclaimed ep & dc keeps", "I love unclaimed ep & dc keeps")
Is("ty <3", "ty")
Is("Ima scroll junkie", "im a scroll junkie")
Is("ima log", "im gonna log")
Is("imma go roe", "im gonna go roe")
Is("b4 they flip it", "before they flip it")
Is("gr8 job m8", "great job mate")
-- gm: Fort Glademist in Cyrodiil only, and only where a place fits
Is("Gm?", "glademist?")
Is("Otw gm", "Otw glademist")
Is("gm fd or rss", "glademist fd or rss")
Is("20 ep gm", "20 ep glademist")
Is("need heals gm", "need heals glademist")
Is("gm", "gm")
Is("gm all", "gm all")
Is("gm guys going to chal", "gm guys going to chal")
Is("Otw gm", "Otw gm", false)
Is("Gm?", "Gm?", false)
-- spacing, punctuation and links stay as they are
Is("wait 4 me, pls!!", "wait for me, pls!!")
Is("(b4 reset)", "(before reset)")
Is("go 4 |H0:item:1:2|h[x]|h", "go 4 |H0:item:1:2|h[x]|h")
Is("", "")
-- the rule engine reads the spelled-out keep as well
T.SetCyrodiilPriority(true)
local ja = T.Translate("Otw gm")
count = count + 1
if not ja:find("グレイドミスト砦", 1, true) then bad = bad + 1; print("FAIL rules", ja) end
-- nicknames that are everyday words need a keep word beside them
local function Marked(line, expected)
	count = count + 1
	local _, masks = T.Neural.Prepare(line)
	if (masks.value.P1 ~= nil) ~= expected then bad = bad + 1; print("FAIL mark", line, tostring(masks.value.P1)) end
end
Marked("ash fd down", true); Marked("ash?", true); Marked("otw ash", true); Marked("Ep on dlo", true)
Marked("the ash is falling", false); Marked("fair", false); Marked("that was a fair fight", false)
print(count .. " checks, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
