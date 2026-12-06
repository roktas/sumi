# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

require_relative "../test_helper"

module RuboCop
  module Sumi
    class PluginTest < Minitest::Test
      def test_plugin_describes_rules
        plugin = Plugin.new({})
        context = LintRoller::Context.new(engine: :rubocop, engine_version: RuboCop::Version.version)
        other = LintRoller::Context.new(engine: :standard, engine_version: "1.0.0")

        assert_equal("sumi-appendix", plugin.about.name)
        assert(plugin.supported?(context))
        refute(plugin.supported?(other))
        assert_path_exists(plugin.rules(context).value)
      end

      def test_plugin_accepts_dsl_style
        status, output, _source = inspect_source(
          <<~SUMI
            opacity = values.fetch(0)
            known = const_defined?(:MARK)
            count = Integer("10")
            items = Array(count)
            (0..10).step(2) { |x| points << x }

            SVG :minimal do
              defs { path id: "mark", d: "M0 0" }
              rect width: 4, height: 4
            end

            SVG(:minimal) { circle r: 4 }.Render
          SUMI
        )

        assert_equal(0, status, output)
        assert_includes(output, "no offenses detected")
      end

      def test_plugin_corrects_receiver_and_safe_navigation_sumi_calls
        status, output, source = inspect_source(
          <<~SUMI,
            canvas = SVG.Canvas(width: 4, height: 4)
            drawing&.PDF("out.pdf")
          SUMI
          autocorrect: true
        )

        assert_equal(0, status, output)
        assert_equal(
          <<~SUMI,
            canvas = SVG.Canvas width: 4, height: 4
            drawing&.PDF "out.pdf"
          SUMI
          source
        )
      end

      def test_plugin_corrects_dsl_style
        status, output, source = inspect_source(
          <<~SUMI,
            SVG(:minimal) {
              rect(width: 4, height: 4, fill: 'red')
            }
          SUMI
          autocorrect: true
        )

        assert_equal(0, status, output)
        assert_equal(
          <<~SUMI,
            SVG :minimal do
              rect width: 4, height: 4, fill: "red"
            end
          SUMI
          source
        )
      end

      def test_plugin_autocorrects_without_style_conflicts
        lib = File.expand_path("../../../lib", __dir__)

        Dir.mktmpdir do |dir|
          file = File.join(dir, "drawing.sumi")
          config = File.join(dir, ".rubocop.yml")
          File.write(config, "AllCops:\n  NewCops: enable\nplugins:\n  - sumi-appendix\n")
          File.write(
            file,
            <<~SUMI
              # frozen_string_literal: true

              SVG(:minimal) {
                rect(width: 4, height: 4, fill: 'red')
              }
            SUMI
          )

          out, err, status = Open3.capture3(
            RbConfig.ruby,
            "-I#{lib}",
            "-rrubocop",
            "-e",
            "exit(RuboCop::CLI.new.run(ARGV))",
            "--",
            "drawing.sumi",
            "--config",
            ".rubocop.yml",
            "--autocorrect-all",
            "--format",
            "simple",
            "--cache",
            "false",
            chdir: dir
          )
          output = "#{out}#{err}"

          assert_predicate(status, :success?, output)
          refute_includes(output, "Infinite loop detected")
          assert_equal(
            <<~SUMI,
              # frozen_string_literal: true

              SVG :minimal do
                rect width: 4, height: 4, fill: "red"
              end
            SUMI
            File.read(file)
          )
        end
      end

      private

      def inspect_source(source, autocorrect: false)
        Dir.mktmpdir do |dir|
          file = File.join(dir, "drawing.sumi")
          config = File.join(dir, ".rubocop.yml")
          File.write(file, source)
          File.write(config, "AllCops:\n  NewCops: enable\nplugins:\n  - sumi-appendix\n")

          args = [file, "--config", config, "--only", "Sumi", "--format", "simple", "--cache", "false"]
          args << "--autocorrect-all" if autocorrect
          status = nil
          output, error = capture_io { status = RuboCop::CLI.new.run(args) }

          [status, "#{output}#{error}", File.read(file)]
        end
      end
    end
  end
end
