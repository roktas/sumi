# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

require_relative "test_helper"

module Sumi
  class ExecutorTest < Minitest::Test
    FIXTURES_DIR = ::File.expand_path("#{__dir__}/fixtures/executor")

    def test_required_library_failures_return_results
      {"raise 'library failed'" => ::RuntimeError, "def broken(" => ::SyntaxError, "exit 7" => ::SystemExit}.each do |
          code,
          kind
        |
        Dir.mktmpdir do |dir|
          library = File.join(dir, "broken.rb")
          File.write(library, code)
          result = Sumi.execute("42", file: "drawing.sumi", require: library)

          assert_instance_of(Executor::Error, result.error)
          assert_instance_of(kind, result.error.cause)
          assert_equal(["drawing.sumi"], result.stack)
          assert_includes(result.error.cause.backtrace.join("\n"), library) unless kind == ::SyntaxError
          assert_equal(42, Sumi.execute("42").value)
        end
      end
    end

    def test_executor_preserves_shell_signal_ownership
      script = <<~RUBY
        require "sumi"
        require "timeout"
        require "rbconfig"
        Timeout.timeout(10) do
          [:shell, :executor].each do |first|
            baseline = proc { }
            Signal.trap("INT", baseline)
            ready = Queue.new
            shell_go = Queue.new
            executor_go = Queue.new
            shell = Thread.new do
              Sumi::F.sh(RbConfig.ruby, "-e", "STDIN.read") { ready << :shell; shell_go.pop }
            end
            raise unless ready.pop == :shell
            executor = Thread.new do
              Thread.current[:ready] = ready
              Thread.current[:release] = executor_go
              Sumi.execute("Thread.current[:ready] << :executor; Thread.current[:release].pop")
            end
            raise unless ready.pop == :executor
            if first == :shell
              shell_go << true
              raise unless shell.value.ok?
              executor_go << true
              raise executor.value.error if executor.value.error?
            else
              executor_go << true
              raise executor.value.error if executor.value.error?
              shell_go << true
              raise unless shell.value.ok?
            end
            raise "handler changed" unless Signal.trap("INT", "DEFAULT").equal?(baseline)
          end
          result = Sumi.execute('Process.kill("INT", Process.pid); Thread.pass; 42')
          raise "Interrupt not captured" unless result.error&.cause.is_a?(Interrupt)
        end
      RUBY
      output, error, status = Open3.capture3(RbConfig.ruby, "-e", script)

      assert(status.success?, "stdout:\n#{output}\nstderr:\n#{error}")
    end

    def test_executor_entrypoint_loads_standalone
      root = ::File.expand_path("../..", __dir__)
      load_paths = %w[function toplevel].map { ::File.join(root, it, "lib") }
      command = <<~RUBY
        require "sumi/executor"
        result = Sumi::Executor.__send__(:execute, "1 + 1")
        abort unless result.value == 2
      RUBY
      args = [::RbConfig.ruby, "--disable-gems", *load_paths.flat_map { ["-I", it] }, "-e", command]

      output, error, status = ::Open3.capture3(*args)

      assert(status.success?, "stdout:\n#{output}\nstderr:\n#{error}")
    end

    def test_load_raises_panic_error
      fixture = "#{FIXTURES_DIR}/test_load_shutdown.sumi"

      assert_raises(PanicError) { Executor.__send__(:load, fixture) }
    end

    def test_executor_keeps_low_level_runners_private
      %i[execute execute_file].each do |method|
        refute_respond_to(Executor, method)
        assert(Executor.singleton_class.private_method_defined?(method))
      end

      %i[instance load shutdown].each { refute_respond_to(Executor, it) }
      assert_raises(NameError) { Executor::State }
    end

    def test_execute_file_reports_nested_load_stack
      fixture = "#{FIXTURES_DIR}/test_load_nested.sumi"

      result = Sumi.execute_file(fixture)

      assert(result.error?)
      assert_instance_of(Executor::Error, result.error)
      assert_kind_of(::Sumi::Error, result.error)
      assert_equal(
        [
          "#{FIXTURES_DIR}/test_load_nested.sumi",
          "#{FIXTURES_DIR}/test_load_nested_1.sumi",
          "#{FIXTURES_DIR}/test_load_nested_2.sumi"
        ],
        result.stack
      )
      [
        "#{FIXTURES_DIR}/test_load_nested_2.sumi:3",
        "#{FIXTURES_DIR}/test_load_nested_1.sumi:3",
        "#{FIXTURES_DIR}/test_load_nested.sumi:3"
      ]
        .map { it.delete_prefix("#{Dir.pwd}/") }
        .zip(
          result
            .error
            .load_backtrace
            .map { it.split(":")[0..1].join(":") }
            .each
        ) do |expected, actual|
          assert_equal(expected, actual)
        end
    end

    def test_execute_file_keeps_successful_load_source
      fixture = "#{FIXTURES_DIR}/test_load_after.sumi"

      result = Sumi.execute_file(fixture)

      assert(result.error?)
      assert_equal(
        [
          fixture,
          "#{FIXTURES_DIR}/test_load_value.sumi"
        ],
        result.stack
      )
      assert_equal(
        ["#{FIXTURES_DIR}/test_load_after.sumi:4"].map { it.delete_prefix("#{Dir.pwd}/") },
        result.error.load_backtrace.map { it.split(":")[0..1].join(":") }
      )
    end

    def test_execute_file_deduplicates_recursive_load_stack
      fixture = "#{FIXTURES_DIR}/test_load_recursive_outer.sumi"

      result = Sumi.execute_file(fixture)

      assert(result.error?)
      assert_equal(
        [
          fixture,
          "#{FIXTURES_DIR}/test_load_recursive_inner.sumi"
        ],
        result.stack
      )
      assert_instance_of(Executor::CycleError, result.error.cause)
      assert_match(/Recursive Sumi load/, result.error.message)
      assert_equal(
        [
          "#{FIXTURES_DIR}/test_load_recursive_inner.sumi:3",
          "#{FIXTURES_DIR}/test_load_recursive_outer.sumi:6"
        ].map { it.delete_prefix("#{Dir.pwd}/") },
        result.error.load_backtrace.map { it.split(":")[0..1].join(":") }
      )
    end

    def test_execute_file_reloads_duplicate_load_source
      fixture = "#{FIXTURES_DIR}/test_load_repeated.sumi"

      result = Sumi.execute_file(fixture)

      assert_equal(2, result.value)
      assert_equal(
        [
          fixture,
          "#{FIXTURES_DIR}/test_load_counter.sumi"
        ],
        result.stack
      )
    end

    def test_execute_file_wraps_missing_file
      missing = "#{FIXTURES_DIR}/missing.sumi"

      result = Sumi.execute_file(missing)

      assert(result.error?)
      assert_instance_of(Executor::Error, result.error)
      assert_instance_of(::Errno::ENOENT, result.error.cause)
      assert_equal([missing], result.stack)
    end

    def test_execute_wraps_required_load_error
      result = execute("1", file: "script.sumi", require: "sumi_missing_test_library")

      assert(result.error?)
      assert_instance_of(Executor::Error, result.error)
      assert_instance_of(::LoadError, result.error.cause)
      assert_match(/sumi_missing_test_library/, result.error.message)
      assert_equal(["script.sumi"], result.stack)
    end

    def test_execute_preserves_nested_load_error
      Dir.mktmpdir do |dir|
        library = ::File.join(dir, "outer.rb")
        ::File.write(library, "require 'sumi_missing_nested_dependency'\n")

        result = execute("1", file: "script.sumi", require: library.delete_suffix(".rb"))

        assert(result.error?)
        assert_instance_of(::LoadError, result.error.cause)
        assert_match(/sumi_missing_nested_dependency/, result.error.message)
        refute_match(/outer/, result.error.message)
        assert_equal(["script.sumi"], result.stack)
      end
    end

    def test_execute_file_rejects_direct_load_cycle
      Dir.mktmpdir do |dir|
        file = File.join(dir, "self.sumi")
        File.write(file, "Load 'self'\n")

        result = Sumi.execute_file(file)

        assert_instance_of(Executor::CycleError, result.error.cause)
        assert_match(/Recursive Sumi load/, result.error.message)
        assert_equal([file], result.stack)
      end
    end

    def test_execute_file_rejects_two_file_cycle
      Dir.mktmpdir do |dir|
        first = File.join(dir, "first.sumi")
        second = File.join(dir, "second.sumi")
        File.write(first, "Load 'second'\n")
        File.write(second, "Load 'first'\n")

        result = Sumi.execute_file(first)

        assert_instance_of(Executor::CycleError, result.error.cause)
        assert_equal([first, second], result.stack)
        assert_includes(result.error.message, first)
      end
    end

    def test_execute_file_rejects_symlink_cycles
      Dir.mktmpdir do |dir|
        real = File.join(dir, "real.sumi")
        alias_file = File.join(dir, "alias.sumi")
        File.write(real, "Load 'alias'\n")
        File.symlink(real, alias_file)

        result = Sumi.execute_file(real)

        assert_instance_of(Executor::CycleError, result.error.cause)
        assert_equal([real, alias_file], result.stack)
      end
    end

    def test_execute_file_as_preserves_physical_identity
      Dir.mktmpdir do |dir|
        file = File.join(dir, "self.sumi")
        File.write(
          file,
          <<~SUMI
            raise "reentered" if const_defined?(:ENTERED)
            ENTERED = true
            Load "self"
          SUMI
        )

        result = Sumi.execute_file(file, as: "alias")

        assert_instance_of(Executor::CycleError, result.error.cause)
        refute_match(/reentered/, result.error.message)
      end
    end

    def test_execute_label_does_not_claim_file_identity
      Dir.mktmpdir do |dir|
        file = File.join(dir, "shared.sumi")
        File.write(file, "42\n")

        result = Sumi.execute("Load 'shared'\n", file:)

        assert_predicate(result, :success?)
        assert_equal(["shared"], result.value)
      end
    end

    def test_execute_file_isolates_concurrent_load_scopes
      Dir.mktmpdir do |dir|
        paths = write_concurrent_load_scripts(dir)
        ready = Queue.new
        results = Queue.new
        go = {a: Queue.new, b: Queue.new}

        a = run_concurrent_load(:a, paths[:a][:outer], ready, go[:a], results)
        assert_equal(:a, ready.pop)

        b = run_concurrent_load(:b, paths[:b][:outer], ready, go[:b], results)
        assert_equal(:b, ready.pop)

        go[:a].push(true)
        assert_concurrent_load_result(results.pop, :a, paths[:a])

        go[:b].push(true)
        assert_concurrent_load_result(results.pop, :b, paths[:b])

        [a, b].each(&:join)
      end
    end

    def test_execute_empty_string_preserves_active_scope
      fixture = "#{FIXTURES_DIR}/test_load_shutdown.sumi"
      result = Sumi.execute(
        <<~RUBY
          inner = Sumi::Executor.__send__(:execute, "")
          Load(#{fixture.dump})
          [inner.success?, inner.stack]
        RUBY
      )

      assert_equal([true, []], result.value)
    end

    def test_svg_load_resolves_relative_to_caller_script
      Dir.mktmpdir do |dir|
        helper = ::File.join(dir, "helper.sumi")
        main = ::File.join(dir, "main.sumi")
        ::File.write(helper, "HELPER_LOADED = :ok\n")
        ::File.write(main, "SVG.Load(\"helper\")\nHELPER_LOADED\n")

        result = Sumi.execute_file(main)

        assert_predicate(result, :success?, result.error&.message)
        assert_equal([main, helper], result.stack)
        assert_equal(:ok, result.value)
      end
    end

    def test_empty_source_and_file_entrypoints_are_strict_noops
      Dir.mktmpdir do |dir|
        file = ::File.join(dir, "empty.sumi")
        ::File.write(file, "")
        receivers = Array.new(2) { Module.new }
        boots = 0
        results = [
          execute("", receiver: receivers[0]) { boots += 1 },
          Sumi.execute(""),
          execute_file(file, receiver: receivers[1]) { boots += 1 },
          Sumi.execute_file(file)
        ]

        results.each do |result|
          assert_predicate(result, :success?)
          assert_nil(result.value)
          assert_empty(result.stack)
        end

        assert_equal(0, boots)
        receivers.each { refute_respond_to(it, :Paper) }
      end
    end

    def test_execute_empty_string_preserves_host_signal_handler
      previous = Signal.trap("INT", "DEFAULT")
      handler = proc { }
      Signal.trap("INT", handler)

      begin
        execute("")
        assert_same(handler, Signal.trap("INT", "DEFAULT"))
      ensure
        Signal.trap("INT", previous)
      end
    end

    def test_execute_empty_string_processes_required_library
      receiver = Object.new
      seen = nil
      result = execute("", file: "required.sumi", require: "json", receiver:) { seen = self }

      assert_instance_of(Executor::Result, result)
      assert_nil(result.value)
      refute(result.error?)
      assert_same(receiver, seen)
      assert_equal(["required.sumi"], result.stack)
    end

    def test_toplevel_empty_source_with_required_library_runs_boot
      result = Sumi.execute("", require: "json")

      assert_predicate(result, :success?)
      assert_equal(["sumi"], result.stack)
    end

    def test_execute_installs_dsl_in_isolated_scope
      result = Sumi.execute(
        <<~RUBY
          Paper(3, 5, :executor_test_card)
          [
            SVG(:minimal, :executor_test_card).Render(),
            F.pluralize("cat"),
            F.equal?(Sumi::F),
            F.respond_to?(:existing!),
            Origin,
            Export
          ]
        RUBY
      )

      [
        false,
        respond_to?(:Paper, true),
        false,
        Object.const_defined?(:F, false),
        "<svg width=\"3.0mm\" height=\"5.0mm\" viewBox=\"0 0 3 5\"/>",
        result.value[0],
        "cats",
        result.value[1],
        true,
        result.value[2],
        true,
        result.value[3],
        Geometry::Origin,
        result.value[4],
        Sundries::Export,
        result.value[5]
      ].each_slice(2) { |expected, actual| assert_equal(expected, actual) }
    end

    def test_execute_builds_svg_module
      result = Sumi.execute(
        <<~RUBY
          label = SVG.Module do
            base { rect id: "base" }

            def call(angle, &content)
              text F.approx(F.cos(angle), 1).to_s, &content
            end
          end

          SVG(:minimal) do
            Call label, 60 do
              tspan "nested"
            end
          end.Render
        RUBY
      )

      assert_predicate(result, :success?)
      assert_equal(
        <<~SVG
          <svg>
            <rect id="base"/>
            <text>0.5<tspan>nested</tspan></text>
          </svg>
        SVG
          .chomp,
        result.value
      )
    end

    def test_execute_rejects_invalid_main_mode_before_evaluation
      [nil, Object.new, Module.new, :main].each do |main|
        error = assert_raises(ArgumentError) { Sumi.execute("raise 'evaluated'", main:) }

        assert_match(/main mode must be true or false/, error.message)
      end
    end

    def test_execute_file_rejects_invalid_main_mode_before_reading
      [nil, Object.new, Module.new, :main].each do |main|
        error = assert_raises(ArgumentError) { Sumi.execute_file("missing.sumi", main:) }

        assert_match(/main mode must be true or false/, error.message)
      end
    end

    def test_toplevel_execute_file_rejects_invalid_name
      [:alias, "", "build/alias"].each do |name|
        assert_raises(ArgumentError) { Sumi.execute_file("missing.sumi", as: name) }
      end
    end

    def test_toplevel_main_mode_installs_dsl_for_source_and_file
      Dir.mktmpdir do |dir|
        file = ::File.join(dir, "main.sumi")
        ::File.write(file, "Paper(7, 11, :file_main_test)\n")
        command = <<~RUBY
          require "sumi"
          source = Sumi.execute("Paper(3, 5, :source_main_test)", require: "json", main: true)
          file = Sumi.execute_file(#{file.dump}, main: true)
          abort [source.error, file.error].compact.join("\\n") unless source.value == :source_main_test &&
            file.value == :file_main_test
        RUBY

        output, error, status = ::Open3.capture3(::RbConfig.ruby, "-Ilib", "-e", command)

        assert(status.success?, "stdout:\n#{output}\nstderr:\n#{error}")
      end
    end

    def test_execute_require_error_preserves_active_scope
      fixture = "#{FIXTURES_DIR}/test_load_shutdown.sumi"
      result = Sumi.execute(
        <<~RUBY
          inner = Sumi::Executor.__send__(:execute, "1", require: "sumi_missing_test_library")
          Load(#{fixture.dump})
          inner.error?
        RUBY
      )

      assert_equal(true, result.value)
    end

    def test_execute_isolates_main_constant
      old = Sumi.const_get(:Main, false) if Sumi.const_defined?(:Main, false)
      Sumi.send(:remove_const, :Main) if Sumi.const_defined?(:Main, false)

      result = execute("missing")

      refute(Sumi.const_defined?(:Main, false))
      assert_equal("undefined local variable or method 'missing' for module Sumi::Main", result.error.message)
    ensure
      Sumi.send(:remove_const, :Main) if Sumi.const_defined?(:Main, false)
      Sumi.const_set(:Main, old) if old
    end

    def test_execute_paper_rejects_conflicting_profile
      result = Sumi.execute(
        <<~RUBY
          Paper(3, 5, :executor_test_conflict)
          Paper(7, 11, :executor_test_conflict)
        RUBY
      )

      assert(result.error?)
      assert_instance_of(ArgumentError, result.error.cause)
      assert_match(/\bexecutor_test_conflict\b/, result.error.message)
    end

    def test_execute_preserves_host_sigint_handler
      original = Signal.trap("INT", "DEFAULT")
      handler = proc { }

      Signal.trap("INT", handler)

      execute("1")

      assert_same(handler, Signal.trap("INT", "IGNORE"))
    ensure
      Signal.trap("INT", original)
    end

    def test_execute_preserves_host_sigint_handler_concurrently
      original = Signal.trap("INT", "DEFAULT")
      handler = proc { }

      Signal.trap("INT", handler)

      ready = Queue.new
      results = Queue.new
      go = {a: Queue.new, b: Queue.new}

      a = run_concurrent_execute(:a, ready, go[:a], results)
      assert_equal(:a, ready.pop)

      b = run_concurrent_execute(:b, ready, go[:b], results)
      assert_equal(:b, ready.pop)

      go[:a].push(true)
      assert_equal(:a, results.pop)

      go[:b].push(true)
      assert_equal(:b, results.pop)

      [a, b].each(&:join)

      assert_same(handler, Signal.trap("INT", "IGNORE"))
    ensure
      Signal.trap("INT", original)
    end

    def test_execute_boots_isolated_receiver
      refute_respond_to(self, :foobar)
      result = execute("foobar") do
        extend(Module.new { def foobar = "default" })
      end

      assert_equal("default", result.value)
      refute_respond_to(self, :foobar)
    end

    def test_execute_preserves_explicit_boot_receivers
      object = Object.new
      mod = Module.new

      [nil, false, object, mod].each do |receiver|
        seen = nil
        result = execute("1", receiver:) { seen = self }

        assert_equal(1, result.value)
        if receiver.nil?
          assert_instance_of(Module, seen)
          assert_equal("Sumi::Main", seen.name)
        else
          assert_same(receiver, seen)
        end
      end
    end

    def test_execute_isolates_nested_boot_receivers
      outer = Object.new
      inner = false
      seen = []

      result = execute("42", receiver: outer) do
        seen << self
        nested = Executor.__send__(:execute, "6 * 7", receiver: inner) { seen << self }
        seen << nested.value
      end

      assert_equal(42, result.value)
      assert_same(outer, seen[0])
      assert_same(inner, seen[1])
      assert_equal(42, seen[2])
    end

    def test_execute_isolates_concurrent_boot_receivers
      receivers = [Object.new, false, Module.new]
      ready = Queue.new
      release = Queue.new

      results = receivers.map { concurrent_boot(it, ready, release) }

      receivers.size.times { ready.pop }
      receivers.size.times { release << true }

      results.each do |thread|
        receiver, seen, value = thread.value
        assert_same(receiver, seen)
        assert_equal(1, value)
      end

    ensure
      receivers&.size&.times { release << true } if release
      results&.each(&:join)
    end

    def test_execute_boots_toplevel_receiver
      refute_respond_to(self, :foobar)
      result = execute("module A; foobar; end", receiver: TOPLEVEL_BINDING.receiver) do
        include(Module.new { def foobar = "toplevel" })
      end

      assert_equal("toplevel", result.value)
      assert_respond_to(self, :foobar)
    ensure
      method(:foobar).owner.send(:undef_method, :foobar)
      refute_respond_to(self, :foobar)
    end

    def test_execute_isolates_constants
      execute("ISOLATED_CONST = 42")

      refute(defined?(::ISOLATED_CONST), "Constant should not leak to global namespace")
    end

    def test_execute_isolates_classes
      execute("class IsolatedClass; end")

      refute(defined?(::IsolatedClass), "Class should not leak to global namespace")
    end

    def test_execute_isolates_methods
      execute("def isolated_method = 'test'", file: "methods.rb", line: 1)

      refute(respond_to?(:isolated_method), "Method should not leak to global scope")
    end

    def test_execute_returns_success_for_empty_string
      result = execute("")

      assert_instance_of(Executor::Result, result)
      assert_predicate(result, :frozen?)
      assert_predicate(result, :success?)
      refute_predicate(result, :error?)
      assert_nil(result.value)
      assert_nil(result.error)
      assert_empty(result.stack)
      assert_predicate(result.stack, :frozen?)
    end

    def test_result_owns_source_stack
      source = +"drawing.sumi"
      stack = [source]
      result = Executor::Result.new(value: nil, error: nil, stack:)

      source.clear
      stack.clear

      assert_equal(["drawing.sumi"], result.stack)
      assert_predicate(result.stack.first, :frozen?)
    end

    def test_executor_error_handles_absent_backtraces
      [nil, []].each do |backtrace|
        cause = RuntimeError.new("boom")
        cause.set_backtrace(backtrace) if backtrace
        error = Executor::Error.new(cause, ["script.sumi"])

        assert_same(cause, error.cause)
        assert_equal([], error.load_backtrace)
      end
    end

    def test_executor_error_owns_source_stack
      relative = +"relative.sumi"
      absolute = +File.expand_path("absolute.sumi")
      stack = [relative, absolute]
      cause = RuntimeError.new("boom")
      cause.set_backtrace(
        [
          "relative.sumi:3:in 'draw'",
          "#{absolute}:4:in 'render'",
          "other.rb:5:in 'ignore'"
        ]
      )
      error = Executor::Error.new(cause, stack)

      relative.replace("changed.sumi")
      absolute.replace("changed-too.sumi")
      stack.clear

      assert_equal(
        ["relative.sumi:3:in 'draw'", "absolute.sumi:4:in 'render'"],
        error.load_backtrace
      )

      owned = error.instance_variable_get(:@stack)
      assert_predicate(owned, :frozen?)
      assert(owned.all?(&:frozen?))
    end

    def test_execute_returns_failure_status
      result = execute("missing", file: "script.sumi")

      refute_predicate(result, :success?)
      assert_predicate(result, :error?)
      assert_instance_of(NameError, result.error.cause)
      assert_equal(["script.sumi"], result.stack)
    end

    def test_execute_returns_last_expression
      assert_equal(15, execute("x = 5\ny = 10\nx + y").value)
    end

    def test_execute_rejects_invalid_invocation
      calls = [
        proc { execute(nil) },
        proc { execute("1", file: 1) },
        proc { execute("1", line: "1") },
        proc { execute("1", line: 0) },
        proc { execute("1", line: 2 ** 31) },
        proc { execute("1", require: :json) },
        proc { execute("1", receiver: BasicObject.new) }
      ]

      calls.each { assert_raises(Sumi::ArgumentError, &it) }
      assert_equal(2, execute("1 + 1").value)
    end

    def test_execute_file_rejects_invalid_invocation
      calls = [
        proc { execute_file(nil) },
        proc { execute_file("missing.sumi", as: :alias) },
        proc { execute_file("missing.sumi", require: :json) },
        proc { execute_file("missing.sumi", receiver: BasicObject.new) }
      ]

      calls.each { assert_raises(Sumi::ArgumentError, &it) }
      assert_equal(2, execute("1 + 1").value)
    end

    def test_execute_error_reports_default_source_location
      syntax_error = "de foo\n  invalid syntax here\nend"

      result = execute(syntax_error)

      assert(result.error?)
      assert(result.error.message.start_with?("sumi:3:"))
    end

    def test_execute_error_reports_custom_source_location
      syntax_error = "de foo\n  invalid syntax here\nend"

      result = execute(syntax_error, file: "test.rb", line: 10)

      assert(result.error?)
      assert(result.error.message.start_with?("test.rb:12:"))
    end

    def test_execute_allows_script_throw_result_without_hijacking_scope
      result = Sumi.execute("catch(:result) { throw(:result, :ok) }")
      assert(result.success?)
      assert_equal(:ok, result.value)

      uncaught = Sumi.execute("throw(:result, :escaped)")
      assert(uncaught.error?)
      assert_instance_of(::UncaughtThrowError, uncaught.error.cause)
    end

    def test_execute_file_rejects_dot_and_dotdot_as_names
      Dir.mktmpdir do |dir|
        file = ::File.join(dir, "drawing.sumi")
        ::File.write(file, "1\n")

        %w[. ..].each do |bad|
          assert_raises(Sumi::ArgumentError) { Sumi.execute_file(file, as: bad) }
        end
      end
    end

    def test_execute_requires_array_of_libraries
      Dir.mktmpdir do |dir|
        a = ::File.join(dir, "a.rb")
        b = ::File.join(dir, "b.rb")
        ::File.write(a, "Thread.current[:executor_order] = [:a]")
        ::File.write(b, "Thread.current[:executor_order] << :b")

        result = Sumi.execute("Thread.current[:executor_order]", require: [a, b])

        assert(result.success?)
        assert_equal(%i[a b], result.value)
      ensure
        Thread.current[:executor_order] = nil
      end
    end

    private

    def execute(...) = Executor.__send__(:execute, ...)
    def execute_file(...) = Executor.__send__(:execute_file, ...)

    def concurrent_boot(receiver, ready, release)
      Thread.new do
        seen = nil
        result = execute("1", receiver:) do
          seen = self
          ready << true
          release.pop
        end

        [receiver, seen, result.value]
      end
    end

    def assert_concurrent_load_result(result, label, paths)
      actual, scope, error = result

      assert_equal(label, actual)
      assert_nil(error)
      assert_equal(label, scope.value)
      assert_equal([paths[:outer], paths[:inner]], scope.stack)
    end

    def run_concurrent_execute(label, ready, go, results)
      Thread.new do
        Thread.current[:executor_test_ready] = ready
        Thread.current[:executor_test_go] = go

        execute(
          <<~RUBY
            Thread.current[:executor_test_ready].push(#{label.inspect})
            Thread.current[:executor_test_go].pop
          RUBY
        )

        results.push(label)
      end
    end

    def run_concurrent_load(label, file, ready, go, results)
      Thread.new do
        Thread.current[:executor_test_ready] = ready
        Thread.current[:executor_test_go] = go

        results.push([label, Sumi.execute_file(file), nil])
      rescue StandardError => e
        results.push([label, nil, e])
      end
    end

    def write_concurrent_load_scripts(dir)
      %i[a b].to_h do |label|
        inner = ::File.join(dir, "inner_#{label}.sumi")
        outer = ::File.join(dir, "outer_#{label}.sumi")

        ::File.write(
          inner,
          <<~RUBY
            @loaded = #{label.inspect}
          RUBY
        )
        ::File.write(
          outer,
          <<~RUBY
            Thread.current[:executor_test_ready].push(#{label.inspect})
            Thread.current[:executor_test_go].pop
            Load "inner_#{label}"
            @loaded
          RUBY
        )

        [label, {inner:, outer:}]
      end
    end
  end
end
