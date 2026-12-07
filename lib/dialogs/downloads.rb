module W3DHubLauncher
  class Dialog
    class Downloads < W3DHubLauncher::Dialog
      def setup
        super

        stack(width: 1.0, max_width: 800, height: 1.0, max_height: 600, style_class: [:dialog]) do
          flow(width: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_TOP, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            banner "Downloads", width: 1.0, text_align: :center
          end

          stack(style_class: [:dialog_container]) do
            subtitle "Installing / Updating"
            stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, background: 0xff_252525) do
              flow(width: 1.0) do
                tagline "GAME NAME (CHANNEL NAME)"
                flow(fill: true)
                button "CANCEL", **RED_BUTTON_THEME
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
              progress fraction: 0.63, width: 1.0, margin_left: PADDING, fraction_background: 0xff_00ff00

              flow(width: 1.0, margin_left: PADDING, margin_top: HALF_PADDING) do
                inscription "Estimated 04:23 remaining"
                flow(fill: true)
                button "PAUSE"
              end
            end

            subtitle "Up Next"
            3.times do
              stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, background: 0xff_252525) do
                flow(width: 1.0) do
                  tagline "GAME NAME (CHANNEL NAME)"
                  flow(fill: true)
                  button "UP"
                  button "DOWN"
                  button "CANCEL", **RED_BUTTON_THEME
                end
              end
            end

            subtitle "Completed"
            5.times do
              stack(width: 1.0, margin_bottom: HALF_PADDING, margin_left: PADDING, background: 0xff_252525) do
                flow(width: 1.0) do
                  stack do
                    tagline "GAME NAME (CHANNEL NAME)"
                    inscription "4.4 GB downloaded"
                  end
                  flow(fill: true)
                  caption "Completed: TODAY 03:29"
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
