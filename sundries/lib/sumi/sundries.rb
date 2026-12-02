# frozen_string_literal: true

require "sumi/function"
require "sumi/geometry"
require "sumi/graphics"

require_relative "sundries/ruler"
require_relative "sundries/tile"
require_relative "sundries/grid"

require_relative "sundries/export"

require_relative "sundries/version"

module Sumi
  # Layout, tiling, grid, and export helpers shared by Sumi consumers.
  #
  # {Ruler} fits repeatable distances into a span. {Grid} combines two rulers
  # and exposes drawable lines. {Tile} repeats geometry by rows and columns.
  # These layout values can be computed without an SVG document and then passed
  # to Graphics. Native PDF/PNG dependencies remain lazy and are loaded only by
  # {Export}.
  # @example Load the component and build a tiled geometry layout
  #   require "sumi/sundries"
  #
  #   cell = Sumi::Geometry::Rect[8, 4]
  #   Sumi::Sundries::Tile.new(cell, nx: 3, ny: 2).box.deconstruct
  # @see Sumi::Graphics::Canvas
  # @see https://sumi.alef.tr/layout/ Layout guide
  # @see https://sumi.alef.tr/output/ Output guide
  module Sundries
  end
end
