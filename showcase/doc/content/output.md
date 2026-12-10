+++
title = "Output"
weight = 15
[extra]
group = "Guides"
+++

A finished document can return SVG text, write SVG to a file or shell pipeline, or convert to PDF or PNG. Set the
canvas and visible geometry before output begins.

## SVG {{ "{#svg}" }}

Choose the operation by its destination:

| Need                                               | Use                           |
| -------------------------------------------------- | ----------------------------- |
| Return a validated, linted SVG String to Ruby      | `call`                        |
| Serialize SVG without running validation or lint   | `Render`                      |
| Write checked SVG beside the active `.sumi` source | `Save`                        |
| Write checked SVG to a specific path               | `Write` or `Save` with a path |
| Print checked SVG to standard output               | `Out`                         |

Library code commonly keeps the document and passes `drawing.call` (or unchecked `drawing.Render` for fragments) to its
own storage or response layer:

```ruby
require "sumi"

drawing = SVG(width: 24, height: 24) { circle cx: 12, cy: 12, r: 10 }
File.write "badge.svg", drawing.call
```

Executable drawings can let the runner derive a path from the source name:

```ruby
#!/usr/bin/env -S ruby -S sumi

SVG width: 24, height: 24 do
  circle cx: 12, cy: 12, r: 10
end.Save
```

For `badge.sumi`, the implicit destination is `badge.svg` in the same directory. `Write "build/badge.svg"` and
`Save "build/badge.svg"` use the given path instead. `Out` writes the same rendered SVG to standard output.

## Input names {{ "{#names}" }}

The `sumi` command reads a file operand, `-`, or standard input when no file is given. Standard input has the logical
name `output.sumi`, so an implicit `Save`, `PDF`, or `PNG` writes `output.svg`, `output.pdf`, or `output.png`.

Use `--as NAME` when a pipeline has a more useful identity. `NAME` is a basename, not a path:

```sh
sumi --as badge < drawing.sumi
```

This evaluates the input as `badge.sumi`, making an implicit `Save` write `badge.svg`. The option also works with a
file operand and keeps the file's directory, so relative `Load` calls still resolve beside the source:

```sh
sumi --as proof drawings/card.sumi
```

Here an implicit `Save` writes `drawings/proof.svg`. Explicit destinations and an explicit `default:` always take
precedence over the logical input name. Applications using `Sumi.execute_file` can set the same logical basename with
its `as:` option. See [Usage](@/usage.md#execute).

## PDF and PNG {{ "{#export}" }}

SVG output needs no native graphics libraries. PDF and PNG conversion is optional and available through document
operations:

```ruby
require "sumi"

canvas = SVG.Canvas width: 40, height: 40, unit: :px
drawing = SVG canvas do
  circle cx: 20, cy: 20, r: 16, fill: "tomato"
end

drawing.PNG "badge.png", dpi: 144
drawing.PDF "badge.pdf"
```

Applications that keep output policy outside the document can call the component directly. The file suffix selects
the format when `format:` is omitted, and the return value is the expanded output path:

```ruby
require "sumi"

canvas = SVG.Canvas width: 40, height: 40, unit: :px
drawing = SVG(canvas) { circle cx: 20, cy: 20, r: 16, fill: "tomato" }
Sumi::Sundries::Export.call drawing.Render, "badge.png", width: 320
```

Export `width` and `height` control output dimensions. They do not replace the SVG canvas, repair its `viewBox`, or
change the drawing's visible geometry. Define those relationships in the document before export. Use `css:` only for
deliberate export-only styling, and use `dpi:` when CSS pixels need a different conversion policy.

Ordinary PDF and PNG output lazily uses Cairo and librsvg, plus Nokogiri and HexaPDF when transferring SVG RDF
metadata (or HexaPDF alone for placeholder stamping). If a required optional gem is missing, Sumi raises a component
error. Ordinary SVG rendering continues to work without these optional dependencies.

### Document metadata {{ "{#document-metadata}" }}

Use root SVG RDF for document title, description, creator, and rights. On an `:inkscape` document, `License` authors
these fields without requiring a license URL. Use a named `License_CC_*` helper only when that license applies.

Ordinary and prepared PDF exports transfer root RDF to PDF XMP and matching Info entries. Nested artwork metadata stays
local to the artwork. The transfer lazily requires `nokogiri` and `hexapdf`.

For a composed publication, call `Sumi::Sundries::Export.metadata` or `Sumi::Sundries::Export.metadata!` after
assembly. Both methods preserve unrelated XMP and attachments, replace the target file atomically, and never infer dates
or license terms.

### Imprint for PDF page metadata and controls {{ "{#editable-pdf}" }}

`Imprint` declares page metadata, editable paint controls, or both for PDF export. It leaves the rendered SVG
unchanged.

During PDF export, Sumi sends the SVG and its declaration to [Toji](https://github.com/roktas/toji), a command-line tool
that prepares a PDF with the declared page metadata and controls. Those controls let you change properties such as
opacity and visibility after export.

If you installed Sumi with Bundler, see [Install Toji for editable PDF](@/start.md#install-toji-for-editable-pdf).

```ruby
require "sumi"

drawing = SVG width: 20, height: 20 do
  g id: "outline" do
    rect width: 10, height: 10, fill: "none", stroke: "black"
  end
  Imprint do
    Page name: "Practice", tags: ["guide"]
    Target "ink", selectors: ["#outline"]
    Param "display", targets: ["ink"], property: "display",
      schema: {type: "string", enum: %w[inline none]}
    Param "opacity", targets: ["ink"], property: "stroke-opacity",
      schema: {type: "number", minimum: 0, maximum: 1}
    Group "Ink", parameters: ["opacity"]
    Profiles "print", name: "Printer", parameters: ["opacity"], profiles: [
      {id: "original", name: "Original", overrides: {}},
      {id: "light", name: "Light", overrides: {opacity: 0.4}}
    ]
  end
end

drawing.PDF "drawing.pdf"
```

**Export and fallback behavior:**

- `PDF` uses Toji automatically when the document has an `Imprint` declaration or a `preview:` PNG is supplied.
- When Toji is absent or preparation fails, default mode (`fallback: true`) warns and falls back to ordinary PDF export.
- `drawing.PDF "prepared.pdf", fallback: false` raises `Sumi::Sundries::Imprint::Error` instead.
- A PDF without a declaration or preview uses ordinary export with no Toji warning. Invalid arguments, filesystem errors,
  and interrupts always raise in both modes.

**Declaration operations:**

- `Page` sets optional `name:` and `tags:` for the physical PDF page. You can use it without paint controls.
- `Target` selects SVG groups or direct `use` placements (`#id` or `#id > use.class`). Every target needs at least one
  `Param` binding. Optional `fill: true` allows eligible closed paths to accept a fill, and `display: "none"` marks an
  authored hidden target.
- `Param` binds one supported paint property with its value schema and optional `value:` override.
- `Group` orders controls. `Profiles` defines named override sets, with an empty first profile for original values.
- `drawing.Imprint` returns a deeply frozen Hash with String keys (or `nil`), and `drawing.Imprint hash` accepts a Hash
  directly. Pass PNG thumbnail bytes separately via `preview:`.
- For standalone SVG strings, pass `declaration:` to `Sumi::Sundries::Export.call` or call `Sumi::Sundries::Imprint.call`.

Prepared export requires the native `toji` executable on `PATH`. Run `toji --help` and make sure that it lists
`imprint`. Export with `fallback: false` to report preparation errors. Run `toji describe prepared.pdf` to inspect the
result.

For documents without RDF, prepared export uses the CLI without the ordinary Ruby export gems.
Sumi gives each parallel call its own temporary directory.
See the [Toji 1.0.0 declaration contract](https://github.com/roktas/toji/blob/v1.0.0/doc/spec/lib.md#svg-declarations)
for exact fields and limits.

### System PDF and raster helpers {{ "{#system-helpers}" }}

`Sumi::Sundries::Export` also wraps headless external CLI backends for batch workflows:

| Helper | External command | Purpose |
| --- | --- | --- |
| `Export.a5_on_a4` / `a5_on_a4!` | `pdfcpu` | Impose A5 pages onto A4 sheets (using built-in defaults) |
| `Export.unite` | `pdfcpu` | Merge multiple PDFs into one file (using built-in defaults) |
| `Export.rsvg` | `rsvg-convert` (librsvg) | Convert an SVG file to PDF or PNG via the CLI |
| `Export.inkscape` | `inkscape` | Convert an SVG file to PDF or PNG through Inkscape |

### Last-minute export CSS

The `css:` option adds a stylesheet to the finished SVG just before conversion. For example, it can hide crop guides
in a PDF without changing the saved SVG:

```ruby
require "sumi"

drawing = SVG width: 40, height: 40 do
  rect width: 40, height: 40, fill: "gold"
  circle class: "guide", cx: 20, cy: 20, r: 16, fill: "none", stroke: "black"
end
drawing.PDF "print.pdf", css: ".guide { display: none; }"
```

This is an export-only adjustment after Sumi's document checks. It does not replace document CSS or bypass the CSS
cascade. Inline styles and `!important` declarations can still take precedence.

CSS insertion accepts well-formed SVG whose final root tag is exactly `</svg>`, followed only by XML whitespace.
Self-closing roots, prefixed root tags, and comments after the root are unsupported with `css:`.
Sumi raises `Sumi::Sundries::Export::ExportError` before it changes the output file for these endings.
Without `css:`, this insertion restriction does not apply.

Sumi escapes the CSS as XML text but does not parse or validate the stylesheet.
`Export.call` runs its optional source callback once after CSS insertion and before ordinary or prepared conversion.
Inspect the final PDF or PNG: export CSS can change size, visibility, and clipping after document validation.

## Replace PDF placeholders {{ "{#pdf-placeholders}" }}

`Sumi::Sundries::Export.stamp` replaces exact placeholder text in a PDF. The placeholder must be a literal string
inside a white text object that matches Sumi's stamp pattern. The active PDF font must support the replacement
characters.

```ruby
require "sumi"

Sumi::Sundries::Export.stamp(
  "certificate.pdf", "certificate-jane-doe.pdf", placeholder: "RECIPIENT", stamp: "Jane Doe"
)
```

A successful replacement writes the destination file and returns `true`.

If the method finds no match, it returns `false` and writes no file. Use `Sumi::Sundries::Export.stamp!` to replace
the input file after a successful rewrite.
