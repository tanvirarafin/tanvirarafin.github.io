# based on https://distresssignal.org/busting-css-cache-with-jekyll-md5-hash
# https://gist.github.com/BryanSchuetz/2ee8c115096d7dd98f294362f6a667db
module Jekyll
  module CacheBust
    class CacheDigester
      require 'digest/md5'
      require 'pathname'

      attr_accessor :file_name, :directory

      def initialize(file_name:, directory: nil)
        self.file_name = file_name
        self.directory = directory
      end

      def digest!
        [file_name, '?', Digest::MD5.hexdigest(file_contents)].join
      end

      private

      def directory_files_content
        target_path = File.join(directory, '**', '*')
        contents = Dir[target_path].sort.map { |f| File.read(f) unless File.directory?(f) }.join
        # The compiled stylesheet also depends on its Sass entry point.
        entry = 'assets/css/main.scss'
        contents += File.read(entry) if File.exist?(entry)
        contents
      end

      def file_content
        local_file_name = file_name.slice((file_name.index('assets/')..-1))
        File.read(local_file_name)
      end

      def file_contents
        is_directory? ? file_content : directory_files_content
      end

      def is_directory?
        directory.nil?
      end
    end

    def bust_file_cache(file_name)
      CacheDigester.new(file_name: file_name, directory: nil).digest! + purge_stamp(file_name)
    end

    def bust_css_cache(file_name)
      # Sass partials live in _sass/ (not assets/_sass/); hashing a missing
      # directory produced a constant MD5 and browsers kept stale CSS.
      CacheDigester.new(file_name: file_name, directory: '_sass').digest! + purge_stamp(file_name)
    end

    private

    # The deploy runs PurgeCSS over assets/css/*.css after the build, so what a
    # stylesheet serves also depends on which classes the pages use. Hashing the
    # source alone left bootstrap.min.css at the same URL when the navbar moved
    # from navbar-expand-sm to navbar-expand-lg, and cached copies kept the menu
    # collapsed. Tie these files to the build so new pages never get old CSS.
    def purge_stamp(file_name)
      return '' unless file_name.include?('assets/css/') && file_name.end_with?('.css')

      site = @context.registers[:site]
      "&build=#{site.time.to_i}"
    end
  end
end

Liquid::Template.register_filter(Jekyll::CacheBust)