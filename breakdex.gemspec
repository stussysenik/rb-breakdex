# frozen_string_literal: true

require_relative "lib/breakdex/version"

Gem::Specification.new do |spec|
  spec.name = "breakdex"
  spec.version = Breakdex::VERSION
  spec.authors = ["stussysenik"]
  spec.summary = "Architecture DSL for the Breakdex system"
  spec.description = "A Ruby DSL that models the Breakdex breakdancing practice engine — " \
                     "clusters, dependencies, blast radius, and contracts."
  spec.homepage = "https://github.com/stussysenik/breakdex-flutter"
  spec.license = "ISC"
  spec.required_ruby_version = ">= 3.0"

  spec.files = Dir["lib/**/*.rb", "bin/*", "LICENSE", "README.md"]
  spec.bindir = "bin"
  spec.executables = ["breakdex"]

  spec.add_dependency "thor", "~> 1.3"

  spec.metadata["homepage_uri"] = spec.homepage
end
