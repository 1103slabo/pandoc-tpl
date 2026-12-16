---
author: [南大阪高等職業技術専門校  情報通信科]
date: 2026-10-06
colorlinks: true
titlepage-rule-color: "ed8b00"
listings-disable-line-numbers: true

numbering_start_level: 1
hierarchical_numbering_level: 3
section_number_separator: "-"
number_sections_with_decorations:
  - "第%s章. "
  - "%s."
  - "%s."
  - "■"
  - "%s."
pandoc-latex-environment:
  tcolorbox: [box]
  info-box: [info]
  warning-box: [warning]
  error-box: [error]
---

<!--
表の縦罫線ができるようになったので、普通にeisvogel.latexでpdf化することになりました。
-->
<!--

各ファイルの一番上にこれを入れること

```
    ---
    title: "ExcelVBA講座_第1章"
    titlepage: true
    ---
```

header-includes:
  - \usepackage[strings]{underscore}

まるとばつは以下をつかう
○（記号）
×（かける。ばつだとharanoajiフォントで表示できない）

章番号を出さない
 {.unnumbered}

改ページ
\newpage

改ページ前に表を書き出す
\clearpage

余白を指定
\vspace{5cm}

画像
![](.\assets\setup.png){width=50%}

段落の一文字字下げについて
indent: true
で、デフォルトテンプレートなら、字下げになるが、
eisvogelテンプレートだと字下げにならない
->　なので、以下の点を変更しました。

- eisvogelテンプレート修正 717~719行目
    ```latex
    $if(indent)$
    \setlength{\parindent}{1em}
    \setlength{\parskip}{0pt}
    $else$
    \setlength{\parindent}{0pt}
    \setlength{\parskip}{6pt plus 2pt minus 1pt}
    \setlength{\emergencystretch}{3em}  % prevent overfull lines
    $endif$
    ```

- preamble2.tex
    % 段落の字下げ設定
    \usepackage{indentfirst}

- defaults_odf.yml
    variables:
        indent: true

この3点がないと字下げにならない

-->

