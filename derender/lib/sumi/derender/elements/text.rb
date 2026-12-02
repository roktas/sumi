# frozen_string_literal: true

module Sumi
  module Derender
    module Elements
      # Element strategy for text nodes.
      # @api private
      module Text
        # Converts a text node into unformatted Sumi DSL lines.
        # @return [Array<String>] unformatted Ruby source lines
        def decompile(*) = ["_ #{Ruby.literal(content)}"]
      end

      # Element strategy for CDATA sections.
      # @api private
      module CData
        # Converts CDATA into a floating content node.
        # @return [Array<String>] unformatted Ruby source lines
        def decompile(*)
          markup = "<![CDATA[#{Graphics.const_get(:XML).cdata(content)}]]>"
          ["_ Sumi::Graphics::Content.verbatim(#{Ruby.literal(markup)})"]
        end
      end
    end
  end
end
