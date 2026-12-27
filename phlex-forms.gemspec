# frozen_string_literal: true

require_relative "lib/phlex_forms/version"

Gem::Specification.new do |s|
  s.name = "phlex-forms"
  s.version = PhlexForms::VERSION
  s.licenses = ["MIT"]
  s.summary = "A model-bound, DaisyUI-styled form builder for Phlex"
  s.description = "phlex-forms gives Phlex apps a clean form builder: Form(model:) { |f| f.field :email } " \
                  "renders label + input + error/hint in one call, with type and required inferred from the model. " \
                  "Built on daisyui, it fixes what Rails and Phlex form builders get wrong about model binding, " \
                  "nested attributes, and DaisyUI styling."
  s.authors = ["Mikael Henriksson"]
  s.email = "mikael@zoolutions.llc"
  # Use `git ls-files` when packaging from a checkout; fall back to a Dir glob
  # when there is no .git. Both paths MUST ship the same prefixes — app/ and
  # config/ carry the Stimulus controllers (app/javascript) and importmap +
  # locale config, so omitting them would publish a broken gem.
  s.files = begin
    files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
      ls.readlines("\x0", chomp: true).select do |f|
        f.start_with?("exe/", "lib/", "app/", "config/") ||
          f == "CHANGELOG.md" || f == "LICENSE.txt" || f == "README.md"
      end
    end
    files.empty? ? raise(Errno::ENOENT) : files
  rescue Errno::ENOENT
    Dir[
      "exe/*", "lib/**/*.rb", "app/**/*", "config/**/*",
      "CHANGELOG.md", "LICENSE.txt", "README.md"
    ].select { |f| File.file?(f) }
  end
  s.bindir = "exe"
  s.executables = s.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  s.homepage = "https://github.com/zoolutions/phlex-forms"
  s.metadata = {
    "source_code_uri" => "https://github.com/zoolutions/phlex-forms",
    "changelog_uri" => "https://github.com/zoolutions/phlex-forms/blob/main/CHANGELOG.md",
    "bug_tracker_uri" => "https://github.com/zoolutions/phlex-forms/issues",
    "rubygems_mfa_required" => "true"
  }

  s.required_ruby_version = ">= 3.4"

  s.add_dependency "activesupport", ">= 7.0", "< 9"
  s.add_dependency "daisyui", ">= 2.3", "< 3"
  s.add_dependency "glyphs", ">= 1.0", "< 2"
  s.add_dependency "phlex", ">= 2.4.4", "< 4"
  s.add_dependency "zeitwerk", "~> 2.6"

  # NOTE: `daisyui` is a hard dependency: the daisy theme is the default, and
  # every component merges classes through DaisyUI::ClassMerge (later conflicting
  # classes win). The Plain theme still renders bare semantic HTML.

  # NOTE: `glyphs` ships as a dependency so `PhlexForms::Configuration
  # .glyphs_renderer` works out of the box, but it is NOT the default renderer:
  # rails_icons resolves SVGs from the host app's asset tree, so the default is a
  # self-contained inline SVG and glyphs is opt-in via PhlexForms.configure.
  # No tailwind_merge dependency: DaisyUI::ClassMerge (a port of tailwind_merge
  # with daisyUI's modifier groups) resolves class conflicts.
end
