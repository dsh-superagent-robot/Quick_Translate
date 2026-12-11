#!/usr/bin/env ruby
# Adds the CocoaPods aggregate target as an explicit dependency of the app.
# CocoaPods 1.17 + XcodeGen leaves the umbrella framework reference in the
# Frameworks phase without a target dependency, so a clean build cannot link.
require 'xcodeproj'

app_path = File.expand_path('../Quick_Translate.xcodeproj', __dir__)
pods_path = File.expand_path('../Pods/Pods.xcodeproj', __dir__)
app_project = Xcodeproj::Project.open(app_path)
pods_project = Xcodeproj::Project.open(pods_path)
app_target = app_project.targets.find { |target| target.name == 'Quick_Translate' }
pods_target = pods_project.targets.find { |target| target.name == 'Pods-Quick_Translate' }
abort 'target not found' unless app_target && pods_target

already = app_target.dependencies.any? { |dep| dep.name == pods_target.name }
unless already
  ref = app_project.main_group.files.find { |file| file.path == 'Pods/Pods.xcodeproj' }
  ref ||= app_project.main_group.new_file('Pods/Pods.xcodeproj')
  proxy = app_project.new(Xcodeproj::Project::Object::PBXContainerItemProxy)
  proxy.container_portal = ref.uuid
  proxy.proxy_type = '1'
  proxy.remote_global_id_string = pods_target.uuid
  proxy.remote_info = pods_target.name
  dependency = app_project.new(Xcodeproj::Project::Object::PBXTargetDependency)
  dependency.name = pods_target.name
  dependency.target_proxy = proxy
  app_target.dependencies << dependency
  app_project.save
end
puts 'CocoaPods aggregate dependency ensured.'
