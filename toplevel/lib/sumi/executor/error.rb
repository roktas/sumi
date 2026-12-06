# frozen_string_literal: true

module Sumi
  class Executor
    # Raised when a source attempts to load another source already active in the same scope.
    # @see https://sumi.alef.tr/usage/#execute Execute source guide
    class CycleError < ::Sumi::Error
    end

    # Raised when nested Sumi loads exceed the executor's supported active-source depth.
    #
    # The limit is 128 active sources, including the entry source. It does not count Ruby stack frames
    # or guarantee protection from stack exhaustion within scripts.
    # @see https://sumi.alef.tr/usage/#execute Execute source guide
    class LoadDepthError < ::Sumi::Error
    end

    # Wraps an exception raised while executing Sumi script source. Its visited source snapshot records every source in
    # load order. It is not the active load stack at the instant of failure.
    # @see https://sumi.alef.tr/usage/#execute Execute source guide
    class Error < ::Sumi::Error
      # Builds an executor error wrapper.
      # @param error [Exception] original exception
      # @param stack [Array<String>] source file keys visited in load order. The Array and its String entries are copied
      #   and frozen
      # @return [void]
      def initialize(error, stack)
        @cause = error
        @stack = stack.map { it.dup.freeze }.freeze

        super(error.message)
      end

      # Returns backtrace entries that belong to the visited Sumi source set.
      # @return [Array<String>] filtered backtrace lines relative to the current directory, or an empty Array when the
      #   original exception has no backtrace
      def load_backtrace
        pwd = "#{::Dir.pwd}/"
        sources = @stack.to_set { ::File.expand_path(it) }

        Array(cause.backtrace)
          .select { sources.include?(::File.expand_path(it.split(":", 2).first)) }
          .map { |line| line.delete_prefix(pwd) }
      end

      # Returns the original exception as the wrapped cause.
      # @return [Exception]
      attr_reader :cause
    end
  end
end
