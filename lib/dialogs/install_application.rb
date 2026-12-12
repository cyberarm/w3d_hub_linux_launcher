module W3DHubLauncher
  class Dialog
    class InstallApplication < W3DHubLauncher::Dialog
      def setup
        super

        @application = @options[:application]
        @channel = @options[:channel]
        @context = @options[:context]

        stack(width: 1.0, max_width: 800, height: 1.0, max_height: 480, style_class: [:dialog]) do
          flow(width: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_TOP, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            banner "Install Application", width: 1.0, text_align: :center
            title format("%s (%s)", @application.name, @channel.name), width: 1.0, text_align: :center
          end

          stack(style_class: [:dialog_container]) do
            subtitle "Installation path:"
            flow(width: 1.0) do
              @path_input = edit_line format("%s/%s/%s", MemCache[:settings].preferences.application_installation_directory, @application.id, @channel.id), fill: true
              button "Browse..." do
                Gosu.choose_folder(@path_input.value) do |file_list|
                  pp file_list

                  unless file_list.empty?
                    @path_input.value = file_list.first.gsub(TRAILING_SLASHES, "")
                  end
                end
              end
            end

            @path_input.subscribe(:changed) do |e, value|
              @install_button.enabled = File.directory?(value)
            end
          end

          flow(width: 1.0, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED_BOTTOM, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            button "Cancel" do
              pop_state
            end

            flow(fill: true)

            @install_button = button "Install", **CTA_BUTTON_THEME do
              pop_state

              Worker::Api.install_application(@application.id, @channel.id, @path_input.value) do |result, status|
                @context.handle_task_update(result, status)
              end
            end
          end
        end
      end
    end
  end
end
