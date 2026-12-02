# frozen_string_literal: true

require "sumi/derender"

module Sumi
  module Toplevel
    # Converts inline SVG/XML content into a derender node.
    # @param content [String] SVG/XML source content
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Sumi::Derender::Node] selected node in the derender tree
    # @raise [Sumi::ArgumentError] when content is malformed or rootless, or the id is absent
    # @see Sumi.Decompile
    # @see Sumi::Derender.decompile
    def Decompile(content, id: nil, omit: nil) = Derender.decompile(content, id:, omit:)

    # Converts an SVG/XML file into a derender node.
    # @param file [String] path to the source SVG/XML file
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Sumi::Derender::Node] selected node in the derender tree
    # @raise [Sumi::ArgumentError] when the file is absent, malformed, or rootless, or the id is absent
    # @raise [SystemCallError] when the file cannot be read
    # @see Sumi.DecompileFile
    # @see Sumi::Derender.decompile_file
    def DecompileFile(file, id: nil, omit: nil) = Derender.decompile_file(file, id:, omit:)

    # Converts inline SVG/XML content into Sumi DSL Ruby source. The returned String is ordinary Ruby source. Review
    # and integrate it statically rather than using Ruby's raw dynamic evaluation methods.
    # @param content [String] SVG/XML source content
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [String] formatted Sumi DSL source
    # @raise [Sumi::ArgumentError] when content is malformed or rootless, or the id is absent
    # @raise [Sumi::PanicError] when generated Ruby source cannot be formatted
    # @see Sumi.Derender
    # @see Sumi::Derender.derender
    def Derender(content, id: nil, omit: nil) = Derender.derender(content, id:, omit:)

    # Converts an SVG/XML file into Sumi DSL Ruby source. The returned String is ordinary Ruby source. Review and
    # integrate it statically rather than using Ruby's raw dynamic evaluation methods.
    # @param file [String] path to the source SVG/XML file
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [String] formatted Sumi DSL source
    # @raise [Sumi::ArgumentError] when the file is absent, malformed, or rootless, or the id is absent
    # @raise [Sumi::PanicError] when generated Ruby source cannot be formatted
    # @raise [SystemCallError] when the file cannot be read
    # @see Sumi.DerenderFile
    # @see Sumi::Derender.derender_file
    def DerenderFile(file, id: nil, omit: nil) = Derender.derender_file(file, id:, omit:)

    # Evaluates inline SVG/XML content under a graphics element, including the selected node.
    # @param content [String] SVG/XML source content
    # @param element [Sumi::Graphics::Element] target graphics element
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Sumi::Graphics::Element, nil] included selected/root element, or nil when it produces no output
    # @raise [Sumi::ArgumentError] when content is malformed or rootless, or the id is absent
    # @see Sumi.Evaluate
    # @see Sumi::Derender.evaluate
    def Evaluate(content, element, id: nil, omit: nil) = Derender.evaluate(content, element, id:, omit:)

    # Evaluates only the selected node's children from inline SVG/XML content under a graphics element.
    # @param content [String] SVG/XML source content
    # @param element [Sumi::Graphics::Element] target graphics element
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
    # @raise [Sumi::ArgumentError] when content is malformed or rootless, or the id is absent
    # @see Sumi.EvaluateChildren
    # @see Sumi::Derender.evaluate_children
    def EvaluateChildren(content, element, id: nil, omit: nil)
      Derender.evaluate_children(content, element, id:, omit:)
    end

    # Evaluates only the selected node's children from an SVG/XML file under a graphics element.
    # @param file [String] path to the source SVG/XML file
    # @param element [Sumi::Graphics::Element] target graphics element
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
    # @raise [Sumi::ArgumentError] when the file is absent, malformed, or rootless, or the id is absent
    # @raise [SystemCallError] when the file cannot be read
    # @see Sumi.EvaluateChildrenFile
    # @see Sumi::Derender.evaluate_children_file
    def EvaluateChildrenFile(file, element, id: nil, omit: nil)
      Derender.evaluate_children_file(file, element, id:, omit:)
    end

    # Evaluates an SVG/XML file under a graphics element, including the selected node.
    # @param file [String] path to the source SVG/XML file
    # @param element [Sumi::Graphics::Element] target graphics element
    # @param id [String, Symbol, nil] optional SVG id selecting a node inside the source
    # @param omit [String, Symbol, Array<String, Symbol>, nil] exact attribute name or names omitted from the selected
    #   subtree after id selection
    # @return [Sumi::Graphics::Element, nil] included selected/root element, or nil when it produces no output
    # @raise [Sumi::ArgumentError] when the file is absent, malformed, or rootless, or the id is absent
    # @raise [SystemCallError] when the file cannot be read
    # @see Sumi.EvaluateFile
    # @see Sumi::Derender.evaluate_file
    def EvaluateFile(file, element, id: nil, omit: nil) = Derender.evaluate_file(file, element, id:, omit:)
  end
end
