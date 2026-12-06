# frozen_string_literal: true

require "open3"
require "rbconfig"

require_relative "../test_helper"

module Sumi
  module Showcase
    class StandaloneTest < Minitest::Test
      def test_dark_support_entrypoint_loads_standalone
        script = <<~RUBY
          require "sumi/showcase/dark"

          dark = Sumi::Showcase.const_get(:Dark, false)

          begin
            dark.apply("fill: 'black'", {"yellow" => "purple"})
          rescue => error
            puts "\#{error.class}:\#{error.message}"
          end
        RUBY

        out, err, status = Open3.capture3(RbConfig.ruby, *load_path, "-e", script)

        assert_predicate(status, :success?, err)
        assert_empty(err)
        assert_equal("Sumi::ArgumentError:Unapplied dark mapping(s): yellow\n", out)
      end

      def test_showcase_support_is_explicit_and_standalone
        script = <<~RUBY
          require "sumi/showcase"

          puts "entrypoint:\#{Sumi::Showcase.const_defined?(:Dark, false)}:\#{Sumi::Showcase.const_defined?(:Test, false)}"

          require "sumi/showcase/dark"
          require "sumi/showcase/minitest"

          dark = Sumi::Showcase.const_get(:Dark, false)
          test = Sumi::Showcase.const_get(:Test, false)

          puts dark.apply("fill: 'black'", {"black" => "white"})

          begin
            dark.apply("fill: 'black'", {"yellow" => "purple"})
          rescue => error
            puts "dark:\#{error.class}:\#{error.message}"
          end

          begin
            test::Script.new("/no/such/showcase.sumi")
          rescue => error
            puts "script:\#{error.class}:\#{error.message}"
          end
        RUBY

        out, err, status = Open3.capture3(RbConfig.ruby, *load_path, "-e", script)

        assert_predicate(status, :success?, err)
        assert_empty(err)
        assert_includes(out, "entrypoint:false:false")
        assert_includes(out, "fill: 'white'")
        assert_includes(out, "dark:Sumi::ArgumentError:Unapplied dark mapping(s): yellow")
        assert_includes(out, "script:Sumi::ArgumentError:No such file: /no/such/showcase.sumi")
      end

      private

      def load_path
        components = %w[function standard geometry graphics derender sundries toplevel showcase]
        components.flat_map { ["-I", File.expand_path("../../../#{it}/lib", __dir__)] }
      end
    end
  end
end
