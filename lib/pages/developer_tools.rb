module W3DHubLauncher
  module Page
    class DeveloperTools < CyberarmEngine::Page
      include GuiExt

      def setup
        @game_directory = nil
        @leveledit_directory = nil
        @fds_directory = nil
        @game_data_directory = nil

        @game_executable = nil
        @artillery_executable = nil
        @mammoth_executable = nil

        @artillery_config = nil

        stack(width: 1.0, height: 1.0) do
          flow(width: 1.0) do
            tagline "Game project directory:"
            @working_directory = edit_line "/run/media/cyberarm/Storage/W3DHub/games/a-path-beyond/", fill: true
            button "Set" do
              value = @working_directory.value.gsub(TRAILING_SLASHES, "")

              Dir.glob(format("%s/*", value)).each do |path|
                next unless File.directory?(path)

                case File.basename(path)
                when /\Afds\z/i, /\Aserver\z/i
                  puts "FDS"
                  @fds_directory = path
                when /\Agame\z/i
                  puts "GAME!"
                  @game_directory = path

                  Dir.glob(format("%s/*", @game_directory)).each do |file|
                    pp file
                    case File.basename(file)
                    when /\Adata\z/i
                      @game_data_directory = file
                    when /\Agame.exe\z/i
                      @game_executable = file
                    end
                  end
                when /\Aleveledit\z/i, /\Amammoth\z/i
                  puts "MAMMOTH!"
                  @leveledit_directory = path

                  Dir.glob(format("%s/*", @leveledit_directory)).each do |file|
                    case File.basename(file)
                    when /\Aartillery.exe\z/i
                      @artillery_executable = file
                    when /\Amammoth.exe\z/i
                      @mammoth_executable = file
                    end
                  end
                end
              end

              artillery_json_path = Dir.glob(format("%s/*.json", @leveledit_directory)).find { |path| File.basename(path).match?(/\Aartillery.json\z/i) }
              @artillery_config = JSON.parse(File.read(artillery_json_path), allow_trailing_comma: true, allow_comments: true) if artillery_json_path

              populate_artillery
              populate_maps
            end
          end

          flow(width: 1.0, fill: true, margin_top: PADDING) do
            stack(fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, margin_right: PADDING, padding: HALF_PADDING) do
              title "ARTILLERY", width: 1.0, text_align: :center

              @artillery_container = stack(width: 1.0, fill: true, scroll: true) do
              end
            end

            stack(fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, margin_right: PADDING, padding: HALF_PADDING) do
              title "MAPS", width: 1.0, text_align: :center

              @maps_container = stack(width: 1.0, fill: true, scroll: true) do
              end
            end

            stack(fill: true, height: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, padding: HALF_PADDING) do
              title "SEARCH MIXES", width: 1.0, text_align: :center
              flow(width: 1.0, margin_bottom: HALF_PADDING) do
                @search_query = edit_line "", fill: true
                button safe_get_image("#{ROOT_PATH}/media/icons/zoom.png") do
                  next if @search_query.value.empty?

                  index = WestwoodLib::WWMixIndex.new(path: @game_data_directory)

                  pp index.entries.size
                  entries = index.entries.select { |k, v| k.include?(@search_query.value.upcase) }

                  @search_results_container.clear do
                    tagline "Found #{entries.size} matches"
                    entries.each do |key, values|
                      stack(width: 1.0) do
                        caption key
                        values.each do |v|
                          inscription v.path, margin_left: PADDING
                        end
                      end
                    end
                  end
                end
              end

              @search_results_container = stack(width: 1.0, fill: true, scroll: true) do
              end
            end
          end
        end
      end

      def populate_artillery
        pp hash
      end

      def populate_maps
        @maps_container.clear do
          @artillery_config["lvls"].each do |lvl|
            flow(width: 1.0, background_nine_slice: NINE_SLICE_ROUNDED, background_nine_slice_from_edge: NINE_SLICE_EDGE, background_nine_slice_color: ALPHA_GRAY, padding: HALF_PADDING, margin_bottom: PADDING) do
              base_name = File.basename(lvl, ".lvl")

              subtitle base_name, tip: base_name, text_wrap: :none, fill: true, margin_right: HALF_PADDING
              button safe_get_image("#{ROOT_PATH}/media/icons/wrench.png"), tip: "Open level in Mammoth" do
                mammoth_command = "wine #{@mammoth_executable} \"#{lvl}\""
                puts mammoth_command
                pwd = Dir.pwd
                Dir.chdir(@leveledit_directory)
                pid = Process.spawn(mammoth_command)
                Process.detach(pid)
                Dir.chdir(pwd)
              end
              button safe_get_image("#{ROOT_PATH}/media/icons/return.png"), tip: "Rebuild level"
              button safe_get_image("#{ROOT_PATH}/media/icons/right.png"), tip: "Launch map", **CTA_BUTTON_THEME do
                pid = Process.spawn("wine #{@game_executable} -map #{base_name}")
                Process.detach(pid)
              end
            end
          end
        end
      end
    end
  end
end
