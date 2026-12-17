# frozen_string_literal: true

require "action_view"

module RailsuiIcon
  module Helpers
    include ActionView::Helpers::AssetUrlHelper

    def icon(name, options = {})
      variant = options[:variant] || RailsuiIcon.configuration.default_variant
      result = RailsuiIcon::Icon.render(name: name, variant: variant, options: options, custom_path: options[:custom_path])

      result.html_safe
    end
  end
end
