# frozen_string_literal: true

require_relative "../../test_helper"

module Sumi
  module Standard
    class SpecificationTest < Minitest::Test
      def test_specified_element_names_are_valid
        Standard.elements.each { Conform.new(it) }
      end

      def test_expanded_specification_for_linearGradient
        assert_equal(
          {
            attributes: [
              *Attribute[:Core],
              *Attribute[:EventDocumentElement],
              *Attribute[:EventGlobal],
              *Attribute[:Presentation],
              *Attribute[:Style],
              *Attribute[:Xlink],

              :gradientTransform,
              :gradientUnits,
              :href,
              :spreadMethod,
              :x1,
              :x2,
              :y1,
              :y2
            ],

            elements: [
              *Element[:Descriptive],

              :animate,
              :animateTransform,
              :set,
              :stop
            ],

            model: :SomeElements
          },
          Specification[:linearGradient]
        )
      end

      def test_expanded_specification_for_font
        assert_equal(
          {
            attributes: [
              *Attribute[:Core],
              *Attribute[:Presentation],
              *Attribute[:Style],

              :externalResourcesRequired,
              :"horiz-adv-x",
              :"horiz-origin-x",
              :"horiz-origin-y",
              :"vert-adv-y",
              :"vert-origin-x",
              :"vert-origin-y"
            ],

            elements: [
              *Element[:Descriptive],

              :"font-face",
              :glyph,
              :hkern,
              :"missing-glyph",
              :vkern
            ],

            model: :SomeElements
          },
          Specification[:font]
        )
      end

      def test_model_predicate_matches_requested_models
        assert(Standard.model?(:svg, :SomeElements))
        assert(Standard.model?(:text, :NoneElements, :CDataOrSomeElements))
        refute(Standard.model?(:text, :SomeElements))
        refute(Standard.model?(:missing, :SomeElements))
      end

      def test_missing_lookup_returns_nil
        assert_nil(Standard.specification(:missing))
        assert_nil(Standard.specification(:missing))
      end

      def test_expand_preserves_raw_specification_data
        Specification.import(
          customSpec: {
            attributes: %i[Core id],
            elements: %i[Descriptive title],
            model: :SomeElements
          }
        )
        spec = Specification.send(:data)[:customSpec]
        attributes = spec[:attributes].dup
        elements = spec[:elements].dup

        Specification[:customSpec]

        assert_equal(attributes, spec[:attributes])
        assert_equal(elements, spec[:elements])
      ensure
        Specification.send(:data).delete(:customSpec)
        Specification.import
      end

      def test_expanded_snapshot_is_mutation_isolated
        Specification.import(
          customSpec: {
            attributes: %i[Core id],
            elements: %i[Descriptive title],
            model: :SomeElements
          }
        )

        spec = Specification[:customSpec]
        spec[:attributes] << :customAttribute
        spec[:elements] << :customElement

        assert_equal(Attribute[:Core], Specification[:customSpec][:attributes])
        assert_equal(Element[:Descriptive], Specification[:customSpec][:elements])
      ensure
        Specification.send(:data).delete(:customSpec)
        Specification.import
      end

      def test_specification_import_invalidates_cached_specs
        first = Specification.raw(:svg)
        assert_same(first, Specification.raw(:svg))

        Specification.import(
          customSpec: {
            attributes: %i[Core],
            elements: %i[Descriptive],
            model: :SomeElements
          }
        )
        second = Specification.raw(:svg)

        refute_same(first, second)
        assert_equal(first, second)
        assert_equal(Attribute[:Core], Specification[:customSpec][:attributes])
      ensure
        Specification.send(:data).delete(:customSpec)
        Specification.import
      end
    end

    class SpecificationConsistencyTest < Minitest::Test
      def test_specifications_match_element_registry
        assert_equal(Element.all, Set[*Specification.send(:data).keys])
      end

      def test_expanded_names_are_not_duplicated
        Standard.elements.each do |name|
          spec = Standard.specification(name)

          assert_equal(spec[:attributes].uniq, spec[:attributes], "#{name}: Duplicate attributes")
          assert_equal(spec[:elements].uniq, spec[:elements], "#{name}: Duplicate elements") if spec[:elements]
        end
      end

      def test_expanded_names_belong_to_their_registry
        Standard.elements.each do |name|
          spec = Standard.specification(name)
          unknown_attributes = spec[:attributes].reject { Attribute.include?(it) }
          unknown_elements = (spec[:elements] || []).reject { Element.include?(it) }

          assert_empty(unknown_attributes, "#{name}: Unknown attributes")
          assert_empty(unknown_elements, "#{name}: Unknown elements")
        end
      end

      def test_listed_elements_are_not_duplicated_in_any_group
        Specification.send(:data).each do |name, spec|
          next unless (elements = spec[:elements])

          groups = elements.select { |name| Specification.group?(name) }
          themselves = elements - groups

          duplicates = {}

          themselves.each do |element|
            groups.each do |group|
              next unless Element.is?(element, group)

              (duplicates[element] ||= []) << group
            end
          end

          assert_empty(duplicates, "#{name}: Elements already in a group")
        end
      end

      def test_listed_attributes_are_not_duplicated_in_any_group
        Specification.send(:data).each do |name, spec|
          next unless (attributes = spec[:attributes])

          groups = attributes.select { |name| Specification.group?(name) }
          themselves = attributes - groups

          duplicates = {}

          themselves.each do |attribute|
            groups.each do |group|
              next unless Attribute.is?(attribute, group)

              (duplicates[attribute] ||= []) << group
            end
          end

          assert_empty(duplicates, "#{name}: Attributes already in a group")
        end
      end
    end
  end
end
