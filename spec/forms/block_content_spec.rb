# frozen_string_literal: true

# A block given to a component, or to a builder method that takes one, must
# reach the page. Phlex 3 hands a block given to `new` to `initialize`, which
# drops it without an error, so a component is rendered with
# `render(Component.new(...), &)`, and one that is returned to the caller keeps
# its block with `with_content`. Every component and every builder method is
# covered: a new one is picked up here, and fails until it renders its block or
# is listed as taking none.
Zeitwerk::Loader.eager_load_namespace(Forms)

module BlockContent
  CONTENT = "<span>the content</span>"
  Item = Struct.new(:id, :name)

  # Void elements, and components that render only their own arguments.
  NO_CONTENT = %w[
    Checkbox CheckboxGroup ChoicesSelect CollectionCheckBox EmailField FieldError FieldHint FileInput Hidden Input
    PasswordField Radio Range RootlessTagField Select TagField Textarea TimeZoneSelect Toggle
  ].freeze

  # The plain theme fills the rich_textarea role with a bare <textarea>.
  NO_CONTENT_METHODS = { plain: %i[rich_textarea rich_text_area] }.freeze

  REQUIRED_OPTIONS = {
    "CheckboxGroup" => { name: "tags[]", id: "tags", options: [] },
    "CollectionCheckBox" => { name: "tags[]", id: "tags_1", value: "1", checked: false },
    "CollectionLabel" => { for_id: "tags_1", text: "Ruby" },
    "Form" => { url: "/users" },
    "Base" => { url: "/users" },
    "RichTextarea" => { name: "user[bio]" },
    "RootlessTagField" => { name: "user[tags]", id: "user_tags" },
    "TagField" => { name: "user[tags]", id: "user_tags" }
  }.freeze

  ARGUMENTS = {
    Label: [:email], Control: [:email], rich_textarea: [:bio], rich_text_area: [:bio],
    fields_for: [:address, Object.new],
    collection_check_boxes: [:tags, [Item.new(1, "Ruby")], :id, :name]
  }.freeze

  module_function

  def components(namespace = Forms)
    namespace.constants.sort.flat_map do |name|
      constant = namespace.const_get(name)
      case constant
      when Class then constant < Phlex::HTML ? [constant] : []
      when Module then constant == Forms::Live ? [] : components(constant)
      else []
      end
    end
  end

  def role(component) = component.name.split("::").last

  def build(component)
    options = REQUIRED_OPTIONS.fetch(role(component), {})
    # Forms::Base is abstract: its subclasses declare the fields.
    component = Class.new(component) { def fields = nil } if component == Forms::Base
    component.new(**options)
  end

  # The gem's own public methods that take a block: Phlex's are left out, and so
  # are the kit's component helpers (owned by Forms), which only render.
  def block_methods(host)
    host.public_instance_methods.sort.select do |name|
      method = host.instance_method(name)
      name != :view_template && method.owner.name.to_s.match?(/\A(PhlexForms|Forms::)/) &&
        method.parameters.any? { |type, _| type == :block }
    end
  end
end

RSpec.describe "Block content" do
  let(:user) { build_model(:user, email: nil, bio: nil, tags: nil, address: nil) }
  let(:content) { BlockContent::CONTENT }

  BlockContent.components.each do |component|
    next if BlockContent::NO_CONTENT.include?(BlockContent.role(component))

    it "#{component} renders the block it is rendered with" do
      instance = BlockContent.build(component)

      expect(render_component(instance) { instance.span { "the content" } }).to include(content)
    end

    it "#{component} renders the block it keeps with with_content" do
      instance = BlockContent.build(component)

      expect(render_component(instance.with_content { instance.span { "the content" } })).to include(content)
    end
  end

  %i[daisy plain].each do |theme|
    context "with the #{theme} theme" do
      hosts = {
        Forms::Form => ->(form) { form },
        Forms::FieldsForBuilder => ->(form) { form.fields_for(:address, form.model) { |nested| break nested } },
        Forms::Field => ->(form) { form.field_object(:email) },
        Forms::CollectionCheckBoxBuilder => lambda do |_form|
          Forms::CollectionCheckBoxBuilder.new(object: nil, value: 1, text: "Ruby", checked: false, name: "tags[]", id: "tags_1")
        end
      }

      hosts.each do |host, build|
        methods = BlockContent.block_methods(host) - BlockContent::NO_CONTENT_METHODS.fetch(theme, [])

        methods.each do |method|
          it "#{host}##{method} renders its block" do
            output = render_form(user, theme:) do |form|
              arguments = host < Phlex::HTML || host == Forms::FieldsForBuilder ? BlockContent::ARGUMENTS.fetch(method, []) : []
              result = build.call(form).public_send(method, *arguments) { form.span { "the content" } }
              # These return the component for the caller to render.
              form.render(result) if [Forms::Field, Forms::CollectionCheckBoxBuilder].include?(host)
            end

            expect(output.scan(content).size).to eq(1)
          end
        end
      end

      it "keeps the block of a field's label, control and wrapped input next to their own markup" do
        output = render_form(user, theme:) do |form|
          form.Label(:email) { "Work email" }
          form.Control(:email, label: "Email", hint: "At work") { form.Input(:email) }
          form.render(form[:email].wrapped_input { form.plain("@") })
        end

        expect(output).to match(%r{<label for="user_email"[^>]*>Work email</label>})
        expect(output).to match(/Email.*<input[^>]*name="user\[email\]"[^>]*>.*At work/m)
        expect(output).to match(/<label[^>]*>@<input[^>]*name="user\[email\]"[^>]*>/)
      end

      it "labels the submit button with its block instead of the default text" do
        output = render_form(user, theme:) { |form| form.submit { "Send it" } }

        expect(output).to match(%r{<button[^>]*type="submit"[^>]*>Send it</button>})
        expect(output).not_to include("Create User")
      end

      it "falls back to the default text without a block" do
        output = render_form(user, theme:) do |form|
          form.submit
          form.Label(:email)
          form.render(form[:email].wrapped_input)
          form.render(form[:email].control(label: "Your email"))
        end

        expect(output).to match(%r{<button[^>]*>Create User</button>})
        expect(output).to match(/<label for="user_email"[^>]*>(<span class="label">)?Email/)
        expect(output).to include("Your email", 'name="user[email]"')
      end
    end
  end

  describe Forms::CollectionLabel do
    def collection(&label)
      render_form(user) do |form|
        form.collection_check_boxes(:tags, [BlockContent::Item.new(1, "Ruby")], :id, :name) do |item|
          form.render(item.label(class: "mine", &label))
        end
      end
    end

    it "renders its block instead of the item's text" do
      expect(collection { "Custom" }).to include('<label for="user_tags_1" class="mine">Custom</label>')
    end

    it "renders the item's text without a block" do
      expect(collection).to include('<label for="user_tags_1" class="mine">Ruby</label>')
    end
  end
end
