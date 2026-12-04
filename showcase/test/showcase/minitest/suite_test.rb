# frozen_string_literal: true

require "fileutils"
require "tmpdir"

require_relative "../../test_helper"

require "sumi/showcase/minitest"

module Sumi
  module Showcase
    module Test
      class SuiteTest < Minitest::Test
        def test_suite_filters_hidden_and_library_scripts
          Dir.mktmpdir do |dir|
            executable(File.join(dir, "valid", "one.sumi"))
            executable(File.join(dir, "_hidden", "two.sumi"))
            executable(File.join(dir, "lib", "three.sumi"))
            executable(File.join(dir, "library", "four.sumi"))

            suite = Suite.new(dir)

            assert_equal(["valid"], suite.suites)
            assert_equal(["one"], suite.valids.map(&:name))
          end
        end

        def test_suite_groups_scripts_by_directory
          Dir.mktmpdir do |dir|
            executable(File.join(dir, "alpha", "one.sumi"))
            executable(File.join(dir, "beta", "two.sumi"))

            suite = Suite.new(dir)

            [
              %w[alpha beta],
              suite.suites.sort,
              ["one"],
              suite[:alpha].map(&:name),
              ["two"],
              suite["beta"].map(&:name),
              %w[one two],
              suite.valids.map(&:name)
            ].each_slice(2) { |expected, actual| assert_equal(expected, actual) }
          end
        end

        def test_suite_filters_relative_to_rootdir
          Dir.mktmpdir do |dir|
            root = File.join(dir, "lib", "showcase")
            executable(File.join(root, "valid", "one.sumi"))
            executable(File.join(root, "valid", "_helper.sumi"))
            executable(File.join(root, "_hidden", "two.sumi"))
            executable(File.join(root, "lib", "three.sumi"))
            executable(File.join(root, "library", "four.sumi"))

            suite = Suite.new(root)

            assert_equal(["valid"], suite.suites)
            assert_equal(["one"], suite.valids.map(&:name))
          end
        end

        private

        def executable(file)
          FileUtils.mkdir_p(File.dirname(file))
          File.write(file, "")
          File.chmod(0o755, file)
          file
        end
      end
    end
  end
end
