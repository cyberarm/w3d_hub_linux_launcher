module W3DHubLauncher
  class Window < CyberarmEngine::Window
    def setup
      self.show_cursor = true
      self.caption = format("%s | v%s (%s)", NAME, VERSION, VERSION_NAME) # "Cyberarm's W3D Hub Linux Launcher | v2.0.0 alpha"
      self.update_interval = 0.0 # We'll manage this ourselves

      @update_interval_float = (1.0 / 60) # 60 ticks per seconds

      @main_thread_queue = []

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

      push_state(States::Boot)
      # push_state(States::Interface)
    end

    def needs_redraw?
      b = states.select(&:needs_repaint?)
      g = Gosu.milliseconds
      pp b.map { |s| [g, s.class] } unless b.empty?

      !b.empty?
    end

    def update
      while(block = @main_thread_queue.shift)
        block.call
      end

      WORKER.service

      super

      # Free up CPU time for other thread(s), favoring background work over UI.
      frame_dt_error = @update_interval_float - dt
      frame_dt_error = 0.006 if frame_dt_error < 0.006
      sleep frame_dt_error if frame_dt_error.positive?
    end

    def add_to_queue(block)
      @main_thread_queue << block
    end
  end
end
