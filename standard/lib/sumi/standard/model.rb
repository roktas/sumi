# frozen_string_literal: true

module Sumi
  module Standard
    # SVG content model validators used by {Conform}.
    # @api private
    module Model
      # Accepts any child elements and character data inside foreignObject.
      module AnyContent
        # Applies the unrestricted content model.
        def apply(**)
        end
      end

      # Validates elements that allow only character data.
      module CDataOnly
        # Applies this content model.
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedElementsError] when child elements are present
        def apply(elements:, **)
          UnallowedElementsError.(element, elements) unless elements.empty?
        end
      end

      # Validates elements that allow character data or selected child elements.
      module CDataOrSomeElements
        # Applies this content model.
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedElementsError] when unallowed child elements are present
        def apply(elements:, **)
          unallowed = elements.reject { allowed_elements.include?(it) }
          UnallowedElementsError.(element, unallowed.uniq) unless unallowed.empty?
        end
      end

      # Validates empty elements.
      module NoneElements
        # Applies this content model.
        # @param cdata [String, nil] character data content
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedCDataError] when character data is present
        # @raise [Sumi::UnallowedElementsError] when child elements are present
        def apply(cdata:, elements:)
          UnallowedCDataError.(element, cdata) if cdata

          UnallowedElementsError.(element, elements) unless elements.empty?
        end
      end

      # Validates elements that allow selected child elements but no character data.
      module SomeElements
        # Applies this content model.
        # @param cdata [String, nil] character data content
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedCDataError] when character data is present
        # @raise [Sumi::UnallowedElementsError] when unallowed child elements are present
        def apply(cdata:, elements:)
          UnallowedCDataError.(element, cdata) if cdata

          unallowed = elements.reject { allowed_elements.include?(it) }
          UnallowedElementsError.(element, unallowed.uniq) unless unallowed.empty?
        end
      end

      # Validates the special `feDiffuseLighting` content model.
      module SpecialFeDiffuseLighting
        # Applies this content model.
        # @param cdata [String, nil] character data content
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedCDataError] when character data is present
        # @raise [Sumi::UnallowedElementsError] when unallowed child elements are present
        # @raise [Sumi::UnmetConditionError] when required light source elements are absent
        def apply(cdata:, elements:)
          UnallowedCDataError.(element, cdata) if cdata

          unless (filter_light_source_elements = Element.pick(elements, :FilterLightSource)).size == 1
            UnmetConditionError.(element, "Exactly one FilterLightSource element required")
          end

          unless (unallowed = Element.unpick(elements - filter_light_source_elements, :Descriptive)).empty?
            UnallowedElementsError.(element, unallowed)
          end
        end
      end

      # Validates the special `feSpecularLighting` content model.
      module SpecialFeSpecularLighting
        # Applies this content model.
        # @param cdata [String, nil] character data content
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedCDataError] when character data is present
        # @raise [Sumi::UnallowedElementsError] when unallowed child elements are present
        # @raise [Sumi::UnmetConditionError] when the first child is not a light source
        def apply(cdata:, elements:)
          UnallowedCDataError.(element, cdata) if cdata

          unless Element.is?(elements.first, :FilterLightSource)
            UnmetConditionError.(element, "Exactly one FilterLightSource element as first required")
          end

          unless (unallowed = Element.unpick(elements[1..], :Descriptive)).empty?
            UnallowedElementsError.(element, unallowed)
          end
        end
      end

      # Validates the special `font-face` content model.
      module SpecialFontFace
        # Applies this content model.
        # @param cdata [String, nil] character data content
        # @param elements [Array<Symbol>] child element names
        # @return [nil]
        # @raise [Sumi::UnallowedCDataError] when character data is present
        # @raise [Sumi::UnallowedElementsError] when unallowed child elements are present
        # @raise [Sumi::UnmetConditionError] when more than one `font-face-src` child is present
        def apply(cdata:, elements:)
          UnallowedCDataError.(element, cdata) if cdata

          font_face_count = elements.count(:"font-face-src")
          UnmetConditionError.(element, "At most one font-face-src element allowed") if font_face_count > 1

          rest = font_face_count.zero? ? elements : elements.reject { it == :"font-face-src" }
          unless (unallowed = Element.unpick(rest, :Descriptive)).empty?
            UnallowedElementsError.(element, unallowed)
          end
        end
      end
    end
  end
end
