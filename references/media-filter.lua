--[[
media-filter.lua
同じ.md（本文＝書籍を基準）から「書籍 / スライド / ブログ」を出し分けるフィルタ

置き場所: R:\Pandoc\UserData\filters\media-filter.lua
注意    : number-sections.lua より「前」に置くこと
          （消えた見出しに番号が振られないようにするため）

■ 媒体の指定
  デフォルトファイルの metadata: に target: book | slide | blog を書く
  （target が無い場合は何も加工しません）

■ 本文側の書き方
  ::: {.book-only}      書籍にだけ出す
  :::
  ::: {.slide-only}     スライドにだけ出す
  :::
  ::: {.blog-only}      ブログにだけ出す
  :::
  ::: notes             発表者ノート。スライド以外では出さない
  :::
  <!-- メモ -->         スライド・ブログでは出さない（先頭にあると空白スライドになるため）
  . . .                 スライドの段階表示。スライド以外では出さない

■ 見出しの扱い（本文の階層で書く）
  書籍・ブログ : そのまま
  スライド     :
    #   章       → スライドにしない
    ##  節タイトル → スライドにしない。表紙の副題（subtitle が無いとき）に使う
    ### 小見出し   → ## に引き上げて1枚のスライドにする（slide-level: 2 のまま）
    #### 以下      → 1つずつ引き上げる
    # / ## の下から最初の ### までの本文、および最初の見出しより前の本文は、
    スライドでは出さない（縦スライドと、見出しだけの空スライドを避けるため）

■ スライドのフッター
  author を CSS の --footer-text に注入する（slide_java.css が表示する）
]]

local target = nil

local function Meta(meta)
  if meta.target then
    target = pandoc.utils.stringify(meta.target)
  end

  -- スライドのフッターに author（学校名）を出す
  if target == "slide" and meta.author then
    local name
    if pandoc.utils.type(meta.author) == "List" then
      local names = {}
      for _, a in ipairs(meta.author) do
        names[#names + 1] = pandoc.utils.stringify(a)
      end
      name = table.concat(names, "、")
    else
      name = pandoc.utils.stringify(meta.author)
    end
    name = name:gsub("\\", "\\\\"):gsub('"', '\\"')
    local style = pandoc.RawBlock("html",
      '<style>.reveal{--footer-text:"' .. name .. '";}</style>')
    local hi = meta["header-includes"]
    if hi == nil then
      hi = pandoc.MetaList({})
    elseif pandoc.utils.type(hi) ~= "List" then
      hi = pandoc.MetaList({ hi })
    end
    hi[#hi + 1] = pandoc.MetaBlocks({ style })
    meta["header-includes"] = hi
    return meta
  end
end

local media = { "book", "slide", "blog" }

local function Div(el)
  if not target then
    return nil
  end

  -- 発表者ノートはスライド以外では出さない
  if el.classes:includes("notes") and target ~= "slide" then
    return {}
  end

  for _, m in ipairs(media) do
    if el.classes:includes(m .. "-only") then
      if m == target then
        return el.content   -- 対象媒体: 外側のdivを外して中身だけ残す
      else
        return {}           -- 対象外の媒体: 丸ごと削除
      end
    end
  end

  return nil
end

-- HTMLコメントだけのブロックは、スライド・ブログでは出さない
local function RawBlock(el)
  if (target == "slide" or target == "blog") and el.format:match("html") then
    if el.text:match("^%s*<!%-%-.*%-%->%s*$") then
      return {}
    end
  end
  return nil
end

-- 「. . .」（段階表示）はスライド以外では出さない
local function Para(el)
  if target and target ~= "slide" then
    if pandoc.utils.stringify(el):match("^%s*%.%s%.%s%.%s*$") then
      return {}
    end
  end
  return nil
end

-- スライドの見出し処理（本文の階層 → スライドの階層）
local function SlideHeadings(doc)
  if target ~= "slide" then
    return nil
  end

  local out = pandoc.List()
  local skipping = true      -- 最初の ### までの本文は出さない
  local subtitle_set = doc.meta.subtitle ~= nil

  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" then
      if b.level <= 2 then
        -- 章・節タイトルはスライドにしない。節タイトルは副題に使う
        if b.level == 2 and not subtitle_set then
          doc.meta.subtitle = pandoc.MetaInlines(b.content)
          subtitle_set = true
        end
        skipping = true
      else
        skipping = false
        b.level = b.level - 1   -- ### → ##、#### → ###
        out:insert(b)
      end
    elseif not skipping then
      out:insert(b)
    end
  end

  doc.blocks = out
  return doc
end

return {
  { Meta = Meta },
  { Div = Div, RawBlock = RawBlock, Para = Para },
  { Pandoc = SlideHeadings },
}
