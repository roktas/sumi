# frozen_string_literal: true

require "fileutils"
require "yaml"

require_relative "../showcase"

module Sumi
  module Showcase
    # Renders the machine-readable DSL catalog into Markdown for the agent skill and llms-full.txt.
    # @api private
    module Catalog
      CALLABLE_NOTE = [
        "Build an anonymous callable with `SVG.Module { ... }`.",
        "For an existing or explicitly declared module, use `extend SVG::Module`.",
        "Use `extend SVG::Modules` for an owned module tree.",
        "Public instance methods are drawing steps; private and protected methods are helpers.",
        "Each invocation uses a fresh callable receiver rather than the document object."
      ].join(" ").freeze
      COMPACT_HEADER = <<~MARKDOWN
        # DSL Catalog

        This offline index lists every documented Sumi DSL word for the installed version with a tested call form.
        Use it to find an exact word, call shape, provider, and context before you check the installed gem YARD
        for full signatures, options, and errors.

        - **Context:** `script` words are bare in `.sumi` scripts and `SVG.<Word>` in library code (`SVG(...)` works bare in both; `Load` requires an active script execution). `inkscape` words require the `:inkscape` profile or an explicit mixin. Words marked `(callable)` follow the callable-module contract in [ruby.md](ruby.md).
        - **Provider → gem:** `toplevel`, `facade`, and `rake helper` live in `sumie`; all other providers live in `sumi-graphics` (mostly under `lib/sumi/graphics/mixtures/`).
      MARKDOWN
        .rstrip
        .freeze
      private_constant :CALLABLE_NOTE, :COMPACT_HEADER

      extend self

      # Loads the YAML DSL catalog file.
      # @param path [String] path to `dsl.yml`
      # @return [Hash] parsed catalog data
      def load(path) = YAML.safe_load_file(path)

      # Renders a compact offline DSL index for the packaged agent skill.
      # @param data [Hash] parsed `dsl.yml` data
      # @return [String] Markdown document
      def compact(data)
        entries = flatten_entries(data)
        rows = entries.map { table_row(it) }.join("\n")

        <<~MARKDOWN
          #{COMPACT_HEADER}

          ## By Task

          #{theme_lines(data, entries).join("\n")}

          ## Words

          | Word | Context | Provider | Call | Summary |
          | --- | --- | --- | --- | --- |
          #{rows}
        MARKDOWN
      end

      # Renders the task-grouped index for full documentation output.
      # @param data [Hash] parsed `dsl.yml` data
      # @return [String] Markdown list
      def index(data)
        entries = flatten_entries(data)
        data
          .fetch("themes")
          .map do |theme|
            words = theme_words(entries, theme.fetch("id"))
            "- **#{theme.fetch("title")}:** #{theme.fetch("summary")} Words: #{words}."
          end
          .join("\n")
      end

      # Renders full Markdown entries for one alphabetical letter group.
      # @param data [Hash] parsed `dsl.yml` data
      # @param letter [String] letter group key
      # @param base_url [String] site base URL for relative `see` links
      # @return [String] Markdown entries
      def letter(data, letter, base_url:)
        data.fetch("letters").fetch(letter).map { full_entry(it, base_url:) }.join("\n\n")
      end

      # Writes the compact offline catalog to the packaged skill reference path.
      # @param source [String] path to `dsl.yml`
      # @param target [String] output Markdown path
      # @return [String] target path
      def write_skill(source:, target:)
        FileUtils.mkdir_p(File.dirname(target))
        File.write(target, compact(load(source)))
        target
      end

      private

      def flatten_entries(data) = data.fetch("letters").values.flatten

      def theme_lines(data, entries)
        data.fetch("themes").map do |theme|
          "- **#{theme.fetch("title")}:** #{theme_words(entries, theme.fetch("id"))}"
        end
      end

      def theme_words(entries, theme_id)
        entries
          .select { it.fetch("themes").include?(theme_id) }
          .map { "`#{it.fetch("name")}`" }
          .join(", ")
      end

      def table_row(entry)
        context = entry.fetch("context")
        context = "#{context} (callable)" if entry["contract"] == "callable"
        call = call_form(entry).gsub("|", "\\|")
        summary = entry.fetch("summary").gsub("|", "\\|")

        "| `#{entry.fetch("name")}` | `#{context}` | `#{entry.fetch("provider")}` | `#{call}` | #{summary} |"
      end

      def call_form(entry)
        name = entry.fetch("name")
        pattern = /(?<![A-Za-z0-9_])#{Regexp.escape(name)}(?![A-Za-z0-9_?!])/
        line = entry.fetch("code").lines.map(&:strip).grep(pattern).first
        line = line.sub(/\s+#.*\z/, "").sub(/\A[a-z_]\w*\s*=\s*/, "").sub(/\Aend\./, "doc.")
        line.match?(/\bdo(?:\s+\|[^|]+\|)?\z/) ? "#{line} ... end" : line
      end

      def full_entry(entry, base_url:)
        lines = ["##### `#{entry.fetch("name")}`", "", metadata_line(entry), "", entry.fetch("summary")]
        lines.push("", CALLABLE_NOTE) if entry["contract"] == "callable"
        lines.push("", "```ruby", entry.fetch("code").rstrip, "```")
        lines.push("", "See [#{entry.fetch("see_title")}](#{base_url}#{entry.fetch("see")}).") if entry["see"]
        lines.join("\n")
      end

      def metadata_line(entry)
        themes = entry.fetch("themes").map { it.tr("-", " ") }.join(", ")
        "- Provider: `#{entry.fetch("provider")}` | Context: `#{entry.fetch("context")}` | Themes: #{themes}"
      end
    end

    private_constant :Catalog
  end
end
