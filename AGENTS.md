# michi-inc.net 更新マニュアル（AIエージェント・開発者向け）

MICHI inc.（株式会社MICHI、代表取締役CEO 北原規稚子）の公式サイト https://michi-inc.net/ を更新するための手順です。
このファイルは GitHub リポジトリ `michikokitahara-michi/michi-inc-site` の **source ブランチ**にあります。

## 1. 全体の仕組み

| 場所 | 中身 |
|---|---|
| `main` ブランチ | 公開中のHTML一式。GitHub Pages で自動公開（push から1〜2分で反映）。独自ドメインは `CNAME` ファイル（michi-inc.net） |
| `source` ブランチ（ここ） | 元データと書き出しツール。**編集はこちらで行い、書き出した結果を main に反映する** |

```
source ブランチ
├── design/            日本語ページの元データ（*.dc.html）← 編集するのはここ
├── design_en|fr|ko|zh/ 各言語の元データ（tools/build.sh が自動生成。手で編集しない）
├── export-tool/
│   ├── export.py      元データ → 公開用HTML の書き出し（BLOBS = 画像の対応表もここ）
│   ├── translate.py   日本語元データ → 各言語元データ（翻訳表を使って置換）
│   ├── i18n/<lang>.json  翻訳表（日本語の文 → 訳文）。en / fr / ko / zh
│   ├── i18n/meta.py   各ページのタイトル・説明文・フォームの文言など
│   └── vals.js        元データ内のデータ（renderVals）を取り出す補助（node で実行）
├── visuals/ talks/ logos/ midot/   画像
└── tools/build.sh     一括書き出しスクリプト
```

## 2. 書き出しと公開の手順

必要なもの: python3、`pip install beautifulsoup4`、node（v18以上）

```bash
# 0) 2つのブランチを用意
git clone https://github.com/michikokitahara-michi/michi-inc-site.git site-main          # main
git clone -b source https://github.com/michikokitahara-michi/michi-inc-site.git site-src  # source

# 1) フォームのキーを main の contact.html から取る（公開HTMLに書かれている値）
KEY=$(grep -o 'value="[0-9a-f-]\{36\}"' site-main/contact.html | head -1 | cut -d'"' -f2)

# 2) site-src/design/ などを編集してから書き出し（5言語すべて）
cd site-src && W3F_KEY=$KEY tools/build.sh && cd ..

# 3) main に反映して公開
cp -r site-src/.build/site/. site-main/
cd site-main && git status && git diff --stat     # 想定外の変更がないか必ず確認
git add -A && git commit -m "…" && git push origin main
cd ../site-src && git add -A && git commit -m "…" && git push origin source
```

**重要なルール**
- main を更新したら、**必ず同じ内容を source にも commit・push する**。source を更新し忘れると、次の書き出しで変更が消える（過去に実際に記事が1件消えた）。
- `W3F_KEY` を付けずに書き出すと、お問い合わせフォームが `YOUR_WEB3FORMS_ACCESS_KEY` になり、フォームが壊れる。build.sh はキーがないと止まるようにしてある。
- 公開前に `git diff --stat` で、意図したファイルだけが変わっているか確認する（sitemap.xml の日付が変わるのは正常）。
- 表示確認は `cd .build/site && python3 -m http.server` でローカル表示できる。

## 3. よくある更新

### 登壇（TALKS）を追加する
`design/Talks.dc.html`・`design/Media.dc.html`・`design/Main.dc.html` の **3ファイルすべて**にある `const talks = [` の配列に、同じ1行を追加する（3ファイルは同じデータを持っている）。
日付の新しい順。未来の日付のものは一番上。

```js
{ date: '2027.02.25', time: '11:00–11:40', event: 'イベント名', note: '講演タイトルや共演者など', url: 'https://…', img: '/_blob/<md5>', ar: '横 / 縦', fit: 'cover', upcoming: true },
```
- `upcoming: true` を付けると、開催日までカードに「UPCOMING」が出る（日付を過ぎると自動で消える）。
- 画像がない場合は `img`・`ar`・`fit` を省略（文字だけのカードになる）。2枚目の写真は `img2`。
- `url` のない場合は `url: ''`（DETAILリンクが出ない）。

### メディア掲載（MEDIA）を追加する
同じ3ファイルの `const articles = [` に追加する。日付の新しい順。**MIDOT関連の記事は一番最後**。
**トップページのMEDIA欄にはオーナー（MICHI）が掲載を明示的に承認した記事だけを載せる。** 新着記事を追加しても `design/Main.dc.html` の `articlesTop` の選定リストは自動で変更しない。

```js
{ source: '媒体名', date: '2026.12.23', title: '記事タイトル', url: 'https://…', img: '/_blob/<md5>', ar: '3 / 2', pos: 'center 40%' },
```

### 画像を追加する
1. 画像を `visuals/<名前>.jpg` に置く（長辺1400px程度、JPEG品質85〜90）。
2. ファイル名の md5 を計算する: `python3 -c "import hashlib;print(hashlib.md5(b'<名前>.jpg').hexdigest())"`
3. `export-tool/export.py` の `BLOBS` に `'<md5>': 'visuals/<名前>.jpg',` を追加する。
4. 元データでは `img: '/_blob/<md5>'` と書く。

### 翻訳（5言語）
日本語の文を追加・変更したら、**同じ日本語の文をキーにして訳文を** `export-tool/i18n/en.json`・`fr.json`・`ko.json`・`zh.json` に追加する。
- 置き換えは「HTMLのテキスト1つ分が完全一致したとき」だけ。リンクで文が分かれている場合は、分かれた断片ごとに登録する。
- 翻訳が抜けた文は日本語のまま出る（build.sh が `LEFT` として表示する。中国語は漢字が残るため LEFT 表示が多いが正常）。
- イベント名や画像内の文字は日本語のままでよい。中国語版は名前も簡体字（北原规稚子）。

### 取引実績
`design/Works.dc.html` の `clients: [ … ]`。トップページの一覧は `design/Main.dc.html` の別リスト（clientsTop）。

### 経歴・役職
`design/About.dc.html`（自己紹介ページ）。トップのCEO欄は `design/Main.dc.html`。

## 4. サイトのルール（オーナーが決めたこと）
- デザインはモノトーン、白黒のDOTモチーフ。色を足さない。
- 役職に「早稲田マーケティングカレッジ講師」「JAE CMO」は**載せない**。
- 外部リンクは別タブで開き、外部リンクアイコンを付ける（役職リンクはアイコンなし・グレー文字＋薄い下線）。
- URLの `?utm_…`・`?fbclid=…`・`_gl=…` などの計測用パラメータは外してから載せる。
- 日付の曜日などが公式情報と食い違うときは、公式ページの表記を優先し、オーナーに確認する。
- 見本を見せてから反映してほしい、と言われた修正は、反映前に案を出す。
- 登壇は日付の新しい順、未来のものは UPCOMING 付きで一番上。新着登壇はTALKS一覧とトップページのTALKS欄（画像付き新着8件）に必ず反映する。
- MEDIAの新着はMEDIA一覧のみに反映し、トップページのMEDIA欄はオーナーが掲載を決めるまで変更しない。

## 5. その他の設定
- お問い合わせフォーム: Web3Forms（件名は「【ご相談の種類】…」に自動で変わる。売り込みお断り文・必須チェック・hCaptcha あり）
- アクセス解析: Google アナリティクス G-VY1PMXYGK7（export.py の head に直接記述）、Google タグマネージャー GTM-P96RNPL2（空のまま。中にGA4を入れると二重計測になるので入れない）
- Search Console: https://michi-inc.net/ で確認済み
- ドメイン: お名前.com。DNS は GitHub Pages の A レコード4つ + www の CNAME
