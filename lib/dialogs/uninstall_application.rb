module W3DHubLauncher
  class Dialog
    class UninstallApplication < W3DHubLauncher::Dialog
      def setup
        super

        @application = @options[:application] # settings application
        @app = @options[:app] # applications list application
        @channel = @options[:channel]
        @context = @options[:context]

        stack(width: 1.0, max_width: 800, height: 1.0, max_height: 480, style_class: [:dialog]) do
          flow(width: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_TOP, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            banner "Uninstall Application", width: 1.0, text_align: :center
            title format("%s (%s)", @app.name, @channel.name), width: 1.0, text_align: :center
          end

          stack(style_class: [:dialog_container]) do
            subtitle "Are you sure? This will delete everything in the installation directory.", margin_bottom: PADDING

            flow(width: 1.0) do
              edit_line @application.installation_path, tip: @application.installation_path, enabled: false, fill: true
              button "Open Folder", tip: @application.installation_path do
                SDL.OpenURL("file://#{@application.installation_path}")
              end
            end

            flow(width: 1.0, margin_top: HALF_PADDING) do
              @purge_data = toggle_button
              caption "Clean up screenshots, configuration files, and crashdumps?", fill: true
              button "Browse files", tip: MemCache[:settings].application_data_path(@application), text_size: PADDING do
                SDL.OpenURL("file://#{MemCache[:settings].application_data_path(@application)}")
              end
            end
          end

          flow(width: 1.0, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED_BOTTOM, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            button "Cancel" do
              pop_state
            end

            flow(fill: true)

            @install_button = button "Uninstall", **RED_BUTTON_THEME do
              pop_state

              Worker::Api.uninstall_application(@application.id, @channel.id, @purge_data.value) do |result, status|
                @context.handle_task_update(result, status)
              end
            end
          end
        end
      end
    end
  end
end
