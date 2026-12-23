"""English/Japanese sentence plans. The predicate slot is @ on the source side.
Its Japanese marker selects a conjugated complement appropriate to the speech act.
A leading condition and a trailing condition are different input orders.
"""
from eso_phrases import pairs

# Dictionary, te-form, polite stem, negative, potential stem, past, potential negative.
ENDINGS = {
    "s": "する して し しない でき した できない",
    "r": "る って り らない れ った れない",
    "u": "う って い わない え った えない",
    "t": "つ って ち たない て った てない",
    "i": "く って き かない け った けない",
    "k": "く いて き かない け いた けない",
    "v": "す して し さない せ した せない",
    "m": "む んで み まない め んだ めない",
    "e": "る て  ない られ た られない",
}
FORMS = "PTMNADB"
FRAMES = []


def expand(predicate, form):
    return predicate[:-1] + ENDINGS[predicate[-1]].split(" ")[FORMS.index(form)]


def patterns(kind, rows):
    for en, ja in pairs(rows):
        FRAMES.append((kind, en, ja))


REQUEST = pairs("""
could you @=@Tもらえますか;can you @=@Tもらえますか;please @=@Tください
would you be able to @=@Tもらえそうですか;can someone @=誰か@Tもらえますか
could someone @=誰か@Tもらえますか;can anyone @=誰か@Tもらえますか
i need you to @=@Tほしいです;would you mind helping me @=@Pのを手伝ってもらえますか
can you please @=お願いですから@Tください;pls @=@Tください
""")
OFFER = pairs("""
i can @=@Aます;i'll @=@Mます;i could @=@Aそうです;i should be able to @=たぶん@Aます
i can help you @=@Pのを手伝えます;i'd be happy to @=喜んで@Mます;i'll try to @=@Pようにしてみます
i can always @=いつでも@Aます;i might be able to @=@Aるかもしれません
""")
TEAM = pairs("""
we can @=@Aます;let's @=@Mましょう;we should @=@Dほうがいいです;we need to @=@P必要があります
can we @=@Tもいいですか;should we @=@Dほうがいいですか;do you want to @=一緒に@Mませんか
we could @=@Pのもありです;why don't we @=@Pのはどうですか
""")
STOP = pairs("""
don't @=@Nでください;please don't @=@Nでください;pls don't @=@Nでください
you don't have to @=@P必要はありません;you don't need to @=@P必要はありません
we don't need to @=@P必要はありません;let's not @=@Pのはやめましょう
make sure you don't @=@Nように気をつけてください
""")
for en, ja in REQUEST + OFFER + TEAM + STOP:
    FRAMES.append(("act", en, ja))

patterns("act", """
i need to @=@P必要があります;i have to @=@Nといけません;i can't @=@Aません;i won't @=@Mません
i want to @=@Mたいです;i don't want to @=@Mたくありません;i don't have to @=@P必要はありません
i'd rather not @=@Mたくありません;i'm trying to @=@Pところです;i was going to @=@Pつもりでした
i was about to @=ちょうど@Pところでした;i forgot to @=@Pのを忘れました;i didn't mean to @=わざと@Dわけではありません
i didn't know how to @=どうやって@Pのか知りませんでした;i don't know how to @=どうやって@Pのか分かりません
i don't think i can @=@Aそうにありません;i was wondering if you could @=@Tもらえないかと思っていました
i thought we were supposed to @=@Pことになっていたと思っていました
i didn't realize we had to @=@P必要があると気づきませんでした;we can't @=@Aません
we're going to @=これから@Mます;can i @=@Tもいいですか;should i @=@Dほうがいいですか
do i have to @=@Nといけませんか;do i need to @=@P必要がありますか;am i supposed to @=私が@Pんですか
is it ok if i @=@Tもいいですか;is it okay if we @=@Tもいいですか;are we supposed to @=@Pんですか
do you need me to @=私が@P必要がありますか;do you want me to @=私が@Mましょうか
want me to @=私が@Mましょうか;would it help if i @=私が@Dら助かりますか
can you help me @=@Pのを手伝ってもらえますか;can anyone help me @=誰か@Pのを手伝ってもらえますか
does anyone know how to @=どうやって@Pか分かる人はいますか;how do i @=どうやって@Pんですか
what happens if i @=@Dらどうなりますか;is there a way to @=@P方法はありますか
anyone wanna @=誰か一緒に@Mませんか;anyone want to @=誰か一緒に@Mませんか
does anyone want to @=誰か一緒に@Mませんか;looking for someone to @=@Tくれる人を探しています
lf someone to @=@Tくれる人募集;need someone to @=@Tくれる人が必要です
let me know if you want to @=@Mたければ教えてください;let me know if you need me to @=私が@P必要があれば教えてください
let me know when you can @=@Aるようになったら教えてください;make sure to @=忘れずに@Tください
don't forget to @=忘れずに@Tください;don't forget we still need to @=まだ@P必要があるのを忘れないでください
no need to @=@P必要はありません;you might want to @=@Dほうがいいかもしれません
feel free to @=遠慮なく@Tください;wait for me to @=私が@Pまで待ってください
give me a minute to @=@Pので少し待ってください;give me a sec to @=@Pので少し待ってください
sorry i couldn't @=@Aなくてごめんなさい;wish i could @=@Aたらいいのに
""")

# Compose only compatible speech acts. Moving the condition across the verb
# changes English order but leaves Japanese condition-first.
def qualify(acts, rows, position="both"):
    for lead, jp in pairs(rows):
        for verb, target in acts:
            if position != "last":
                FRAMES.append(("act", lead + ", " + verb, jp + "、" + target))
            if position != "first":
                FRAMES.append(("act", verb + " " + lead, jp + "、" + target))


qualify(REQUEST, """
when you get a chance=時間があるときに;when you're free=手が空いたら;when you're ready=準備ができたら
if you have time=時間があれば;if you don't mind=よければ;if you can=できれば
before you leave=抜ける前に;before we start=始める前に;before we pull=戦闘を始める前に
once you're done=終わったら;when you get back=戻ってきたら;after this fight=この戦闘が終わったら
""")
qualify(OFFER, """
if you still need help=まだ手伝いが必要なら;if you want=よければ;if you need me to=私がやる必要があるなら
if nobody else can=他にできる人がいなければ;if that's okay with you=それでよければ
if you don't mind waiting=待ってもらえるなら;after this run=この周回が終わったら;after work=仕事が終わったら
when i get home=家に着いたら;once i'm back=戻ったら;after dinner=夕食のあとで;after this dungeon=このダンジョンが終わったら
""")
qualify(TEAM, """
once everyone is ready=全員の準備ができたら;as soon as everyone is here=全員が揃い次第
if everyone agrees=全員が賛成なら;if we have enough time=時間が足りそうなら
if we wipe again=また全滅したら;after the next boss=次のボスを倒したら
before the reset=リセット前に;after reset=リセット後に;when the healer gets back=ヒーラーが戻ったら
if you're still around=まだいるなら;once we find a tank=タンクが見つかったら
""")
qualify(STOP, """
if you're not sure=自信がなければ;if you're not ready=準備ができていなければ
if the tank is dead=タンクが倒れていたら;if the healer is still loading=ヒーラーがまだロード中なら
while i'm away=私が離席している間は;while we're in combat=戦闘中は
if you're doing the quest=クエスト中なら;if this is your first time=初めてなら
""")
for lead, jp in pairs("""
everyone is here=全員が揃う;we're all inside=全員が中に入る;the tank gets here=タンクが到着する
i say go=私が合図する;i'm back=私が戻る;everyone is ready=全員の準備ができる;the healer is back=ヒーラーが戻る
it's safe=安全になる;the adds are dead=雑魚を倒し終わる;the boss dies=ボスを倒す
i switch characters=私がキャラを切り替える;i switch to the character that needs it=必要なキャラに切り替える
"""):
    for verb, target in STOP[:3] + REQUEST[:2]:
        FRAMES.append(("act", verb + " until " + lead, jp + "まで" + target))
    for verb, target in STOP[:3]:
        FRAMES.append(("act", "until " + lead + ", " + verb, jp + "まで" + target))

for reason, jp in pairs("""
i have to get up early tomorrow=明日は早起きしないといけない;my game crashed=ゲームが落ちた
i'm still loading=まだロード中な;i'm in combat=戦闘中な;i have to go to work=仕事に行かないといけない
my inventory is full=所持品がいっぱいな;i'm out of gold=ゴールドがない;my internet keeps cutting out=何度も回線が切れる
"""):
    for verb, target in (("i can't @", "@Aません"), ("i won't be able to @", "@Aそうにありません")):
        FRAMES.append(("act", verb+" because "+reason, jp+"ので"+target))
        FRAMES.append(("act", reason+", so "+verb, jp+"ので"+target))


# Short chat. Distinguish the party that is recruiting from a player
# looking for a group, and current versus missing roles.
patterns("run", """
lfm @ fresh=@を最初から、メンバー募集;lfm @ fresh run=@を最初から、メンバー募集
lfm @ last boss only=@のラスボスのみ、メンバー募集;lfm @ no rush=@のメンバー募集、急ぎません
lfm @ first timers welcome=@のメンバー募集、初見歓迎;lfm @ teaching run=@の解説付き練習、メンバー募集
lfm @ new players welcome=@のメンバー募集、初心者歓迎;lfm @ chill run=@に気楽に行ける人募集
lfm @ speed run=@の高速周回、メンバー募集;lfm @ farm=@の周回メンバー募集;lfm @ pst=@のメンバー募集、ささやいてください
lfm @ kwtd=@のメンバー募集、ギミック理解者限定;lfm @ link clear=@のメンバー募集、クリア実績をリンクしてください
lfm @ need tank=@のタンク募集;lfm @ need healer=@のヒーラー募集;lfm @ need dps=@のDPS募集
lfg @ inv pls=@に参加希望、招待お願いします;lf group for @=@のグループを探しています
anyone for @=誰か一緒に@に行きませんか;anyone up for @=誰か一緒に@に行きませんか
anyone still running @=まだ@に行っている人はいますか;anyone still need to run @=まだ@に行きたい人はいますか
anyone doing @ tonight=今夜@に行く人はいますか;need help with @=@を手伝ってください
first time in @=@は初めてです;first time doing @=@は初めてです
any room for a tank in @=@にタンクの空きはありますか;need a hand with @=@の手伝いが必要です
can fill any role for @=@ならどのロールでも参加できます;got room for @=@の空きはありますか
""")
for code, ja in pairs("tank=タンク;healer=ヒーラー;heal=ヒーラー;dd=DPS;dps=DPS;ot=サブタンク;mt=メインタンク"):
    patterns("run", f"""
    {code} lfg for @={ja}で@のグループを探しています;{code} lf @={ja}で@に参加希望
    {code} lfg @ pst={ja}で@に参加希望、ささやいてください;{code} lf grp @ inv pls={ja}で@のグループを探しています、招待お願いします
    lf {code} for @=@の{ja}募集;need {code} @=@の{ja}募集;got {code} for @=@の{ja}はいます
    """)
patterns("place", """
lf port @=@への移動を手伝ってください;lf port to @=@への移動を手伝ってください
need port to @=@への移動を手伝ってください;port to @ pls=@への移動をお願いします
lf taxi to @=@への移動を手伝ってください;anyone in @=@にいる人はいますか
anyone near @=@の近くにいる人はいますか;can someone taxi me to @=誰か@への移動を手伝ってもらえますか
can i port to someone in @=@にいる誰かのところにテレポートしてもいいですか
anyone got a wayshrine in @=@の旅の祠を解放している人はいますか
meet in @=@で合流しましょう;heading to @=@に向かっています;omw to @=@に向かっています
stuck in @=@から動けません;where is the wayshrine in @=@の旅の祠はどこですか
""")
patterns("material", """
pc @ pls=@の相場を教えてください;price check on @=@の相場を教えてください
wtb @ pst=@を買います。ささやいてください;wts @ pst=@を売ります。ささやいてください
wtb @ cod=@を代金引換で買います;wts @ cod=@を代金引換で売ります
wtb @ in bulk=@をまとめて買います;wts @ in bulk=@をまとめて売ります
lf @ cheap=安い@を探しています;anyone selling @=誰かが@を売っていますか
anyone got spare @=誰か余っている@を持っていませんか;how much for @=@はいくらですか
where can i buy @=@はどこで買えますか;do you still need @=まだ@が必要ですか
""")
patterns("loot", """
lf @ pls=@を探しています;anyone need @=@が必要な人はいますか;anyone want @=@が欲しい人はいますか
anyone get @=@が出た人はいますか;did anyone get @=誰か@が出ましたか
does anyone need @ before i decon it=分解する前に、@が必要な人はいますか
i'm looking for @ if anyone gets it=@を探しています。出たら教えてください
i need @ if nobody else does=他に必要な人がいなければ@が欲しいです
i already have @ bound=@はもう登録済みです;can i have @=@をもらえますか
do you need @ for your collection=コレクション用に@が必要ですか;is @ still tradable=@はまだトレードできますか
""")
patterns("player", """
@ dc pls wait=@が回線落ちしました。待ってください;@ dc don't pull=@が回線落ちしました。戦闘を始めないでください
@ is back now=@が今戻りました;@ is still loading pls wait=@はまだロード中です。待ってください
@ needs the quest=@はクエストが必要です;@ is doing the quest=@はクエスト中です
sorry @ is afk=ごめんなさい、@が離席中です;@ got kicked=@が切断されました
@ left the group=@がグループを抜けました;@ can't hear us=@にはこちらの声が聞こえていません
@ is stuck in combat=@の戦闘状態が解除されません;@ is stuck on a loading screen=@がロード画面で止まっています
is @ still here=@はまだいますか;is @ coming back=@は戻ってきますか
did @ dc=@は回線落ちしましたか;are we waiting for @=@を待っているんですか
""")
patterns("point", """
chest near @=@の近くに宝箱あり;heavy sack by @=@のそばに重い袋あり
hs near @=@の近くに重い袋あり;chest by @=@のそばに宝箱あり
meet at @ pls=@のところで合流してください;stack on @ pls=@のところに集合してください
waiting at @=@のところで待っています;stuck at @=@のところで動けません
wait for us at @=@のところで私たちを待ってください;don't go past @=@より先に行かないでください
""")
patterns("set", """
anyone running @=@を装備している人はいますか;who's wearing @=@を装備しているのは誰ですか
is anyone using @=誰か@を使っていますか;are you running @=@を装備していますか
should i be running @=@を装備したほうがいいですか;i'm running @=@を装備しています
i already have @ on=@はもう装備しています;is @ worth it=@を使う価値はありますか
where does @ drop=@はどこでドロップしますか;what can i use instead of @=@の代わりに何が使えますか
""")
patterns("quest", """
anyone still on @=まだ@を進めている人はいますか;still need @=まだ@が必要です
can someone share @ pls=誰か@を共有してください;need @ shared=@の共有をお願いします
where do i turn in @=@の完了報告はどこですか;where do i get @=@はどこで受けられますか
wait i'm on @=待ってください、@を進めています;please wait while i read @=@を読んでいるので待ってください
""")
