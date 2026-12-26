# frozen_string_literal: true

require 'rails_helper'

# Inline help on the deposit form: a hint under each compound section heading,
# one under each member label that has one, and plain-field hints via hint_for.
RSpec.describe 'inline help on the deposit form', type: :view do
  let(:definition) do
    { subproperties: { 'role' => { type: 'text' }, 'given_name' => { type: 'text' } },
      groups: [{ label: nil, fields: %w[role given_name] }] }
  end

  before do
    view.lookup_context.prepend_view_paths([HykuKnapsack::Engine.root.join('app', 'views').to_s])
  end

  it 'shows a hint under a compound section heading' do
    form = double(object_name: 'portfolio', object: double(contributors: []))
    render partial: 'hyrax/compounds/compound_section',
           locals: { f: form, compound_name: :contributors, definition:, display_label: 'Contributors' }

    expect(rendered).to have_css('section[data-hyrax-compound] > p.form-text',
                                 text: I18n.t('hyrax.compound_fields.contributors.section_hint'))
  end

  it 'shows a hint under a member input, with a copy in the label for screen readers' do
    render partial: 'hyrax/compounds/compound_row',
           locals: { f: double(object_name: 'portfolio'), compound_name: :contributors, definition:,
                     row: {}, index: 0, row_label_singular: 'Contributor' }

    hint = 'Choose the closest role from the list.'
    expect(rendered).to have_css('.form-group > small.form-text[aria-hidden="true"]', text: hint, count: 1)
    expect(rendered).to have_css('label .sr-only', text: hint, count: 1)
  end

  it 'has no section hint for a compound without one' do
    form = double(object_name: 'portfolio', object: double(provenance: []))
    render partial: 'hyrax/compounds/compound_section',
           locals: { f: form, compound_name: :provenance, definition:, display_label: 'Provenance' }

    expect(rendered).not_to have_css('section[data-hyrax-compound] > p.form-text')
  end

  it 'gives plain fields a hint' do
    expect(view.hint_for(term: :context_statement, record_class: PortfolioArtefact))
      .to start_with('A short statement about the research behind this')
    expect(view.hint_for(term: :extent, record_class: PortfolioItemCollection))
      .to eq('How many things the collection holds, as a number.')
  end
end
