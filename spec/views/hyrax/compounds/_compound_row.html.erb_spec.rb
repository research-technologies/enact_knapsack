# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'hyrax/compounds/_compound_row.html.erb', type: :view do
  it 'shows a partial date in a text box' do
    definition = { subproperties: { 'start_date' => { type: 'datepicker', required: true } },
                   groups: [{ label: nil, fields: ['start_date'] }] }
    render partial: 'hyrax/compounds/compound_row',
           locals: { f: double(object_name: 'portfolio'), compound_name: :dates, definition:,
                     row: { 'start_date' => '2026-09' }, index: 0, row_label_singular: 'Date' }

    expect(rendered).to have_field('portfolio[dates_attributes][0][start_date]', with: '09/2026', type: 'text')
    expect(rendered).to have_css('button[data-enact-partial-date-open][aria-label="Choose Start date from a calendar"]')
  end
end
