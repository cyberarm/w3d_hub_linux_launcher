begin
  require_relative "../cyberarm_engine/lib/cyberarm_engine"
rescue LoadError
  require "cyberarm_engine"
end

require "time"
require "socket"
require "rexml"
require "base64"
require "logger"
require "digest"
require "pathname"
require "fileutils"
require "tempfile"
require "open3"

require "async"
require "async/http/internet/instance"
require "async/websocket"
require "digest/crc"
require "ircparser"
require "zip"
require "chunky_png"
require "sdl3"
require "westwood_lib"

require_relative "lib/gosu_ext"
require_relative "lib/common"

require_relative "lib/version"
require_relative "lib/constants"
require_relative "lib/attribution"
require_relative "lib/gui_ext"
require_relative "lib/state"
require_relative "lib/dialog"
require_relative "lib/theme"
require_relative "lib/forms/settings_form"
require_relative "lib/pages/games"
require_relative "lib/pages/server_browser"
require_relative "lib/pages/developer_tools"
require_relative "lib/pages/boot/terms"
require_relative "lib/pages/boot/initial_setup"
require_relative "lib/pages/boot/start_up"
require_relative "lib/dialogs/alert"
require_relative "lib/dialogs/confirm"
require_relative "lib/dialogs/about"
require_relative "lib/dialogs/downloads"
require_relative "lib/dialogs/server"
require_relative "lib/dialogs/account"
require_relative "lib/dialogs/import_application"
require_relative "lib/dialogs/install_application"
require_relative "lib/dialogs/move_application"
require_relative "lib/dialogs/uninstall_application"
require_relative "lib/dialogs/launcher_settings"
require_relative "lib/dialogs/application_settings"
require_relative "lib/dialogs/asterisk"
require_relative "lib/dialogs/battle_auth"
require_relative "lib/states/boot"
require_relative "lib/states/interface"
require_relative "lib/window"
require_relative "lib/application_helper"

require_relative "lib/ico"
require_relative "lib/dds"
require_relative "lib/websocket_client"

require_relative "lib/worker"
require_relative "lib/worker/api"
require_relative "lib/worker/api/application"
require_relative "lib/worker/api/game_server"
require_relative "lib/worker/api/settings"
require_relative "lib/worker/api/news_item"
require_relative "lib/worker/api/server_event"
require_relative "lib/worker/api/test_event"
require_relative "lib/worker/api/legacy_manifest"
require_relative "lib/worker/api/legacy_manifest_package"
require_relative "lib/worker/api/verification_data"
require_relative "lib/worker/request"
require_relative "lib/worker/w3dhub_api"
require_relative "lib/worker/task"
require_relative "lib/worker/tasks/install_application"
require_relative "lib/worker/tasks/repair_application"
require_relative "lib/worker/tasks/update_application"
require_relative "lib/worker/tasks/move_application"

module W3DHubLauncher
  FLATPAK_CONTAINER = ENV["container"] =~ /\Aflatpak\z/i
  BACKGROUND_WORKER = ARGV.find { |s| s == "--background-worker" }
  DEVELOPER_MODE = ARGV.find { |s| s == "--developer" }
  DEBUG = ARGV.find { |s| s == "--debug" }

  MemCache = {}

  if BACKGROUND_WORKER
    W3DHubLauncher::Worker.new.listen
  else
    WORKER = W3DHubLauncher::Worker.new
    WORKER.connect
  end
end

# We're a background worker, don't need any of that there fancy graphics stuff.
return if W3DHubLauncher::BACKGROUND_WORKER

SDL.load_lib("SDL3")

window = W3DHubLauncher::Window.new(width: 1280, height: 800, resizable: true)
window.show
