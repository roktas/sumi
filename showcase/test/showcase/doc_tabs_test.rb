# frozen_string_literal: true

require "nokogiri"
require "open3"
require "tmpdir"
require "uri"
require "yaml"

require_relative "../test_helper"

module Sumi
  module Showcase
    class DocTabsTest < Minitest::Test
      ROOT = File.expand_path("../..", __dir__)

      def test_templates_and_styles_declare_themed_shadow_previews
        example = File.read(File.join(ROOT, "doc/templates/components/example.html"))
        css = File.read(File.join(ROOT, "doc/sass/_tabs.scss"))

        assert_includes(example, "<div class=\"svg-preview theme-light\"><template shadowrootmode=\"open\">")
        assert_includes(example, "<div class=\"svg-preview theme-dark\"><template shadowrootmode=\"open\">")
        refute_includes(example, "data:image/svg+xml;base64")

        index = File.read(File.join(ROOT, "doc/templates/index.html"))
        assert_includes(index, "<div class=\"hero-overlay theme-light\"><template shadowrootmode=\"open\">")
        assert_includes(index, "<div class=\"hero-overlay theme-dark\"><template shadowrootmode=\"open\">")

        assert_includes(css, ".tabs .svg-preview.theme-light")
        assert_includes(css, ".tabs .svg-preview.theme-dark")
      end

      def test_built_pages_embed_themed_previews_with_view_boxes
        skip("zola unavailable") unless Sumi::F.executable?("zola")

        view_boxes = YAML.safe_load_file(File.join(ROOT, "doc/data/viewboxes.yml"))

        Dir.mktmpdir("sumi-doc-tabs-") do |output|
          stdout, stderr, status = Open3.capture3(
            "zola",
            "build",
            "--output-dir",
            output,
            "--force",
            chdir: File.join(ROOT, "doc")
          )
          assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))

          examples_html = File.read(File.join(output, "examples/index.html"))
          index_html = File.read(File.join(output, "index.html"))

          [examples_html, index_html].each do |html|
            refute_match(/id="svg-(?:light|dark)/, html)
            refute_includes(html, "data:image/svg+xml;base64")
            refute_includes(html, "data:font/woff2;base64")
          end

          examples = Nokogiri::HTML5(examples_html)
          cards = examples.css(".showcase-flow > .tabs[data-example]")
          assert_equal(22, cards.size)

          cards.each do |card|
            name = card["data-example"]
            assert_shadow_pair(card, name, view_boxes[name])
          end

          hero = Nokogiri::HTML5(index_html).at_css(".hero-example")
          assert(hero)
          assert_equal("button", hero["role"])
          assert_equal("0", hero["tabindex"])
          assert_equal("false", hero["aria-pressed"])
          %w[light dark].each do |theme|
            template = hero.at_css(".hero-overlay.theme-#{theme} template[shadowrootmode='open']")
            assert(template, "hero #{theme} shadow template")
            style = template.at_css("style")
            assert_includes(style.text, "hero-artwork-emphasis", "hero #{theme} artwork keyframes")
            assert_includes(style.text, "hero-source-emphasis", "hero #{theme} source keyframes")
            svg = template.at_css("svg")
            assert(svg, "hero #{theme} svg")
            assert_equal("578", svg["width"], "hero #{theme} width")
            assert_equal("430", svg["height"], "hero #{theme} height")
            assert(svg.at_css("#overlay-artwork"), "hero #{theme} #overlay-artwork")
            assert(svg.at_css("#overlay-source"), "hero #{theme} #overlay-source")
          end
        end
      end

      private

      def assert_shadow_pair(container, label, expected_view_box)
        %w[light dark].each do |theme|
          preview = container.at_css(".svg-preview.theme-#{theme}")
          assert(preview, "#{label} #{theme} preview")

          template = preview.at_css("template[shadowrootmode='open']")
          assert(template, "#{label} #{theme} shadow template")

          svg = template.at_css("svg")
          assert(svg, "#{label} #{theme} svg")

          matches = template.inner_html.match(/<svg\b[^>]*>/m).to_s.scan(/\bviewBox=/)
          assert_equal(1, matches.size, "#{label} #{theme} viewBox count")

          actual = svg["viewBox"].to_s
          if expected_view_box
            assert_equal(expected_view_box, actual, "#{label} #{theme} viewBox")
          else
            refute_empty(actual, "#{label} #{theme} viewBox")
          end
        end
      end
    end
  end
end
