# frozen_string_literal: true

# A textarea's value is its content. One that renders empty looks like a blank
# field, and saving the form then wipes what the record held.
RSpec.describe Forms::Textarea do
  let(:user) { build_model(:user, bio: "Ada & <Charles>\nsecond line") }
  let(:escaped) { "Ada &amp; &lt;Charles&gt;\nsecond line" }

  contents = { nil => "", "" => "", 42 => "42", 1.5 => "1.5", pending: "pending" }

  { "the daisy" => described_class, "the plain" => Forms::Plain::Textarea }.each do |theme, component|
    describe "#{theme} textarea" do
      it "renders its value as the element's content" do
        output = render_component(component.new(name: "user[bio]", value: "Hello"))

        expect(output).to match(%r{\A<textarea [^>]*name="user\[bio\]"[^>]*>Hello</textarea>\z})
      end

      contents.each do |value, content|
        it "renders #{value.inspect} as #{content.inspect}" do
          expect(render_component(component.new(value:))).to end_with(">#{content}</textarea>")
        end
      end

      it "escapes the value" do
        expect(render_component(component.new(value: user.bio))).to end_with(">#{escaped}</textarea>")
      end
    end
  end

  %i[daisy plain].each do |theme|
    context "with the #{theme} theme" do
      {
        "f.Textarea" => ->(form) { form.Textarea(:bio) },
        "f.field as: :textarea" => ->(form) { form.field(:bio, as: :textarea) },
        "f[:bio].textarea" => ->(form) { form.render(form[:bio].textarea) }
      }.each do |name, call|
        it "#{name} keeps the model's value" do
          output = render_form(user, theme:) { |form| call.call(form) }

          expect(output).to include(">#{escaped}</textarea>")
        end
      end

      it "keeps the value inside fields_for" do
        output = render_form(build_model(:account, owner: nil), theme:) do |form|
          form.fields_for(:owner, user) { |nested| nested.Textarea(:bio) }
        end

        expect(output).to include(">#{escaped}</textarea>")
      end
    end
  end

  it "keeps the value in the plain theme's rich textarea" do
    output = render_form(user, theme: :plain) { |form| form.rich_textarea(:bio) }

    expect(output).to include(">#{escaped}</textarea>")
  end
end
