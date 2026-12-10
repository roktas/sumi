# frozen_string_literal: true

require "sumi/geometry"

module Sumi
  module Toplevel
    promote Geometry
    promote Geometry::Origin, :Origin
  end
end
