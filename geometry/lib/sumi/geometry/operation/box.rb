# frozen_string_literal: true

module Sumi
  module Geometry
    module Operation
      # Returns the smallest axis-aligned rectangle enclosing all elements.
      #
      # Each element contributes its existing {Sumi::Geometry::Element#box},
      # including zero-size boxes whose positions may still extend the result.
      # @param elements [Array<Sumi::Geometry::Element>] elements to enclose
      # @return [Sumi::Geometry::Rect] aggregate bounding rectangle
      # @raise [Sumi::ArgumentError] when no elements are given
      # @raise [Sumi::Geometry::Operation::OperationInapplicableError] when an argument is not a geometry element
      # @example Enclose several geometry values
      #   a = Sumi::Geometry::Rect[10, 5, position: [2, 3]]
      #   b = Sumi::Geometry::Line.([-4, 8], [20, 12])
      #   Sumi::Geometry::Operation.box(a, b) # => Rect spanning both elements
      def box(*elements)
        validate_box_elements(elements)
        boxes = elements.map(&:box)

        Rect.from_corners(minimum_corner(boxes), maximum_corner(boxes))
      end

      private

      def maximum_corner(boxes)
        [
          boxes.map { it.position.x + it.width }.max,
          boxes.map { it.position.y + it.height }.max
        ]
      end

      def minimum_corner(boxes)
        [
          boxes.map { it.position.x }.min,
          boxes.map { it.position.y }.min
        ]
      end

      def validate_box_elements(elements)
        ArgumentError.("At least one geometric element required") if elements.empty?

        elements.each do |element|
          OperationInapplicableError.("Not a Geometric Element: #{element}") unless element.is_a?(Element)
        end
      end
    end
  end
end
