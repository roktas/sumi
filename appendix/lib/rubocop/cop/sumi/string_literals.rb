# frozen_string_literal: true

require "rubocop/cop/style/string_literals"

module RuboCop
  module Cop
    module Sumi
      # Uses double-quoted strings consistently in Sumi DSL source.
      class StringLiterals < Style::StringLiterals
      end
    end
  end
end
