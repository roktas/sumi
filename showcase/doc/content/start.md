+++
title = "Introduction"
weight = 1
[extra]
group = "Start"
+++

Sumi creates SVG with Ruby. Install the command-line toolkit. Then save and run the first drawing.

## Install and run

For macOS and Linux, install the complete toolkit through Homebrew:

```bash
brew install roktas/tap/sumi
```

Save this script as `badge.sumi`:

```ruby
#!/usr/bin/env -S ruby -S sumi

SVG width: 120, height: 60 do
  rect x: 4, y: 4, width: 112, height: 52, rx: 8, fill: "gold"
  circle cx: 60, cy: 30, r: 16, fill: "tomato"
end.Save "badge.svg"
```

Run the script:

```bash
sumi badge.sumi
```

Open `badge.svg` in a browser. The gold panel contains a centered red circle.
Omitting the profile uses `:default`, which supplies the SVG namespace for a standalone file.

For Ruby application use, see [Usage](@/usage.md#libraries). That page explains the shared drawing syntax and the
different script and library operations.

## See a complete drawing

The example tabs use the same files as the test suite. The Ruby tab contains the script. The SVG tab contains its output.

{{<tabs base="meter" dir="../showcase" />}}

## Run an example

If Sumi is installed on your system, run the example from the checkout:

```bash
sumi showcase/srv/meter.sumi
```

To use the gem versions locked by the checkout, run the command through Bundler:

```bash
bundle exec sumi showcase/srv/meter.sumi
```

The script writes `showcase/srv/meter.svg` because it ends with `Save`. To write SVG to standard output instead,
use `Out` in the script.

## Installation details

This installs the `sumi` executable and Ruby. It also installs the Cairo, librsvg, and HexaPDF export stack. The
package includes the headless pdfcpu and Poppler tools. Inkscape remains an optional external backend.

When Sumi is a dependency of a Ruby application, add the umbrella gem to its bundle instead:

```ruby
gem "sumie", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi"
```

The umbrella gem is the right choice for most applications and drawing scripts. It installs the script runner, the
`SVG` facade, the Appendix development extras, and all runtime components.

### Choose a gem

Libraries that need fewer dependencies can install focused component gems:

| Scenario                                                | Install                         | Require                                          |
| ------------------------------------------------------- | ------------------------------- | ------------------------------------------------ |
| Build and render SVG only                               | `sumi-graphics`                | `require "sumi/graphics"`                       |
| Build and validate SVG without the full toolkit         | `sumi-graphics sumi-standard` | `require "sumi/graphics"`                       |
| Use geometry values and transformations without the DSL | `sumi-geometry`                | `require "sumi/geometry"`                       |
| Convert SVG or XML back into Sumi source               | `sumi-derender`                | `require "sumi/derender"`                       |
| Use grids, rulers, tiles, or export integrations        | `sumi-sundries`                | `require "sumi/sundries"`                       |
| Package the agent skill or lint `.sumi` source         | `sumi-appendix`                | `require "sumi/appendix"` or the RuboCop plugin |

For example, a service that only builds SVG can install `sumi-graphics` and use
`Sumi::Graphics.SVG(...)`. The full `SVG` facade and the `sumi` executable belong to the umbrella gem. Add
`sumi-standard` to validate element and attribute names. Bundler installs shared support gems such as
`sumi-function` as transitive dependencies.

SVG-only library use needs no native graphics packages. The Homebrew package already installs the PDF and PNG
dependencies. Applications that install gems directly must provide the optional `cairo`, `rsvg2`, and `hexapdf` gems
and their system libraries. See the
[`sumi-sundries` package guide](https://github.com/roktas/sumi/tree/main/sundries) for those prerequisites.

The full installation also packages Sumi's agent skill. Run `sumi --skill` to locate it, then follow the
[Appendix setup guide](https://github.com/roktas/sumi/tree/main/appendix).

Continue with [Documents](@/documents.md) to choose a canvas and document profile, or browse the tested
[Examples](@/examples.md) for complete drawings.
