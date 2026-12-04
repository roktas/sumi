# frozen_string_literal: true

module Sumi
  module Geometry
    # Generated superclass for Line.
    # @api private
    LineBase = Element.lined(1, open: true)
    private_constant :LineBase

    # Finite, directed line between two endpoints.
    #
    # Direction affects {#left?}, {#right?}, and the sign of {#shift}. Use
    # {#equation} when the corresponding infinite line is required. {#over?}
    # deliberately tests only the finite extent between the endpoints.
    # @example Query sides of a directed line in screen coordinates
    #   line = Sumi::Geometry::Line.([0, 0], [10, 0])
    #   line.left?([5, -2])  # => true
    #   line.right?([5, 2])  # => true
    #   line.shift(2).starting.deconstruct # => [0.0, -2.0]
    # @example Distinguish the finite segment from its infinite equation
    #   line = Sumi::Geometry::Line.([0, 0], [10, 0])
    #   line.over?([5, 0])  # => true
    #   line.over?([15, 0]) # => false
    # @!method self.call(starting, ending)
    #   Builds a line from two endpoints.
    #   @param starting [Sumi::Geometry::Point, Array<Numeric>] starting point
    #   @param ending [Sumi::Geometry::Point, Array<Numeric>] ending point
    #   @return [Sumi::Geometry::Line]
    #   @raise [Sumi::Geometry::Error] when either point cannot be coerced
    # @!method starting
    #   Returns the first point in the directed path.
    #   @return [Sumi::Geometry::Point]
    # @!method ending
    #   Returns the last point in the directed path.
    #   @return [Sumi::Geometry::Point]
    # @!method reverse
    #   Returns the same finite trace with opposite traversal.
    #   @return [Sumi::Geometry::Line]
    # @!attribute [r] A
    #   @return [Sumi::Geometry::Point] starting point
    # @!attribute [r] B
    #   @return [Sumi::Geometry::Point] ending point
    # @!attribute [r] AB
    #   @return [Sumi::Geometry::Line] line from A to B
    class Line < LineBase
      # @overload [](length, angle, position: Origin)
      #   Builds a line from length and angle.
      #   @param length [Numeric] line length
      #   @param angle [Numeric] clockwise angle in degrees
      #   @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      #   @return [Sumi::Geometry::Line]
      #   @raise [Sumi::Geometry::Error] when length, angle, or position cannot be coerced to finite geometry values
      # @example Mathematical notation and English convenience are equivalent
      #   Sumi::Geometry::Line[5, 30] == Sumi::Geometry::Line.from_length_angle(5, 30)
      def self.[](length, angle, position: Origin) = new_by_segments(Segment[length, angle], position:)

      # Builds a line from length and angle.
      # @param length [Numeric] line length
      # @param angle [Numeric] clockwise angle in degrees
      # @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
      # @return [Sumi::Geometry::Line]
      # @raise [Sumi::Geometry::Error] when length, angle, or position cannot be coerced to finite geometry values
      def self.from_length_angle(length, angle, position: Origin) = self[length, angle, position:]

      # @overload from_points(starting, ending)
      #   Builds a line from two endpoints.
      #   @param starting [Sumi::Geometry::Point, Array<Numeric>] starting point
      #   @param ending [Sumi::Geometry::Point, Array<Numeric>] ending point
      #   @return [Sumi::Geometry::Line]
      #   @raise [Sumi::Geometry::Error] when either point cannot be coerced
      # @example Mathematical notation and English convenience are equivalent
      #   Sumi::Geometry::Line.([0, 0], [3, 4]) == Sumi::Geometry::Line.from_points([0, 0], [3, 4])
      def self.from_points(...) = call(...)

      private_class_method :from_segments

      # Returns the clockwise line angle in degrees.
      # @return [Float]
      def angle = head.angle

      # Reports whether a point is left of the directed line from {#starting} to {#ending} in screen coordinates.
      # Points on the infinite line are on neither side. A zero-length line has no direction and returns false.
      # @param point [Sumi::Geometry::Point, Array<Numeric>] point to test
      # @return [Boolean]
      # @raise [Sumi::Geometry::Error] when point cannot be coerced
      def left?(point) = F.lt?(side(point), 0.0)

      # Reports whether a point is right of the directed line from {#starting} to {#ending} in screen coordinates.
      # Points on the infinite line are on neither side. A zero-length line has no direction and returns false.
      # @param point [Sumi::Geometry::Point, Array<Numeric>] point to test
      # @return [Boolean]
      # @raise [Sumi::Geometry::Error] when point cannot be coerced
      def right?(point) = F.gt?(side(point), 0.0)

      # Reports whether a point lies on the finite line segment.
      # @param point [Sumi::Geometry::Point, Array<Numeric>] point to test
      # @return [Boolean]
      # @raise [Sumi::Geometry::Error] when point cannot be coerced
      def over?(point)
        point = Tuple[Point, point]

        within_range?(point) && equation.on?(point)
      end

      # Returns a parallel line shifted by a signed perpendicular offset.
      # Positive distance moves to the directed line's left in screen coordinates. Reversing the endpoints reverses the
      # shift direction.
      # @param distance [Numeric] signed perpendicular offset
      # @return [Sumi::Geometry::Line]
      # @raise [Sumi::Geometry::Error] when distance is not a finite real number
      def shift(distance)
        distance = Real[:distance, distance]
        translate(distance * F.sin(angle), -distance * F.cos(angle))
      end

      private

      def delta(from, to) = [to.x - from.x, to.y - from.y]

      # Draws the line into a graphics node.
      # @param node [Object] graphics node receiving the drawing command
      # @return [Object] graphics node command result
      def draw!(node, **) = node.LineTo(x1: position.x, y1: position.y, x2: ending.x, y2: ending.y, **)

      def side(point)
        point = Tuple[Point, point]
        Cross[*delta(starting, ending), *delta(starting, point)]
      end

      def within_range?(point)
        Predicate.between?(point.x, starting.x, ending.x) &&
          Predicate.between?(point.y, starting.y, ending.y)
      end
    end
  end
end
