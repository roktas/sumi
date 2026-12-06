# frozen_string_literal: true

require "lint_roller"

require_relative "../../sumi/appendix"

# RuboCop integration shipped with Sumi Appendix.
module RuboCop
  # Sumi DSL integration for RuboCop.
  module Sumi
    # Connects Sumi's `.sumi` rules to RuboCop's plugin system.
    class Plugin < LintRoller::Plugin
      # Describes this plugin to lint_roller.
      # @return [LintRoller::About] plugin metadata
      def about
        LintRoller::About.new(
          name: "sumi-appendix",
          version: ::Sumi::Appendix::VERSION,
          homepage: "https://sumi.alef.tr",
          description: "RuboCop rules for the Sumi SVG DSL"
        )
      end

      # Reports whether this plugin supports the requested lint engine.
      # @param context [LintRoller::Context] lint engine context
      # @return [Boolean] true for RuboCop
      def supported?(context) = context.engine == :rubocop

      # Returns the RuboCop configuration bundled with this gem.
      # @param _context [LintRoller::Context] lint engine context
      # @return [LintRoller::Rules] path-backed RuboCop rules
      def rules(_context)
        LintRoller::Rules.new(
          type: :path,
          config_format: :rubocop,
          value: File.expand_path("../../../rubocop/config/default.yml", __dir__)
        )
      end
    end
  end
end
