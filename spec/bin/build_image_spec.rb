# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe "bin/build-image" do
  around do |example|
    Dir.mktmpdir("aolv builder spec ") do |directory|
      @directory = directory
      example.run
    end
  end

  before do
    @core = File.join(@directory, "hitobito")
    @wagon = File.join(@directory, "hitobito_aolv")
    @temporary = File.join(@directory, "temporary")
    @docker_log = File.join(@directory, "docker.json")
    @environment = {
      "GIT_CONFIG_GLOBAL" => File::NULL,
      "GIT_CONFIG_NOSYSTEM" => "1",
      "GIT_AUTHOR_NAME" => "Builder spec",
      "GIT_AUTHOR_EMAIL" => "builder@example.test",
      "GIT_COMMITTER_NAME" => "Builder spec",
      "GIT_COMMITTER_EMAIL" => "builder@example.test",
      "CORE_DOCKERFILE_PATCH" => nil,
      "DOCKER_BUILD_STATUS" => nil,
      "DOCKER_IMAGE_ID" => nil,
      "DOCKER_LOG" => @docker_log,
      "TMPDIR" => @temporary
    }
    @core_commit = create_repository(@core, "Dockerfile" => "FROM scratch\n")
    @version_path = "lib/hitobito_aolv/version.rb"
    @wagon_commit = create_repository(@wagon,
      "README.md" => "Committed wagon\n",
      @version_path => "module HitobitoAolv\n  VERSION = \"2.11.21\"\nend\n")
    git(@core, "tag", "test-core")
    git(@wagon, "tag", "test-wagon")
    File.write(File.join(@core, "Dockerfile"), "Uncommitted core\n")
    File.write(File.join(@wagon, "README.md"), "Uncommitted wagon\n")
    File.write(File.join(@wagon, "private.txt"), "Untracked fixture\n")

    @builder = File.join(@wagon, "bin", "build-image")
    FileUtils.mkdir_p([File.dirname(@builder), @temporary])
    FileUtils.cp(File.expand_path("../../bin/build-image", __dir__), @builder)
    install_docker_stub
    @environment.merge!(
      "CORE_COMMIT" => "test-core",
      "AOLV_COMMIT" => "test-wagon",
      "IMAGE_TAG" => "example.test/aolv:spec"
    )
  end

  it "exports only the pinned committed sources and labels the chosen local image" do
    stdout, stderr, status = build

    expect(status.success?).to be(true), stderr
    expect(stdout).to eq("sha256:#{"a" * 64}\n")
    log = JSON.parse(File.read(@docker_log))
    expect(log.fetch("dockerfile")).to eq("FROM scratch\n")
    expect(log.fetch("wagon_readme")).to eq("Committed wagon\n")
    expect(log.fetch("private_file")).to be(false)
    expect(log.fetch("readable_sources")).to be(true)
    expect(log.fetch("arguments")).to include(
      "linux/amd64", "org.hitobito.aolv.core-commit=#{@core_commit}",
      "org.hitobito.aolv.wagon-commit=#{@wagon_commit}", "example.test/aolv:spec"
    )
    expect(File.exist?(log.fetch("context"))).to be(false)
    expect(File.exist?("#{@docker_log}.inspect")).to be(false)
  end

  it "applies a relative Dockerfile patch from another working directory" do
    patch_directory = File.join(@directory, "patches with spaces")
    temporary = File.join(@wagon, "tmp")
    FileUtils.mkdir_p([patch_directory, temporary])
    File.write(File.join(patch_directory, "runtime.patch"), <<~PATCH)
      diff --git a/Dockerfile b/Dockerfile
      --- a/Dockerfile
      +++ b/Dockerfile
      @@ -1 +1,2 @@
       FROM scratch
      +# Patched fixture
    PATCH

    stdout, stderr, status = build(
      "CORE_DOCKERFILE_PATCH" => "patches with spaces/runtime.patch", "TMPDIR" => temporary
    )

    expect(status.success?).to be(true), stderr
    expect(stdout).to start_with("sha256:")
    expect(JSON.parse(File.read(@docker_log)).fetch("dockerfile")).to include("# Patched fixture")
    expect(JSON.parse(File.read(@docker_log)).fetch("readable_sources")).to be(true)
    expect(File.read(File.join(@core, "Dockerfile"))).to eq("Uncommitted core\n")
    expect(Dir.children(temporary)).to be_empty
  end

  it "keeps patched migration files readable by the non-root runtime user" do
    migration_path = "db/migrate/20251118111642_example.rb"
    FileUtils.mkdir_p(File.join(@core, "db/migrate"))
    File.write(File.join(@core, migration_path), "class OriginalMigration\nend\n")
    git(@core, "add", migration_path)
    git(@core, "commit", "--quiet", "-m", "Add migration fixture")
    core_commit = git(@core, "rev-parse", "HEAD").strip
    patch = File.join(@directory, "migration.patch")
    File.write(patch, <<~PATCH)
      diff --git a/#{migration_path} b/#{migration_path}
      --- a/#{migration_path}
      +++ b/#{migration_path}
      @@ -1,2 +1,2 @@
      -class OriginalMigration
      +class PatchedMigration
       end
    PATCH

    _stdout, stderr, status = build(
      "CORE_COMMIT" => core_commit, "CORE_DOCKERFILE_PATCH" => patch
    )

    expect(status.success?).to be(true), stderr
    expect(JSON.parse(File.read(@docker_log)).fetch("readable_sources")).to be(true)
    expect(File.read(File.join(@core, migration_path))).to eq("class OriginalMigration\nend\n")
    expect(Dir.children(@temporary)).to be_empty
  end

  it "refuses an unknown source revision before invoking Docker" do
    stdout, stderr, status = build("CORE_COMMIT" => "missing-source-revision")

    expect(status.success?).to be(false)
    expect(stderr).to include("fatal:")
    expect(stdout).to be_empty
    expect(File.exist?(@docker_log)).to be(false)
    expect(Dir.children(@temporary)).to be_empty
  end

  it "rejects unexpected arguments instead of starting a build" do
    stdout, stderr, status = build({}, "--unexpected")

    expect(status.exitstatus).to eq(2)
    expect(stderr).to include("unexpected arguments")
    expect(stdout).to be_empty
    expect(File.exist?(@docker_log)).to be(false)
  end

  it "refuses an incompatible patch and removes the exported context" do
    patch = File.join(@directory, "invalid.patch")
    File.write(patch, "Not a patch\n")

    stdout, stderr, status = build("CORE_DOCKERFILE_PATCH" => patch)

    expect(status.success?).to be(false)
    expect(stderr).to include("error:")
    expect(stdout).to be_empty
    expect(File.exist?(@docker_log)).to be(false)
    expect(Dir.children(@temporary)).to be_empty
  end

  it "propagates Docker build failures without inspecting or printing an image ID" do
    stdout, stderr, status = build("DOCKER_BUILD_STATUS" => "23")

    expect(status.exitstatus).to eq(23)
    expect(stderr).to include("Synthetic Docker build")
    expect(stdout).to be_empty
    expect(File.exist?("#{@docker_log}.inspect")).to be(false)
    expect(Dir.children(@temporary)).to be_empty
  end

  it "rejects an invalid image ID and removes the exported context" do
    stdout, stderr, status = build("DOCKER_IMAGE_ID" => "not-an-image-id")

    expect(status.success?).to be(false)
    expect(stderr).to include("invalid image ID")
    expect(stdout).to be_empty
    expect(Dir.children(@temporary)).to be_empty
  end

  describe "bin/release-image" do
    before do
      File.write(File.join(@core, "Dockerfile"), "FROM scratch\n")
      File.write(File.join(@wagon, "README.md"), "Committed wagon\n")
      git(@core, "tag", "2.11.21")
      git(@core, "remote", "add", "origin", @core)
      @remote = File.join(@directory, "wagon-remote.git")
      git(@directory, "init", "--bare", "--quiet", @remote)
      git(@wagon, "remote", "add", "origin", @remote)
      @release = File.join(@wagon, "bin", "release-image")
      source = File.expand_path("../../bin/release-image", __dir__)
      FileUtils.cp(source, @release)
      @release_tag = "aolv-core-2.11.21-#{@wagon_commit[0, 12]}"
      @image_tag = "example.test/aolv:2.11.21-#{@wagon_commit[0, 12]}"
      @environment.merge!(
        "AOLV_COMMIT" => nil, "CORE_COMMIT" => nil, "IMAGE_TAG" => nil,
        "IMAGE_REPOSITORY" => "example.test/aolv", "DOCKER_VERIFY_STATUS" => nil,
        "DOCKER_PUSH_STATUS" => nil, "DOCKER_PUSH_DIGEST" => nil,
        "DOCKER_METADATA" => nil
      )
    end

    it "builds and checks the pinned image before recording an annotated release tag" do
      stdout, stderr, status = release

      expect(status.success?).to be(true), stderr
      expect(stdout).to eq("#{@image_tag}\n")
      expect(git(@wagon, "rev-parse", "#{@release_tag}^{commit}").strip).to eq(@wagon_commit)
      notes = git(@wagon, "for-each-ref", "--format=%(contents)", "refs/tags/#{@release_tag}")
      expect(notes).to include(
        "Core-Commit: #{@core_commit}", "Wagon-Commit: #{@wagon_commit}",
        "Image-Tag: #{@image_tag}", "Image-ID: sha256:#{"a" * 64}"
      )
      verification = docker_commands.find { |command| command.fetch("arguments").first == "run" }
      expect(verification.fetch("arguments")).to include(
        "--rm", "--network", "none", "linux/amd64", "RAILS_DB_ADAPTER=nulldb",
        "AOLV_RELEASE_VERSION=2.11.21", "sha256:#{"a" * 64}"
      )
      expect(verification.fetch("stdin")).to include(
        "bundle check", "rails runner", "Aolv::Person", "HitobitoAolv::VERSION",
        "HitobitoAolv::Wagon.instance.version", "File.readable?",
        "db/migrate/*.rb", "vendor/wagons/*/db/migrate/*.rb"
      )
      expect(git(@wagon, "ls-remote", "origin", "refs/tags/#{@release_tag}")).to be_empty
      expect(docker_commands.none? { |command|
        command.fetch("arguments").first == "push"
      }).to be(true)
    end

    it "publishes the verified image and Git tag and prints the digest from that push" do
      stdout, stderr, status = release({}, "--publish")

      expect(status.success?).to be(true), stderr
      expect(stdout).to eq("example.test/aolv@sha256:#{"c" * 64}\n")
      expect(git(@wagon, "ls-remote", "origin", "refs/tags/#{@release_tag}")).to start_with(
        git(@wagon, "rev-parse", "refs/tags/#{@release_tag}").strip
      )
      commands = docker_commands.map { |command| command.fetch("arguments") }
      expect(commands).to include(["image", "tag", "sha256:#{"a" * 64}", @image_tag])
      expect(commands.index { |arguments| arguments.first == "run" }).to be <
        commands.index(["push", @image_tag])
    end

    it "fetches the requested core tag without changing the checked-out core revision" do
      remote = File.join(@directory, "core-remote.git")
      git(@directory, "clone", "--bare", "--quiet", @core, remote)
      git(@core, "remote", "set-url", "origin", remote)
      git(@core, "tag", "--delete", "2.11.21")

      _stdout, stderr, status = release

      expect(status.success?).to be(true), stderr
      expect(git(@core, "rev-parse", "refs/tags/2.11.21").strip).to eq(@core_commit)
      expect(git(@core, "rev-parse", "HEAD").strip).to eq(@core_commit)
    end

    it "does not tag or publish an image that fails verification" do
      stdout, stderr, status = release({"DOCKER_VERIFY_STATUS" => "17"}, "--publish")

      expect(status.exitstatus).to eq(17)
      expect(stderr).to include("Synthetic image verification")
      expect(stdout).to be_empty
      expect(git(@wagon, "tag", "--list", @release_tag)).to be_empty
      expect(docker_commands.none? { |command|
        command.fetch("arguments").first == "push"
      }).to be(true)
    end

    it "rejects image metadata that does not match the selected sources and platform" do
      stdout, stderr, status = release("DOCKER_METADATA" => "linux/arm64|wrong-core|wrong-wagon")

      expect(status.success?).to be(false)
      expect(stderr).to include("image metadata")
      expect(stdout).to be_empty
      expect(git(@wagon, "tag", "--list", @release_tag)).to be_empty
      expect(docker_commands.none? { |command|
        command.fetch("arguments").first == "run"
      }).to be(true)
    end

    it "reuses the recorded image after a failed push instead of rebuilding a release" do
      stdout, stderr, status = release({"DOCKER_PUSH_STATUS" => "19"}, "--publish")

      expect(status.exitstatus).to eq(19)
      expect(stderr).to include("Synthetic push failure")
      expect(stdout).to be_empty
      expect(git(@wagon, "ls-remote", "origin", "refs/tags/#{@release_tag}")).to be_empty
      tag_object = git(@wagon, "rev-parse", "refs/tags/#{@release_tag}")

      stdout, stderr, status = release({}, "--publish")

      expect(status.success?).to be(true), stderr
      expect(stdout).to eq("example.test/aolv@sha256:#{"c" * 64}\n")
      expect(git(@wagon, "rev-parse", "refs/tags/#{@release_tag}")).to eq(tag_object)
      expect(docker_commands.count { |command|
        command.fetch("arguments").first == "build"
      }).to eq(1)
      expect(docker_commands.count { |command| command.fetch("arguments").first == "run" }).to eq(2)
    end

    it "does not publish the Git tag or print success when the registry digest is missing" do
      stdout, stderr, status = release({"DOCKER_PUSH_DIGEST" => "invalid-digest"}, "--publish")

      expect(status.success?).to be(false)
      expect(stderr).to include("registry digest")
      expect(stdout).to be_empty
      expect(git(@wagon, "ls-remote", "origin", "refs/tags/#{@release_tag}")).to be_empty
    end

    it "can retry a failed Git tag push without rebuilding or reporting premature success" do
      hook = File.join(@remote, "hooks", "pre-receive")
      File.write(hook, "#!/bin/sh\necho 'Synthetic Git push failure' >&2\nexit 1\n")
      FileUtils.chmod(0o755, hook)

      stdout, stderr, status = release({}, "--publish")

      expect(status.success?).to be(false)
      expect(stderr).to include("Synthetic Git push failure")
      expect(stdout).to be_empty
      expect(git(@wagon, "ls-remote", "origin", "refs/tags/#{@release_tag}")).to be_empty
      FileUtils.rm(hook)

      stdout, stderr, status = release({}, "--publish")

      expect(status.success?).to be(true), stderr
      expect(stdout).to eq("example.test/aolv@sha256:#{"c" * 64}\n")
      builds = docker_commands.count { |command| command.fetch("arguments").first == "build" }
      expect(builds).to eq(1)
    end

    it "refuses to overwrite a pre-existing non-release Git tag" do
      git(@wagon, "tag", @release_tag)

      stdout, stderr, status = release

      expect(status.success?).to be(false)
      expect(stderr).to include("annotated release tag")
      expect(stdout).to be_empty
      expect(File.exist?(@docker_log)).to be(false)
    end

    it "refuses to reuse a release with a different Dockerfile patch" do
      _stdout, stderr, status = release
      expect(status.success?).to be(true), stderr
      patch = File.join(@directory, "different.patch")
      File.write(patch, "Different runtime inputs\n")

      stdout, stderr, status = release("CORE_DOCKERFILE_PATCH" => patch)

      expect(status.success?).to be(false)
      expect(stderr).to include("release inputs")
      expect(stdout).to be_empty
      expect(docker_commands.count { |command|
        command.fetch("arguments").first == "build"
      }).to eq(1)
    end

    it "refuses a conflicting remote release tag before publishing anything" do
      _stdout, stderr, status = release
      expect(status.success?).to be(true), stderr
      git(@wagon, "push", "--quiet", "origin", "HEAD:refs/tags/#{@release_tag}")

      stdout, stderr, status = release({}, "--publish")

      expect(status.success?).to be(false)
      expect(stderr).to include("remote release tag")
      expect(stdout).to be_empty
      expect(docker_commands.none? { |command|
        command.fetch("arguments").first == "push"
      }).to be(true)
    end

    it "requires tracked wagon changes to be committed before releasing HEAD" do
      File.write(File.join(@wagon, "README.md"), "Pending release changes\n")

      stdout, stderr, status = release

      expect(status.success?).to be(false)
      expect(stderr).to include("Commit tracked wagon changes")
      expect(stdout).to be_empty
      expect(File.exist?(@docker_log)).to be(false)
    end

    it "reads and updates the version using portable sed expressions" do
      sed, stderr, status = Open3.capture3("which", "sed")
      expect(status.success?).to be(true), stderr
      executable = File.join(@directory, "executables", "sed")
      File.write(executable, <<~RUBY)
        #!/usr/bin/env ruby
        extended = ARGV.any? { |argument| argument.start_with?("-") && argument.include?("E") }
        pattern = ARGV.find { |argument| argument.start_with?("s/") }&.split("/")&.fetch(1)
        if extended && pattern&.match?(/\\\\[1-9]/)
          abort "Backreferences in extended sed patterns are not portable"
        end
        exec(#{sed.strip.inspect}, *ARGV)
      RUBY
      FileUtils.chmod(0o755, executable)
      commit_version("2.2.4")

      _stdout, stderr, status = release

      expect(status.success?).to be(true), stderr
      expect(File.read(File.join(@wagon, @version_path))).to include('VERSION = "2.11.21"')
      expect(JSON.parse(File.read(@docker_log)).fetch("wagon_version")).to include(
        'VERSION = "2.11.21"'
      )
    end

    it "commits the matching version before building and reuses that commit on a repeat run" do
      previous_commit = commit_version("2.2.4")
      previous_source = File.read(File.join(@wagon, @version_path))

      stdout, stderr, status = release

      expect(status.success?).to be(true), stderr
      commit = git(@wagon, "rev-parse", "HEAD").strip
      expect(commit).not_to eq(previous_commit)
      expect(git(@wagon, "log", "-1", "--format=%P").strip).to eq(previous_commit)
      expect(git(@wagon, "diff", "--name-only", previous_commit, commit).strip).to eq(@version_path)
      expect(git(@wagon, "show", "#{commit}:#{@version_path}")).to eq(
        previous_source.sub("VERSION = '2.2.4'", 'VERSION = "2.11.21"')
      )
      expect(git(@wagon, "log", "-1", "--format=%B")).to include(
        "🤖", "2.11.21", "Co-authored-by: Copilot"
      )
      tag = "aolv-core-2.11.21-#{commit[0, 12]}"
      expect(git(@wagon, "rev-parse", "#{tag}^{commit}").strip).to eq(commit)
      expect(stdout).to eq("example.test/aolv:2.11.21-#{commit[0, 12]}\n")
      log = JSON.parse(File.read(@docker_log))
      expect(log.fetch("wagon_version")).to include('VERSION = "2.11.21"')
      expect(log.fetch("arguments")).to include("org.hitobito.aolv.wagon-commit=#{commit}")
      expect(Dir.children(@temporary)).to be_empty

      repeated_stdout, stderr, status = release

      expect(status.success?).to be(true), stderr
      expect(repeated_stdout).to eq(stdout)
      expect(git(@wagon, "rev-parse", "HEAD").strip).to eq(commit)
      builds = docker_commands.count { |command| command.fetch("arguments").first == "build" }
      expect(builds).to eq(1)
    end

    it "refuses an explicitly pinned commit with a mismatched version without changing it" do
      commit = commit_version("2.2.4")

      stdout, stderr, status = release("AOLV_COMMIT" => commit)

      expect(status.success?).to be(false)
      expect(stderr).to include("explicit AOLV_COMMIT", "2.11.21")
      expect(stdout).to be_empty
      expect(git(@wagon, "rev-parse", "HEAD").strip).to eq(commit)
      expect(File.read(File.join(@wagon, @version_path))).to include("VERSION = '2.2.4'")
      expect(File.exist?(@docker_log)).to be(false)
    end

    it "does not bump the version when fetching the requested core tag fails" do
      commit = commit_version("2.2.4")
      git(@core, "tag", "--delete", "2.11.21")

      stdout, _stderr, status = release

      expect(status.success?).to be(false)
      expect(stdout).to be_empty
      expect(git(@wagon, "rev-parse", "HEAD").strip).to eq(commit)
      expect(File.read(File.join(@wagon, @version_path))).to include("VERSION = '2.2.4'")
      expect(File.exist?(@docker_log)).to be(false)
    end

    it "requires a checked-out branch before automatically committing a version bump" do
      commit = commit_version("2.2.4")
      git(@wagon, "switch", "--detach", commit)

      stdout, stderr, status = release

      expect(status.success?).to be(false)
      expect(stderr).to include("checked-out branch")
      expect(stdout).to be_empty
      expect(git(@wagon, "rev-parse", "HEAD").strip).to eq(commit)
      expect(File.read(File.join(@wagon, @version_path))).to include("VERSION = '2.2.4'")
      expect(File.exist?(@docker_log)).to be(false)
    end

    it "refuses to rewrite a version that is not a single literal assignment" do
      path = File.join(@wagon, @version_path)
      source = "module HitobitoAolv\n  VERSION = ENV.fetch('EXAMPLE_VERSION')\nend\n"
      File.write(path, source)
      git(@wagon, "add", @version_path)
      git(@wagon, "commit", "--quiet", "-m", "Set dynamic version fixture")
      commit = git(@wagon, "rev-parse", "HEAD")

      stdout, stderr, status = release

      expect(status.success?).to be(false)
      expect(stderr).to include("single literal AOLV VERSION")
      expect(stdout).to be_empty
      expect(git(@wagon, "rev-parse", "HEAD")).to eq(commit)
      expect(File.read(path)).to eq(source)
      expect(File.exist?(@docker_log)).to be(false)
    end

    def commit_version(version)
      path = File.join(@wagon, @version_path)
      File.write(path, File.read(path).sub('"2.11.21"', "'#{version}'"))
      git(@wagon, "add", @version_path)
      git(@wagon, "commit", "--quiet", "-m", "Set wagon version fixture")
      git(@wagon, "rev-parse", "HEAD").strip
    end

    def release(environment = {}, *arguments)
      Open3.capture3(@environment.merge(environment), "bash", @release,
        "2.11.21", *arguments, chdir: @directory)
    end

    def docker_commands
      File.readlines("#{@docker_log}.commands").map { |line| JSON.parse(line) }
    end
  end

  def create_repository(path, files)
    FileUtils.mkdir_p(path)
    git(path, "init", "--quiet")
    files.each do |name, content|
      file = File.join(path, name)
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, content)
    end
    git(path, "add", ".")
    git(path, "commit", "--quiet", "-m", "Synthetic source fixture")
    git(path, "rev-parse", "HEAD").strip
  end

  def git(path, *arguments)
    stdout, stderr, status = Open3.capture3(@environment, "git", "-C", path, *arguments)
    raise stderr unless status.success?
    stdout
  end

  def build(environment = {}, *arguments)
    Open3.capture3(@environment.merge(environment), "bash", @builder, *arguments, chdir: @directory)
  end

  def install_docker_stub
    directory = File.join(@directory, "executables")
    FileUtils.mkdir_p(directory)
    executable = File.join(directory, "docker")
    FileUtils.cp(File.expand_path("../fixtures/bin/docker.rb", __dir__), executable)
    FileUtils.chmod(0o755, executable)
    @environment["PATH"] = "#{directory}:#{ENV.fetch("PATH")}"
  end
end
