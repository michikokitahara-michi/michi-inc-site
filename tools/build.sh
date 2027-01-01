#!/usr/bin/env bash
# MICHI inc. サイトを元データ（このブランチ）から書き出す。
# 使い方:
#   W3F_KEY=<Web3Formsのアクセスキー> tools/build.sh
#   → .build/site/ に公開用の全ファイル（5言語）ができる
# 必要なもの: python3 + beautifulsoup4 (pip install beautifulsoup4), node
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${MICHI_WORK:-$ROOT/.build}"
: "${W3F_KEY:?W3F_KEY（Web3Formsのアクセスキー）を指定してください。mainブランチの contact.html の access_key の値です}"

rm -rf "$WORK"; mkdir -p "$WORK/michi"
cp -r "$ROOT/design" "$WORK/michi/project"
for d in export-tool visuals talks logos midot; do cp -r "$ROOT/$d" "$WORK/$d"; done
export MICHI_WORK="$WORK"

# 1) 日本語の元データから各言語版を作る（翻訳表: export-tool/i18n/<lang>.json）
for l in en fr ko zh; do
  python3 "$WORK/export-tool/translate.py" "$l" | grep -E "LEFT|Error" | grep -v "^LEFT .*zh" || true
done
# 2) 書き出し（日本語を最初に）
for l in ja en fr ko zh; do
  SITE_LANG="$l" W3F_KEY="$W3F_KEY" python3 "$WORK/export-tool/export.py" > "$WORK/export-$l.log"
done
# 3) 生成された各言語の元データを design_<lang>/ に戻しておく（差分確認用）
for l in en fr ko zh; do rm -rf "$ROOT/design_$l"; cp -r "$WORK/michi/project_$l" "$ROOT/design_$l"; done

# 使っていない古い画像は公開しない
rm -f "$WORK/site/assets/art-science.jpg" "$WORK/site/assets/hands.jpg" "$WORK/site/assets/skincare.jpg"

grep -q "$W3F_KEY" "$WORK/site/contact.html" || { echo "ERROR: contact.html にフォームキーが入っていません"; exit 1; }
echo "OK: $WORK/site に書き出しました"
