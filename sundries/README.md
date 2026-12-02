# Sumi Sundries

Sumi Sundries contains shared layout objects and optional export tools.

## Install

```ruby
gem "sumi-sundries", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/sundries"
```

## Require

```ruby
require "sumi/sundries"
```

## Example

```ruby
x = Sumi::Sundries::Ruler.new(brut: 80, unit: 1, multiple: 10, margins: [5])
y = Sumi::Sundries::Ruler.new(brut: 50, unit: 1, multiple: 10, margins: [5])
grid = Sumi::Sundries::Grid[x, y]

grid.x.major.lines.size # => 5
grid.canvas.margin.to_a # => [5.0, 5.0, 5.0, 5.0]
```

Rulers, grids, and tiles are inspectable Ruby values. They create no SVG elements by themselves. Pass their geometry
to Sumi Graphics when the document needs it.

## Prepared PDF export

Sumi uses the native Toji CLI for SVG sources with an Imprint declaration or a PNG preview.
Toji reads temporary files through argument arrays and publishes one PDF with the declared metadata and paint controls.
Successful preparation replaces the destination atomically.
Parallel calls use separate temporary directories and share no producer state.

```ruby
require "sumi/sundries"

Sumi::Sundries::Export.call(svg, "drawing.pdf", declaration: declaration)
Sumi::Sundries::Export.call(svg, "prepared.pdf", declaration: declaration, fallback: false)
Sumi::Sundries::Imprint.call(svg, "prepared.pdf", declaration: declaration)
Sumi::Sundries::Imprint.available?
```

`declaration` is a JSON-compatible Hash. `drawing.Imprint` returns its deeply frozen Hash representation.
The declaration's optional `page` object carries `name` and `tags`. The Imprint DSL builds it with `Page`.
Use `preview: png_bytes` for a separate PNG thumbnail. Page annotations and previews also work without editable paint;
the `targets` and `parameters` maps are then empty.
The default `fallback: true` warns and uses ordinary PDF export if Toji cannot prepare the document.
Ordinary PDF export omits declared page metadata, editable controls, and previews.
`fallback: false` raises `Sumi::Sundries::Imprint::Error` if preparation fails.
A document without a declaration or preview uses ordinary export.
`Imprint.call` always requires a successful Toji export and uses the same input validation.
Invalid arguments and filesystem failures remain errors in both modes.
Interrupts cancel export without fallback.
CSS insertion and the source callback run once, including after a fallback.

Toji is optional. Prepared export requires the native [Toji 1.0.0](https://github.com/roktas/toji/releases/tag/v1.0.0)
CLI on `PATH`. Sumi uses `toji imprint` and passes `--preview` when you supply a PNG.
Run `toji --help` and make sure that it lists the `imprint` command. Export a test PDF with `fallback: false`
and use `toji describe prepared.pdf` to read the page name. `Imprint.available?` reports whether the executable
is on `PATH`.

Prepared export without document RDF invokes the CLI without the `cairo`, `rsvg2`, and `hexapdf` Ruby gems.
Ordinary PDF/PNG export and PDF stamping retain their optional Ruby dependencies.
`Imprint.fingerprint` returns the executable digest and native dependency report for output caches, or nil when Toji is absent.

## Document metadata

PDF export reads document-root SVG RDF and writes equivalent XMP in ordinary and
prepared output. It accepts the `dc:title`, `dc:description`, `dc:creator`,
`dc:publisher`, `dc:date`, `dc:language`, `dc:rights`, and `cc:license` fields.
Nested artwork metadata is not used. Literal text, RDF arrays, and a single
`x-default` language alternative are supported. Duplicate document fields and other
language alternatives raise `Sumi::ArgumentError` instead of discarding information.

For a composed PDF, supply its publication metadata after assembly:

```ruby
Sumi::Sundries::Export.metadata("assembled.pdf", "publication.pdf",
  title: "Stroke Practice", description: "A collection of practice sheets.",
  creator: "A. Creator", rights: "Copyright © 2026 A. Creator. All rights reserved.")
Sumi::Sundries::Export.metadata!("publication.pdf", title: "Revised Title")
```

The supported keyword names match the RDF fields without namespace prefixes.
`creator`, `publisher`, `date`, and `language` accept a String or an Array of Strings.
Other fields accept a String. Supplied fields replace the corresponding document
properties. Other XMP, pages, and attachments are retained. Title, description, and
creator also update the PDF Info title, subject, and author. No dates are added.
The destination is replaced atomically after a successful write.

RDF transfer and PDF metadata editing lazily require `nokogiri` and `hexapdf`.
Install them separately when using these features:

```sh
gem install nokogiri hexapdf
```

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

Basic ruler, grid, and tile helpers need only Ruby dependencies. Installing `sumi-sundries` does not install native
export gems.

The `a5_on_a4` helpers require the `pdfcpu` command. They use its built-in defaults without personal pdfcpu configuration.

Ordinary PDF/PNG export helpers load the optional Ruby gems `cairo`, `rsvg2`, and `hexapdf` only when export is used. Install
their system libraries and gems separately:

```sh
sudo apt-get update
sudo apt-get install -y libcairo2-dev libgdk-pixbuf-2.0-dev libgirepository1.0-dev libglib2.0-dev librsvg2-dev pkg-config
gem install cairo rsvg2 hexapdf
```

On macOS with Homebrew:

```sh
brew install cairo gdk-pixbuf gobject-introspection librsvg pkg-config
gem install cairo rsvg2 hexapdf
```

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/sundries>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
