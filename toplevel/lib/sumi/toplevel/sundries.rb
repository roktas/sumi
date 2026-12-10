# frozen_string_literal: true

require "sumi/sundries"

module Sumi
  module Toplevel
    # Fits major and minor intervals into a span without drawing SVG elements.
    # @overload Ruler(brut:, unit:, multiple:, margins: [0.0])
    #   @param brut [Numeric] full available span
    #   @param unit [Numeric] minor interval length
    #   @param multiple [Integer] minor intervals per major interval
    #   @param margins [Array<Numeric>] one symmetric or two start/end minimum margins
    #   @return [Sumi::Sundries::Ruler] fitted ruler
    #   @raise [Sumi::ArgumentError] when the span, intervals, or margins are invalid
    # @see Sumi.Ruler
    # @see Sumi::Sundries::Ruler#initialize
    def Ruler(...) = Sundries::Ruler.new(...)

    # Builds a drawable grid fitted inside a graphics canvas.
    #
    # The canvas margins are minimum clearances. Any span left after fitting
    # whole major intervals is shared equally between the opposite margins, so
    # their requested difference is preserved. The returned grid starts at
    # `(0, 0)`. {Sumi::Sundries::Grid#canvas} exposes the fitted page margins.
    # @param canvas [Sumi::Graphics::Canvas] canvas defining page size and margins
    # @param unit [Numeric] minor grid unit
    # @param multiple [Integer] number of minor units in each major interval
    # @return [Sumi::Sundries::Grid] grid fitted to the canvas
    # @raise [Sumi::ArgumentError] when canvas is not a graphics canvas
    # @raise [Sumi::ArgumentError] when unit is not a finite positive number
    # @raise [Sumi::ArgumentError] when multiple is not a positive integer
    # @raise [Sumi::ArgumentError] when canvas dimensions, margins, and grid intervals cannot fit
    # @see Sumi.Grid
    # @see Sumi::Sundries::Grid
    def Grid(canvas, unit:, multiple:)
      ArgumentError.("Must be a Canvas: #{canvas}") unless canvas.is_a?(Graphics::Canvas)

      Sundries::Grid.new(
        x: Sundries::Ruler.new(brut: canvas.width, unit:, multiple:, margins: [canvas.left, canvas.right]),
        y: Sundries::Ruler.new(brut: canvas.height, unit:, multiple:, margins: [canvas.top, canvas.bottom]),
        canvas:
      )
    end

    promote Sundries::Export
  end
end
