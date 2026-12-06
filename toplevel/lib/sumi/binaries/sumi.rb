# frozen_string_literal: true

require "sumi"
require "sumi/skill"

module Sumi
  # Command-line entrypoint implementations shipped with Sumi.
  # @api private
  module Binaries
    # Implements the `sumi` executable.
    # @api private
    module Sumi
      extend self

      # Executable name used in help output.
      PROGNAME = "sumi"

      # Logical source name used for standard input.
      STDIN_NAME = "output.sumi"

      # Error raised for invalid command-line usage.
      Error = Class.new(::Sumi::Error)

      FLAGS = {
        "-x" => :vomit,
        "--exception" => :vomit,
        "-h" => :help,
        "--help" => :help,
        "--skill" => :skill,
        "-v" => :version,
        "--version" => :version
      }.freeze

      # Parsed command-line options for the `sumi` executable.
      # @api private
      Options = Struct.new(:require, :vomit, :help, :skill, :version, :as) do
        # Parses command-line options and removes them from the argv array.
        # @param argv [Array<String>] mutable command-line argument array
        # @return [Sumi::Binaries::Sumi::Options] parsed options
        # @raise [Sumi::Binaries::Sumi::Error] when an option is not recognized or a required value is missing
        def self.parse(argv)
          new.tap do |options|
            until argv.empty? || argv.first == "-" || !argv.first.start_with?("-")
              if argv.first == "--"
                argv.shift
                break
              end

              option(argv, options)
            end
          end
        end

        def libraries = self[:require]&.one? ? self[:require].first : self[:require]

        class << self
          private

          def option(argv, options)
            arg = argv.shift
            return options[FLAGS[arg]] = true if FLAGS.key?(arg)
            return append_require(options, argv, arg) if %w[-r --require].include?(arg)
            return assign_as(options, argv) if arg == "--as"

            Error.("Not a valid option: #{arg}")
          end

          def append_require(options, argv, flag)
            value = argv.shift
            Error.("Option requires a library: #{flag}") if value.nil? || value.empty?
            (options.require ||= []) << value
          end

          def assign_as(options, argv)
            value = argv.shift
            Error.("Option requires a name: --as") if value.nil? || value.empty?
            options.as = value
          end
        end
      end

      # Runs the `sumi` command-line interface.
      # @param argv [Array<String>, String, nil] command-line arguments
      # @return [nil]
      # @raise [Sumi::Executor::Error] when `--exception` or `SUMI_VOMIT` requests raw executor errors
      # @raise [SystemExit] when argv does not match `[options...] [--] [file|-]` or script execution aborts
      def call(argv)
        return puts(help) if (options = Options.parse(argv = Array(argv).dup)).help
        return puts(Skill.path) if options.skill
        return puts(::Sumi::VERSION) if options.version

        file = operand(argv)
        handle(run(file, options), options)

      rescue Skill::Error => e
        abort(e.message)
      rescue Binaries::Sumi::Error => e
        abort("#{e.message}\n\n#{help}")
      end

      private

      def die(error)
        message = error.message.empty? ? error.cause.class.to_s : error.message
        warn(message, "", *error.load_backtrace.map { "  #{it}" })
        exit(1)
      end

      def handle(result, options)
        return unless result&.error?

        raise result.error if options.vomit || ENV[ENVVOMIT]

        die(result.error)
      end

      def help
        <<~HELP
          Usage: #{PROGNAME} [options...] [--] [Sumi file|-]

          See documentation for detailed help.

          Options:

              --as NAME         Evaluate input as NAME for implicit output names
          -r, --require LIB     Require Ruby LIB
              --skill           Display the packaged agent skill path
          -x, --exception       Raise exception instead of abort
              --                Stop option parsing

          -h, --help            Show this help
          -v, --version         Display version
        HELP
      end

      def operand(argv)
        file = argv.shift
        Error.("Unexpected argument: #{argv.first}") unless argv.empty?

        file unless file == "-"
      end

      def run(file, options)
        name = source_name(options.as)
        return ::Sumi.execute_file(file, as: (name if options.as), require: options.libraries, main: true) if file

        ::Sumi.execute($stdin.read, file: name, require: options.libraries, main: true)
      end

      def source_name(name)
        return STDIN_NAME unless name

        valid = ::File.basename(name) == name && !%w[. ..].include?(name)
        Error.("Option requires a name, not a path: --as") unless valid
        F.subext(".sumi", name)
      end
    end
  end

  private_constant :Binaries
end
