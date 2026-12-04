# Sumi Appendix

Sumi Appendix packages development extras for the Sumi SVG DSL: an agent skill and RuboCop rules for readable
`.sumi` source. Installing the umbrella `sumie` gem installs the matching Appendix version. A project that only needs
the development extras can install this package separately:

```ruby
gem "sumi-appendix", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/appendix"
```

## Require

The package version is available without loading RuboCop:

```ruby
require "sumi/appendix"
```

## Agent skill

For a complete user installation (including the native `toji` CLI for prepared PDF export), install Sumi with Homebrew
on macOS or Linux:

```sh
brew install roktas/tap/toji roktas/tap/sumi
```

Locate the skill without guessing a Homebrew prefix or Cellar version:

```sh
sumi --skill
```

The command prints one validated absolute path and nothing else. It fails when the `sumi-appendix` version does not
match Sumi. It also fails when `SKILL.md` is missing. Homebrew reports a stable path below its `opt` tree. An agent's
skill directory can safely link to it. Homebrew keeps that path current across upgrades.

Coding agents look for skills in different directories. Paste this prompt into the agent you want to configure:

> Run `sumi --skill`. Install the reported directory as a user-level skill named `sumi` using this agent product's
> supported skill location. Use a symbolic link because this is a stable Homebrew path. Report the destination and
> whether a new session is required.

If you install `sumie` with Bundler, run the query inside the bundle:

```sh
bundle exec sumi --skill
```

Gem paths contain the package version and can disappear after an upgrade. Copy the complete reported directory into
the agent's skill location instead of keeping a long-lived symbolic link, then repeat the copy after updating Sumi.
The skill uses progressive disclosure to route an agent through the DSL, SVG rendering semantics, Geometry and
Sundries helpers, Derender, and output workflows.

## RuboCop

Add the gem to development dependencies when the umbrella gem is not already present:

```ruby
gem "sumi-appendix", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: false
```

Then enable the plugin in `.rubocop.yml`:

```yaml
plugins:
  - sumi-appendix
```

Run RuboCop through the application's bundle:

```sh
bundle exec rubocop
```

The plugin adds `*.sumi` files to RuboCop and checks the DSL's deliberate source shape: optional parentheses are
omitted from statement-like calls, one-line blocks use braces, multiline blocks use `do`/`end`, and strings use double
quotes. Parentheses remain valid where Ruby needs them or they clarify a compact chained expression.

### With rubyfmt

`rubyfmt` remains authoritative for ordinary Ruby. Keep `.sumi` files hand-formatted and let Sumi Appendix inspect
their DSL-specific shape:

```yaml
inherit_gem:
  rubocop-rubyfmt:
    - config/full.yml

plugins:
  - rubocop-rubyfmt
  - sumi-appendix
```

Add the scripts to `.rubyfmtignore` so `rubyfmt` does not erase the shape the plugin protects:

```text
*.sumi
**/*.sumi
```

## Ruby compatibility

Requires Ruby 4.0.0 or newer. CI verifies the development Ruby from `.ruby-version`.

## Native prerequisites

This gem needs only Ruby and its Ruby dependencies.

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/appendix>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
