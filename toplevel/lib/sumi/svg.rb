# frozen_string_literal: true

module Sumi
  # Public SVG facade installed by `require "sumi"`.
  #
  # Capitalized methods are SVG DSL operations and constructors: {SVG.Canvas}
  # creates a canvas, {SVG.Document} defines a document profile, {SVG.Module}
  # builds a callable drawing module, and {SVG.Paper} registers a paper size.
  # Double-colon names are Ruby constants and types, such as {SVG::Canvas},
  # {SVG::Document}, and {SVG::Module}. The global `SVG(...)` method builds a
  # drawing. There is intentionally no stuttering `SVG.SVG(...)` form.
  #
  # Lowercase constructors remain on {Sumi::Graphics} for focused component
  # use. Script execution belongs to {Sumi.execute} and is not part of this
  # SVG-domain facade.
  #
  # @example Compose a drawing through the facade
  #   SVG.Paper 85, 55, :card
  #   canvas = SVG.Canvas :card, margins: 4
  #   profile = SVG.Document attributes: {viewBox: "0 0 85 55"}
  #
  #   drawing = SVG profile, canvas do
  #     rect width: 85, height: 55, rx: 3
  #   end
  #
  #   drawing.Render
  # @example Distinguish an operation from its result type
  #   canvas = SVG.Canvas width: 24, height: 24, unit: :px
  #   canvas.is_a?(SVG::Canvas) #=> true
  # @see https://sumi.alef.tr/start/ Getting started
  # @see https://sumi.alef.tr/usage/ Usage guide
  # @see https://sumi.alef.tr/compose/ Composition guide
  module SVG
    # SVG attribute collection and normalization API.
    Attributes = Graphics::Attributes
    # Canvas value type returned by {SVG.Canvas}.
    Canvas = Graphics::Canvas
    # Explicit SVG content serialization types.
    Content = Graphics::Content
    # Document profiles and document classes.
    Document = Graphics::Document
    # Base SVG/XML element type.
    Element = Graphics::Element
    # Duplicate-id and structural lint failure.
    LintError = Graphics::LintError
    # CSS-like canvas margin value.
    Margin = Graphics::Margin
    # Graphics mixtures available for document composition.
    Mixtures = Graphics::Mixtures
    # Contract for one callable drawing module.
    Module = Graphics::Module
    # Recursive contract for namespaces of callable drawing modules.
    Modules = Graphics::Modules
    # Immutable paper-size value and profile registry.
    Paper = Graphics::Paper
    # Current Sumi toolkit version.
    VERSION = Sumi::VERSION

    # Builds a canvas from a paper profile or explicit dimensions.
    # @return [Sumi::Graphics::Canvas] canvas value
    # @see Sumi::Toplevel#Canvas
    def self.Canvas(...) = Sumi.Canvas(...)

    # Converts inline SVG/XML into an immutable Derender node.
    # @return [Sumi::Derender::Node] selected node
    # @see Sumi::Toplevel#Decompile
    def self.Decompile(...) = Sumi.Decompile(...)

    # Converts an SVG/XML file into an immutable Derender node.
    # @return [Sumi::Derender::Node] selected node
    # @see Sumi::Toplevel#DecompileFile
    def self.DecompileFile(...) = Sumi.DecompileFile(...)

    # Converts inline SVG/XML into formatted Sumi DSL source.
    # @return [String] formatted Sumi DSL source
    # @see Sumi::Toplevel#Derender
    def self.Derender(...) = Sumi.Derender(...)

    # Converts an SVG/XML file into formatted Sumi DSL source.
    # @return [String] formatted Sumi DSL source
    # @see Sumi::Toplevel#DerenderFile
    def self.DerenderFile(...) = Sumi.DerenderFile(...)

    # Defines, validates, or looks up a document profile.
    # @return [Class] document class
    # @see Sumi::Toplevel#Document
    def self.Document(...) = Sumi.Document(...)

    # Defines or replaces a document profile.
    # @return [Class] document class
    # @see Sumi::Toplevel#Document!
    def self.Document!(...) = Sumi.Document!(...)

    # Includes an inline SVG/XML node under a graphics element.
    # @return [Sumi::Graphics::Element, nil] included element, or nil when no output is produced
    # @see Sumi::Toplevel#Evaluate
    def self.Evaluate(...) = Sumi.Evaluate(...)

    # Includes only an inline SVG/XML node's children under a graphics element.
    # @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
    # @see Sumi::Toplevel#EvaluateChildren
    def self.EvaluateChildren(...) = Sumi.EvaluateChildren(...)

    # Includes only an SVG/XML file node's children under a graphics element.
    # @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
    # @see Sumi::Toplevel#EvaluateChildrenFile
    def self.EvaluateChildrenFile(...) = Sumi.EvaluateChildrenFile(...)

    # Includes an SVG/XML file node under a graphics element.
    # @return [Sumi::Graphics::Element, nil] included element, or nil when no output is produced
    # @see Sumi::Toplevel#EvaluateFile
    def self.EvaluateFile(...) = Sumi.EvaluateFile(...)

    # Fits a drawable grid to a graphics canvas.
    # @return [Sumi::Sundries::Grid] fitted grid
    # @see Sumi::Toplevel#Grid
    def self.Grid(...) = Sumi.Grid(...)

    # Fits major and minor intervals into a span.
    # @return [Sumi::Sundries::Ruler] fitted ruler
    # @see Sumi::Toplevel#Ruler
    def self.Ruler(...) = Sumi.Ruler(...)

    # Loads nested `.sumi` files through the active executor scope.
    # @return [Array<String>] requested file names
    # @see Sumi::Toplevel#Load
    def self.Load(...) = Sumi.Load(...)

    # Extends a document profile with a named or anonymous graphics mixture.
    # @return [Module, nil] anonymous mixture when supplied, otherwise nil
    # @see Sumi::Toplevel#Mixin
    def self.Mixin(...) = Sumi.Mixin(...)

    # Builds an anonymous callable drawing module.
    # The callable contract is installed before the optional definition runs, so `base` and drawing-method tracking
    # are available throughout the block. The definition keeps its ordinary Ruby lexical constant scope.
    # @yield [mod] optionally defines the callable module
    # @yieldparam mod [Module] module being defined
    # @yieldreturn [Object] ignored definition result
    # @return [Module] new anonymous module extended with {SVG::Module}
    # @example Build a callable drawing module
    #   label = SVG.Module do
    #     base { circle r: 8, fill: "seagreen" }
    #     def call(value) = text value
    #   end
    #
    #   SVG(:minimal) { Call label, "OK" }
    # @see SVG::Module
    def self.Module(&definition)
      mod = ::Module.new
      mod.extend(Graphics::Module)
      mod.module_eval(&definition) if definition
      mod
    end

    # Defines or validates a named paper profile.
    # @return [Symbol, String] original paper profile name
    # @see Sumi::Toplevel#Paper
    def self.Paper(...) = Sumi.Paper(...)

    # Defines or overwrites a named paper profile.
    # @return [Symbol, String] original paper profile name
    # @see Sumi::Toplevel#Paper!
    def self.Paper!(...) = Sumi.Paper!(...)
  end
end
