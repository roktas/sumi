# frozen_string_literal: true

module Sumi
  module Geometry
    # Immutable polar displacement in SVG/screen coordinates.
    #
    # A Segment has no position: `length` is a distance and `angle` is a
    # clockwise direction. Use {#ending} to apply it to a starting point or
    # {#line} when a placed, finite line is required. `Segment[length, angle]`
    # starts from polar components. `Segment.(starting, ending)` derives them
    # from two points.
    # @example Derive polar components from two points
    #   segment = Sumi::Geometry::Segment.([1, 2], [4, 6])
    #   segment.length # => 5.0
    #   segment.ending([1, 2]).deconstruct # => [4.0, 6.0]
    # @example Use a cardinal direction
    #   Sumi::Geometry::Segment.upward(3).ending([5, 5]).deconstruct # => [5.0, 2.0]
    # @see Sumi::Geometry::Line
    # @!parse
    #   class Segment
    #     # Creates a segment from polar components.
    #     # @param length [Numeric] non-negative segment length
    #     # @param angle [Numeric] clockwise angle in degrees
    #     # @return [Sumi::Geometry::Segment]
    #     # @raise [Sumi::Geometry::Error] when a component is not finite or length is negative
    #     # @example Create a segment with mathematical notation
    #     #   Sumi::Geometry::Segment[5, 30]
    #     def self.[](length, angle); end
    #   end
    Segment = Data.define(:length, :angle) do
      include Comparable

      # @!attribute [r] length
      #   @return [Float] segment length
      # @!attribute [r] angle
      #   @return [Float] clockwise angle in degrees

      # Creates a segment from start and end points.
      # @param starting [Sumi::Geometry::Point, Array<Numeric>] start point
      # @param ending [Sumi::Geometry::Point, Array<Numeric>] end point
      # @return [Sumi::Geometry::Segment]
      # @raise [Sumi::Geometry::Error] when either point cannot be coerced
      def self.call(starting, ending)
        starting, ending = Tuples[Point, starting, ending]
        self[Point.length(starting, ending), Point.angle(starting, ending)]
      end

      # Compares two segments with optional numeric precision.
      # @param this [Sumi::Geometry::Segment, Array<Numeric>] first segment
      # @param that [Sumi::Geometry::Segment, Array<Numeric>] second segment
      # @param precision [Integer, nil] decimal precision, or nil for the current function default
      # @return [Boolean]
      # @raise [Sumi::Geometry::Error] when either segment cannot be coerced
      def self.eq?(this, that, precision: nil)
        this, that = Tuples[self, this, that]
        F.eq?(this.length, that.length, precision:) && F.eq?(this.angle, that.angle, precision:)
      end

      # Returns a downward segment.
      # @param length [Numeric] segment length
      # @return [Sumi::Geometry::Segment]
      def self.downward(length) = self[length, 90.0]

      # Returns a leftward segment.
      # @param length [Numeric] segment length
      # @return [Sumi::Geometry::Segment]
      def self.leftward(length) = self[length, 180.0]

      # Returns a rightward segment.
      # @param length [Numeric] segment length
      # @return [Sumi::Geometry::Segment]
      def self.rightward(length) = self[length, 0.0]

      # Returns an upward segment.
      # @param length [Numeric] segment length
      # @return [Sumi::Geometry::Segment]
      def self.upward(length) = self[length, -90.0]

      class << self
        # @overload horizontal(length)
        #   Returns a rightward segment.
        #   @param length [Numeric] segment length
        #   @return [Sumi::Geometry::Segment]
        alias_method :horizontal, :rightward
        # @overload vertical(length)
        #   Returns a downward segment.
        #   @param length [Numeric] segment length
        #   @return [Sumi::Geometry::Segment]
        alias_method :vertical, :downward
      end

      # Creates a segment.
      # @param length [Numeric] segment length
      # @param angle [Numeric] clockwise angle in degrees
      # @return [void]
      # @raise [Sumi::Geometry::Error] when a component is not finite or length is negative
      def initialize(length:, angle:)
        length = Real[:length, length]
        Error.("Segment length cannot be negative") if length.negative?

        super(length:, angle: Real[:angle, angle])
      end

      # Compares segments by length.
      # @param other [Object] segment or two-item length/angle array to compare
      # @return [Integer, nil] comparison result, or nil when other is not a valid segment value
      def <=>(other)
        length <=> Tuple[Segment, other].length
      rescue Error
        nil
      end

      # Returns a segment rounded to precision.
      # @param precision [Integer, nil] decimal precision, or nil for the current function default
      # @return [Sumi::Geometry::Segment]
      def approx(precision = nil) = with(length: F.approx(length, precision), angle: F.approx(angle, precision))

      # Returns the endpoint reached from a starting point.
      # @param starting [Sumi::Geometry::Point, Array<Numeric>] start point
      # @return [Sumi::Geometry::Point]
      # @raise [Sumi::Geometry::Error] when starting cannot be coerced
      def ending(starting) = Tuple[Point, starting].translate(x, y)

      # Compares this segment with optional numeric precision.
      # @param other [Sumi::Geometry::Segment, Array<Numeric>] segment to compare
      # @param precision [Integer, nil] decimal precision, or nil for the current function default
      # @return [Boolean]
      # @raise [Sumi::Geometry::Error] when other cannot be coerced
      def eq?(other, precision: nil) = self.class.eq?(self, other, precision:)

      # Reports exact length-and-direction equality, also used by ==. Ordering through <=> compares length only.
      # @param other [Object] object to compare
      # @return [Boolean]
      def eql?(other) = self.class == other.class && deconstruct == other.deconstruct

      alias_method :==, :eql?

      # Returns a hash compatible with strict equality.
      # @return [Integer]
      def hash = [self.class, *deconstruct].hash

      # Converts the segment into a line at a point.
      # @param point [Sumi::Geometry::Point, Array<Numeric>] line start point
      # @return [Sumi::Geometry::Line]
      # @raise [Sumi::Geometry::Error] when point cannot be coerced
      def line(point = Origin) = Line[length, angle, position: Tuple[Point, point]]

      # Returns the opposite segment.
      # @return [Sumi::Geometry::Segment]
      def reverse = with(angle: angle + 180.0)

      # Returns the x component of the segment.
      # @return [Float]
      def x = length * F.cos(angle)

      # Returns the y component of the segment.
      # @return [Float]
      def y = length * F.sin(angle)
    end

    # Immutable length/angle constraint used when a full segment is not implied.
    #
    # @!attribute [r] length
    #   @return [Float] non-negative target measure
    # @!attribute [r] angle
    #   @return [Float] direction used to derive a segment
    # @!parse
    #   class LengthAngle
    #     # Creates a length-and-angle constraint.
    #     # @param length [Numeric] finite non-negative target width or height
    #     # @param angle [Numeric] finite direction in degrees
    #     # @return [Sumi::Geometry::LengthAngle]
    #     # @raise [Sumi::Geometry::Error] when a component is not finite or length is negative
    #     # @example Create a constraint with mathematical notation
    #     #   Sumi::Geometry::LengthAngle[3, 90]
    #     def self.[](length, angle); end
    #   end
    LengthAngle = Data.define(:length, :angle) do
      # Creates a target-measure constraint.
      # @param length [Numeric] finite non-negative target width or height
      # @param angle [Numeric] finite direction in degrees
      # @return [void]
      # @raise [Sumi::Geometry::Error] when a component is not finite or length is negative
      def initialize(length:, angle:)
        length = Real[:length, length]
        Error.("LengthAngle length cannot be negative") if length.negative?

        super(length:, angle: Real[:angle, angle])
      end
    end
  end
end
