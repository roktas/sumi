# frozen_string_literal: true

if ENV["COVERAGE"] == "1"
  require "simplecov"

  SimpleCov.start
end

require "minitest/autorun"
require "minitest/mock"
require "minitest/reporters"
require "minitest/focus"

require "sumi/derender"
require "sumi/graphics"

Minitest::Test.include(Sumi::Graphics)
Minitest::Test.const_set(
  :SVG,
  Module.new { def self.Document(*, **, &) = Sumi::Graphics.document(*, **, &) }
)

Minitest::Reporters.use!([Minitest::Reporters::SpecReporter.new])
