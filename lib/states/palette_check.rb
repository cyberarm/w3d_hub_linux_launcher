module W3DHubLauncher
  class States
    class PaletteCheck < W3DHubLauncher::State
      def setup
        super

        stack(width: 1.0, height: 1.0, padding: PADDING, background: 0xff_252525) do
          PALETTE.keys.each_slice(5) do |set|
            flow(width: 1.0, height: 1.0 / 9) do
              set.each do |key|
                palette_color = Gosu::Color.new(palette(key))
                button key, margin: QUARTER_PADDING, color: palette_color.value > 0.75 ? Gosu::Color::BLACK : Gosu::Color::WHITE, background_nine_slice_color: palette_color, width: 1.0 / 5, height: 1.0
              end
            end
          end
        end
      end
    end
  end
end
