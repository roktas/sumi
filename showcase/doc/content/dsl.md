+++
title = "DSL Catalog"
weight = 20
[extra]
group = "Reference"
+++

The DSL has two related vocabularies. Lowercase calls such as `rect`, `circle`, and `linearGradient` are SVG element
names. The full Sumi toolkit recognizes standard elements. It checks their attributes, content, and nesting before
writing the document.

Sumi's drawing words usually begin with a capital letter. This makes operations such as `Tile`, `Rotate`, and
`Include` easy to distinguish from SVG element names. The catalog also lists lowercase Sumi words such as `css`,
`layer`, and `base`. The API reference covers ordinary Ruby methods and full signatures.

## SVG elements {{ "{#svg-elements}" }}

Use SVG element names directly and nest containers naturally:

```ruby
SVG :minimal do
  g id: "badge" do
    circle cx: 12, cy: 12, r: 10
    text "S", x: 12, y: 16, "text-anchor": "middle"
  end
end.Out
```

Use [`Element`](#element) for foreign XML, qualified names, or a name that collides with Ruby. See
[Documents](@/documents.md) for the validation lifecycle and the
[MDN SVG element reference](https://developer.mozilla.org/en-US/docs/Web/SVG/Reference/Element) for the standard
element vocabulary.

### Internal element data

An attribute name that starts with `-` stores internal element data. Sumi keeps the value in memory, but does not write
it to SVG. Use `-context` with [`Ancestral`](#ancestral). [`Duplicate`](#duplicate) and
[`Disidentify`](#disidentify) use `-id` to retain a source id without rendering it.

## Browse by task {{ "{#browse-by-task}" }}

Some words appear in more than one group. `Include`, for example, belongs to both composition and round trip. `Grid`
belongs to layout and script tools.

{{<dsl.index />}}

## Alphabetical index {{ "{#alphabetical-index}" }}

[_](#letter-symbol) · [A](#letter-a) · [B](#letter-b) · [C](#letter-c) · [D](#letter-d) · [E](#letter-e) ·
[F](#letter-f) · [G](#letter-g) · [H](#letter-h) · [I](#letter-i) · [L](#letter-l) · [M](#letter-m) ·
[N](#letter-n) · [O](#letter-o) · [P](#letter-p) · [R](#letter-r) · [S](#letter-s) · [T](#letter-t) ·
[V](#letter-v) · [W](#letter-w)

### _ {{ "{#letter-symbol}" }}

{{<dsl.letter letter="_" />}}

### A {{ "{#letter-a}" }}

{{<dsl.letter letter="A" />}}

### B {{ "{#letter-b}" }}

{{<dsl.letter letter="B" />}}

### C {{ "{#letter-c}" }}

{{<dsl.letter letter="C" />}}

### D {{ "{#letter-d}" }}

{{<dsl.letter letter="D" />}}

### E {{ "{#letter-e}" }}

{{<dsl.letter letter="E" />}}

### F {{ "{#letter-f}" }}

{{<dsl.letter letter="F" />}}

### G {{ "{#letter-g}" }}

{{<dsl.letter letter="G" />}}

### H {{ "{#letter-h}" }}

{{<dsl.letter letter="H" />}}

### I {{ "{#letter-i}" }}

{{<dsl.letter letter="I" />}}

### L {{ "{#letter-l}" }}

{{<dsl.letter letter="L" />}}

### M {{ "{#letter-m}" }}

{{<dsl.letter letter="M" />}}

### N {{ "{#letter-n}" }}

{{<dsl.letter letter="N" />}}

### O {{ "{#letter-o}" }}

{{<dsl.letter letter="O" />}}

### P {{ "{#letter-p}" }}

{{<dsl.letter letter="P" />}}

### R {{ "{#letter-r}" }}

{{<dsl.letter letter="R" />}}

### S {{ "{#letter-s}" }}

{{<dsl.letter letter="S" />}}

### T {{ "{#letter-t}" }}

{{<dsl.letter letter="T" />}}

### V {{ "{#letter-v}" }}

{{<dsl.letter letter="V" />}}

### W {{ "{#letter-w}" }}

{{<dsl.letter letter="W" />}}
