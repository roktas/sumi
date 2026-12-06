# frozen_string_literal: true

require_relative "../test_helper"

module Sumi
  module Function
    module String
      class StringTest < Minitest::Test
        def test_demodulize_returns_leaf_name
          [
            "String",
            Function.demodulize(::String),
            "String",
            Function.demodulize("Sumi::Function::String"),
            "Plain",
            Function.demodulize("Plain")
          ].each_slice(2) { |expected, actual| assert_equal(expected, actual) }
        end

        def test_pluralize_handles_common_words
          [
            "",
            Function.pluralize(""),
            "children",
            Function.pluralize("child"),
            "octopi",
            Function.pluralize("octopus"),
            "sheep",
            Function.pluralize("sheep"),
            "words",
            Function.pluralize("words"),
            "CamelOctopi",
            Function.pluralize("CamelOctopus")
          ].each_slice(2) { |expected, actual| assert_equal(expected, actual) }
        end

        def test_pluralize_returns_mutable_strings
          %w[cat child sheep].each do |word|
            refute_predicate(Function.pluralize(word), :frozen?, word)
          end
        end

        def test_pluralize_uses_converted_string
          object = Object.new

          [
            "1s",
            Function.pluralize(1),
            "",
            Function.pluralize(nil),
            "#{object}s",
            Function.pluralize(object)
          ].each_slice(2) { |expected, actual| assert_equal(expected, actual) }
        end
      end
    end
  end
end
