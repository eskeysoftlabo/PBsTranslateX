# Store listing copy

Text for the Bethesda.net / ZOS Console AddOn Uploader entry. Plain text, no markdown —
paste as-is. The **name** field is what the in-game add-on browser shows, so it must read
`PB's Translate X` there; `## Title` in the manifest does not reach that screen.

---

## Name

PB's Translate X

## Overview (JP)

英語のチャットの下に日本語訳を表示します。翻訳はすべてアドオン内で行い、インターネットには
接続しません。普通の文とシロディールの号令は主に内蔵の小さなニューラル翻訳モデルが、
1語だけの略語や定型の売買は約12,000項目の辞書と文法規則が訳します。
/enx で日本語を英語にして入力欄に入れることもできます。

## Overview (EN)

Shows a Japanese translation under English chat messages. Everything runs inside the add-on
with no internet connection: a small built-in neural model translates ordinary sentences and most
Cyrodiil calls, and a dictionary of about 12,000 entries with grammar rules handles one-word
shorthand and set trade lines. /enx also turns Japanese into English in the chat entry box.

---

## Description (JP)

アドオンは外部のサーバーに接続できないため、翻訳サービスは使えません。PB's Translate X は
小さなニューラル翻訳モデルと、辞書・文法規則をアドオンの中に持ち、チャットをその場で翻訳します。

■ 1.4.0の変更点

・シロディールの会話と号令の訳を改善しました（3 bars dc → カバナントの人口は3本です など）。
・4（for）、2（to）、<3、Ima、b4 などの崩した書き方を読み分けます。
・シロディールでは gm を、文脈に応じてグレイドミスト砦または「おはよう」と訳します。
・設定とコマンドは変わりません。

■ チャットの翻訳

・英語の値引き交渉では、単価、合計額、値下げ幅、手数料の負担者を区別します。
・パーティーでの交代や戦闘開始の条件、例外を含む会話にも対応します。
・英語の発言の下に、日本語訳を1行表示します（ニューラル翻訳は [訳X]、辞書は [訳] の目印付き）。
・自分の発言、他のプレイヤーの発言、ゾーンチャットを、それぞれオン／オフできます。
・訳文のみ表示モード：発言者とチャンネルはそのまま、本文を訳文に置き換えます。
　翻訳できなかった発言は原文のまま表示します。
・訳文の文字色を変更できます。
・/jpx <英文> で、入力した英文の訳を自分にだけ表示します。

■ 辞書（約12,000項目）

・日常会話と高校レベルの英単語・熟語
・チャットの略語と崩した綴り（ty, omw, idk, u, ur, shud など）
・ネットゲームのスラング（gg, carry, aggro, nerf, afk など）
・ESOのゲーム用語
・シロディールのPvP用語
　砦・資源・街の名前、inc, ua, lit, fd, rss などのコール。
　シロディールと帝都にいる間は、PvPの意味を優先して訳します。
　接近報告の概算人数、資源拠点の所属、星霜の書の目撃情報、前線キャンプの状態、入場待ちの順位などに対応します。
　人数の幅や切断前後の順位も読み取り、直前の話題に合わせて短い質問を訳します。
・設定画面（英語・日本語・品詞を入力して登録）か、/pbtrx add english = 日本語 で、
　自分で単語や言い回しを追加できます。
　追加した単語は内蔵の辞書より優先されます。

■ ニューラル翻訳

・普通の文は、内蔵の翻訳モデルが訳します。訳は原文より少し遅れて出ます。
・砦や装備の名前、プレイヤー名、数字は、辞書の訳や元の表記をそのまま使います。
・最初の1回だけ、/pbtrx neural on と入力して読み込んでください。次からは自動で読み込みます。
・アドオン用のメモリに22MB以上の空きが必要です。足りないときは辞書で訳します。
・設定画面か /pbtrx neural off でオフにできます。

■ 文法（号令・略語や、ニューラル翻訳を使わないとき）

英語の語順を日本語の語順に並べ替え、次のような文型に対応します。

・時制、否定、疑問、命令、依頼、勧誘（let's）
・can / must / should / need / want / try などの助動詞・表現
・進行形、受け身、完了形（経験）
・関係代名詞と分詞による後置修飾（the guy who… / the keep attacked by…）
・比較と最上級、to不定詞、when / if / because などの接続詞

■ 日本語から英語へ（/enx）

・/enx <日本語> で英訳し、その英文を入れた状態でチャットの入力欄を開きます。
・送信は自分で行います（アドオンからはチャットを送信できません）。
・翻訳できなかったときは、入力欄に「翻訳不可」と入ります。
・対応しているのは、よく使う短い定型文と単語が中心です。

■ 注意

・辞書だけで訳す「PB's Translate」とは別のアドオンです。どちらか片方だけをオンにしてください。設定は引き継がれません。
・誤訳があります。もっともらしい日本語でも意味が違うことがあるため、目安としてお使いください。
・辞書にない単語は英語のまま残ることがあります。
・他のプレイヤーに訳文は見えません。訳は自分の画面にだけ表示されます。

■ 設定

設定 → アドオン設定 → PB's Translate X
（LibHarvensAddonSettings があれば表示されます。無くてもアドオンは動作し、
　チャットコマンドですべて操作できます）

チャットコマンド
　/jpx <英文>                       自分だけに訳を表示
　/enx <日本語>                     英訳を入力欄に入れる
　/pbtrx                            状態を表示
　/pbtrx crown [英文]               ストアを閉じてから取得できた商品情報または入力した英文を翻訳
　/pbtrx on | off                   チャット翻訳のオン／オフ
　/pbtrx ui on | off                会話や商品などの画面翻訳（初期設定はオフ）
　/pbtrx neural on | off            ニューラル翻訳のオン／オフ
　/pbtrx own on | off               自分の発言
　/pbtrx others on | off            他のプレイヤーの発言
　/pbtrx zone on | off              ゾーンチャットを含める
　/pbtrx only on | off              訳文のみ表示
　/pbtrx color <RRGGBB | default>   訳文の文字色
　/pbtrx known <0-100>              翻訳に必要な既知語の割合
　/pbtrx add english = 日本語       単語や言い回しを追加
　/pbtrx remove english             追加した単語を削除
　/pbtrx list                       追加した単語の一覧

■ クレジット

内蔵の翻訳モデルのデータは CC BY-SA 4.0（https://creativecommons.org/licenses/by-sa/4.0/）で提供します。
次の素材を改変して作成しました。素材の作者がこのアドオンを推奨しているわけではありません。
・ElanMT-BT-en-ja（ELAN MITSUA Project / Abstract Engine、CC BY-SA 4.0）
・JESC（Pryzant, Chung, Jurafsky, Britz、CC BY-SA 4.0）
・Tatoeba（CC BY 2.0 FR）

## Description (EN)

Add-ons cannot reach an outside server, so no translation service is available to them.
PB's Translate X carries a small neural translation model, a dictionary and grammar rules, and
translates chat on the spot.

■ What's new in 1.4.0

- Better Japanese for Cyrodiil chat and calls, such as "3 bars dc" and "scroll dropped".
- Reads 4 (for), 2 (to), <3, Ima, b4 and similar shorthand from the words around it.
- In Cyrodiil, gm is read as Fort Glademist or as "good morning", depending on the line.
- Settings and commands are unchanged.

■ Chat translation

- Recognizes English offers, price limits, discounts and who pays the fee.
- Handles conditions and exceptions in party instructions and role swaps.
- A one-line Japanese translation appears under each English message, marked [訳X] (neural) or [訳] (dictionary).
- Your own messages, other players' messages and zone chat each have their own switch.
- Translation-only mode keeps the speaker and the channel and replaces the message text with the
  translation. A message that could not be translated is shown as written.
- The colour of the translation can be changed.
- /jpx <text> translates a line and shows it to you alone.

■ Dictionary (about 12,000 entries)

- Everyday and high-school-level English words and phrases
- Chat shorthand and casual spellings (ty, omw, idk, u, ur, shud and so on)
- Online-game slang (gg, carry, aggro, nerf, afk and so on)
- ESO game terms
- Cyrodiil PvP terms: keeps, resources and towns, and calls such as inc, ua, lit, fd and rss.
  In Cyrodiil and the Imperial City the PvP meaning takes priority. The translator reads
  approximate group sizes, resource ownership, scroll sightings, camp status and queue
  positions before and after a disconnect. It uses the preceding report to interpret
  short questions in the same channel.
- Add your own words and phrases on the settings panel (English, Japanese and a part of speech)
  or with /pbtrx add english = 日本語. They take priority over the
  built-in dictionary.

■ Neural translation

- Ordinary sentences are translated by the built-in model. The line appears a moment later.
- Keep and item names, player names and numbers keep their dictionary name or original form.
- The first time, type /pbtrx neural on to load it. After that it loads by itself.
- It needs 22 MB of free add-on memory. With less, the dictionary translates.
- Turn it off on the settings panel or with /pbtrx neural off.

■ Grammar (for calls and shorthand, and when neural translation is off)

English word order is rearranged into Japanese order, covering:

- Tense, negation, questions, commands, requests and let's
- can, must, should, need, want, try and similar
- Progressive, passive and perfect (experience)
- Relative clauses and participles after a noun (the guy who… / the keep attacked by…)
- Comparatives and superlatives, to-infinitives, and when / if / because clauses

■ Japanese to English (/enx)

- /enx <Japanese> translates the line into English and opens the chat entry box with it filled in.
- You send it yourself; add-ons cannot send chat.
- When the line cannot be translated, the box reads 翻訳不可 ("cannot translate").
- It handles common short phrases and single words best.

■ Notes

- This is a separate add-on from the dictionary-only PB's Translate. Turn on only one of
  the two. Settings are not carried over.
- It makes mistakes, and a line that reads well can still be wrong. Use it to get the gist.
- Words that are not in the dictionary may stay in English.
- Nobody else sees the translations. They appear on your screen only.

■ Settings

Settings → Add-On Settings → PB's Translate X
(shown if LibHarvensAddonSettings is installed; without it the add-on still works and the chat
commands do everything)

Chat commands:
  /jpx <text>                       translate a line for you alone
  /enx <Japanese>                   put the English translation in the chat entry box
  /pbtrx                            show the state
  /pbtrx crown [text]               review accessible text after closing the Crown Store, or translate supplied text
  /pbtrx on | off                   chat translation on or off
  /pbtrx ui on | off                translate selected game content (off by default)
  /pbtrx neural on | off            neural translation on or off
  /pbtrx own on | off               your own messages
  /pbtrx others on | off            other players' messages
  /pbtrx zone on | off              include zone chat
  /pbtrx only on | off              translation-only mode
  /pbtrx color <RRGGBB | default>   translation colour
  /pbtrx known <0-100>              share of known words needed to translate
  /pbtrx add english = 日本語       add a word or phrase
  /pbtrx remove english             remove an added word
  /pbtrx list                       list added words

■ Credits

The bundled model data (NeuralData*.lua, NeuralVocab*.lua) is licensed CC BY-SA 4.0
(https://creativecommons.org/licenses/by-sa/4.0/). It is adapted from ElanMT-BT-en-ja by
ELAN MITSUA Project / Abstract Engine (CC BY-SA 4.0), JESC by Pryzant, Chung, Jurafsky and Britz
(CC BY-SA 4.0) and Tatoeba sentences (CC BY 2.0 FR). None of them endorses this add-on.

---

## Dependencies

LibHarvensAddonSettings (optional — the settings panel only; the add-on loads and translates
without it)

## Version

1.4.0

---

This Add-On is not created by, affiliated with or sponsored by ZeniMax Media Inc. or its
affiliates. The Elder Scrolls and related logos are registered trademarks or trademarks of
ZeniMax Media Inc. in the United States and/or other countries. All rights reserved.
