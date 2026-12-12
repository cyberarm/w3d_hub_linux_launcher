module W3DHubLauncher
  class Task
    # ignore *.meta and paths.ini files
    IGNORED_FILES = [/\A.+\.meta\z/i, /\A.+\/paths\.ini\z/i, /(\/|\\)ttfs(\/|\\)packages\.dat\z/i].freeze

    STAGE_FETCH_MANIFEST = 1
    STAGE_VERIFY_FILES = 2
    STAGE_VERIFY_PACKAGES = 3
    STAGE_DOWNLOAD_PACKAGES = 4
    STAGE_INSTALL_FILES = 5
    STAGE_MAX = STAGE_INSTALL_FILES

    IndexedFile = Data.define(:type, :path)

    attr_reader :request_id, :application, :channel, :installed_version, :target_version, :status

    def initialize(request_id:, application:, channel:, installed_version:, target_version:, installation_path: nil)
      @request_id = request_id
      @application = application
      @channel = channel
      @installed_version = installed_version
      @target_version = target_version
      @installation_directory = installation_path&.gsub(TRAILING_SLASHES, "")

      pp self

      @status = Worker::Request::STATUS_PENDING

      @verification_data = Worker::Api::VerificationData.new("#{CACHE_PATH}/verification_data-#{@application.id}-#{@channel.id}.json")

      # caching mechinism for file path normalization
      @file_index = {}
      # manifests!
      @manifests = {}
      # files that must exist for a valid installation
      @manifest_files = []
      # files that should be removed
      @deleted_manifest_files = []
      # files needed to make installation valid for target version
      @required_manifest_files = []
      # packages to verify and/or download
      @packages = []

      # whether task should perform a per file checksum or just read it from the cache and
      # check file modification time and size
      @force_verification = false

      # Status progress reporting stage
      @stage = 0
      @stage_count = STAGE_MAX # manifests and package list building, verifying, downloading, installing

      setup
    end

    def setup
    end

    def start(worker)
      return unless status == Worker::Request::STATUS_PENDING

      @worker = worker

      @installation_directory ||= application_target_installation_directory&.gsub(TRAILING_SLASHES, "")

      update_stage_progress(label: "Starting...", fraction: 0.0)


      @status = Worker::Request::STATUS_BUSY

      v = execute

      @status = Worker::Request::STATUS_COMPLETE
      v
    end

    def abort_task!(reason = "")
      puts reason

      message_requester(Worker::Request::STATUS_ERROR, data: nil, error: reason)
      @status = Worker::Request::STATUS_ERROR

      raise reason
    end

    # high level methods

    def index_installation_directory
      return unless File.directory?(@installation_directory)

      Dir.glob("#{@installation_directory}/**/**").each do |path|
        add_to_file_index(path)
      end
    end

    def fetch_manifests(version = @target_version)
      update_stage_progress(label: "Fetching manifests...", fraction: 0.0)

      while (manifest = fetch_manifest(version))
        @manifests[version] = manifest

        version = manifest.base_version
        break unless version
        break if manifest.full?
      end
    end

    def build_package_list
      update_stage_progress(label: "Building package list...", fraction: 0.0)

      channel_manifests = []
      version = @target_version

      while(manifest = @manifests[version])
        channel_manifests << manifest

        version = manifest.base_version
      end

      files = []
      deleted_files = []
      channel_manifests.reverse.each_with_index do |manifest, i|
        update_stage_progress(label: "Building package list...", fraction: (i.to_f + 1) / channel_manifests.size)

        manifest.files.each do |file|
          if file.removed?
            files.delete_if { |f| f.name.casecmp?(file.name) }
            deleted_files << file

            next
          end

          # remove files that are total replacements, not patches
          files.delete_if { |f| f.name.casecmp?(file.name) } unless file.patch? && !file.full_and_patch?

          # exclude ignored files from consideration
          files.delete_if { |f| ignored_file?(f.name) }

          # add file to file list
          files << file
        end
      end

      @manifest_files = files
      @deleted_manifest_files = deleted_files

      update_stage_progress(label: "Building package list...", fraction: 1.0)
      @stage += 1
    end

    def verify_files
      update_stage_progress(label: "Verifying files...", fraction: 0.0)

      @required_manifest_files = @manifest_files.clone

      cached_checksums = {}

      # Process manifest game files in NEWEST to OLDEST order so that we don't erroneously flag
      #   valid files as invalid due to an OLDER version of the file being checked FIRST.
      @manifest_files.reverse.each_with_index do |file, i|
        break unless File.directory?(@installation_directory)

        # skip irrelevant older versions of files
        next unless @required_manifest_files.include?(file)

        file_path = normalize_path(file.name)

        next unless File.exist?(file_path) # && !File.directory?(file_path)

        update_stage_progress(label: "Verifying files (#{i + 1} / #{@manifest_files.size})", fraction: (i.to_f + 1) / @manifest_files.size)

        puts "verifying #{file_path}..."
        key = @verification_data.key(file.name)
        verification_data = @force_verification ? nil : @verification_data.unchanged?(key, checksum: file.checksum, file_path: file_path)

        # pp [key, @force_verification, verification_data, cached_checksums[file_path], file.checksum]
        # pp @verification_data.data(key)

        checksum = verification_data&.checksum || cached_checksums[file_path]

        # File exists, verification data for an older version exists, skip generationing file checksum
        if @force_verification || @verification_data.data(key).nil?
          # Use cached checksum if the file appears unchanged, otherwise recalculate it
          checksum = verification_data&.checksum || cached_checksums[file_path] || Digest::SHA256.file(file_path).hexdigest.upcase

          # Set or update cached verification data if files don't match
          @verification_data.set(key, checksum: checksum, file_path: file_path) unless verification_data
          cached_checksums[file_path] = checksum
        end

        if checksum == file.checksum
          @required_manifest_files.delete(file)

          # remove irrelevant older versions of the file from consideration
          @required_manifest_files.delete_if { |f| f.name.casecmp?(file.name) && f.version < file.version }
          puts "  verified:#{file.version}"
        else
          puts "  failed verification:#{file.version}"
        end
      end

      @verification_data.save

      update_stage_progress(label: "Verified files.", fraction: 1.0)

      @stage += 1
    end

    def fetch_packages
      update_stage_progress(label: "Verifying packages...", fraction: 0.0)

      required_packages = {}
      @required_manifest_files.each do |file|
        required_packages[file.version] ||= []

        next if required_packages[file.version].find { |pkg| pkg.casecmp?(file.package) }

        required_packages[file.version] << file.package
      end

      packages = required_packages.map do |version, packages|
        packages.map do |package_name|
          {
            category: @application.category,
            subcategory: @application.id,
            name: format("%s.zip", package_name),
            version: version.to_s
          }
        end
      end.flatten

      return if packages.empty?

      result = @worker.w3dhub_api.fetch_package_details(packages)

      unless result.okay?
        abort_task!("Failed to fetch required package details!")
      end

      response = JSON.parse(result.data)
      manifest_packages = response["packages"]&.map { |item| Worker::Api::LegacyManifestPackage.new(item) }
      if (failed_packages = manifest_packages.select(&:error?)) && !failed_packages.empty?
        abort_task!("Failed to retrieve packages details for: #{failed_packages.map { |pkg| "#{pkg.name}:#{pkg.version}: #{pkg.error}"}.join(', ') }")
      end

      @packages = manifest_packages

      packages_partially_valid_at = {}
      total_data_to_download_bytes = manifest_packages.sum { |pkg| pkg.file_size }

      manifest_packages.each_with_index do |pkg, i|
        update_stage_progress(label: "Verifying packages (#{i + 1} / #{manifest_packages.size})", fraction: (i.to_f + 1) / manifest_packages.size)

        file_path = package_cache_path(pkg)
        unless File.directory?(File.dirname(file_path))
          puts "creating directory: #{File.dirname(file_path)}"
          create_directory(File.dirname(file_path))
        end

        partially_valid_at = 0
        state = pkg.verify_file(file_path)
        if state.is_a?(Integer)
          puts "partially valid at: #{state} bytes (#{file_path})" # 20971520
          partially_valid_at = state
          total_data_to_download_bytes -= partially_valid_at
        else
          if state == true # completely verified, skip download!
            puts "skipping #{file_path}"
            partially_valid_at = pkg.file_size
            total_data_to_download_bytes -= pkg.file_size
          end
        end

        packages_partially_valid_at[pkg] = partially_valid_at
      end

      # Download packages
      @stage += 1

      update_stage_progress(label: "Downloading packages...", fraction: 0.0)

      barrier = Async::Barrier.new
      semaphore = Async::Semaphore.new(4, parent: barrier)
      total_data_downloaded_bytes = 0
      sample_downloaded_bytes = 0
      last_sample_time_ms = -10_000

      manifest_packages.each_with_index do |pkg, i|
        file_path = package_cache_path(pkg)
        partially_valid_at = packages_partially_valid_at[pkg]

        # Package was verified, skip download.
        next if partially_valid_at == pkg.file_size

        semaphore.async do
          result = if pkg.download_url
            puts "downloading #{pkg.download_url} to #{file_path}"
            @worker.w3dhub_api.download(pkg.download_url, path: file_path, headers: @worker.w3dhub_api.headers(range: partially_valid_at)) do |downloaded_bytes, total_downloaded_bytes, content_length|
              sample_downloaded_bytes += downloaded_bytes
              total_data_downloaded_bytes += downloaded_bytes

              if Gosu.milliseconds - last_sample_time_ms >= 1_000
                last_sample_time_ms = Gosu.milliseconds

                fraction = (total_downloaded_bytes + partially_valid_at) / pkg.file_size.to_f

                update_stage_progress(label: "Downloading #{W3DHubLauncher.format_size(total_data_downloaded_bytes)} / #{W3DHubLauncher.format_size(total_data_to_download_bytes)} [#{W3DHubLauncher.format_size(sample_downloaded_bytes)}/s]", fraction: (i.to_f + fraction) / manifest_packages.size)
                sample_downloaded_bytes = 0
              end
            end
          else
            puts "downloading #{pkg.name}:#{pkg.version.to_s} to #{file_path}"
            @worker.w3dhub_api.fetch_package(pkg, path: file_path, range: partially_valid_at) do |downloaded_bytes, total_downloaded_bytes, content_length|
              sample_downloaded_bytes += downloaded_bytes
              total_data_downloaded_bytes += downloaded_bytes

              if Gosu.milliseconds - last_sample_time_ms >= 1_000
                last_sample_time_ms = Gosu.milliseconds

                fraction = (total_downloaded_bytes + partially_valid_at) / pkg.file_size.to_f

                update_stage_progress(label: "Downloading #{W3DHubLauncher.format_size(total_data_downloaded_bytes)} / #{W3DHubLauncher.format_size(total_data_to_download_bytes)} [#{W3DHubLauncher.format_size(sample_downloaded_bytes)}/s]", fraction: (i.to_f + fraction) / manifest_packages.size)
                sample_downloaded_bytes = 0
              end
            end
          end

          abort_task!("Failed to download required package: #{pkg.name}:#{pkg.version} (#{result.error})") unless result.okay?
        end

        # Wait for downloads to finish or fail out
        barrier.wait

        if @status == Worker::Request::STATUS_ERROR
          raise "Failure."
        end
      end

      update_stage_progress(label: "Downloaded packages.", fraction: 1.0)

      @stage += 1
    end

    def install_packages
      update_stage_progress(label: "Installing...", fraction: 0.0)

      create_directory(@installation_directory)

      processed_packages = {}
      @required_manifest_files.each_with_index do |manifest_file, i|
        package = @packages.find do |pkg|
          pkg.name.casecmp?("#{manifest_file.package}.zip") && manifest_file.version == pkg.version
        end
        package_path = package_cache_path(package)

        next if processed_packages[package_path]

        if manifest_file.patch? && !manifest_file.full_and_patch?
          # Pre-sorted list of manifest files to bring target file up to date
          patch_manifest_files = @required_manifest_files.select { |m| m.name.casecmp?(manifest_file.name) && m.patch? && !m.full_and_patch? }
          pp patch_manifest_files
          update_stage_progress(label: "Installing (#{i + patch_manifest_files.size} / #{@required_manifest_files.size})", fraction: (i.to_f + patch_manifest_files.size)/ @required_manifest_files.size)
          apply_patches(patch_manifest_files, processed_packages)
        else
          update_stage_progress(label: "Installing (#{i + 1} / #{@required_manifest_files.size})", fraction: (i.to_f + 1)/ @required_manifest_files.size)
          unzip(manifest_file, package_path)
        end

        processed_packages[package_path] = manifest_file
      end

      @verification_data.save
    end

    def remove_deleted_files
      update_stage_progress(label: "Removing files...", fraction: 1.0)

      @deleted_manifest_files.each do |manifest_file|
        file_path = normalize_path(manifest_file.name)

        if File.exist?(file_path) && !File.directory?(file_path)
          puts "Removing file: #{file_path}"
          File.delete(file_path)
          key = @verification_data.key(manifest_file.name)
          @verification_data.delete(key)

          remove_from_file_index(file_path)
        end
      end

      @verification_data.save
    end

    def write_paths_ini
      File.open(normalize_path("data/paths.ini"), "w") do |file|
        file.puts("[paths]")
        file.puts("RegBase=W3D Hub")
        file.puts("RegClient=#{@application.category}\\#{@application.id}-#{@channel.id}")
        file.puts("RegFDS=#{@application.category}\\#{@application.id}-#{@channel.id}-server")
        file.puts("FileBase=W3D Hub");
        file.puts("FileClient=#{@application.category}\\#{@application.id}-#{@channel.id}")
        file.puts("FileFDS=#{@application.category}\\#{@application.id}-#{@channel.id}-server")

        file.puts("UseRenFolder=#{@channel.extended_data("usesRenFolder", false)}")
      end
    end

    # updated, repaired, and moved applications will overwrite existing application data in settings
    def mark_application_installed
      app = Worker::Api::Settings::Application.create(
        id: @application.id,
        channel: @channel.id,
        version: @target_version.to_s,
        installation_path: @installation_directory,
        wine_prefix_path: "",
        launch_command: "%COMMAND%",
        timestamp: Time.now.to_i
      )

      @stage = @stage_count
      update_stage_progress(label: "Done.", fraction: 1.0)

      # delay delivery of completion status so UI can display completed progress.
      sleep 1

      @status = Worker::Request::STATUS_COMPLETE
      message_requester(Worker::Request::STATUS_COMPLETE, data: { application: app, state: :installed })

      puts "APPLICATION: #{@application.name} #{@application.id}:#{@channel.id}:#{@target_version} installed."
    end

    def mark_application_uninstalled
      @status = Worker::Request::STATUS_COMPLETE
      message_requester(Worker::Request::STATUS_COMPLETE, data: {})
    end

    # helper functions

    def message_requester(status = Worker::Request::STATUS_IN_PROGRESS, data:, error: nil)
      @worker.message_requester(request_id: @request_id, status: status, data: data, error: error)
    end

    def update_stage_progress(label:, fraction:)
      total_fraction = (@stage / @stage_count.to_f) + ((1.0 / @stage_count) * fraction)

      message_requester(data: { status: { title: "#{@task_verb} #{@application.name} (#{@channel.name})", label: label, fraction: fraction, total_fraction: total_fraction } } )
    end

    def application_target_installation_directory
      target_application = @worker.settings.applications.find { |app| app.id == @application.id && app.channel == @channel.id }
      if target_application
        target_application.installation_path
      else
        format("%s/%s/%s", @worker.settings.preferences.application_installation_directory, @application.id, @channel.id)
      end
    end

    def package_cache_path(package)
      directory = @worker.settings.preferences.launcher_package_cache_directory

      if package.version?
        format("%s/%s/%s/%s", directory, @application.id, package.version.to_s, package.name)
      else
        format("%s/%s/%s", directory, @application.id, package.name)
      end
    end

    def ignored_file?(path)
      IGNORED_FILES.any? { |regex| path.match?(regex) }
    end

    def create_directory(path)
      path.gsub!("\\", "/")

      # directory doesn't exists, create it!
      unless File.directory?(path)
        FileUtils.mkdir_p(path)

        add_directory_to_file_index(path)
      end
    end

    # add EXISTING file or directory to index
    def add_to_file_index(path)
      path.gsub!("\\", "/")

      @file_index[path.downcase] = IndexedFile.new(File.directory?(path) ? :directory : :file, path)
    end

    # add EXISTING directory to file index, walking up the directory tree until existing directory entries are found
    # NOTE: this will **NOT** "scan" the directory for new directories or files
    def add_directory_to_file_index(path)
      path.gsub!("\\", "/")

      segments = path.split("/")
      sub_path = path
      until (file_index = @file_index[sub_path.downcase])
        @file_index[sub_path.downcase]

        segments.pop

        break if segments.empty?

        sub_path = segments.join("/")
      end
    end

    def remove_from_file_index(path)
      path.gsub!("\\", "/")

      @file_index.delete(path.downcase)
    end

    # And behold, the backslashes were slain and the path deemed sane!
    def normalize_path(base_path)
      base_path = base_path.gsub("\\", "/")
      path = "#{@installation_directory}/#{base_path}".gsub("\\", "/")

      # try to find exact, existing match
      index_file = @file_index[path.downcase]
      return index_file.path if index_file

      # try to find directory structure
      if (index_directory = @file_index[File.dirname(path).downcase])
        return format("%s/%s", index_directory.path, File.basename(path))
      end

      # walk directories to see if we have a partial path match
      sub_paths = base_path.split("/")
      sub_paths.pop # drop file name from sub path reconstruction
      unless sub_paths.empty?
        partial_index_directory = nil
        sub_path = format("%s/%s", @installation_directory, sub_paths.shift).downcase
        while (partial_index_directory = @file_index[sub_path.downcase])
          sub_path = format("%s/%s", sub_path, sub_paths.shift)
        end

        if partial_index_directory
          if sub_paths.empty? # we've found the path!
            return format("%s/%s", partial_index_directory.path, File.basename(base_path))
          else # we has a directory or two that don't exist, downcase them, and then head out to the pub!
            return format("%s/%s/%s", partial_index_directory.path, sub_paths.map(&:downcase).join("/"), File.basename(base_path))
          end
        end
      end

      # path doesn't exist, convert directories to lower-case, and use provided file case
      if File.basename(path) == base_path # base_path doesn't have a sub directory
        format("%s/%s", File.dirname(path), File.basename(path))
      else # base_path has sub directory/directories
        format("%s/%s/%s", @installation_directory, File.dirname(base_path).downcase, File.basename(path))
      end
    end

    def fetch_manifest(version)
      result = @worker.w3dhub_api.fetch_package_details([
        {
          category: "games",
          subcategory: @application.id,
          name: "manifest.xml",
          version: version
        }
      ])

      return result unless result.okay?

      response = JSON.parse(result.data)
      manifest_package = response["packages"]&.map { |item| Worker::Api::LegacyManifestPackage.new(item) }&.first

      if manifest_package.nil? || manifest_package.error?
        pp manifest_package
        abort_task!("Failed to fetch package details for manifest #{version}")
      end

      # FIXME: check if locally downloaded manifest is still valid, if present.
      file_path = package_cache_path(manifest_package)

      create_directory(File.dirname(file_path))

      result = if manifest_package.download_url
                 @worker.w3dhub_api.download(manifest_package.download_url, path: file_path)
               else
                 @worker.w3dhub_api.fetch_package(manifest_package, path: file_path)
               end

      if result.okay?
        return Worker::Api::LegacyManifest.new(package_cache_path(manifest_package))
      else
        pp result
        abort_task!("Failed to fetch manifest #{version}")
      end
    end

    def apply_patches(patch_manifest_files, processed_packages)
      temp_patch_files = {}
      handled_packages = []
      target_manifest_file = patch_manifest_files.last

      # Unpack all patch files
      patch_manifest_files.each do |manifest_file|
        f = Tempfile.create

        package = @packages.find do |pkg|
          pkg.name.casecmp?("#{manifest_file.package}.zip") && manifest_file.version == pkg.version
        end

        package_path = package_cache_path(package)

        puts "unpacking patch..."
        unzip(false, package_path, output_path: f.path)

        temp_patch_files[manifest_file] = f
        handled_packages << package_path
      end

      # Apply all patch files
      target_path = normalize_path(target_manifest_file.name)

      puts "loading target mix metadata... (#{target_path})"
      target_mix = WestwoodLib::WWMix.new(path: target_path)
      raise target_mix.error_reason unless target_mix.load

      patch_manifest_files.each do |manifest_file|
        apply_patch(manifest_file, temp_patch_files[manifest_file], target_mix)
      end

      # Commit changes
      Tempfile.create do |temp|
        temp_mix = WestwoodLib::WWMix.new(path: temp.path, encrypted: target_mix.encrypted?)
        target_mix.entries.each { |e| temp_mix.add_entry(entry: e, replace: true) }
        puts "writing file..."
        raise temp_mix.error_reason unless temp_mix.save

        puts "copying file..."
        FileUtils.cp(temp.path, target_path)

        key = @verification_data.key(target_manifest_file.name)
        @verification_data.set(key, checksum: target_manifest_file.checksum, file_path: target_path)
      end

      handled_packages.each do |path|
        processed_packages[path] = true
      end

      # Cleanup
      temp_patch_files.values.each do |f|
        f.close
        File.unlink(f.path)
      end
    end

    def apply_patch(manifest_file, patch_path, target_mix)
      puts "reading patch data for #{manifest_file.package}..."
      patch_mix = WestwoodLib::WWMix.new(path: patch_path)
      raise patch_mix.error_reason unless patch_mix.load

      patch_entry = patch_mix.entries.find { |e| e.name.casecmp?(".w3dhub.patch") || e.name.casecmp?(".bhppatch") }
      patch_entry.read
      # "remove" patch meta file from patch before copying patch data
      patch_mix.entries.delete(patch_entry)

      patch_info = JSON.parse(patch_entry.blob)

      patch_info["removedFiles"].each do |file|
        puts "removing file from target: #{file}"
        target_mix.entries.delete_if { |e| e.name.casecmp?(file) }
      end

      patch_info["updatedFiles"].each do |file|
        puts "adding/updating file from target: #{file}"
        entry = patch_mix.entries.find { |e| e.name.casecmp?(file) }
        target_mix.add_entry(entry: entry, replace: true)
      end
    end

    def unzip(manifest_file, zip_path, output_path: nil)
      stream = Zip::InputStream.new(File.open(zip_path))

      while(entry = stream.get_next_entry)
        file_path = output_path || normalize_path(entry.name)

        next if ignored_file?(file_path)

        pp file_path

        create_directory(File.dirname(file_path)) unless output_path

        File.open(file_path, "wb") do |f|
          entry_stream = entry.get_input_stream

          while(chunk = entry_stream.read(32_000_000))
            f.write(chunk)
          end
        end


        # the manifest file we receive MIGHT NOT be for the current zip file entry
        # so look it up to be safe
        if manifest_file
          manifest = @manifests[manifest_file.version]
          if manifest
            entry_manifest_file = manifest.files.find do |f|
              f.name.gsub("\\", "/").downcase == entry.name.gsub("\\", "/").downcase
            end

            if entry_manifest_file
              key = @verification_data.key(entry.name)
              @verification_data.set(key, checksum: entry_manifest_file.checksum, file_path: file_path)
            end
          end
        end

        add_to_file_index(file_path)
      end
    end
  end
end

# def execute_task
#   show_application_taskbar

#   fail_fast
#   return false if failed?

#   fetch_manifests
#   return false if failed?

#   build_package_list
#   return false if failed?

#   remove_deleted_files
#   return false if failed?

#   verify_files
#   return false if failed?

#   fetch_packages
#   return false if failed?

#   verify_packages
#   return false if failed?

#   unpack_packages
#   return false if failed?

#   create_wine_prefix
#   return false if failed?

#   install_dependencies
#   return false if failed?

#   write_paths_ini
#   return false if failed?

#   mark_application_installed
#   return false if failed?

#   sleep 1
#   hide_application_taskbar

#   true
# end
