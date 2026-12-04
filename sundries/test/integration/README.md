# Toji export integration

`toji.rb` exports four independent Graphics Imprint declarations concurrently through Sundries and the Toji 1.0.0 CLI.
It checks renderer identity, controls, profiles, page metadata, dimensions, QPDF structure, and Toji validation.
It also exports a metadata-only page with a PNG preview.
Prepared export must not load the ordinary Cairo, RSVG2, or HexaPDF export path.
Generated PDFs stay in the repository's ignored `.local/tmp/toji/` directory.

Build the sibling Toji checkout's native preset first, then run from the Sumi root:

```sh
direnv exec . env PATH="$PWD/../toji/.local/var/cpp/build/native:$PATH" bundle exec ./sundries/test/integration/toji.rb
```

The component unit tests run with `bundle exec rake sundries:test graphics:test`.
