# frozen_string_literal: true

require "rubocop/cop/style/block_delimiters"

module RuboCop
  module Cop
    # Cops that preserve the visual rhythm of executable Sumi DSL source.
    module Sumi
      # Uses braces for one-line blocks and do/end for multiline blocks.
      class BlockDelimiters < Style::BlockDelimiters
      end
    end
  end
end
