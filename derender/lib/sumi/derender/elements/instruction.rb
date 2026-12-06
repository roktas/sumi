# frozen_string_literal: true

module Sumi
  module Derender
    module Elements
      # Preserves XML processing instructions as inert markup.
      # @api private
      module Instruction
        # Converts a processing instruction into a floating DSL node.
        # @return [Array<String>] unformatted Ruby source lines
        def decompile(*)
          ["_ Sumi::Graphics::Content.verbatim(#{Ruby.literal(content)})"]
        end
      end
    end
  end
end
