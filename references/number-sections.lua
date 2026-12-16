--[[

2025/10/22追記
もとのnumber-sections.luaを改変しています。松田

# 階層的な番号付けを無効化（すべて単独番号）
hierarchical_numbering_level: 10

# または、レベル1から階層的に番号付け
hierarchical_numbering_level: 1

# デフォルト（レベル2から階層的）
hierarchical_numbering_level: 2

hierarchical_numbering_level: 10の場合:

レベル1: 1, 2, 3
レベル2: 1, 2, 3（独立）
レベル3: 1, 2, 3（独立）

hierarchical_numbering_level: 2の場合（デフォルト）:

レベル1: 1, 2, 3
レベル2: 1.1, 1.2, 2.1
レベル3: 1.1.1, 1.1.2, 2.1.1

hierarchical_numbering_level: 1の場合:

レベル1: 1, 2, 3（これも階層に含まれるが、親がないので単独）
レベル2: 1.1, 1.2, 2.1
レベル3: 1.1.1, 1.1.2, 2.1.1

さらに、section_number_separator: "-"　で、章番号と節番号の間の区切り文字を変更することができるようになりました。

number-sections - Number sections like the --number-sections option

If the "data-number" attribute is not required, opt it out by specifying `false`
to the `number_sections_with_attributes` metadata.

# MIT License

Copyright (c) 2020 Atsushi Yasumoto

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

https://github.com/atusy/lua-filters/blob/master/lua/number-sections.lua
]]
local attributes_free_formats = {
  -- Improve readability of markdown formats by let them be attributes free
  -- https://pandoc.org/MANUAL.html#general-options
  commonmark=1,
  commonmark_x=1,
  gfm=1, markdown_github=1,
  markdown=1,
  markdown_mmd=1,
  markdown_phpextra=1,
  markdown_strict=1
}
local full_attributes = attributes_free_formats[FORMAT] == nil
local section_number_table = {0, 0, 0, 0, 0, 0, 0, 0, 0}
local n_section_number_table = #section_number_table
local decorations = {'%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s'}
local previous_header_level = 0
local separator = pandoc.Space()
if FORMAT == "docx" then -- to be consistent with Pandoc >= 2.10.1
  separator = pandoc.Str("\t")
end
  -- 2025/10/22追記
  -- 階層的な番号付けを開始するレベルを制御する変数（デフォルト: 2）
local hierarchical_numbering_level = 2
local separator_char = "."  -- デフォルト

  -- 2025/10/22追記その2
  -- 採番を開始するレベル（これより浅いレベルは無番号にする）
local numbering_start_level = 1

local function Meta(meta)
  local offset = meta.number_offset
  if offset then
    section_number_table[1] = tonumber(
        (type(offset) == "table") and (pandoc.utils.stringify(offset)) or offset
      ) - 1
  end

  if meta.number_sections_with_attributes then
    full_attributes = meta.number_sections_with_attributes
  end

  if meta.number_sections_with_decorations then
    for i,v in ipairs(meta.number_sections_with_decorations) do
      decorations[i] = pandoc.utils.stringify(v)
    end
  end

  -- 2025/10/22追記
  if meta.section_number_separator then
    separator_char = pandoc.utils.stringify(meta.section_number_separator)
  end
  -- 新しいオプション: 階層的な番号付けを開始するレベルを設定
  if meta.hierarchical_numbering_level then
    hierarchical_numbering_level = tonumber(pandoc.utils.stringify(meta.hierarchical_numbering_level))
  end
  -- 追記ここまで

  -- 2025/10/22追記その2
  if meta.numbering_start_level then
    numbering_start_level = tonumber(pandoc.utils.stringify(meta.numbering_start_level))
  end
  -- 追記ここまで
end

local function Header(elem)
  -- If unnumbered
  if (elem.classes:find("unnumbered")) then
    if full_attributes then
      elem.attributes["data-number"] = ""
    end
    return elem
  end

  -- 2025/10/22追記その2
  -- numbering_start_level より浅い（数字が小さい）レベルは採番しない
  if elem.level < numbering_start_level then
    return elem
  end
  -- 追記ここまで

  -- Else
  --- Reset and update section_number_table
  if (elem.level < previous_header_level) then
    for i=elem.level+1,n_section_number_table do
      section_number_table[i] = 0
    end
  end
  previous_header_level = elem.level
  section_number_table[elem.level] = section_number_table[elem.level] + 1

  --- Define section number as string
  local section_number_string = tostring(section_number_table[elem.level])
  if elem.level >= hierarchical_numbering_level then
    -- 2025/10/22追記その3
    -- 連結範囲は「hierarchical_numbering_levelの1つ上」を基準にする
    -- （numbering_start_levelより浅くならないよう安全策としてmaxを取る）
    local chain_root = hierarchical_numbering_level - 1
    if chain_root < numbering_start_level then
      chain_root = numbering_start_level
    end
    for i = elem.level-1,chain_root,-1 do
      section_number_string = section_number_table[i] .. separator_char .. section_number_string
    end
  end
  section_number_string = string.format(decorations[elem.level], section_number_string)

  --- Update Header element
  table.insert(elem.content, 1, separator)
  if full_attributes then
    table.insert(elem.content, 1, pandoc.Span(section_number_string))
    elem.content[1].classes = {"header-section-number"}
    elem.attributes["data-number"] = section_number_string
  else
    table.insert(elem.content, 1, pandoc.Str(section_number_string))
  end
  return elem
end

return {
  {Meta = Meta},
  {Header = Header}
}
