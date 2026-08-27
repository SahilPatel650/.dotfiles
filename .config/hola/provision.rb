# Dock: autoshow (auto-hide) with instant (0s) unhide delay
#
# NOTE: deliberately not using the macos_dock resource here — it has a bug
# where omitting `tilesize`/`largesize` crashes with "nil cannot be converted
# to Integer" (those two use an mruby Integer format spec that can't accept
# nil, unlike autohide/magnification). Setting a placeholder tilesize would
# also pin the dock icon size as an unwanted side effect. Using plain
# macos_defaults for all three dock keys avoids both problems.
macos_defaults 'dock autohide' do
  domain 'com.apple.dock'
  key 'autohide'
  value true
end

macos_defaults 'dock autohide delay' do
  domain 'com.apple.dock'
  key 'autohide-delay'
  value 0.0
end

macos_defaults 'dock autohide time modifier' do
  domain 'com.apple.dock'
  key 'autohide-time-modifier'
  value 0.0
end

# Dock: remove suggested/recent apps
macos_defaults 'dock hide recent apps' do
  domain 'com.apple.dock'
  key 'show-recents'
  value false
end

# Menu bar: hide the Spotlight icon.
# This is a ByHost ("defaults -currentHost") preference, and hola's
# macos_defaults resource can only write the AnyHost domain (see README.md),
# so it's done here as a plain guarded execute instead.
execute 'hide spotlight menu bar icon' do
  command "defaults -currentHost write com.apple.Spotlight MenuItemHidden -bool true && killall SystemUIServer"
  not_if 'test "$(defaults -currentHost read com.apple.Spotlight MenuItemHidden 2>/dev/null)" = "1"'
end

# Expose Homebrew's docker-compose as the `docker compose` CLI plugin
link "#{ENV['HOME']}/.docker/cli-plugins/docker-compose" do
  to "#{`brew --prefix`.strip}/opt/docker-compose/bin/docker-compose"
end

macos_dock do
  apps [
    '/System/Applications/Apps.app/',
    '/System/Applications/Mail.app/',
    '/System/Applications/Photos.app/',
    '/Applications/Notion Calendar.app/',
    '/System/Applications/Messages.app/',
    '/Applications/Orion.app/',
    '/System/Applications/Notes.app/',
    '/System/Applications/iPhone Mirroring.app/',
    '/System/Applications/System Settings.app/',
  ]
  orientation :bottom
  autohide true
  magnification false
  tilesize 68
  largesize 64
end
