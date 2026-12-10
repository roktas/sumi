# frozen_string_literal: true

require_relative "test_helper"

require "nokogiri"
require "sumi/showcase/minitest"

module Sumi
  module Showcase
    class IntegrationTest < Minitest::Test
      EXAMPLES = Showcase.const_get(:Test, false)::Suite.new(File.expand_path("#{__dir__}/../srv"))

      def test_guidesheets_share_visible_bounds
        squared, copperplate = %w[squared copperplate].map do |name|
          Nokogiri::XML(File.read(File.expand_path("../srv/#{name}.svg", __dir__)))
        end

        %w[width height viewBox].each do |attribute|
          assert_equal(squared.root[attribute], copperplate.root[attribute], attribute)
        end

        frames = [squared, copperplate].map { it.at_xpath("//*[@class=\"frame rule\"]") }
        %w[x y width height].each do |attribute|
          assert_equal(frames[0][attribute], frames[1][attribute], attribute)
        end

        paths = copperplate.xpath("//*[@class=\"rule major horizontal\" or @class=\"rule major vertical\"]")
        majors = paths.map { |path| path["d"] }
        [
          "M 0 0 L 0 60",
          "M 0 0 L 90 0",
          "M 0 60 L 90 60",
          "M 90 0 L 90 60"
        ].each { assert_includes(majors, it) }
      end

      def test_all_valid_outputs_are_identical
        EXAMPLES.valids.each do |script|
          result = script.run_passive

          assert_empty(result.err, script.name)
          assert_equal(::File.read(script.svg).chomp, result.out, script.name)
        end
      end

      def test_ruler_ticks_match_layers_and_positions
        svg = Nokogiri::XML(File.read(File.expand_path("../srv/ruler.svg", __dir__)))

        assert_equal("geometricPrecision", svg.root["shape-rendering"])

        expected = {
          "minors" => [(1...150).reject { (it % 5).zero? }, 2],
          "halves" => [(5...150).step(10).to_a, 4],
          "majors" => [(10...150).step(10).to_a, 6]
        }

        expected.each do |layer, (xs, length)|
          paths = svg.xpath(
            "//*[@id=\"#{layer}\"]/svg:path[@class=\"#{layer}\"]",
            "svg" => "http://www.w3.org/2000/svg"
          )
          actual = paths.map { it["d"] }.sort
          want = xs.flat_map { |x| ["M #{x} 0 v #{length}", "M #{x} 20 v -#{length}"] }.sort
          assert_equal(want, actual, layer)
        end

        labels = svg.xpath("//*[@id=\"labels\"]//*[@class=\"labels\"]").map { [it["x"].to_i, it.text] }
        assert_equal((1..14).map { |cm| [cm * 10, cm.to_s] }, labels)
      end

      def test_hatch_draws_lines_below_ellipse_stroke
        svg = Nokogiri::XML(File.read(File.expand_path("../srv/hatch.svg", __dir__)))
        elements = svg.root.element_children

        assert_operator(elements.size, :>, 2)
        assert_equal("ellipse", elements.first.name)
        assert_equal("#f8e6f8", elements.first["fill"])
        assert_nil(elements.first["stroke"])
        assert(elements[1...-1].all? { it.name == "path" })
        assert_equal("ellipse", elements.last.name)
        assert_equal("none", elements.last["fill"])
        assert_equal("blue", elements.last["stroke"])
      end
    end
  end
end
