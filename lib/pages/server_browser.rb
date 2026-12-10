module W3DHubLauncher
  module Page
    class ServerBrowser < CyberarmEngine::Page
      include GuiExt

      def setup
        @games_filter = []

        # game bar container
        flow(width: 1.0, height: 60) do
          widget(width: 220, height: 1.0, style_class: [:all_button]) do |w|
            flow(width: 1.0, height: 40, margin_left: PADDING, v_align: :center) do
              image safe_get_image("#{ROOT_PATH}/media/icons/menuGrid.png"), height: 40, color: palette(:light_4)
              link "ALL SERVERS", text_size: 24, font: FONT_BLACK, height: 1.0, text_v_align: :center
            end

            w.subscribe(:clicked_left_mouse_button) do
              @games_filter.clear
              @app_filters_container.children.each { |c| c.enabled = true }
              populate_server_list
            end
          end

          @app_filters_container = flow(fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, margin_left: PADDING) do
            MemCache[:applications].each do |app|
              next unless app.game?

              button(safe_get_image("#{CACHE_PATH}/icon_#{app.id}.png"), style_class: [:app_icon_button], tag: :"app_filter_#{app.id}", tip: app.name) do |btn|
                if shift_down?
                  @games_filter << app.id
                  @games_filter.uniq!
                else
                  @games_filter.clear
                  @games_filter << app.id
                end

                buttons = btn.parent.children
                filters = @games_filter.map { |f| :"app_filter_#{f}" }
                buttons.each { |e| e.enabled = !filters.include?(e.style.tag) }

                btn.enabled = false

                populate_server_list
              end
            end
          end

          button(safe_get_image("#{ROOT_PATH}/media/icons/target.png"), height: 1.0, tip: "Direct Connect", padding: HALF_PADDING, margin_left: PADDING) do
            dialog(Dialog::Asterisk)
          end
        end

        flow(width: 1.0, fill: true) do
          # server list container
          @server_list_container = stack(fill: true, height: 1.0, margin_top: LARGE_PADDING, scroll: true) do
          end

          # server details container
          @server_details_container = stack(width: 400, height: 1.0, margin_top: LARGE_PADDING, margin_left: LARGE_PADDING, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY) do
          end
        end

        # FIXME: Remember and use last used filter
        populate_server_list
      end

      def focus
        CyberarmEngine::EventBus.subscribe("game_server_pings", self, :handle_game_server_pings)

        CyberarmEngine::EventBus.subscribe("game_server_list", self, :handle_game_server_list)
        CyberarmEngine::EventBus.subscribe("game_server_added", self, :handle_game_server_updated) # <- not a typo
        CyberarmEngine::EventBus.subscribe("game_server_updated", self, :handle_game_server_updated)
        CyberarmEngine::EventBus.subscribe("game_server_removed", self, :handle_game_server_removed)
      end

      def blur
        CyberarmEngine::EventBus.unsubscribe("game_server_pings", self)

        CyberarmEngine::EventBus.unsubscribe("game_server_list", self)
        CyberarmEngine::EventBus.unsubscribe("game_server_added", self)
        CyberarmEngine::EventBus.unsubscribe("game_server_updated", self)
        CyberarmEngine::EventBus.unsubscribe("game_server_removed", self)
      end

      def handle_game_server_pings(payload)
        addresses = payload.keys

        MemCache[:servers]&.select { |s| addresses.include?(s.address) }&.each do |server|
          w = find_element_by_tag(@server_list_container, :"server_#{server.id}")
          ping_label = find_element_by_tag(w, :ping_label)
          ping_bar = find_element_by_tag(w, :ping_bar)

          ping_label&.value =  format("%ims", payload[server.address])
          ping_label&.tip =  ""

          if ping_bar
            ping_bar.style.height = server.ping_score_ratio
            ping_bar.style.background_nine_slice_color = server.ping_score_color
            ping_bar.recalculate
          end
        end

        # TODO: Sort servers?
      end

      def handle_game_server_list(payload)
        after(1_000) do
          populate_server_list
        end
      end

      def handle_game_server_updated(payload)
        game_server = Worker::Api::GameServer.new(payload)

        w = find_element_by_tag(@server_list_container, :"server_#{game_server.id}")
        if w
          # update existing server widget
          name_label = find_element_by_tag(w, :name_label)
          info_label = find_element_by_tag(w, :info_label)
          map_label = find_element_by_tag(w, :map_label)
          players_label = find_element_by_tag(w, :players_label)

          name_label&.value = game_server.name
          name_label&.tip = game_server.name
          info_label&.value = "#{game_server.channel} • #{game_server.region} • #{game_server.time_elapsed} / #{game_server.time_remaining}"
          map_label&.value = game_server.current_map
          map_label&.tip = game_server.current_map
          players_label&.value = format("%d / %d", game_server.player_count, game_server.max_players)

        # ensure we don't add servers that are meant to be filtered out
        elsif @games_filter.empty? || @games_filter.include?(game_server.game)
          @server_list_container.append do
            populate_server_item(game_server)
          end
        end

        # TODO: Sort servers?
      end

      def handle_game_server_removed(payload)
        w = find_element_by_tag(@server_list_container, :"server_#{payload["id"]}")
        @server_list_container.remove(w)
      end

      def populate_server_list
        @server_list_container.clear do
          (MemCache[:servers] || []).select { |s| @games_filter.empty? ? true : @games_filter.include?(s.game) }.sort_by { |s| [s.player_count, -s.ping] }.reverse.each do |server|
            populate_server_item(server)
          end
        end
      end

      def populate_server_item(server)
        app = MemCache[:applications].find { |a| a.id == server.game }

        widget(tag: :"server_#{server.id}", width: 1.0, height: 56 + PADDING, padding_top: HALF_PADDING, padding_bottom: HALF_PADDING, margin_bottom: HALF_PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: server.channel != "testing" ? ALPHA_GRAY : palette(:orange_5, 0xaa), hover: { background_nine_slice_color: palette(:dark_2) } , active: { background_nine_slice_color: palette(:dark_2, 0xaa) }) do |w|
          # app icon container
          flow(background_image: safe_get_image("#{CACHE_PATH}/icon_#{app.id}.png"), tip: app.name, width: 56, height: 1.0, margin_left: HALF_PADDING) do
            if server.password?
              flow(fill: true)
              image(safe_get_image("#{ROOT_PATH}/media/icons/locked.png"), tip: app.name, margin_top: PADDING, height: 1.0, color: palette(:orange_3, 0xee))
            end
          end

          # server name, region, and times container
          stack(fill: true, height: 1.0, margin_left: HALF_PADDING) do
            stack(width: 1.0, v_align: :center) do
              # server name
              caption server.name, tag: :name_label, text_wrap: :none, tip: server.name
              # server info
              inscription "#{server.channel} • #{server.region} • #{server.time_elapsed} / #{server.time_remaining}", tag: :info_label, text_wrap: :none, margin_top: -HALF_PADDING
            end
          end

          # server map
          stack(width: 256, height: 1.0, margin_left: HALF_PADDING) do
            stack(width: 1.0, fill: true, v_align: :center) do
              caption server.current_map, tag: :map_label, tip: server.current_map, text_wrap: :none, width: 1.0, text_align: :center
              inscription "map", text_wrap: :none, width: 1.0, text_align: :center, margin_top: -HALF_PADDING
            end
          end

          # server player count
          stack(width: 96, height: 1.0, margin_left: HALF_PADDING) do
            stack(width: 1.0, fill: true, v_align: :center) do
              caption format("%d / %d", server.player_count, server.max_players), tag: :players_label, width: 1.0, text_align: :center
              inscription "players", text_wrap: :none, width: 1.0, text_align: :center, margin_top: -HALF_PADDING
            end
          end

          # server ping
          flow(width: 96, height: 1.0, margin_left: HALF_PADDING, margin_right: HALF_PADDING) do
            stack(fill: true, height: 1.0, v_align: :center) do
              caption server.ping == Worker::Api::GameServer::BAD_OR_UNKNOWN_PING ? "?" : format("%ims", server.ping), tag: :ping_label, width: 1.0, text_align: :center, tip: server.ping == Worker::Api::GameServer::BAD_OR_UNKNOWN_PING ? "Server has not replied yet or did not reply to ICMP Echo Request.\nPing unknown." : ""
              inscription "ping", text_wrap: :none, width: 1.0, text_align: :center, margin_top: -HALF_PADDING
            end
            stack(width: 8, height: server.ping_score_ratio, tag: :ping_bar, v_align: :center, min_height: 8, background_nine_slice: NINE_SLICE_ROUNDED_SMALL, background_nine_slice_from_edge: NINE_SLICE_EDGE_SMALL, background_nine_slice_color: server.ping_score_color)
          end

          w.subscribe(:clicked_left_mouse_button) do
            current_server = (MemCache[:servers] || []).find { |s| s.id == server.id }

            populate_server_information(current_server)
          end
        end
      end


      def populate_server_information(server)
        # FIXME: check server channel against application channel's `server_channel`
        application = MemCache[:settings].applications.find { |app| app.id == server.game && app.channel == server.channel }
        # channel = MemCache[:applications].find { |appl| appl.id == application&.id }&.channels&.find { |c| c.id == application&.channel }

        @server_details_container.clear do
          tagline server.name, width: 1.0, text_wrap: :none, tip: server.name

          flow(width: 1.0, margin_top: PADDING) do
            button "JOIN SERVER", **CTA_BUTTON_THEME, width: 1.0, enabled: !application.nil?, tip: application.nil? ? "Application not installed" : "" do
              ApplicationHelper.join_server(application, server)
            end
          end

          stack(width: 1.0, fill: true, scroll: true, margin_top: PADDING) do
            stack(width: 1.0, height: (@server_details_container.content_width / 640.0) * 360, tag: :map_image, background_image: safe_get_image(server.map_preview_image_path, fallback_path: "#{ROOT_PATH}/media/default_map_preview.png")) do
              caption(
                server.current_map,
                text_border: true,
                text_border_size: 1,
                text_border_color: palette(:dark_5, 0xaa),
                text_shadow: false,
                width: 1.0,
                height: 1.0,
                padding_bottom: HALF_PADDING,
                text_align: :center,
                text_v_align: :bottom,
                tip: server.current_map
              )
            end
            unless File.exist?(server.map_preview_image_path)
              Worker::Api.server_map_image(server) do |result, status|
                # If the requested image is still the needed image?
                next unless result.okay?

                map_image_container = find_element_by_tag(@server_details_container, :map_image)
                next unless map_image_container

                post_process_map_preview_image(result.data["image_path"])
                map_image_container.background_image = safe_get_image(result.data["image_path"])
              end
            end

            # misc. server details
            stack(width: 1.0, padding: HALF_PADDING, margin_top: PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY) do
              flow(width: 1.0) do
                stack(width: 1.0 / 3) do
                  caption "Map", text_wrap: :none, tip: "Map", width: 1.0
                  inscription server.current_map, text_wrap: :none, width: 1.0, tip: server.current_map
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  display_ping = server.ping == Worker::Api::GameServer::BAD_OR_UNKNOWN_PING ? "?" : format("%dms", server.ping)
                  caption "Ping", text_wrap: :none, tip: "Ping", width: 1.0
                  inscription display_ping, text_wrap: :none, width: 1.0, tip: display_ping
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  caption "Players", text_wrap: :none, tip: "Players", width: 1.0
                  inscription format("%d/%d", server.player_count, server.max_players), text_wrap: :none, width: 1.0, tip: format("%d/%d", server.player_count, server.max_players)
                end
              end

              flow(width: 1.0) do
                stack(width: 1.0 / 3) do
                  caption "Next Map", text_wrap: :none, tip: "Next Map", width: 1.0
                  inscription server.next_map, text_wrap: :none, width: 1.0, tip: server.next_map
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  caption "Time", text_wrap: :none, tip: "Time", width: 1.0
                  inscription server.time_elapsed, text_wrap: :none, width: 1.0, tip: server.time_elapsed
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  caption "Time Left", text_wrap: :none, tip: "Time Left", width: 1.0
                  inscription server.time_remaining, text_wrap: :none, width: 1.0, tip: server.time_remaining
                end
              end

              flow(width: 1.0) do
                stack(width: 1.0 / 3) do
                  caption "Region", text_wrap: :none, tip: "Region", width: 1.0
                  inscription server.region, text_wrap: :none, width: 1.0, tip: server.region
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  caption "Channel", text_wrap: :none, tip: "Channel", width: 1.0
                  inscription server.channel, text_wrap: :none, width: 1.0, tip: server.channel
                end
                stack(width: 1.0 / 3, margin_left: HALF_PADDING) do
                  caption "Version", text_wrap: :none, tip: "Version", width: 1.0
                  inscription server.version, text_wrap: :none, width: 1.0, tip: server.version
                end
              end
            end

            # team data
            server.teams.each do |team|
              # ignore empty, non-standard teams
              next if !team.id.between?(0, 1) && team.players.empty?

              stack(width: 1.0, margin_top: PADDING, padding: HALF_PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY) do
                tagline team.name, text_wrap: :none, tip: team.name

                flow(width: 1.0) do
                  stack(width: 1 / 4.0) do
                    caption "Score", text_wrap: :none, tip: "Score"
                    inscription team.score, text_wrap: :none, tip: team.score
                  end
                  stack(width: 1 / 4.0, margin_left: HALF_PADDING) do
                    caption "Kills", text_wrap: :none, tip: "Kills"
                    inscription team.kills, text_wrap: :none, tip: team.kills
                  end
                  stack(width: 1 / 4.0, margin_left: HALF_PADDING) do
                    caption "Deaths", text_wrap: :none, tip: "Deaths"
                    inscription team.deaths, text_wrap: :none, tip: team.deaths
                  end
                  stack(width: 1 / 4.0, margin_left: HALF_PADDING) do
                    caption "Players", text_wrap: :none, tip: "Players"
                    inscription format("%d/%d", team.players.size, server.max_players), text_wrap: :none, tip: format("%d/%d", team.players.size, server.max_players)
                  end
                end

                next if team.players.empty?

                flow(width: 1.0, height: 2, background: palette(:dark_5, 0xaa))

                flow(width: 1.0) do
                  stack(fill: true, margin_right: HALF_PADDING) do
                    inscription "Name", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Name"
                  end
                  stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                    inscription "Score", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Score"
                  end
                  stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                    inscription "Kills", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Kills"
                  end
                  stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                    inscription "Deaths", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Deaths"
                  end
                  # stack(width: 1 / 8.0, margin_right: HALF_PADDING) do
                  #   inscription "Ping", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Ping"
                  # end
                  # stack(width: 1 / 6.0) do
                  #   inscription "Time", width: 1.0, text_wrap: :none, font: FONT_BOLD, tip: "Time"
                  # end
                end

                team.players.sort_by(&:score).reverse.each_with_index do |player, i|
                  flow(width: 1.0, background: i.odd? ? 0 : palette(:dark_5, 0xaa)) do
                    stack(fill: true, margin_right: HALF_PADDING) do
                      inscription player.name, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.name
                    end
                    stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                      inscription player.score, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.score
                    end
                    stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                      inscription player.kills, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.kills
                    end
                    stack(width: 1 / 5.0, margin_right: HALF_PADDING) do
                      inscription player.deaths, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.deaths
                    end
                    # stack(width: 1 / 8.0, margin_right: HALF_PADDING) do
                    #   inscription player.ping, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.ping
                    # end
                    # stack(width: 1 / 5.0) do
                    #   inscription player.time, font: FONT_MONO, width: 1.0, text_wrap: :none, tip: player.time
                    # end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end
