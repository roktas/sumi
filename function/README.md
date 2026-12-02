# Sumi Function

Sumi Function contains the supported `Sumi::F` toolbox shared by Sumi components and advanced extensions. It is not
a general-purpose utility library. Nested helper modules organize the facade implementation and are not consumer
mixins.

## Install

```ruby
gem "sumi-function", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/function"
```

## Require

```ruby
require "sumi/function"
```

## Example

```ruby
Sumi::F.with_precision(12) do
  Sumi::F.eq?(0.1 + 0.2, 0.3) # => true
end
```

The facade also provides `.sumi` file discovery, generated-file output, argv-safe child processes, naming helpers,
and terminal status output. Use the linked API documentation for exact results and failure contracts.

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

This gem needs only Ruby and its Ruby dependencies.

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/function>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
