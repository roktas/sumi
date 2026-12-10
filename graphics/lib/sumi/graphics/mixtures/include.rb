# frozen_string_literal: true

module Sumi
  module Graphics
    module Mixtures
      # DSL helpers for including derendered SVG/XML fragments.
      #
      # @!method Include(file, id, omit: nil)
      #   Includes a derendered node matching an id.
      #   SVG/XML content is treated as data and is not evaluated as Ruby source.
      #   @example Import a fragment without editor ids and inline styles
      #     Sumi::Graphics.SVG do
      #       Include "badge.svg", "mark", omit: %i[id style]
      #     end
      #   @param file [String] source SVG/XML file
      #   @param id [String, Symbol] source node id
      #   @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
      #     subtree after id selection
      #   @return [Sumi::Graphics::Element, nil] included element, or nil when it produces no graphics output
      #   @raise [Sumi::ArgumentError] when the file is absent or XML content is malformed, rootless, or lacks the id
      #   @raise [SystemCallError] when the file cannot be read
      #   @raise [Sumi::MissingComponentError] when sumi/derender is unavailable
      # @!method IncludeChildren(file, id, omit: nil)
      #   Includes the children of a derendered node matching an id.
      #   SVG/XML content is treated as data and is not evaluated as Ruby source.
      #   @param file [String] source SVG/XML file
      #   @param id [String, Symbol] source node id
      #   @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
      #     subtree after id selection
      #   @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
      #   @raise [Sumi::ArgumentError] when the file is absent or XML content is malformed, rootless, or lacks the id
      #   @raise [SystemCallError] when the file cannot be read
      #   @raise [Sumi::MissingComponentError] when sumi/derender is unavailable
      module Include
        require "sumi/derender"

        def Include(file, id, omit: nil) = Derender.evaluate_file(file, self, id:, omit:)

        def IncludeChildren(file, id, omit: nil) = Derender.evaluate_children_file(file, self, id:, omit:)
      rescue ::LoadError => e
        raise unless e.path == "sumi/derender"

        def IncludeChildren(...) = MissingComponentError.("sumi/derender")

        def Include(...) = MissingComponentError.("sumi/derender")
      end
    end
  end
end
