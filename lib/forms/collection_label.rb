# frozen_string_literal: true

module Forms
  # A label for a single collection checkbox item: its text, or a block's content
  # in place of the text.
  class CollectionLabel < Phlex::HTML
    def initialize(for_id:, text:, **options)
      @for_id = for_id
      @text = text
      @options = options
      super()
    end

    def view_template(&block)
      label(for: @for_id, class: @options[:class]) do
        block ? yield : plain(@text)
      end
    end
  end
end
