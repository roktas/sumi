# frozen_string_literal: true

require "fileutils"
require "nokogiri"
require "open3"
require "tmpdir"
require "yaml"

require_relative "../test_helper"

module Sumi
  module Showcase
    class DocAssetsTest < Minitest::Test
      ROOT = File.expand_path("../..", __dir__)
      OVERLAY = File.join(ROOT, "bin/overlay")

      def test_homepage_overlays_match_pacman_sources
        bounds = YAML.safe_load_file(File.join(ROOT, "doc/data/viewboxes.yml")).fetch("pacman")

        %w[light dark].each do |theme|
          source = File.join(ROOT, "doc/data/examples/#{theme}/pacman.sumi")
          asset = File.join(ROOT, "doc/data/hero/#{theme}.svg")

          Dir.mktmpdir("sumi-overlay-") do |directory|
            target = File.join(directory, "pacman-overlay.svg")
            stdout, stderr, status = Open3.capture3(
              OVERLAY,
              "--theme",
              theme,
              "--no-font",
              "--no-frame",
              "--output",
              target,
              source,
              bounds,
              chdir: directory
            )
            assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))
            assert(
              FileUtils.compare_file(asset, target),
              "Regenerate the homepage overlay SVGs with `(cd showcase && bundle exec rake site:hero)`"
            )
          end
        end
      end

      def test_overlay_renders_protractor_with_the_script_dsl
        source = File.join(ROOT, "srv/protractor.sumi")

        Dir.mktmpdir("sumi-overlay-") do |directory|
          stdout, stderr, status = Open3.capture3(OVERLAY, source, chdir: directory)
          assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))
          output = File.join(directory, "protractor-overlay.svg")
          assert_path_exists(output)
          doc = Nokogiri::XML(File.read(output), &:strict)
          assert_includes(doc.at_css("style").text, "@font-face")
          assert_equal(0, doc.css("tspan").count { it.text.empty? })
        end
      end

      def test_overlay_suppresses_output_calls_and_handles_edge_cases
        Dir.mktmpdir("sumi-overlay-") do |directory|
          source = File.join(directory, "drawing.sumi")
          File.write(source, "SVG(width: 20, height: 20).Save('ignored.svg')\n")
          stdout, stderr, status = Open3.capture3(OVERLAY, source, chdir: directory)
          assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))
          assert_path_exists(File.join(directory, "drawing-overlay.svg"))
          refute_path_exists(File.join(directory, "ignored.svg"))

          bare = File.join(directory, "bare.sumi")
          File.write(bare, "SVG(width: 10, height: 10)\n")
          stdout, stderr, status = Open3.capture3(OVERLAY, bare, chdir: directory)
          assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))

          empty = File.join(directory, "empty.sumi")
          File.write(empty, "#!/usr/bin/env -S ruby -S sumi\n# frozen_string_literal: true\n")
          _out, err, empty_status = Open3.capture3(OVERLAY, empty, chdir: directory)
          refute(empty_status.success?)
          assert_includes(err, "must return an SVG document")

          styled = File.join(directory, "styled.sumi")
          File.write(
            styled,
            "SVG(width: 20, height: 20) { css 'rect' => { fill: 'red' }; rect width: 20, height: 20 }\n"
          )
          stdout, stderr, status = Open3.capture3(OVERLAY, styled, chdir: directory)
          assert(status.success?, [stderr, stdout].reject(&:empty?).join("\n"))
          assert_includes(File.read(File.join(directory, "styled-overlay.svg")), "#overlay-artwork rect")

          _out, err, bad_bounds = Open3.capture3(OVERLAY, styled, "1 2", chdir: directory)
          refute(bad_bounds.success?)
          assert_includes(err, "VIEWBOX")

          _out, err, missing = Open3.capture3(OVERLAY, File.join(directory, "missing.sumi"), chdir: directory)
          refute(missing.success?)
          assert_includes(err, "Cannot read")
        end
      end

      def test_local_styles_and_scripts_use_content_hashes
        templates = %w[base.html index.html].map { |name| File.read(File.join(ROOT, "doc/templates", name)) }.join
        assets = %w[
          main.css
          fonts/eb-garamond.woff2
          fonts/jetbrains-mono.woff2
          fonts/public-sans-italic.woff2
          fonts/public-sans.woff2
          giallo-dark.css
          giallo-light.css
          js/copy.js
          js/focus.js
          js/hero.js
          js/menu.js
          js/search.js
          js/tabs.js
          js/theme.js
        ]

        assets.each do |asset|
          assert_match(/get_url\(path=["']#{Regexp.escape(asset)}["'], cachebust=true\)/, templates, asset)
        end
      end

      def test_mermaid_sources_have_portable_inline_svg
        {
          "derender" => "Derender round trip",
          "validation" => "SVG validation lifecycle"
        }.each do |name, title|
          source = File.read(File.join(ROOT, "doc/data/diagrams/#{name}.mmd"))
          svg = File.read(File.join(ROOT, "doc/data/diagrams/#{name}.svg"))

          assert_includes(source, "@mermaid-js/mermaid-cli 12.2.0", name)
          assert_includes(source, "\nflowchart ", name)
          assert_includes(svg, "<title id=\"chart-title-mermaid-#{name}\">#{title}</title>", name)
          refute_includes(svg, "<foreignObject", name)
          refute_includes(svg, "Syntax error", name)
        end
      end
    end
  end
end
