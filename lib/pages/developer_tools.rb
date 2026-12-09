module W3DHubLauncher
  module Page
    class DeveloperTools < CyberarmEngine::Page
      include GuiExt

      def setup
        flow(width: 1.0, height: 1.0) do
          banner "Coming Soon™", width: 1.0, height: 1.0, text_align: :center, text_v_align: :center
        end
      end
    end
  end
end
