# frozen_string_literal: true

require_relative "../test_helper"

module Sumi
  module Function
    module Color
      class ColorTest < Minitest::Test
        def test_color_helpers_wrap_ansi_sequences
          [
            ["\e[1m\e[38;5;81mok\e[0m", Function.blue("ok")],
            ["\e[1m\e[38;5;51mok\e[0m", Function.cyan("ok")],
            ["\e[1m\e[38;5;35mok\e[0m", Function.green("ok")],
            ["\e[1m\e[38;5;200mok\e[0m", Function.magenta("ok")],
            ["\e[1m\e[38;5;197mok\e[0m", Function.red("ok")],
            ["\e[1m\e[38;5;227mok\e[0m", Function.yellow("ok")],
            ["\e[1mok\e[0m", Function.bold("ok")],
            ["\e[1m\e[2mok\e[0m", Function.dim("ok")]
          ].each do |expected, actual|
            assert_equal(expected, actual)
          end
        end
      end
    end
  end
end
