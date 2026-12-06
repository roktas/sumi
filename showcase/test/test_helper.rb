# frozen_string_literal: true

if ENV["COVERAGE"] == "1"
  require "simplecov"

  SimpleCov.start
end

require "minitest/autorun"
require "minitest/reporters"
require "minitest/focus"

require "sumi"

Minitest::Test.include(Sumi)

Minitest::Reporters.use!([Minitest::Reporters::SpecReporter.new])
