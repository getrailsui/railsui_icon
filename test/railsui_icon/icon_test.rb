require "test_helper"
require "tmpdir"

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

  test "a name cannot reach files outside the icon folder" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "private.svg"), "<svg><desc>outside</desc></svg>")
      icons = File.join(RailsuiIcon.root, "lib/railsui_icon/icons/outline")
      name = Pathname(dir).realpath.join("private").relative_path_from(Pathname(icons).realpath).to_s
      assert File.exist?(File.join(icons, "#{name}.svg"))

      html = RailsuiIcon::Icon.new(name: name).render

      refute_includes html, "outside</desc>"
      assert_includes html, "Icon not found"
    end
  end

  test "every bundled icon has a valid name" do
    files = Dir[File.join(RailsuiIcon.root, "lib/railsui_icon/icons/{solid,outline,mini,micro}/*.svg")]

    assert_predicate files, :any?
    assert_empty files.map { |file| File.basename(file, ".svg") }.grep_v(RailsuiIcon::Icon::VALID_NAME)
  end

  test "an invalid variant raises" do
    assert_raises(ArgumentError) { RailsuiIcon::Icon.new(name: "user", variant: :invalid_variant) }
  end

  test "options of one render do not leak into the next" do
    first = RailsuiIcon::Icon.new(name: "star", options: {class: "one", fill: "red"}).render
    second = RailsuiIcon::Icon.new(name: "star", options: {class: "two"}).render

    assert_includes first, 'class="one"'
    assert_includes second, 'class="two"'
    refute_includes second, 'class="one"'
    refute_includes second, 'fill="red"'
  end

  test "each icon file is read once" do
    RailsuiIcon::Icon.parsed_files.clear
    3.times { RailsuiIcon::Icon.new(name: "star").render }

    assert_equal 1, RailsuiIcon::Icon.parsed_files.size
  end

  test "unknown icons are not kept" do
    RailsuiIcon::Icon.parsed_files.clear
    RailsuiIcon::Icon.new(name: "no-such-icon").render

    assert_equal 0, RailsuiIcon::Icon.parsed_files.size
  end
end
