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
            if %w[-r --require].include?(arg)
              return append_value(options, :require, argv, "Option requires a library: #{arg}")
            end

            return append_value(options, :omit, argv, "No attribute given for --omit") if arg == "--omit"

            Error.("Not a valid option: #{arg}")
          end

          def append_value(options, field, argv, message) = (options[field] ||= []) << (argv.shift || Error.(message))
        end
      end

      # Runs the `imus` command-line interface.
      # @param argv [Array<String>, String, nil] command-line arguments
      # @return [nil]
      # @raise [StandardError] when `--exception` or `SUMI_VOMIT` requests raw errors
      # @raise [SystemExit] when argv does not match `[options...] [--] [file|-]` or conversion aborts
      def call(argv)
        dispatch(Array(argv).dup)
      rescue Binaries::Imus::Error => e
        abort("#{e.message}\n\n#{help}")
      end

      private

      def backtrace(error) = error.respond_to?(:load_backtrace) ? error.load_backtrace : (error.backtrace || [])

      def die(error)
        warn(error.message, "", *backtrace(error).map { "  #{it}" })
        exit(1)
      end

      def dispatch(argv)
        options = Options.parse(argv)
        return puts(help) if options.help
        return puts(Derender::VERSION) if options.version
        Error.("--require needs --normalize") if options.libraries && !options.normalize

        run(operand(argv), options)
      end

      def run(file, options)
        return normalize(file, options) if options.normalize

        reader = file ? :derender_file : :derender
        puts(Derender.public_send(reader, file || $stdin.read, omit: options.omit))
      rescue ::StandardError => e
        raise if raw_error?(options)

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

      def raw_error?(options) = options&.vomit || ENV.fetch(ENVVOMIT, nil)

      def load_toolkit
        require "sumi"
      rescue ::LoadError => e
        raise unless e.path == "sumi"

        ArgumentError.("--normalize requires the sumie gem")
      end

      def normalize(file, options)
        load_toolkit
        reader = file ? :decompile_file : :decompile
        root = Derender.public_send(reader, file || $stdin.read, omit: options.omit)
        ArgumentError.("--normalize requires an SVG document root") unless root.root?

        result = ::Sumi.execute(root.derender, require: options.libraries)
        raise result.error unless result.success?

        result.value.Out()
      end
    end
  end

  private_constant :Binaries
end
