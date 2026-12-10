# frozen_string_literal: true

require_relative "../test_helper"

module Sumi
  module Standard
    class ErrorsTest < Minitest::Test
      def test_validation_errors_inherit_sumi_error
        [
          InvalidAttributesError,
          InvalidElementsError,
          UnallowedCDataError,
          UnallowedElementsError,
          UnmetConditionError
        ].each { assert_operator(it, :<, ::Sumi::Error) }
      end

      def test_validation_error_formats_context_and_args
        assert_equal("svg", ValidationError.new("svg").message)
        assert_equal("svg: 'foo', 'bar'", ValidationError.new("svg", %i[foo bar]).message)
        assert_equal("svg: 'foo'", ValidationError.new("svg", :foo).to_s)

        error = assert_raises(ValidationError) { ValidationError.("svg", :bad) }
        assert_equal("svg: 'bad'", error.message)
      end

      def test_variant_formats_context_detail_and_args
        assert_equal("svg: Invalid attribute(s)", InvalidAttributesError.new(:svg).message)
        assert_equal("svg: Invalid attribute(s): 'foo'", InvalidAttributesError.new(:svg, :foo).to_s)
      end
    end
  end
end
