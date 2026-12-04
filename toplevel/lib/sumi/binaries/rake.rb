# frozen_string_literal: true

require "sumi"

# Extends FileUtils with Sumi script helpers for Rake tasks.
module FileUtils
  # Thin DSL wrapper to call a script without spawning a shell.
  #
  # The script receives positional arguments through `ARGA` and keyword arguments through `ARGH`.
  #
  # @example Run a Sumi script from a Rake task
  #   sumi "drawings/card", "front", theme: :dark
  #
  # @param file [String] Sumi script file, with or without `.sumi` extension
  # @param args [Array] positional arguments exposed to the script as `ARGA`
  # @param kwargs [Hash] keyword arguments exposed to the script as `ARGH`
  # @return [Sumi::Executor::Result] immutable execution result
  # @raise [Sumi::ArgumentError] when the script file cannot be found
  # @raise [Sumi::Executor::Error] when execution fails, so Rake stops dependent tasks
  # @see Sumi.execute_file
  def sumi(file, *args, **kwargs)
    result = Sumi::Executor.__send__(:execute_file, Sumi::F.existing!(file, [Sumi::EXTENSION])) do
      extend(Sumi)

      const_set(:ARGA, args.freeze)
      const_set(:ARGH, kwargs.freeze)
    end

    raise result.error if result.error?

    result
  end
end
