# frozen_string_literal: true

require_relative "../test_helper"

require "fileutils"
require "tmpdir"
require "yaml"

require "sumi/showcase/catalog"

module Sumi
  module Showcase
    class DSLCatalogTest < Minitest::Test
      ORDINARY_ELEMENT_METHODS = %w[<< \[\] \[\]= at first has? last].freeze
      DATA = YAML.safe_load_file(File.expand_path("../../doc/data/dsl.yml", __dir__))
      ENTRIES = DATA.fetch("letters").values.flatten.freeze
      NON_SVG_VALIDATION_EXAMPLES = %w[Element RDF].freeze

      def test_matches_public_dsl_surface
        assert_equal(public_dsl_names, catalog_names.sort)
      end

      def test_skill_catalog_reference_matches_dsl_catalog
        target = File.expand_path("../../../appendix/agents/skills/sumi/references/catalog.md", __dir__)

        assert_equal(
          Catalog.compact(DATA),
          File.read(target),
          "Regenerate the skill catalog reference with `(cd showcase && bundle exec rake site:catalog)`"
        )
      end

      def test_has_stable_unique_anchors_and_complete_metadata
        anchors = ENTRIES.map { it.fetch("anchor") }

        assert_equal(anchors.uniq, anchors)
        assert_empty(ENTRIES.reject { it.fetch("summary").match?(/\S/) })
        assert_empty(ENTRIES.reject { it.fetch("provider").match?(/\S/) })
        assert_empty(ENTRIES.reject { it.fetch("themes").any? })
        assert_empty(ENTRIES.reject { it.fetch("code").match?(/\S/) })
      end

      def test_uses_reader_facing_provider_labels
        providers = ENTRIES.map { it.fetch("provider") }.uniq

        assert_empty(providers.reject { it == "RDF" || it == it.downcase })
        %w[layer symbol!].each do |name|
          assert_equal("inkscape", ENTRIES.find { it.fetch("name") == name }.fetch("provider"))
        end
      end

      def test_marks_every_callable_module_dsl_word
        names = ENTRIES.filter_map { it.fetch("name") if it["contract"] == "callable" }

        assert_equal(%w[Call Group Layer Layer! Module Symbols base], names.sort)
      end

      def test_keeps_dsl_calls_free_of_optional_parentheses
        dsl_names = catalog_names + Sumi::Standard.elements.map(&:to_s)
        pattern = Regexp.union(dsl_names.map { /(?<![A-Za-z0-9_])#{Regexp.escape(it)}\(/ })
        offenders = ENTRIES.filter_map { it.fetch("name") if it.fetch("code").match?(pattern) }

        assert_empty(offenders)
      end

      ENTRIES.each do |entry|
        anchor = entry.fetch("anchor").tr("-", "_")
        define_method(:"test_runs_#{anchor}_example") do
          Dir.mktmpdir("sumi-dsl-") do |directory|
            prepare(directory)
            capture_io { Dir.chdir(directory) { execute(entry, directory) } }
          end
        end
      end

      private

      def catalog_names = ENTRIES.map { it.fetch("name") }

      def mixture_modules
        [
          Sumi::Graphics::Document::Proto,
          Sumi::Graphics::Document::Base,
          Sumi::Graphics::Document::Inkscape
        ]
          .flat_map(&:ancestors)
          .grep(Module)
          .select do |mod|
            mod.name&.start_with?("Sumi::Graphics::Mixtures::")
          end
          .uniq
      end

      def public_dsl_names
        mixture = mixture_modules.flat_map { it.public_instance_methods(false) }.map(&:to_s)
        facade = Sumi::SVG.singleton_methods(false).map(&:to_s)
        toplevel = Sumi::Toplevel.public_instance_methods(false).map(&:to_s)

        (mixture - ORDINARY_ELEMENT_METHODS + facade + toplevel + %w[PreRender base sumi]).uniq.sort
      end

      def prepare(directory)
        File.write(
          File.join(directory, "shape.svg"),
          "<svg xmlns=\"http://www.w3.org/2000/svg\"><g id=\"group\"><rect id=\"mark\" width=\"4\" height=\"2\"/></g></svg>"
        )
        File.write(File.join(directory, "part.sumi"), "PART_RADIUS = 3\n")
        File.write(
          File.join(directory, "drawing.sumi"),
          "SVG(:minimal) { rect width: 4, height: 2 }.Save \"drawing.svg\"\n"
        )
      end

      def execute(entry, directory)
        code = entry.fetch("code")
        file = File.join(directory, "catalog.sumi")
        mode = entry.fetch("run", entry.fetch("context"))

        case mode
        when "document", "inkscape"
          execute_document(entry, code, file, mode == "inkscape" ? :inkscape : :default)
        when "script"
          result = Sumi.execute(code, file:)
          raise result.error if result.error?
        when "rake"
          execute_rake(code, file)
        else
          flunk("Unknown catalog runner: #{mode}")
        end
      end

      def execute_document(entry, code, file, profile)
        document = Sumi::Graphics.SVG(profile)
        document.instance_eval(code, file, 1)
        NON_SVG_VALIDATION_EXAMPLES.include?(entry.fetch("name")) ? document.Render() : document.call
      end

      def execute_rake(code, file)
        require "sumi/binaries/rake"

        receiver = Object.new.extend(FileUtils)
        result = receiver.instance_eval(code, file, 1)
        raise result.error if result.error?
      end
    end
  end
end
