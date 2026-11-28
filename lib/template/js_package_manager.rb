# frozen_string_literal: true
# Applied by template.rb first among the after_bundle modules, so later ones
# (ci_workflow.rb's Yarn wiring, rubocop.rb) see a single package manager.

# cssbundling-rails switches to Bun whenever bun is on PATH and any lockfile
# exists, yarn.lock included: after jsbundling's yarn.lock it installs with Bun,
# and even after its own `yarn add` it writes `bun run` scripts. Only
# --javascript=bun is a Bun app, so put the rest back on Yarn.
after_bundle do
  next if ENV.fetch("SCAFFOLD_JAVASCRIPT", "esbuild") == "bun" || !File.exist?("package.json")

  %w[package.json Procfile.dev].select { |file| File.exist?(file) }.each do |file|
    gsub_file(file, /\bbun run /) { "yarn " }
    gsub_file(file, /\bbunx /) { "npx " }
  end
  # The gems' css:build/javascript:build tasks pick Bun the same way at run
  # time, so on a machine with Bun the first test run recreates a lockfile.
  if File.exist?(".gitignore")
    append_to_file ".gitignore", "\n# Not a Bun app: Bun recreates these locally when it's installed.\n/bun.lock\n/bun.lockb\n"
  end
  if system("command -v bun > /dev/null 2>&1")
    note_for_end <<~MESSAGE
      Bun is installed here, so cssbundling-rails/jsbundling-rails build this
      app's assets with Bun on this machine and leave a bun.lock(b) behind.
      This is a Yarn app (its CI uses Yarn), so those lockfiles are gitignored.
    MESSAGE
  end

  bun_lockfiles = %w[bun.lock bun.lockb].select { |file| File.exist?(file) }
  next if bun_lockfiles.empty?

  bun_lockfiles.each { |file| remove_file file }
  # bun add already wrote the CSS packages into package.json; this records them
  # in yarn.lock. Yarn 4 refuses lockfile changes by default in CI (public PRs),
  # and Yarn 1 ignores the variable.
  run "YARN_ENABLE_IMMUTABLE_INSTALLS=false yarn install"
end
