# frozen_string_literal: true

require_relative "test_helper"
require "sumi"
require "nokogiri"
require "open3"
require "rbconfig"
require "tmpdir"

module Sumi
  module Appendix
    class SkillTest < Minitest::Test
      ROOT = File.expand_path("../agents/skills/sumi", __dir__)

      def test_local_references_exist
        Dir[File.join(ROOT, "**/*.md")].each do |file|
          prose = File.read(file).gsub(/^```.*?^```$/m, "")
          prose.scan(/\]\(([^)]+)\)/).flatten.each do |link|
            next if link.start_with?("http://", "https://")

            path, anchor = link.split("#", 2)
            target = path.empty? ? file : File.expand_path(path, File.dirname(file))

            assert_path_exists(target, "#{file}: #{link}")
            next if anchor.nil? || anchor.empty?

            assert_includes(heading_anchors(target), anchor, "#{file}: missing anchor ##{anchor} in #{target}")
          end
        end
      end

      def test_offline_catalog_lists_core_and_callable_words
        catalog = File.read(File.join(ROOT, "references/catalog.md"))

        assert_includes(catalog, "# DSL Catalog")
        assert_includes(catalog, "## By Task")
        assert_includes(catalog, "## Words")
        assert_includes(catalog, "| Word | Context | Provider | Call | Summary |")
        assert_includes(catalog, "SVG.<Word>")
        assert_includes(catalog, "`sumi-graphics`")
        %w[SVG Translate Tile Canvas Draw Imprint Call base].each do |word|
          assert_includes(catalog, "| `#{word}` |", word)
        end

        assert_includes(catalog, "`Ruler brut: 180, unit: 1, multiple: 10`")
        assert_includes(catalog, "`Grid canvas, unit: 1, multiple: 10`")
        assert_includes(catalog, "`TileX \"ticket-holes\", n: 8, d: 6 do ... end`")
        assert_includes(catalog, "`document (callable)`")
        assert_includes(catalog, "`module (callable)`")
      end

      def test_complete_saved_svg_recipes
        [
          {
            name: "dsl",
            heading: "Minimal Forms",
            matching: %r{\A#!/usr/bin/env},
            output: "badge.svg",
            shape: "circle",
            mode: :script
          },
          {
            name: "dsl",
            heading: "Minimal Forms",
            matching: /\Arequire "sumi"/,
            output: "badge.svg",
            shape: "circle",
            mode: :library
          },
          {
            name: "ruby",
            heading: "Preserve the DSL Shape",
            matching: /\ASVG width: 16/,
            output: "mark.svg",
            shape: "rect",
            mode: :library
          }
        ].each do |recipe|
          Dir.mktmpdir do |dir|
            Dir.chdir(dir) do
              source = example(recipe[:name], recipe[:heading], matching: recipe[:matching])
              if recipe[:mode] == :script
                result = Sumi.execute(source, file: "recipe.sumi")
                raise result.error if result.error?
              else
                run_library(source)
              end

              xml = Nokogiri::XML(File.read(recipe[:output]), &:strict)
              assert_equal("http://www.w3.org/2000/svg", xml.root.namespace.href)
              assert_operator(xml.root["width"].to_f, :>, 0)
              assert_equal(1, xml.xpath("//*[local-name()='#{recipe[:shape]}']").size)
            end
          end
        end
      end

      def test_prefer_sumi_words_recipe_renders_valid_svg
        source = example("ruby", "Prefer Sumi Words Over Raw Strings and Boilerplate")
        output = run_library("puts begin\n#{source}\nend")
        xml = Nokogiri::XML(output, &:strict)

        assert_equal("-4 -4 40 20", xml.root["viewBox"])
        assert_equal("translate(20 6) rotate(45, 24, 10)", xml.at_css("rect")["transform"])
      end

      def test_library_recipes_render_expected_attributes
        [
          {name: "layout", heading: "Alignment", shape: "rect", attribute: "transform", expected: "translate(19 10)"},
          {name: "ruby", heading: "Callable Modules", shape: "text", attribute: "class", expected: "badge"},
          {
            name: "derender",
            heading: "Choose the Relationship",
            matching: /\bEvaluate\b/,
            shape: "circle",
            attribute: "r",
            expected: "4"
          }
        ].each do |recipe|
          source = example(recipe[:name], recipe[:heading], matching: recipe[:matching])
          output = run_library("puts begin\n#{source}\nend")
          xml = Nokogiri::XML(output, &:strict)
          assert_equal(recipe[:expected], xml.at_xpath("//*[local-name()='#{recipe[:shape]}']")[recipe[:attribute]])
        end
      end

      def test_pdf_recipes
        [
          [/drawing\.PNG/, true],
          [/Sumi::Sundries::Export\.call/, false]
        ].each do |pattern, expect_png|
          Dir.mktmpdir do |dir|
            Dir.chdir(dir) do
              run_library(example("output", "PDF", matching: pattern))
              assert_equal("%PDF-", File.binread("badge.pdf", 5))
              next unless expect_png

              assert_equal("\x89PNG\r\n\x1a\n".b, File.binread("badge.png", 8))
              assert_equal([160, 160], File.binread("badge.png", 8, 16).unpack("N2"))
            end
          end
        end
      end

      def test_include_recipe_preserves_internal_references
        Dir.mktmpdir do |dir|
          Dir.chdir(dir) do
            File.write(
              "brand.svg",
              <<~SVG
                <svg xmlns="http://www.w3.org/2000/svg">
                  <title>Brand</title>
                  <g id="logo" transform="translate(2 3)">
                    <defs><path id="mark" d="M 0 0 L 4 4"/></defs>
                    <use href="#mark"/>
                  </g>
                </svg>
              SVG
            )
            run_library(example("derender", "Choose the Relationship", matching: /\bInclude\s+"brand\.svg"/))
            xml = Nokogiri::XML(File.read("badge.svg"), &:strict)
            assert_equal("translate(2 3)", xml.at_css("g#logo")["transform"])
            assert_equal("mark", xml.at_css("defs path")["id"])
            assert_equal("#mark", xml.at_css("use")["href"])

            run_library(example("derender", "Choose the Relationship", matching: /\bEvaluateChildrenFile\b/))
            root = Nokogiri::XML(File.read("artwork.svg"), &:strict).root
            assert_equal(%w[title g], root.element_children.map(&:name))
            assert_equal("mark", root.at_css("defs path")["id"])
            assert_equal("#mark", root.at_css("use")["href"])
          end
        end
      end

      private

      def run_library(source)
        output, error, status = Open3.capture3(RbConfig.ruby, "-rsumi", "-e", source)
        assert_predicate(status, :success?, error)
        assert_empty(error)
        output
      end

      def heading_anchors(file)
        File
          .read(file)
          .gsub(/^```.*?^```$/m, "")
          .scan(/^\#{1,6}\s+(.+)$/)
          .flatten
          .map { |heading| heading.downcase.gsub(/[^\w\s-]/, "").strip.gsub(/\s+/, "-") }
      end

      def example(name, heading, matching: nil)
        content = File.read(File.join(ROOT, "references", "#{name}.md"))
        section = content[/^## #{Regexp.escape(heading)}\n(.*?)(?=^## |\z)/m, 1]
        assert(section, "Missing section ## #{heading} in references/#{name}.md")

        blocks = section.scan(/^```ruby\n(.*?)^```$/m).flatten
        blocks = blocks.grep(matching) if matching
        assert_equal(1, blocks.size, "Expected 1 ruby block in #{name}.md ##{heading}")
        blocks.first
      end
    end
  end
end
