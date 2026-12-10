# frozen_string_literal: true

module Sumi
  module Geometry
    # Stateless operations that relate or derive geometry values.
    #
    # `alignment` returns a translation offset, while `align` applies that
    # offset to a copy. Center alignment works on both axes. Edge alignments
    # change only the named axis and preserve the other coordinate. `sweep`
    # derives boundary-to-boundary spans from a closed geometry element, and
    # `sweep!` additionally requires at least one span.
    # @!parse
    #   module Operation
    #     class << self
    #       # Returns an element translated to align with another element.
    #       # Center alignment changes both axes. Edge alignments change only the named axis.
    #       # @param element [Sumi::Geometry::Element] element to move
    #       # @param other [Sumi::Geometry::Element] reference element
    #       # @param alignment [Symbol] one of :center, :left, :right, :top, or :bottom
    #       # @return [Sumi::Geometry::Element] translated element
    #       # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when an argument is not a geometry element
    #       # @raise [Sumi::ArgumentError] when alignment is unknown
    #       # @example Center one rectangle inside another
    #       #   inner = Sumi::Geometry::Rect[4, 2]
    #       #   outer = Sumi::Geometry::Rect[20, 10, position: [5, 5]]
    #       #   Sumi::Geometry::Operation.align(inner, outer).position.deconstruct # => [13.0, 9.0]
    #       def align(element, other, alignment = :center); end
    #
    #       # Returns the offset needed to align one element with another.
    #       # Center alignment includes both axes. Edge alignments return zero on the other axis.
    #       # @param element [Sumi::Geometry::Element] element to move
    #       # @param other [Sumi::Geometry::Element] reference element
    #       # @param alignment [Symbol] one of :center, :left, :right, :top, or :bottom
    #       # @return [Sumi::Geometry::Point] translation offset
    #       # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when an argument is not a geometry element
    #       # @raise [Sumi::ArgumentError] when alignment is unknown
    #       # @example Calculate an offset without moving the element
    #       #   inner = Sumi::Geometry::Rect[4, 2]
    #       #   outer = Sumi::Geometry::Rect[20, 10, position: [5, 5]]
    #       #   Sumi::Geometry::Operation.alignment(inner, outer, :bottom).approx.deconstruct # => [0.0, 13.0]
    #       def alignment(element, other, alignment = :center); end
    #
    #       # Returns the smallest axis-aligned rectangle enclosing all elements.
    #       #
    #       # Each element contributes its existing {Sumi::Geometry::Element#box},
    #       # including zero-size boxes whose positions may still extend the result.
    #       # @param elements [Array<Sumi::Geometry::Element>] elements to enclose
    #       # @return [Sumi::Geometry::Rect] aggregate bounding rectangle
    #       # @raise [Sumi::ArgumentError] when no elements are given
    #       # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when an argument is not a geometry element
    #       # @example Enclose several geometry values
    #       #   a = Sumi::Geometry::Rect[10, 5, position: [2, 3]]
    #       #   b = Sumi::Geometry::Line.([-4, 8], [20, 12])
    #       #   Sumi::Geometry::Operation.box(a, b) # => Rect spanning both elements
    #       def box(*elements); end
    #
    #       # Sweeps parallel lines across a geometry element in both directions.
    #       # `angle` is the direction of the returned lines. `step` is their signed perpendicular spacing.
    #       # Open paths yield no interior spans.
    #       # @param element [Sumi::Geometry::Element] element to intersect
    #       # @param initial [Sumi::Geometry::Point, Array<Numeric>] point on the initial sweep line
    #       # @param angle [Numeric] clockwise sweep line angle in degrees
    #       # @param step [Numeric] signed distance between sweep lines
    #       # @param limit [Integer] maximum iterations per direction
    #       # @yield [lines] optional hook receiving the generated lines
    #       # @yieldparam lines [Array<Sumi::Geometry::Line>] generated sweep lines
    #       # @yieldreturn [void]
    #       # @return [Array<Sumi::Geometry::Line>] generated sweep lines
    #       # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when element is not sweepable
    #       # @raise [Sumi::Geometry::Error] when initial, angle, step, or limit is invalid
    #       # @raise [Sumi::Geometry::Operation::OperationError] when iteration reaches the limit
    #       # @example Generate horizontal spans through a rectangle
    #       #   rect = Sumi::Geometry::Rect[10, 6]
    #       #   lines = Sumi::Geometry::Operation.sweep(rect, initial: [0, 0], angle: 0, step: 2)
    #       #   lines.size                # => 4
    #       #   lines.map(&:length).uniq # => [10.0]
    #       def sweep(element, initial:, angle:, step:, limit: 1_000); end
    #
    #       # Sweeps parallel lines across a geometry element and requires at least one result.
    #       # It has the same geometry as {sweep}, but raises when the result is empty.
    #       # @param element [Sumi::Geometry::Element] element to intersect
    #       # @param initial [Sumi::Geometry::Point, Array<Numeric>] point on the initial sweep line
    #       # @param angle [Numeric] clockwise sweep line angle in degrees
    #       # @param step [Numeric] signed distance between sweep lines
    #       # @param limit [Integer] maximum iterations per direction
    #       # @yield [lines] optional hook receiving the generated lines
    #       # @yieldparam lines [Array<Sumi::Geometry::Line>] generated sweep lines
    #       # @yieldreturn [void]
    #       # @return [Array<Sumi::Geometry::Line>] generated sweep lines
    #       # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when element is not sweepable
    #       # @raise [Sumi::Geometry::Error] when initial, angle, step, or limit is invalid
    #       # @raise [Sumi::Geometry::Operation::OperationError] when no lines are found or iteration reaches the limit
    #       def sweep!(element, initial:, angle:, step:, limit: 1_000); end
    #     end
    #   end
    module Operation
      extend self

      # Raised when an operation starts but cannot complete.
      OperationError = Class.new(Error)

      # Raised when an operation does not apply to the target element.
      OperationInapplicableError = Class.new(Error)

      private

      # Registers one or more public operation methods.
      # @api private
      # @param handler [Module] operation handler module
      # @param operations [Array<Symbol>] operation method names
      # @param variadic [Boolean] true when the operation accepts one or more elements
      # @return [Array<Symbol>] registered operation names
      def register(handler, *operations, variadic: false)
        operations.each { |operation| def_operation(operation, handler, variadic:) }
      end

      def def_operation(operation, handler, variadic: false)
        return def_variadic_operation(operation, handler) if variadic

        define_singleton_method(operation) do |element, *args, **kwargs, &block|
          check_element!(element, handler)

          handler.public_send(operation, element, *args, **kwargs, &block)
        end
      end

      def def_variadic_operation(operation, handler)
        define_singleton_method(operation) do |*elements, **kwargs, &block|
          ArgumentError.("At least one geometric element required") if elements.empty?
          elements.each { check_element!(it, handler) }

          handler.public_send(operation, *elements, **kwargs, &block)
        end
      end

      def check_element!(element, handler)
        OperationInapplicableError.("Not a Geometric Element: #{element}") unless element.is_a?(Element)
        return if handler.applicable?(element)

        OperationInapplicableError.("Operation not applicable to #{element}: #{handler}")
      end
    end
  end
end

require_relative "operation/align"
require_relative "operation/box"
require_relative "operation/sweep"
