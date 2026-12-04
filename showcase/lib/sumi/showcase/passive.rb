# frozen_string_literal: true

require "sumi/graphics"

module Sumi
  module Graphics
    module Document
      class Base
        # @overload Save(_path = nil, **kwargs)
        #   Redirects showcase saves to stdout during passive integration tests.
        #   @param _path [String, nil] ignored save destination
        #   @param kwargs [Hash] render options
        #   @return [nil]
        #   @api private
        def Save(_path = nil, **kwargs) = Out(**kwargs.except(:default, :backup_suffix))

        # @overload Save!(_path = nil, **kwargs)
        #   Redirects forced showcase saves to stdout during passive integration tests.
        #   @param _path [String, nil] ignored save destination
        #   @param kwargs [Hash] render options
        #   @return [nil]
        #   @api private
        def Save!(...) = Save(...)
      end
    end
  end
end
