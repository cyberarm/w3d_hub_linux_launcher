module W3DHubLauncher
  module Page
    class Games < CyberarmEngine::Page
      include GuiExt

      GAME_COVER_ASPECT_RATIO = 3 / 4.0

      def setup
        @interface_state = window.states.find { |s| s.is_a?(W3DHubLauncher::States::Interface) }

        @games = MemCache[:applications]&.select { |app| app.type.include?("game") } || []

        @current_app ||= @games.first
        @current_channel ||= @current_app&.channels&.first

        @display_mode = :all_games

        # game bar container
        flow(width: 1.0, height: 60) do
          widget(width: 220, height: 1.0, style_class: [:all_button]) do |w|
            flow(width: 1.0, height: 40, margin_left: PADDING, v_align: :center) do
              image safe_get_image("#{ROOT_PATH}/media/icons/menuGrid.png"), height: 40, color: palette(:light_4)
              link "ALL GAMES", text_size: 24, font: FONT_BLACK, height: 1.0, text_v_align: :center
            end
            w.subscribe(:clicked_left_mouse_button) do
              populate_all_games
            end
          end

          @games_list_container = flow(fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, margin_left: PADDING) do
          end
        end

        # game content container
        @game_content_container = flow(width: 1.0, fill: true, margin_top: LARGE_PADDING) do
        end

        populate_game
      end

      def focus
        # @parent.show_battleview_panel

        CyberarmEngine::EventBus.subscribe("application_changed") do |hash|
          if @current_app&.id == hash[:application].id && @current_channel&.id == hash[:application].channel
            on_main_thread(-> { populate_game_info })
          end
        end

        CyberarmEngine::EventBus.subscribe("application_running") do |hash|
          on_main_thread(-> { populate_game_info })
        end
      end

      def blur
        @parent.hide_battleview_panel

        CyberarmEngine::EventBus.unsubscribe("application_running", self)
        CyberarmEngine::EventBus.unsubscribe("application_changed", self)

        @interface_state.background_image_container.background_image = safe_get_image("#{ROOT_PATH}/media/background.png")
      end

      def populate_game_content_container
        @game_content_container.clear do
          # game info container
          @game_info_container = stack(width: 340, height: 1.0) do
          end

          # game events and news container
          stack(fill: true, height: 1.0, margin_left: PADDING, scroll: true) do
            @event_container = stack(width: 1.0, padding: PADDING, margin_left: PADDING, margin_bottom: PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: palette(:green_5, 0x88)) do
            end

            # news container
            @news_container = flow(width: 1.0) do
            end

            # "dynamically" adjust news item widths
            @news_container.subscribe(:size_changed) do |event|
              @news_container.children.each do |box|
                box.style.width = 1.0 / news_item_width_ratio
              end
            end
          end
        end
      end

      def populate_all_games
        @display_mode = :all_games

        img = safe_get_image("#{ROOT_PATH}/media/default_game_cover.png")

        @game_content_container.clear do
          flow(fill: true, height: 1.0, scroll: true, tag: :hi_mom) do |e|

            width = img.height * (GAME_COVER_ASPECT_RATIO * (1.0 / game_cover_width_ratio(e)))
            height = img.width / (GAME_COVER_ASPECT_RATIO)

            @games.each do |app|
              w = widget(
                background_image: img,
                aspect_ratio: 3 / 4.0,
                width: width.round,
                height: height.round,
                margin_left: HALF_PADDING,
                margin_right: HALF_PADDING,
                margin_bottom: PADDING,
                tip: app.name
              ) do
                image safe_get_image("#{CACHE_PATH}/logo_#{app.id}.png"), width: 1.0, padding: LARGE_PADDING
              end

              w.subscribe(:clicked_left_mouse_button) do
                channel = app.channels.find { |c| c.name.downcase == "release" } ||
                          app.channels.find { |c| c.name.downcase == "testing" } ||
                          app.channels.first

                populate_game(app, channel)
              end
            end

            e.subscribe(:size_changed) do |e|
              e.children.each do |child|
                img = child.background_image_canvas.image

                width = e.width * (1.0 / game_cover_width_ratio(e))
                height = (width / GAME_COVER_ASPECT_RATIO)

                child.style.width = width
                child.style.height = height
              end
            end
          end
        end
      end

      def populate_game(game = @current_app, channel = @current_channel)
        if @display_mode == :all_games
          @display_mode = :game

          populate_game_content_container
        end

        @current_app = game
        @current_channel = channel || game&.channels&.first

        # This shouldn't be possible, but you never know...
        unless @current_app
          @games_list_container.clear
          @game_info_container.clear

          @event_container.clear
          @event_container.hide

          @news_container.clear do
            title "Something has gone wrong somewhere."
            tagline "No games to display... ¯\\_(-|-)_/¯"
          end

          return
        end

        app_id = @current_app.id
        cached_events_path = "#{CACHE_PATH}/events_#{app_id}.json"
        unless MemCache[:"events_#{app_id}"]
          # Eager load cached events, we'll replace it later
          if File.exist?(cached_events_path) && File.size(cached_events_path).positive?
            MemCache[:"events_#{app_id}"] = JSON.parse(File.read(cached_events_path))&.map { |item| Worker::Api::ServerEvent.new(item) } || []

            populate_game_event if app_id == @current_app.id
          end

          Worker::Api.events(app_id) do |result|
            if result.okay?
              File.write(cached_events_path, result.data)
              MemCache[:"events_#{app_id}"] = JSON.parse(result.data)&.map { |item| Worker::Api::ServerEvent.new(item) } || []

              populate_game_event if app_id == @current_app.id
            end
          end
        end

        cached_news_path = "#{CACHE_PATH}/news_#{app_id}.json"

        unless MemCache[:"news_#{app_id}"]
          # Eager load cached news, we'll replace it later
          if File.exist?(cached_news_path) && File.size(cached_news_path).positive?
            MemCache[:"news_#{app_id}"] = JSON.parse(File.read(cached_news_path))["news"]&.map { |item| Worker::Api::NewsItem.new(item) } || []

            populate_game_news if app_id == @current_app.id
          end

          Worker::Api.news(app_id) do |result|
            if result.okay?
              File.write(cached_news_path, result.data)
              MemCache[:"news_#{app_id}"] = JSON.parse(result.data)["news"]&.map { |item| Worker::Api::NewsItem.new(item) } || []

              populate_game_news if app_id == @current_app.id
            end
          end
        end

        populate_games_list
        populate_game_info
        populate_game_event
        populate_game_news
      end

      def populate_games_list
        @games_list_container.clear do
          @games.each do |game|
            btn = button(safe_get_image("#{CACHE_PATH}/icon_#{game.id}.png"), tag: :"image_icon_#{game.id}", style_class: [:app_icon_button], enabled: @current_app.id != game.id, tip: game.name) do |btn|
              populate_game(game, game&.channels&.first)
            end
            remote_image("#{CACHE_PATH}/icon_#{game.id}.ico", required_path: "#{CACHE_PATH}/icon_#{game.id}.png", url: "https://s3.w3d.cyberarm.dev/games/#{game.id}/#{game.id}.ico", element: btn) do |e, path|
              Worker::Api.ico_to_png(ico_path: path, png_path: path.sub(".ico", ".png")) do |result|
                e&.value = safe_get_image(result.data["path"]) if result.okay?
              end
            end
          end
        end
      end

      def populate_game_info
        application = MemCache[:settings].application_installed?(@current_app, @current_channel)
        application_running = MemCache[:running_applications]&.first
        application_running_is_current_app = MemCache[:running_applications]&.find { |a| a.id == @current_app.id && a.channel == @current_channel.id } || false
        # pp application
        app_id = @current_app.id
        cache_path = "#{CACHE_PATH}/background_#{@current_app.id}.png"
        if File.exist?(cache_path) && File.size(cache_path).positive?
          @interface_state.background_image_container.background_image = safe_get_image(cache_path)
        end
        remote_image("#{CACHE_PATH}/background_#{@current_app.id}.png", url: "https://s3.w3d.cyberarm.dev/games/#{@current_app.id}/background.png", element: @interface_state.background_image_container) do |e, path|
          next unless @current_app.id == app_id
          @interface_state.background_image_container.background_image = safe_get_image(path)
        end

        @game_info_container.clear do
          # logo
          img = image safe_get_image("#{CACHE_PATH}/logo_#{@current_app.id}.png"), tag: :"image_logo_#{@current_app.id}", width: 1.0, max_height: 124
          remote_image("#{CACHE_PATH}/logo_#{@current_app.id}.png", url: "https://s3.w3d.cyberarm.dev/games/#{@current_app.id}/logo.png", element: img) do |e, path|
            e&.value = safe_get_image(path)
          end

          # web links
          stack(width: 1.0, fill: true, padding: 0, padding_top: LARGE_PADDING) do
            @current_app.web_links.each do |link|
              link link.name, text_size: 24, tip: link.uri do
                SDL.OpenURL(link.uri)
              end
            end
          end

          # launching ta game
          if (@current_app&.channels&.size || 0) > 1
            caption "Game Version"
            list_box(items: @current_app.channels.map(&:name), choose: @current_channel&.name, width: 1.0, margin_bottom: PADDING) do |item|
              @current_channel = @current_app.channels.find { |c| c.name == item }
              populate_game_info
            end
          end

          flow(width: 1.0, height: 60) do
            if application
              if @current_channel.update_available?(application.version)
                button "Update", tip: "Update application from v#{application.version} to v#{@current_channel.version}", fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_LEFT, **UPDATE_BUTTON_THEME do |btn|
                  btn.enabled = false

                  Worker::Api.update_application(@current_app.id, @current_channel.id) do |result, status|
                    handle_task_update(result, status)
                  end
                end
              else
                if application_running_is_current_app
                  button "RUNNING", enabled: false, fill: true, height: 1.0, **CTA_BUTTON_THEME
                elsif application_running
                  tip_message = "#{W3DHubLauncher.manifest_application(application_running.id)&.name} (#{W3DHubLauncher.manifest_channel(application_running.id, application_running.channel)&.name}) is already running"
                  button "BUSY", tip: tip_message, enabled: false, fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_LEFT, **CTA_BUTTON_THEME
                else
                  button "JOIN", tip: "Join most populated or lowest ping server", fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_LEFT, **CTA_BUTTON_THEME do |btn|
                    server = ApplicationHelper.play_now_server(application)

                    if server
                      dialog(Dialog::Server, application: application, server: server)
                    else
                      puts "No server available."
                    end
                  end
                end
              end

              unless application_running
                button safe_get_image("#{ROOT_PATH}/media/icons/singleplayer.png"), tip: "Single player", height: 1.0, background_nine_slice: NINE_SLICE_SQUARE, **CTA_BUTTON_THEME do
                  ApplicationHelper.run(application)
                end
              end

              unless application_running_is_current_app
                button safe_get_image("#{ROOT_PATH}/media/icons/gear.png"), tip: "Options", height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_RIGHT, **CTA_BUTTON_THEME do |btn|
                  menu(parent: btn) do
                    menu_item("v#{application.version}", enabled: false, disabled: { color: palette(:light_1, 0xdd) }, tip: "Installed application version")
                    stack(width: 1.0, height: 2, background: palette(:light_4))
                    menu_item("Installation Folder", tip: "Open application installation folder:\n#{application.installation_path}") do
                      SDL.OpenURL("file://#{application.installation_path}")
                    end
                    menu_item("Screenshots Folder", tip: "Open application installation folder:\n#{Dir.home}/Documents/W3D Hub/#{application.id}-#{application.channel}/Screenshots")
                    stack(width: 1.0, height: 2, background: palette(:light_4))
                    menu_item("Application Settings", tip: "Edit application launch options") do
                      dialog(Dialog::ApplicationSettings, application: application, app: @current_app)
                    end
                    if @current_app.servicable?
                      menu_item("Repair Installation", tip: "Attempt to fix and repair installation") do
                        Worker::Api.repair_application(@current_app.id, @current_channel.id) do |result, status|
                          handle_task_update(result, status)
                        end
                      end
                      menu_item("Check for Updates", tip: "Manually check for application updates")
                    end
                    stack(width: 1.0, height: 2, background: palette(:light_4))
                    if @current_app.servicable?
                      menu_item("Move Installation", tip: "Move application installation to a different directory or disk", enabled: false) do
                        dialog(Dialog::MoveApplication, application: application, app: @current_app, channel: @current_channel, context: self)
                      end
                    end
                    menu_item("Unlink Installation", tip: "The application will be removed from the launcher\nbut the application's files will not be touched") do
                      dialog(
                        Dialog::Confirm,
                        title: "Unlink Application",
                        message: "#{@current_app.name} (#{@current_channel.name}) will be removed from the launcher, but the files will not be touched.",
                        accept_label: "Unlink",
                        accept_callback: -> {
                          Worker::Api.unlink_application(@current_app.id, @current_channel.id) do |result, status|
                            if result.okay?
                              MemCache[:settings] = Worker::Api::Settings.new(JSON.parse(result.data))
                              populate_game_info
                            end
                          end
                        }
                      )
                    end
                    if @current_app.servicable?
                      menu_item("Uninstall Application", tip: "Uninstall application and delete files") do |btn|
                        dialog(Dialog::UninstallApplication, application: application, app: @current_app, channel: @current_channel, context: self)
                      end
                    end
                  end.show
                end
              end
            elsif @current_app.servicable?
              # pp @current_app
              button "Download", tip: "Download and install application", fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_LEFT, **CTA_BUTTON_THEME do |btn|
                dialog(Dialog::InstallApplication, application: @current_app, channel: @current_channel, context: self)
              end
              button "Import", tip: "Import existing application installation", fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_RIGHT, **CTA_BUTTON_THEME do |btn|
                dialog(Dialog::ImportApplication, application: @current_app, channel: @current_channel)
              end
            else
              button "Import", tip: "Import existing application installation", fill: true, height: 1.0, **CTA_BUTTON_THEME do |btn|
                dialog(Dialog::ImportApplication, application: @current_app, channel: @current_channel)
              end
            end
          end
        end
      end

      def populate_game_event
        app_events = MemCache[:"events_#{@current_app.id}"] || []
        if app_events.empty?
          @event_container.hide
        else
          @event_container.show

          event = app_events.sort_by(&:start_time).first

          @event_container.clear do
            caption "Upcoming Event".upcase, color: palette(:light_1, 0xaa)
            tagline event.title # "Red Alert: A Path Beyond Game Night"
            caption event.start_time.strftime("%B %e, %Y • %T") # "July 11, 2028"
          end
        end
      end

      def populate_game_news
        app_news = MemCache[:"news_#{@current_app.id}"] || []

        @news_container.clear do
          app_news.each do |item|
            stack(width: 1.0 / news_item_width_ratio, height: 345, aspect_ratio: 1, margin_left: PADDING, margin_bottom: PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY) do
              stack(width: 1.0, height: 1.0 / 2.5, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED_TOP, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY) do
                para item.timestamp.strftime("%B %e, %Y") #"September 29, 2026"
                tagline item.title
              end

              stack(width: 1.0, fill: true, padding: PADDING, padding_bottom: 0, scroll: false) do
                para item.blurb
              end

              button "Read More", margin: PADDING, width: 1.0, tip: item.uri do
                SDL.OpenURL(item.uri)
              end
            end
          end
        end
      end

      def game_cover_width_ratio(e)
        return 1.0 if e.width.zero?

        (e.width / 380.0).round.clamp(1..10)
      end

      def news_item_width_ratio
        (@news_container.width / 400.0).round.clamp(1..10)
      end

      def handle_task_update(result, status)
        # pp [result, status]

        status_bar = @interface_state.application_task_status_bar_container
        status_bar_title = find_element_by_tag(status_bar, :status_bar_title)
        status_bar_label = find_element_by_tag(status_bar, :status_bar_label)
        status_bar_progress = find_element_by_tag(status_bar, :status_bar_progress)
        status_bar_progress_total = find_element_by_tag(status_bar, :status_bar_progress_total)

        data = result.data

        case status
        when Worker::Request::STATUS_COMPLETE
          status_bar.hide

          state = data["state"].to_sym

          application = Worker::Api::Settings::Application.new(data["application"])
          if state == :installed
            MemCache[:settings].add_or_update_application(application)
          else # :uninstalled
            # Find settings application instance
            application = MemCache[:settings].application_installed?(application.id, application.channel)
            MemCache[:settings].remove_application(application)
          end

          Worker::Api.update_settings(MemCache[:settings])

          ApplicationHelper.announce_application_changed(application, data["state"].to_sym)
        when Worker::Request::STATUS_IN_PROGRESS
          status_bar.show

          status_bar_title.value = data["status"]["title"]
          status_bar_label.value = data["status"]["label"]
          status_bar_progress.value = data["status"]["fraction"]
          status_bar_progress_total.value = data["status"]["total_fraction"]
        when Worker::Request::STATUS_ERROR
          status_bar.hide

          populate_game_info

          # FIXME: Present error to player
        end
      end
    end
  end
end
