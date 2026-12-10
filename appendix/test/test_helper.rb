# frozen_string_literal: true

if ENV["COVERAGE"] == "1"
  require "simplecov"

  SimpleCov.start
end

require "minitest/autorun"
require "minitest/focus"
require "minitest/reporters"

require "sumi-appendix"

Minitest::Reporters.use!([Minitest::Reporters::SpecReporter.new])
