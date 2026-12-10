# frozen_string_literal: true

version = File.read(File.expand_path("../VERSION", __dir__)).strip

Gem::Specification.new do |s|
  s.name = "sumi-geometry"
  s.author = "Recai Oktaş"
  s.email = "roktas@gmail.com"
  s.license = "GPL-3.0-or-later"
  s.version = version
  s.summary = "Geometry values and operations for Sumi drawings."
  s.description = "Models the points, lines, shapes, and transforms used by the DSL."
  s.homepage = "https://sumi.alef.tr"
  s.files = Dir.chdir(__dir__) { Dir["CHANGELOG.md", "LICENSE", "README.md", "lib/**/*"].select { File.file?(it) } }
  s.required_ruby_version = ">= 4.0.0"
  s.metadata["changelog_uri"] = "https://github.com/roktas/sumi/blob/main/CHANGELOG.md"
  s.metadata["source_code_uri"] = "https://github.com/roktas/sumi/tree/main/geometry"
  s.metadata["bug_tracker_uri"] = "https://github.com/roktas/sumi/issues"
  s.metadata["rubygems_mfa_required"] = "true"

  s.add_dependency("sumi-function", version)
end
