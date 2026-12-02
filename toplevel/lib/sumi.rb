# frozen_string_literal: true

require "sumi/derender"
require "sumi/function"
require "sumi/geometry"
require "sumi/graphics"
require "sumi/standard"
require "sumi/sundries"

require "sumi/version"

require_relative "sumi/toplevel"
require_relative "sumi/svg"

# SVG-domain facade installed by `require "sumi"`.
# @return [Module] the public SVG operations and types
SVG = Sumi::SVG

# @overload SVG(document = :default, canvas = Undefined, **attributes, &block)
#   Builds an SVG document through the default top-level DSL entrypoint.
#   @param document [Symbol, String, Class, Sumi::Graphics::Canvas, Sumi::Graphics::Paper] document profile,
#     document class, or canvas input that uses the default profile
#   @param canvas [Sumi::Graphics::Canvas, Sumi::Graphics::Paper, Symbol, String, Sumi::Undefined, nil] optional
#     canvas or paper profile
#   @param attributes [Hash] root SVG attributes
#   @yield the document block evaluated in the SVG document context
#   @yieldreturn [void]
#   @return [Sumi::Graphics::Document::Proto] an SVG document object, ready for separate rendering
#   @raise [Sumi::ArgumentError] when the document, paper, or canvas arguments are invalid
# @example Build through the global library entrypoint
#   SVG(:minimal) { circle r: 4 }.Render
# @see Sumi.SVG
# @see Sumi::Toplevel#SVG
def SVG(...) = Sumi.SVG(...)

# Full top-level API for Sumi library and script consumers.
#
# `require "sumi"` installs the global document builder `SVG(...)` and the independent {Sumi::SVG} facade. SVG-domain
# operations use capitalized method names on that facade, such as `SVG.Canvas`, `SVG.Paper`, and `SVG.Derender`. Types
# and namespaces use Ruby's double-colon notation, such as `SVG::Canvas`. Promoted toolkit operations are also
# available on `Sumi` for consumers that prefer the full namespace. {SVG.Module} is a facade-only convenience
# constructor. Process-level operations such as {Sumi.execute} remain on `Sumi`, not the SVG facade.
#
# Including this module in a class or module installs the DSL methods plus convenience constants `F`, `Geometry`,
# `Origin`, and `Export`. Script execution provides the same promoted scope. Extending a module does the same. Extending
# an ordinary object installs methods only and does not write promoted constants to `Object`. Focused component requires
# expose their namespaced component APIs instead of this full top-level surface.
#
# `Load` is meaningful only during {Sumi.execute}, {Sumi.execute_file}, or command-line script execution. It resolves
# nested `.sumi` files through the active executor scope. It is not a general-purpose replacement for Ruby `require`.
#
# @example Include the DSL in an object
#   class Drawing
#     include Sumi
#   end
# @see https://sumi.alef.tr/usage/ Usage guide
# @see https://sumi.alef.tr/compose/ Composition guide
module Sumi
  # @!method self.Canvas(...)
  #   Builds a canvas from a paper profile or explicit dimensions.
  #   @return [Sumi::Graphics::Canvas] canvas value
  #   @see Sumi::Toplevel#Canvas
  # @!method self.Document(...)
  #   Defines, validates, or looks up a document profile.
  #   @return [Class] document class
  #   @see Sumi::Toplevel#Document
  # @!method self.Document!(...)
  #   Defines or replaces a document profile.
  #   @return [Class] document class
  #   @see Sumi::Toplevel#Document!
  # @!method self.SVG(...)
  #   Builds an SVG document through the explicit namespaced top-level API.
  #   @return [Sumi::Graphics::Document::Proto] SVG document object
  #   @see Sumi::Toplevel#SVG
  # @!method self.Mixin(...)
  #   Extends a document profile with a named or anonymous graphics mixture.
  #   @return [Module, nil] anonymous mixture when supplied, otherwise nil
  #   @see Sumi::Toplevel#Mixin
  # @!method self.Paper(...)
  #   Defines or validates a named paper profile.
  #   @return [Symbol, String] original paper profile name
  #   @see Sumi::Toplevel#Paper
  # @!method self.Paper!(...)
  #   Defines or overwrites a named paper profile.
  #   @return [Symbol, String] original paper profile name
  #   @see Sumi::Toplevel#Paper!
  # @!method self.Grid(...)
  #   Fits a drawable grid to a graphics canvas.
  #   @return [Sumi::Sundries::Grid] fitted grid
  #   @see Sumi::Toplevel#Grid
  # @!method self.Ruler(...)
  #   Fits major and minor intervals into a span.
  #   @return [Sumi::Sundries::Ruler] fitted ruler
  #   @see Sumi::Toplevel#Ruler
  # @!method self.Decompile(...)
  #   Converts inline SVG/XML into an immutable Derender node.
  #   @return [Sumi::Derender::Node] selected node
  #   @see Sumi::Toplevel#Decompile
  # @!method self.DecompileFile(...)
  #   Converts an SVG/XML file into an immutable Derender node.
  #   @return [Sumi::Derender::Node] selected node
  #   @see Sumi::Toplevel#DecompileFile
  # @!method self.Derender(...)
  #   Converts inline SVG/XML into formatted Sumi DSL source.
  #   @return [String] formatted Sumi DSL source
  #   @see Sumi::Toplevel#Derender
  # @!method self.DerenderFile(...)
  #   Converts an SVG/XML file into formatted Sumi DSL source.
  #   @return [String] formatted Sumi DSL source
  #   @see Sumi::Toplevel#DerenderFile
  # @!method self.Evaluate(...)
  #   Includes an inline SVG/XML node under a graphics element.
  #   @return [Sumi::Graphics::Element, nil] included element, or nil when no output is produced
  #   @see Sumi::Toplevel#Evaluate
  # @!method self.EvaluateFile(...)
  #   Includes an SVG/XML file node under a graphics element.
  #   @return [Sumi::Graphics::Element, nil] included element, or nil when no output is produced
  #   @see Sumi::Toplevel#EvaluateFile
  # @!method self.EvaluateChildren(...)
  #   Includes only an inline SVG/XML node's children under a graphics element.
  #   @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
  #   @see Sumi::Toplevel#EvaluateChildren
  # @!method self.EvaluateChildrenFile(...)
  #   Includes only an SVG/XML file node's children under a graphics element.
  #   @return [Array<Sumi::Graphics::Element>] immutable included-child snapshot
  #   @see Sumi::Toplevel#EvaluateChildrenFile
  # @!method self.Load(...)
  #   Loads nested `.sumi` files through the active executor scope.
  #   @return [Array<String>] requested file names
  #   @see Sumi::Toplevel#Load

  # Installs the full toplevel DSL into an including class or module.
  # @param base [Module] the class or module receiving the DSL methods
  # @return [void]
  # @api private
  def self.included(base)
    super
    base.include(Toplevel)
  end

  # Installs the full toplevel DSL into an extending object or module.
  # @param base [Object] the receiver extended with the DSL methods
  # @return [void]
  # @note Promoted constants are written only when base is a module or class.
  # @api private
  def self.extended(base)
    super
    base.extend(Toplevel)
  end

  private_class_method :extended, :included
end
