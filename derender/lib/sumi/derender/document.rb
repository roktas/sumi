# frozen_string_literal: true

require "nokogiri"

module Sumi
  module Derender
    # Extracts and slices XML declarations without transcoding large document bodies.
    # @api private
    module Header
      DECLARATION_BYTES = 4096

      # Extracts the XML declaration and aligns its encoding with UTF-8 output.
      # @param content [String] SVG/XML source content
      # @param encoding [String, nil] source encoding reported by the XML parser
      # @return [String, nil] XML declaration line, if present
      def self.extract(content, encoding: nil)
        bytes = content.to_s.b
        encoding ||= bytes.start_with?("\xFF\xFE".b, "\xFE\xFF".b) ? "UTF-16" : "UTF-8"
        text = header_bytes(bytes, encoding).encode("UTF-8", encoding).delete_prefix("\uFEFF").lstrip
        declaration = text[/\A<\?xml[ \t\r\n].*?\?>/m]

        declaration&.sub(/encoding\s*=\s*(["']).*?\1/, "encoding=\"UTF-8\"")
      rescue EncodingError, ::ArgumentError => e
        raise ArgumentError, "Invalid XML encoding: #{e.message}", cause: e
      end

      def self.header_bytes(bytes, encoding)
        return bytes if bytes.bytesize <= DECLARATION_BYTES

        prefix = bytes.byteslice(0, DECLARATION_BYTES)
        marker = declaration_end(prefix, encoding)
        return prefix.byteslice(0, marker) if marker
        if encoding.casecmp?("UTF-8")
          return prefix.sub(/(?:[\xC2-\xDF]|[\xE0-\xEF][\x80-\xBF]?|[\xF0-\xF4][\x80-\xBF]{0,2})\z/n, "".b)
        end

        prefix
      end

      def self.declaration_end(bytes, encoding)
        if encoding.to_s.upcase.start_with?("UTF-16")
          offset = bytes.index("?\x00>\x00".b) || bytes.index("\x00?\x00>".b)
          offset + 4 if offset
        elsif (offset = bytes.index("?>".b))
          offset + 2
        end
      end

      private_class_method :declaration_end, :header_bytes
    end

    private_constant :Header

    # Parsed SVG/XML document wrapper used by the derender pipeline.
    # @api private
    class Document
      LEADING_WHITESPACE = [
        [/\A\xFF\xFE(?:[ \t\r\n]\x00)+/n, "\xFF\xFE".b],
        [/\A\xFE\xFF(?:\x00[ \t\r\n])+/n, "\xFE\xFF".b],
        [/\A\xEF\xBB\xBF[ \t\r\n]+/n, "\xEF\xBB\xBF".b],
        [/\A(?:[ \t\r\n]\x00)+/n, "".b],
        [/\A(?:\x00[ \t\r\n])+/n, "".b],
        [/\A[ \t\r\n]+/n, "".b]
      ].freeze
      private_constant :LEADING_WHITESPACE

      # Loads and parses an SVG/XML file.
      #
      # Each call reads the current file content and returns an isolated parsed document. Caller mutation of one loaded
      # document does not affect later loads of the same path.
      # @param path [String] path to the source file, with or without `.svg` extension
      # @return [Sumi::Derender::Document] document wrapper
      # @raise [Sumi::ArgumentError] when the file cannot be found or file content is malformed XML
      # @raise [SystemCallError] when the file cannot be read
      def self.load_file(path)
        entry = ::File.expand_path(F.qualify(path, "svg"))

        ArgumentError.("File not found: #{path}") unless ::File.exist?(entry)

        content = ::File.binread(entry)
        new(content)
      end

      # Parses SVG/XML content in strict XML mode.
      # @param content [String] SVG/XML source content
      # @return [Nokogiri::XML::Document] parsed XML document
      # @raise [Sumi::ArgumentError] when content is not well-formed XML
      # @raise [Sumi::ArgumentError] when content has no root element
      def self.parse(content)
        Nokogiri::XML(strip_leading_whitespace(content), &:strict).tap do |doc|
          ArgumentError.("XML document has no root element") unless doc.root
        end

      rescue Nokogiri::XML::SyntaxError => e
        raise ArgumentError, "Malformed XML: #{e.message.lines.first.strip}", cause: e
      end

      def self.strip_leading_whitespace(content)
        bytes = content.to_s.b
        pattern, replacement = LEADING_WHITESPACE.find { |regex, _| bytes.match?(regex) }
        pattern ? bytes.sub(pattern, replacement) : bytes
      end

      private_class_method :strip_leading_whitespace

      # Extracts the XML declaration and aligns its encoding with UTF-8 output.
      # @param content [String] SVG/XML source content
      # @param encoding [String, nil] source encoding reported by the XML parser
      # @return [String, nil] XML declaration line, if present
      def self.declaration(content, encoding: nil) = Header.extract(content, encoding:)

      # Returns the parsed XML document.
      # @return [Nokogiri::XML::Document]
      attr_reader :doc

      # Returns the XML declaration with its encoding field normalized to UTF-8, when present.
      # @return [String, nil]
      attr_reader :decl

      # Builds a parsed document wrapper from SVG/XML content.
      # @param content [String] SVG/XML source content
      # @return [void]
      # @raise [Sumi::ArgumentError] when content is malformed XML
      # @raise [Sumi::ArgumentError] when content has no root element
      def initialize(content)
        @doc = self.class.parse(content)
        @decl = self.class.declaration(content, encoding: doc.encoding)
        @doc.encoding = "UTF-8"
      end

      # Converts the root or selected node into a derender node.
      # @param id [String, Symbol, nil] optional SVG id selecting a node inside the document
      # @param omit [String, Symbol, Array<String, Symbol>, nil] attribute name or names omitted from the selected subtree
      # @return [Sumi::Derender::Node] selected node in the derender tree
      # @raise [Sumi::ArgumentError] when the document has no root element or the id is absent
      def decompile(id = nil, omit: nil)
        if id
          doc.at_xpath("//*[@id=#{xpath_literal(id)}]") || ArgumentError.("No such element with id '#{id}' in document")
        else
          doc.root
        end => element

        ArgumentError.("XML document has no root element") unless element
        whole = id.nil?
        validate_selection(element, whole:)

        Node.send(:new, element, whole ? pres : [], namespaces: namespace_scope(element), omit: omissions(omit))
      end

      # Returns the XML declaration and pre-root nodes as UTF-8 for root decompilation.
      # The result omits the declaration when the source did not provide one.
      # @return [Array<String>] preamble XML lines
      def pres
        @pres ||= [].tap do |lines|
          lines.append(*doc.children.take_while { |node| node != doc.root }.map(&:to_xml))
          lines.unshift(decl) if decl && lines.first != decl
          lines.compact!
        end
      end

      private

      def validate_selection(element, whole:)
        if whole && doc.root.next_sibling
          ArgumentError.("XML nodes after the root element are not supported")
        end

        element.traverse do |node|
          references = [node, *node.attribute_nodes.flat_map { it.children.to_a }]
          if references.any? { it.type == Nokogiri::XML::Node::ENTITY_REF_NODE }
            ArgumentError.("Custom XML entity references are not supported")
          end
        end
      end

      def namespace_scope(element)
        element == doc.root ? DOM.local_namespaces(element) : element.namespaces
      end

      def omissions(value)
        Array(value).to_h { [it.to_s.dup.freeze, true] }.freeze
      end

      def xpath_literal(value)
        value = value.to_s

        return "'#{value}'" unless value.include?("'")
        return "\"#{value}\"" unless value.include?("\"")

        parts = value.split("'", -1).flat_map.with_index do |part, index|
          index.zero? ? [part] : ["'", part]
        end

        "concat(#{parts.map { |part| part == "'" ? "\"'\"" : "'#{part}'" }.join(", ")})"
      end
    end
  end
end
