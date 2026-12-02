# frozen_string_literal: true

module Sumi
  module Derender
    module Elements
      # Element strategy for XML comments.
      # @api private
      module Comment
        # Converts a comment into a floating DSL node.
        # @return [Array<String>] unformatted Ruby source lines
        def decompile(*)
          markup = "<!--#{content}-->"
          ["_ Sumi::Graphics::Content.verbatim(#{Ruby.literal(markup)})"]
        end
      end
    end
  end
end
