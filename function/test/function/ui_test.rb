# frozen_string_literal: true

require_relative "../test_helper"

module Sumi
  module Function
    module UI
      class UITest < Minitest::Test
        def test_mayok_reports_when_not_silent
          silent = ENV.fetch("SILENT", nil)
          ENV.delete("SILENT")

          out, err = capture_io { Function.mayok("ready") }

          assert_empty(out)
          assert_includes(err, "ready")
        ensure
          ENV["SILENT"] = silent
        end

        def test_mayok_skips_when_silent
          silent = ENV.fetch("SILENT", nil)
          ENV["SILENT"] = "1"

          out, err = capture_io { Function.mayok("ready") }

          assert_empty(out)
          assert_empty(err)
        ensure
          ENV["SILENT"] = silent
        end

        def test_do_ok_and_notok_report_styled_messages
          [
            [:do, "step", "···"],
            [:ok, "done", "✓"],
            [:notok, "fail", "✗"]
          ].each do |method, message, marker|
            out, err = capture_io { Function.public_send(method, message) }

            assert_empty(out)
            assert_includes(err, marker)
            assert_includes(err, message)
          end
        end

        def test_ui_reports_status_and_returns_value
          result = nil

          out, err = capture_io do
            result = Function.ui("build") { :done }
          end

          assert_equal(:done, result)
          assert_empty(out)
          assert_includes(err, "✓")
          assert_includes(err, "build")
        end

        def test_ui_reports_notok_for_falsy_values
          [false, nil].each do |value|
            result = :unset
            out, err = capture_io do
              result = Function.ui("build") { value }
            end

            value.nil? ? assert_nil(result) : assert_equal(value, result)
            assert_empty(out)
            assert_includes(err, "✗")
            assert_includes(err, "build")
          end
        end
      end
    end
  end
end
