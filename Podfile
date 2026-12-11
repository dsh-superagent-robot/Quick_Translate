platform :ios, '16.0'
use_frameworks! :linkage => :static

target 'Quick_Translate' do
  pod 'GoogleMLKit/Translate', '8.0.0'

  target 'Quick_TranslateTests' do
    inherit! :search_paths
  end

  target 'Quick_TranslateUITests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      current = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']
      if current.nil? || current.to_f < 16.0
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      end
    end
  end
end
