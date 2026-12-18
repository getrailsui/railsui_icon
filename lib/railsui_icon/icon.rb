require "concurrent/map"
require "nokogiri"

module RailsuiIcon
  class Icon
    VALID_VARIANTS = %i[solid outline mini micro].freeze

    # The name becomes part of a file path, so it can't contain dots or slashes
    VALID_NAME = /\A[a-z0-9-]+\z/

    # Options that configure the helper and aren't HTML attributes
    INTERNAL_OPTIONS = %i[variant custom_path disable_default_class class].freeze

    attr_reader :name, :variant, :options, :custom_path

    def initialize(name:, variant: RailsuiIcon.configuration.default_variant, options: {}, custom_path: nil)
      @name = name
      @variant = validate_variant(variant)
      @options = options
      @custom_path = custom_path
    end

    def render
      if custom_path
        render_custom_path(custom_path)
      else
        render_standard_icon
      end
    rescue => e
      Rails.logger.error "Failed to render icon: #{e.message}"
      warning
    end

    private

    def render_standard_icon
      return warning unless valid_name?
      return warning unless parsed? || file_exists?

      doc = parse_file
      svg = doc.children.find { |node| node.name == "svg" } || doc.at_css("svg")

      return warning unless svg

      update_svg_attributes(svg)
      apply_default_class(svg)

      doc.to_html
    end

    def render_custom_path(custom_path)
      return warning if custom_path.blank?

      asset_path = find_asset_path(URI.parse(custom_path.to_s).path)

      raise ArgumentError, "Asset path cannot be found" if asset_path.nil?

      # Read the SVG content
      svg_content = File.read(asset_path)
      doc = Nokogiri::HTML::DocumentFragment.parse(svg_content)
      svg = doc.at_css("svg")

      return warning unless svg

      update_svg_attributes(svg)
      apply_default_class(svg)

      doc.to_html
    rescue => e
      Rails.logger.error "Failed to render icon: #{e.message}"
      warning
    end

    # Looks for the exact path first, then for a file with the same name
    def find_asset_path(path)
      file_name = File.basename(path)

      find_in_asset_directories(path) ||
        Dir[images_directory.join("**", file_name)].first ||
        find_in_asset_directories(file_name)
    end

    def find_in_asset_directories(path)
      asset_directories.each do |directory|
        file = path.start_with?("#{directory}/") ? path : File.join(directory, path)
        file = File.expand_path(file)
        return file if file.start_with?("#{directory}/") && File.file?(file)
      end

      nil
    end

    def images_directory
      Rails.root.join("app/assets/images")
    end

    # config.assets only exists when Sprockets or Propshaft is loaded. Its paths
    # include the assets of engines.
    def asset_directories
      config = Rails.application.config
      paths = config.respond_to?(:assets) ? config.assets.paths : []

      [images_directory, *paths].map(&:to_s).uniq
    end

    def valid_name?
      VALID_NAME.match?(name.to_s)
    end

    def file_path
      @file_path ||= File.join(RailsuiIcon.root, "lib/railsui_icon/icons/#{variant}/#{name}.svg")
    end

    def parsed?
      self.class.parsed_files.key?(file_path)
    end

    def file_exists?
      File.exist?(file_path)
    end

    # The bundled icons never change while the app runs, so each file is read and
    # parsed once. Callers change the copy they get, never the cached original.
    def parse_file
      path = file_path

      self.class.parsed_files.compute_if_absent(path) do
        Nokogiri::HTML::DocumentFragment.parse(File.read(path).force_encoding("UTF-8"))
      end.dup
    end

    def update_svg_attributes(svg)
      update_svg_options(svg)
    end

    def update_svg_options(svg)
      options.except(*INTERNAL_OPTIONS).each do |key, value|
        svg[key.to_s.dasherize] = value
      end
    end

    def apply_default_class(svg)
      classes = disable_default_class? ? options[:class] : combine_classes_with_default_class
      svg[:class] = classes if classes.present?
    end

    def combine_classes_with_default_class
      default_class_list.concat(additional_class_list).uniq.join(" ")
    end

    def default_class_list
      default_class.split.compact
    end

    def additional_class_list
      (options[:class] || "").split.compact
    end

    def default_class
      config_default_class = RailsuiIcon.configuration.default_class
      config_default_class.is_a?(Hash) ? config_default_class[variant] : config_default_class.to_s
    end

    def disable_default_class?
      options[:disable_default_class]
    end

    def validate_variant(provided_variant)
      unless VALID_VARIANTS.include?(provided_variant.to_sym)
        raise ArgumentError, "Invalid variant: #{provided_variant}. Valid variants are: #{VALID_VARIANTS.join(", ")}"
      end

      provided_variant.to_sym
    end

    def warning
      "<svg><text>Icon not found: #{ERB::Util.html_escape(name)}</text></svg>"
    end

    class << self
      def parsed_files
        @parsed_files ||= Concurrent::Map.new
      end

      def render(**kwargs)
        new(**kwargs).render
      end
    end
  end
end
