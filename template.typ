// Some definitions presupposed by pandoc's typst output.
#let blockquote(body) = [
  #set text( size: 0.92em )
  #block(inset: (left: 1.5em, top: 0.2em, bottom: 0.2em))[#body]
]

#let horizontalrule = line(start: (25%,0%), end: (75%,0%))

#let endnote(num, contents) = [
  #stack(dir: ltr, spacing: 3pt, super[#num], contents)
]

#show terms: it => {
  it.children
    .map(child => [
      #strong[#child.term]
      #block(inset: (left: 1.5em, top: -0.4em))[#child.description]
      ])
    .join()
}

// Some quarto-specific definitions.

#show raw.where(block: true): set block(
    fill: luma(230),
    width: 100%,
    inset: 8pt,
    radius: 2pt
  )

#let block_with_new_content(old_block, new_content) = {
  let d = (:)
  let fields = old_block.fields()
  fields.remove("body")
  if fields.at("below", default: none) != none {
    // TODO: this is a hack because below is a "synthesized element"
    // according to the experts in the typst discord...
    fields.below = fields.below.abs
  }
  return block.with(..fields)(new_content)
}

#let empty(v) = {
  if type(v) == str {
    // two dollar signs here because we're technically inside
    // a Pandoc template :grimace:
    v.matches(regex("^\\s*$")).at(0, default: none) != none
  } else if type(v) == content {
    if v.at("text", default: none) != none {
      return empty(v.text)
    }
    for child in v.at("children", default: ()) {
      if not empty(child) {
        return false
      }
    }
    return true
  }

}

// Subfloats
// This is a technique that we adapted from https://github.com/tingerrr/subpar/
#let quartosubfloatcounter = counter("quartosubfloatcounter")

#let quarto_super(
  kind: str,
  caption: none,
  label: none,
  supplement: str,
  position: none,
  subrefnumbering: "1a",
  subcapnumbering: "(a)",
  body,
) = {
  context {
    let figcounter = counter(figure.where(kind: kind))
    let n-super = figcounter.get().first() + 1
    set figure.caption(position: position)
    [#figure(
      kind: kind,
      supplement: supplement,
      caption: caption,
      {
        show figure.where(kind: kind): set figure(numbering: _ => numbering(subrefnumbering, n-super, quartosubfloatcounter.get().first() + 1))
        show figure.where(kind: kind): set figure.caption(position: position)

        show figure: it => {
          let num = numbering(subcapnumbering, n-super, quartosubfloatcounter.get().first() + 1)
          show figure.caption: it => {
            num.slice(2) // I don't understand why the numbering contains output that it really shouldn't, but this fixes it shrug?
            [ ]
            it.body
          }

          quartosubfloatcounter.step()
          it
          counter(figure.where(kind: it.kind)).update(n => n - 1)
        }

        quartosubfloatcounter.update(0)
        body
      }
    )#label]
  }
}

// callout rendering
// this is a figure show rule because callouts are crossreferenceable
#show figure: it => {
  if type(it.kind) != str {
    return it
  }
  let kind_match = it.kind.matches(regex("^quarto-callout-(.*)")).at(0, default: none)
  if kind_match == none {
    return it
  }
  let kind = kind_match.captures.at(0, default: "other")
  kind = upper(kind.first()) + kind.slice(1)
  // now we pull apart the callout and reassemble it with the crossref name and counter

  // when we cleanup pandoc's emitted code to avoid spaces this will have to change
  let old_callout = it.body.children.at(1).body.children.at(1)
  let old_title_block = old_callout.body.children.at(0)
  let old_title = old_title_block.body.body.children.at(2)

  // TODO use custom separator if available
  let new_title = if empty(old_title) {
    [#kind #it.counter.display()]
  } else {
    [#kind #it.counter.display(): #old_title]
  }

  let new_title_block = block_with_new_content(
    old_title_block, 
    block_with_new_content(
      old_title_block.body, 
      old_title_block.body.body.children.at(0) +
      old_title_block.body.body.children.at(1) +
      new_title))

  block_with_new_content(old_callout,
    block(below: 0pt, new_title_block) +
    old_callout.body.children.at(1))
}

// 2023-10-09: #fa-icon("fa-info") is not working, so we'll eval "#fa-info()" instead
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black, body_background_color: white) = {
  block(
    breakable: false, 
    fill: background_color, 
    stroke: (paint: icon_color, thickness: 0.5pt, cap: "round"), 
    width: 100%, 
    radius: 2pt,
    block(
      inset: 1pt,
      width: 100%, 
      below: 0pt, 
      block(
        fill: background_color, 
        width: 100%, 
        inset: 8pt)[#text(icon_color, weight: 900)[#icon] #title]) +
      if(body != []){
        block(
          inset: 1pt, 
          width: 100%, 
          block(fill: body_background_color, width: 100%, inset: 8pt, body))
      }
    )
}


// ================================
// 字体配置
// ================================

#let font = (
  // 中文字体
  zh_shusong: "SimSun",
  zh_zhongsong: "STZhongsong",
  zh_kai: "KaiTi",
  zh_hei: "SimHei",
  zh_fangsong: "STFangsong",
  // 英文字体
  en_sans_serif: "New Computer Modern",
  en_serif: "New Computer Modern",
  en_typewriter: "Courier New",
  en_code: "Consolas",
)

// ================================
// 字号配置
// ================================

#let font-size = (
  s2: 18pt, // 二号
  n3: 16pt, // 三号
  s3: 15pt, // 小三
  n4: 14pt, // 四号
  s4: 12pt, // 小四
  n5: 10.5pt, // 五号
  s5: 9pt, // 小五
)

// ================================
// 样式配置
// ================================

#let default-config = (
  // 字号设置
  text-size: font-size.n5,
  author-size: font-size.n5,
  title-size: font-size.s2,
  title1-size: font-size.s3,
  title2-size: font-size.n4,
  title3-size: font-size.s4,
  // 字体设置
  title-font: (font.en_serif, font.zh_hei),
  author-font: (font.en_sans_serif, font.zh_shusong),
  body-font: (font.en_serif, font.zh_shusong),
  heading-font: (font.en_serif, font.zh_shusong),
  caption-font: (font.en_serif, font.zh_kai),
  header-font: (font.en_serif, font.zh_kai),
  strong-font: (font.en_serif, font.zh_hei),
  emph-font: (font.en_serif, font.zh_kai),
  raw-font: (font.en_code, font.zh_hei),
  // 间距设置
  spacing: 1.02em,
  leading: 1.02em,
  indent: 2em,
  small-space: 1em,
  block-space: 0.75em,
  // 颜色设置
  raw-color: rgb("#f0f0f0"),
  problem-color: rgb(241, 241, 255),
  summary-color: rgb(240, 248, 255),
  // 列表样式
  list-marker: ([•], [◦], [▶]),
  enum-numbering: ("1.", "(1)", "①", "a."),
  // 表格样式
  table-stroke: 0.08em,
  table-header-stroke: 0.05em,
)

#let config-state = state("easy-paper-config", default-config)

// ================================
// 全局状态
// ================================

// 全局title状态
#let title-state = state("document-title", "")

// ================================
// 工具函数
// ================================

// ================================
// 学术组件
// ================================

// 通用框组件
#let custom-block(
  title: none,
  color: rgb(245, 245, 245),
  config: auto,
  it,
) = context {
  let config = if config == auto { config-state.get() } else { config }

  set text(font: config.emph-font)
  set par(first-line-indent: (amount: config.indent, all: false))
  let body = if title != none {
    strong(title) + h(config.block-space) + it
  } else {
    it
  }

  block(
    fill: color,
    inset: 8pt,
    radius: 2pt,
    width: 100%,
    body,
  )
}

// 题目框
#let problem-counter = counter("problem")
#let problem(it) = context {
  let config = config-state.get()
  custom-block(
    title: [
      #problem-counter.step()
      题目 #context problem-counter.display().
    ],
    color: config.problem-color,
    config: config,
    it,
  )
}

// 解答框
#let solution(it) = context {
  let config = config-state.get()
  set enum(numbering: "(1)")
  set par(first-line-indent: (amount: config.indent, all: false))
  let body = [*解答.*] + h(config.block-space) + it
  block(
    inset: 8pt,
    below: config.leading,
    width: 100%,
    body,
  )
}

// 总结框
#let summary(it) = context {
  let config = config-state.get()
  custom-block(
    title: [总结.],
    color: config.summary-color,
    config: config,
    it,
  )
}

// 三线表格
#let three-line-table(it, config: auto) = context {
  let config = if config == auto { config-state.get() } else { config }

  if it.children.any(c => c.func() == table.hline) {
    return it
  }

  let meta = it.fields()
  meta.stroke = none
  meta.remove("children")

  let header = it.children.find(c => c.func() == table.header)
  let cells = it.children.filter(c => c.func() == table.cell)

  if header == none {
    let columns = meta.columns.len()
    header = table.header(..cells.slice(0, columns))
    cells = cells.slice(columns)
  }

  return table(
    ..meta,
    table.hline(stroke: config.table-stroke),
    header,
    table.hline(stroke: config.table-header-stroke),
    ..cells,
    table.hline(stroke: config.table-stroke),
  )
}

#let header-style(heading, config) = {
  set text(font: config.header-font)
  let title = title-state.get()
  block(
    width: 100%,
    stroke: (bottom: 1pt + gray),
    inset: (bottom: 4pt),
    grid(
      columns: (1fr, 1fr),
      align(left, title), align(right, heading),
    ),
  )
}

#let prev-header = context {
  let config = config-state.get()
  let headings = query(heading.where(level: 1).before(here()))
  if headings.len() == 0 {
    return
  }
  let level = counter(heading.where(level: 1)).display("1")
  let heading = level + h(config.small-space) + headings.last().body
  header-style(heading, config)
}

#let next-header = context {
  let config = config-state.get()
  let headings = query(heading.where(level: 1).after(here()))
  if headings.len() == 0 {
    return
  }
  let count = counter(heading.where(level: 1)).get().first() + 1
  let level = numbering("1", count)
  let heading = level + h(config.small-space) + headings.first().body
  header-style(heading, config)
}

// 标题
#let make-title(
  title: "",
  author: "",
  date: none,
  abstract: none,
  keywords: (),
  config: (:),
) = {
  set par(spacing: 1.2em, leading: 1.2em)
  // 主标题
  align(center)[
    #block(
      text(
        font: config.title-font,
        weight: "bold",
        config.title-size,
        title,
      ),
    )
    #v(0.5em)
  ]

  // 作者
  if author != "" {
    set text(config.author-size, font: config.author-font)
    align(center, author)
  }

  // 日期
  if date != none {
    date = if date == auto {
      datetime.today().display("[year]年[month]月[day]日")
    } else {
      date
    }
    set text(config.author-size, font: config.author-font)
    align(center, date)
  }

  // 摘要和关键词
  if abstract != none [
    *摘要：* #abstract

    #if keywords != () [
      *关键字：* #keywords.join("；")
    ]
  ]
}

// ================================
// 主模板函数
// ================================

#let easy-paper(
  title: "",
  author: "",
  date: none,
  abstract: none,
  keywords: (),
  config: (:),
  body,
) = {
  let config = default-config + config
  config-state.update(config)
  title-state.update(title)
  show table: three-line-table.with(config: config)

  // 文档设置
  // set document(author: author, title: title, date: date, keywords: keywords)

  // 页面设置
  set page(
    numbering: "1",
    number-align: center,
    header: prev-header,
    header-ascent: config.leading,
  )

  // 基础样式设置
  set heading(numbering: "1.1")
  set text(
    font: config.body-font,
    lang: "zh",
    region: "cn",
    size: config.text-size,
  )
  set par(
    first-line-indent: (amount: 2em, all: true),
    justify: true,
    leading: config.leading,
    spacing: config.spacing,
  )
  set enum(
    indent: config.indent,
    full: true,
    numbering: (..n) => {
      n = n.pos()
      let level = n.len()
      let number = config.enum-numbering.at(level - 1, default: "1.")
      numbering(number, ..n.slice(level - 1))
    },
  )
  set list(
    indent: config.indent,
    marker: config.list-marker,
  )
  set math.equation(numbering: "(1)")
  set underline(evade: false)
  set bibliography(style: "gb-7714-2015-numeric")

  // ================================
  // 标题样式
  // ================================

  show heading: set text(font: config.heading-font)
  show heading: set block(above: 1.3em, below: 1.3em)
  show heading: it => block({
    if it.numbering != none {
      counter(heading).display() + h(config.small-space)
    }
    it.body
  })

  show heading.where(level: 1): it => {
    set align(center)
    set text(config.title1-size)
    set heading(numbering: "1")
    it
  }
  show heading.where(level: 2): set text(config.title2-size)
  show heading.where(level: 3): set text(config.title3-size)

  // ================================
  // 元素样式
  // ================================

  // 数学公式：无标签则不编号
  show math.equation: it => {
    set block(breakable: true)
    if it.block and not it.has("label") [
      #counter(math.equation).update(v => v - 1)
      #math.equation(it.body, block: true, numbering: none)#label("_")
    ] else {
      it
    }
  }

  // 图表样式
  show figure: set text(font: config.caption-font)
  show figure.where(kind: table): set figure.caption(position: top)
  show table: set text(font: config.body-font)

  // 列表样式
  show list: it => {
    set list(indent: 0em)
    set enum(indent: 0em)
    it
  }
  show enum: it => {
    set list(indent: 0em)
    set enum(indent: 0em)
    it
  }
  show terms: set text(font: config.caption-font)

  // 文字样式
  show strong: set text(font: config.strong-font)
  show emph: set text(font: config.emph-font)
  show ref: set text(red)
  show link: it => {
    set text(blue)
    underline(it)
  }

  // 代码样式
  show raw: set text(font: config.raw-font, size: config.text-size)
  show raw.where(block: true): set block(
    width: 100%,
    fill: luma(245),
    inset: 10pt,
    radius: 4pt,
    stroke: luma(200) + 0.5pt,
  )

  // ================================
  // 文档标题部分
  // ================================
  make-title(
    title: title,
    author: author,
    date: date,
    abstract: abstract,
    keywords: keywords,
    config: config,
  )

  // 正文内容
  body
}


// Typst custom formats typically consist of a 'typst-template.typ' (which is
// the source code for a typst template) and a 'typst-show.typ' which calls the
// template's function (forwarding Pandoc metadata values as required)
//
// This is an example 'typst-show.typ' file (based on the default template  
// that ships with Quarto). It calls the typst function named 'article' which 
// is defined in the 'typst-template.typ' file. 
//
// If you are creating or packaging a custom typst template you will likely
// want to replace this file and 'typst-template.typ' entirely. You can find
// documentation on creating typst templates here and some examples here:
//   - https://typst.app/docs/tutorial/making-a-template/
//   - https://github.com/typst/templates
#show: easy-paper.with(
  title: "流程图",
  date: "2026-02-07",
)

= Introduction
<introduction>
#emph[TODO] Create an example file that demonstrates the formatting and features of your format.

= More Information
<more-information>
You can learn more about creating custom Typst templates here:

#link("https://quarto.org/docs/prerelease/1.4/typst.html#custom-formats")

```r
library(tidyverse)
```

#block[
```
── Attaching core tidyverse packages ──────────────────────── tidyverse 2.0.0 ──
✔ dplyr     1.1.4     ✔ readr     2.1.5
✔ forcats   1.0.1     ✔ stringr   1.5.1
✔ ggplot2   4.0.1     ✔ tibble    3.3.0
✔ lubridate 1.9.4     ✔ tidyr     1.3.1
✔ purrr     1.0.4     
── Conflicts ────────────────────────────────────────── tidyverse_conflicts() ──
✖ dplyr::filter() masks stats::filter()
✖ dplyr::lag()    masks stats::lag()
ℹ Use the conflicted package (<http://conflicted.r-lib.org/>) to force all conflicts to become errors
```

]
```r
library(survival)
library(tidycmprsk)
library(ggsurvfit)
mgus2$etime <- ifelse(mgus2$pstat==0, mgus2$futime, mgus2$ptime)
mgus2$event.type <- ifelse(mgus2$pstat==0, 2*mgus2$death, 1)
mgus2$pcm <- ifelse(mgus2$event.type==1,1,0)
mgus2$death <- ifelse(mgus2$event.type==2,1,0)
mgus2$event <- ifelse(mgus2$event.type > 0,1,0)
mgus2 <- mgus2%>%as_tibble()%>%
  mutate(event.type = factor(event.type, levels = c(0, 1, 2), labels = c("Censor", "PCM", "Death")))
set.seed(124)
mgus2%>%sample_n(5)%>%select(-c(dxyr,hgb,creat,mspike))%>%tinytable::tt()
```

#show figure: set block(breakable: true)

#block[ // start block

  #let style-dict = (
    // tinytable style-dict after
  )

  #let style-array = ( 
    // tinytable cell style after
  )

  // Helper function to get cell style
  #let get-style(x, y) = {
    let key = str(y) + "_" + str(x)
    if key in style-dict { style-array.at(style-dict.at(key)) } else { none }
  }

  // tinytable align-default-array before
  #let align-default-array = ( left, left, left, left, left, left, left, left, left, left, left, ) // tinytable align-default-array here
  #show table.cell: it => {
    if style-array.len() == 0 { return it }
    
    let style = get-style(it.x, it.y)
    if style == none { return it }
    
    let tmp = it
    if ("fontsize" in style) { tmp = text(size: style.fontsize, tmp) }
    if ("color" in style) { tmp = text(fill: style.color, tmp) }
    if ("indent" in style) { tmp = pad(left: style.indent, tmp) }
    if ("underline" in style) { tmp = underline(tmp) }
    if ("italic" in style) { tmp = emph(tmp) }
    if ("bold" in style) { tmp = strong(tmp) }
    if ("mono" in style) { tmp = math.mono(tmp) }
    if ("strikeout" in style) { tmp = strike(tmp) }
    if ("smallcaps" in style) { tmp = smallcaps(tmp) }
    tmp
  }

  #align(center, [

  #table( // tinytable table start
    columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto, auto, auto),
    stroke: none,
    rows: auto,
    align: (x, y) => {
      let style = get-style(x, y)
      if style != none and "align" in style { style.align } else { left }
    },
    fill: (x, y) => {
      let style = get-style(x, y)
      if style != none and "background" in style { style.background }
    },
 table.hline(y: 1, start: 0, end: 11, stroke: 0.05em + black),
 table.hline(y: 6, start: 0, end: 11, stroke: 0.1em + black),
 table.hline(y: 0, start: 0, end: 11, stroke: 0.1em + black),
    // tinytable lines before

    // tinytable header start
    table.header(
      repeat: true,
[id], [age], [sex], [ptime], [pstat], [futime], [death], [etime], [event.type], [pcm], [event],
    ),
    // tinytable header end

    // tinytable cell content after
[1345], [81], [F], [109], [0], [109], [0], [109], [Censor], [0], [0],
[167], [54], [F], [118], [1], [172], [0], [118], [PCM], [1], [1],
[1002], [73], [M], [48], [0], [48], [1], [48], [Death], [0], [1],
[261], [64], [F], [229], [0], [229], [0], [229], [Censor], [0], [0],
[728], [74], [F], [60], [1], [73], [0], [60], [PCM], [1], [1],

    // tinytable footer after

  ) // end table

  ]) // end align

] // end block
== 公式
<公式>
$ P (x lt.eq k) = sum_i^k f (x) $

#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge
#set text(size: 10pt, font: "Noto Serif")
#set page("presentation-4-3")
#set par(
  first-line-indent: 0em,
  spacing: 0.65em,
)

#diagram(
  //debug:3,
  node-shape:rect,
  node-stroke: 1pt,
  node((0,0), [Screened (N=...)]),
  edge((0,0), (0,1), "-|>"),
  node((0,1), [Randomized Enrollment (N=...)]),

  // --- Top Exclusion Box ---
  node((1.1, 0.4), align(left)[
    Screening Failure (N=...) \
 Reason： \
    1.Reason 1 (n=...) \
    2.Reason 2 (n=...) \
    ...... \
    Screened And Enrolled Failure (N=...) \
 Reason： \
    1.Reason 1 (n=...) \
    2.Reason 2 (n=...)
  ], inset: 6pt),
  edge((0, 0.4), (1.1, 0.4), "-|>"),

  // --- Branching Logic ---
  edge((0, 1), (0, 1.4), "-"),
  edge((0, 1.4), (-0.7, 1.4), (-0.7, 2), "-|>"), // Branch Left
  edge((0, 1.4), (0.7, 1.4), (0.7, 2), "-|>"),  // Branch Right

  // --- Left Column (Group A) ---
  node((-0.7, 2), [Fasting and Post-high-fat Meal \ (N=...)]),
  edge((-0.7, 2), (-0.7, 3), "-|>"),
  node((-0.7, 3), [Administered \ (N=...)]),
  edge((-0.7, 3), (-0.7, 4.5), "-|>"),
  node((-0.7, 4.5), [Completion (N=...)]),
  
  // Left Withdrawal
  node((-1.8, 3.7), align(left)[
    Early Withdrawal \ (N=...) \
 Reason： \
    1.Reason 1 (n=...) \
    2.Reason 2 (n=...)
  ], inset: 5pt),
  edge((-0.7, 3.7), (-1.8, 3.7), "-|>"),

  // --- Right Column (Group B) ---
  node((0.7, 2), [Post-high-fat Meal and Fasting \ (N=...)]),
  edge((0.7, 2), (0.7, 3), "-|>"),
  node((0.7, 3), [Administered \ (N=...)]),
  edge((0.7, 3), (0.7, 4.5), "-|>"),
  node((0.7, 4.5), [Completion (N=...)]),
  
  // Right Withdrawal
  node((1.8, 3.7), align(left)[
    Early Withdrawal \ (N=...) \
 Reason： \
    1.Reason 1 (n=...) \
    2.Reason 2 (n=...)
  ], inset: 5pt),
  edge((0.7, 3.7), (1.8, 3.7), "-|>"),
)



#diagram(
  node-shape:rect,
  node-stroke: 1pt, 
node((0, 0), [Screened ($N=...$)]),
  node((0, 1.5), [Enrolled ($N=...$)]),
  node((0, 3), [Administered ($N=...$)]),
  node((0, 4.5), [Completion ($N=...$)]),
  
  // Vertical Edges
  edge((0, 0), (0, 1.5), "-|>"),
  edge((0, 1.5), (0, 3), "-|>"),
  edge((0, 3), (0, 4.5), "-|>"),
  
  // Right Side (Tighter positioning)
  // Branch 1
  edge((0, 0.6), (1.8, 0.6),  "-|>"), 
  node((1.8, 0.75), align(left)[
    Screening Failure ($N=...$)\
    Reason:\
    1.Reason 1 ($n=...$)\
    2.Reason 2 ($n=...$)\
    ......\
    Screened And Enrolled Failure ($n=...$)
  ]),

  // Branch 2
  edge((0, 3.6), (1.8, 3.6), "-|>"),
  node((1.8, 3.75), align(left)[
    Early Withdrawal ($N=...$)\
    Reason:\
    1.Reason 1 ($n=...$)\
    2.Reason 2 ($n=...$)
  ]),
)




