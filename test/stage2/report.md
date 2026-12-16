# テンプレート段階2の検証結果（2026-12-16）

基準: `eisvogel_v3-2-1_local.latex` ＋ `preamble2.tex` / 候補: `eisvogel_v3-2-1_stage2.latex`（`preamble2.tex` なし）

| 文書 | 基準ビルド | 候補ビルド | ページ数（基準/候補） | テキスト | 画像 | 備考 |
|---|---|---|---|---|---|---|
| a.md | 成功 | 成功 | 4/4 | 一致 | 一致 | |
| b.md | 成功 | 成功 | 10/10 | 一致 | 一致 | `--top-level-division=chapter` |
| c.md | 成功 | 成功 | 1/1 | 一致 | 一致 | `--citeproc`。両方で `Label 'refs' multiply defined` 警告 |
| d.md | 成功 | 成功 | 2/2 | 一致 | 一致 | |
| e.md | 成功 | 成功 | 2/2 | 一致 | 一致 | |
| Java講座（md_Dot の files.yml 一式） | 成功 | 成功 | 49/49 | 一致 | 一致 | |
| ExcelVBA 第5章ADODB版 | 成功 | 成功 | 17/17 | 一致 | 一致 | |
| ExcelVBA 第6章 | 成功 | 成功 | 14/14 | 一致 | 一致 | |

**全体の判定: 全一致**

## 条件

- 画像比較: Ghostscript（TeX Live 2025）で 100 dpi の PPM にし、ページごとにバイト比較。
- テキスト比較: `pdftotext` の出力をバイト比較。
- 比較スクリプト: `compare_pdfs.py`（標準ライブラリのみ。インストールなし）。
- 実文書は、原本のフォルダに中間ファイルを作らないよう `work\` に複製してビルドした。
