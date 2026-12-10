# frozen_string_literal: true

module Sumi
  module Geometry
    # Generated superclass for Polyline.
    # @api private
    PolylineBase = Element.lined(open: true)
    private_constant :PolylineBase

    # Variable-size open lined element with at least two points.
    # @!method self.[](*segments, position: Origin)
    #   Builds a polyline from ordered segments.
    #   @param segments [Array<Sumi::Geometry::Segment, Array<Numeric>>] ordered segments
    #   @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
    #   @return [Sumi::Geometry::Polyline]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a polyline
    # @!method self.call(*points)
    #   Builds a polyline from ordered points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] ordered points
    #   @return [Sumi::Geometry::Polyline]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a polyline
    # @!method self.from_segments(*segments, position: Origin)
    #   Builds a polyline from ordered segments.
    #   @param segments [Array<Sumi::Geometry::Segment, Array<Numeric>>] ordered segments
    #   @param position [Sumi::Geometry::Point, Array<Numeric>] starting point
    #   @return [Sumi::Geometry::Polyline]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a polyline
    # @!method self.from_points(*points)
    #   Builds a polyline from ordered points.
    #   @param points [Array<Sumi::Geometry::Point, Array<Numeric>>] ordered points
    #   @return [Sumi::Geometry::Polyline]
    #   @raise [Sumi::Geometry::Error] when inputs cannot be coerced or do not form a polyline
    # @!method starting
    #   Returns the first point in the directed path.
    #   @return [Sumi::Geometry::Point]
    # @!method ending
    #   Returns the last point in the directed path.
    #   @return [Sumi::Geometry::Point]
    # @!method reverse
    #   Returns the same trace with opposite traversal.
    #   @return [Sumi::Geometry::Polyline]
    # @example Pair mathematical notation with English conveniences
    #   Sumi::Geometry::Polyline[[2, 0], [1, 90]] == Sumi::Geometry::Polyline.from_segments([2, 0], [1, 90])
    #   Sumi::Geometry::Polyline.([0, 0], [2, 0]) == Sumi::Geometry::Polyline.from_points([0, 0], [2, 0])
    # @example Measure and query an open path
    #   path = Sumi::Geometry::Polyline.([0, 0], [3, 0], [3, 4])
    #   path.length         # => 7.0
    #   path.on?([2, 0])    # => true
    #   path.inside?([1, 1]) # => false
    class Polyline < PolylineBase
      private

      def validate_geometry!
        Error.("Polyline requires at least two points") if points.size < 2
      end
    end
  end
end
