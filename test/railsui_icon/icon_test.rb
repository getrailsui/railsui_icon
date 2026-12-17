require "test_helper"

class IconTest < ActiveSupport::TestCase
  setup { RailsuiIcon.configuration = nil }
  teardown { RailsuiIcon.configuration = nil }

  test "renders an existing icon without any configuration" do
    html = RailsuiIcon::Icon.new(name: "star").render

    assert_includes html, "<path"
    refute_includes html, "Icon not found"
  end

  test "warns when a custom path cannot be found" do
    html = RailsuiIcon::Icon.new(name: "star", custom_path: "/custom/icon/path/outline/user.svg").render

    assert_includes html, "Icon not found: star"
  end

  test "applies options as attributes" do
    html = RailsuiIcon::Icon.new(name: "star", options: {class: "custom-class", fill: "red"}).render

    assert_includes html, 'class="custom-class"'
    assert_includes html, 'fill="red"'
  end

  test "combines default and custom classes" do
    RailsuiIcon.configure { |config| config.default_class = {outline: "size-6"} }
    html = RailsuiIcon::Icon.new(name: "star", options: {class: "custom-class"}).render

    assert_includes html, 'class="size-6 custom-class"'
  end

  test "disable_default_class only keeps custom classes" do
    RailsuiIcon.configure { |config| config.default_class = "size-6" }
    html = RailsuiIcon::Icon.new(name: "star", options: {class: "custom-class", disable_default_class: true}).render

    assert_includes html, 'class="custom-class"'
    refute_includes html, "disable-default-class"
  end

  test "escapes the name in the not found warning" do
    html = RailsuiIcon::Icon.new(name: "<script>").render

    assert_includes html, "&lt;script&gt;"
  end

  test "an invalid variant raises" do
    assert_raises(ArgumentError) { RailsuiIcon::Icon.new(name: "user", variant: :invalid_variant) }
  end
end
