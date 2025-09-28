#!/usr/bin/env ruby
# frozen_string_literal: true

require 'xcodeproj'
require 'set'
require 'find'
require 'pathname'

# Xcode 16 introduces `PBXFileSystemSynchronizedRootGroup`, which the version of
# the xcodeproj gem we rely on does not yet know about. Treat it like a regular
# group so the project can still be parsed.
module Xcodeproj
  class Project
    module Object
      unless const_defined?(:PBXFileSystemSynchronizedRootGroup)
        class PBXFileSystemSynchronizedRootGroup < PBXGroup; end
      end
    end
  end
end

COMMANDS_DIR = File.expand_path(__dir__)
REPO_ROOT = File.expand_path('..', COMMANDS_DIR)
IOS_DIR = File.join(REPO_ROOT, 'iOS')

abort("❌ iOS directory not found at: #{IOS_DIR}") unless Dir.exist?(IOS_DIR)

Dir.chdir(IOS_DIR)

# Locate a .xcodeproj (prefer Hound.xcodeproj if present, or accept arg)
proj_path = ARGV[0]
proj_path ||= if File.directory?('Hound.xcodeproj')
  'Hound.xcodeproj'
else
  Dir.glob('*.xcodeproj').first
end

abort("❌ No .xcodeproj found in: #{IOS_DIR}\n   Pass one explicitly, e.g.: \"#{$PROGRAM_NAME}\" Hound.xcodeproj") unless proj_path && File.directory?(proj_path)

project = Xcodeproj::Project.open(proj_path)

# All .swift files referenced anywhere in the project (Navigator)
ref_paths = Set.new
project.files.each do |fr|
  next unless fr && fr.path
  rp = fr.real_path
  next unless rp
  abs = File.expand_path(rp.to_s)
  ref_paths << abs if abs.end_with?('.swift')
end

# All .swift files physically on disk (ignore Pods, .git, build, DerivedData)
ignore_rx = [%r{/\.(git|svn)/}, %r{/Pods/}, %r{/(build|DerivedData)/}]
disk_paths = []
Find.find(IOS_DIR) do |p|
  next unless p.end_with?('.swift')
  next if ignore_rx.any? { |rx| p.match?(rx) }
  disk_paths << File.expand_path(p)
end

orphans = (Set.new(disk_paths) - ref_paths).to_a.sort

if orphans.empty?
  puts "✅ No orphan .swift files found (project-aware)."
else
  puts "⚠️  Orphan .swift files (on disk but NOT referenced in the project):"
  orphans.each_with_index do |abs, i|
    rel = Pathname.new(abs).relative_path_from(Pathname.new(IOS_DIR)).to_s
    puts "#{i + 1}. ./#{rel}"
  end
  puts "\nTip: Drag any needed files back into Xcode or delete the leftovers."
end
