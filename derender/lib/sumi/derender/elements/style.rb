# frozen_string_literal: true

module Sumi
  module Derender
    module Elements
      # Element strategy for SVG style elements.
      # @api private
      module Style
        # Converts a style node into unformatted Sumi DSL lines.
        # @return [Array<String>] unformatted Ruby source lines
        def decompile(*, namespaces: self.namespaces())
          return raw_style(namespaces) unless (lines = css_lines)

          [
            "css({",
            *lines,
            "}, #{css_attributes(namespaces)})",
            ""
          ]
        end

        private

        def css_attributes(namespaces)
          attributes = all_attributes(namespaces)
          source = Attributes.decompile(attributes)

          attributes.key?("type") ? source : [source, "type: nil"].reject(&:empty?).join(", ")
        end

        def css_lines
          return unless (hash = CSS.rules(content))

          hash
            .map do |selector, declarations|
              [
                "#{Ruby.literal(selector)}: {",
                *declarations.map { |key, value| "#{CSS.to_key_value(key, value)}," },
                "},"
              ]
            end
            .flatten
        end

        def raw_style(namespaces)
          arguments = ["Sumi::Graphics::Content.cdata(#{Ruby.literal(content)})"]
          attributes = all_attributes(namespaces)
          arguments << Attributes.decompile(attributes) if attributes.any?

          ["style #{arguments.join(", ")}", ""]
        end
      end
    end
  end
end
