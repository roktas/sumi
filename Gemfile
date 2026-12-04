# frozen_string_literal: true

source "https://rubygems.org"

ruby ">= 4.0.0"

group :sumi do
  gem "sumi-appendix", path: "appendix"
  gem "sumi-derender", path: "derender"
  gem "sumi-function", path: "function"
  gem "sumi-geometry", path: "geometry"
  gem "sumi-graphics", path: "graphics"
  gem "sumi-showcase", path: "showcase"
  gem "sumi-standard", path: "standard"
  gem "sumi-sundries", path: "sundries"

  gem "sumie", path: "toplevel", require: "sumi"
end

group :test, :development do
  gem "bigdecimal"
  gem "cairo"
  gem "hexapdf", "~> 1.5"
  gem "minitest", "~> 5.27"
  gem "minitest-focus", "~> 1.4"
  gem "minitest-reporters", "~> 1.7"
  gem "rake"
  gem "rsvg2", ">= 4.3.6"
  gem "simplecov", "~> 0.22"
  gem "simplecov_json_formatter"
end

group :development do
  gem "irb"
  gem "rubocop-md"
  gem "rubocop-packaging"
  gem "rubocop-rake"
  gem "rubocop-rubyfmt", "0.1.1"
  gem "yard", "~> 0.9"
end
