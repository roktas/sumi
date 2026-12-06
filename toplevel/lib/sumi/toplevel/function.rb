# frozen_string_literal: true

require "sumi/function"

module Sumi
  module Toplevel
    # Promotes the canonical function helper namespace as `F` in the full top-level DSL.
    #
    # @example Use helper functions inside script mode
    #   SVG do
    #     text F.pluralize("axis")
    #   end
    # @see Sumi::Function
    promote Sumi::Function, :F
  end
end
