# frozen_string_literal: true

require "sumi/executor"

module Sumi
  BootBlock = proc { send(is_a?(::Module) ? :extend : :include, ::Sumi) }

  LOAD_WRAPPERS = [
    __FILE__,
    ::File.expand_path("../svg.rb", __dir__)
  ].freeze

  private_constant :BootBlock, :LOAD_WRAPPERS

  # Executes Sumi script source with the full top-level DSL installed.
  #
  # @example Execute source in an isolated scope
  #   result = Sumi.execute("F.pluralize('cat')")
  #   result.value # => "cats"
  # @param string [String] source to evaluate
  # @param file [String, nil] source file name used for errors and backtraces
  # @param line [Integer, nil] starting source line used for errors and backtraces
  # @param require [String, Array<String>, nil] optional Ruby library or libraries to require before execution
  # @param main [Boolean] whether to install the DSL through Ruby's top-level main object
  # @return [Sumi::Executor::Result] immutable execution result
  # @raise [Sumi::ArgumentError] when source, file, line, required library, or main mode is invalid
  # @note Script and required-library failures are captured in {Sumi::Executor::Result#error}.
  # @note The default isolated mode does not modify Ruby's top-level main object. `main: true` preserves the command-line
  #   default by installing Sumi through main before evaluating source in the managed script scope.
  # @note Empty source without `require:` is a strict no-op. The DSL boot block is unused.
  # @note Reentrant and concurrent calls keep independent executor scope stacks per fiber. The host retains its signal
  #   handlers. An Interrupt is captured only if it reaches this execution, not redirected from the main thread.
  # @see https://sumi.alef.tr/usage/#execute Execute source guide
  def self.execute(string, file: nil, line: nil, require: nil, main: false)
    Executor.__send__(:execute, string, file:, line:, require:, receiver: execution_receiver(main), &BootBlock)
  end

  # Executes a Sumi script file with the full top-level DSL installed.
  # @param file [String] source file to read and execute
  # @param as [String, nil] source basename used for evaluation, diagnostics, and caller-derived output defaults.
  #   its extension is replaced with `.sumi` and the input file's directory is retained
  # @param require [String, Array<String>, nil] optional Ruby library or libraries to require before execution
  # @param main [Boolean] whether to install the DSL through Ruby's top-level main object
  # @return [Sumi::Executor::Result] immutable execution result
  # @raise [Sumi::ArgumentError] when file, logical source name, required library, or main mode is invalid
  # @note File-read, script, and required-library failures are captured in {Sumi::Executor::Result#error}.
  # @note The default isolated mode does not modify Ruby's top-level main object. `main: true` preserves the command-line
  #   default by installing Sumi through main before evaluating source in the managed script scope.
  # @note An empty file without `require:` is a strict no-op. The DSL boot block is unused.
  # @note Reentrant and concurrent calls keep independent executor scope stacks per fiber. The host retains its signal
  #   handlers. An Interrupt is captured only if it reaches this execution, not redirected from the main thread.
  # @see https://sumi.alef.tr/usage/#execute Execute source guide
  def self.execute_file(file, as: nil, require: nil, main: false)
    as = source_name(file, as) if as
    Executor.__send__(:execute_file, file, as:, require:, receiver: execution_receiver(main), &BootBlock)
  end

  class << self
    private

    def execution_receiver(main)
      ArgumentError.("Sumi main mode must be true or false") unless [true, false].include?(main)

      TOPLEVEL_BINDING.receiver if main
    end

    def source_name(file, name)
      ArgumentError.("Sumi file must be a String") unless file.is_a?(::String)
      ArgumentError.("Sumi file name must be a non-empty String") unless name.is_a?(::String) && !name.empty?
      valid = ::File.basename(name) == name && !%w[. ..].include?(name)
      ArgumentError.("Sumi file name must not include a directory") unless valid

      ::File.join(::File.dirname(file), F.subext(".sumi", name))
    end

    def load_directory(locations)
      location = locations.find { !LOAD_WRAPPERS.include?(it.absolute_path || it.path) } || locations.first

      ::File.dirname(location.path)
    end
  end

  module Toplevel
    # Loads one or more Sumi files relative to the caller's source file.
    # @param files [Array<String>] Sumi script files to locate and execute
    # @return [Array<String>] the input file list
    # @raise [Sumi::PanicError] when called without an active executor scope
    # @raise [Sumi::Error] when a file cannot be located
    # @note `Load` resolves against the active executor scope in the current fiber.
    # @note Ordinary library code uses Ruby `require`. `Load` is available only during Sumi script execution.
    # @see Sumi.Load
    # @see Sumi.execute_file
    def Load(*files)
      start = ::Sumi.__send__(:load_directory, caller_locations(1))

      files.each do |file|
        location = F.locate(file, start)

        ::Sumi::Executor.__send__(:load, location.file)
      end
    end
  end
end
