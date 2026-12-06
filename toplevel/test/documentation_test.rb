# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"

module Sumi
  class DocumentationTest < Minitest::Test
    ROOT = ::File.expand_path("../..", __dir__)
    LIB_FILES = ::Dir[::File.join(ROOT, "*/*.gemspec")]
      .flat_map { ::Dir[::File.join(::File.dirname(it), "lib/**/*.rb")] }
      .freeze
    CONTRACT_TAGS = %w[param raise return yield yieldparam yieldreturn].freeze
    GENERIC_RETURNS = %w[Array Hash Object].freeze
    CONSTANT_ALIAS_PREFIXES = %w[Sumi::F:: Sumi::SVG::].freeze
    GUIDE_ROOT = ::File.join(ROOT, "showcase/doc/content")
    GUIDE_URL = "https://sumi.alef.tr/"
    EXAMPLE_CONTEXT_PATTERNS = {
      "Sumi::Function" => /(?<![\w:.])F\./,
      "Sumi::Geometry" => /(?<![\w:.])(?:Arc|Circle|Element|Ellipse|Equation|LengthAngle|Line|Operation|Origin|Parallelogram|Point|Polygon|Polyline|Rect|Segment|Square|Triangle)(?=[.\[])/,
      "Sumi::Graphics" => /(?<![\w:.])(?:Attributes|Canvas|Content|Document|Margin|Paper|SVG)(?=\s|[.:\[(])|(?<![\w:.])document\s*\(/
    }.freeze
    DATA_CLASS_SURFACES = {
      "Sumi::Executor::Result" => %i[members new],
      "Sumi::Function::Location" => %i[members new],
      "Sumi::Function::Shell::Result" => %i[members new],
      "Sumi::Geometry::LengthAngle" => %i[\[\] members new],
      "Sumi::Geometry::Point" => %i[\[\] members new],
      "Sumi::Geometry::Segment" => %i[\[\] members new],
      "Sumi::Graphics::Margin" => %i[\[\] members new],
      "Sumi::Graphics::Mixtures::Stop" => %i[members],
      "Sumi::Graphics::Paper" => %i[\[\] members new]
    }.freeze
    DATA_CLASS_METHODS = DATA_CLASS_SURFACES.values.flatten.uniq.freeze
    DATA_INSTANCE_METHODS = %i[== deconstruct deconstruct_keys eql? hash inspect to_h with].freeze
    EXACT_CONTRACTS = {
      "#SVG" => [[%w[document canvas attributes], ["Sumi::Graphics::Document::Proto"]]],
      "Sumi::SVG.Module" => [[[], ["Module"]]],
      "Sumi::Toplevel#SVG" => [[%w[document canvas attributes], ["Sumi::Graphics::Document::Proto"]]],
      "Sumi::Toplevel#Mixin" => [
        [%w[mod document], ["nil"]],
        [%w[mod document], ["Module"]],
        [%w[document], ["Module"]]
      ],
      "Sumi::Toplevel#Paper" => [[%w[width height name unit], %w[Symbol String]]],
      "Sumi::Toplevel#Paper!" => [[%w[width height name unit], %w[Symbol String]]],
      "Sumi::Geometry::Segment.horizontal" => [[%w[length], ["Sumi::Geometry::Segment"]]],
      "Sumi::Geometry::Segment.vertical" => [[%w[length], ["Sumi::Geometry::Segment"]]],
      "Sumi::Geometry::LengthAngle.[]" => [[%w[length angle], ["Sumi::Geometry::LengthAngle"]]],
      "Sumi::Geometry::Point.[]" => [[%w[x y], ["Sumi::Geometry::Point"]]],
      "Sumi::Geometry::Segment.[]" => [[%w[length angle], ["Sumi::Geometry::Segment"]]],
      "Sumi::Graphics::Margin.[]" => [[%w[top right bottom left], ["Sumi::Graphics::Margin"]]],
      "Sumi::Graphics::Margin#adjust" => [[%w[h v], ["Sumi::Graphics::Margin"]]],
      "Sumi::Graphics::Mixtures::Export#PDF" => [[%w[path kwargs], ["String"]]],
      "Sumi::Graphics::Mixtures::Export#PNG" => [[%w[path kwargs], ["String"]]],
      "Sumi::Graphics::Mixtures::Hatch#Hatch" => [
        [%w[element angle step initial kwargs], ["Array<Sumi::Graphics::Element>"]]
      ],
      "Sumi::Graphics::Mixtures::Save#Out" => [[%w[kwargs], ["nil"]]],
      "Sumi::Graphics::Mixtures::Save#Save" => [[%w[path default backup_suffix kwargs], %w[String nil]]],
      "Sumi::Graphics::Mixtures::Save#Write" => [[%w[path kwargs], %w[String nil]]],
      "Sumi::Graphics::Paper.[]" => [[%w[width height unit name], ["Sumi::Graphics::Paper"]]],
      "Sumi::Graphics::Mixtures::Render#Render" => [[%w[options], ["String"]]],
      "Sumi::Derender::Node#content" => [[[], ["String"]]],
      "Sumi::Derender::Node#namespaces" => [[[], ["Hash{String => String}"]]],
      "Sumi::Derender::Node#find" => [[%w[arg by], ["Sumi::Derender::Node", "nil"]]],
      "Sumi::Executor::Result#value" => [[[], %w[Object nil]]],
      "Sumi::Executor::Result#error" => [[[], ["Sumi::Executor::Error", "nil"]]],
      "Sumi::Executor::Result#stack" => [[[], ["Array<String>"]]]
    }.freeze
    DERENDER_ID_CONTRACTS = %w[
      Sumi::Derender.decompile
      Sumi::Derender.decompile_file
      Sumi::Derender.derender
      Sumi::Derender.derender_file
      Sumi::Derender.evaluate
      Sumi::Derender.evaluate_children
      Sumi::Derender.evaluate_children_file
      Sumi::Derender.evaluate_file
      Sumi::Toplevel#Decompile
      Sumi::Toplevel#DecompileFile
      Sumi::Toplevel#Derender
      Sumi::Toplevel#DerenderFile
      Sumi::Toplevel#Evaluate
      Sumi::Toplevel#EvaluateChildren
      Sumi::Toplevel#EvaluateChildrenFile
      Sumi::Toplevel#EvaluateFile
    ]
      .to_h { [it, %w[String Symbol nil]] }
      .merge(
        %w[
          Sumi::Graphics::Mixtures::Include#Include
          Sumi::Graphics::Mixtures::Include#IncludeChildren
        ].to_h { [it, %w[String Symbol]] }
      )
      .freeze
    DERENDER_OMIT_CONTRACTS = DERENDER_ID_CONTRACTS
      .keys
      .to_h { [it, ["String", "Symbol", "Array<String, Symbol>", "nil"]] }
      .freeze
    SEMANTICS = {
      "Sumi::Derender.decompile_file" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      },
      "Sumi::Derender.derender_file" => {
        raises: ["Sumi::ArgumentError", "Sumi::PanicError", "SystemCallError"]
      },
      "Sumi::Derender.evaluate_children_file" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      },
      "Sumi::Derender.evaluate_file" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      },
      "Sumi::Function::File#changed?" => {
        raises: ["SystemCallError"]
      },
      "Sumi::Function::File#out" => {
        raises: ["SystemCallError"]
      },
      "Sumi::Function::File#touch" => {
        raises: ["SystemCallError"]
      },
      "Sumi::Function::Locate.call" => {
        raises: ["Errno::ENOENT", "Errno::ENOTDIR"]
      },
      "Sumi::Function.locate" => {
        raises: ["Sumi::Error", "Errno::ENOENT", "Errno::ENOTDIR"]
      },
      "Sumi::Graphics::Mixtures::Include#Include" => {
        raises: ["Sumi::ArgumentError", "SystemCallError", "Sumi::MissingComponentError"]
      },
      "Sumi::Graphics::Mixtures::Include#IncludeChildren" => {
        raises: ["Sumi::ArgumentError", "SystemCallError", "Sumi::MissingComponentError"]
      },
      "Sumi::Graphics::Margin#adjust" => {
        raises: ["Sumi::ArgumentError"]
      },
      "Sumi::Graphics::Mixtures::Export#PDF" => {
        options: {
          "css" => %w[String nil],
          "default" => ["String", "#to_path", "nil"],
          "dpi" => ["Numeric"],
          "height" => %w[Numeric nil],
          "declaration" => %w[Hash nil],
          "preview" => %w[String nil],
          "fallback" => ["Boolean"],
          "width" => %w[Numeric nil]
        },
        raises: [
          "Sumi::ArgumentError",
          "Sumi::ValidationError",
          "Sumi::Graphics::LintError",
          "Sumi::MissingComponentError",
          "Sumi::MissingComponentError",
          "Sumi::Sundries::Export::ExportError",
          "Sumi::Sundries::Imprint::Error",
          "SystemCallError"
        ]
      },
      "Sumi::Graphics::Mixtures::Export#PNG" => {
        options: {
          "css" => %w[String nil],
          "default" => ["String", "#to_path", "nil"],
          "dpi" => ["Numeric"],
          "height" => %w[Numeric nil],
          "width" => %w[Numeric nil]
        },
        raises: [
          "Sumi::ArgumentError",
          "Sumi::ValidationError",
          "Sumi::Graphics::LintError",
          "Sumi::MissingComponentError",
          "Sumi::MissingComponentError",
          "Sumi::Sundries::Export::ExportError",
          "SystemCallError"
        ]
      },
      "Sumi::Graphics::Mixtures::Hatch#Hatch" => {
        raises: [
          "Sumi::MissingComponentError",
          "Sumi::Geometry::Operation::OperationInapplicableError",
          "Sumi::Geometry::Error",
          "Sumi::Geometry::Operation::OperationError"
        ]
      },
      "Sumi::Graphics::Mixtures::Save#Out" => {
        raises: ["Sumi::ArgumentError", "Sumi::ValidationError", "Sumi::Graphics::LintError"],
        sees: ["Sumi::Graphics::Document::Proto#call"]
      },
      "Sumi::Graphics::Mixtures::Save#Save" => {
        raises: ["Sumi::ArgumentError", "Sumi::ValidationError", "Sumi::Graphics::LintError", "SystemCallError"],
        sees: ["Sumi::Graphics::Document::Proto#call"]
      },
      "Sumi::Graphics::Mixtures::Save#Write" => {
        raises: ["Sumi::ArgumentError", "Sumi::ValidationError", "Sumi::Graphics::LintError", "SystemCallError"],
        sees: ["Sumi::Graphics::Document::Proto#call"]
      },
      "Sumi::Geometry::Element#intersection" => {
        raises: ["Sumi::Geometry::Error", "Sumi::PanicError"]
      },
      "Sumi::Graphics::Document::Proto#call" => {
        raises: ["Sumi::ArgumentError", "Sumi::ValidationError", "Sumi::Graphics::LintError"]
      },
      "Sumi::Graphics::Element.root" => {
        raises: ["Sumi::ArgumentError", "Sumi::ArgumentError"]
      },
      "Sumi::Graphics::Mixtures::Core#<<" => {
        raises: ["Sumi::ArgumentError"]
      },
      "Sumi::Toplevel#Decompile" => {
        raises: ["Sumi::ArgumentError"]
      },
      "Sumi::Toplevel#DecompileFile" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      },
      "Sumi::Toplevel#Derender" => {
        raises: ["Sumi::ArgumentError", "Sumi::PanicError"]
      },
      "Sumi::Toplevel#DerenderFile" => {
        raises: ["Sumi::ArgumentError", "Sumi::PanicError", "SystemCallError"]
      },
      "Sumi::Toplevel#Evaluate" => {
        raises: ["Sumi::ArgumentError"]
      },
      "Sumi::Toplevel#EvaluateChildren" => {
        raises: ["Sumi::ArgumentError"]
      },
      "Sumi::Toplevel#EvaluateChildrenFile" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      },
      "Sumi::Toplevel#EvaluateFile" => {
        raises: ["Sumi::ArgumentError", "SystemCallError"]
      }
    }.freeze
    PUBLIC_CONSTANTS = %w[
      Sumi::F
      Sumi::Geometry::Origin
      Sumi::Graphics::Attributes
      Sumi::Graphics::Document::Profile
      Sumi::Sundries::Export
    ]
      .freeze
    PRIVATE_OBJECTS = %w[
      Sumi::Derender::Header
      Sumi::Executor::Scope
      Sumi::Executor::Source
      Sumi::Executor::State
      Sumi::Skill
      Sumi::Sundries::Export::Input
      Sumi::Sundries::Export::Metadata
      Sumi::Sundries::Export::Render
      Sumi::Sundries::Export::Renderer
      Sumi::Sundries::Export::Staging
      Sumi::Sundries::Export::Stamp
      Sumi::Sundries::Export::Stamp::Editor
    ]
      .freeze
    CONSTRUCTORS = {
      "Sumi::Executor" => false,
      "Sumi::Executor::Error" => true,
      "Sumi::Executor::Result" => true,
      "Sumi::Geometry::Element" => false,
      "Sumi::Geometry::Element::Lined" => false,
      "Sumi::Graphics::Content" => false,
      "Sumi::Graphics::Content::CData" => false,
      "Sumi::Graphics::Content::CSS" => false,
      "Sumi::Graphics::Content::Encoded" => false,
      "Sumi::Graphics::Content::Verbatim" => false,
      "Sumi::Graphics::Element" => false,
      "Sumi::Sundries::Grid::Axis" => false,
      "Sumi::Sundries::Grid::Axis::Query" => false,
      "Sumi::Sundries::Grid::X" => false,
      "Sumi::Sundries::Grid::Y" => false
    }.freeze
    WORKFLOW_EXAMPLES = %w[
      Sumi::Derender
      Sumi.execute
      Sumi::Geometry
      Sumi::Graphics
      Sumi::Standard
      Sumi::Sundries::Export
    ]
      .freeze
    TOPLEVEL_FORWARDERS = %w[
      Canvas
      Decompile
      DecompileFile
      Derender
      DerenderFile
      Document
      Document!
      Evaluate
      EvaluateChildren
      EvaluateChildrenFile
      EvaluateFile
      Grid
      Load
      Mixin
      Paper
      Paper!
      Ruler
      SVG
    ]
      .to_h { ["Sumi.#{it}", "Sumi::Toplevel##{it}"] }
      .freeze
    SVG_FORWARDERS = (TOPLEVEL_FORWARDERS.keys.map { it.delete_prefix("Sumi.") } - ["SVG"])
      .to_h { ["Sumi::SVG.#{it}", "Sumi::Toplevel##{it}"] }
      .freeze

    def self.registry
      return @registry if @registry

      silence_warnings do
        require "yard"

        YARD::Registry.clear
        YARD::Parser::SourceParser.parse(LIB_FILES)
        @registry = YARD::Registry
      end
    end

    def self.silence_warnings
      verbose = $VERBOSE
      $VERBOSE = nil
      yield
    ensure
      $VERBOSE = verbose
    end

    private_class_method :registry, :silence_warnings

    def test_api_private_visibility_matches_runtime
      assert_raises(NameError) { Executor::Source }

      assert_yard_object("Sumi::Sundries::Grid::Axis")
      assert_yard_object("Sumi::Sundries::Grid::Axis::Query")
      assert(Sundries::Grid.const_defined?(:Axis, false))
      assert(Sundries::Grid::Axis.const_defined?(:Query, false))
    end

    def test_api_private_methods_are_runtime_private
      exposed = registry.all(:method).filter_map do |object|
        next unless object.tag(:api)&.text == "private"
        next if effective_private?(object.namespace) || !feature_loaded?(object.file)

        object.path if runtime_public?(object)
      end

      assert_empty(exposed, "Private API methods exposed at runtime:\n#{exposed.join("\n")}")
    end

    def test_constructor_support_is_explicit
      CONSTRUCTORS.each do |path, supported|
        owner = runtime_constant(path)
        constructor = yard("#{path}#initialize")
        documented = constructor && !effective_private?(constructor)

        assert_equal(supported, owner.respond_to?(:new), "#{path}.new support")
        assert_equal(supported, !!documented, "#{path}.new documentation")
      end
    end

    def test_data_class_surfaces_are_explicit
      classes = runtime_modules.select { data_class?(it) }

      assert_equal(DATA_CLASS_SURFACES.keys.sort, classes.map(&:name).sort)
      classes.each do |owner|
        expected = DATA_CLASS_SURFACES.fetch(owner.name)
        %i[\[\] members new].each do |name|
          assert_equal(expected.include?(name), owner.respond_to?(name), "#{owner.name}.#{name} support")
        end
      end
    end

    def test_documented_method_visibility_matches_runtime
      errors = registry.all(:method).filter_map { visibility_error(it) }

      assert_empty(errors, errors.join("\n"))
    end

    def test_public_manifest_and_private_pages_are_explicit
      PUBLIC_CONSTANTS.each { assert_yard_object(it) }
      PRIVATE_OBJECTS.each { assert_equal("private", yard(it).tag(:api)&.text, it) }
    end

    def test_ci_builds_documentation
      workflow = ::File.read(::File.join(ROOT, ".github/workflows/test.yml"))

      assert_includes(::File.read(::File.join(ROOT, ".yardopts")), "--hide-api private")
      assert_includes(workflow, "bundle exec rake doc:check")
      assert_includes(workflow, "actions/upload-artifact")
      assert_includes(workflow, ".local/var/ruby/doc/api")
    end

    def test_yard_sources_cover_every_component
      sources = ::File.readlines(::File.join(ROOT, ".yardopts"), chomp: true)
      expected = ::Dir[::File.join(ROOT, "*/*.gemspec")].map do |gemspec|
        "#{::File.basename(::File.dirname(gemspec))}/lib/**/*.rb"
      end

      assert_empty(expected - sources)
    end

    def test_docs_site_links_generated_api
      content = ::File.read(::File.join(ROOT, "showcase/doc/content/api.md"))

      assert_includes(content, "https://sumi.alef.tr/api/ruby/")
    end

    def test_public_method_inventory_matches_runtime
      missing = intended_methods.reject { runtime_method?(it) }.map(&:path)
      unexpected = runtime_methods.reject { documented_runtime_method?(it) }

      assert_empty(missing, "Documented methods missing at runtime:\n#{missing.join("\n")}")
      assert_empty(unexpected, "Runtime methods missing from YARD:\n#{unexpected.join("\n")}")
    end

    def test_public_methods_have_complete_contracts
      errors = intended_methods.flat_map { contract_errors(it) }

      assert_empty(errors, errors.join("\n"))
    end

    def test_high_value_contracts_are_exact
      EXACT_CONTRACTS.each do |path, expected|
        object = yard(path)
        actual = contract_sources(object).map do |source|
          returns = source.tags(:return).flat_map { it.types || [] }.uniq
          [expected_params(source), returns]
        end

        assert_equal(expected, actual, path)
      end
    end

    def test_derender_id_contracts_are_consistent
      DERENDER_ID_CONTRACTS.each do |path, expected|
        id = yard(path).tags(:param).find { it.name == "id" }

        assert_equal(expected, id&.types, path)
      end
    end

    def test_derender_omit_contracts_are_consistent
      DERENDER_OMIT_CONTRACTS.each do |path, expected|
        omit = yard(path).tags(:param).find { it.name == "omit" }

        assert_equal(expected, omit&.types, path)
      end
    end

    def test_semantic_contracts_are_exact
      SEMANTICS.each do |path, contract|
        object = yard(path)
        contract.each do |facet, expected|
          assert_equal(expected, semantic_value(object, facet), "#{path} #{facet}")
        end
      end
    end

    def test_public_docs_exclude_tool_directives
      errors = public_objects.filter_map do |object|
        next unless object.docstring.to_s.match?(/\b(?:rubocop|standard|reek):(?:disable|enable)\b/i)

        object.path
      end

      assert_empty(errors, "Tool directives in public docs:\n#{errors.join("\n")}")
    end

    def test_core_workflows_have_examples
      missing = WORKFLOW_EXAMPLES.reject { yard(it).tags(:example).any? }

      assert_empty(missing, "Core workflows without examples:\n#{missing.join("\n")}")
    end

    def test_examples_are_named
      errors = registry.all.flat_map do |object|
        example_tags(object).filter_map do |example|
          "#{object.path}: unnamed example" if example.name.to_s.strip.empty?
        end
      end

      assert_empty(errors, errors.join("\n"))
    end

    def test_selected_yard_examples_produce_the_documented_values
      examples = yard("Sumi::Sundries::Tile").tags(:example)
      first = examples.find { it.name == "Address cells by row and column" }
      assert_equal([26.0, 24.0], instance_eval(first.text, "yard-example.rb"))

      Dir.mktmpdir do |directory|
        Dir.chdir(directory) do
          yard("Sumi::Sundries::Export").tags(:example).each do |example|
            instance_eval(example.text, "yard-example.rb")
          end

          assert_equal("%PDF-", File.binread("drawing.pdf", 5))
          image = Cairo::ImageSurface.from_png("drawing.png")
          assert_equal([320, 320], [image.width, image.height])
        end
      end
    end

    def test_component_examples_use_namespaced_entrypoints
      errors = EXAMPLE_CONTEXT_PATTERNS.flat_map do |prefix, pattern|
        registry.all.select { it.path.start_with?(prefix) }.flat_map do |object|
          example_tags(object).filter_map do |example|
            code = example.text.lines.map { it.sub(/\s+#.*\z/, "") }.join
            "#{object.path}: #{example.name}" if code.match?(pattern)
          end
        end
      end

      assert_empty(errors, "Component examples depend on promoted aliases:\n#{errors.join("\n")}")
    end

    def test_guide_links_resolve
      errors = registry.all.flat_map do |object|
        object.tags(:see).filter_map { guide_link_error(object.path, it.name) }
      end

      assert_empty(errors, errors.join("\n"))
    end

    def test_namespaced_toplevel_forwarders_are_cross_linked
      errors = TOPLEVEL_FORWARDERS.merge(SVG_FORWARDERS).filter_map do |path, implementation|
        object = yard(path)
        next "#{path}: missing" unless object
        next if object.tags(:see).map(&:name).include?(implementation)

        "#{path}: missing @see #{implementation}"
      end

      assert_empty(errors, errors.join("\n"))
    end

    def test_constant_visibility_matches_documentation
      errors = registry
        .all
        .select { %i[class module].include?(it.type) && feature_loaded?(it.file) }
        .filter_map { constant_visibility_error(it) }

      assert_empty(errors, errors.join("\n"))

      missing = runtime_constant_paths.reject { documented_constant?(it) }

      assert_empty(missing, "Runtime constants missing from YARD:\n#{missing.join("\n")}")
    end

    def test_public_inventory_handles_method_shapes
      paths = intended_methods.map(&:path)
      Graphics::Element.root { marker }
      runtime = runtime_methods

      assert_operator(paths.size, :>, 500)
      %w[
        Sumi::Function::Locate.call
        Sumi::Function::Locate#call
        Sumi::Function::Locate#exclude
        Sumi::Function::File#existing_map!
        Sumi::Geometry::Element::Lined#length
        Sumi::Graphics::Margin#to_a
      ]
        .each { assert_includes(paths, it) }

      %w[
        Sumi::Function.changed?
        Sumi::Geometry::Triangle.from_points
        Sumi::Geometry::Triangle#A
        Sumi::Graphics::Document::Minimal#Render
        Sumi::Graphics::Element#marker
        Sumi::Graphics::Paper.members
      ]
        .each { assert_includes(runtime, it) }
    end

    private

    def assert_yard_object(path)
      assert(yard(path), "Missing YARD object: #{path}")
    end

    def alias_target(object)
      name = object.namespace.aliases.fetch(object)
      separator = object.scope == :class ? "." : "#"
      yard("#{object.namespace.path}#{separator}#{name}")
    end

    def contract_errors(object)
      contract_sources(object).each_with_index.flat_map do |source, index|
        label = object.tags(:overload).empty? ? object.path : "#{object.path} overload #{index + 1}"
        source_errors(object, source, label)
      end
    end

    def contract_sources(object)
      overloads = object.tags(:overload)
      return overloads unless overloads.empty?
      return [object] unless object.is_alias?

      target = alias_target(object)
      target ? contract_sources(target) : [object]
    end

    def contract_tags(source) = source.tags.select { CONTRACT_TAGS.include?(it.tag_name) }

    def constant_visibility_error(object)
      expected = effective_private?(object) ? :private : :public
      actual = public_constant_path?(object.path) ? :public : :private
      "#{object.path}: documented #{expected}, runtime #{actual}" unless expected == actual
    end

    def documented_runtime_method?(path)
      entry = runtime_entries.fetch(path)
      public_yard_method?(yard(path)) || generated_runtime_method?(path, entry)
    end

    def data_class?(owner) = owner.is_a?(::Class) && owner < ::Data

    def data_protocol_method?(entry)
      return false unless data_class?(entry[:target])

      methods = if entry[:scope] == :class
        DATA_CLASS_SURFACES.fetch(entry[:target].name)
      else
        DATA_INSTANCE_METHODS
      end

      methods.include?(entry[:name])
    end

    def defining_yard_method?(entry)
      defining_method_paths(entry).any? { public_yard_method?(yard(it)) }
    end

    def defining_method_paths(entry)
      owner = entry[:method].owner
      paths = owner_method_paths(owner, entry[:name])
      separator = entry[:scope] == :class ? "." : "#"
      paths.concat(
        entry[:target].ancestors.filter_map do |ancestor|
          "#{ancestor.name}#{separator}#{entry[:name]}" if ancestor.name
        end
      )
    end

    def generated_runtime_method?(path, entry)
      paper_profile?(path) ||
        data_protocol_method?(entry) ||
        ruby_protocol_method?(entry) ||
        defining_yard_method?(entry) ||
        dynamic_element_method?(entry)
    end

    def owner_method_paths(owner, name)
      return ["#{owner.name}##{name}", "#{owner.name}.#{name}"] if owner.name

      target = runtime_modules.find { it.singleton_class.equal?(owner) }
      target ? ["#{target.name}.#{name}"] : []
    end

    def public_yard_method?(object)
      object && object.visibility == :public && !effective_private?(object)
    end

    def ruby_protocol_method?(entry)
      entry[:scope] == :instance && entry[:name] == :message && entry[:target] <= ::Exception
    end

    def dynamic_element_method?(entry)
      return false unless entry[:scope] == :instance
      return false unless entry[:target].is_a?(::Class) && entry[:target] <= Graphics::Element

      Graphics::Element.send(:element_method?, entry[:name])
    end

    def documented_constant?(path)
      yard(path) || CONSTANT_ALIAS_PREFIXES.any? { path.start_with?(it) }
    end

    def effective_private?(object)
      current = object
      while current && current != YARD::Registry.root
        return true if current.tag(:api)&.text == "private"

        current = current.namespace
      end

      false
    end

    def example_tags(object) = object.tags(:example) + object.tags(:overload).flat_map { it.tags(:example) }

    def expected_params(source)
      source
        .parameters
        .reject { |name, _default| name.to_s.start_with?("&") }
        .map { |name, _default| name.to_s.sub(/\A\*+/, "").delete_suffix(":") }
        .reject { it.empty? || it == "..." }
    end

    def guide_link_error(object, link)
      return unless link.start_with?(GUIDE_URL)

      path, anchor = link.delete_prefix(GUIDE_URL).split("#", 2)
      slug = path.delete_suffix("/")
      file = ::File.join(GUIDE_ROOT, slug.empty? ? "_index.md" : "#{slug}.md")
      return "#{object}: missing #{file}" unless ::File.file?(file)
      return unless anchor && !::File.read(file).include?("{##{anchor}}")

      "#{object}: missing ##{anchor} in #{file}"
    end

    def feature_loaded?(file)
      path = ::File.expand_path(file, ROOT)
      $LOADED_FEATURES.any? { ::File.expand_path(it) == path }
    end

    def intended_methods
      registry
        .all(:method)
        .select { it.visibility == :public && !effective_private?(it) }
        .sort_by(&:path)
    end

    def paper_profile?(path)
      prefix = "Sumi::Graphics::Paper."
      return false unless path.start_with?(prefix)

      name = path.delete_prefix(prefix).to_sym
      Graphics::Paper.exist?(name) && Graphics::Paper.public_send(name).is_a?(Graphics::Paper)
    end

    def precise_return?(tag)
      types = tag.types || []
      return false if types.empty?
      return true unless types.intersect?(GENERIC_RETURNS)

      !tag.text.to_s.strip.empty?
    end

    def public_objects
      registry
        .all
        .reject { effective_private?(it) }
        .reject { it.type == :method && it.visibility != :public }
    end

    def public_constant_path?(path)
      path.split("::").reject(&:empty?).inject(::Object) do |owner, name|
        return false unless owner.is_a?(::Module) && owner.constants(false).include?(name.to_sym)

        owner.const_get(name, false)
      end

      true
    rescue NameError
      false
    end

    def runtime_constant(path)
      path.split("::").reject(&:empty?).inject(::Object) { |owner, name| owner.const_get(name, false) }
    end

    def runtime_method?(object)
      return true unless feature_loaded?(object.file)
      return top_level_method?(object) if object.namespace == YARD::Registry.root

      owner = runtime_constant(object.namespace.path)
      return owner.respond_to?(object.name) if object.scope == :class
      return owner.private_method_defined?(:initialize) if object.name == :initialize

      owner.public_method_defined?(object.name)
    rescue NameError
      false
    end

    def runtime_public?(object)
      owner = runtime_constant(object.namespace.path)
      object.scope == :class ? owner.respond_to?(object.name) : owner.public_method_defined?(object.name)
    rescue NameError
      false
    end

    def runtime_visibility(object)
      owner = runtime_constant(object.namespace.path)
      owner = owner.singleton_class if object.scope == :class

      %i[public protected private].find { owner.public_send("#{it}_method_defined?", object.name) }
    rescue NameError
      nil
    end

    def semantic_value(object, facet)
      case facet
      when :options
        object.tags(:option).to_h { [it.pair.name.delete_prefix(":"), it.pair.types || []] }
      when :raises
        semantic_raises(object)
      when :sees
        object.tags(:see).map(&:name)
      end
    end

    def semantic_raises(object)
      contract_sources(object).flat_map { |source| source.tags(:raise).flat_map { it.types || [] } }
    end

    def visibility_error(object)
      return unless visibility_checked?(object)

      actual = runtime_visibility(object)
      return unless actual && actual != object.visibility

      "#{object.path}: documented #{object.visibility}, runtime #{actual}"
    end

    def visibility_checked?(object)
      object.name != :initialize &&
        object.namespace != YARD::Registry.root &&
        !effective_private?(object) &&
        feature_loaded?(object.file)
    end

    def runtime_constant_paths
      queue = [[::Sumi, "Sumi"]]
      paths = []

      until queue.empty?
        owner, prefix = queue.shift
        owner.constants(false).sort.each do |name|
          location = owner.const_source_location(name, false)&.first
          next unless location && LIB_FILES.include?(::File.expand_path(location))

          path = "#{prefix}::#{name}"
          value = owner.const_get(name, false)

          paths << path
          queue << [value, path] if value.is_a?(::Module)
        end
      end

      paths.uniq.sort
    end

    def runtime_entries
      @runtime_entries ||= runtime_modules.each_with_object({}) do |owner, entries|
        owner.public_instance_methods.each do |name|
          method = owner.instance_method(name)
          next unless project_runtime_method?(owner, method, name, :instance)

          entries["#{owner.name}##{name}"] = {target: owner, method:, name:, scope: :instance}
        end

        owner.public_methods.each do |name|
          method = owner.method(name)
          next unless project_runtime_method?(owner, method, name, :class)

          entries["#{owner.name}.#{name}"] = {target: owner, method:, name:, scope: :class}
        end
      end
    end

    def runtime_methods = runtime_entries.keys.sort

    def runtime_modules
      @runtime_modules ||= runtime_constant_paths
        .filter_map { runtime_constant_or_nil(it) }
        .select { it.is_a?(::Module) && it.name&.start_with?("Sumi") }
        .prepend(::Sumi)
        .uniq
    end

    def project_runtime_method?(target, method, name, scope)
      file = method.source_location&.first
      return LIB_FILES.include?(::File.expand_path(file)) if file
      return false unless data_class?(target)

      methods = scope == :class ? DATA_CLASS_METHODS : DATA_INSTANCE_METHODS
      methods.include?(name)
    end

    def runtime_constant_or_nil(path)
      runtime_constant(path)
    rescue NameError
      nil
    end

    def source_errors(object, source, label)
      tags = contract_tags(source)
      errors = parameter_errors(source, tags, label)
      returns = tags.select { it.tag_name == "return" }
      errors << "#{label}: missing precise @return" if returns.empty? || returns.any? { !precise_return?(it) }
      errors.concat(raise_errors(tags, label))
      errors.concat(yield_errors(object, source, tags, label))
      errors
    end

    def parameter_errors(source, tags, label)
      expected = expected_params(source).sort
      actual = tags.select { it.tag_name == "param" }.map(&:name).compact.sort
      errors = []
      errors << "#{label}: @param #{actual.inspect}, expected #{expected.inspect}" unless actual == expected
      tags.select { it.tag_name == "param" }.each do |tag|
        errors << "#{label}: incomplete @param #{tag.name}" if (tag.types || []).empty? || tag.text.to_s.strip.empty?
      end

      errors
    end

    def raise_errors(tags, label)
      raises = tags.select { it.tag_name == "raise" }
      raises.filter_map do |tag|
        next if tag.types&.one? && !tag.text.to_s.strip.empty?

        "#{label}: each @raise needs one exception type and a condition"
      end
    end

    def top_level_method?(object)
      ::Object.public_method_defined?(object.name) || ::Object.private_method_defined?(object.name)
    end

    def yield_errors(object, source, tags, label)
      return [] unless yields?(object, source)

      names = tags.map(&:tag_name)
      errors = []
      errors << "#{label}: missing @yield" unless names.include?("yield")
      yieldreturns = tags.select { it.tag_name == "yieldreturn" }
      errors << "#{label}: missing precise @yieldreturn" unless precise_yieldreturn?(yieldreturns)

      errors
    end

    def yields?(object, source)
      sources = [source, object]
      sources.any? { it.parameters.any? { |name, _default| name.to_s.start_with?("&") } } ||
        (object.is_explicit? && object.source&.match?(/\byield(?:\s|\()/))
    end

    def precise_yieldreturn?(tags) = !tags.empty? && tags.all? { (it.types || []).any? }

    def yard(path)
      registry
      YARD::Registry.at(path)
    end

    def registry
      self.class.send(:registry)
    end

  end
end
