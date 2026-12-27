# frozen_string_literal: true

# daisyUI 5 puts the input-* classes on the <label class="input"> that wraps a
# bare <input>, so the wrapper takes every variant Forms::Input takes.
RSpec.describe "Wrapped input" do
  let(:user) { build_model(:user, email: nil, search: nil) }

  def wrapper_classes(output) = output[/<label class="([^"]*)"/, 1]
  def input_classes(output) = output[/<input[^>]*class="([^"]*)"/, 1]

  def wrapped(...)
    render_form(user) { |f| f.render(f[:email].wrapped_input(...)) }
  end

  def bare(...)
    render_form(user) { |f| f.render(f[:email].input(...)) }
  end

  it "puts the documented color variant on the label, not on the input" do
    output = wrapped(:primary)

    expect(wrapper_classes(output)).to eq("input input-primary w-full")
    expect(input_classes(output)).to eq("grow")
  end

  DaisyUI::Input.modifiers.each_key do |modifier|
    it "gives the label the classes a bare input gets for :#{modifier}" do
      expect(wrapper_classes(wrapped(modifier))).to eq(input_classes(bare(modifier)))
    end
  end

  it "stacks variants like a bare input" do
    expect(wrapper_classes(wrapped(:primary, :lg, :ghost))).to eq(input_classes(bare(:primary, :lg, :ghost)))
  end

  [{ md: :lg }, { sm: %i[sm primary], lg: :xl }, { md: true }].each do |responsive|
    it "gives the label the responsive classes a bare input gets for #{responsive}" do
      output = wrapped(:primary, responsive:)

      expect(wrapper_classes(output)).to eq(input_classes(bare(:primary, responsive:)))
      expect(output).not_to include("responsive")
    end
  end

  it "keeps the markup without variants" do
    expect(wrapped).to include(
      '<label class="input w-full"><input type="text" name="user[email]" id="user_email" value="" class="grow"></label>'
    )
  end

  it "ignores the v4 :bordered variant" do
    expect(wrapper_classes(wrapped(:bordered))).to eq("input w-full")
  end

  it "replaces the default width with the caller's" do
    expect(wrapper_classes(wrapped(:sm, class: "w-36"))).to eq("input input-sm w-36")
  end

  it "drops the default width with full_width: false, like a bare input" do
    output = wrapped(:sm, full_width: false)

    expect(wrapper_classes(output)).to eq("input input-sm")
    expect(output).not_to include("full")
  end

  context "when the field is invalid" do
    before { user.errors.add(:email, "is invalid") }

    it "gives the label the error variant" do
      expect(wrapper_classes(wrapped)).to eq("input input-error w-full")
    end

    it "treats a caller's variants like a bare input does" do
      expect(wrapper_classes(wrapped(:primary, :lg))).to eq(input_classes(bare(:primary, :lg)))
      expect(wrapper_classes(wrapped(:error))).to eq("input input-error w-full")
    end
  end

  it "renders the documented example: a block of leading content" do
    output = render_form(user) do |f|
      f.render f[:search].wrapped_input(:primary) do
        f.span(class: "opacity-50") { "icon" }
      end
    end

    expect(output).to include(
      '<label class="input input-primary w-full"><span class="opacity-50">icon</span><input type="text" name="user[search]"'
    )
  end

  it "renders trailing content after the input" do
    expect(wrapped(:primary, trailing: ".com")).to match(%r{<input[^>]*>\.com</label>})
  end

  context "with the plain theme" do
    def plain(...)
      render_form(user, theme: :plain) { |f| f.render(f[:email].wrapped_input(...)) }
    end

    it "accepts and ignores the variants" do
      expect(plain(:primary, :lg, full_width: false)).to eq(plain)
      expect(plain).not_to include("class=")
    end

    it "accepts and ignores responsive variants" do
      expect(plain(responsive: { md: :lg })).to eq(plain)
    end

    it "flags an invalid field with aria-invalid only" do
      user.errors.add(:email, "is invalid")

      expect(plain(:primary)).to include("aria-invalid").and(satisfy { |html| !html.include?("class=") })
    end
  end
end
