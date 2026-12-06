# frozen_string_literal: true

require_relative "../test_helper"

require "fileutils"
require "open3"
require "rbconfig"
require "sumi/binaries/sumi"
require "tmpdir"
require "timeout"

module Sumi
  module Binaries
    class SumiTest < Minitest::Test
      Result = Data.define(:error) do
        def error? = !error.nil?
      end

      GemSpec = Data.define(:full_gem_path, :metadata)

      def test_call_uses_main_mode
        calls = []

        ::Sumi.stub(
          :execute_file,
          proc { |file, require:, main:, as: nil|
            assert_nil(as)
            calls << [file, require, main]
            Result.new(nil)
          }
        ) do
          _out, _err = capture_io { Sumi.(["script.sumi"]) }
        end

        assert_equal([["script.sumi", nil, true]], calls)
      end

      def test_call_forwards_required_library
        calls = []

        ::Sumi.stub(
          :execute_file,
          proc { |file, require:, main:, as: nil|
            assert_nil(as)
            calls << [file, require, main]
            Result.new(nil)
          }
        ) do
          argv = %w[-r json script.sumi]
          snapshot = argv.dup
          _out, _err = capture_io { Sumi.(argv) }
          assert_equal(snapshot, argv)
          _out, _err = capture_io { Sumi.(%w[-r json -r pathname script.sumi]) }
        end

        assert_equal([["script.sumi", "json", true], ["script.sumi", %w[json pathname], true]], calls)
      end

      def test_call_reports_executor_error
        error = Data.define(:message, :load_backtrace).new("broken", ["first.sumi:1", "second.sumi:2"])

        ::Sumi.stub(:execute_file, Result.new(error)) do
          out, err = capture_io do
            exit = assert_raises(SystemExit) { Sumi.(["script.sumi"]) }

            assert_equal(1, exit.status)
          end

          assert_empty(out)
          assert_equal("broken\n\n  first.sumi:1\n  second.sumi:2\n", err)
        end
      end

      def test_executable_reports_load_stack_for_script_error
        fixture = "test/fixtures/executor/test_load_nested.sumi"

        out, err, status = run_sumi(fixture)

        assert_equal(1, status.exitstatus)
        assert_empty(out)
        assert_equal(
          <<~ERR,
            undefined method 'de' for module Sumi::Main

              test/fixtures/executor/test_load_nested_2.sumi:3:in 'Sumi::Executor::Scope#evaluate'
              test/fixtures/executor/test_load_nested_1.sumi:3:in 'Sumi::Executor::Scope#evaluate'
              test/fixtures/executor/test_load_nested.sumi:3:in 'Sumi::Executor::Scope#evaluate'
          ERR
          err
        )
      end

      def test_help_lists_options
        out, _err = capture_io { Sumi.(["--help"]) }

        assert_match(/--as NAME/, out)
        assert_match(/--skill/, out)
      end

      def test_call_skill_reports_the_matching_appendix_skill
        with_skill do |root, skill|
          spec = GemSpec.new(root, {"sumi_skill_path" => "agents/skills/sumi"})
          requests = []

          ::Gem::Specification.stub(
            :find_by_name,
            proc { |name, requirement|
              requests << [name, requirement]
              spec
            }
          ) do
            [nil, "", "   "].each do |value|
              with_env("SUMI_SKILL", value) do
                out, err = capture_io { Sumi.(["--skill"]) }

                assert_equal("#{skill}\n", out)
                assert_empty(err)
              end
            end
          end

          assert_equal(Array.new(3, ["sumi-appendix", "= #{::Sumi::VERSION}"]), requests)
        end
      end

      def test_call_skill_preserves_a_packager_path
        with_skill do |root, skill|
          stable = ::File.join(root, "stable")
          ::File.symlink(skill, stable)
          spec = GemSpec.new(root, {"sumi_skill_path" => "agents/skills/sumi"})

          ::Gem::Specification.stub(:find_by_name, spec) do
            with_env("SUMI_SKILL", stable) do
              out, err = capture_io { Sumi.(["--skill"]) }

              assert_equal("#{stable}\n", out)
              assert_empty(err)
            end
          end
        end
      end

      def test_call_skill_requires_appendix_before_packager_path
        with_skill do |_root, skill|
          error = ::Gem::MissingSpecError.new("sumi-appendix", "= #{::Sumi::VERSION}")

          ::Gem::Specification.stub(:find_by_name, proc { raise error }) do
            with_env("SUMI_SKILL", skill) do
              out, err = capture_io do
                exit = assert_raises(SystemExit) { Sumi.(["--skill"]) }

                assert_equal(1, exit.status)
              end

              assert_empty(out)
              assert_equal("sumi-appendix #{::Sumi::VERSION} is not installed.\n", err)
              refute_match(/Usage:/, err)
            end
          end
        end
      end

      def test_call_skill_rejects_an_incomplete_appendix
        Dir.mktmpdir do |root|
          spec = GemSpec.new(root, {"sumi_skill_path" => "agents/skills/sumi"})

          ::Gem::Specification.stub(:find_by_name, spec) do
            with_env("SUMI_SKILL", nil) do
              out, err = capture_io do
                exit = assert_raises(SystemExit) { Sumi.(["--skill"]) }

                assert_equal(1, exit.status)
              end

              assert_empty(out)
              assert_match(/Sumi skill is unavailable/, err)
              refute_match(/Usage:/, err)
            end
          end
        end
      end

      def test_executable_reports_missing_file
        Dir.mktmpdir do |dir|
          out, err, status = run_sumi(::File.join(dir, "missing.sumi"))

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(/No such file or directory/, err)
          refute_raw_error(err)
        end
      end

      def test_executable_vomits_missing_file
        Dir.mktmpdir do |dir|
          out, err, status = run_sumi("-x", ::File.join(dir, "missing.sumi"))

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_raw_error(err)
          assert_match(/No such file or directory/, err)
        end
      end

      def test_executable_as_preserves_missing_file_error_policy
        Dir.mktmpdir do |dir|
          file = ::File.join(dir, "missing.sumi")
          out, err, status = run_sumi("--as", "badge", file)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(/No such file or directory/, err)
          refute_raw_error(err)
        end
      end

      def test_executable_reports_unreadable_file
        with_unreadable_script do |file|
          out, err, status = run_sumi(file)
          skip("filesystem allowed unreadable fixture") if status.success?

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(/Permission denied/, err)
          refute_raw_error(err)
        end
      end

      def test_executable_vomits_unreadable_file
        with_unreadable_script do |file|
          out, err, status = run_sumi(file, env: {"SUMI_VOMIT" => "t"})
          skip("filesystem allowed unreadable fixture") if status.success?

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_raw_error(err)
          assert_match(/Permission denied/, err)
        end
      end

      def test_executable_reports_missing_require
        with_script("1\n") do |file|
          out, err, status = run_sumi("-r", "sumi_missing_test_library", file)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(/sumi_missing_test_library/, err)
          refute_raw_error(err)
        end
      end

      def test_executable_accepts_empty_script
        with_script("") do |file|
          out, err, status = run_sumi(file)

          assert_equal(0, status.exitstatus)
          assert_empty(out)
          assert_empty(err)
        end
      end

      def test_executable_exposes_toolkit_to_helper_classes
        source = <<~SUMI
          class Drawing
            def grid(canvas) = Grid(canvas, unit: 10, multiple: 1)
          end

          canvas = SVG.Canvas width: 100, height: 100
          abort unless Drawing.new.grid(canvas).width == 100
        SUMI

        with_script(source) do |file|
          [[[file], ""], [[], source]].each do |args, stdin_data|
            out, err, status = run_sumi(*args, stdin_data:)

            assert_predicate(status, :success?)
            assert_empty(out)
            assert_empty(err)
          end
        end
      end

      def test_executable_reads_stdin_when_file_is_omitted_or_dash
        source = <<~SUMI
          SVG :minimal do
            circle r: 4
          end.Out
        SUMI

        [[], ["-"]].each do |args|
          out, err, status = run_sumi(*args, stdin_data: source)

          assert_predicate(status, :success?)
          assert_match(%r{<circle r="4"/>}, out)
          assert_empty(err)
        end
      end

      def test_executable_uses_stdin_name_for_implicit_save
        source = "SVG(:minimal) { circle r: 4 }.Save\n"

        Dir.mktmpdir do |dir|
          out, err, status = run_sumi(chdir: dir, stdin_data: source)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_empty(err)
          assert_path_exists(::File.join(dir, "output.svg"))
        end
      end

      def test_executable_as_sets_stdin_implicit_output_name
        source = "SVG(:minimal) { circle r: 4 }.Save\n"

        Dir.mktmpdir do |dir|
          out, err, status = run_sumi("--as", "badge", chdir: dir, stdin_data: source)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_empty(err)
          assert_path_exists(::File.join(dir, "badge.svg"))
          refute_path_exists(::File.join(dir, "output.svg"))
        end
      end

      def test_executable_as_renames_file_in_its_source_directory
        source = "SVG(:minimal) { circle r: 4 }.Save\n"

        Dir.mktmpdir do |dir|
          input = ::File.join(dir, "drawing.sumi")
          ::File.write(input, source)

          out, err, status = run_sumi("--as", "badge", input)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_empty(err)
          assert_path_exists(::File.join(dir, "badge.svg"))
          refute_path_exists(::File.join(dir, "drawing.svg"))
        end
      end

      def test_executable_as_preserves_load_identity
        Dir.mktmpdir do |dir|
          input = ::File.join(dir, "drawing.sumi")
          shared = ::File.join(dir, "shared.sumi")
          ::File.write(input, "Load 'shared'\n")
          ::File.write(shared, "warn 'loaded'\n")

          out, err, status = run_sumi("--as", "shared", input)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_equal("loaded\n", err)
        end
      end

      def test_executable_as_does_not_override_explicit_save_default
        source = "SVG(:minimal) { circle r: 4 }.Save default: \"chosen.svg\"\n"

        Dir.mktmpdir do |dir|
          out, err, status = run_sumi("--as", "badge", chdir: dir, stdin_data: source)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_empty(err)
          assert_path_exists(::File.join(dir, "chosen.svg"))
          refute_path_exists(::File.join(dir, "badge.svg"))
        end
      end

      def test_executable_accepts_dash_prefixed_file_after_separator
        Dir.mktmpdir do |dir|
          File.write(File.join(dir, "-drawing.sumi"), "")

          out, err, status = run_sumi("--", "-drawing.sumi", chdir: dir)

          assert_predicate(status, :success?)
          assert_empty(out)
          assert_empty(err)
        end
      end

      def test_executable_rejects_invalid_argv_grammar
        [
          [["-r"], /Option requires a library: -r/],
          [["-r", ""], /Option requires a library: -r/],
          [["--require"], /Option requires a library: --require/],
          [["--require", ""], /Option requires a library: --require/],
          [["--as"], /Option requires a name: --as/],
          [["--as", "build/badge"], /Option requires a name, not a path: --as/],
          [["--as", "."], /Option requires a name, not a path: --as/],
          [["--as", ".."], /Option requires a name, not a path: --as/],
          [%w[first.sumi second.sumi], /Unexpected argument: second\.sumi/]
        ].each do |args, message|
          out, err, status = run_sumi(*args)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(message, err)
          assert_match(/Usage: sumi \[options\.\.\.\] \[--\] \[Sumi file\|-\]/, err)
        end
      end

      def test_executable_reports_missing_require_for_empty_script
        with_script("") do |file|
          out, err, status = run_sumi("-r", "sumi_missing_test_library", file)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_match(/sumi_missing_test_library/, err)
          refute_raw_error(err)
        end
      end

      def test_executable_vomits_missing_require
        with_script("1\n") do |file|
          out, err, status = run_sumi("-x", "-r", "sumi_missing_test_library", file)

          assert_equal(1, status.exitstatus)
          assert_empty(out)
          assert_raw_error(err)
          assert_match(/sumi_missing_test_library/, err)
        end
      end

      def test_executable_preserves_exit_status_policy
        with_script("exit(7)\n") do |file|
          _out, _err, normal = run_sumi(file)
          _out, _err, exception = run_sumi("-x", file)

          assert_equal(1, normal.exitstatus)
          assert_equal(1, exception.exitstatus)
        end
      end

      def test_executable_reports_actual_sigint
        with_script("STDOUT.sync = true; puts \"ready\"; STDIN.read") do |file|
          bin = ::File.expand_path("../../bin/sumi", __dir__)
          Open3.popen3({"SUMI_VOMIT" => nil}, RbConfig.ruby, bin, file) do |input, output, error, process|
            Timeout.timeout(10) do
              assert_equal("ready\n", output.gets)
              Process.kill("INT", process.pid)
              assert_equal(1, process.value.exitstatus)
              assert_match(/\AInterrupt\n/, error.read)
            end

            input.close
          ensure
            if process.alive?
              Process.kill("KILL", process.pid)
              process.join
            end
          end
        end
      end

      private

      def assert_raw_error(err)
        assert_match(/Sumi::Executor::Error/, err)
        assert_match(%r{toplevel/lib|bin/sumi}, err)
      end

      def refute_raw_error(err)
        refute_match(/Sumi::Executor::Error/, err)
        refute_match(%r{toplevel/lib|bin/sumi|Traceback}, err)
      end

      def run_sumi(*args, env: {}, chdir: nil, stdin_data: "")
        lib = ::File.expand_path("../../lib", __dir__)
        bin = ::File.expand_path("../../bin/sumi", __dir__)
        rubylib = [lib, ENV.fetch("RUBYLIB", nil)].compact.join(::File::PATH_SEPARATOR)
        options = chdir ? {chdir:} : {}

        ::Open3.capture3(
          {"RUBYLIB" => rubylib, "SUMI_VOMIT" => nil}.merge(env),
          ::RbConfig.ruby,
          bin,
          *args,
          stdin_data:,
          **options
        )
      end

      def with_env(name, value)
        present = ENV.key?(name)
        previous = ENV.fetch(name, nil)
        value.nil? ? ENV.delete(name) : ENV[name] = value
        yield
      ensure
        present ? ENV[name] = previous : ENV.delete(name)
      end

      def with_skill
        Dir.mktmpdir do |root|
          skill = ::File.join(root, "agents/skills/sumi")
          ::FileUtils.mkdir_p(skill)
          ::File.write(::File.join(skill, "SKILL.md"), "# Sumi\n")
          yield(root, skill)
        end
      end

      def with_script(source)
        Dir.mktmpdir do |dir|
          file = ::File.join(dir, "script.sumi")
          ::File.write(file, source)
          yield(file)
        end
      end

      def with_unreadable_script
        with_script("1\n") do |file|
          old = ::File.stat(file).mode
          ::File.chmod(0, file)
          yield(file)
        ensure
          ::File.chmod(old, file) if old
        end
      end
    end
  end
end
