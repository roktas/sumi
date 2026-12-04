# frozen_string_literal: true

version = File.read(File.expand_path("../VERSION", __dir__)).strip

Gem::Specification.new do |s|
  s.name = "sumi-derender"
  s.author = "Recai Oktaş"
  s.email = "roktas@gmail.com"
  s.license = "GPL-3.0-or-later"
  s.version = version
  s.summary = "SVG-to-Sumi source conversion."
  s.description = "Converts SVG or XML trees into Sumi DSL source."
  s.homepage = "https://sumi.alef.tr"
  s.files = Dir.chdir(__dir__) { Dir["CHANGELOG.md", "LICENSE", "README.md", "lib/**/*"].select { File.file?(it) } }
  s.executables = ["imus"]
  s.required_ruby_version = ">= 4.0.0"
  s.metadata["changelog_uri"] = "https://github.com/roktas/sumi/blob/main/CHANGELOG.md"
  s.metadata["source_code_uri"] = "https://github.com/roktas/sumi/tree/main/derender"
  s.metadata["bug_tracker_uri"] = "https://github.com/roktas/sumi/issues"
  s.metadata["rubygems_mfa_required"] = "true"

  s.add_dependency("sumi-function", version)
  s.add_dependency("sumi-graphics", version)

  s.add_dependency("css_parser", "~> 1.21")
  s.add_dependency("nokogiri", "~> 1.18")
  s.add_dependency("rufo", "~> 0.18")
end
