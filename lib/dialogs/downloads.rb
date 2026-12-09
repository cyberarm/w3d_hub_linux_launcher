module W3DHubLauncher
  class Dialog
    class Downloads < W3DHubLauncher::Dialog
      def setup
        super

        stack(width: 1.0, max_width: 800, height: 1.0, max_height: 600, style_class: [:dialog]) do
          flow(width: 1.0) do
            banner "Downloads", width: 1.0, text_align: :center
          end

          stack(style_class: [:dialog_container]) do
            subtitle "Installing / Updating"
            stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, padding: HALF_PADDING, background_nine_slice_color: palette(:dark_5, 0x44), style_class: [:nine_slice_background]) do
              flow(width: 1.0) do
                tagline "GAME NAME (CHANNEL NAME)"
                flow(fill: true)
                button get_image("#{ROOT_PATH}/media/icons/stop.png"), tip: "Abort {{task}}?", **RED_BUTTON_THEME
              end

              flow(width: 1.0, margin_left: PADDING, margin_top: HALF_PADDING) do
                para "Downloading packages"
                flow(fill: true)
                para "1.50 GB / 2.74 GB", font: FONT_MONO
              end
              progress fraction: 0.63, width: 1.0, margin_left: PADDING

              flow(width: 1.0, margin_left: PADDING, margin_top: HALF_PADDING) do
                para "Overall progress"
                flow(fill: true)
                para "63.00%", font: FONT_MONO
              end
              progress fraction: 0.63, width: 1.0, margin_left: PADDING, fraction_background: palette(:green_5)

              flow(width: 1.0, margin_left: PADDING, margin_top: HALF_PADDING) do
                inscription "Estimated 04:23 remaining"
                flow(fill: true)
                button get_image("#{ROOT_PATH}/media/icons/pause.png"), tip: "Pause {{task}}?"
              end
            end

            subtitle "Up Next"
            3.times do |i|
              stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, background_nine_slice_color: palette(:dark_5, 0x44), style_class: [:nine_slice_background]) do
                flow(width: 1.0, padding: HALF_PADDING, height: 60) do
                  tagline "GAME NAME (CHANNEL NAME)", height: 1.0, text_v_align: :center

                  flow(fill: true)

                  button get_image("#{ROOT_PATH}/media/icons/up.png"), tip: "Move up in queue", enabled: i.nonzero?
                  button get_image("#{ROOT_PATH}/media/icons/down.png"), tip: "Move down in queue", enabled: i < 2
                  button get_image("#{ROOT_PATH}/media/icons/cross.png"), tip: "Remove from queue", margin_left: HALF_PADDING
                end
              end
            end

            subtitle "Completed"
            5.times do
              stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, background_nine_slice_color: palette(:dark_5, 0x44), style_class: [:nine_slice_background]) do
                flow(width: 1.0, padding: HALF_PADDING, height: 80) do
                  stack(height: 1.0) do
                    tagline "GAME NAME (CHANNEL NAME)"
                    inscription "4.4 GB downloaded"
                  end

                  flow(fill: true)

                  caption "Completed: TODAY 03:29", height: 1.0, text_v_align: :center
                end
              end
            end
          end

          flow(width: 1.0, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED_BOTTOM, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            flow(fill: true)

            button "Close", **CTA_BUTTON_THEME do
              pop_state
            end

            flow(fill: true)
          end
        end
      end
    end
  end
end
