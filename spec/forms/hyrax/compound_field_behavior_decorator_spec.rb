# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Hyrax::CompoundFieldBehaviorDecorator do
  let(:form) { Hyrax::Forms::ResourceForm.for(resource: Portfolio.new) }

  def dates_after(*rows)
    form.validate('dates_attributes' => rows.each_with_index.to_h { |row, i| [i.to_s, row] })
    form.dates.map { |row| row.slice('start_date', 'end_date', 'information') }
  end

  it 'saves partial dates as they stand and puts the rest in the stored format' do
    expect(dates_after({ 'start_date' => '2024', 'end_date' => '2026-09' },
                       { 'start_date' => '09-2026', 'end_date' => '03/04/2027', 'information' => '9/2026' }))
      .to eq([{ 'start_date' => '2024', 'end_date' => '2026-09', 'information' => nil },
              { 'start_date' => '2026-09', 'end_date' => '2027-04-03', 'information' => '9/2026' }])
  end

  it 'keeps and rejects a value that is not a date' do
    expect(dates_after('start_date' => 'circa 1920').first['start_date']).to eq('circa 1920')
    expect(form.errors[:base]).to include(/Dates has a value that isn't a date in: Start date/)
  end
end
