# frozen_string_literal: true

require "sumi/graphics"

module Sumi
  module Toplevel
    # @overload Canvas(paper, **overrides)
    #   Builds a canvas from a paper profile with optional field overrides.
    #   @param paper [Sumi::Graphics::Paper, Symbol, String] paper object or registered profile
    #   @param overrides [Hash] canvas field overrides
    #   @return [Sumi::Graphics::Canvas]
    #   @raise [Sumi::ArgumentError] when the paper or an override is invalid
    # @overload Canvas(width:, height:, unit: "mm", name: :custom, margins: [])
    #   Builds a canvas from an explicit size.
    #   @param width [Numeric] canvas width
    #   @param height [Numeric] canvas height
    #   @param unit [Symbol, String] SVG unit
    #   @param name [Symbol, String] paper name
    #   @param margins [Array<Numeric>] margin shorthand values
    #   @return [Sumi::Graphics::Canvas]
    #   @raise [Sumi::ArgumentError] when a required field is omitted or a value is invalid
    # @example Build a paper-backed canvas
    #   canvas = Sumi.Canvas :a4, margins: [12, 10]
    # @see Sumi.Canvas
    # @see Sumi::Graphics.canvas
    def Canvas(...) = Graphics.canvas(...)

    # @overload Document(name)
    #   Looks up an existing document profile by name.
    #   @param name [Symbol, String] profile name
    #   @return [Class] document class
    #   @raise [Sumi::ArgumentError] when the profile is unknown
    # @overload Document(name, preambles: Undefined, attributes: Undefined)
    #   Defines or validates a named document profile.
    #   @param name [Symbol, String] profile name
    #   @param preambles [Array<String>, nil, Sumi::Undefined] document preamble lines
    #   @param attributes [Hash, nil, Sumi::Undefined] default root attributes
    #   @return [Class] document class
    #   @raise [Sumi::ArgumentError] when a profile conflicts or metadata is invalid
    # @overload Document(preambles: Undefined, attributes: Undefined)
    #   Defines an anonymous document profile without registering it globally.
    #   @param preambles [Array<String>, nil, Sumi::Undefined] document preamble lines
    #   @param attributes [Hash, nil, Sumi::Undefined] default root attributes
    #   @return [Class] anonymous document class
    #   @raise [Sumi::ArgumentError] when metadata is invalid
    # @return [Class] document class
    # @example Define and use a document profile
    #   Sumi.Document :icon, attributes: {viewBox: "0 0 24 24"}
    #   drawing = Sumi.SVG(:icon) { circle cx: 12, cy: 12, r: 10 }
    # @see Sumi.Document
    # @see Sumi::Graphics.document
    def Document(...) = Graphics.document(...)

    # Defines or replaces a document profile.
    # @param name [Symbol, String] profile name
    # @param preambles [Array<String>, nil] document preamble lines
    # @param attributes [Hash, nil] default root attributes
    # @return [Class] document class
    # @raise [Sumi::ArgumentError] when the name or metadata is invalid
    # @see Sumi.Document!
    # @see Sumi::Graphics.document!
    def Document!(name, preambles: [], attributes: {})
      Graphics.document!(name, preambles:, attributes:)
    end

    # Builds an SVG document through the full Sumi top-level DSL.
    # @param document [Symbol, String, Class, Sumi::Graphics::Canvas, Sumi::Graphics::Paper] document profile,
    #   document class, or canvas input that uses the default profile
    # @param canvas [Sumi::Graphics::Canvas, Sumi::Graphics::Paper, Symbol, String, Sumi::Undefined, nil] optional
    #   canvas or paper profile
    # @param attributes [Hash] root SVG attributes
    # @yield the document block evaluated in the SVG document context
    # @yieldreturn [void]
    # @return [Sumi::Graphics::Document::Proto] SVG document object
    # @raise [Sumi::ArgumentError] when the document, paper, or canvas arguments are invalid
    # @see Sumi.SVG
    # @see Sumi::Graphics.SVG
    def SVG(document = :default, canvas = Undefined, **attributes, &block)
      Graphics.SVG(document, canvas, **attributes, &block)
    end

    # @overload Mixin(mod, document = Sumi::Graphics::Document::Base)
    #   Adds a named graphics mixture to a document class.
    #   @param mod [Symbol, String] named mixture to mix into the document
    #   @param document [Class] document class receiving the mixture
    #   @return [nil]
    #   @raise [NameError] when a named mixture cannot be resolved
    #   @see Sumi.Mixin
    #   @see Sumi::Graphics::Mixtures.mixin
    # @overload Mixin(mod, document = Sumi::Graphics::Document::Base, &block)
    #   Adds a named graphics mixture and an anonymous extension to a document class.
    #   @param mod [Symbol, String] named mixture to mix into the document
    #   @param document [Class] document class receiving the mixture
    #   @yield optional anonymous mixture module body
    #   @yieldreturn [void]
    #   @return [Module] anonymous mixture
    #   @raise [NameError] when a named mixture cannot be resolved
    #   @see Sumi.Mixin
    #   @see Sumi::Graphics::Mixtures.mixin
    # @overload Mixin(document = Sumi::Graphics::Document::Base, &block)
    #   Adds an anonymous graphics mixture to a document class.
    #   @param document [Class] document class receiving the mixture
    #   @yield anonymous mixture module body
    #   @yieldreturn [void]
    #   @return [Module] anonymous mixture
    #   @raise [Sumi::ArgumentError] when no named mixture or block is given
    #   @see Sumi.Mixin
    #   @see Sumi::Graphics::Mixtures.mixin
    def Mixin(...) = Graphics::Mixtures.mixin(...)

    # @overload Paper(width, height, name = :custom, unit: "mm")
    #   Defines or validates a named paper profile for DSL use.
    #   @param width [Numeric] paper width
    #   @param height [Numeric] paper height
    #   @param name [Symbol, String] paper profile name
    #   @param unit [String, Symbol] size unit
    #   @return [Symbol, String] the original paper profile name
    #   @raise [Sumi::ArgumentError] when the profile is invalid or an existing profile differs
    #   @see Sumi.Paper
    #   @see Sumi::Graphics#paper
    def Paper(...) = Graphics.paper(...)

    # @overload Paper!(width, height, name = :custom, unit: "mm")
    #   Defines or overwrites a named paper profile for DSL use.
    #   @param width [Numeric] paper width
    #   @param height [Numeric] paper height
    #   @param name [Symbol, String] paper profile name
    #   @param unit [String, Symbol] size unit
    #   @return [Symbol, String] the original paper profile name
    #   @raise [Sumi::ArgumentError] when the profile is invalid or the paper name is reserved
    #   @see Sumi.Paper!
    #   @see Sumi::Graphics#paper!
    def Paper!(...) = Graphics.paper!(...)
  end
end
