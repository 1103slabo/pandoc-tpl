-- table-borders-padded17.lua
-- Pandoc Luaフィルター：表に縦罫線を追加し、セルに余白を設定
--
-- v3 変更点（2026-09-01）：
--   旧版は表を \begin{table}[ht] ... \begin{tabular}{...} ... \end{tabular} ... \end{table}
--   として出力していたが、table フロートと tabular はどちらも「1ページに収まる」こと
--   が前提の環境で、複数ページにまたがる自動分割ができない。
--   そのため、ページの印字可能領域を超える長さの表は、はみ出した部分がフッターに重なって
--   潰れ、それ以降の行がまったく出力されない、という不具合が起きていた。
--
--   本バージョンでは、Pandoc が本来デフォルトで使う longtable 環境で出力するように変更。
--   longtable は複数ページにまたがる表を自動的に分割し、見出し行をページごとに繰り返す
--   仕組みを標準で備えているため、この問題が解消される。
--   見た目（縦罫線・セル内余白・行の高さ・見出しの太字）は旧版と同一になるようにしている。
--
--   あわせて、\Hline を \newcommand で定義していた箇所を \providecommand + \renewcommand
--   に変更した。\newcommand は「既に定義済みのコマンド名」を再定義しようとするとエラーに
--   なるため、1つの文書内に表が2つ以上ある場合、旧版はコンパイルエラーになる可能性があった
--   （このシラバスは表が1つだけなので顕在化していなかった）。
--
-- v4 変更点（2026-09-01）：
--   各列の幅を計算する式が、実際にセルへ挿入している左右パディング量（@{\hspace{8pt}}、
--   片側8pt＝両側16pt）ではなく、LaTeX標準の \tabcolsep（デフォルト6pt＝両側12pt）を
--   前提に計算されており、1列あたり4pt分、表全体の幅が本文幅（\linewidth）を超えて
--   しまっていた。v3で table[ht]+\centering をやめて longtable（左詰め）にしたことで、
--   このはみ出し分が右端の縦罫線としてページ端からはみ出て見えるようになっていた。
--   本バージョンでは、パディング量を PAD_PT という1箇所の定数にまとめ、@{\hspace{}}と
--   幅計算の両方でこの値を使うようにして、ズレが起きないようにした。
--
-- v5 変更点（2026-09-01）：
--   v4のパディング修正で、はみ出しはほぼ解消したが、縦罫線（|）自体の太さ
--   （\arrayrulewidth、既定 約0.4pt）の分だけ、まだ幅計算に含めていなかった。
--   縦罫線は列数+1本あるため、その合計幅（3列の表なら約1.6pt）だけ、太い横罫線
--   （\Hline、本文幅ぴったりの位置に引かれる）と縦罫線（実際の列幅の位置に引かれる）
--   の間にわずかなズレが生じ、見出し行の右上コーナーに小さな隙間ができていた。
--   本バージョンでは、縦罫線の合計幅（(列数+1)×\arrayrulewidth）を列数で均等に
--   分けて各列の幅から差し引くことで、このズレも解消した。
--
-- v8 変更点（2026-09-09）：
--   v7で \centering だけをセル内容の先頭に置いたところ、以降の "\\"（行区切り）の
--   意味まで「センタリング内の改行」に書き換わってしまい、直後の \Hline
--   （\noalign{...}）がセルの中身が終わっていない状態で現れたと解釈され、
--   "Misplaced \noalign" エラーになった。
--   本バージョンでは \centering の直後に \arraybackslash を置き、"\\" の意味を
--   表のセル内で安全なものに戻すようにした（列宣言側で使われる
--   ">{\centering\arraybackslash}" とまったく同じ組み合わせ）。
--
-- YAMLフロントマターに以下を追加してください：
--   header-includes:
--     - \usepackage{array}
--     - \usepackage{longtable}

-- 見出し行（1行ずつ「セル内容 \\ \Hline」の文字列の配列）を組み立てる
-- 列自体の配置（AlignLeft/Center/Right）とは無関係に、\centering をセル内容の
-- 先頭に置くことで見出しだけを常に中央ぞろえにする。列の幅・パディング・罫線の
-- 宣言（colspec）には一切触れないため、罫線のズレは発生しない。
-- \arraybackslash を必ず併記し、"\\"（行区切り）の意味を安全な状態に戻す。
local function build_header_rows(tbl)
  local rows = {}
  if tbl.head and tbl.head.rows and #tbl.head.rows > 0 then
    for _, row in ipairs(tbl.head.rows) do
      local cells = {}
      for _, cell in ipairs(row.cells) do
        local latex = pandoc.write(pandoc.Pandoc(cell.contents), "latex")
        latex = latex:gsub("\n", " ")
        cells[#cells + 1] = "\\centering\\arraybackslash\\textbf{" .. latex .. "}"
      end
      rows[#rows + 1] = table.concat(cells, " & ") .. " \\\\ \\Hline"
    end
  end
  return rows
end

local function add_vertical_borders(tbl)
  if FORMAT ~= "latex" then
    return tbl
  end

  local colcount = 0
  if tbl.head and tbl.head.rows and #tbl.head.rows > 0 then
    colcount = #tbl.head.rows[1].cells
  elseif tbl.bodies and #tbl.bodies > 0 and #tbl.bodies[1].body > 0 then
    colcount = #tbl.bodies[1].body[1].cells
  end

  if colcount == 0 then
    return tbl
  end

  -- セル左右のパディング量（pt）。@{\hspace{}} と下の幅計算の両方でこの値を使うことで、
  -- 実際に使う余白と、幅から差し引く余白の量がズレないようにしている。
  local PAD_PT = 8
  local padding = string.format("@{\\hspace{%dpt}}", PAD_PT)
  local aligns = {}

  for i = 1, colcount do
    local spec  = tbl.colspecs and tbl.colspecs[i]
    -- Lua側では spec[1]=align文字列, spec[2]=幅(number or nil)
    local align = spec and spec[1] or "AlignDefault"
    local cw    = spec and spec[2]  -- number型 (0〜1) または nil

    -- 列の幅 = 割り当てられた比率 × 本文幅 − 左右パディング（2 × PAD_PT）
    --          − 縦罫線の太さ分（(列数+1)本の \arrayrulewidth を列数で均等按分）
    -- こうすることで「パディング＋テキスト幅＋パディング」の合計＋縦罫線の太さが、
    -- ちょうど本文幅（\linewidth）に収まり、右端の縦罫線がはみ出さなくなる
    -- 注意：\dimexpr の乗除チェーンは「寸法（\arrayrulewidth）が先頭」でなければならず、
    -- 整数を先に書く（例: "4*\arrayrulewidth/3"）と "Illegal unit of measure" エラーになる。
    -- そのため \arrayrulewidth を先頭に置いた順序で書く。
    local rule_share = string.format("\\arrayrulewidth*%d/%d", colcount + 1, colcount)
    local width
    if type(cw) == "number" then
      width = string.format("\\dimexpr %.4f\\linewidth - %dpt - %s\\relax", cw, PAD_PT * 2, rule_share)
    else
      width = string.format("\\dimexpr \\linewidth/%d - %dpt - %s\\relax", colcount, PAD_PT * 2, rule_share)
    end

    local align_t = tostring(align)
    local align_cmd
    if align_t == "AlignCenter" then
      align_cmd = ">{\\centering\\arraybackslash}"
    elseif align_t == "AlignRight" then
      align_cmd = ">{\\raggedleft\\arraybackslash}"
    else
      align_cmd = ">{\\raggedright\\arraybackslash}"
    end

    aligns[#aligns + 1] = "|" .. padding .. align_cmd .. "m{" .. width .. "}" .. padding
  end

  aligns[#aligns + 1] = "|"
  local colspec = table.concat(aligns, "")

  local has_caption = tbl.caption and tbl.caption.long and #tbl.caption.long > 0
  local caption_text = has_caption and pandoc.utils.stringify(tbl.caption.long) or nil
  local header_rows = build_header_rows(tbl)

  local latex_table = {
    -- \Hline は表ごとに毎回定義し直すため、\newcommand ではなく
    -- \providecommand + \renewcommand を使い「既に定義済み」エラーを避ける
    pandoc.RawBlock("latex", "\\providecommand{\\Hline}{}"),
    pandoc.RawBlock("latex", "\\renewcommand{\\Hline}{\\noalign{\\hrule height 1.5pt}}"),
    pandoc.RawBlock("latex", "\\renewcommand{\\arraystretch}{2.0}"),
    -- table[ht] + tabular ではなく longtable を使うことで、複数ページへの自動分割に対応
    pandoc.RawBlock("latex", "\\begin{longtable}{" .. colspec .. "}"),
  }

  -- 1ページ目用の見出し（キャプションがあればここにだけ表示する）
  if has_caption then
    latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\caption{" .. caption_text .. "}\\\\")
  end
  latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\Hline")
  for _, row in ipairs(header_rows) do
    latex_table[#latex_table + 1] = pandoc.RawBlock("latex", row)
  end

  if has_caption then
    -- キャプションがある場合のみ、1ページ目用の見出し（\endfirsthead）と
    -- 2ページ目以降で繰り返す見出し（\endhead、キャプションなし）を分けて定義する
    latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\endfirsthead")
    latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\Hline")
    for _, row in ipairs(header_rows) do
      latex_table[#latex_table + 1] = pandoc.RawBlock("latex", row)
    end
  end
  -- \endfirsthead が無い場合、\endhead の内容が1ページ目にも使われる
  -- （＝キャプションが無い表は、全ページで同じ見出し行が自動的に繰り返される）
  latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\endhead")

  if tbl.bodies and #tbl.bodies > 0 then
    for _, tbody in ipairs(tbl.bodies) do
      for _, row in ipairs(tbody.body) do
        local cells = {}
        for _, cell in ipairs(row.cells) do
          local latex = pandoc.write(pandoc.Pandoc(cell.contents), "latex")
          latex = latex:gsub("\n", " ")
          cells[#cells + 1] = latex
        end
        latex_table[#latex_table + 1] = pandoc.RawBlock("latex",
          table.concat(cells, " & ") .. " \\\\ \\hline")
      end
    end
  end

  latex_table[#latex_table + 1] = pandoc.RawBlock("latex", "\\end{longtable}")

  return latex_table
end

function Table(tbl)
  return add_vertical_borders(tbl)
end
