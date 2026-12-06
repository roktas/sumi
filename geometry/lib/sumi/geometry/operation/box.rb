# frozen_string_literal: true

module Sumi
  module Geometry
    module Operation
      # Bounding-box aggregation operation implementation.
      # @api private
      module Box
        extend self

        # Returns the smallest axis-aligned rectangle enclosing all elements.
        # @param elements [Array<Sumi::Geometry::Element>] elements to enclose
        # @return [Sumi::Geometry::Rect] aggregate bounding rectangle
        def box(*elements)
          boxes = elements.map(&:box)

          Rect.from_corners(minimum_corner(boxes), maximum_corner(boxes))
        end

        # Reports whether the box handler can operate on an element.
        # @api private
        # @param element [Object] candidate element
        # @return [Boolean]
        def applicable?(element) = element.respond_to?(:box) && element.method(:box).owner != Element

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
      end

      register(Box, :box, variadic: true)

      private_constant :Box
    end
  end
end
