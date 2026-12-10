# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

require_relative "../test_helper"

require "sumi/binaries/imus"

module Sumi
  module Binaries
    class ImusTest < Minitest::Test
      def test_call_accepts_exception_option
        Dir.mktmpdir do |dir|
          file = ::File.join(dir, "drawing.svg")
          ::File.write(file, "<svg id=\"root\"/>")

          out, err = capture_io { Imus.(["-x", file]) }

          assert_equal("SVG id: \"root\"\n", out)
          assert_empty(err)
        end
      end

      def test_call_aborts_on_derender_error
        out, err = capture_io do
          assert_raises(SystemExit) { Imus.(["missing.svg"]) }
        end

        assert_empty(out)
        assert_match(/\bFile not found\b/, err)
      end

      def test_call_exception_option_raises_derender_error
        assert_raises(Sumi::ArgumentError) { Imus.(["-x", "missing.svg"]) }
      end

      def test_executable_accepts_dash_prefixed_file_after_separator
        Dir.mktmpdir do |dir|
          File.write(File.join(dir, "-drawing.svg"), "<svg id=\"root\"/>")

          out, err, status = run_imus("--", "-drawing.svg", chdir: dir)

          assert_predicate(status, :success?)
          assert_equal("SVG id: \"root\"\n", out)
          assert_empty(err)
        end
      end

      def test_executable_reads_stdin_when_file_is_omitted_or_dash
        [[], ["-"]].each do |args|
          out, err, status = run_imus(*args, stdin_data: "<svg id=\"root\"/>")

          assert_predicate(status, :success?)
          assert_equal("SVG id: \"root\"\n", out)
          assert_empty(err)
        end
      end

      def test_executable_omits_repeated_attributes
        Dir.mktmpdir do |dir|
          file = ::File.join(dir, "drawing.svg")
          ::File.write(file, "<svg id=\"root\" style=\"fill: red\" width=\"10\"/>")

          out, err, status = run_imus("--omit", "id", "--omit", "style", file)

          assert_predicate(status, :success?)
          assert_equal("SVG width: 10\n", out)
          assert_empty(err)
        end
      end

      def test_executable_rejects_invalid_argv_grammar
        [
          [["--unknown"], /Not a valid option: --unknown/],
          [%w[-r library], /--require needs --normalize/],
          [%w[--require library], /--require needs --normalize/],
          [["-r", ""], /Option requires a library: -r/],
          [["--require", ""], /Option requires a library: --require/],
          [["--omit"], /No attribute given for --omit/],
          [["--omit", ""], /No attribute given for --omit/],
          [%w[first.svg second.svg], /Unexpected argument: second\.svg/]
        ].each do |args, message|
          out, err, status = run_imus(*args)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(message, err)
          assert_match(/Usage: imus \[options\.\.\.\] \[--\] \[SVG file\|-\]/, err)
        end
      end

      def test_executable_reports_derender_version
        argv = %w[--version]
        snapshot = argv.dup
        _out, _err = capture_io { Sumi.const_get(:Binaries, false)::Imus.(argv) }
        assert_equal(snapshot, argv)

        out, err, status = run_imus("--version")

        assert_predicate(status, :success?)
        assert_equal("#{Sumi::Derender::VERSION}\n", out)
        assert_empty(err)
      end

      def test_binary_loads_without_toplevel
        lib = ::File.expand_path("../../lib", __dir__)
        script = <<~RUBY
          $LOAD_PATH.reject! { it.include?("/toplevel/") }
          require "sumi/binaries/imus"
          Sumi.const_get(:Binaries, false)::Imus.(["--version"])
        RUBY
        out, err, status = ::Open3.capture3(::RbConfig.ruby, "-I#{lib}", "-e", script)

        assert_predicate(status, :success?, err)
        assert_equal("#{Sumi::Derender::VERSION}\n", out)
        assert_empty(err)
      end

      def test_executable_handles_cdata_only_root_svg
        out, err, status = run_imus("-", stdin_data: "<svg><![CDATA[hello]]></svg>")

        assert_predicate(status, :success?, err)
        assert_empty(err)
        assert_equal(
          "SVG do\n  _ Sumi::Graphics::Content.verbatim(\"<![CDATA[hello]]>\")\nend\n",
          out
        )
      end

      def test_die_reports_cause_class_when_error_message_is_empty
        imus = Sumi.const_get(:Binaries, false)::Imus
        cause = RuntimeError.new("")
        wrapper = begin
          raise cause
        rescue RuntimeError
          begin
            raise StandardError, ""
          rescue StandardError => e
            e
          end
        end

        _out, err = capture_io do
          assert_raises(SystemExit) { imus.send(:die, wrapper) }
        end

        assert_includes(err, "RuntimeError")
      end

      def test_normalize_raises_missing_component_error_without_sumie
        lib = ::File.expand_path("../../lib", __dir__)
        script = <<~RUBY
          $LOAD_PATH.reject! { it.include?("/toplevel/") }
          require "sumi/binaries/imus"
          begin
            Sumi.const_get(:Binaries, false)::Imus.(["-x", "--normalize"])
          rescue Sumi::MissingComponentError => e
            puts e.component
            puts e.message
          end
        RUBY
        out, err, status = ::Open3.capture3(::RbConfig.ruby, "-I#{lib}", "-e", script)

        assert_predicate(status, :success?, err)
        assert_empty(err)
        assert_equal("sumie\n\"sumie\" required\n", out)
      end

      private

      def run_imus(*args, chdir: nil, stdin_data: "")
        lib = ::File.expand_path("../../lib", __dir__)
        bin = ::File.expand_path("../../bin/imus", __dir__)
        rubylib = [lib, ENV.fetch("RUBYLIB", nil)].compact.join(::File::PATH_SEPARATOR)
        options = chdir ? {chdir:} : {}

        ::Open3.capture3(
          {"RUBYLIB" => rubylib},
          ::RbConfig.ruby,
          bin,
          *args,
          stdin_data:,
          **options
        )
      end
    end
  end
end
