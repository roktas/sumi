# frozen_string_literal: true

module Sumi
  module Graphics
    module Mixtures
      # DSL helpers for floating text, comments, and inherited non-rendering context.
      module Underscore
        CONTEXT = :"#{Attributes::META_PREFIX}context"
        private_constant :CONTEXT

        # Creates a floating content element.
        # @param contents [Array<Object>] text or content objects
        # @return [Sumi::Graphics::Element] floating element
        def _(*contents)
          Element(:_, *contents)
        end

        # Adds an XML comment.
        # @param comment [Object] comment text
        # @return [Sumi::Graphics::Element] floating comment element
        # @raise [Sumi::ArgumentError] when comment cannot be stringified as valid XML or forms malformed markup
        def Comment(comment)
          comment = XML.text(comment, context: "XML comment")

          ArgumentError.("XML comment must not contain '--'") if comment.include?("--")
          ArgumentError.("XML comment must not end with '-'") if comment.end_with?("-")

          _(Content.verbatim("<!-- #{comment} -->"))
        end

        # Merges `-context` metadata from the document root, ancestors, and this element.
        # Only the direct root-to-self ancestor chain participates. Sibling subtrees are ignored. When the same key is
        # present on multiple chain elements, the nearest element to the receiver wins. Context remains available in
        # memory but is omitted from rendered SVG. It is unrelated to the `_:` XML namespace syntax preserved by
        # Derender.
        # @return [Hash] merged context
        # @example Inherit drawing context without rendering it
        #   Sumi::Graphics.SVG "-context": {tone: "tomato"} do
        #     rect fill: Ancestral()[:tone]
        #   end
        def Ancestral
          chain = []
          TraverseUp { |element| chain.unshift(element) }

          {}.tap do |result|
            chain.each { |element| result.merge!(element[CONTEXT]) if element.has?(CONTEXT) }
          end
        end
      end
    end
  end
end
