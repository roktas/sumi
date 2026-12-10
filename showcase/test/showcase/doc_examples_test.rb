# frozen_string_literal: true

require_relative "../test_helper"

require "tmpdir"

module Sumi
  module Showcase
    class DocExamplesTest < Minitest::Test
      CONTENT = File.expand_path("../../doc/content", __dir__)
      ENTRIES = Dir[File.join(CONTENT, "*.md")]
        .flat_map do |file|
          File.read(file).scan(/^```ruby\n(.*?)^```$/m).each_with_index.map do |(code), index|
            [file, index + 1, code]
          end
        end
        .freeze

      def test_finds_documentation_examples
        assert_operator(ENTRIES.size, :>=, 20)
      end

      def test_saves_standalone_drawing_from_readme_and_start
        readme = File.expand_path("../../../README.md", __dir__)
        readme_blocks = File.read(readme).scan(/^```ruby\n(.*?)^```$/m).map(&:first)
        examples = [
          [readme, readme_blocks.find { it.include?("drawing.Save \"badge.svg\"") }],
          ENTRIES
            .find { |file, _, code| File.basename(file) == "start.md" && code.include?("end.Save \"badge.svg\"") }
            .values_at(0, 2)
        ]
        examples.each do |file, code|
          Dir.mktmpdir do |directory|
            Dir.chdir(directory) do
              execute(file, code)
              xml = Nokogiri::XML(File.read("badge.svg"), &:strict)
              assert_equal("http://www.w3.org/2000/svg", xml.root.namespace.href)
              assert_equal(%w[120 60], %w[width height].map { xml.root[it] })
              circle = xml.at_xpath("//*[local-name()='circle']")
              assert_equal(%w[60 30 16], %w[cx cy r].map { circle[it] })
            end
          end
        end
      end

      ENTRIES.each do |file, index, code|
        slug = File.basename(file, ".md").tr("-", "_")
        define_method(:"test_#{slug}_example_#{index}") do
          Dir.mktmpdir("sumi-doc-") do |directory|
            prepare(directory)
            certificate = code.include?("Export.stamp(")
            prepare_certificate(directory) if certificate
            Dir.chdir(directory) do
              capture_io { execute(file, code) }
              assert_equal("%PDF-", File.binread("certificate-jane-doe.pdf", 5)) if certificate
            end
          end
        end
      end

      private

      def prepare(directory)
        File.write(
          File.join(directory, "badge.svg"),
          "<svg xmlns=\"http://www.w3.org/2000/svg\"><g id=\"group\"><rect id=\"mark\" width=\"4\" height=\"2\"/></g></svg>"
        )
        File.write(
          File.join(directory, "card.sumi"),
          <<~RUBY
            raise "Wrong arguments" unless ARGA == ["front"] && ARGH == {theme: :dark}
            SVG(width: 85, height: 55) { rect width: 85, height: 55 }.Save "card.svg"
          RUBY
        )
      end

      def prepare_certificate(directory)
        require "hexapdf"

        document = HexaPDF::Document.new
        page = document.pages.add
        page[:Resources] = {Font: {F1: document.fonts.add("Helvetica").pdf_object}}
        page.contents = "1 1 1 rg BT /F1 12 Tf (RECIPIENT) Tj ET"
        document.write(File.join(directory, "certificate.pdf"))
      end

      def execute(file, code)
        if code.include?("sumi/binaries/rake")
          require "rake"
          require "sumi/binaries/rake"

          previous = Rake.application
          begin
            Rake.application = Rake::Application.new
            Object.new.extend(Rake::DSL).extend(FileUtils).instance_eval(code, file, 1)
            Rake::Task["card.svg"].invoke
            assert_path_exists("card.svg")
          ensure
            Rake.application = previous
          end
        elsif code.match?(%r{^require "sumi(?:/[^"]+)?"$})
          Object.new.instance_eval(code, file, 1)
        else
          source = File.join(Dir.pwd, File.basename(file))
          instance_eval(code, source, 1)
        end
      end
    end
  end
end
