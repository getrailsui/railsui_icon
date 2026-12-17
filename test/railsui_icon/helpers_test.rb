require "test_helper"
require "fileutils"

class HelpersTest < ActiveSupport::TestCase
  setup do
    RailsuiIcon.configuration = nil
    @view = Class.new { include RailsuiIcon::Helpers }.new
  end

  teardown { RailsuiIcon.configuration = nil }

  test "icon helper renders with default options" do
    html = @view.icon("star")

    assert_predicate html, :html_safe?
    assert_includes html, "<path"
  end

  test "icon helper uses the configured default variant" do
    RailsuiIcon.configure { |config| config.default_variant = :solid }

    assert_equal @view.icon("star", variant: :solid), @view.icon("star")
    refute_equal @view.icon("star", variant: :outline), @view.icon("star")
  end

  test "icon helper does not render its own options as attributes" do
    refute_includes @view.icon("star", variant: :solid), "variant="
  end

  test "custom_path prefers the exact path and falls back to the file name" do
    with_images("a/custom.svg" => "M1 1", "b/custom.svg" => "M2 2") do
      assert_includes @view.icon("x", custom_path: "a/custom.svg"), "M1 1"
      assert_includes @view.icon("x", custom_path: "/b/custom.svg"), "M2 2"
      assert_includes @view.icon("x", custom_path: "b/custom.svg"), "M2 2"
      assert_includes @view.icon("x", custom_path: Rails.root.join("app/assets/images/b/custom.svg")), "M2 2"
      assert_includes @view.icon("x", custom_path: "/elsewhere/custom.svg"), "<path"
    end
  end

  test "custom_path cannot leave the asset directories" do
    with_images("a/custom.svg" => "M1 1") do
      assert_includes @view.icon("x", custom_path: "../../../public/icon.svg"), "Icon not found"
    end
  end

  private

  def with_images(files)
    root = Rails.root.join("app/assets/images")
    files.each do |path, d|
      FileUtils.mkdir_p(root.join(path).dirname)
      File.write(root.join(path), %(<svg><path d="#{d}"/></svg>))
    end
    yield
  ensure
    files.each_key { |path| FileUtils.rm_rf(root.join(path).dirname) }
  end
end
