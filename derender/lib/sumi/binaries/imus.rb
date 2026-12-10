# frozen_string_literal: true

require "sumi/derender"

module Sumi
  # Command-line entrypoint implementations shipped with Sumi.
  # @api private
  module Binaries
    # Implements the `imus` executable that converts SVG files to Sumi source or normalized SVG.
    # @api private
    module Imus
      extend self

      # Executable name used in help output.
      PROGNAME = "imus"

      # Error raised for invalid command-line usage.
      Error = Class.new(::Sumi::Error)

      FLAGS = {
        "--exception" => :vomit,
        "--help" => :help,
        "--normalize" => :normalize,
        "--version" => :version,
        "-h" => :help,
        "-v" => :version,
        "-x" => :vomit
      }.freeze

      # Parsed command-line options for the `imus` executable.
      # @api private
      Options = Struct.new(:require, :vomit, :help, :version, :omit, :normalize) do
        # Parses command-line options and removes them from the argv array.
        # @param argv [Array<String>] mutable command-line argument array
        # @return [Sumi::Binaries::Imus::Options] parsed options
        # @raise [Sumi::Binaries::Imus::Error] when an option is not recognized or a required value is missing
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

            field = {"-r" => :require, "--require" => :require, "--omit" => :omit}[arg] or
              Error.("Not a valid option: #{arg}")
            value = argv.shift.to_s
            msg = field == :omit ? "No attribute given for --omit" : "Option requires a library: #{arg}"
            Error.(msg) if value.empty?

            (options[field] ||= []) << value
          end
        end
      end

      # Runs the `imus` command-line interface.
      # @param argv [Array<String>, String, nil] command-line arguments
      # @return [nil]
      # @raise [StandardError] when `--exception` or `SUMI_VOMIT` requests raw errors
      # @raise [SystemExit] when argv does not match `[options...] [--] [file|-]` or conversion aborts
      def call(argv)
        dispatch(Options.parse(argv = Array(argv).dup), argv)
      rescue Binaries::Imus::Error => e
        abort("#{e.message}\n\n#{help}")
      end

      private

      def die(error)
        backtrace = error.respond_to?(:load_backtrace) ? error.load_backtrace : (error.backtrace || [])
        warn(
          error.message.empty? ? (error.cause || error).class.to_s : error.message,
          "",
          *backtrace.map { "  #{it}" }
        )
        exit(1)
      end

      def dispatch(options, argv)
        return puts(help) if options.help
        return puts(Derender::VERSION) if options.version
        Error.("--require needs --normalize") if options.libraries && !options.normalize

        run(operand(argv), options)
      end

      def run(file, options)
        return normalize(file, options) if options.normalize

        puts(Derender.public_send(file ? :derender_file : :derender, file || $stdin.read, omit: options.omit))
      rescue ::StandardError => e
        raise if options.vomit || ENV[ENVVOMIT]

        die(e)
      end

      def help
        <<~HELP
          Usage: #{PROGNAME} [options...] [--] [SVG file|-]

          See documentation for detailed help.

          Options:

              --normalize       Print normalized SVG
              --omit ATTRIBUTE  Omit an attribute (repeatable)
          -r, --require LIB     Require Ruby LIB while evaluating generated source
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

      def load_toolkit
        require "sumi"

      rescue ::LoadError => e
        raise unless e.path == "sumi"

        MissingComponentError.("sumie")
      end

      def normalize(file, options)
        load_toolkit
        root = Derender.public_send(file ? :decompile_file : :decompile, file || $stdin.read, omit: options.omit)
        ArgumentError.("--normalize requires an SVG document root") unless root.root?

        result = ::Sumi.execute(root.derender, require: options.libraries)
        raise result.error unless result.success?

        result.value.Out()
      end
    end
  end

  private_constant :Binaries
end
