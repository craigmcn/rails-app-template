# frozen_string_literal: true
# Applied by template.rb first among the after_bundle modules, so later ones
# (ci_workflow.rb's Yarn wiring, rubocop.rb) see a single package manager.

# cssbundling-rails switches to Bun whenever bun is on PATH and any lockfile
# exists, yarn.lock included: after jsbundling's yarn.lock it installs with Bun,
# and even after its own `yarn add` it writes `bun run` scripts. Only
# --javascript=bun is a Bun app, so put the rest back on Yarn.
after_bundle do
  next if bun_app? || !File.exist?("package.json")

  %w[package.json Procfile.dev].select { |file| File.exist?(file) }.each do |file|
    gsub_file(file, /\bbun run /) { "yarn " }
    gsub_file(file, /\bbunx /) { "npx " }
  end
  # cssbundling's css:build picks Bun the same way at run time (and jsbundling's
  # javascript:build once a bun.lockb exists), so a test run recreates a lockfile.
  if File.exist?(".gitignore")
    append_to_file ".gitignore", "\n# Not a Bun app: Bun recreates these locally when it's installed.\n/bun.lock\n/bun.lockb\n"
  end
  if system("command -v bun > /dev/null 2>&1")
    note_for_end <<~MESSAGE
      Bun is installed here, so cssbundling-rails builds this app's CSS with Bun
      on this machine (jsbundling-rails its JavaScript too, once a bun.lockb
      exists) and leaves a Bun lockfile behind. This is a Yarn app (its CI uses
      Yarn), so those lockfiles are gitignored.
    MESSAGE
  end

  bun_lockfiles = %w[bun.lock bun.lockb].select { |file| File.exist?(file) }
  next if bun_lockfiles.empty?

  bun_lockfiles.each { |file| remove_file file }
  # bun add already wrote the CSS packages into package.json; this records them
  # in yarn.lock. Yarn 4 refuses lockfile changes by default in CI (public PRs),
  # and Yarn 1 ignores the variable.
  next if run("YARN_ENABLE_IMMUTABLE_INSTALLS=false yarn install", abort_on_failure: false)

  note_for_end <<~MESSAGE, :warnings
    js_package_manager.rb: `yarn install` failed after Bun installed the CSS
    packages, so yarn.lock doesn't list them and the app's CI will fail at
    `yarn install --immutable`. Run `yarn install` and commit yarn.lock.
  MESSAGE
end
