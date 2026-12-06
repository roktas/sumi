# frozen_string_literal: true

if ENV["COVERAGE"] == "1"
  require "simplecov"

  SimpleCov.start
end

require "minitest/autorun"
require "minitest/mock"
require "minitest/reporters"
require "minitest/focus"

require "sumi/sundries"

unless defined?(TestHelper)
  module TestHelper
    def assert_geometry_equal(expected, actual)
      if expected.is_a?(::Array) && actual.is_a?(::Array)
        assert_equal(expected.size, actual.size)
        expected.zip(actual).each { |left, right| assert_geometry_equal(left, right) }
      elsif expected.is_a?(Sumi::Geometry::Element) && actual.is_a?(Sumi::Geometry::Element)
        assert(expected.eq?(actual), "Expected #{actual.inspect} to approximately equal #{expected.inspect}")
      else
        assert_equal(expected, actual)
      end
    end
  end

  Minitest::Test.include(TestHelper)
end

Minitest::Reporters.use!([Minitest::Reporters::SpecReporter.new])
