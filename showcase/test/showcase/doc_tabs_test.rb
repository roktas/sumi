# frozen_string_literal: true

require "nokogiri"
require "open3"
require "tmpdir"
require "yaml"

require_relative "../test_helper"

module Sumi
  module Showcase
    class DocTabsTest < Minitest::Test
      ROOT = File.expand_path("../..", __dir__)

      def test_templates_and_styles_declare_themed_shadow_previews
        tabs = File.read(File.join(ROOT, "doc/templates/components/tabs.html"))
        index = File.read(File.join(ROOT, "doc/templates/index.html"))
        css = File.read(File.join(ROOT, "doc/static/css/main.css"))

        [tabs, index].each do |template|
          assert_includes(template, "<div class=\"svg-preview theme-light\"><template shadowrootmode=\"open\">")
          assert_includes(template, "<div class=\"svg-preview theme-dark\"><template shadowrootmode=\"open\">")
          refute_includes(template, "data:image/svg+xml;base64")
        end

        assert_includes(css, ".tabs .svg-preview.theme-light")
        assert_includes(css, ".tabs .svg-preview.theme-dark")
      end

      def test_built_pages_embed_themed_previews_with_view_boxes
        skip("zola unavailable") unless Sumi::F.executable?("zola")

        view_boxes = YAML.safe_load_file(File.join(ROOT, "doc/data/preview-view-boxes.yml"))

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
            refute_match(/id="(?:svg|hero-pacman)-(?:light|dark)/, html)
            refute_includes(html, "data:image/svg+xml;base64")
          end

          examples = Nokogiri::HTML5(examples_html)
          cards = examples.css(".showcase-flow > .tabs[data-tab-base]")
          assert_equal(20, cards.size)

          cards.each do |card|
            base = card["data-tab-base"]
            assert_shadow_pair(card, base, view_boxes[base])
          end

          hero = Nokogiri::HTML5(index_html).at_css(".hero-preview")
          assert(hero)
          assert_shadow_pair(hero, "hero-pacman", view_boxes.fetch("pacman"))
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
