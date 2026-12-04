# frozen_string_literal: true

version = File.read(File.expand_path("../VERSION", __dir__)).strip

Gem::Specification.new do |s|
  s.name = "sumi-showcase"
  s.author = "Recai Oktaş"
  s.email = "roktas@gmail.com"
  s.license = "GPL-3.0-or-later"
  s.version = version
  s.summary = "Executable examples and user documentation for Sumi."
  s.description = "Packages tested .sumi examples and documentation site support."
  s.homepage = "https://sumi.alef.tr"
  s.files = Dir.chdir(__dir__) do
    Dir["CHANGELOG.md", "LICENSE", "README.md", "srv/**/*", "lib/**/*"].select { File.file?(it) }
  end
  s.required_ruby_version = ">= 4.0.0"
  s.metadata["changelog_uri"] = "https://github.com/roktas/sumi/blob/main/CHANGELOG.md"
  s.metadata["source_code_uri"] = "https://github.com/roktas/sumi/tree/main/showcase"
  s.metadata["bug_tracker_uri"] = "https://github.com/roktas/sumi/issues"
  s.metadata["rubygems_mfa_required"] = "true"

  s.add_dependency("sumie", version)
end
