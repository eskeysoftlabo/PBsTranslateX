"""Bilingual constituents for synthetic English chat. No player messages or network input.

Each predicate takes a specific kind of object. @ marks its position in both languages.
The last letter selects a Japanese conjugation, expanded only at build time.
"""
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
WORDS, PREDICATES = {}, []


def pairs(text):
    return [tuple(x.strip().split("=", 1)) for x in text.strip().replace(";", "\n").splitlines() if x.strip()]


def terms(kind, text):
    words = WORDS.setdefault(kind, {})
    for en, ja in pairs(text):
        if words.setdefault(en, ja) != ja:
            raise ValueError(en)


def objects(kind, keys):
    for key in keys.split(";"):
        key = key.strip()
        en = key.replace(" '", "'")
        terms(kind, f"{en}={dictionary[key]}")


def verbs(kind, text):
    for en, ja in pairs(text):
        assert en.count("@") == ja.count("@") == 1, en
        PREDICATES.append((kind, en, ja))


# Use an explicit allowlist. Unrelated additions to the main dictionary must
# never turn a generic noun into an activity, material or player.
dictionary = {}
for filename in ("ESO", "ChatPhrases"):
    for line in (BASE / "dict" / (filename + ".lua")).read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.startswith("--"):
            name, value = line.split("=", 1)
            dictionary.setdefault(name, value.split("/")[0])

objects("place", """skyrim;western skyrim;morrowind;vvardenfell;summerset;elsweyr;northern elsweyr;southern elsweyr;
craglorn;wrothgar;hew 's bane;gold coast;clockwork city;murkmire;blackreach;the reach;markarth;blackwood;deadlands;
high isle;galen;telvanni peninsula;apocrypha;necrom;west weald;solstice;glenumbra;stormhaven;rivenspire;alikr desert;
bangkorai;stonefalls;deshaan;shadowfen;eastmarch;the rift;auridon;grahtwood;greenshade;malabal tor;reaper 's march;
artaeum;wayrest;daggerfall;sentinel;evermor;mournhold;davon 's watch;windhelm;riften;elden root;vulkhel guard;
vivec city;balmora;sadrith mora;alinor;senchal;rimmen;solitude;leyawiin;gonfalon bay;anvil;kvatch;orsinium;
belkarth;abah 's landing;brass fortress;lilmoth;fargrave;coldharbor""")
verbs("place", """
port to @=@にテレポートs;travel to @=@に移動s;go to @=@に行i;head to @=@に向かu
get back to @=@に戻r;go back to @=@に戻r;meet up in @=@で合流s;meet me in @=@で私と合流s
wait in @=@で待t;wait for me in @=@で私を待t;stay in @=@に残r;leave @=@を離れe
port me to @=私の@への移動を手伝u;help me get to @=私が@に行くのを手伝u;taxi me to @=私の@への移動を手伝u
start in @=@から始めe;finish in @=@で終えe;look around @=@を見て回r;check the map of @=@の地図を確認s
meet the group in @=@でグループと合流s;take me to @=私を@に連れていi
find a wayshrine in @=@で旅の祠を探v;unlock a wayshrine in @=@で旅の祠を解放s
use the wayshrine in @=@の旅の祠を使u;pick up the quest in @=@でクエストを受けe
turn in the quest in @=@でクエストの完了を報告s;show me how to get to @=@への行き方を教えe
get a port to @=@に送ってもらu
""")

terms("run", """this dungeon=このダンジョン;that dungeon=そのダンジョン;the dungeon=ダンジョン;the next dungeon=次のダンジョン
a random dungeon=ランダムダンジョン;a random normal=ランダムノーマルダンジョン;random normals=ランダムノーマル
a random vet=ランダムベテランダンジョン;the daily random=デイリーのランダムダンジョン;vet pledges=ベテランの誓い
pledges=アンドーンテッドの誓い;today's pledges=今日の誓い;the trial=試練;this trial=この試練
that trial=その試練;this raid=このレイド;this arena=このアリーナ;rnd=ランダムノーマルダンジョン
nss=ノーマルのサンスパイア;nka=ノーマルのカイネズ・アイギス;nrg=ノーマルのロックグローブ;ndsr=ノーマルのドレッドセイル・リーフ
fungal grotto=フンガル洞窟;elden hollow=エルデン洞穴;banished cells=追放者の監房;spindleclutch=スピンドルクラッチ""")
objects("run", """vss;vka;vrg;vse;vdsr;vlc;vcr;vcr+0;vcr+1;vcr+2;vcr+3;vas+0;vas+1;vas+2;ncr+0;nas+0;vhrc;vaa;vso;vmol;
vhof;vdsa;vbrp;fg1;fg2;bc1;bc2;dc1;dc2;wgt;icp;sunspire;cloudrest;rockgrove;lucent citadel;dragonstar arena;blackrose prison""")
verbs("run", """
run @=@に行i;do @=@に行i;try @=@に挑戦s;clear @=@をクリアs;finish @=@を終えe;farm @=@を周回s
help with @=@を手伝u;help me with @=私が@に行くのを手伝u;help us clear @=私たちが@をクリアするのを手伝u
help me clear @=@をクリアするのを手伝u;queue for @=@の順番待ちに入r;queue up for @=@の順番待ちに入r
join @=@に参加s;start @=@を始めe;reset @=@をリセットs;leave @=@から抜けe
lead @=@でリーダーを務めe;tank @=@でタンクを担当s;heal @=@でヒーラーを担当s
run @ again=もう一度@に行i;try @ again=もう一度@に挑戦s;run @ with me=私と一緒に@に行i
do @ with us=私たちと一緒に@に行i;find a group for @=@のグループを探v;form a group for @=@のグループを作r
join a group for @=@のグループに参加s;get a group together for @=@のメンバーを集めe
find a tank for @=@のタンクを探v;find a healer for @=@のヒーラーを探v;find a replacement for @=@の補充メンバーを探v
explain the mechanics for @=@のギミックを説明s;learn the mechanics for @=@のギミックを覚えe
get the achievement for @=@の実績を取r;go back into @=@に入り直v;practice @=@を練習s
do a quick run of @=@をさっと1周s;save a spot for @=@の枠を確保s
""")

terms("player", """the tank=タンク;the healer=ヒーラー;the other tank=もう一人のタンク;the other healer=もう一人のヒーラー
the off tank=サブタンク;the main tank=メインタンク;the group leader=グループリーダー;the raid lead=レイドリーダー
the party leader=パーティーリーダー;the new player=新しいメンバー;the last player=最後の一人;the new tank=新しいタンク
our tank=うちのタンク;our healer=うちのヒーラー;my healer=私のヒーラー;my tank=私のタンク
my friend=私のフレンド;your friend=あなたのフレンド;my guildmate=私のギルド仲間;our leader=うちのリーダー
the new healer=新しいヒーラー;the lead=リーダー;the host=主催者;our new member=新しく入ったメンバー;the last person=最後の一人
my partner=私のパートナー;the guild leader=ギルドマスター;the last dps=最後のDPS;our last dd=うちの最後のDPS
our warden=うちのウォーデン;the arcanist=アルカニスト;the templar=テンプラー;the sorc=ソーサラー;the necro=ネクロマンサー""")
verbs("player", """
invite @=@を招待s;reinvite @=@を再招待s;invite @ back=@を招待し直v;wait for @=@を待t
wait for @ to get back=@が戻るのを待t;wait for @ to finish loading=@のロードが終わるのを待t
whisper @=@にささやきを送r;ask @=@に聞k;message @=@に連絡s;let @ know=@に知らせe
check with @=@に確認s;help @=@を手伝u;thank @=@にお礼を言u;follow @=@についていi;stay with @=@と一緒に行動s
stick with @=@と一緒に行動s;port to @=@のところにテレポートs;travel to @=@のところに移動s
stack on @=@のところに集まr;group up on @=@のところに集合s;move away from @=@から離れe
stay close to @=@の近くにいe;keep an eye on @=@の様子を見e;rez @=@を蘇生s;res @=@を蘇生s
revive @=@を蘇生s;rez @ first=先に@を蘇生s;heal @=@を回復s
protect @=@を守r;cover @=@を援護s;give @ a shield=@にシールドを張r;give lead to @=@にリーダーを渡v
pass lead to @=@にリーダーを渡v;send @ an invite=@に招待を送r;give @ a minute=@を少し待t
give @ a chance=@にチャンスを与えe;share the quest with @=@にクエストを共有s
""")

terms("loot", """the ring=指輪;that ring=その指輪;this ring=この指輪;the necklace=ネックレス;that necklace=そのネックレス
the staff=杖;that staff=その杖;the inferno staff=業火の杖;the ice staff=氷の杖;the lightning staff=稲妻の杖
the resto staff=回復の杖;the bow=弓;the dagger=短剣;the sword=剣;the axe=斧;the mace=メイス
the helm=兜;the helmet=兜;the shoulders=肩装備;the gloves=手袋;the boots=ブーツ;the belt=ベルト;the chest piece=胴装備
that piece=その部位;the last piece=最後の部位;the weapon=武器;that weapon=その武器;the armor=防具
the gear=装備;that item=そのアイテム;the item=アイテム;this piece=この部位;the jewelry=アクセサリー
the purple ring=紫品質の指輪;the blue ring=青品質の指輪;the light helm=軽装の兜;the heavy helm=重装の兜
the medium helm=中装の兜;the greatsword=大剣;the maul=大槌;the battle axe=両手斧""")
verbs("loot", """
keep @=@を取っておk;save @ for me=私のために@を取っておk;hold onto @=@を取っておk
hold onto @ for me=私のために@を取っておk;hold on to @=@を取っておk;hold @ for me=私のために@を取っておk
trade @=@をトレードs;trade me @=私に@をトレードs;trade @ to me=私に@をトレードs
give me @=私に@を渡v;give @ to the tank=タンクに@を渡v;give @ to the healer=ヒーラーに@を渡v
link @=@をリンクs;link @ in chat=チャットに@をリンクs;equip @=@を装備s;unequip @=@を外v
lock @=@をロックs;unlock @=@のロックを解除s;bind @=@を自分に紐付けe;reconstruct @=@を再構築s
decon @=@を分解s;deconstruct @=@を分解s;research @=@の特性を研究s;upgrade @=@を改良s
improve @=@を改良s;transmute @=@を変性s;enchant @=@に付呪s;repair @=@を修理s
bank @=@を銀行に預けe;put @ in the bank=@を銀行に預けe;sell @=@を売r;buy @=@を買u
get @=@を手に入れe;check the trait on @=@の特性を確認s;change the trait on @=@の特性を変えe
wear @=@を装備s;swap out @=@を付け替えe;find @=@を探v;farm @=@目当てで周回s
""")


objects("material", """dreugh wax;tempering alloy;rosin;kuta;chromium plating;zircon plating;perfect roe;hakeijo;aetherial dust;
columbine;corn flower;lady 's smock;mountain flower;bugloss;namira 's rot;dragonthorn;blessed thistle;nirncrux;potent nirncrux;
fortified nirncrux;heartwood;mundane rune;decorative wax;alchemical resin;bast;regulus;clean pelt;ochre;dragon rheum;dragon blood;
crimson nirnroot;aetherial cipher;key fragments""")
terms("material", """mats=素材;the mats=その素材;crafting mats=クラフト素材;potions=ポーション;soul gems=魂石
food=食料;repair kits=修理キット;lockpicks=ロックピック;fish=魚;bait=釣り餌;style mats=スタイル素材""")
verbs("material", """
buy @=@を買u;sell @=@を売r;get some @=@を手に入れe;bring some @=@を持参s;find @=@を探v
check the price of @=@の相場を確認s;price check @=@の相場を調べe;trade @=@を交換s
send me some @=私に@を少し送r;send me @=私に@を送r;mail me @=私に@をメールで送r
send @ cod=@を代金引換で送r;list @=@を出品s;look for @=@を探v;give me some @=私に@を少し分けe
save some @=@を少し取っておk;put @ in the guild bank=@をギルド銀行に預けe
grab some @=@を少し調達s;bring @=@を持参s;stock up on @=@を買い込m
donate @=@を寄付s;buy some @=@を少し買u;sell some @=@を少し売r;use @=@を使u
ask around for @=@がないか聞いて回r;check the guild traders for @=ギルド商人の店で@を探v
""")

objects("set", """oakensoul;velothi;pale order;pillar of nirn;relequen;bahsei;coral riptide;whorl;spell power cure;spc;olorime;
pillager;roaring opportunist;jorvuld;saxhleel;powerful assault;turning tide;crimson oath;lucent echoes;pearlescent;nazaray;
encratis;archdruid;maarselok;kilt;wretched vitality;clever alchemist;rallying cry;order 's wrath;deadly strike;war maiden;briarheart;
mother 's sorrow""")
WORDS["set"]["spc"] = "SPC"
terms("set","""this set=このセット;that set=そのセット;the new set=新しいセット;the monster set=モンスターセット
my old set=以前のセット;the mythic=秘術アイテム;the other set=もう一方のセット""")
verbs("set", """
run @=@を装備s;use @=@を使u;wear @=@を装備s;equip @=@を装備s;try @=@を試v
switch to @=@に変更s;swap to @=@に切り替えe;switch back to @=@に戻v;take off @=@を外v
replace @=@を別の装備に替えe;test @=@を検証s;test @ on a dummy=ダミーで@を試v
build around @=@を軸にビルドを組m;pair it with @=@と組み合わせe;get @=@を入手s
link @=@をリンクs;check the tooltip for @=@のツールチップを確認s
explain how @ works=@の効果を説明s;show me where to get @=@の入手場所を教えe
use @ instead=代わりに@を使u;drop @ from my build=自分のビルドから@を外v
run @ on my healer=ヒーラーで@を装備s;run @ on my tank=タンクで@を装備s
""")

terms("point", """the entrance=入口;the exit=出口;the bridge=橋;the gate=門;the door=扉;the next door=次の扉
the portal=ポータル;the wayshrine=旅の祠;the closest wayshrine=最寄りの旅の祠;the bank=銀行
the guild hall=ギルドホール;the guild trader=ギルド商人;the stairs=階段;the chest=宝箱;the tree=木
the rock=岩;the tents=テント;the camp=キャンプ;the flag=旗;the first flag=最初の旗;the second flag=2本目の旗
the tower=塔;the wall=壁;the corner=角;the fountain=噴水;the statue=像;the boss room=ボス部屋
the spawn point=出現地点;the marker=マーカー;the quest marker=クエストマーカー;the boss=ボス
the first boss=最初のボス;the last boss=ラスボス;the final boss=最終ボス;the next boss=次のボス
the shrine=祠;the npc=NPC;the river=川;the vendor=商人;the crafting station=クラフト台
the main gate=正門;the back door=裏口;the ladder=はしご;the platform=足場;the edge=端;the water=水辺""")
verbs("point", """
wait at @=@のところで待t;meet at @=@のところで合流s;meet me at @=@のところで私と合流s
meet up at @=@のところで集合s;group up at @=@のところに集まr;stack at @=@のところに集合s
run to @=@まで走r;go to @=@に行i;get to @=@のところまで移動s
head to @=@のほうに向かu;go back to @=@のところに戻r;run back to @=@のところまで走って戻r
find @=@を探v;look for @=@を探v;show me where @ is=@の場所を教えe;stay near @=@の近くにいe
stay away from @=@に近づかないようにs;move away from @=@から離れe;move closer to @=@に近づk
check near @=@の近くを確認s;wait for me at @=@のところで私を待t;take me to @=@のところに連れていi
lead us to @=私たちを@まで案内s;mark @=@に印を付けe;stop at @=@のところで止まr
""")
terms("quest","""the quest=クエスト;this quest=このクエスト;that quest=そのクエスト;the daily=デイリー
the daily quest=デイリークエスト;the event quest=イベントクエスト;the main quest=メインクエスト
the dungeon quest=ダンジョンクエスト;the other quest=別のクエスト;the weekly=ウィークリー
my quest=私のクエスト;the last quest=最後のクエスト;the first quest=最初のクエスト;the side quest=サイドクエスト
the zone quest=ゾーンクエスト;the story quest=ストーリークエスト;the pledge=誓い;the trial quest=試練のクエスト""")
verbs("quest", """
pick up @=@を受けe;accept @=@を受注s;grab @=@を受けe;turn in @=@の完了を報告s
share @=@を共有s;share @ with me=私に@を共有s;abandon @=@を破棄s;drop @=@を破棄s
read @=@の内容を読m;finish @=@を終わらせe;complete @=@を完了s;start @=@を始めe;do @=@を進めe
help with @=@を手伝u;help me with @=@を手伝u;give me a hand with @=@を手伝u
reset @=@をリセットs;wait for me to finish @=私が@を終えるまで待t;show me where to pick up @=@の受注場所を教えe
check @=@を確認s;track @=@を追跡s;look for @=@を探v;explain @=@を説明s
""")

# Basic verb phrases also participate in the same complement grammar.
FIXED = dict(pairs("""
start=始めe;go in=中に入r;pull=戦闘を始めe;pull the boss=ボス戦を始めe;start the fight=戦闘を始めe
open the door=扉を開けe;open the chest=宝箱を開けe;go through the door=扉を通r;take the portal=ポータルに入r
attack the boss=ボスを攻撃s;skip the boss=ボスを飛ばv;ignore the boss=ボスを無視s
kill the adds=雑魚を倒v;kill the adds first=先に雑魚を倒v;focus the adds=雑魚に攻撃を集中s
focus the boss=ボスに攻撃を集中s;burn the boss=ボスに火力を集中s;use a synergy=シナジーを使u
save your ult=アルティメットを温存s;use your ult=アルティメットを使u;save your ults=アルティメットを温存s
run ahead=先に行i;stack on me=私のところに集合s;stay together=一緒にいe;spread out=散開s
stay with the group=グループと一緒に行動s;get out of red=赤い範囲から出e
rez me=私を蘇生s;rez=蘇生s;release=復活地点に戻r;block=防御s;dodge=回避s
interrupt=妨害s;leave=抜けe;leave the group=グループから抜けe;switch=代わr;switch characters=キャラを切り替えe
swap characters=キャラを切り替えe;switch to my healer=ヒーラーに切り替えe;switch to my tank=タンクに切り替えe
switch to dps=DPSに切り替えe;tank=タンクを担当s;heal=回復s;join=参加s;join voice=ボイスチャットに参加s
help=手伝u;help out=手伝u;give me a hand=手伝u;invite me=私を招待s;reinvite me=私を再招待s
port to me=私のところにテレポートs;queue=順番待ちに入r;queue up=順番待ちに入r;wait=待t;wait for me=私を待t
take a break=休憩s;log off=ログアウトs;log out=ログアウトs;relog=再ログインs;try again=もう一度挑戦s
stay for another run=もう1周残r;stay for one more run=もう1周だけ残r;do one more run=もう1周s
stay a bit longer=もう少し残r;finish this run=この周回を終えe;change my build=ビルドを変えe
"""))
