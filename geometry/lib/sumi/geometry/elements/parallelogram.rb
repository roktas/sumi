# frozen_string_literal: true

module Sumi
  module Geometry
    # Generated superclass for Parallelogram.
    # @api private
    ParallelogramBase = Element.lined(4)
    private_constant :ParallelogramBase

    # Closed four-sided element whose opposite sides are equal and parallel. Every construction path rejects
    # degenerate or unrelated side pairs. Affine operations preserve the class while that invariant holds.
    # @!method self.call(*points)
    #   Builds a parallelogram from four boundary points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] four boundary points
    #   @return [Sumi::Geometry::Parallelogram]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a parallelogram
    # @!method self.from_segments(base, side, position: Origin)
    #   Builds a parallelogram from two adjacent segments and derives their opposites.
    #   @param base [Sumi::Geometry::Segment, Array<Numeric>] segment from A to B
    #   @param side [Sumi::Geometry::Segment, Array<Numeric>] segment from D to A
    #   @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
    #   @return [Sumi::Geometry::Parallelogram]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a parallelogram
    # @!method self.from_points(*points)
    #   Builds a parallelogram from four boundary points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] four boundary points
    #   @return [Sumi::Geometry::Parallelogram]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a parallelogram
    # @!attribute [r] A
    #   @return [Sumi::Geometry::Point] first vertex
    # @!attribute [r] B
    #   @return [Sumi::Geometry::Point] second vertex
    # @!attribute [r] C
    #   @return [Sumi::Geometry::Point] third vertex
    # @!attribute [r] D
    #   @return [Sumi::Geometry::Point] fourth vertex
    # @!attribute [r] AB
    #   @return [Sumi::Geometry::Line] side from A to B
    # @!attribute [r] BC
    #   @return [Sumi::Geometry::Line] side from B to C
    # @!attribute [r] CD
    #   @return [Sumi::Geometry::Line] side from C to D
    # @!attribute [r] DA
    #   @return [Sumi::Geometry::Line] side from D to A
    # @!method perimeter
    #   Returns the closed path perimeter.
    #   @return [Float]
    # @example Pair mathematical notation with English conveniences
    #   Sumi::Geometry::Parallelogram[[2, 0], [2, -90]] ==
    #     Sumi::Geometry::Parallelogram.from_segments([2, 0], [2, -90])
    #   points = [[0, 0], [2, 0], [2, 2], [0, 2]]
    #   Sumi::Geometry::Parallelogram.(*points) == Sumi::Geometry::Parallelogram.from_points(*points)
    # @example Compare vertices with the axis-aligned bounding box
    #   shape = Sumi::Geometry::Parallelogram.([1, 1], [5, 1], [7, 4], [3, 4])
    #   shape.C.deconstruct # => [7.0, 4.0]
    #   shape.box.width     # => 6.0
    #   shape.box.height    # => 3.0
    class Parallelogram < ParallelogramBase
      # Builds a parallelogram from adjacent base and side segments. `base` runs from A (`position`) to B, and `side`
      # runs from D to A (ending at `position`), matching {#DA}, regardless of their angles.
      # @param base [Sumi::Geometry::Segment, Array<Numeric>] segment from A to B
      # @param side [Sumi::Geometry::Segment, Array<Numeric>] segment from D to A
      # @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      # @return [Sumi::Geometry::Parallelogram]
      # @raise [Sumi::Geometry::Error] when segments or position cannot be coerced
      def self.[](base, side, position: Origin)
        base, side = Tuples[Segment, base, side]

        new_by_segments(base, side.reverse, base.reverse, side, position:)
      end

      # Builds a parallelogram from a base and bounding-height constraint. The constraint length is the target height.
      # Its signed angle is retained as the direction of the derived side while the component magnitude determines that
      # side's non-negative length.
      # @param base [Sumi::Geometry::Segment, Array<Numeric>] segment from A to B
      # @param constraint [Sumi::Geometry::LengthAngle, Array<Numeric>] target height and side direction
      # @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      # @return [Sumi::Geometry::Parallelogram]
      # @raise [Sumi::Geometry::Error] when inputs cannot be coerced or the height constraint is infeasible
      # @example Use an array constraint
      #   Sumi::Geometry::Parallelogram.new_by_height(base: [4, 0], constraint: [3, -90])
      # @example Use a LengthAngle constraint
      #   constraint = Sumi::Geometry::LengthAngle.new(length: 3, angle: 90)
      #   base = Sumi::Geometry::Segment[4, 0]
      #   Sumi::Geometry::Parallelogram.new_by_height(base:, constraint:)
      def self.new_by_height(base:, constraint:, position: Origin)
        base = Tuple[Segment, base]
        constraint = Tuple[LengthAngle, constraint]

        height = constraint.length - base.y.abs
        angle = constraint.angle
        sine = F.sin(angle)
        Error.("Parallelogram height is smaller than its base span") if height.negative?
        Error.("Parallelogram height constraint must have a vertical component") if F.zero?(sine)

        self[base, Segment[height / sine.abs, angle], position:]
      end

      # Builds a parallelogram from a side and bounding-width constraint. The constraint length is the target width. Its
      # signed angle is retained as the direction of the derived base while the component magnitude determines that
      # base's non-negative length.
      # @param side [Sumi::Geometry::Segment, Array<Numeric>] segment from D to A
      # @param constraint [Sumi::Geometry::LengthAngle, Array<Numeric>] target width and base direction
      # @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      # @return [Sumi::Geometry::Parallelogram]
      # @raise [Sumi::Geometry::Error] when inputs cannot be coerced or the width constraint is infeasible
      # @example Use an array constraint
      #   Sumi::Geometry::Parallelogram.new_by_width(side: [3, 90], constraint: [4, 180])
      # @example Use a LengthAngle constraint
      #   constraint = Sumi::Geometry::LengthAngle.new(length: 4, angle: 0)
      #   side = Sumi::Geometry::Segment[3, 90]
      #   Sumi::Geometry::Parallelogram.new_by_width(side:, constraint:)
      def self.new_by_width(side:, constraint:, position: Origin)
        side = Tuple[Segment, side]
        constraint = Tuple[LengthAngle, constraint]

        width = constraint.length - side.x.abs
        angle = constraint.angle
        cosine = F.cos(angle)
        Error.("Parallelogram width is smaller than its side span") if width.negative?
        Error.("Parallelogram width constraint must have a horizontal component") if F.zero?(cosine)

        self[Segment[width / cosine.abs, angle], side, position:]
      end

      private

      def validate_geometry!
        a, b, c, d = segments
        valid = opposite?(a, c) && opposite?(b, d) && !F.zero?(Cross[a.x, a.y, b.x, b.y])

        Error.("Parallelogram sides must be non-degenerate opposite pairs") unless valid
      end

      def opposite?(a, b) = F.zero?(a.x + b.x) && F.zero?(a.y + b.y)
    end
  end
end
