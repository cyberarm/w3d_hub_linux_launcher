module W3DHubLauncher
  DIRECTORY_NAME = "w3d-hub-linux-launcher".freeze

  ROOT_PATH = Dir.pwd
  CONFIG_PATH = "#{Dir.home}/.config/#{DIRECTORY_NAME}".freeze
  SETTINGS_FILE_PATH = "#{CONFIG_PATH}/settings.json".freeze
  CACHE_PATH = "#{Dir.home}/.cache/#{DIRECTORY_NAME}".freeze
  DEFAULT_PACKAGE_CACHE_PATH = "#{CACHE_PATH}/packages".freeze
  DEFAULT_APPLICATIONS_PATH = "#{Dir.home}/.local/share/#{DIRECTORY_NAME}/applications".freeze

  IPC_PATH = "/tmp/w3dhub_linux_launcher.sock"
  USER_AGENT = "#{NAME} v#{VERSION}".freeze

  TRAILING_SLASHES = /[\\|\/]+\z/

  FLATPAK_CONTAINER = ENV["container"] =~ /\Aflatpak\z/i
  BACKGROUND_WORKER = ARGV.find { |s| s == "--background-worker" }
  DEVELOPER_MODE = ARGV.find { |s| s == "--developer" }
  DEBUG = ARGV.find { |s| s == "--debug" }

  MemCache = {}
end
