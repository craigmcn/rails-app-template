# frozen_string_literal: true
# Applied by template.rb straight after js_package_manager.rb, so the pin goes
# through the package manager the app ends up on.

# Bootstrap 5.3 calls Sass's global built-ins (red(), mix(), unit()), which Sass
# 2.0 removed, and cssbundling-rails adds sass unpinned. Drop this once a
# Bootstrap release compiles under Sass 2.
after_bundle do
  next unless CSS == "bootstrap" && File.exist?("package.json")

  # Yarn 4 refuses lockfile changes by default in CI; Yarn 1 ignores the variable.
  add = bun_app? ? "bun add" : "YARN_ENABLE_IMMUTABLE_INSTALLS=false yarn add"
  next if run("#{add} sass@^1", abort_on_failure: false)

  note_for_end <<~MESSAGE, :warnings
    sass_pin.rb: couldn't pin sass to 1.x. Bootstrap 5.3 doesn't compile under
    Sass 2, so run `#{bun_app? ? "bun" : "yarn"} add sass@^1` before `bin/dev`.
  MESSAGE
end
