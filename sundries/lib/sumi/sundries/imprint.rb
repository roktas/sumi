# frozen_string_literal: true

require "digest"
require "json"

module Sumi
  module Sundries
    # Converts SVG and declarations to PDFs through the native Toji CLI.
    module Imprint
      COMMAND = "toji"
      private_constant :COMMAND

      # A missing or unsuccessful Toji producer.
      Error = Class.new(::Sumi::Error)

      # Reports whether the Toji executable is installed on PATH.
      # @return [Boolean]
      def available? = F.executable?(COMMAND)

      # Returns the selected executable's content identity for output caches.
      # PATH is resolved on each call. Absence returns nil.
      # @return [Hash{String => Object}, nil] executable SHA-256 and native dependency report
      # @raise [SystemCallError] when the executable cannot be read
      # @raise [Sumi::Sundries::Imprint::Error] when the version command fails or its report is invalid
      def fingerprint
        path = F.executable(COMMAND)
        return unless path
        process = run(path, "--version")
        report = JSON.parse(process.out)
        Error.("Invalid Toji version report") unless report.is_a?(Hash) && report["contract"] == 1
        {"sha256" => Digest::SHA256.file(path).hexdigest, "runtime" => report}
      rescue JSON::ParserError => e
        Error.("Invalid Toji version report: #{e.message}")
      end

      # Produces and atomically replaces one PDF through the native CLI.
      # Input paths and output staging remain private to this call.
      # @param svg [String] SVG source
      # @param output [String, #to_path] destination path
      # @param declaration [Hash] JSON authoring declaration
      # @param options [Hash] ordinary export options
      # @option options [Numeric, nil] :width output width in CSS pixels
      # @option options [Numeric, nil] :height output height in CSS pixels
      # @option options [Numeric] :dpi (96.0) positive CSS pixel density
      # @option options [String, nil] :css export-only CSS
      # @option options [String, nil] :preview separate PNG thumbnail bytes
      # @yield [svg] transforms the source once before production
      # @yieldparam svg [String] SVG after optional CSS insertion
      # @yieldreturn [String] source to render
      # @return [String] expanded destination path
      # @raise [Sumi::ArgumentError] when the source, path, declaration, CSS, preview, existing XMP, or option name is
      #   invalid
      # @raise [Sumi::MissingComponentError] when RDF metadata transfer requires unavailable nokogiri or hexapdf
      # @raise [Sumi::Sundries::Export::ExportError] when dimensions, CSS insertion, or PDF metadata fails
      # @raise [Sumi::Sundries::Imprint::Error] when Toji is missing or preparation fails
      # @raise [SystemCallError] when staging or installation fails
      def call(svg, output, declaration:, **options, &block)
        ArgumentError.("Imprint declaration must be a Hash") unless declaration.is_a?(::Hash)
        unknown = options.keys - %i[css dpi height width preview]
        ArgumentError.("Unknown Imprint option: #{unknown.first}") unless unknown.empty?
        Export.call(svg, output, format: :pdf, declaration:, fallback: false, **options, &block)
      end

      extend self

      private

      def write(input, output)
        program = F.executable(COMMAND) || Error.("Toji executable is unavailable")
        dimensions = input.dimensions.flat_map { |key, value| value.nil? ? [] : ["--#{key}", value.to_s] }
        Export.const_get(:Staging, false).replace(output, prefix: ".sumi-toji-", filename: "output.pdf") do |result|
          prepare(program, ::File.dirname(result), result, input, dimensions)
          validate_pdf!(result)
          true
        end
      end

      def prepare(program, directory, result, input, dimensions)
        source, definitions = %w[source.svg declaration.json].map { ::File.join(directory, it) }
        ::File.binwrite(source, input.svg)
        ::File.write(definitions, input.declaration)
        if input.preview
          image = ::File.join(directory, "preview.png")
          ::File.binwrite(image, input.preview)
          dimensions += ["--preview", image]
        end

        run(program, "imprint", source, "--declaration", definitions, "--output", result, *dimensions)
      end

      def run(*arguments)
        process = F.sh(*arguments)
        if Signal.list.values_at("INT", "TERM", "KILL").include?(process.signal) || process.exit_code == 130
          raise ::Interrupt
        end

        Error.("Toji preparation failed: #{process.err}") unless process.ok?
        process
      rescue Errno::ENOENT => e
        Error.("Toji executable is unavailable: #{e.message}")
      end

      def validate_pdf!(result)
        return if ::File.file?(result) && !::File.symlink?(result) && ::File.size(result).positive?

        Error.("Toji produced no PDF")
      end
    end
  end
end
