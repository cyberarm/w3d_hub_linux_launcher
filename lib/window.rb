module W3DHubLauncher
  class Window < CyberarmEngine::Window
    DEFAULT_UPDATE_INTERVAL_MS = 1000.0 / 60 # ticks per seconds
    BACKGROUND_UPDATE_INTERVAL_MS = 1000.0 / 10 # ticks per seconds

    attr_accessor :offline_mode

    def setup
      self.show_cursor = true
      self.caption = format("%s | v%s (%s)", NAME, VERSION, VERSION_NAME) # "Cyberarm's W3D Hub Linux Launcher | v2.0.0 alpha"
      self.update_interval = DEFAULT_UPDATE_INTERVAL_MS

      @main_thread_queue = []
      @offline_mode = false

      CyberarmEngine::EventBus.subscribe("game_server_pings", self) do |payload|
        MemCache[:game_server_pings] = payload
      end

      CyberarmEngine::EventBus.subscribe("game_server_list", self) do |payload|
        MemCache[:servers] = payload.map { |server| Worker::Api::GameServer.new(server) }
      end

      CyberarmEngine::EventBus.subscribe("game_server_added", self) do |payload|
        existing_game_server = MemCache[:servers]&.find { |s| s.id == payload["id"] }
        game_server = Worker::Api::GameServer.new(payload)

        if existing_game_server
          MemCache[:servers][MemCache[:servers].index(existing_game_server)] = game_server
        else
          MemCache[:servers] ||= []
          MemCache[:servers] << game_server
        end
      end

      CyberarmEngine::EventBus.subscribe("game_server_updated", self) do |payload|
        existing_game_server = MemCache[:servers]&.find { |s| s.id == payload["id"] }
        game_server = Worker::Api::GameServer.new(payload)

        if existing_game_server
          MemCache[:servers][MemCache[:servers].index(existing_game_server)] = game_server
        else
          MemCache[:servers] ||= []
          MemCache[:servers] << game_server
        end
      end

      CyberarmEngine::EventBus.subscribe("game_server_removed", self) do |payload|
        game_server = MemCache[:servers]&.find { |s| s.id == payload["id"] }

        MemCache[:servers].delete(game_server) if game_server
      end

      CyberarmEngine::EventBus.subscribe("application_changed") do |payload|
        # pp payload
        # SDL 3.6 required
        # SDL.ShowNotification(NAME, "Application Changed Event", nil, nil, 0) #(payload["application"]["name"], payload["state"])
      end

      CyberarmEngine::EventBus.subscribe("application_running") do |payload|
        MemCache[:running_applications] ||= []
        application = MemCache[:running_applications].find { |app| app.id == payload[:application].id && app.channel == payload[:application].channel }

        case payload[:state]
        when :running
          MemCache[:running_applications] << payload[:application]
        when :closed
          MemCache[:running_applications].delete(application)
        when :crashed
          MemCache[:running_applications].delete(application)

          # TODO: Prompt user for permission to upload crash dumps, if present.
        end
      end

      push_state(States::Boot)
      # push_state(States::Interface)
    end

    def lose_focus
      super

      self.update_interval = BACKGROUND_UPDATE_INTERVAL_MS
    end

    def gain_focus
      super

      self.update_interval = DEFAULT_UPDATE_INTERVAL_MS
    end

    def needs_redraw?
      states.any?(&:needs_repaint?)
    end

    def update
      while(block = @main_thread_queue.shift)
        block.call
      end

      WORKER.service if WORKER.connected?

      super
    end

    def add_to_queue(block)
      @main_thread_queue << block
    end

    def offline_mode!
      @offline_mode = true
    end

    def offline_mode?
      @offline_mode
    end
  end
end
