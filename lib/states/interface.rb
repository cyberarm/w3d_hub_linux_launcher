module W3DHubLauncher
  class States
    class Interface < W3DHubLauncher::State
      attr_reader :application_task_status_bar_container, :background_image_container

      def setup
        super

        if MemCache[:account_session_expired]
          # FIXME: delelte this after a successful re-sign in
          # MemCache.delete(:account_session_expired)

          after(500) do
            case MemCache[:account_session_expired]
            when :expired
              dialog(
                Dialog::Confirm,
                title: "Sign In Again?",
                message: "Your session has expired.",
                accept_label: "Continue",
                cancel_label: "Close",
                accept_callback: -> { dialog(Dialog::Account) }
              )
            when :backend
              dialog(
                Dialog::Alert,
                title: "Failed To Refresh Session",
                message: "The authentication service might not be accessible.\n\n"\
                         "An attempt to automatically refresh the session failed.\n\n"\
                         "You might not be able to access some games or servers."
              )
            end
          end
        end

        # root container - background image
        @background_image_container = stack(width: 1.0, height: 1.0, background_image: safe_get_image("#{ROOT_PATH}/media/background.png"), background_image_mode: :fill) do
          # root container - background image tint
          stack(width: 1.0, height: 1.0, background: ALPHA_BLACK) do
            @offline_mode_status_container = flow(width: 1.0, visible: window.offline_mode?) do
              inscription "Uplink error: Offline", font: FONT_MONO, color: palette(:orange_3), width: 1.0, text_align: :center
            end

            # content container
            stack(width: 1.0, fill: true, margin: PADDING) do
              # header bar container
              flow(width: 1.0, height: 100, margin_bottom: PADDING) do |c|
                # logo + menu button
                button(safe_get_image("#{ROOT_PATH}/media/logo.png"), height: 1.0, background: 0, border_color: 0, hover: { background: 0 }, active: { background: 0, color: palette(:light_1) }) do |btn|
                  menu(parent: btn) do
                    menu_item("Settings") do
                      dialog(Dialog::LauncherSettings)
                    end
                    menu_item("About") do
                      dialog(Dialog::About)
                    end
                    menu_item("Exit") do
                      window.close
                    end
                  end.show
                end

                # navigation bar container
                stack(fill: true, height: 1.0) do
                  # stack(fill: true)

                  # navigation container
                  flow(width: 1.0, fill: true) do
                    link("GAMES",height: 1.0, text_v_align: :center, font: FONT_BLACK, margin_left: PADDING) { page(Page::Games) }
                    link("SERVERS",height: 1.0, text_v_align: :center, font: FONT_BLACK, margin_left: PADDING) { page(Page::ServerBrowser) }
                    link("DEVELOPER TOOLS",height: 1.0, text_v_align: :center, font: FONT_BLACK, margin_left: PADDING) { page(Page::DeveloperTools) } if DEVELOPER_MODE
                    stack(fill: true)
                    stack(v_align: :center) do
                      button safe_get_image("#{ROOT_PATH}/media/icons/import.png"), height: 40, padding_left: QUARTER_PADDING, padding_right: QUARTER_PADDING, tip: "Downloads" do |img|
                        dialog(Dialog::Downloads)
                      end
                    end
                  end
                  # application task status bar container
                  @application_task_status_bar_container = stack(width: 1.0, fill: true, margin_left: PADDING, visible: false) do
                    flow(width: 1.0) do
                      para "Updating Red Alert: A Path Beyond (Release)", tag: :status_bar_title
                      stack(fill: true)
                      para "Fetching manifests...", tag: :status_bar_label
                    end
                    # task substep progress
                    progress(width: 1.0, fraction: 0.0, tag: :status_bar_progress)
                    flow(height: 2)
                    # overall task progress
                    progress(width: 1.0, fraction: 0.0, tag: :status_bar_progress_total, fraction_background: palette(:green_5))
                  end
                end

                # self account container
                @account_container = flow(width: 400, height: 80, margin_left: LARGE_PADDING) do
                end
                populate_account_information
              end

              # layout container
              flow(width: 1.0, fill: true) do
                # page host container
                @page_host = stack(fill: true, height: 1.0) do
                end

                # battleview/friends container
                @battleview_container = stack(width: 400, height: 1.0, margin_left: LARGE_PADDING, visible: false) do
                  # friend management container
                  flow(width: 1.0, height: 60) do
                    flow(width: 1.0, v_align: :center) do
                      button safe_get_image("#{ROOT_PATH}/media/icons/singleplayer.png"), height: 1.0
                      button safe_get_image("#{ROOT_PATH}/media/icons/gear.png"), height: 1.0, margin_left: HALF_PADDING
                      edit_line "", margin_left: HALF_PADDING, fill: true, height: 1.0
                    end
                  end

                  # friends/clanmates list container
                  stack(width: 1.0, fill: true, margin_top: LARGE_PADDING, scroll: true) do
                    50.times do |i|
                      # friend container
                      widget(width: 1.0, height: 68, padding_top: HALF_PADDING, padding_bottom: HALF_PADDING, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0, hover: { background_nine_slice_color: ALPHA_GRAY }, active: { background_nine_slice_color: ALPHA_BLACK }) do |w|
                        w.subscribe(:clicked_left_mouse_button) do
                          puts "HELLO THERE"
                        end


                        # friend avatar container
                        stack(width: 48 + HALF_PADDING, height: 1.0, margin_left: HALF_PADDING, background_image: rounded_avatar(safe_get_image("#{ROOT_PATH}/media/default.png")), background_image_mode: :fill) do
                          stack(width: 12, height: 12, v_align: :bottom, h_align: :right, background_image: safe_get_image("#{ROOT_PATH}/media/ui/circle_small.png"), background_image_color: palette(:green_5))
                        end
                        # friend name and status container
                        stack(fill: true, height: 1.0, margin_left: HALF_PADDING, margin_right: HALF_PADDING) do
                          stack(width: 1.0, v_align: :center) do
                            caption ["Silverlight", "PXD2000", "Alstar", "SteelGhost", "FRAYDO"].sample, text_wrap: :none
                            inscription "RA_Under • 13:52", text_wrap: :none, margin_top: -HALF_PADDING
                          end
                        end
                        # friend active application container
                        stack(width: 48, height: 1.0, margin_right: HALF_PADDING, background_image: safe_get_image("#{ROOT_PATH}/media/logo.png"), background_image_mode: :fill)
                      end
                    end
                  end
                end
              end
            end
          end
        end

        page(Page::Games)
      end

      def hide_battleview_panel
        @battleview_container.hide
      end

      def show_battleview_panel
        @battleview_container.show
      end

      def populate_account_information
        account = MemCache[:settings].account
        avatar_path = account ? "#{CACHE_PATH}/avatar_#{account&.user_id}#{File.extname(account&.avatar_uri)}" : nil

        @account_container.clear do
          # self avatar container
          stack(width: 80, height: 1.0, background_image: rounded_avatar(safe_get_image(avatar_path || "#{ROOT_PATH}/media/default.png")), tag: :account_avatar) do
            # self online state container
            stack(
              width: 20,
              height: 20,
              v_align: :bottom,
              h_align: :right,
              background_image: safe_get_image("#{ROOT_PATH}/media/ui/circle_small.png"),
              background_image_color: palette(:dark_1),
              tag: :account_online_state
            ) do
              if account.signed_in?
                image safe_get_image("#{ROOT_PATH}/media/ui/circle_small.png"), width: 1.0, height: 1.0, color: palette(:green_5), padding: 2
              end
            end
          end

          stack(fill: true, height: 1.0, margin_left: HALF_PADDING) do
            flow(fill: true)
            # self name
            caption account.signed_in? ? account.displayname : MemCache[:settings].preferences.nickname, font: FONT_BLACK, text_wrap: :none, width: 1.0, tag: :account_name

            if account.signed_in?
              # self set online state
              link "Online ▼", text_size: 18 do |l|
                menu(parent: l) do
                  menu_item("Online")
                  menu_item("Do Not Disturb")
                  menu_item("Away")
                  menu_item("Invisible")
                  menu_item("Sign Out") do
                    # sign out
                  end
                end.show
              end
            else
              button "Sign In", text_size: 18 do
                dialog(Dialog::Account)
              end
            end
            flow(fill: true)
          end
        end

        if account && !account.avatar_uri.empty?
          img = find_element_by_tag(@account_container, :account_avatar)

          remote_image(avatar_path, url: account.avatar_uri, element: img) do |e, path|
            e&.background_image = rounded_avatar(safe_get_image(path))
          end
        end
      end

      def button_up(id)
        super

        # @battleview_container.toggle if id == Gosu::KB_F8
      end
    end
  end
end
