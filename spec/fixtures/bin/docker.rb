#!/usr/bin/env ruby
# frozen_string_literal: true

# Copyright (c) 2026, Aargauer OL-Verband. AGPL-3.0-or-later.

require "json"

command = {"arguments" => ARGV}
command["stdin"] = $stdin.read if ARGV.first == "run"
File.open("#{ENV.fetch("DOCKER_LOG")}.commands", "a") do |file|
  file.puts(JSON.generate(command))
end

case ARGV.first
when "build"
  context = ARGV.last
  files = %w[hitobito/Dockerfile hitobito_aolv/README.md]
  readable_sources = Dir.glob(File.join(context, "**", "*"), File::FNM_DOTMATCH)
    .select { |file| File.file?(file) }.all? do |file|
    (File.stat(file).mode & 0o444) == 0o444
  end
  File.write(ENV.fetch("DOCKER_LOG"), JSON.generate(
    "arguments" => ARGV,
    "context" => context,
    "dockerfile" => File.read(File.join(context, files.first)),
    "wagon_readme" => File.read(File.join(context, files.last)),
    "wagon_version" => File.read(File.join(context, "hitobito_aolv/lib/hitobito_aolv/version.rb")),
    "private_file" => File.exist?(File.join(context, "hitobito_aolv/private.txt")),
    "readable_sources" => readable_sources
  ))
  puts "Synthetic Docker build"
  status = Integer(ENV.fetch("DOCKER_BUILD_STATUS", "0"))
  exit status unless status.zero?
  if (index = ARGV.index("--iidfile"))
    File.write(ARGV.fetch(index + 1), ENV.fetch("DOCKER_IMAGE_ID", "sha256:#{"a" * 64}"))
  end
when "image"
  case ARGV[1]
  when "inspect"
    File.write("#{ENV.fetch("DOCKER_LOG")}.inspect", JSON.generate(ARGV))
    arguments = JSON.parse(File.read(ENV.fetch("DOCKER_LOG"))).fetch("arguments")
    labels = arguments.each_cons(2).filter_map { |flag, value| value if flag == "--label" }
    commits = %w[core wagon].map do |source|
      labels.find { |label|
        label.start_with?("org.hitobito.aolv.#{source}-commit=")
      }.split("=").last
    end
    puts ENV.fetch("DOCKER_METADATA", "linux/amd64|#{commits.join("|")}")
  when "tag"
    exit 0
  else
    abort "Unexpected Docker image invocation: #{ARGV.inspect}"
  end
when "run"
  puts "Synthetic image verification"
  exit Integer(ENV.fetch("DOCKER_VERIFY_STATUS", "0"))
when "push"
  status = Integer(ENV.fetch("DOCKER_PUSH_STATUS", "0"))
  unless status.zero?
    warn "Synthetic push failure"
    exit status
  end
  puts "release: digest: #{ENV.fetch("DOCKER_PUSH_DIGEST", "sha256:#{"c" * 64}")} size: 1234"
else
  abort "Unexpected Docker invocation: #{ARGV.inspect}"
end
