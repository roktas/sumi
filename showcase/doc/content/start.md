+++
title = "Introduction"
weight = 1
[extra]
group = "Start"
+++

Sumi creates SVG drawings with Ruby.

## Install and run

On macOS and Linux, install Sumi with Homebrew.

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

To use Sumi in a Ruby application, see [Library usage](@/usage.md#libraries).

## See a complete drawing

The meter has ten LEDs. The Ruby script dims the last three.

{{<example name="meter" />}}

## Run an example

If you cloned the repository and Sumi is installed on your system, run the example from the checkout:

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

The Homebrew formula installs Ruby, the `sumi` and `imus` commands, and the PDF and PNG export dependencies.
It includes Toji for editable PDF and `pdfcpu` for headless PDF operations. Inkscape remains an optional external backend.

For a Ruby application, use Ruby 4.0 or newer and add the umbrella gem to the application's Gemfile.

> **Gem name.** Use `sumie` in the Gemfile and `require "sumi"` in Ruby. The `sumi` gem on RubyGems is a separate project.

```ruby
gem "sumie", git: "https://github.com/roktas/sumi.git",
  tag: "v1.0.0", require: "sumi"
```

`sumie` installs the script runner, the `SVG` facade, the Appendix development tools, and all runtime components.

### Install Toji for editable PDF

If you installed Sumi with Bundler and need [PDF export with `Imprint`](@/output.md#editable-pdf), install Toji separately.

```bash
brew install roktas/tap/toji
```

### Choose a gem

Libraries that need fewer dependencies can install focused component gems:

| Scenario                                                | Install                         | Require                                          |
| ------------------------------------------------------- | ------------------------------- | ------------------------------------------------ |
| Build and render SVG only                               | `sumi-graphics`                | `require "sumi/graphics"`                       |
| Build and validate SVG without the full toolkit         | `sumi-graphics`, `sumi-standard` | `require "sumi/graphics"`                       |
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
