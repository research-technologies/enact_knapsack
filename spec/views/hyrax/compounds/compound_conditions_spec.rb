# frozen_string_literal: true

require 'rails_helper'

# A relationship's "Other" wording is hidden unless its type is "Other" (or it
# already has a value). enact/compound_conditions.js handles later changes.
RSpec.describe 'hyrax/compounds/_compound_row.html.erb conditional members', type: :view do
  let(:definition) do
    { subproperties: { 'type' => { type: 'string' }, 'type_other' => { type: 'string' },
                       'type_other_inverse' => { type: 'string' } },
      groups: [{ label: nil, fields: %w[type type_other type_other_inverse] }] }
  end

  before do
    view.lookup_context.prepend_view_paths([HykuKnapsack::Engine.root.join('app', 'views').to_s])
  end

  def render_row(row)
    render partial: 'hyrax/compounds/compound_row',
           locals: { f: double(object_name: 'portfolio'), compound_name: :relationships, definition:,
                     row:, index: 0, row_label_singular: 'Relationship' }
  end

  def group_for(sub_property)
    Capybara.string(rendered).find(:xpath, "//input[@name='portfolio[relationships_attributes][0][#{sub_property}]']/..",
                                   visible: :all)
  end

  it 'hides the Other wording when the type is not Other' do
    render_row('type' => 'references')

    expect(group_for('type_other')[:hidden]).to be_truthy
    expect(group_for('type_other_inverse')[:hidden]).to be_truthy
    expect(group_for('type')[:hidden]).to be_falsey
    expect(group_for('type_other')['data-enact-shown-when-field']).to eq('type')
    expect(group_for('type_other')['data-enact-shown-when-value']).to eq('other')
  end

  it 'hides the Other wording on a new row' do
    render_row(nil)

    expect(group_for('type_other')[:hidden]).to be_truthy
  end

  it 'shows the Other wording when the type is Other' do
    render_row('type' => 'other')

    expect(group_for('type_other')[:hidden]).to be_falsey
    expect(group_for('type_other_inverse')[:hidden]).to be_falsey
  end

  it 'shows Other wording that is already filled in, whatever the type' do
    render_row('type' => 'references', 'type_other' => 'Riffs on')

    expect(group_for('type_other')[:hidden]).to be_falsey
    expect(group_for('type_other_inverse')[:hidden]).to be_truthy
  end
end
