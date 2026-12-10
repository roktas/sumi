# frozen_string_literal: true

require_relative "../test_helper"

module Sumi
  module Standard
    class InternalNameTest < Minitest::Test
      def test_name_list_accepts_sets_and_rejects_invalid_encoding
        assert_equal(%i[rect circle], Name.list!(Set["rect", :circle], context: "element"))

        invalid = +"rect\xFF"
        assert_raises(Sumi::ArgumentError) { Name.normalize!(invalid, context: "element") }
      end
    end

    class InternalListTest < Minitest::Test
      def test_import_sets_list_entries
        mod = Module.new.extend(List)

        mod.import(x: 19, y: 42)

        assert_equal([19, 42], [mod[:x], mod[:y]])
      end

      def test_import_merges_existing_entries
        mod = Module.new.extend(List)

        mod.import(x: 19, y: 42)
        mod.import(y: 13, z: 100)

        assert_equal([19, 42, 100], [mod[:x], mod[:y], mod[:z]])
      end

      def test_common_import_invalidates_cached_sets
        mod = Module.new.extend(Common)
        mod.import(GroupA: %i[alpha])

        assert_equal(Set[:GroupA], mod.groups)
        assert(mod.include?(:alpha))
        assert(mod.is?(:alpha, :GroupA))

        mod.import(GroupB: %i[beta])

        assert_equal(Set[:GroupA, :GroupB], mod.groups)
        assert(mod.include?(:beta))
        assert(mod.is?(:beta, :GroupB))
      end
    end
  end
end
