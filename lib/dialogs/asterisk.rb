module W3DHubLauncher
  class Dialog
    class Asterisk < W3DHubLauncher::Dialog
      def setup
        super

        stack(width: 1.0, max_width: 800, height: 1.0, max_height: 640, style_class: [:dialog]) do
          flow(width: 1.0, background_nine_slice: NINE_SLICE_ROUNDED_TOP, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            banner "Direct Connect", width: 1.0, text_align: :center
          end

          stack(style_class: [:dialog_container]) do
            subtitle "Server Profile:"
            flow(width: 1.0) do
              list_box items: [ "W3D HUB" ], fill: true, margin_right: HALF_PADDING, **CTA_BUTTON_THEME

              button safe_get_image("#{ROOT_PATH}/media/icons/plus.png"), background_nine_slice: NINE_SLICE_ROUNDED_LEFT
              button safe_get_image("#{ROOT_PATH}/media/icons/minus.png"), background_nine_slice: NINE_SLICE_SQUARE, enabled: false
              button safe_get_image("#{ROOT_PATH}/media/icons/save.png"), background_nine_slice: NINE_SLICE_ROUNDED_RIGHT, enabled: false
            end

            stack(width: 1.0, margin_top: HALF_PADDING) do
              flow(width: 1.0) do
                stack(fill: true, margin_right: QUARTER_PADDING) do
                  para "Nickname:", width: 1.0
                  edit_line "", width: 1.0
                end
                stack(fill: true, margin_left: QUARTER_PADDING) do
                  para "Server Password:", width: 1.0
                  edit_line "", width: 1.0, type: :password
                end
              end
              flow(width: 1.0, margin_top: HALF_PADDING) do
                stack(fill: true, margin_right: QUARTER_PADDING) do
                  para "Server IP or Hostname:", width: 1.0
                  edit_line "", width: 1.0
                end
                stack(fill: true, margin_left: QUARTER_PADDING) do
                  para "Server Port:", width: 1.0
                  edit_line "", width: 1.0
                end
              end
            end

            para "Application:", margin_top: HALF_PADDING
            flow(width: 1.0) do
              list_box items: [ "Red Alert: A Path Beyond (Release)" ], fill: true, margin_right: HALF_PADDING

              button safe_get_image("#{ROOT_PATH}/media/icons/plus.png"), background_nine_slice: NINE_SLICE_ROUNDED_LEFT
              button safe_get_image("#{ROOT_PATH}/media/icons/minus.png"), background_nine_slice: NINE_SLICE_SQUARE, enabled: false
              button safe_get_image("#{ROOT_PATH}/media/icons/gear.png"), background_nine_slice: NINE_SLICE_ROUNDED_RIGHT, enabled: false
            end

            stack(width: 1.0, margin_top: HALF_PADDING) do
              para "Launch Arguments (Optional):"
              edit_line "", width: 1.0
            end

            para "IRC Profile (Optional):", margin_top: HALF_PADDING
            flow(width: 1.0) do
              list_box items: [ "nickname | target@irc.server" ], fill: true, margin_right: HALF_PADDING

              button safe_get_image("#{ROOT_PATH}/media/icons/plus.png"), background_nine_slice: NINE_SLICE_ROUNDED_LEFT
              button safe_get_image("#{ROOT_PATH}/media/icons/minus.png"), background_nine_slice: NINE_SLICE_SQUARE, enabled: false
              button safe_get_image("#{ROOT_PATH}/media/icons/gear.png"), background_nine_slice: NINE_SLICE_ROUNDED_RIGHT, enabled: false
            end
          end

          flow(width: 1.0, padding: PADDING, background_nine_slice: NINE_SLICE_ROUNDED_BOTTOM, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: 0) do
            button "Close" do
              pop_state
            end

            flow(fill: true)

            button "Single Player"

            flow(fill: true)

            button "Connect", **CTA_BUTTON_THEME do
              pop_state
            end
          end
        end
      end
    end
  end
end
