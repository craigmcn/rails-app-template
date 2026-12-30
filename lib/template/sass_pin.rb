# frozen_string_literal: true
# Applied by template.rb straight after js_package_manager.rb, so the pin goes
# through the package manager the app ends up on.

# Bootstrap 5.3 calls Sass's global built-ins (red(), mix(), unit()), which Sass
# 2.0 removed, and cssbundling-rails adds sass unpinned. Drop this once a
# Bootstrap release compiles under Sass 2.
after_bundle do
  # The stylesheet, not CSS: CSS defaults to bootstrap when the template runs
  # without the CLI, whatever --css rails new was given.
  next unless File.exist?("app/assets/stylesheets/application.bootstrap.scss") && File.exist?("package.json")

  # Yarn 4 refuses lockfile changes by default in CI; Yarn 1 ignores the variable.
  add, build = bun_app? ? [ "bun add", "bun run build:css" ] : [ "YARN_ENABLE_IMMUTABLE_INSTALLS=false yarn add", "yarn build:css" ]
  unless run("#{add} sass@^1", abort_on_failure: false)
    next note_for_end <<~MESSAGE, :warnings
      sass_pin.rb: couldn't pin sass to 1.x. Bootstrap 5.3 doesn't compile under
      Sass 2, so run `#{bun_app? ? "bun" : "yarn"} add sass@^1` before `bin/dev`.
    MESSAGE
  end

  # cssbundling's own install-time build ran under Sass 2 and failed, so
  # rebuild: the app gets its CSS, and a pin that stops working shows up here.
  if run(build, abort_on_failure: false)
    note_for_end <<~MESSAGE
      The Sass error printed while cssbundling-rails installed Bootstrap is
      expected: it built the CSS under Sass 2 before the template pinned sass
      to 1.x, and the rebuild after the pin succeeded.
    MESSAGE
  else
    note_for_end <<~MESSAGE, :warnings
      sass_pin.rb: `#{build}` failed even with sass pinned to 1.x, so this
      app's Bootstrap CSS doesn't build. See the Sass error above.
    MESSAGE
  end
end
