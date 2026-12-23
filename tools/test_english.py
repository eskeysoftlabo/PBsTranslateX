"""Replay synthetic teachers and unseen combinations through the ESO chat path.
Run from the add-on root: python3 tools/test_english.py [--lua luajit]
"""
import argparse
from collections import Counter
from itertools import product
import random
import re
import subprocess
import sys

sys.dont_write_bytecode = True
from distill_english import BASE, FRAMES, key, phrases, aligned, expand


def exercise_frames(data):
    # Same grammar, separately sampled disjoint assignments. The integration
    # fixtures below also have their own Japanese oracle outside the compiler.
    rng = random.Random(183)
    acts = [s for s in sorted(data["act"]) if not re.search(r"\b(me|us|you|your)\b", s) and data["act"][s][1]]
    for kind, source, target in FRAMES:
        if kind != "act":
            continue
        form = target[target.index("@")+1]
        for verb in rng.sample(acts, 38):
            ja = expand(data[kind][verb][0], form)
            yield "grammar", source.replace("@", verb), target.replace("@"+form, ja)


def independent():
    runs = "vSS vKA vRG vMoL vDSR vCR+0 vCR+1 vCR+2 vCR+3 vHRC vHoF vAS+1 vAS+2 vAA vSO vLC vSE nCR+0".split()
    specs = [("1t1h", 2, "タンク1人とヒーラー1人"), ("1h2dd", 3, "ヒーラー1人とDPS2人"),
             ("1t1h2dd", 4, "タンク1人とヒーラー1人とDPS2人"), ("1t 2dd",3,"タンク1人とDPS2人"),
             ("2h 4dd",6,"ヒーラー2人とDPS4人"), ("1t1h3dd",5,"タンク1人とヒーラー1人とDPS3人")]
    notes = [("kwtd pst","ギミック理解者限定、ささやいてください"),("hm pst","ハードモード、ささやいてください"),
             ("no rush","急ぎません"),("link clear pst","クリア実績をリンクしてください、ささやいてください"),
             ("fresh run pst","最初から、ささやいてください"),("hm no mic","ハードモード、マイクなし")]
    for run, (s, n, role), (note, tail) in product(runs, specs, notes):
        target = f"{run}であと{n}人募集、{role}、{tail}"
        for text in (f"{run} {s}", f"{s} {run}"):
            lead = f"LF{n}M {text} {note}"
            yield "recruit", lead, target
            for reply, answer in (("hm?", "ハードモードですか？"), ("still open?", "まだ空きはありますか？"),
                                  ("got room?", "まだ空きはありますか？")):
                if reply == "hm?" and "hm" in note:
                    continue
                yield "dialog", lead + " > " + reply, target + " > " + answer

    filled = [("1t","タンク1人"),("1h","ヒーラー1人"),("2dd","DPS2人"),("tank and heal","タンクとヒーラー")]
    for run, (have,already), (spec,n,needed) in product(runs, filled, specs):
        yield "filled", f"need {spec} for {run} got {have}", f"{run}で{needed}募集。{already}はいます"

    roles = [("dd","DPS"),("healer","ヒーラー"),("tank","タンク")]
    for run, count, (role, ja) in product(runs, range(1,4), roles):
        if count > 2 and role != "dd":
            continue
        yield "roster", f"lfm {run} {12-count}/12 need {count}{role}", f"{run}、12人中{12-count}人。{ja}{count}人募集"

    stops = [("pull","戦闘を始め"),("go in","中に入ら"),("open the door","扉を開け"),
             ("use your ult","アルティメットを使わ"),("start","始め"),("attack the boss","ボスを攻撃し")]
    times = [("45s","45秒"),("2m","2分"),("90s","90秒"),("3mins","3分"),("30sec","30秒"),("1min","1分")]
    for (en, ja), (time, span), (action, jp) in product(roles, times, stops):
        yield "disconnect", f"{en} dc brb {time} dont {action}", f"{ja}が回線落ち。{span}で戻るので、{jp}ないでください"

    items = [("rosin","ロジン"),("kuta","クタ"),("tempering alloy","鍛造用合金"),("dreugh wax","ドレウグのワックス"),
             ("perfect roe","完璧な魚卵"),("chromium plating","クロムめっき"),("heartwood","心材"),("corn flower","ヤグルマギク")]
    for (en, ja), count, price, op, mode in product(items,[3,11,26,35,71,140],["1.7","3.2","11.8","18.25"],["WTB","WTS"],["cod","pst"]):
        verb = "買います" if op == "WTB" else "売ります"
        payment, message = ("代金引換で","") if mode == "cod" else ("","。ささやいてください")
        offer, text = f"{op} {count} {en} {price}k ea {mode}", f"{ja}を{count}個、1個{price}kで{payment}{verb}{message}"
        yield "trade", offer, text
        for reply, answer in (("hm?", "いくらですか？"), ("ea?", "1個あたりですか？")):
            yield "dialog", offer + " > " + reply, text + " > " + answer

    events = [("the tank gets here","タンクが到着する"),("everyone is here","全員が揃う"),("I'm back","私が戻る"),
              ("it's safe","安全になる"),("the healer is back","ヒーラーが戻る"),("we're all inside","全員が中に入る")]
    requests = [("join voice chat","ボイスチャットに入ってください"),("wait for the tank","タンクを待ってください"),
                ("save your ults","アルティメットを温存してください"),("stay with the group","グループから離れないでください")]
    for run, (who, member), (act, jp), (event, limit), (cmd, request) in product(runs, roles, stops, events, requests):
        yield ("long", f"If you're still short a {who}, I can join {run} after work. "
               f"Please don't {act} until {event}. Before we start, {cmd}.",
               f"まだ{member}が足りなければ、仕事が終わったら、{run}に参加できます。"
               f"{limit}まで{jp}ないでください。始める前に、{request}。")

    prerequisites = [("the tank is back", "タンクが戻って"), ("the healer is back", "ヒーラーが戻って"),
                     ("everyone is here", "全員が揃って"), ("I'm back", "私が戻って")]
    for (condition, first),(act, negative),(cmd, request) in product(prerequisites, stops, requests):
        yield ("both", f"Don't {act} until {condition} and everyone has the quest. Before we start, {cmd}.",
               f"{first}全員がクエストを受けるまで{negative}ないでください。始める前に、{request}。")

    # Two requests governed by one question. No punctuation after the condition.
    initial = [("when you're free","手が空いたら"),("before we pull","戦闘を始める前に"),
               ("before we start","始める前に"),("when you get back","戻ってきたら"),
               ("after this fight","この戦闘が終わったら"),("if you have time","時間があれば")]
    members = [("the healer","ヒーラー"),("the tank","タンク"),("my friend","私のフレンド"),
               ("our leader","うちのリーダー"),("the other healer","もう一人のヒーラー"),("the group leader","グループリーダー")]
    tasks = [("invite","を招待して"),("wait for","を待って"),("whisper","にささやきを送って"),("reinvite","を再招待して")]
    follow = [("share the quest","クエストを共有して"),("share the daily","デイリーを共有して"),
              ("share the weekly","ウィークリーを共有して"),("port to me","私のところにテレポートして"),
              ("join voice","ボイスチャットに参加して"),("check the map of deshaan","デシャーンの地図を確認して")]
    for (cond, when), (person, who), (verb, jp), (task, action), ask in product(initial, members, tasks, follow, ["can", "could"]):
        yield ("coordinated", f"{cond} {ask} you {verb} {person} and {task}?",
               f"{when}、{who}{jp}、{action}もらえますか？")

    friendly = [("Thanks for waiting for me","待ってくれてありがとう"),("You made my day","おかげで今日はいい日になりました"),
                ("Thanks for sticking around","残ってくれてありがとう"),("You're a lifesaver","本当に助かりました")]
    when = [("when you're free","手が空いたら"),("before you leave","抜ける前に"),
            ("when you get a chance","時間があるときに"),("when you get back","戻ってきたら")]
    asks = [("give me a hand with","を手伝って"),("share","を共有して"),("explain","を説明して")]
    quests = [("this quest","このクエスト"),("the daily","デイリー"),("the event quest","イベントクエスト"),
              ("the dungeon quest","ダンジョンクエスト"),("the weekly","ウィークリー")]
    for (hi,thanks),(cond,ready),(verb,action),(obj,quest) in product(friendly,when,asks,quests):
        yield "social", f"{hi}! Could you {verb} {obj} {cond}?", f"{thanks}！{ready}、{quest}{action}もらえますか？"


def examples():
    data = phrases()
    seen = {}
    for en, ja, *_ in aligned(data):
        seen[key(en)] = ja
        yield "teacher", en, ja
    for line in (BASE / "test/data/chat_teacher.tsv").read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        source = re.sub(r"\[[a-z]+:([^\]]+)\]", r"\1", line.split("\t")[0])
        seen.setdefault(key(source), None)
    count = Counter()
    for stream in (independent(), exercise_frames(data)):
        for category, en, ja in stream:
            normalized = key(en)
            if normalized in seen:
                continue
            seen[normalized] = ja
            count[category] += 1
            yield category, en, ja
    total = sum(count.values())
    print(f"{total} distinct non-teacher inputs ({total-count['grammar']} independently specified)")
    assert total >= 50000


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lua", default="lua")
    args = parser.parse_args()
    with subprocess.Popen([args.lua, "test/english_context.lua", "--pairs"], cwd=BASE,
                          stdin=subprocess.PIPE, text=True, encoding="utf-8") as child:
        with child.stdin:
            for row in examples():
                print(*row, sep="\t", file=child.stdin)
    sys.exit(child.returncode)
