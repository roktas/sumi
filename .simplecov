# frozen_string_literal: true

root = File.expand_path(__dir__)
project = File.basename(Dir.pwd)
suite = ARGV.any? { |arg| arg.end_with?("integration_test.rb") } ? "integration" : "test"
components = %w[
  appendix
  derender
  function
  geometry
  graphics
  showcase
  standard
  sundries
  toplevel
].freeze
tracked_glob = "{Rakefile,{#{components.join(",")}}/lib/**/*.rb}"
tracked_files = Dir[File.join(root, tracked_glob)]

SimpleCov.root(root)
SimpleCov.coverage_dir(File.join(root, ".local/var/ruby/coverage"))
SimpleCov.command_name("#{project}:#{suite}")
SimpleCov.at_exit do
  result = SimpleCov.result
  missing = tracked_files - result.files.map(&:filename)
  raise "Coverage result is missing tracked files:\n#{missing.join("\n")}" unless missing.empty?

  result.format!
end

SimpleCov.configure do
  enable_coverage(:branch)
  cover(tracked_glob)
  source_in_json(false)

  group("Appendix", File.join(root, "appendix/lib"))
  group("Build", File.join(root, "Rakefile"))
  group("Derender", File.join(root, "derender/lib"))
  group("Function", File.join(root, "function/lib"))
  group("Geometry", File.join(root, "geometry/lib"))
  group("Graphics", File.join(root, "graphics/lib"))
  group("Showcase", File.join(root, "showcase/lib"))
  group("Standard", File.join(root, "standard/lib"))
  group("Sundries", File.join(root, "sundries/lib"))
  group("Toplevel", File.join(root, "toplevel/lib"))
end
