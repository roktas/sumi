# frozen_string_literal: true

require "fileutils"

require_relative "../showcase"
require_relative "catalog"

module Sumi
  module Showcase
    # Generates `llms.txt` and `llms-full.txt` from canonical Sumi documentation sources.
    # @api private
    # rubocop:disable-next Metrics/ModuleLength
    module LLMs
      BASE_URL = "https://sumi.alef.tr"
      GROUPS = %w[Start Guides Reference].freeze
      PAGE_SUMMARIES = {
        "api" => "Component gem index, API stability boundaries, and Ruby YARD reference links.",
        "dsl" => "Task-grouped and alphabetical catalog of every Sumi DSL word with runnable examples.",
        "examples" => "Tested complete `.sumi` drawings covering shapes, transforms, tiles, grids, and hatching.",
        "start" => "Install Sumi with Homebrew or Bundler, choose component gems, and run a first drawing."
      }.freeze
      RUBY_PREAMBLE = "#!/usr/bin/env -S ruby -S sumi\n# frozen_string_literal: true\n"
      TAGLINE = "> Ruby 4.0+ toolkit for creating, converting, and exporting SVG drawings through a Ruby DSL."
      Page = Data.define(:slug, :title, :weight, :group, :body)
      private_constant :BASE_URL, :GROUPS, :PAGE_SUMMARIES, :Page, :RUBY_PREAMBLE, :TAGLINE

      extend self

      # Builds the concise `llms.txt` documentation index.
      # @param root [String] repository root directory
      # @return [String] Markdown index in `llmstxt.org` format
      def index(root:)
        <<~MARKDOWN
          # Sumi

          #{TAGLINE}

          Install the CLI with `brew install roktas/tap/sumi`, or add `gem "sumie"` and `require "sumi"` in Ruby.
          Coding agents with local filesystem access can install the packaged skill reported by `sumi --skill`.
          For a single-file reference containing all guides, examples, and the DSL catalog, read [llms-full.txt](#{BASE_URL}/llms-full.txt).

          #{group_sections(load_pages(root))}

          ## Full Documentation

          - [Complete Documentation (llms-full.txt)](#{BASE_URL}/llms-full.txt): All guides, runnable showcase examples, the DSL catalog, and core drawing rules in one file.

          ## Optional

          - [Ruby API Reference](#{BASE_URL}/api/ruby/): YARD reference for exact signatures, return values, and errors.
          - [Source Repository](https://github.com/roktas/sumi): Multi-gem Ruby source, tests, and changelog.
          - [Agent Skill](https://github.com/roktas/sumi/tree/main/appendix/agents/skills/sumi): Packaged coding-agent skill distributed with `sumi-appendix`.
        MARKDOWN
      end

      # Builds the single-file `llms-full.txt` reference.
      # @param root [String] repository root directory
      # @return [String] complete plain Markdown documentation
      def full(root:)
        catalog = Catalog.load(File.join(root, "showcase/doc/data/dsl.yml"))
        pages = load_pages(root).map { render_page(it, root:, catalog:) }.join("\n\n")

        <<~MARKDOWN
          # Sumi — Complete Documentation

          #{TAGLINE}

          - Website: #{BASE_URL}/
          - Concise index: #{BASE_URL}/llms.txt
          - Ruby API reference: #{BASE_URL}/api/ruby/
          - Local agent skill: run `sumi --skill` after installing Sumi

          #{core_contract(root)}

          #{pages}
        MARKDOWN
      end

      # Writes `llms.txt` and `llms-full.txt` into `output_dir`.
      # @param root [String] repository root directory
      # @param output_dir [String] target directory
      # @return [Array<String>] written file paths
      def write(root:, output_dir:)
        FileUtils.mkdir_p(output_dir)
        paths = [File.join(output_dir, "llms.txt"), File.join(output_dir, "llms-full.txt")]
        File.write(paths[0], index(root:))
        File.write(paths[1], full(root:))
        paths
      end

      private

      def group_sections(pages)
        GROUPS
          .filter_map do |group|
            grouped = pages.select { it.group == group }
            next if grouped.empty?

            items = grouped.map { "- [#{it.title}](#{BASE_URL}/#{it.slug}/): #{page_summary(it)}" }.join("\n")
            <<~MARKDOWN
              ## #{group}

              #{items}
            MARKDOWN
              .rstrip
          end
          .join("\n\n")
      end

      def core_contract(root)
        skill = File.read(File.join(root, "appendix/agents/skills/sumi/SKILL.md"))
        section = skill[/^## Core Contract\n(.*?)(?=^## |\z)/m, 1]&.strip
        ArgumentError.("Missing Core Contract section in SKILL.md") if section.nil? || section.empty?

        body = section.gsub(/\s*Read\s+\[[^\]]+\]\([^)]+\)[^.]*\./m, "")

        <<~MARKDOWN
          ## Core Contract

          #{body}
        MARKDOWN
          .rstrip
      end

      def load_pages(root)
        Dir[File.join(root, "showcase/doc/content/*.md")]
          .reject { File.basename(it) == "_index.md" }
          .map { parse_page(it) }
          .sort_by { [GROUPS.index(it.group) || GROUPS.size, it.weight, it.slug] }
      end

      def parse_page(path)
        _empty, head, body = File.read(path).split("+++", 3)
        Page[
          File.basename(path, ".md"),
          head[/^title\s*=\s*"([^"]+)"/, 1],
          head[/^weight\s*=\s*(\d+)/, 1].to_i,
          head[/^group\s*=\s*"([^"]+)"/, 1],
          body.strip
        ]
      end

      def page_summary(page)
        PAGE_SUMMARIES.fetch(page.slug) do
          para = page.body.split(/\n\n+/).first.to_s.gsub(/\s+/, " ").gsub(/\[([^\]]+)\]\([^)]+\)/, "\\1").strip
          para[/\A.+?\./] || para
        end
      end

      def render_page(page, root:, catalog:)
        rendered = render_body(page.body, slug: page.slug, root:, catalog:)

        <<~MARKDOWN
          ## #{page.title}

          Source: #{BASE_URL}/#{page.slug}/

          #{rendered.strip}
        MARKDOWN
          .rstrip
      end

      def render_body(body, slug:, root:, catalog:)
        body
          .split(/(^```[^\n]*\n.*?^```$)/m)
          .each_with_index
          .map { |part, idx| idx.odd? ? part : clean_prose(part, slug:, root:, catalog:) }
          .join
      end

      def clean_prose(text, slug:, root:, catalog:)
        result = rewrite_links(strip_markup(text), slug:)
        expand_shortcodes(result, root:, catalog:).gsub(/\n{3,}/, "\n\n")
      end

      def strip_markup(text)
        text
          .gsub(%r{<svg\b[^>]*>.*?</svg>|<sup\b[^>]*>.*?</sup>|<summary>.*?</summary>}m, "")
          .gsub(%r{\s*<a\b[^>]*role="doc-backlink"[^>]*>.*?</a>}, "")
          .gsub(%r{</?(?:details|div|p)\b[^>]*>}, "")
          .gsub(%r{<code>([^<]+)</code>}, "`\\1`")
          .gsub(%r{<a\s+href="([^"]+)"[^>]*>([^<]+)</a>}, "[\\2](\\1)")
          .gsub(/\s*\{\{\s*"\{#[^}]+\}"\s*\}\}/, "")
          .gsub(/^(?:\[[^\]]+\]\(#letter-[a-z]+\)(?: ·)?\s*)+\n?/, "")
      end

      def rewrite_links(text, slug:)
        text
          .gsub(/^(#+)\s+/) { "#{"#" * (Regexp.last_match(1).length + 1)} " }
          .gsub(%r{\]\(@/([^)#]+)\.md(#[^)]+)?\)}) { "](#{BASE_URL}/#{Regexp.last_match(1)}/#{Regexp.last_match(2)})" }
          .gsub(/\]\((#[^)]+)\)/) { "](#{BASE_URL}/#{slug}/#{Regexp.last_match(1)})" }
      end

      def expand_shortcodes(text, root:, catalog:)
        text
          .gsub(%r{\{\{<example\s+([^>]+?)\s*/>\}\}}) { render_example(Regexp.last_match(1), root:) }
          .gsub(%r{\{\{<diagram\s+name="([^"]+)"\s*/>\}\}}) { render_diagram(Regexp.last_match(1), root:) }
          .gsub(%r{\{\{<dsl\.index\s*/>\}\}}) { Catalog.index(catalog) }
          .gsub(%r{\{\{<dsl\.letter\s+letter="([^"]+)"\s*/>\}\}}) do
            Catalog.letter(catalog, Regexp.last_match(1), base_url: BASE_URL)
          end
      end

      def render_example(attrs, root:)
        source = File
          .read(File.join(root, "showcase/srv/#{attrs[/name="([^"]+)"/, 1]}.sumi"))
          .delete_prefix(RUBY_PREAMBLE)
          .strip
        title = attrs[/title="([^"]+)"/, 1]
        heading = title ? "### #{title}\n\n" : ""

        "\n#{heading}```ruby\n#{source}\n```\n"
      end

      def render_diagram(name, root:)
        source = File.read(File.join(root, "showcase/doc/data/diagrams/#{name}.mmd")).sub(/\A%%[^\n]*\n/, "").strip

        <<~MARKDOWN
          ```mermaid
          #{source}
          ```
        MARKDOWN
          .rstrip
      end
    end

    private_constant :LLMs
  end
end
