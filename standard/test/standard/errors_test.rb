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
    end
  end
end
