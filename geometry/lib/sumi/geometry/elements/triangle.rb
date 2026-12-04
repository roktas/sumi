# frozen_string_literal: true

module Sumi
  module Geometry
    # Generated superclass for Triangle.
    # @api private
    TriangleBase = Element.lined(3)
    private_constant :TriangleBase

    # Closed three-sided element built from non-collinear segments or points. Every construction path rejects
    # degenerate triangles. Affine operations retain Triangle when the transformed points remain non-degenerate.
    # @!method self.call(*points)
    #   Builds a triangle from three boundary points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] three boundary points
    #   @return [Sumi::Geometry::Triangle]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or form a degenerate triangle
    # @!method self.from_segments(segment_a, segment_b, position: Origin)
    #   Builds a triangle from two adjacent segments and derives the closing side.
    #   @param segment_a [Sumi::Geometry::Segment, Array<Numeric>] first adjacent segment
    #   @param segment_b [Sumi::Geometry::Segment, Array<Numeric>] second adjacent segment
    #   @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
    #   @return [Sumi::Geometry::Triangle]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or form a degenerate triangle
    # @!method self.from_points(*points)
    #   Builds a triangle from three boundary points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] three boundary points
    #   @return [Sumi::Geometry::Triangle]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or form a degenerate triangle
    # @!attribute [r] A
    #   @return [Sumi::Geometry::Point] first vertex
    # @!attribute [r] B
    #   @return [Sumi::Geometry::Point] second vertex
    # @!attribute [r] C
    #   @return [Sumi::Geometry::Point] third vertex
    # @!attribute [r] AB
    #   @return [Sumi::Geometry::Line] side from A to B
    # @!attribute [r] BC
    #   @return [Sumi::Geometry::Line] side from B to C
    # @!attribute [r] CA
    #   @return [Sumi::Geometry::Line] side from C to A
    # @!method perimeter
    #   Returns the closed path perimeter.
    #   @return [Float]
    # @example Pair mathematical notation with English conveniences
    #   Sumi::Geometry::Triangle[[2, 0], [2, 90]] == Sumi::Geometry::Triangle.from_segments([2, 0], [2, 90])
    #   Sumi::Geometry::Triangle.([0, 0], [2, 0], [2, 2]) == Sumi::Geometry::Triangle.from_points([0, 0], [2, 0], [2, 2])
    # @example Use named vertices and sides
    #   triangle = Sumi::Geometry::Triangle.([0, 0], [3, 0], [3, 4])
    #   triangle.C.deconstruct # => [3.0, 4.0]
    #   triangle.AB.length     # => 3.0
    #   triangle.perimeter     # => 12.0
    class Triangle < TriangleBase
      # Builds a triangle from two adjacent segments.
      #
      # The closing segment is the direct vector from the end of `segment_b`
      # back to `position`. Segment order controls orientation. Reversing the
      # inputs returns the corresponding opposite orientation. Zero-length or
      # collinear inputs are rejected using the current numeric precision.
      # @param segment_a [Sumi::Geometry::Segment, Array<Numeric>] first segment
      # @param segment_b [Sumi::Geometry::Segment, Array<Numeric>] second segment
      # @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      # @return [Sumi::Geometry::Triangle]
      # @raise [Sumi::Geometry::Error] when segments or position cannot be coerced, or the segments are degenerate
      def self.[](segment_a, segment_b, position: Origin)
        a, b = Tuples[Segment, segment_a, segment_b]

        validate!(a, b)
        new_by_segments(a, b, closing_segment(a, b), position:)
      end

      class << self
        private

        def closing_segment(a, b)
          Segment.(b.ending(a.ending(Origin)), Origin)
        end

        def validate!(a, b)
          middle = a.ending(Origin)
          return unless F.zero?(a.length) || F.zero?(b.length) || Point.collinear?(Origin, middle, b.ending(middle))

          Error.("Triangle segments must form a non-degenerate triangle")
        end
      end

      private

      def validate_geometry!
        self.class.send(:validate!, segments[0], segments[1])
      end
    end
  end
end
