# frozen_string_literal: true

require "fileutils"
require "tmpdir"

require_relative "../test_helper"

require "sumi/showcase/catalog"
require "sumi/showcase/llms"

module Sumi
  module Showcase
    class LLMsTest < Minitest::Test
      REPO_ROOT = File.expand_path("../../..", __dir__)

      def test_catalog_write_skill_writes_compact_reference
        source = File.join(REPO_ROOT, "showcase/doc/data/dsl.yml")

        Dir.mktmpdir("sumi-catalog-") do |dir|
          target = File.join(dir, "references/catalog.md")

          assert_equal(target, Catalog.write_skill(source:, target:))
          assert_equal(Catalog.compact(Catalog.load(source)), File.read(target))
        end
      end

      def test_index_follows_llmstxt_structure_and_navigation_order
        index = LLMs.index(root: REPO_ROOT)

        assert(index.start_with?("# Sumi\n\n> "))
        assert_includes(index, "sumi --skill")
        assert_includes(index, "https://sumi.alef.tr/llms-full.txt")
        assert_includes(index, "https://sumi.alef.tr/api/ruby/")

        group_positions = ["## Start", "## Guides", "## Reference", "## Full Documentation", "## Optional"].map do |
            heading
          |
          position = index.index(heading)
          assert(position, "Missing heading #{heading}")
          position
        end

        assert_equal(group_positions.sort, group_positions)

        Dir[File.join(REPO_ROOT, "showcase/doc/content/*.md")].each do |file|
          slug = File.basename(file, ".md")
          next if slug == "_index"

          assert_includes(index, "(https://sumi.alef.tr/#{slug}/)", slug)
        end
      end

      def test_index_falls_back_to_opening_paragraph_for_unlisted_page
        Dir.mktmpdir("sumi-llms-root-") do |root|
          content = File.join(root, "showcase/doc/content")
          FileUtils.mkdir_p(content)
          File.write(
            File.join(content, "custom.md"),
            <<~MARKDOWN
              +++
              title = "Custom"
              weight = 99
              [extra]
              group = "Guides"
              +++

              Custom guide summary line.
            MARKDOWN
          )

          index = LLMs.index(root:)

          assert_includes(index, "- [Custom](https://sumi.alef.tr/custom/): Custom guide summary line.")
          refute_includes(index, "## Start")
          assert_includes(index, "## Guides")
        end
      end

      def test_full_expands_guides_examples_diagrams_and_dsl_catalog
        full = LLMs.full(root: REPO_ROOT)

        assert(full.start_with?("# Sumi — Complete Documentation\n\n> "))
        assert_includes(full, "## Core Contract")
        refute_match(%r{\]\(references/}, full)
        refute_includes(full, "↩")
        refute_match(/\]\(#/, full)
        refute_includes(full, "#letter-a")
        assert_empty(full.scan(/\{\{.*?\}\}/))
        assert_empty(full.scan(%r{@/[^\s)]+}))

        outside = full
          .split(/(^```[^\n]*\n.*?^```$)/m)
          .each_with_index
          .filter_map { |part, idx| part if idx.even? }
          .join
        assert_empty(outside.scan(/<(?:div|details|summary|svg|p|sup|a|code)\b[^>]*>/i))

        assert_includes(full, "### Pokey\n\n```ruby\nSVG width: 100, height: 101 do")
        assert_includes(full, "```\n\n### Pacman\n\n```ruby")
        assert_includes(full, "```mermaid\nflowchart TD")
        assert_includes(full, "##### `Align`")
        assert_includes(full, "See [geometry alignment](https://sumi.alef.tr/geometry/#alignment).")
        assert_includes(full, "Build an anonymous callable with `SVG.Module { ... }`.")
        assert_includes(full, "https://sumi.alef.tr/documents/")
        assert_includes(full, "[Execute source](https://sumi.alef.tr/usage/#execute)")
      end

      def test_full_rejects_missing_core_contract
        Dir.mktmpdir("sumi-llms-missing-") do |root|
          FileUtils.mkdir_p(File.join(root, "showcase/doc/data"))
          FileUtils.mkdir_p(File.join(root, "showcase/doc/content"))
          FileUtils.mkdir_p(File.join(root, "appendix/agents/skills/sumi"))
          File.write(File.join(root, "showcase/doc/data/dsl.yml"), "themes: []\nletters: {}\n")
          File.write(File.join(root, "appendix/agents/skills/sumi/SKILL.md"), "# Sumi\n")

          assert_raises(Sumi::ArgumentError) { LLMs.full(root:) }
        end
      end

      def test_write_creates_llms_and_llms_full_files
        Dir.mktmpdir("sumi-llms-out-") do |dir|
          output_dir = File.join(dir, "public")
          paths = LLMs.write(root: REPO_ROOT, output_dir:)

          assert_equal([File.join(output_dir, "llms.txt"), File.join(output_dir, "llms-full.txt")], paths)
          assert_equal(LLMs.index(root: REPO_ROOT), File.read(paths[0]))
          assert_equal(LLMs.full(root: REPO_ROOT), File.read(paths[1]))
        end
      end
    end
  end
end
