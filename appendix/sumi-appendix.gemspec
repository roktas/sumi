# frozen_string_literal: true

version = File.read(File.expand_path("../VERSION", __dir__)).strip

Gem::Specification.new do |s|
  s.name = "sumi-appendix"
  s.author = "Recai Oktaş"
  s.email = "roktas@gmail.com"
  s.license = "GPL-3.0-or-later"
  s.version = version
  s.summary = "Development extras for the Sumi SVG DSL."
  s.description = "Packages the Sumi agent skill and RuboCop rules for readable .sumi source."
  s.homepage = "https://sumi.alef.tr"
  s.files = Dir.chdir(__dir__) do
    Dir["CHANGELOG.md", "LICENSE", "README.md", "agents/**/*", "lib/**/*", "rubocop/**/*"].select { File.file?(it) }
  end
  s.required_ruby_version = ">= 4.0.0"
  s.metadata["changelog_uri"] = "https://github.com/roktas/sumi/blob/main/CHANGELOG.md"
  s.metadata["source_code_uri"] = "https://github.com/roktas/sumi/tree/main/appendix"
  s.metadata["bug_tracker_uri"] = "https://github.com/roktas/sumi/issues"
  s.metadata["rubygems_mfa_required"] = "true"
  s.metadata["default_lint_roller_plugin"] = "RuboCop::Sumi::Plugin"
  s.metadata["sumi_skill_path"] = "agents/skills/sumi"

  s.add_dependency("lint_roller", "~> 1.1")
  s.add_dependency("rubocop", ">= 1.72.2", "< 2.0")
end
