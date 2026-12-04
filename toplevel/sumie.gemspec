# frozen_string_literal: true

version = File.read(File.expand_path("../VERSION", __dir__)).strip

Gem::Specification.new do |s|
  s.name = "sumie"
  s.author = "Recai Oktaş"
  s.email = "roktas@gmail.com"
  s.license = "GPL-3.0-or-later"
  s.version = version
  s.summary = "Ruby toolkit for creating SVG."
  s.description = "Loads the complete Sumi API and runs .sumi scripts."
  s.homepage = "https://sumi.alef.tr"
  s.files = Dir.chdir(__dir__) { Dir["CHANGELOG.md", "LICENSE", "README.md", "lib/**/*"].select { File.file?(it) } }
  s.executables = %w[sumi]
  s.required_ruby_version = ">= 4.0.0"
  s.metadata["changelog_uri"] = "https://github.com/roktas/sumi/blob/main/CHANGELOG.md"
  s.metadata["source_code_uri"] = "https://github.com/roktas/sumi/tree/main/toplevel"
  s.metadata["bug_tracker_uri"] = "https://github.com/roktas/sumi/issues"
  s.metadata["rubygems_mfa_required"] = "true"

  s.add_dependency("sumi-appendix", version)
  s.add_dependency("sumi-derender", version)
  s.add_dependency("sumi-function", version)
  s.add_dependency("sumi-geometry", version)
  s.add_dependency("sumi-graphics", version)
  s.add_dependency("sumi-standard", version)
  s.add_dependency("sumi-sundries", version)
end
