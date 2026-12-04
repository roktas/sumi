# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

require_relative "../test_helper"

module Sumi
  module Function
    module File
      class FileTest < Minitest::Test
        def test_changed_applies_filter
          ::Dir.mktmpdir do |dir|
            file = ::File.join(dir, "out.txt")
            ::File.write(file, "hello\n")

            refute(Function.changed?(file, "hello   ", &:strip))
          end
        end

        def test_changed_detects_content_changes
          ::Dir.mktmpdir do |dir|
            file = ::File.join(dir, "out.txt")
            ::File.write(file, "old")

            refute(Function.changed?(file, "old"))
            assert(Function.changed?(file, "new"))
            assert(Function.changed?(::File.join(dir, "missing.txt"), "new"))
          end
        end

        def test_existing_finds_exact_and_qualified_files
          ::Dir.mktmpdir do |dir|
            plain = ::File.join(dir, "image")
            icon = ::File.join(dir, "icon")
            linked = ::File.join(dir, "linked")
            svg = "#{plain}.svg"
            icon_svg = "#{icon}.svg"
            ::File.write(plain, "")
            ::File.write(svg, "")
            ::File.write(icon_svg, "")
            ::File.symlink(plain, linked)

            assert_equal(plain, Function.existing(plain, %w[svg]))
            assert_equal(icon_svg, Function.existing(icon, %w[png svg]))
            assert_equal(linked, Function.existing(linked, []))
            assert_nil(Function.existing(::File.join(dir, "missing"), []))
          end
        end

        def test_existing_rejects_directories
          ::Dir.mktmpdir do |dir|
            exact = ::File.join(dir, "exact")
            qualified = ::File.join(dir, "qualified")
            ::Dir.mkdir(exact)
            ::Dir.mkdir("#{qualified}.svg")

            assert_nil(Function.existing(exact, %w[svg]))
            assert_nil(Function.existing(qualified, %w[svg]))
          end
        end

        def test_existing_bang_returns_or_raises
          ::Dir.mktmpdir do |dir|
            icon = ::File.join(dir, "icon")
            icon_svg = "#{icon}.svg"
            ::File.write(icon_svg, "")

            assert_equal(icon_svg, Function.existing!(icon, %w[png svg]))

            error = assert_raises(ArgumentError) { Function.existing!(::File.join(dir, "missing"), %w[svg]) }

            assert_match(/\ANo matching file\(s\) found: /, error.message)
          end
        end

        def test_existing_map_maps_files_and_skips_nils
          ::Dir.mktmpdir do |dir|
            icon = ::File.join(dir, "icon")
            icon_svg = "#{icon}.svg"
            missing = ::File.join(dir, "missing")
            ::File.write(icon_svg, "")

            expected = {icon => icon_svg, missing => nil}

            assert_equal(expected, Function.existing_map(icon, nil, missing, extensions: %w[svg]))
          end
        end

        def test_existing_map_bang_raises_for_missing_files
          error = assert_raises(ArgumentError) do
            Function.existing_map!("missing", "other", extensions: %w[svg])
          end

          assert_equal("No matching file(s) found: missing, other", error.message)
        end

        def test_out_prints_when_no_path
          out, err = capture_io { Function.out("hello") }

          assert_equal("hello\n", out)
          assert_empty(err)
        end

        def test_out_writes_only_changed_content
          ::Dir.mktmpdir do |dir|
            file = ::File.join(dir, "out.txt")

            assert_equal(file, Function.out("hello", file))
            assert_equal("hello\n", ::File.read(file))
            assert_nil(Function.out("hello\n", file))
          end
        end

        def test_output_path_resolves_defaults_and_directories
          ::Dir.mktmpdir do |dir|
            default = ::File.join(dir, "nested", "drawing.svg")
            expected = ::File.join(dir, "drawing.svg")

            assert_equal(default, F.output_path(nil, default: Pathname(default)))
            assert_equal(expected, F.output_path(Pathname(dir), default: Pathname(default)))
            assert_equal(expected, F.output_path(Pathname(expected), default: nil))
            refute(::File.exist?(expected))
            refute(::File.directory?(::File.dirname(default)))
          end
        end

        def test_output_path_rejects_invalid_selected_defaults
          ::Dir.mktmpdir do |dir|
            [nil, false, "", " \t"].each do |default|
              [nil, dir].each do |value|
                error = assert_raises(Sumi::ArgumentError) { F.output_path(value, default:) }

                assert_match(/\AOutput default must be /, error.message)
              end
            end
          end
        end

        def test_path_expands_strings_and_pathlike_values
          expected = ::File.join(::Dir.pwd, "drawing.svg")

          ["drawing.svg", Pathname("drawing.svg")].each do |value|
            assert_equal(expected, F.path(value))
          end
        end

        def test_path_rejects_invalid_values_with_context
          wrong = Object.new.tap { it.define_singleton_method(:to_path) { false } }

          [nil, false, Object.new, wrong, "", " \t"].each do |value|
            error = assert_raises(Sumi::ArgumentError) { F.path(value, context: "Input path") }
            reason = value.is_a?(::String) ? "must be provided" : "must be a String or path-like object"

            assert_equal("Input path #{reason}", error.message)
          end
        end

        def test_path_wraps_conversion_errors
          broken = Object.new.tap { it.define_singleton_method(:to_path) { raise "broken path" } }
          error = assert_raises(Sumi::ArgumentError) { F.path(broken) }

          assert_equal("Path must be a String or path-like object: broken path", error.message)

          original = Sumi::ArgumentError.new("invalid source")
          rejected = Object.new.tap { it.define_singleton_method(:to_path) { raise original } }

          assert_same(original, assert_raises(Sumi::ArgumentError) { F.path(rejected) })
        end

        def test_qualify_adds_default_extension
          assert_equal("source.sumi", Function.qualify("source", "sumi"))
          assert_equal("source.rb", Function.qualify("source.rb", "sumi"))
        end

        def test_subext_replaces_and_removes_extensions
          assert_equal("icon.svg", Function.subext("svg", "icon.png"))
          assert_equal("icon", Function.subext("", "icon.png"))
          assert_equal(".bashrc.svg", Function.subext("svg", ".bashrc.bak"))
          assert_equal("dir.v1/foo.svg", Function.subext("svg", "dir.v1/foo"))
          assert_equal(".", Function.subext("svg", "."))
          assert_equal("..", Function.subext("svg", ".."))
        end

        def test_touch_creates_parent_directories
          ::Dir.mktmpdir do |dir|
            file = ::File.join(dir, "nested", "file.txt")

            assert_equal(file, Function.touch(file))
            assert(::File.exist?(file))
          end
        end

        def test_subext_works_standalone
          lib = ::File.expand_path("../../../lib", __dir__)
          out, err, status = ::Open3.capture3(
            ::RbConfig.ruby,
            "-I#{lib}",
            "-rsumi/function",
            "-e",
            "print Sumi::F.subext(\".svg\", \"drawing.txt\")"
          )

          assert_predicate(status, :success?, err)
          assert_equal("drawing.svg", out)
        end
      end
    end
  end
end
