#!/usr/bin/env ruby
# frozen_string_literal: true

require 'xcodeproj'
require 'set'
require 'find'
require 'pathname'

# Xcode 16 introduces new project object types that the version of the
# xcodeproj gem we rely on does not yet know about. Mirror the closest known
# structures so the project can still be parsed on machines with the newer
# Xcode format.
module Xcodeproj
  class Project
    module Object
      unless const_defined?(:PBXFileSystemSynchronizedRootGroup)
        class PBXFileSystemSynchronizedRootGroup < PBXGroup; end
      end

      # Ensure we gracefully accept the additional attributes that Xcode 16
      # sprinkles onto synchronized groups.
      if const_defined?(:PBXFileSystemSynchronizedRootGroup)
        synced_group = const_get(:PBXFileSystemSynchronizedRootGroup)
        if synced_group.respond_to?(:attribute)
          begin
            synced_group.attribute :array, :exceptions
            synced_group.attribute :hash, :explicit_file_types
            synced_group.attribute :array, :explicit_folders
          rescue StandardError
            # If the gem already knows about these attributes we can safely ignore
            # any errors raised while attempting to re-register them.
          end
        end
      end

      unless const_defined?(:XCLocalSwiftPackageReference)
        base = if const_defined?(:XCRemoteSwiftPackageReference)
                 const_get(:XCRemoteSwiftPackageReference)
               else
                 AbstractObject
               end

        klass = const_set(:XCLocalSwiftPackageReference, Class.new(base))
        klass.define_singleton_method(:isa) { 'XCLocalSwiftPackageReference' }
        klass.class_eval do
          attr_accessor :relative_path unless method_defined?(:relative_path) && method_defined?(:relative_path=)

          unless method_defined?(:relativePath)
            define_method(:relativePath) { relative_path }
            define_method(:relativePath=) { |value| self.relative_path = value }
          end
        end
        if klass.respond_to?(:attribute)
          begin
            klass.attribute :string, :relative_path
          rescue StandardError
            # Xcodeproj may add native support for the attribute in a future
            # release. If so, attempting to re-register it would raise; just
            # swallow and carry on.
          end
        end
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
